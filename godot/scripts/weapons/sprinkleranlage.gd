class_name Sprinkleranlage
extends Weapon
## Sprinkleranlage (Okan, Haustechnik): Unter der Decke sitzen Sprinkler in einem festen Raster (GRID Pixel, an jeder Stelle
## der Welt gleich). Im Takt der Abklingzeit öffnet Okan so viele Köpfe, wie die Waffe Geschosse hat, und zwar dort, wo im
## Umkreis RANGE die meisten Finance Bros stehen (je Gegner zählt der nächste Kopf, dessen Regen ihn erreicht, _count; bei
## Gleichstand der nähere).
## Ein offener Kopf regnet SPRAY Sekunden (mal Wirkdauer) auf einen Kreis (RADIUS mal Fläche): Im Takt tick() (nie unter
## TICK_MIN, also höchstens knapp 3 Treffer je Sekunde und Gegner) nimmt jeder darin Schaden und läuft langsamer
## (Enemies.slowed wie die gelben Felder der Risikomatrix, mal resist, SLOW_LINGER nach dem letzten Takt). Öffnet Okan einen
## Kopf, der schon regnet, läuft der weiter. Stufen: Schaden, Köpfe, Wirkdauer, Fläche, Takt; Gegenstände wie sonst.
##
## Mit dem RAM-Upgrade wird daraus die Löschübung: ganze Räume auf einmal (je Geschoss ein Block aus ROOM × ROOM Köpfen um
## die dichteste Stelle), im schnelleren Takt. Je Kopf trifft sie schwächer als Stufe 8 und bremst nur halb so stark
## (Enemies.soaked, SOAK_PACE): Okan war damit sonst klar die stärkste Figur (docs/balancing.md, „Okan, Greta und Mia“).
##
## Metaverse, Reality Shift: Gegner der anderen Ebene zählen nicht für die Wahl der Köpfe und werden weder gebremst noch
## getroffen (Enemies.phased wie bei der Toner-Spur).
##
## Lesbarkeit: Unter jedem offenen Kopf eine Pfütze (Bild aus dem Atlas, wächst kurz an, verblasst am Ende), darüber fallen
## Tropfen von der Decke (Lage und Takt aus einer festen Formel je Kopf, kein Zufall; die Lage beim Öffnen berechnet),
## oben der Kopf selbst. Pfützen und Köpfe sind Bilder aus einer Textur (bündelt), die Tropfen ein draw_multiline_colors.
##
## Kein Zufall aus game.rng außer Okans Sprüchen. Online-Koop: Gäste öffnen die Köpfe nach denselben Regeln aus den Gegnern
## im Abbild (nur fürs Auge, kann um einen Kopf abweichen), nur der Server trifft und bremst. Nichts im Spielstand.

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Okan, Greta und Mia“)
const BASE := {"damage": 6.0, "cooldown": 2.2, "amount": 1, "area": 1.0, "duration": 1.0, "tick": 0.5}
const UPGRADES := [{"damage": 3.0}, {"amount": 1}, {"duration": 0.25}, {"damage": 3.0, "area": 0.15}, {"tick": -0.1},
	{"amount": 1}, {"damage": 4.0, "duration": 0.25}]
const EVOLVED := {"damage": 7.5, "cooldown": 2.6, "amount": 1, "area": 1.25, "duration": 1.4, "tick": 0.36, "room": 1.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch, Chinesisch, Portugiesisch und Japanisch
const WORDS := ["Sprinkler", "Sprinkler", "sprinkler", "sprinklers", "rociador", "rociadores", "个喷头", "个喷头",
	"sprinkler", "sprinklers", "スプリンクラー", "スプリンクラー"]
## Abstand der Köpfe im Raster (Pixel), so weit sucht Okan nach Gegnern (Pixel), Regenkreis (Pixel, mal Fläche), so lange
## regnet ein Kopf (Sekunden, mal Wirkdauer), Takt nie darunter, so lange bremst es nach dem letzten Takt
const GRID := 64.0
const RANGE := 160.0
const RADIUS := 30.0
const SPRAY := 3.0
const TICK_MIN := 0.34
const SLOW_LINGER := 0.5
## Löschübung: Block aus ROOM × ROOM Köpfen je Geschoss
const ROOM := 3
## Wertung einer Stelle: Gegner im Block mal so viel plus die unter dem mittleren Kopf (so viele stehen nie unter einem)
const CENTER_WEIGHT := 4096
## Höchstens so viele Köpfe offen (Felder fest angelegt). Die Löschübung mit zwei Stufen Zweiter Monitor öffnet 27 je
## Salve, und die Köpfe der letzten regnen noch (4,2 s mal Wirkdauer gegen 2,6 s mal Tastatur): 64 reichen für zwei volle
## Salven. Sind alle belegt, weicht der Kopf, der am kürzesten noch regnet (_start), die neue Salve öffnet also immer ganz.
const HEADS := 64
## Suchfenster: so viele Köpfe je Richtung um den Kopf über Okan (deckt RANGE + RADIUS ab)
const REACH := 3
const SIDE := REACH * 2 + 1
## Zeichnen: Tropfen je Kopf, Fallhöhe (Pixel), Tropfen je Sekunde Fall, Länge eines Tropfens
const DROPS := 6
const FALL := 34.0
const DROP_RATE := 1.7
const DROP_LENGTH := 4.0
## Farben: Wasser, Schaum der Löschübung
const WATER := Color(0.55, 0.78, 1.0)
const FOAM := Color(0.92, 0.96, 1.0)
## Was Okan ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt DRILL_START)
const START := "Ich schau mir das mal an."
const DRILL_START := "Achtung, Löschübung!"
const LINES := ["Das ist nur Kondenswasser.", "Wer hat am Thermostat gedreht?", "Steht so nicht im Wartungsplan.",
	"Bitte nicht an die Rohre fassen."]

## Offene Köpfe: Lage im Raster, wie lange sie noch regnen und wie lange sie schon regnen; Zahl der offenen
var head_gx := PackedInt32Array()
var head_gy := PackedInt32Array()
var head_left := PackedFloat32Array()
var head_age := PackedFloat32Array()
var heads := 0
## Feste Lage der Tropfen je offenem Kopf (DROPS je Kopf, quer und längs, 0 bis 1): beim Öffnen einmal aus der Formel
## (drop_spot), nicht in jedem Bild (Review PR #68, Leistung im Browser); nur die Fallphase ändert sich je Bild
var drop_a := PackedFloat32Array()
var drop_b := PackedFloat32Array()
## Uhr der Waffe (Summe der dt, für die Tropfen) und Zeit bis zum nächsten Takt
var clock := 0.0
var beat := 0.0
## Tests und Figurenfoto: geöffnete Köpfe, Takte und Treffer in dieser Runde
var opened := 0
var ticks := 0
var soaks := 0
## Tests: so oft suchte _count die Nachbarn ab (nur, wenn der Kopf über einem Gegner außer Reichweite liegt)
var searches := 0
var talk := 4.0
var said_start := false
## Suchfenster: Gegner je Kopf (wiederverwendet), Getroffene eines Takts (Platz → Kennung), Zeichenpuffer
var _counts := PackedInt32Array()
var _done := PackedInt32Array()
var _marked := PackedInt32Array()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init() -> void:
	ground = true
	head_gx.resize(HEADS)
	head_gy.resize(HEADS)
	head_left.resize(HEADS)
	head_age.resize(HEADS)
	drop_a.resize(HEADS * DROPS)
	drop_b.resize(HEADS * DROPS)
	_counts.resize(SIDE * SIDE)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


## Die Wirkdauer ist hier ein Faktor (SPRAY mal Wirkdauer): als Anteil ausweisen, nicht in Sekunden.
static func describe(next_level: int) -> String:
	return Weapon.describe_delta(Weapon.duration_as_share(UPGRADES[next_level - 2]), WORDS)


## Regenkreis eines Kopfs (Pixel).
func radius() -> float:
	return RADIUS * area()


## So lange regnet ein Kopf (Sekunden).
func spray_time() -> float:
	return SPRAY * duration()


## Takt der Treffer (Sekunden; Mech. Tastatur und Stufen schneller, nie unter TICK_MIN).
func tick() -> float:
	return maxf(TICK_MIN, float(stats.get("tick", BASE["tick"])) * holder.cooldown)


## Löschübung: ganze Räume statt einzelner Köpfe?
func rooms() -> bool:
	return float(stats.get("room", 0.0)) > 0.0


## Mitte eines Kopfs in der Welt.
static func head_at(gx: int, gy: int) -> Vector2:
	return Vector2(gx * GRID, gy * GRID)


## Feste Lage von Tropfen n unter dem Kopf gx, gy (quer, längs; je 0 bis 1): eine feste Formel, kein Zufall.
static func drop_spot(gx: int, gy: int, n: int) -> Vector2:
	var seed_value := float(gx * 127 + gy * 311)
	return Vector2(fposmod(sin(seed_value + n * 12.9898) * 43758.5453, 1.0),
		fposmod(sin(seed_value * 0.7 + n * 78.233) * 24634.6345, 1.0))


func update(dt: float) -> void:
	clock += dt
	for k in heads:
		head_left[k] -= dt
		head_age[k] += dt
	var k := 0
	while k < heads:
		if head_left[k] <= 0.0:
			heads -= 1
			head_gx[k] = head_gx[heads]
			head_gy[k] = head_gy[heads]
			head_left[k] = head_left[heads]
			head_age[k] = head_age[heads]
			for n in DROPS:
				drop_a[k * DROPS + n] = drop_a[heads * DROPS + n]
				drop_b[k * DROPS + n] = drop_b[heads * DROPS + n]
			continue
		k += 1
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		_open()
	beat -= dt
	if beat <= 0.0:
		beat = tick()
		if not game.replica and heads > 0:
			_spray()
	if not game.replica:
		_chat(dt)
	queue_redraw()


## Köpfe öffnen: Gegner im Umkreis nach dem Kopf zählen, unter dem sie stehen, dann die besten Stellen (bei der Löschübung
## die besten Blöcke aus ROOM × ROOM). Ohne Gegner im Umkreis bleibt alles zu.
func _open() -> void:
	var enemies := game.enemies
	var p := holder.position
	var cx := roundi(p.x / GRID)
	var cy := roundi(p.y / GRID)
	_counts.fill(0)
	var any := false
	var layer := game.bosses.shift_layer()
	# Auf beiden Seiten dieselbe Abfrage: Das Abbild baut sein Raster in Enemies.replica_frame vor den Waffen, und
	# query_circle übergeht Abgeworbene wie beim Server (Review PR #68)
	var single := not rooms()
	for slot in enemies.query_circle_wide(p.x, p.y, RANGE + radius(), false):
		any = _count(slot, p, cx, cy, layer, single) or any
	if not any:
		return
	var span := ROOM / 2 if rooms() else 0
	var picks := amount()
	var used := 0
	for n in picks:
		# Beste Stelle: am meisten Gegner (im Block), bei Gleichstand die mit mehr Gegnern unter dem mittleren Kopf (der
		# Raum steht um die Gruppe, nicht neben ihr), dann die nähere, dann die erste im Fenster
		var best := -1
		var best_score := 0
		var best_far := INF
		for cell in SIDE * SIDE:
			var hx := cell % SIDE
			var hy := cell / SIDE
			var score := 0
			for oy in range(-span, span + 1):
				for ox in range(-span, span + 1):
					var x := hx + ox
					var y := hy + oy
					if x >= 0 and y >= 0 and x < SIDE and y < SIDE:
						score += _counts[y * SIDE + x]
			if score <= 0:
				continue
			score = score * CENTER_WEIGHT + _counts[cell]
			var far := head_at(cx + hx - REACH, cy + hy - REACH).distance_squared_to(p)
			if far > RANGE * RANGE:
				continue
			if score > best_score or (score == best_score and far < best_far):
				best = cell
				best_score = score
				best_far = far
		if best < 0:
			break
		var gx := cx + best % SIDE - REACH
		var gy := cy + best / SIDE - REACH
		for oy in range(-span, span + 1):
			for ox in range(-span, span + 1):
				_start(gx + ox, gy + oy)
				# Gezählte Gegner dieser Stelle nicht noch einmal werten: das nächste Geschoss geht woandershin
				var x := best % SIDE + ox
				var y := best / SIDE + oy
				if x >= 0 and y >= 0 and x < SIDE and y < SIDE:
					_counts[y * SIDE + x] = 0
		used += 1
	if used > 0:
		Sfx.play("flut" if rooms() else "waesche", 1.4, -12.0)


## Einen Gegner dem Kopf zuzählen, der ihn beregnet: dem nächsten, dessen Regenkreis ihn berührt (wie _spray: Abstand
## höchstens Regenradius plus sein Radius; bei gleichem Abstand der, unter dem er steht, sonst der erste in der Suche). Einzelne Köpfe (single) nur unter
## den erreichbaren (RANGE von Okan); die Löschübung zählt jeden, ihr Block um einen erreichbaren Kopf beregnet ihn mit.
## false: von keinem beregnet, außerhalb des Suchfensters oder auf der anderen Ebene. Vorher zählte der Kopf, unter dem
## er steht, auch wenn sein Regen ihn nicht erreicht (in der Ecke des Rasters, Stufe 1), und am Rand der Reichweite
## keiner (Review PR #68, 9. und 10. Codex-Durchgang).
func _count(slot: int, p: Vector2, cx: int, cy: int, layer: int, single: bool) -> bool:
	var enemies := game.enemies
	if layer >= 0 and enemies.phased(slot, layer):
		return false
	var gx := roundi(enemies.px[slot] / GRID)
	var gy := roundi(enemies.py[slot] / GRID)
	var at := Vector2(enemies.px[slot], enemies.py[slot])
	var wet := radius() + enemies.radius[slot]
	var pick_x := gx
	var pick_y := gy
	# Der Kopf, unter dem er steht (roundi), ist der nächste: Erreicht sein Regen ihn nicht, erreicht ihn keiner. Ist er
	# erreichbar (oder zählt jeder, Löschübung), nimmt er ihn; nur sonst die Nachbarn absuchen (11. Codex-Durchgang)
	var own := head_at(gx, gy)
	if own.distance_squared_to(at) > wet * wet:
		return false
	if single and own.distance_squared_to(p) > RANGE * RANGE:
		searches += 1
		var span := ceili(wet / GRID)
		var best_d2 := INF
		for oy in range(-span, span + 1):
			for ox in range(-span, span + 1):
				var head := head_at(gx + ox, gy + oy)
				if head.distance_squared_to(p) > RANGE * RANGE:
					continue
				var d2 := head.distance_squared_to(at)
				if d2 <= wet * wet and d2 < best_d2:
					best_d2 = d2
					pick_x = gx + ox
					pick_y = gy + oy
		if best_d2 == INF:
			return false
	var hx := pick_x - cx + REACH
	var hy := pick_y - cy + REACH
	if hx < 0 or hy < 0 or hx >= SIDE or hy >= SIDE:
		return false
	_counts[hy * SIDE + hx] += 1
	return true


## Einen Kopf öffnen (läuft er schon, regnet er von vorn). Sind alle HEADS belegt, ersetzt er den, der am kürzesten noch
## regnet (bei Gleichstand den ersten).
func _start(gx: int, gy: int) -> void:
	var span := spray_time()
	for k in heads:
		if head_gx[k] == gx and head_gy[k] == gy:
			head_left[k] = maxf(head_left[k], span)
			return
	var at := heads
	if heads >= HEADS:
		at = 0
		for k in range(1, heads):
			if head_left[k] < head_left[at]:
				at = k
	else:
		heads += 1
	head_gx[at] = gx
	head_gy[at] = gy
	head_left[at] = span
	head_age[at] = 0.0
	for n in DROPS:
		var spot := drop_spot(gx, gy, n)
		drop_a[at * DROPS + n] = spot.x
		drop_b[at * DROPS + n] = spot.y
	opened += 1


## Ein Takt: Jeder unter einem offenen Kopf nimmt Schaden und wird langsamer (die Löschübung bremst milder), je Gegner
## einmal je Takt (auch unter zwei Köpfen). Eine Abfrage je Kopf. Gegner der anderen Ebene (Reality Shift) nie.
func _spray() -> void:
	ticks += 1
	var enemies := game.enemies
	var r := radius()
	var hurt := damage()
	# Die Sperre (nach game.time) nur knapp unter dem halben Takt: Beim Verlassen eines Latenzfelds holt die Waffe gestaute
	# Takte mit doppeltem Tempo nach (LatencyRule, weapon_pace höchstens 2), die sonst an ihr scheiterten. Doppelt trifft
	# trotzdem keiner, das verhindert _done je Takt (Review PR #68)
	var lock := maxf(0.05, tick() * 0.5 - 0.02)
	var until := game.time + SLOW_LINGER
	var serial := enemies.serial
	var layer := game.bosses.shift_layer()
	var mild := rooms()
	if _done.size() != Enemies.CAP:
		_done.resize(Enemies.CAP)
		_done.fill(-1)
	var marked := 0
	for k in heads:
		# Metaverse: im Abbild nächst der Bildmitte, dort stehen die Gegner (Okan kann durchs Portal gegangen sein)
		var at := near_view(head_at(head_gx[k], head_gy[k]))
		# Auch außerhalb des Gegnerrasters: Köpfe bleiben stehen, wenn Okan weiterläuft (Review PR #68)
		for slot in enemies.query_circle_wide(at.x, at.y, r, false):
			if _done[slot] == serial[slot] or (layer >= 0 and enemies.phased(slot, layer)):
				continue
			_done[slot] = serial[slot]
			if marked == _marked.size():
				_marked.resize(marked + 64)
			_marked[marked] = slot
			marked += 1
			if mild:
				enemies.soaked[slot] = maxf(enemies.soaked[slot], until)
			else:
				enemies.slowed[slot] = maxf(enemies.slowed[slot], until)
			if enemies.hit(slot, hurt, source, at.x, at.y, 0.0, lock):
				soaks += 1
	for n in marked:
		_done[_marked[n]] = -1


## Ab und zu ein Spruch über Okan. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := DRILL_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), WATER.lightened(0.3))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Am Boden: Pfützen (wachsen in der ersten Viertelsekunde an, verblassen in der letzten halben), die Köpfe oben und die
## fallenden Tropfen. Nur, was im Bild liegt.
func _draw() -> void:
	if heads == 0:
		return
	var view := game.view_rect().grow(RADIUS * 2.0 + FALL)
	var r := radius()
	var puddle := Art.item_rect("pfuetze")
	var nozzle := Art.item_rect("sprinkler")
	var tint := FOAM if evolved else WATER
	# Tropfen in einem Aufruf: Die Puffer bekommen genau die nötige Größe und werden über Indizes gefüllt (wie
	# Phishing._draw; resize auf eine ähnliche Größe legt nichts neu an, resize(0) gäbe den Speicher jedes Bild frei)
	var shown := 0
	for k in heads:
		if view.has_point(near_view(head_at(head_gx[k], head_gy[k]))):
			shown += 1
	if shown == 0:
		return
	_lines.resize(shown * DROPS * 2)
	_colors.resize(shown * DROPS)
	var seg := 0
	var drop := tint.lightened(0.2)
	for k in heads:
		var at := near_view(head_at(head_gx[k], head_gy[k]))
		if not view.has_point(at):
			continue
		var grow := clampf(head_age[k] * 4.0, 0.3, 1.0)
		var fade := clampf(head_left[k] * 2.0, 0.0, 1.0)
		var w := r * grow
		# Die Pfütze füllt ihre Zelle in der Breite (16 × 9 mittig in 16 × 16), also ein Quadrat so breit wie der Kreis
		draw_texture_rect_region(Art.ITEMS, Rect2(at - Vector2(w, w), Vector2(w * 2.0, w * 2.0)), puddle,
			Color(tint, 0.55 * fade))
		draw_texture_rect_region(Art.ITEMS, Rect2(at + Vector2(-8.0, -FALL - 10.0), Vector2(16.0, 16.0)), nozzle,
			Color(1, 1, 1, fade))
		# Tropfen: je Kopf DROPS Stück, Lage beim Öffnen festgelegt (drop_spot), fallen von der Decke bis zur Pfütze
		for n in DROPS:
			var spot := drop_a[k * DROPS + n]
			var spot2 := drop_b[k * DROPS + n]
			var fall := fposmod(clock * DROP_RATE + float(n) / DROPS + spot2, 1.0)
			var x := at.x + (spot - 0.5) * 1.6 * w
			var y := at.y + (spot2 - 0.5) * 0.9 * w - FALL * (1.0 - fall)
			_lines[seg * 2] = Vector2(x, y - DROP_LENGTH)
			_lines[seg * 2 + 1] = Vector2(x, y)
			_colors[seg] = Color(drop, 0.8 * fade)
			seg += 1
	draw_multiline_colors(_lines, _colors, 1.0)
