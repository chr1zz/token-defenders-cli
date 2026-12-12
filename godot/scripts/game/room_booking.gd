class_name RoomBooking
extends Node2D
## „Raum gebucht“ (Entscheidung von chrizz, 29.11.2026: gegen Camping in Räumen; Konzept docs/konzept-mauern.md): Wer zu
## lange in einem buchbaren Raum steht (Besprechungsraum, Glasbox, Sitzungssaal; „:“ im Grundriss, Walls.meeting_room_at;
## nie Hallen und Flure, nie der Praktikantenraum, dort ist der Kreis die Aufgabe), dem beginnt dort ein Meeting.
##
## Jede Figur hat ihre eigene Uhr (im Koop jede einzeln): Sie läuft, solange die Figur im selben Raum steht; draußen hält sie
## an und fängt erst nach LEAVE Sekunden von vorn an (kurz durch die Tür zählt nicht). Bei WARN_AT kommt die Ansage („Raum
## gebucht: Meeting in 5 s!“, online nur auf dem Gerät dieser Figur), der Raum färbt sich rot (pulsierend mit PULSE Hz,
## nie schneller als 3 Hz) und zeigt die Restsekunden. Bei BOOK_AT erscheinen Unternehmensberater im Raum (count_now: nach
## Uhrzeit und Effort), dann fängt die Uhr von vorn an: Ruhe, bis man wieder zu lange bleibt. Wer am Boden liegt, dessen Uhr
## fängt von vorn an; online ruht sie, solange für die Figur der Autopilot wählt (Game.steered).
##
## Gerechnet wird nur, wo die Runde läuft (Einzelspiel, Koop an einem Gerät, Koop-Server). Das Abbild im Browser bekommt die
## Ansage und die Färbung als Nachricht (KoopRecorder: „ansage“ mit „an“, „gebucht“ mit Rechteck und Restsekunden, Restzeit 0
## nimmt sie zurück), die Berater kommen mit dem Spielstand. Nichts davon steht im Spielstand.

## Sekunden im selben Raum bis zum Meeting, Ansage so viel vorher, so lange darf man draußen sein, ohne dass die Uhr von
## vorn anfängt
const BOOK_AT := 20.0
const WARN_AT := 15.0
const LEAVE := 2.0
## Berater je Meeting: um 9 Uhr COUNT.x, um 17 Uhr COUNT.y, dazwischen gleichmäßig, mal Effort, Ebene und Überstunden (wie
## Spawner.crowd, aber ohne den Anteil des Koops: jede Figur bucht für sich), mindestens 2, höchstens COUNT_MAX
const COUNT := Vector2(3.0, 9.0)
const COUNT_MAX := 14
## So weit weg von jeder Figur erscheinen sie (Pixel), damit niemand im selben Augenblick getroffen wird
const GAP := 40.0
## Pulsieren der Färbung (Hz), Farbe
const PULSE := 1.5
const TINT := Color(1.0, 0.24, 0.2)
## Verschiebt sich das Meeting (kurz draußen, online der Autopilot beim Wählen), bekommt das Abbild ab so vielen Sekunden
## Unterschied die neue Restzeit (Befund von Codex: sonst lief die Färbung dort vorzeitig ab); dort läuft eine Färbung erst
## so lange nach ihrer Zeit ab, falls keine Nachricht mehr kommt
const SHIFT_SEND := 0.5
const REPLICA_GRACE := 1.5

var game: Game
## Je Figur (Nummer): Raum [Gebäude, Nummer] oder leer, Sekunden darin, Sekunden draußen, schon angesagt
var rooms: Array = []
var held := PackedFloat32Array()
var away := PackedFloat32Array()
var warned := PackedByteArray()
## Je Figur: Zeitpunkt des Meetings, den das Abbild zuletzt bekommen hat
var sent := PackedFloat32Array()
## Färbungen je Figur (Nummer → [Rechteck in Weltpixeln, Spielzeit, zu der das Meeting beginnt])
var marks := {}
## Für Tests und Messreihen: wie viele Meetings, wie viele Berater
var meetings := 0
var spawned := 0
## Ob zuletzt etwas gezeichnet war (dann einmal leer zeichnen, wenn die letzte Färbung verschwindet)
var _shown := false
## Die Restsekunden über der Welt (Möbel und Figuren verdecken sie nicht), ein eigener Knoten
var numbers: Node2D


func setup(game_: Game) -> void:
	game = game_
	z_as_relative = false
	z_index = -6
	numbers = Node2D.new()
	numbers.z_as_relative = false
	numbers.z_index = 4
	numbers.draw.connect(_draw_numbers)
	add_child(numbers)


func queue_redraw_all() -> void:
	queue_redraw()
	numbers.queue_redraw()


## Jeden Spielschritt (Game.step), nur wo die Runde läuft.
func update(dt: float) -> void:
	var walls := game.walls
	if walls == null or not walls.active():
		return
	var count := game.players.size()
	if held.size() != count:
		_resize(count)
	for k in count:
		var figure := game.players[k]
		if figure.downed:
			_reset(k)
			continue
		if game.nonstop and game.steered(k):
			if warned[k] == 1:
				_shift(k)
			continue
		var here := walls.meeting_room_at(figure.position)
		var mine: Array = rooms[k]
		if here.is_empty():
			if not mine.is_empty():
				away[k] += dt
				if away[k] >= LEAVE:
					_reset(k)
				elif warned[k] == 1:
					_shift(k)
			continue
		if mine.is_empty() or mine[0] != here[0] or int(mine[1]) != int(here[1]):
			_reset(k)
			rooms[k] = here
		away[k] = 0.0
		held[k] += dt
		if held[k] >= WARN_AT and warned[k] == 0:
			_warn(k)
		if held[k] >= BOOK_AT:
			_meeting(k)
			_reset(k)
		elif warned[k] == 1:
			_shift(k)
	if not marks.is_empty():
		queue_redraw_all()


## Die Färbung folgt der Uhr: Wer kurz hinausgeht (oder online wählt), schiebt das Meeting auf; das Abbild erfährt es, sobald
## sich die Zeit um SHIFT_SEND verschoben hat.
func _shift(k: int) -> void:
	var mark: Array = marks[k]
	mark[1] = game.time + BOOK_AT - held[k]
	if absf(float(mark[1]) - sent[k]) >= SHIFT_SEND:
		sent[k] = mark[1]
		_send(k, mark[0], float(mark[1]) - game.time)


## Im Abbild des Online-Koops (KoopClient.frame): Färbungen laufen ab, die Restsekunden zählen herunter.
func replica_frame(_delta: float) -> void:
	for k in marks.keys():
		if game.time > float(marks[k][1]) + REPLICA_GRACE:
			marks.erase(k)
	if not marks.is_empty() or _shown:
		queue_redraw_all()


## Im Abbild: die Färbung für Figur k, wie der Server sie meldet (seconds 0: zurückgenommen).
func show_mark(k: int, rect: Rect2, seconds: float) -> void:
	if seconds <= 0.0:
		marks.erase(k)
	else:
		marks[k] = [rect, game.time + seconds]
	queue_redraw_all()


## Berater je Meeting gerade jetzt.
func count_now() -> int:
	var day := clampf(game.time / Game.RUN_LENGTH, 0.0, 1.0)
	var crowd := float(game.effort["crowd"]) * float(game.tier["crowd"]) * game.spawner.overtime_crowd()
	return clampi(roundi(lerpf(COUNT.x, COUNT.y, day) * crowd), 2, COUNT_MAX)


## Wie lange Figur k schon im selben Raum steht (Sekunden, 0 außerhalb).
func time_in_room(k: int) -> float:
	return held[k] if k < held.size() else 0.0


func _resize(count: int) -> void:
	rooms.resize(count)
	for k in count:
		if rooms[k] == null:
			rooms[k] = []
	held.resize(count)
	away.resize(count)
	warned.resize(count)
	sent.resize(count)


## Uhr der Figur k von vorn; eine Färbung verschwindet (im Abbild über die Nachricht mit Restzeit 0).
func _reset(k: int) -> void:
	if warned[k] == 1:
		_send(k, (marks.get(k, [Rect2()]) as Array)[0], 0.0)
		marks.erase(k)
		queue_redraw_all()
	rooms[k] = []
	held[k] = 0.0
	away[k] = 0.0
	warned[k] = 0


func _rect(k: int) -> Rect2:
	var room: Array = rooms[k]
	var b: Walls.Building = room[0]
	return b.room_rects[int(room[1]) - 1]


func _warn(k: int) -> void:
	warned[k] = 1
	var rect := _rect(k)
	var left := BOOK_AT - held[k]
	marks[k] = [rect, game.time + left]
	sent[k] = game.time + left
	game.announce_for(k, "Raum gebucht: Meeting in %d s!", [roundi(BOOK_AT - WARN_AT)], true)
	_send(k, rect, left)
	Sfx.play("gavel", 1.1, -2.0)


## Das Meeting beginnt: Berater auf freien Zellen des Raums, nicht dicht an einer Figur.
func _meeting(k: int) -> void:
	var room: Array = rooms[k]
	var b: Walls.Building = room[0]
	var number := int(room[1])
	var cells := PackedInt32Array()
	for c in b.room_of.size():
		if b.room_of[c] == number and b.codes[c] == WallPlans.MEETING:
			cells.append(c)
	var e := game.enemies
	var wanted := count_now()
	var made := 0
	while made < wanted and not cells.is_empty():
		if e.alive_count >= Enemies.CAP - Spawner.TRAINEE_SPARE:
			break
		var pick := game.rng.randi() % cells.size()
		var c := cells[pick]
		cells.remove_at(pick)
		var at := Vector2((b.cell.x + c % b.size.x + 0.5) * Walls.CELL, (b.cell.y + c / b.size.x + 0.5) * Walls.CELL - Walls.FEET)
		if _near_figure(at):
			continue
		if e.spawn(EnemyTypes.BERATER, at.x, at.y, game.spawner.hp_scale()) < 0:
			break
		made += 1
	meetings += 1
	spawned += made
	game.announce_for(k, "Meeting! Die Berater sind da.", [], false)
	Sfx.play("meeting", 1.0, -1.0)


func _near_figure(at: Vector2) -> bool:
	for figure in game.players:
		if not figure.downed and figure.position.distance_squared_to(at) < GAP * GAP:
			return true
	return false


func _send(k: int, rect: Rect2, seconds: float) -> void:
	if game.recorder != null:
		game.recorder.message({"t": "gebucht", "an": k, "x": rect.position.x, "y": rect.position.y, "w": rect.size.x,
			"h": rect.size.y, "s": seconds})


## Der Raum in der Ansage: rote Fläche, die pulsiert, Rahmen als vier Rechtecke (die Restsekunden zeichnet _draw_numbers).
func _draw() -> void:
	_shown = not marks.is_empty()
	if marks.is_empty() or not (game.with_hud or game.replica):
		return
	var view := game.view_rect().grow(32.0)
	var pulse := 0.5 + 0.5 * sin(game.time * TAU * PULSE)
	for k in marks:
		var rect: Rect2 = marks[k][0]
		if not view.intersects(rect):
			continue
		draw_rect(rect, Color(TINT, 0.10 + 0.12 * pulse))
		var edge := Color(TINT, 0.55 + 0.35 * pulse)
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2.0)), edge)
		draw_rect(Rect2(rect.position + Vector2(0.0, rect.size.y - 2.0), Vector2(rect.size.x, 2.0)), edge)
		draw_rect(Rect2(rect.position, Vector2(2.0, rect.size.y)), edge)
		draw_rect(Rect2(rect.position + Vector2(rect.size.x - 2.0, 0.0), Vector2(2.0, rect.size.y)), edge)


## Die Restsekunden im oberen Teil des Raums (die Mitte verdeckt oft der Konferenztisch), über der Welt.
func _draw_numbers() -> void:
	if marks.is_empty() or not (game.with_hud or game.replica):
		return
	var view := game.view_rect().grow(32.0)
	var font := Art.bold()
	var size := Art.size(26)
	for k in marks:
		var rect: Rect2 = marks[k][0]
		if not view.intersects(rect):
			continue
		var text := str(maxi(1, ceili(float(marks[k][1]) - game.time)))
		var where := Vector2(rect.get_center().x - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5,
			rect.position.y + minf(rect.size.y * 0.3, 40.0) + size * 0.35)
		for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			numbers.draw_string(font, where + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.08, 0.02, 0.04, 0.9))
		numbers.draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1.0, 0.86, 0.8))
