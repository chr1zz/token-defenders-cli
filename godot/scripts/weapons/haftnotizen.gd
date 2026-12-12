class_name Haftnotizen
extends Weapon
## Haftnotiz-Minen (Svenja, Office-Managerin): Minen. Im Takt der Abklingzeit klebt sie amount Haftnotizen auf den Boden,
## dorthin, wo sie gerade steht, im festen Muster um ihre Füße (SPOTS, damit sie im Stehen nicht aufeinander liegen). Eine
## Notiz ist nach ARM scharf; tritt dann ein Finance Bro darauf (Körper berührt TRIGGER), knallt sie: Schaden und Rückstoß
## für alle im Umkreis BLAST (mal Fläche). Wer vor der Horde herläuft, legt ihr so eine Spur in den Weg. Notizen liegen
## LIFE Sekunden (mal Wirkdauer, die letzte Sekunde verblassen sie, ohne zu blinken), höchstens MAX_NOTES auf einmal (die
## älteste geht zuerst). Stufen: mehr Notizen, Schaden, Abklingzeit, Fläche; Gegenstände wie sonst (Zweiter Monitor mehr
## Notizen, Admin-Rechte Schaden, Tastatur Abklingzeit, RAM-Upgrade größerer Knall, Uptime länger liegen).
##
## Mit Prompt-Engineering wird daraus das Kanban-Board: Die Notizen kommen in Reihen (quer zur Laufrichtung, drei Spalten
## in drei Farben: zu tun, in Arbeit, erledigt), und es gibt eine Kettenreaktion: Knallt eine, zünden alle Notizen in
## CHAIN (mal Fläche) nach CHAIN_DELAY mit, auch die noch nicht scharfen. Jede knallt einmal; die Kette läuft sichtbar
## durch die Reihe.
##
## Zünder geprüft im festen Takt CHECK (eine kleine Abfrage je Notiz, nicht jedes Bild); gezeichnet alles aus items.png
## (Notizen mit Tönung je Zeichenbefehl am Boden, Knall als Stern und Papierfetzen über den Figuren auf einem einmal
## angelegten Kindknoten), keine Knoten je Bild und keine Linien.
##
## Online-Koop: Gäste rechnen Notizen und Knall nur fürs Auge mit (Enemies.hit trifft dort nicht), mit denselben Regeln
## (wie Tacker und Namensschild; der Spielstand überträgt keine Notizen, das Netzprotokoll bleibt). Weil Notizen lange
## liegen, kann das Bild beim Gast abweichen: Wer später beitritt, sieht vorher gelegte nicht, und der Takt des Legens läuft
## beim Gast ab seinem Beitritt.
## Lage aus dem Muster, der Lage und Richtung der Figur (Weapon.look_dir), Zünder aus dem Abbild der Gegner. Kein Zufall aus game.rng, nur Svenjas
## Sprüche (_chat).

## Erste Messung (NUC, 02.11.2026): mit Schaden 22 (Stufe 8: 48), Knall 34 px und Rückstoß 50 machte Svenja 66 % Feierabend
## (Leonie 48, Hendrik 45): Der Rückstoß schob die Horde bei jedem Knall weg wie der Aktenordner. Deshalb weniger
## Rückstoß, Schaden und Knall (docs/balancing.md, „Jule und Svenja“). Nachtmessung 03.11.2026 (0.25.0): mit Takt 1,2 s
## (Kanban-Board 0,8 s) lag Svenja bei 52 %, +5,3 Pp über dem Mittel der 15 Figuren; Takt 1,6 s (Kanban-Board 1,1 s) bringt
## sie auf 46 %, gepaart −1,2 Pp gegen Leonie. Weniger Schaden (15) änderte nichts, weniger Rückstoß (5) machte sie stärker.
const BASE := {"damage": 18.0, "cooldown": 1.6, "amount": 1, "area": 1.0, "duration": 1.0, "knock": 15.0}
const UPGRADES := [{"amount": 1}, {"damage": 6.0}, {"cooldown": -0.2}, {"area": 0.25}, {"amount": 1, "damage": 6.0},
	{"cooldown": -0.2}, {"damage": 8.0, "area": 0.25}]
const EVOLVED := {"damage": 40.0, "cooldown": 1.1, "amount": 3, "area": 1.5, "duration": 1.25, "knock": 25.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Notiz", "Notizen", "note", "notes", "nota", "notas", "张便利贴", "张便利贴", "lembrete", "lembretes", "付箋", "付箋"]
## So lange liegt eine Notiz (Sekunden, mal Wirkdauer), so lange ist sie noch nicht scharf
const LIFE := 8.0
const ARM := 0.3
## Zünder: Radius der Notiz (Pixel); Knall: Radius (mal Fläche)
const TRIGGER := 5.0
const BLAST := 30.0
## Höchstens so viele liegen (Kanban-Board mehr)
const MAX_NOTES := 24
const MAX_BOARD := 40
## Zünder im festen Takt prüfen (Sekunden)
const CHECK := 0.1
## Kanban-Board: Reichweite der Kettenreaktion (mal Fläche), Zeit bis zur nächsten, Abstand in der Reihe
const CHAIN := 30.0
const CHAIN_DELAY := 0.12
const ROW_GAP := 15.0
## Feste Plätze um die Füße (Pixel): die erste genau unter ihr, die anderen im Kreis darum, reihum
const SPOTS := [Vector2(0, 4), Vector2(14, 8), Vector2(-14, 8), Vector2(0, 18), Vector2(10, -4), Vector2(-10, -4),
	Vector2(20, 18), Vector2(-20, 18)]
## So lange ist der Knall zu sehen; höchstens so viele zugleich; so viele Papierfetzen fliegen bis an den Rand des Knalls
const BOOM_TIME := 0.3
const BOOMS := 24
const SHREDS := 6
## Farben der Notizen: gelb, sonst reihum; Kanban-Board je Spalte (zu tun, in Arbeit, erledigt)
const COLORS := [Color(1.0, 0.9, 0.35), Color(1.0, 0.6, 0.78), Color(0.6, 0.85, 1.0), Color(0.62, 0.95, 0.55)]
const BOARD := [Color(1.0, 0.9, 0.35), Color(0.6, 0.85, 1.0), Color(0.62, 0.95, 0.55)]
## Was Svenja ab und zu sagt
const LINES := ["Steht alles auf dem Zettel.", "Wer entkalkt eigentlich die Kaffeemaschine?", "Bitte Füße hoch, hier wird geklebt.",
	"Das kommt ans Board."]


## Eine Haftnotiz am Boden.
class Note:
	var pos := Vector2.ZERO
	var age := 0.0
	var life := 8.0
	var color := Color.WHITE
	## Kanban-Board: von einer Nachbarin gezündet, knallt in fuse Sekunden
	var lit := false
	var fuse := 0.0


var notes: Array = []
## Wie viele Notizen bisher gelegt wurden (Platz im Muster und Farbe, reihum)
var laid := 0
var check := 0.0
## Knall als Ringpuffer: Lage, Alter, Radius
var boom_x := PackedFloat32Array()
var boom_y := PackedFloat32Array()
var boom_t := PackedFloat32Array()
var boom_r := PackedFloat32Array()
var boom_c := PackedColorArray()
var boom_next := 0
## Kanban-Board: die in diesem Schritt fälligen (wiederverwendet, nicht je Bild neu)
var _due: Array = []
var talk := 28.0
## Der Knall über den Figuren (die Notizen liegen am Boden darunter): ein Kindknoten, einmal angelegt, zeichnet über das
## Signal draw (_draw_booms)
var over := Node2D.new()
## Ist gerade ein Knall zu sehen (dann zeichnet over neu)?
var _booming := false


func _init() -> void:
	ground = true
	# Am Boden (Game.under, z −5) plus 10: über den Gegnern, unter den Schadenszahlen
	over.z_index = 10
	add_child(over)
	over.draw.connect(_draw_booms)
	boom_x.resize(BOOMS)
	boom_y.resize(BOOMS)
	boom_t.resize(BOOMS)
	boom_r.resize(BOOMS)
	boom_c.resize(BOOMS)
	boom_t.fill(99.0)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Radius des Knalls (Pixel).
func blast() -> float:
	return BLAST * area()


func update(dt: float) -> void:
	var facing := look_dir()
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		_lay(facing)
	for note: Note in notes:
		note.age += dt
	# Erst die Kette (wer in diesem Schritt neu gezündet wird, zählt erst im nächsten), dann die Zünder
	if evolved:
		_chain(dt)
	check -= dt
	if check <= 0.0:
		check += CHECK
		_arm_check()
	_expire()
	var booming := false
	for k in BOOMS:
		if boom_t[k] < BOOM_TIME:
			boom_t[k] += dt
			booming = true
	if booming or _booming:
		over.queue_redraw()
	_booming = booming
	_chat(dt)
	queue_redraw()


## Notizen legen: im Muster um die Füße, entwickelt als Reihe quer zur Laufrichtung.
func _lay(facing: Vector2) -> void:
	var count := maxi(1, amount())
	var p := holder.position
	if evolved:
		var across := facing.orthogonal()
		var behind := p - facing * 6.0 + Vector2(0.0, 6.0)
		for k in count:
			_add(behind + across * ROW_GAP * (k - (count - 1) * 0.5), BOARD[k % BOARD.size()])
	else:
		for k in count:
			_add(p + SPOTS[laid % SPOTS.size()], COLORS[0] if count == 1 else COLORS[k % COLORS.size()])
	Sfx.play("latch", 1.6, -8.0)


func _add(at: Vector2, color: Color) -> void:
	var note := Note.new()
	note.pos = at
	note.life = LIFE * maxf(0.2, duration())
	note.color = color
	notes.append(note)
	laid += 1
	var limit := MAX_BOARD if evolved else MAX_NOTES
	while notes.size() > limit:
		notes.remove_at(0)


## Scharfe Notizen, auf die ein Finance Bro tritt, knallen (Snackautomaten zählen nicht).
func _arm_check() -> void:
	var enemies := game.enemies
	var k := 0
	while k < notes.size():
		var note: Note = notes[k]
		if note.age >= ARM and not note.lit and not enemies.query_circle(note.pos.x, note.pos.y, TRIGGER, false).is_empty():
			_explode(k)
			continue
		k += 1


## Kanban-Board: gezündete knallen nach ihrer Zeit. Erst alle herunterzählen, dann die fälligen knallen lassen: Wen ein
## Knall in diesem Schritt neu zündet, der wartet die volle CHAIN_DELAY (auch bei großen Schritten im Browser läuft die
## Kette sichtbar durch die Reihe, nicht in einem Bild).
func _chain(dt: float) -> void:
	_due.clear()
	for note: Note in notes:
		if note.lit:
			note.fuse -= dt
			if note.fuse <= 0.0:
				_due.append(note)
	for note: Note in _due:
		var k := notes.find(note)
		if k >= 0:
			_explode(k)


## Die Notiz k knallt: Schaden und Rückstoß im Umkreis, sie ist weg; entwickelt zünden die Nachbarn mit.
func _explode(k: int) -> void:
	var note: Note = notes[k]
	notes.remove_at(k)
	var r := blast()
	var enemies := game.enemies
	var hit_damage := damage()
	var push := knock()
	for slot in enemies.query_circle(note.pos.x, note.pos.y, r):
		enemies.hit(slot, hit_damage, source, note.pos.x, note.pos.y, push, 0.0)
	boom_x[boom_next] = note.pos.x
	boom_y[boom_next] = note.pos.y
	boom_t[boom_next] = 0.0
	boom_r[boom_next] = r
	boom_c[boom_next] = note.color
	boom_next = (boom_next + 1) % BOOMS
	Sfx.play("boom", 2.2, -14.0)
	if evolved:
		var reach := CHAIN * area()
		for other: Note in notes:
			if not other.lit and other.pos.distance_squared_to(note.pos) <= reach * reach:
				other.lit = true
				other.fuse = CHAIN_DELAY


func _expire() -> void:
	var k := 0
	while k < notes.size():
		var note: Note = notes[k]
		if note.age >= note.life and not note.lit:
			notes.remove_at(k)
			continue
		k += 1


## Ab und zu ein Spruch über Svenja. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(35.0, 55.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(1.0, 0.92, 0.55))


func _draw() -> void:
	var items := Art.ITEMS
	var paper := Art.item_rect("haftnotiz")
	for note: Note in notes:
		# Frisch geklebt (noch nicht scharf) etwas blasser, die letzte Sekunde verblasst sie
		var alpha := 0.6 if note.age < ARM else 1.0
		alpha *= 1.0 if note.lit else clampf(note.life - note.age, 0.0, 1.0)
		var color := Color(note.color, alpha)
		if note.lit:
			color = Color(1.0, 1.0, 1.0)
		draw_texture_rect_region(items, Rect2(note.pos.x - 8.0, note.pos.y - 8.0, 16.0, 16.0), paper, color)


## Knall über den Figuren (auf over): heller Stern, Papierfetzen in der Farbe der Notiz.
func _draw_booms() -> void:
	var items := Art.ITEMS
	var flash := Art.item_rect("notiz_knall")
	var shred := Art.item_rect("notiz_fetzen")
	for k in BOOMS:
		var age := boom_t[k]
		if age >= BOOM_TIME:
			continue
		var share := age / BOOM_TIME
		var fade := 1.0 - share * share
		var center := Vector2(boom_x[k], boom_y[k])
		# Heller Stern in der Mitte, erst doppelt so groß, dann kleiner; Fetzen fliegen bis an den Rand des Knalls (dort, wo
		# er trifft) und verblassen. Alles aus items.png, bündelt
		var half := 8.0 * (2.0 - share)
		over.draw_texture_rect_region(items, Rect2(center.x - half, center.y - half, half * 2.0, half * 2.0), flash,
			Color(1.0, 1.0, 1.0, fade))
		var tint := Color(boom_c[k], fade)
		var out := boom_r[k] * sqrt(share)
		for n in SHREDS:
			var at := center + Vector2.from_angle(TAU * n / SHREDS + boom_x[k] * 0.05) * out
			over.draw_texture_rect_region(items, Rect2(at.x - 8.0, at.y - 8.0, 16.0, 16.0), shred, tint)
