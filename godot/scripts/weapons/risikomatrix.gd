class_name Risikomatrix
extends Weapon
## Risikomatrix (John): ein Raster aus 3 × 3 Bodenfeldern mittig um die Figur, das mit ihr wandert. Jedes Feld ist rot,
## gelb oder grün. Im Takt der Abklingzeit bewertet John neu, und zwar nach Risiko: Je mehr Finance Bros in einem Feld
## stehen, desto eher wird es rot (so viele Felder wie Geschosse), dann gelb, der Rest ist grün. Rot trifft im Takt hart,
## Gelb bremst (wer sich nicht wegschubsen lässt, auch kaum: Enemies.resist, Enemies.slowed), Grün tut nichts, das ist
## akzeptiertes Risiko. Wer die Horde in den roten Feldern hält, statt durch sie hindurchzulaufen, macht mehr Schaden.
##
## Lesbarkeit: Die neue Bewertung steht PREVIEW Sekunden vorher unten rechts in jedem Feld (Zeichen in der neuen Farbe),
## eine Leiste über dem Raster läuft bis zum Wechsel, und gewechselt wird höchstens einmal je Sekunde (MIN_BEAT; der
## nächste Wechsel steht beim letzten fest, due, auch wenn sich die Abklingzeit dazwischen ändert; nichts blinkt schneller
## als 3 Hz). Takt und Treffer laufen nach der Uhr der Waffe (clock, Summe der dt aus Game.step): Wo die Waffen langsamer
## laufen oder stehen (stromlos, Latenz auf dem Cloud-Campus, Investitionsstopp), bewertet sie auch langsamer. Neben der Farbe zeigt ein Zeichen, was ein Feld tut (Rot: Ausrufezeichen und Schraffur, Gelb: Welle, Grün:
## Haken), auch ohne Farbsehen. Gezeichnet werden nur Umrisse, Zeichen und ein Hauch Fläche, damit die Horde zu sehen bleibt.
##
## Mit dem RAM-Upgrade wird daraus die Heatmap: 5 × 5 Felder, alle rot. Jedes Feld hat eine Hitze nach der Zahl der
## Finance Bros darin (Bewertung im selben Takt): je heißer, desto härter trifft es (HEAT_BONUS) und desto heller die Farbe,
## von Dunkelrot über Orange bis weißglühend, dazu dichtere Schraffur.
##
## Online-Koop: Gäste treffen nicht (Enemies.hit), sie zeichnen nur, und zwar die Bewertung des Servers: Der Spielstand
## bringt je Figur mit der Waffe Takt, Felder und Ankündigung (KoopSnapshot, take). Bis zum ersten Spielstand bewertet der
## Gast selbst, gezählt über alle Gegner (enemies.high; das Raster gibt es bei Gästen nicht). Der Zufall der Bewertung ist
## ein Hash aus Startwert, Figur, Takt und Feld (_roll), nicht game.rng: Die Waffe ändert den Zufall der Runde nicht.

const BASE := {"damage": 8.0, "tick": 0.5, "cooldown": 2.4, "amount": 2, "area": 1.0, "duration": 1.0}
const UPGRADES := [{"amount": 1}, {"damage": 3.0}, {"area": 0.15, "tick": -0.05}, {"amount": 1},
	{"damage": 3.0, "cooldown": -0.4}, {"area": 0.15, "tick": -0.05}, {"amount": 1, "damage": 3.0}]
const EVOLVED := {"damage": 16.0, "tick": 0.4, "cooldown": 1.6, "amount": 25, "area": 1.0, "duration": 1.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch: Geschosse sind hier rote Felder
const WORDS := ["rotes Feld", "rote Felder", "red square", "red squares", "casilla roja", "casillas rojas", "个红格", "个红格", "casa vermelha", "casas vermelhas", "赤マス", "赤マス"]
## Kantenlänge eines Felds in Pixeln (mal Fläche); Raster 3 × 3, entwickelt 5 × 5 mit etwas kleineren Feldern
const CELL := 32.0
const SIDE := 3
const HEAT_CELL := 28.0
const HEAT_SIDE := 5
## Farben eines Felds
const GREEN := 0
const YELLOW := 1
const RED := 2
## Gelbe Felder je Bewertung; es bleibt immer mindestens ein grünes, so viele rote Felder es auch gibt (MAX_RED)
const YELLOWS := 3
const MAX_RED := 7
## Risikobewertung: Zahl der Finance Bros im Feld plus Zufall bis NOISE (zwei mehr gewinnen immer, bei Gleichstand würfelt es)
const NOISE := 2.0
## Gelb: so schnell laufen Gebremste noch (Enemies.SLOW_PACE), und so lange hält es nach dem Verlassen (mal Wirkdauer)
const LINGER := 0.6
## Nie öfter als einmal je Sekunde neu bewerten, die neue Bewertung so lange vorher zeigen
const MIN_BEAT := 1.0
const PREVIEW := 0.5
## Heatmap: Hitze 0 bis 3 ab so vielen Finance Bros im Feld, je Stufe so viel mehr Schaden
const HEAT_STEPS := [2, 4, 7]
const HEAT_BONUS := 0.45
## Farben je Feld (Index wie GREEN, YELLOW, RED) und der Verlauf der Heatmap von kalt nach heiß (Hitze 0 bis 3)
const COLORS := [Color(0.35, 0.85, 0.45), Color(1.0, 0.82, 0.25), Color(0.96, 0.26, 0.22)]
const HEAT_COLORS := [Color(0.62, 0.1, 0.12), Color(0.94, 0.24, 0.16), Color(1.0, 0.56, 0.16), Color(1.0, 0.93, 0.74)]
## Was John ab und zu sagt
const LINES := ["Das ist ein rotes Feld.", "Risiko akzeptiert.", "Eintrittswahrscheinlichkeit: hoch.",
	"Ich mache mir eine Notiz."]

## Farbe je Feld (GREEN, YELLOW, RED), zeilenweise von oben links; entwickelt die Hitze 0 bis 3
var cells := PackedByteArray()
## Die nächste Bewertung, sobald sie angekündigt ist (sonst leer)
var coming := PackedByteArray()
## Nummer der jetzigen Bewertung (zählt je Wechsel), Uhr der Waffe (Summe ihrer dt) und Zeit des nächsten Wechsels auf ihr
var shown := 0
var clock := 0.0
var due := 0.0
## Online-Gast: Die Bewertung kommt vom Server (take), nicht von hier
var synced := false
## Zeit bis zum nächsten Treffertakt
var tick_left := 0.0
## Seit dem letzten Wechsel (Umrisse leuchten kurz auf, einmal je Takt)
var since := 9.0
## Seitenzahl des Rasters (3, entwickelt 5)
var side := SIDE
var talk := 25.0


func _init() -> void:
	ground = true


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


func _changed() -> void:
	side = HEAT_SIDE if evolved else SIDE
	if cells.size() != side * side:
		# Erste Bewertung gleich beim Aufbau (und nach der Entwicklung), damit das Raster nie leer ist
		cells = _assess(shown)
		coming = PackedByteArray()
		due = clock + beat()
		timer = beat()


## Takt der Neubewertung: Abklingzeit der Waffe samt Gegenständen, nie öfter als einmal je Sekunde.
func beat() -> float:
	return maxf(MIN_BEAT, cooldown())


## Kantenlänge eines Felds in Pixeln (mal Fläche).
func cell_size() -> float:
	return (HEAT_CELL if evolved else CELL) * area()


## Rote Felder je Bewertung (Geschosse samt Gegenständen); entwickelt alle.
func reds() -> int:
	return side * side if evolved else clampi(amount(), 1, MAX_RED)


## Feld k als Rechteck in der Welt um die Stelle center.
func cell_rect(k: int, center: Vector2) -> Rect2:
	var size := cell_size()
	var half := side * 0.5
	return Rect2(center + Vector2((k % side - half) * size, (k / side - half) * size), Vector2(size, size))


## Farbe des Felds, das von der Figur aus in diese Richtung liegt (der äußere Ring; für die Bots): GREEN, YELLOW oder
## RED, entwickelt immer RED.
func color_toward(direction: Vector2) -> int:
	if evolved:
		return RED
	if direction.length() < 0.01:
		return int(cells[(side * side) / 2])
	var unit := direction.normalized()
	var mid := side / 2
	var cx := clampi(mid + roundi(unit.x * 1.2), 0, side - 1)
	var cy := clampi(mid + roundi(unit.y * 1.2), 0, side - 1)
	return int(cells[cy * side + cx])


func update(dt: float) -> void:
	since += dt
	clock += dt
	var now := clock
	timer = maxf(0.0, due - now)
	# Online-Gast mit Spielstand: Takt, Felder und Ankündigung kommen vom Server (take)
	if synced:
		queue_redraw()
		return
	# Ankündigung: die nächste Bewertung PREVIEW Sekunden vorher, und sie steht immer ihre volle Zeit (kam sie zu spät,
	# etwa nach einem langen Schritt oder einem Nachholen mit doppeltem Takt, rückt der Wechsel nach; sonst ist das weniger
	# als ein Bild). Nie Ankündigung und Wechsel im selben Schritt
	var window := minf(PREVIEW, beat() * 0.4)
	if coming.is_empty() and timer <= window:
		coming = _assess(shown + 1)
		due = now + window
		timer = window
	elif now >= due:
		cells = coming if not coming.is_empty() else _assess(shown + 1)
		coming = PackedByteArray()
		shown += 1
		since = 0.0
		# Der nächste Wechsel einen Takt später, frühestens nach MIN_BEAT (auch wenn der Termin verpasst war)
		due = maxf(due + beat(), now + MIN_BEAT)
		timer = due - now
		Sfx.play("select", 0.75, -6.0)
	tick_left -= dt
	if tick_left <= 0.0:
		var tick := float(stats["tick"]) * (0.5 + 0.5 * holder.cooldown)
		tick_left = tick
		_strike(tick)
	_chat(dt)
	queue_redraw()


## Online-Gast: Bewertung vom Server übernehmen (KoopSnapshot.apply). Passt die Größe nicht (Entwicklung noch nicht
## angekommen), bleibt die eigene.
func take(index: int, now: PackedByteArray, next: PackedByteArray, left: float) -> void:
	if now.size() != cells.size() or (not next.is_empty() and next.size() != cells.size()):
		return
	synced = true
	if index != shown:
		since = 0.0
	shown = index
	cells = now
	coming = next
	due = clock + left
	timer = left


## Ein Treffertakt: Rot trifft alles im Feld (entwickelt je nach Hitze härter), Gelb bremst bis kurz nach dem Takt.
func _strike(tick: float) -> void:
	var enemies := game.enemies
	var center := holder.position
	var hit_damage := damage()
	var until := game.time + tick + LINGER * duration()
	for k in cells.size():
		var color := RED if evolved else int(cells[k])
		if color == GREEN:
			continue
		var rect := cell_rect(k, center)
		var amount_now := hit_damage * (1.0 + HEAT_BONUS * int(cells[k])) if evolved else hit_damage
		for slot in enemies.query_rect(rect):
			if color == RED:
				enemies.hit(slot, amount_now, source, center.x, center.y, 0.0, tick * 0.9)
			elif not (enemies.flags[slot] & EnemyTypes.F_PROP):
				enemies.slowed[slot] = maxf(enemies.slowed[slot], until)


## Finance Bros je Feld (Snackautomaten zählen nicht): wer das Raster mit dem Körper berührt (Kreis gegen Rechteck wie
## Enemies.query_rect), im Feld seiner Mitte oder, wenn die außerhalb liegt, im Feld am Rand. Über alle Gegner
## (enemies.high), nicht über das Raster, das es bei Online-Gästen nicht gibt.
func counts() -> PackedInt32Array:
	var result := PackedInt32Array()
	result.resize(side * side)
	var enemies := game.enemies
	var center := holder.position
	var grid_size := cell_size()
	var half := side * 0.5 * grid_size
	var left := center.x - half
	var top := center.y - half
	var right := center.x + half
	var bottom := center.y + half
	# Abgeworbene (Abwerben, Jannik) sind keine Gegner mehr: Sie zählen nicht für die Bewertung
	var loyal := enemies.turn_live > game.time
	for slot in enemies.high:
		if enemies.state[slot] != Enemies.ALIVE or enemies.flags[slot] & EnemyTypes.F_PROP:
			continue
		if loyal and enemies.turned[slot] > game.time:
			continue
		var x := enemies.px[slot]
		var y := enemies.py[slot]
		var r := enemies.radius[slot]
		var nx := clampf(x, left, right) - x
		var ny := clampf(y, top, bottom) - y
		if nx * nx + ny * ny > r * r:
			continue
		var cx := clampi(floori((x - left) / grid_size), 0, side - 1)
		var cy := clampi(floori((y - top) / grid_size), 0, side - 1)
		result[cy * side + cx] += 1
	return result


## Risikobewertung für den Takt index: die Felder mit den meisten Finance Bros (counts) plus etwas Zufall werden rot, die
## nächsten gelb, der Rest grün. Entwickelt bekommt jedes Feld seine Hitze.
func _assess(index: int) -> PackedByteArray:
	var count := side * side
	var crowd := counts()
	var result := PackedByteArray()
	result.resize(count)
	if evolved:
		for k in count:
			var heat := 0
			for step in HEAT_STEPS:
				if crowd[k] >= int(step):
					heat += 1
			result[k] = heat
		return result
	var order: Array = []
	for k in count:
		order.append([float(crowd[k]) + _roll(index, k) * NOISE, k])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var red := reds()
	var yellow := mini(YELLOWS, count - red - 1)
	for rank in count:
		var k: int = order[rank][1]
		result[k] = RED if rank < red else (YELLOW if rank < red + yellow else GREEN)
	return result


## Zufall von 0 bis 1 für Takt index und Feld k, auf Server und Gästen gleich: FNV-1a über Startwert, Figur, Takt und Feld.
func _roll(index: int, k: int) -> float:
	# Startwert der Runde (online derselbe auf Server und Gästen), allein ohne Startwert die Kennung der Runde
	var basis := str(game.seed_value) if game.seed_value >= 0 else game.run_id
	var value := 2166136261
	for byte in ("%s/%d/%d/%d" % [basis, holder.index, index, k]).to_utf8_buffer():
		value = ((value ^ byte) * 16777619) & 0xffffffff
	return float(value & 0xffff) / 65536.0


## Ab und zu ein Spruch über John. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(35.0, 55.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(1.0, 0.86, 0.5))


func _draw() -> void:
	var center := holder.position
	var count := cells.size()
	if count == 0:
		return
	var lines := PackedVector2Array()
	var tints := PackedColorArray()
	# Umrisse leuchten nach einem Wechsel kurz auf (einmal je Takt)
	var glow := clampf(1.0 - since / 0.35, 0.0, 1.0)
	for k in count:
		var rect := cell_rect(k, center).grow(-1.0)
		var color: Color = HEAT_COLORS[int(cells[k])] if evolved else COLORS[int(cells[k])]
		var kind := RED if evolved else int(cells[k])
		# Fläche nur als Hauch (die Heatmap ist groß: dort noch weniger, heiße Felder etwas mehr)
		var fill: float = 0.04 + 0.025 * int(cells[k]) if evolved else [0.05, 0.08, 0.12][kind]
		draw_rect(rect, Color(color, fill))
		var edge := Color(color.lightened(0.25 * glow), [0.4, 0.6, 0.75][kind] + 0.2 * glow)
		_outline(lines, tints, rect, edge)
		if kind == RED:
			# Schraffur (entwickelt je Hitze dichter)
			_hatch(lines, tints, rect, Color(color, 0.22 + 0.04 * int(cells[k]) if evolved else 0.32),
				2 + (int(cells[k]) if evolved else 0))
		# Zeichen oben links: Ausrufezeichen, Welle, Haken (auch ohne Farbsehen zu unterscheiden)
		_symbol(lines, tints, kind, rect.position + Vector2(3.0, 3.0), Color(color.lightened(0.45), 0.85))
		# Angekündigt: unten rechts auf dunklem Grund das Zeichen der neuen Bewertung in ihrer Farbe
		if not coming.is_empty() and not evolved:
			var next := int(coming[k])
			var box := Rect2(rect.end - Vector2(11.0, 11.0), Vector2(10.0, 10.0))
			draw_rect(box, Color(0.06, 0.06, 0.1, 0.8))
			_outline(lines, tints, box, Color(COLORS[next], 0.95))
			_symbol(lines, tints, next, box.position + Vector2(2.0, 1.0), Color(COLORS[next].lightened(0.3), 1.0))
	# Leiste über dem Raster: läuft bis zur nächsten Bewertung
	var size := cell_size()
	var grid := Rect2(center - Vector2.ONE * side * 0.5 * size, Vector2.ONE * side * size)
	var share := clampf(1.0 - timer / maxf(0.01, beat()), 0.0, 1.0)
	var bar := grid.position + Vector2(1.0, -3.0)
	_add(lines, tints, bar, bar + Vector2((grid.size.x - 2.0) * share, 0.0), Color(1.0, 0.95, 0.8, 0.7))
	draw_multiline_colors(lines, tints, 1.0)


## Zeichen einer Farbe ab der Ecke at (etwa 7 × 8 Pixel): Rot Ausrufezeichen, Gelb Welle, Grün Haken.
static func _symbol(lines: PackedVector2Array, tints: PackedColorArray, kind: int, at: Vector2, color: Color) -> void:
	match kind:
		RED:
			_add(lines, tints, at + Vector2(2.0, 0.0), at + Vector2(2.0, 4.0), color)
			_add(lines, tints, at + Vector2(2.0, 6.0), at + Vector2(2.0, 7.0), color)
		YELLOW:
			var w := at + Vector2(0.0, 4.0)
			_add(lines, tints, w, w + Vector2(2.0, -2.0), color)
			_add(lines, tints, w + Vector2(2.0, -2.0), w + Vector2(4.0, 0.0), color)
			_add(lines, tints, w + Vector2(4.0, 0.0), w + Vector2(6.0, -2.0), color)
		GREEN:
			_add(lines, tints, at + Vector2(0.0, 4.0), at + Vector2(2.0, 6.0), color)
			_add(lines, tints, at + Vector2(2.0, 6.0), at + Vector2(6.0, 1.0), color)


static func _add(lines: PackedVector2Array, tints: PackedColorArray, from: Vector2, to: Vector2, color: Color) -> void:
	lines.append(from)
	lines.append(to)
	tints.append(color)


static func _outline(lines: PackedVector2Array, tints: PackedColorArray, rect: Rect2, color: Color) -> void:
	var a := rect.position
	var b := Vector2(rect.end.x, rect.position.y)
	var c := rect.end
	var d := Vector2(rect.position.x, rect.end.y)
	_add(lines, tints, a, b, color)
	_add(lines, tints, b, c, color)
	_add(lines, tints, c, d, color)
	_add(lines, tints, d, a, color)


## Diagonale Schraffur im Feld: count Linien von unten links nach oben rechts.
static func _hatch(lines: PackedVector2Array, tints: PackedColorArray, rect: Rect2, color: Color, count: int) -> void:
	var s := rect.size.x
	for n in count:
		var t := (n + 1.0) / (count + 1.0) * 2.0 * s
		var from := rect.position + (Vector2(0.0, t) if t <= s else Vector2(t - s, s))
		var to := rect.position + (Vector2(t, 0.0) if t <= s else Vector2(s, t - s))
		_add(lines, tints, from, to, color)
