class_name Standup
extends Weapon
## Daily Stand-up (Ilse, Agile Coach): ein Sog-Feld mit Knall. Im Takt der Abklingzeit ruft Ilse die dichteste Gruppe in
## Sicht (LOOK) zum Daily: Dort, wo sie steht (Schwerpunkt der Gegner in der besten Richtung, wie Weapon.crowd_direction),
## entsteht ein Kreis mit Radius FIELD (mal Fläche). Wer darin steht, bleibt fast stehen und wird sanft zur Mitte gezogen
## (Enemies.add_pull: PULL Pixel je Sekunde am Rand, Elite mal 1 − resist kaum, Bosse, Gelenkte und Formationen nie). Nach
## FUSE Sekunden ist das Daily vorbei, „Weiter geht's!“: Knall mit Schaden und etwas Rückstoß für alle im Kreis. Stufen:
## Schaden, Fläche, Abklingzeit; Gegenstände wie sonst (Zweiter Monitor ein Kreis mehr, Admin-Rechte Schaden, Tastatur
## Abklingzeit, RAM-Upgrade größerer Kreis). Die Dauer bleibt FUSE (die Timebox ist heilig, Uptime ändert nichts).
##
## Mit dem RAM-Upgrade wird daraus die Retro: zwei Kreise auf einmal (an den zwei dichtesten Gruppen), und der Knall wächst
## mit der Zahl der Gefangenen (Finance Bros im Kreis, wenn es knallt): je Gefangenem PER_CAUGHT mehr Schaden und GROW mehr
## Radius, höchstens CAUGHT_MAX zählen.
##
## Lesbarkeit (großer Effekt): Der Kreis liegt am Boden als ruhige Scheibe mit klarer Kante, die Striche am Rand füllen
## sich wie ein Zeiger im Uhrzeigersinn (so sieht man, wann es knallt), Sog-Striche wandern gleichmäßig zur Mitte (Bewegung,
## kein Blinken), in der Mitte eine Stoppuhr; die letzten WARN Sekunden wird alles einmal kräftiger (ein Wechsel, kein
## Flackern). Der Knall (Stern und Ring, BOOM_TIME) auf einem einmal angelegten Kindknoten über den Figuren. Gezeichnet mit
## einer Scheibe je Kreis (höchstens MAX_FIELDS), alle Striche in einem draw_multiline_colors, Stoppuhr und Stern aus
## items.png; keine Knoten je Bild.
##
## Online-Koop: Der Server zieht und trifft; Gäste rechnen die Kreise nur fürs Auge mit denselben Regeln aus dem Abbild der
## Gegner (Enemies.hit trifft dort nicht, add_pull setzen sie nicht), wie Haftnotiz-Minen und Phishing-Mail. Der Spielstand
## überträgt keine Kreise; wer später beitritt, beginnt den Takt bei sich. Kein Zufall aus game.rng außer Ilses Sprüchen.

## Erste Werte (Waffenlabor gegen Haftnotiz-Minen und Tacker, docs/balancing.md, „Ilse und das Daily Stand-up“)
const BASE := {"damage": 30.0, "cooldown": 3.6, "amount": 1, "area": 1.0, "knock": 12.0}
const UPGRADES := [{"damage": 8.0}, {"area": 0.2}, {"cooldown": -0.3}, {"damage": 10.0}, {"area": 0.15}, {"cooldown": -0.3},
	{"damage": 12.0, "area": 0.15}]
const EVOLVED := {"damage": 66.0, "cooldown": 2.8, "amount": 2, "area": 1.5, "knock": 16.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Kreis", "Kreise", "circle", "circles", "círculo", "círculos", "个圈", "个圈", "roda", "rodas", "サークル", "サークル"]
## Radius des Kreises (Pixel, mal Fläche); Sog am Rand (Pixel je Sekunde); so weit sieht Ilse nach einer Gruppe; so nahe
## an ihr liegt die Mitte höchstens (sonst zöge der Kreis die Horde auf sie)
const FIELD := 44.0
const PULL := 55.0
const LOOK := 170.0
const NEAREST := 30.0
## So lange dauert das Daily (Sekunden), die letzten WARN davon wird der Kreis kräftiger
const FUSE := 3.0
const WARN := 0.6
## Ohne Gruppe in Sicht: so bald sieht sie wieder nach
const RETRY := 0.25
## Höchstens so viele Kreise zugleich (die ältesten knallen zuerst)
const MAX_FIELDS := 6
## Retro: je Gefangenem so viel mehr Schaden und Radius des Knalls, höchstens so viele zählen
const PER_CAUGHT := 0.08
const GROW := 0.025
const CAUGHT_MAX := 12
## Ein weiterer Kreis (Zweiter Monitor, Retro) nicht in dieselbe Richtung: so viele Richtungen (von AIM_SECTORS) Abstand
const APART := 3
## Knall: so lange zu sehen, höchstens so viele zugleich
const BOOM_TIME := 0.35
const BOOMS := 8
## Striche am Rand, Sog-Striche je Kreis und ihr Tempo (Durchläufe je Sekunde von außen nach innen)
const DASHES := 24
const STREAKS := 8
const STREAK_PACE := 0.7
## Senfgelb wie Ilses Strickjacke; Retro in Lila (Moderationskarten)
const MUSTARD := Color(0.93, 0.72, 0.18)
const RETRO := Color(0.72, 0.52, 1.0)
## Was Ilse ab und zu sagt (der erste Spruch einer Runde ist START), was nach einem vollen Knall über dem Kreis steht (höchstens
## alle SHOUT_EVERY Sekunden, ab SHOUT_FROM Gefangenen)
const START := "Alle mal kurz in den Kreis!"
const LINES := ["Was hast du gestern geschafft?", "Gibt es Blocker?", "Das nehmen wir offline.",
	"Bitte nur ein Satz pro Person."]
const SHOUT := "Weiter geht's!"
const SHOUT_EVERY := 9.0
const SHOUT_FROM := 5

## Kreise: Mitte, Radius, Alter; belegt sind die ersten fields
var field_x := PackedFloat32Array()
var field_y := PackedFloat32Array()
var field_r := PackedFloat32Array()
var field_age := PackedFloat32Array()
var fields := 0
## Knall als Ringpuffer: Lage, Alter, Radius
var boom_x := PackedFloat32Array()
var boom_y := PackedFloat32Array()
var boom_t := PackedFloat32Array()
var boom_r := PackedFloat32Array()
var boom_next := 0
## Gefangene beim letzten Knall (Tests, Figurenfoto)
var last_caught := 0
## Puffer fürs Zielen und Zeichnen (wachsen nur, nicht je Bild neu)
var _weight := PackedFloat32Array()
var _sum_x := PackedFloat32Array()
var _sum_y := PackedFloat32Array()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()
var talk := 3.0
var said_start := false
var shout_at := -99.0
## Der Knall über den Figuren (die Kreise liegen am Boden darunter): ein Kindknoten, einmal angelegt
var over := Node2D.new()
var _booming := false


func _init() -> void:
	ground = true
	# Am Boden (Game.under, z −5) plus 10: über den Gegnern, unter den Schadenszahlen
	over.z_index = 10
	add_child(over)
	over.draw.connect(_draw_booms)
	field_x.resize(MAX_FIELDS)
	field_y.resize(MAX_FIELDS)
	field_r.resize(MAX_FIELDS)
	field_age.resize(MAX_FIELDS)
	boom_x.resize(BOOMS)
	boom_y.resize(BOOMS)
	boom_t.resize(BOOMS)
	boom_r.resize(BOOMS)
	boom_t.fill(99.0)
	_weight.resize(AIM_SECTORS)
	_sum_x.resize(AIM_SECTORS)
	_sum_y.resize(AIM_SECTORS)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Radius eines neuen Kreises (Pixel).
func radius() -> float:
	return FIELD * area()


func update(dt: float) -> void:
	var live := not game.replica
	timer -= dt
	if timer <= 0.0:
		timer = cooldown() if _call() else RETRY
	var enemies := game.enemies
	var k := 0
	while k < fields:
		field_age[k] += dt
		if field_age[k] >= FUSE:
			_blast(k)
			continue
		# Der Server zieht (Gäste sehen die Gegner im Abbild zusammenrücken)
		if live:
			enemies.add_pull(field_x[k], field_y[k], field_r[k], PULL)
		k += 1
	var booming := false
	for n in BOOMS:
		if boom_t[n] < BOOM_TIME:
			boom_t[n] += dt
			booming = true
	if booming or _booming:
		over.queue_redraw()
	_booming = booming
	_chat(dt)
	queue_redraw()


## Zum Daily rufen: je Kreis (amount) die dichteste Gruppe in Sicht, die nicht schon einen hat. Liefert, ob ein Kreis
## entstand.
func _call() -> bool:
	var enemies := game.enemies
	var p := holder.position
	var found := enemies.query_circle(p.x, p.y, LOOK, false)
	if found.is_empty():
		return false
	_weight.fill(0.0)
	_sum_x.fill(0.0)
	_sum_y.fill(0.0)
	# Gewicht je Richtung wie Weapon.crowd_direction (nähere zählen mehr), dazu die Lage für den Schwerpunkt
	for slot in found:
		var ox := enemies.px[slot] - p.x
		var oy := enemies.py[slot] - p.y
		var d := sqrt(ox * ox + oy * oy)
		if d < 0.5:
			continue
		var w := 1.0 + (1.0 - minf(1.0, d / LOOK))
		var s := posmod(roundi(atan2(oy, ox) / TAU * AIM_SECTORS), AIM_SECTORS)
		_weight[s] += w
		_sum_x[s] += ox * w
		_sum_y[s] += oy * w
	var taken: Array[int] = []
	var r := radius()
	for n in maxi(1, amount()):
		var best := -1
		var best_score := 0.0
		for s in AIM_SECTORS:
			var close := false
			for t in taken:
				var gap := absi(s - t)
				close = close or mini(gap, AIM_SECTORS - gap) < APART
			if close:
				continue
			var score := _weight[s] + 0.5 * (_weight[(s + 1) % AIM_SECTORS] + _weight[(s + AIM_SECTORS - 1) % AIM_SECTORS])
			if score > best_score:
				best_score = score
				best = s
		if best < 0:
			break
		taken.append(best)
		var left := (best + AIM_SECTORS - 1) % AIM_SECTORS
		var right := (best + 1) % AIM_SECTORS
		var w := _weight[best] + _weight[left] + _weight[right]
		var at := Vector2(_sum_x[best] + _sum_x[left] + _sum_x[right], _sum_y[best] + _sum_y[left] + _sum_y[right]) / w
		# Nicht auf Ilse selbst: die Mitte mindestens NEAREST weit weg
		if at.length() < NEAREST:
			at = Vector2.from_angle(TAU * best / AIM_SECTORS) * NEAREST
		_open(p + at, r)
	if taken.is_empty():
		return false
	Sfx.play("ding", 1.3, -12.0)
	return true


func _open(at: Vector2, r: float) -> void:
	if fields == MAX_FIELDS:
		_blast(0)
	field_x[fields] = at.x
	field_y[fields] = at.y
	field_r[fields] = r
	field_age[fields] = 0.0
	fields += 1


## Das Daily k ist vorbei: Knall für alle im Kreis (Retro: größer und härter mit jedem Gefangenen), der Kreis ist weg.
func _blast(k: int) -> void:
	var enemies := game.enemies
	var cx := field_x[k]
	var cy := field_y[k]
	var r := field_r[k]
	var caught := enemies.query_circle(cx, cy, r, false).size()
	last_caught = caught
	var counted := mini(caught, CAUGHT_MAX)
	var hit_damage := damage()
	if evolved:
		hit_damage *= 1.0 + PER_CAUGHT * counted
		r *= 1.0 + GROW * counted
	var push := knock()
	for slot in enemies.query_circle(cx, cy, r):
		enemies.hit(slot, hit_damage, source, cx, cy, push, 0.0)
	boom_x[boom_next] = cx
	boom_y[boom_next] = cy
	boom_t[boom_next] = 0.0
	boom_r[boom_next] = r
	boom_next = (boom_next + 1) % BOOMS
	Sfx.play("boom", 1.4 if evolved else 1.7, -10.0)
	if not game.replica and caught >= SHOUT_FROM and game.time - shout_at >= SHOUT_EVERY:
		shout_at = game.time
		game.effects.text(cx, cy - r * 0.5, Lang.t(SHOUT), RETRO.lightened(0.3) if evolved else MUSTARD.lightened(0.3))
	# Herausnehmen, die Reihenfolge der anderen bleibt
	for n in range(k, fields - 1):
		field_x[n] = field_x[n + 1]
		field_y[n] = field_y[n + 1]
		field_r[n] = field_r[n + 1]
		field_age[n] = field_age[n + 1]
	fields -= 1


## Ab und zu ein Spruch über Ilse. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		var words := START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), MUSTARD.lightened(0.35))


func _draw() -> void:
	if fields == 0:
		return
	var tint := RETRO if evolved else MUSTARD
	_lines.resize(0)
	_colors.resize(0)
	for k in fields:
		var c := Vector2(field_x[k], field_y[k])
		var r := field_r[k]
		var age := field_age[k]
		var late := age >= FUSE - WARN
		# Ruhige Scheibe mit klarer Kante (ohne Kantenglättung); die letzten WARN Sekunden einmal kräftiger
		draw_circle(c, r, Color(tint, 0.2 if late else 0.11), true, -1.0, false)
		# Striche am Rand: gefüllt im Uhrzeigersinn von oben, so weit das Daily schon läuft
		var done := int(age / FUSE * DASHES)
		for n in DASHES:
			var a0 := -PI * 0.5 + TAU * n / DASHES
			var a1 := a0 + TAU / DASHES * 0.6
			_lines.append(c + Vector2.from_angle(a0) * r)
			_lines.append(c + Vector2.from_angle(a1) * r)
			var color := Color(tint, 0.95) if n < done else Color(tint, 0.35)
			if late:
				color = Color(1.0, 0.95, 0.8, 0.95)
			_colors.append(color)
		# Sog: Striche wandern gleichmäßig von der Kante zur Mitte, außen kräftig, innen blass
		for n in STREAKS:
			var share := fposmod(age * STREAK_PACE + float(n) / STREAKS, 1.0)
			var at := r * (1.0 - share * 0.75)
			var dir := Vector2.from_angle(TAU * (n + 0.5) / STREAKS + 0.4 * (k + 1))
			_lines.append(c + dir * at)
			_lines.append(c + dir * maxf(0.0, at - 7.0))
			_colors.append(Color(tint.lightened(0.4), 0.55 * (1.0 - share)))
	draw_multiline_colors(_lines, _colors, 2.0)
	var items := Art.ITEMS
	var watch := Art.item_rect("standup_uhr")
	for k in fields:
		var color := Color(1.0, 0.85, 0.85) if field_age[k] >= FUSE - WARN else Color.WHITE
		draw_texture_rect_region(items, Rect2(field_x[k] - 8.0, field_y[k] - 8.0, 16.0, 16.0), watch, color)


## Knall über den Figuren (auf over): heller Stern in der Mitte, ein Ring läuft bis an den Rand (dorthin, wo er trifft).
func _draw_booms() -> void:
	var items := Art.ITEMS
	var flash := Art.item_rect("notiz_knall")
	var tint := RETRO if evolved else MUSTARD
	_lines.resize(0)
	_colors.resize(0)
	for k in BOOMS:
		var age := boom_t[k]
		if age >= BOOM_TIME:
			continue
		var share := age / BOOM_TIME
		var fade := 1.0 - share * share
		var center := Vector2(boom_x[k], boom_y[k])
		var half := 10.0 * (2.0 - share) * clampf(boom_r[k] / FIELD, 1.0, 2.0)
		over.draw_texture_rect_region(items, Rect2(center.x - half, center.y - half, half * 2.0, half * 2.0), flash,
			Color(1.0, 1.0, 1.0, fade))
		var out := boom_r[k] * (0.4 + 0.6 * sqrt(share))
		var color := Color(tint.lightened(0.3), fade)
		for n in DASHES:
			_lines.append(center + Vector2.from_angle(TAU * n / DASHES) * out)
			_lines.append(center + Vector2.from_angle(TAU * (n + 1) / DASHES) * out)
			_colors.append(color)
	if not _lines.is_empty():
		over.draw_multiline_colors(_lines, _colors, 3.0)
