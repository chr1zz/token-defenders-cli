class_name Tonerspur
extends Weapon
## Toner-Spur (Malte, Druckerbeauftragter): Hinter Malte bleibt eine Spur aus heißem Toner auf seinem Laufweg liegen. Sie
## liegt LIFE Sekunden (mal Wirkdauer), dann verblasst sie von hinten. Im Takt tick() (Stufen, Mech. Tastatur; nie unter
## TICK_MIN, also höchstens knapp 3 Treffer je Sekunde und Gegner) brennt sie jeden, der auf ihr steht (je Gegner einmal, in
## der Reihenfolge der ersten Berührung; eine Abfrage je CHUNK Stücke, _burn). Die Horde läuft Malte
## hinterher, also über seine Spur; wer still steht, hat nur eine Pfütze unter den Füßen (der jüngste Punkt bleibt frisch).
## Stufen: Schaden, Wirkdauer (längere Spur), Fläche (breitere Spur), Takt; Gegenstände wie sonst. Mehr Geschosse ändern nichts.
##
## Mit Mate wird daraus der Endlosdruck: längere, breitere Spur auf Endlospapier (je Takt etwas weniger Schaden als Stufe 8), und wer darauf steht, wird
## langsamer (Enemies.slowed wie die gelben Felder der Risikomatrix, mal resist, SLOW_LINGER nach dem letzten Takt).
##
## Spur als Ringpuffer gepackter Felder (Lage, Zeitpunkt nach der Uhr der Waffe, Lücke), ein Punkt je STEP Pixel Laufweg;
## springt Malte weiter als FAR, beginnt ein neues Stück (Lücke). Gezeichnet in zwei draw_multiline_colors (Toner, Glut),
## entwickelt drei (Endlospapier darunter), verblasst mit dem Alter. Ohne Zufall (kein game.rng außer Maltes Sprüchen): Online-Gäste legen
## dieselbe Spur aus der Lage der Figur im Abbild selbst, nur der Server brennt. Nichts im Spielstand.

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Yusuf, Jannik und Malte“)
const BASE := {"damage": 9.0, "tick": 0.45, "area": 1.0, "duration": 1.0}
const UPGRADES := [{"damage": 3.0}, {"duration": 0.25}, {"area": 0.2}, {"damage": 4.0}, {"tick": -0.05},
	{"duration": 0.25}, {"damage": 5.0, "area": 0.2}]
const EVOLVED := {"damage": 18.0, "tick": 0.4, "area": 1.7, "duration": 2.0, "slow": 1.0}
## Einzahl und Mehrzahl (für „amount“, das es hier nicht gibt)
const WORDS := ["", "", "", "", "", "", "", "", "", "", "", ""]
## So lange liegt ein Stück (Sekunden, mal Wirkdauer), halbe Breite (Pixel, mal Fläche), Takt nie darunter (Sekunden)
const LIFE := 2.5
const WIDTH := 10.0
const TICK_MIN := 0.34
## Ein Punkt je STEP Pixel, Ringpuffer zu TRAIL Punkten (reicht für die entwickelte Spur bei vollem Tempo), weiter als FAR in
## einem Schritt: neues Stück
const STEP := 8.0
const TRAIL := 160
const FAR := 150.0
## Brennen: je so viele Stücke eine Abfrage der Gegner (Review PR #63, Messung in docs/balancing.md)
const CHUNK := 8
## Endlosdruck: so lange bremst die Spur nach dem letzten Takt nach
const SLOW_LINGER := 0.6
## Farben: Toner, Glut, Endlospapier
const TONER := Color(0.13, 0.12, 0.17)
const EMBER := Color(1.0, 0.45, 0.18)
const PAPER := Color(0.95, 0.94, 0.88)
## Was Malte ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt ENDLESS_START)
const START := "Toner ist nachgefüllt."
const ENDLESS_START := "Ich drucke das mal eben aus."
const LINES := ["Papierstau in Fach 2.", "Wer hat schon wieder in Farbe gedruckt?", "Bitte nicht anfassen, noch heiß.",
	"Der Drucker mag dich nicht."]

## Spur: Lage, Zeitpunkt (Uhr der Waffe), 1 = Lücke vor diesem Punkt; neuester Punkt, Zahl der Punkte
var trail_x := PackedFloat32Array()
var trail_y := PackedFloat32Array()
var trail_t := PackedFloat32Array()
var trail_gap := PackedByteArray()
var trail_head := 0
var trail_count := 0
## Uhr der Waffe (Summe der dt) und Zeit bis zum nächsten Takt
var clock := 0.0
var beat := 0.0
## Tests und Figurenfoto: Takte und Treffer in dieser Runde
var ticks := 0
var burns := 0
var talk := 4.0
var said_start := false
var _lines := PackedVector2Array()
var _colors := PackedColorArray()
var _glow := PackedColorArray()
## So viele Stücke stehen vorn in den Zeichenpuffern (_collect)
var _segs := 0
## Brennen: Anfang, Weg und Länge im Quadrat je Stück, Getroffene eines Abschnitts samt Schlüssel (wiederverwendet)
var _sx := PackedFloat32Array()
var _sy := PackedFloat32Array()
var _sdx := PackedFloat32Array()
var _sdy := PackedFloat32Array()
var _sl := PackedFloat32Array()
var _burn_slots := PackedInt32Array()
var _burn_keys := PackedFloat64Array()
var _done := PackedInt32Array()
var _marked := PackedInt32Array()
## Zeichnen (_collect): Pfütze unter dem stehenden Malte, ihre Mitte und Frische
var puddle_on := false
var puddle_spot := Vector2.ZERO
var _puddle_fresh := 0.0
## Steht Malte (seit dem letzten Schritt nicht bewegt)? Lage im letzten Schritt
var standing := false
var _was := Vector2.INF


func _init() -> void:
	ground = true
	trail_x.resize(TRAIL)
	trail_y.resize(TRAIL)
	trail_t.resize(TRAIL)
	trail_gap.resize(TRAIL)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


## Die Wirkdauer ist hier ein Faktor (FREEZE bzw. LIFE mal Wirkdauer): als Anteil ausweisen, nicht in Sekunden.
static func describe(next_level: int) -> String:
	return Weapon.describe_delta(Weapon.duration_as_share(UPGRADES[next_level - 2]), WORDS)


## So lange liegt ein Stück (Sekunden).
func life() -> float:
	return LIFE * duration()


## Halbe Breite der Spur (Pixel).
func width() -> float:
	return WIDTH * area()


## Takt des Brennens (Sekunden; Mech. Tastatur und Stufen schneller, nie unter TICK_MIN).
func tick() -> float:
	return maxf(TICK_MIN, float(stats.get("tick", BASE["tick"])) * holder.cooldown)


## Wie lang die Spur hinter Malte bei vollem Lauf ungefähr ist (Pixel, fürs Spielermodell).
func reach() -> float:
	return Player.BASE_SPEED * holder.move_mult * life()


## Bremst die Spur (Endlosdruck)?
func slows() -> bool:
	return float(stats.get("slow", 0.0)) > 0.0


func update(dt: float) -> void:
	clock += dt
	_follow()
	_expire()
	beat -= dt
	if beat <= 0.0:
		beat = tick()
		if not game.replica:
			_burn()
	if not game.replica:
		_chat(dt)
	queue_redraw()


## Spur fortschreiben: alle STEP Pixel ein Punkt; steht Malte, bleibt der jüngste frisch (Pfütze unter den Füßen).
func _follow() -> void:
	var p := holder.position
	standing = p.distance_squared_to(_was) < 0.01
	_was = p
	if trail_count == 0:
		_add(p, 1)
		return
	var last := Vector2(trail_x[trail_head], trail_y[trail_head])
	var d := p.distance_to(last)
	if d > FAR:
		_add(p, 1)
		return
	if d < STEP:
		trail_t[trail_head] = clock
		return
	var steps := int(d / STEP)
	for n in steps:
		_add(last + (p - last) * ((n + 1) * STEP / d), 0)


func _add(at: Vector2, gap: int) -> void:
	trail_head = (trail_head + 1) % TRAIL
	trail_x[trail_head] = at.x
	trail_y[trail_head] = at.y
	trail_t[trail_head] = clock
	trail_gap[trail_head] = gap
	trail_count = mini(trail_count + 1, TRAIL)


## Abgelaufene Punkte hinten weg (der älteste zuerst).
func _expire() -> void:
	var span := life()
	while trail_count > 0:
		var oldest := (trail_head - trail_count + 1 + TRAIL) % TRAIL
		if clock - trail_t[oldest] <= span:
			break
		trail_count -= 1


## Punkt n der Spur, 0 der älteste.
func _index(n: int) -> int:
	return (trail_head - trail_count + 1 + n + TRAIL * 2) % TRAIL


## Brennen: jedes Stück zwischen zwei Punkten (ohne Lücke) und das letzte bis zu Malte, je Gegner einmal je Takt.
## Getroffen wird, wer ein Stück berührt (wie Weapon.swept_hits), in der Reihenfolge der ersten Berührung (Stück, dann
## Anteil darauf). Abgefragt wird nicht je Stück (das waren bis zu 160 Rasterabfragen je Takt, die sich vielfach
## überlappten; Review PR #63), sondern je CHUNK Stücke einmal im Rechteck um sie; je Gegner dann die Stücke darin.
func _burn() -> void:
	ticks += 1
	var enemies := game.enemies
	var r := width()
	var hurt := damage()
	# Die Sperre (nach game.time) nur knapp unter dem halben Takt: Beim Verlassen eines Latenzfelds holt die Waffe gestaute
	# Takte mit doppeltem Tempo nach (LatencyRule, weapon_pace höchstens 2), die sonst an ihr scheiterten. Doppelt trifft
	# trotzdem keiner, das verhindert _done je Takt (Review PR #68)
	var lock := maxf(0.05, tick() * 0.5 - 0.02)
	var slow := slows()
	var until := game.time + SLOW_LINGER
	# Die Stücke der Reihe nach: Anfang, Weg und dessen Länge im Quadrat (als 32-Bit-Werte wie Vector2 in swept_hits, damit
	# dieselben Gegner treffen)
	var sx := _sx
	var sy := _sy
	var sdx := _sdx
	var sdy := _sdy
	var sl := _sl
	var pieces := 0
	var count := trail_count
	# Metaverse: jedes Stück in seinem Abbild nächst der Bildmitte, dort stehen die Gegner (WrapRule.apply); eine lange Spur
	# reicht sonst über die halbe Periode hinaus (Selbstprüfung PR #68); in Rack 42 und für Stücke darin nicht (Game.fold)
	var wrapped := game.wrap != null and not game.in_rack()
	var center := game.view_center()
	for n in count:
		var a := _index(n)
		var to := holder.position
		if n + 1 < count:
			var b := _index(n + 1)
			if trail_gap[b] == 1:
				continue
			to = Vector2(trail_x[b], trail_y[b])
		var from := Vector2(trail_x[a], trail_y[a])
		var path := to - from
		if wrapped:
			from = game.fold(from, center)
		if pieces == sx.size():
			for buffer in [sx, sy, sdx, sdy, sl]:
				buffer.resize(pieces + 32)
		sx[pieces] = from.x
		sy[pieces] = from.y
		sdx[pieces] = path.x
		sdy[pieces] = path.y
		sl[pieces] = path.length_squared()
		pieces += 1
	var px := enemies.px
	var py := enemies.py
	var radius := enemies.radius
	var serial := enemies.serial
	# Wer in diesem Takt schon an der Reihe war (Platz und Kennung), zählt in den nächsten Abschnitten nicht noch einmal:
	# Ein zweiter Treffer fiele ohnehin in die Sperrzeit, das Bremsen ist dasselbe
	if _done.size() != Enemies.CAP:
		_done.resize(Enemies.CAP)
		_done.fill(-1)
	var done := _done
	# Metaverse, Reality Shift: Gegner der anderen Ebene bremst und brennt die Spur nicht (Enemies.hit trifft sie ohnehin nicht)
	var layer := game.bosses.shift_layer()
	var start := 0
	var marked := 0
	while start < pieces:
		var stop := mini(start + CHUNK, pieces)
		var x0 := INF
		var y0 := INF
		var x1 := -INF
		var y1 := -INF
		for m in range(start, stop):
			x0 = minf(x0, minf(sx[m], sx[m] + sdx[m]))
			x1 = maxf(x1, maxf(sx[m], sx[m] + sdx[m]))
			y0 = minf(y0, minf(sy[m], sy[m] + sdy[m]))
			y1 = maxf(y1, maxf(sy[m], sy[m] + sdy[m]))
		# Wer ein Stück berührt, dessen Körper berührt das Rechteck um die Stücke, um die halbe Breite der Spur vergrößert
		# Auch außerhalb des Gegnerrasters: Ältere Stücke liegen mit Tempo weit hinter Malte (Review PR #68)
		var found := enemies.query_rect_wide(Rect2(x0 - r - 0.01, y0 - r - 0.01, x1 - x0 + r * 2.0 + 0.02, y1 - y0 + r * 2.0 + 0.02))
		# Je Gegner die erste Berührung in diesen Stücken; Schlüssel 2·Stück + Anteil, aufsteigend einsortiert
		var hits := 0
		for slot in found:
			if done[slot] == serial[slot] or (layer >= 0 and enemies.phased(slot, layer)):
				continue
			var cx := px[slot]
			var cy := py[slot]
			var touch := r + radius[slot]
			# Neben dem Rechteck um die Stücke (um die Reichweite vergrößert) berührt er keins
			if cx < x0 - touch or cx > x1 + touch or cy < y0 - touch or cy > y1 + touch:
				continue
			var touch2 := touch * touch
			for m in range(start, stop):
				var fx := sx[m] - cx
				var fy := sy[m] - cy
				var outside := fx * fx + fy * fy - touch2
				var t := 0.0
				if outside > 0.0:
					# Erster Schnitt der Strecke mit dem Kreis (wie swept_hits)
					var length2 := sl[m]
					if length2 < 0.0001:
						continue
					var half_b := fx * sdx[m] + fy * sdy[m]
					var disc := half_b * half_b - length2 * outside
					if disc < 0.0:
						continue
					t = (-half_b - sqrt(disc)) / length2
					if t < 0.0 or t > 1.0:
						continue
				var key := (m - start) * 2.0 + t
				if hits == _burn_slots.size():
					_burn_slots.resize(hits + 16)
					_burn_keys.resize(hits + 16)
				var at := hits
				while at > 0 and _burn_keys[at - 1] > key:
					_burn_keys[at] = _burn_keys[at - 1]
					_burn_slots[at] = _burn_slots[at - 1]
					at -= 1
				_burn_keys[at] = key
				_burn_slots[at] = slot
				hits += 1
				break
		for k in hits:
			var slot := _burn_slots[k]
			done[slot] = serial[slot]
			if marked == _marked.size():
				_marked.resize(marked + 64)
			_marked[marked] = slot
			marked += 1
			if slow:
				enemies.slowed[slot] = maxf(enemies.slowed[slot], until)
			if enemies.hit(slot, hurt, source, px[slot], py[slot], 0.0, lock):
				burns += 1
		start = stop
	# Für den nächsten Takt wieder frei (nur die gesetzten)
	for n in marked:
		done[_marked[n]] = -1


## Ab und zu ein Spruch über Malte. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := ENDLESS_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), Color(0.85, 0.85, 0.95))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Am Boden: entwickelt erst das Endlospapier (breit, hell), dann der Toner (dunkel, verblasst mit dem Alter), darüber dünn
## die Glut. Je Schicht ein draw_multiline_colors. Steht Malte auf dem jüngsten Punkt (das letzte Stück hat keine Länge),
## brennt dort eine runde Pfütze in voller Breite (_burn): je Schicht ein Kreis dazu, nur solange er steht (Review PR #63).
func _draw() -> void:
	_collect()
	var puddle := puddle_on
	var puddle_at := puddle_spot
	var puddle_fresh := _puddle_fresh
	var lined := _segs > 0
	if not (lined or puddle):
		return
	var r := width()
	var ink := 0.8 * sqrt(puddle_fresh)
	if evolved:
		if lined:
			for k in _colors.size():
				_colors[k] = Color(PAPER, _colors[k].a * 0.7)
			draw_multiline_colors(_lines, _colors, r * 2.6)
			for k in _colors.size():
				_colors[k] = Color(TONER, _colors[k].a / 0.7)
		if puddle:
			draw_circle(puddle_at, r * 1.3, Color(PAPER, ink * 0.7))
	if lined:
		draw_multiline_colors(_lines, _colors, r * 2.0)
	if puddle:
		draw_circle(puddle_at, r, Color(TONER, ink))
	if lined:
		draw_multiline_colors(_lines, _glow, maxf(1.0, r * 0.6))
	if puddle:
		draw_circle(puddle_at, maxf(1.0, r * 0.3), Color(EMBER, 0.45 * puddle_fresh * puddle_fresh))


## Was _draw zeichnet: Stücke mit Farben (Toner, Glut) und, steht Malte auf dem jüngsten Punkt, die Pfütze (puddle_on).
## Die Puffer wachsen nur (höchstens TRAIL Stücke) und werden über Indizes gefüllt; der Rest dahinter sind unsichtbare
## Stücke ohne Länge. So wird im Stillstand nichts angelegt oder freigegeben, auch nicht bei einer einzelnen Pfütze
## (Review PR #68; draw_multiline_colors zeichnet immer das ganze Feld).
func _collect() -> void:
	puddle_on = false
	_segs = 0
	var count := trail_count
	if count == 0:
		return
	if _colors.size() < count:
		_lines.resize(count * 2)
		_colors.resize(count)
		_glow.resize(count)
	var seg := 0
	var span := life()
	var wrapped := game.wrap != null and not game.in_rack()
	var center := game.view_center()
	for n in count:
		var a := _index(n)
		var from := Vector2(trail_x[a], trail_y[a])
		var to := holder.position
		if n + 1 < count:
			var b := _index(n + 1)
			if trail_gap[b] == 1:
				continue
			to = Vector2(trail_x[b], trail_y[b])
		if wrapped:
			var moved := game.fold(from, center)
			to += moved - from
			from = moved
		var gap2 := from.distance_squared_to(to)
		# Steht Malte, ist das letzte Stück (kürzer als STEP) eine Pfütze, auch wenn er nicht genau auf dem jüngsten Punkt
		# steht: Gebrannt wird um beide Enden, ein kurzer Strich zeigte nur einen Teil davon (Review PR #63)
		if gap2 < 0.25 or (n + 1 == count and standing and gap2 < STEP * STEP):
			if n + 1 == count:
				puddle_on = true
				puddle_spot = from.lerp(to, 0.5)
				_puddle_fresh = clampf(1.0 - (clock - trail_t[a]) / span, 0.0, 1.0)
			continue
		var fresh := clampf(1.0 - (clock - trail_t[a]) / span, 0.0, 1.0)
		_lines[seg * 2] = from
		_lines[seg * 2 + 1] = to
		_colors[seg] = Color(TONER, 0.8 * sqrt(fresh))
		_glow[seg] = Color(EMBER, 0.45 * fresh * fresh)
		seg += 1
	_segs = seg
	if seg == 0:
		return
	for k in range(seg, _colors.size()):
		_lines[k * 2] = Vector2.ZERO
		_lines[k * 2 + 1] = Vector2.ZERO
		_colors[k] = Color.TRANSPARENT
		_glow[k] = Color.TRANSPARENT
