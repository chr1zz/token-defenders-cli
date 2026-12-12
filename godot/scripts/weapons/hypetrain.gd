class_name Hypetrain
extends Weapon
## Hype-Train (Henno, Streamer): Hinter Henno fahren Waggons (Geschenkboxen auf Rädern) genau auf seinem Laufweg, wie ein
## Zug auf einer Spur. Wer einen Waggon berührt, wird gerammt: Schaden über Enemies.hit mit Sperrzeit LOCK (je Gegner
## höchstens knapp 3 Hz, alle Waggons teilen sich die Quelle), kleiner Rückstoß von der Mitte des Waggons weg, also von der
## Spur herunter. Die Horde läuft Henno hinterher, also über seinen Weg und in die Waggons hinein; wer still steht, hat
## einen stehenden Zug, der nur trifft, was hineinläuft.
##
## Hype: Jeder Erledigte (alle Finance Bros der Runde, Game.kills, auch die anderer Waffen und im Koop der Kollegen: der
## Chat feiert jeden) bringt einen Punkt Hype; bei need() Punkten koppelt ein Waggon mehr an, bis zur Höchstzahl
## capacity() (amount(): Stufen und Zweiter Monitor). Hinter dem letzten Waggon zeigt ein blasser Rahmen, wie voll der Hype
## für den nächsten ist. Ein Treffer, den Henno einsteckt, kostet einen Waggon (höchstens alle DERAIL Sekunden, mit Hennos
## Slow-Mode länger; der erste bleibt immer dran, MIN_WAGONS). Stufen: Schaden, Waggons, Hype-Bedarf; Gegenstände wie
## sonst (Admin-Rechte Schaden, RAM-Upgrade größere Waggons). Abklingzeit, Tempo und Dauer ändern nichts am Zug.
##
## Mit der Mech. Tastatur wird daraus der Raid: mehr und härtere Waggons, und alle cooldown() Sekunden stürmen Zuschauer-
## Emotes (eigene Pixelzeichen: Herz, Flamme, Lachgesicht, GG) in einer breiten Bahn quer über den Bildschirm, durch Henno
## hindurch zur dichtesten Gruppe (Weapon.crowd_direction). Angekündigt: RAID_WARN Sekunden vorher liegt die Bahn blass am
## Boden, Pfeile zeigen die Richtung, ein Horn und „Raid!“ über Henno. Jedes Emote trifft, was es auf seinem Weg berührt
## (Weapon.swept_hits, Sperrzeit LOCK, damage() × RAID_SHARE).
##
## Lesbarkeit: Waggons über den Gegnern (einmal angelegter Kindknoten top), mit dunklen Kupplungen zu Henno und
## untereinander; ein neuer Waggon springt kurz größer auf (POP), ein verlorener verpufft. Kein Blinken; die Emotes wippen
## mit gut 1 Hz.
##
## Ohne Zufall (kein game.rng außer Hennos Sprüchen): Die Spur ist Hennos Laufweg (ein Punkt je STEP Pixel), die Waggons
## liegen in festen Abständen darauf. Online-Koop: Der Server trifft und zählt Hype; Gäste legen dieselbe Spur aus der Lage
## der Figur im Abbild selbst an und bekommen nur Zahl der Waggons, Hype und den Raid (Zeit, Bahn) mit dem Spielstand
## (KoopSnapshot._encode_trains, wie die Saugroboter), dann zeichnen sie den Zug wie der Server.

## Endwerte nach Bots (docs/balancing.md, „Henno und der Hype-Train“)
const BASE := {"damage": 22.0, "amount": 4, "hype": 10.0, "area": 1.0, "knock": 8.0}
const UPGRADES := [{"damage": 6.0}, {"amount": 1}, {"hype": -3.0}, {"damage": 7.0}, {"area": 0.2}, {"amount": 1},
	{"damage": 10.0, "amount": 1}]
const EVOLVED := {"damage": 55.0, "amount": 10, "hype": 5.0, "area": 1.4, "knock": 10.0, "cooldown": 6.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Waggon", "Waggons", "car", "cars", "vagón", "vagones", "节车厢", "节车厢", "vagão", "vagões", "車両", "車両"]
## Körperradius eines Waggons (Pixel, mal Fläche); Luft zwischen zwei Waggons und zwischen Henno und dem ersten
const BODY := 7.0
const GAP := 3.0
## Kupplung nur bis zu so viel mal dem Sollabstand (sonst ist der Waggon abgerissen oder springt; vorher fest 30 px,
## das blendete mit Raid und viel Fläche auch gerade Kupplungen aus, Codex 08.12.2026)
const COUPLE_SLACK := 1.75
## So viele Waggons zu Anfang (höchstens capacity()); weniger als MIN_WAGONS nie; höchstens MAX_WAGONS
const START_WAGONS := 4
const MIN_WAGONS := 1
const MAX_WAGONS := 16
## Spur: ein Punkt je STEP Pixel Laufweg (Ringpuffer zu TRAIL Punkten, reicht für MAX_WAGONS große Waggons); springt Henno
## weiter als FAR in einem Schritt, beginnt sie neu
const STEP := 3.0
const TRAIL := 256
const FAR := 150.0
## Sperrzeit je Gegner (über 1/3 s: Getroffene blitzen höchstens knapp 3-mal je Sekunde)
const LOCK := 0.34
## Ein Treffer kostet einen Waggon, dann so lange keinen mehr (Sekunden, mal 1 + „slowmode“ der Figur)
const DERAIL := 1.0
## Ein neuer Waggon springt so lange größer auf
const POP := 0.25
## Raid: Vorwarnung (Sekunden), Tempo der Emotes (Pixel je Sekunde), Bahn von −RAID_SPAN bis +RAID_SPAN um Henno, Reihen
## nebeneinander und Spalten hintereinander mit diesen Abständen (mal Fläche), Körperradius eines Emotes, Umkreis für die
## Richtung, neuer Versuch ohne Gegner, Anteil des Schadens
const RAID_WARN := 0.9
const RAID_SPEED := 520.0
const RAID_SPAN := 360.0
const RAID_ROWS := 5
const RAID_COLS := 2
const RAID_ROW_GAP := 14.0
const RAID_COL_GAP := 24.0
const RAID_EMOTE := 7.0
const RAID_LOOK := 220.0
const RAID_RETRY := 0.5
const RAID_SHARE := 2.0
## Die Emotes (items.png), reihum
const EMOTES := ["emote_herz", "emote_feuer", "emote_lachen", "emote_gg"]
## Farben: Streamer-Lila, die Bahn des Raids, Kupplungen
const PURPLE := Color(0.69, 0.49, 1.0)
const RAID_PINK := Color(1.0, 0.42, 0.78)
const COUPLING := Color(0.12, 0.11, 0.16, 0.9)
## Was Henno ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt RAID_START; vor jedem Raid RAID_CALL)
const START := "Wir sind live!"
const RAID_START := "Zeit für einen Raid!"
const RAID_CALL := "Raid!"
const LINES := ["Danke für den Follow!", "Chat, habt ihr das gesehen?", "Das wird ein Clip!",
	"Glocke nicht vergessen!"]

## Waggons am Zug (Server: aus Hype und Treffern; Abbild: vom Spielstand), Hype für den nächsten
var wagons := 0
var hype := 0.0
## Lage der Waggons in diesem und im letzten Schritt (Strecke zum Rammen), wie viele davon gelten; dazu der Platz des
## nächsten Waggons (Rahmen für den Hype)
var car_x := PackedFloat32Array()
var car_y := PackedFloat32Array()
var prev_x := PackedFloat32Array()
var prev_y := PackedFloat32Array()
var pop := PackedFloat32Array()
var cars := 0
var ghost := Vector2.INF
## Spur als Ringpuffer: neuester Punkt, Zahl der Punkte
var trail_x := PackedFloat32Array()
var trail_y := PackedFloat32Array()
var trail_head := 0
var trail_count := 0
## Zuletzt gesehene Zahl der Erledigten und Zeit des letzten Treffers der Figur, letzter verlorener Waggon
var seen_kills := -1
var seen_hit := -1.0
var derailed_at := -99.0
var started := false
## Raid: Zeit seit der Ankündigung (−1: keiner), Mitte und Richtung der Bahn, Zeit bis zum nächsten
var raid_t := -1.0
var raid_at := Vector2.ZERO
var raid_dir := Vector2.RIGHT
var raid_timer := 1.0
## Tests und Figurenfoto: Stöße, gewonnene und verlorene Waggons, Raids und ihre Treffer in dieser Runde
var rams := 0
var gained := 0
var lost := 0
var raids := 0
var raid_hits := 0
var talk := 4.0
var said_start := false
## Die Waggons über den Figuren (Bahn des Raids am Boden darunter): ein Kindknoten, einmal angelegt
var top := Node2D.new()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init() -> void:
	# Am Boden (Game.under, z −5) plus 10: über den Gegnern, unter den Schadenszahlen
	ground = true
	top.z_index = 10
	add_child(top)
	top.draw.connect(_draw_train)
	for array in [car_x, car_y, prev_x, prev_y, pop]:
		array.resize(MAX_WAGONS)
	pop.fill(0.0)
	trail_x.resize(TRAIL)
	trail_y.resize(TRAIL)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Körperradius eines Waggons (Pixel).
func radius() -> float:
	return BODY * area()


## Höchstzahl der Waggons (Zweiter Monitor einer mehr).
func capacity() -> int:
	return clampi(amount(), MIN_WAGONS, MAX_WAGONS)


## So viele Erledigte bis zum nächsten Waggon.
func need() -> float:
	return maxf(1.0, float(stats.get("hype", 12.0)))


## So lange kostet nach einem Treffer kein weiterer einen Waggon (Hennos Slow-Mode, Characters „slowmode“).
func derail_lock() -> float:
	return DERAIL * (1.0 + float(holder.hero.get("slowmode", 0.0)))


## Abstand des Waggons k (0 der erste) hinter der Figur, entlang der Spur.
func slot_distance(k: int) -> float:
	var r := radius()
	return Player.RADIUS + GAP + r + k * (2.0 * r + GAP)


func update(dt: float) -> void:
	_follow()
	if game.replica:
		if raid_t >= 0.0:
			raid_t += dt
			if raid_t > raid_end():
				raid_t = -1.0
	else:
		_hype()
		_derail()
	_place(dt)
	if not game.replica:
		_ram()
		if evolved:
			_raid(dt)
		_chat(dt)
	queue_redraw()
	top.queue_redraw()


## Spur fortschreiben: Hennos Lage, alle STEP Pixel ein Punkt auf der Strecke seit dem letzten (gleiche Abstände).
func _follow() -> void:
	var p := holder.position
	if trail_count > 0:
		var last := Vector2(trail_x[trail_head], trail_y[trail_head])
		var d := p.distance_to(last)
		if d <= FAR:
			var steps := int(d / STEP)
			for n in steps:
				var q := last + (p - last) * ((n + 1) * STEP / d)
				trail_head = (trail_head + 1) % TRAIL
				trail_x[trail_head] = q.x
				trail_y[trail_head] = q.y
				trail_count = mini(trail_count + 1, TRAIL)
			return
	trail_head = 0
	trail_count = 1
	trail_x[0] = p.x
	trail_y[0] = p.y
	cars = 0


## Punkt auf der Spur distance Pixel hinter der Figur. Reicht die Spur nicht (Anfang der Runde, nach einem Sprung), geht
## es gerade weiter in der Richtung ihres ältesten Stücks (ohne Stück: hinter der Blickrichtung).
func point_back(distance: float) -> Vector2:
	var p := holder.position
	var head := Vector2(trail_x[trail_head], trail_y[trail_head])
	var first := p.distance_to(head)
	if distance <= first:
		return p + (head - p) * (distance / maxf(first, 0.001))
	var rest := (distance - first) / STEP
	var whole := int(rest)
	if whole + 1 < trail_count:
		var a := (trail_head - whole + TRAIL) % TRAIL
		var b := (a - 1 + TRAIL) % TRAIL
		var t := rest - whole
		return Vector2(lerpf(trail_x[a], trail_x[b], t), lerpf(trail_y[a], trail_y[b], t))
	var oldest := (trail_head - (trail_count - 1) + TRAIL) % TRAIL
	var end := Vector2(trail_x[oldest], trail_y[oldest])
	var dir := Vector2(-1.0 if holder.facing_x >= 0.0 else 1.0, 0.0)
	if trail_count >= 2:
		var next := (oldest + 1) % TRAIL
		var along := end - Vector2(trail_x[next], trail_y[next])
		if along.length() > 0.01:
			dir = along.normalized()
	elif first > 0.01:
		dir = (head - p).normalized()
	return end + dir * (distance - first - (trail_count - 1) * STEP)


## Hype aus den Erledigten seit dem letzten Schritt; genug davon koppelt einen Waggon an.
func _hype() -> void:
	if not started:
		started = true
		wagons = mini(START_WAGONS, capacity())
		seen_kills = game.kills
		seen_hit = holder.last_hit
	hype += game.kills - seen_kills
	seen_kills = game.kills
	var top_count := capacity()
	wagons = mini(wagons, top_count)
	while hype >= need() and wagons < top_count:
		hype -= need()
		wagons += 1
		gained += 1
		pop[wagons - 1] = POP
		Sfx.play("ding", 1.6, -16.0)
	if wagons >= top_count:
		hype = minf(hype, need())


## Ein Treffer an Henno kostet einen Waggon (höchstens alle derail_lock() Sekunden, der erste bleibt).
func _derail() -> void:
	if holder.last_hit == seen_hit:
		return
	seen_hit = holder.last_hit
	if game.time - derailed_at < derail_lock() or wagons <= MIN_WAGONS:
		return
	derailed_at = game.time
	wagons -= 1
	lost += 1
	if wagons < cars:
		game.effects.poof(car_x[wagons], car_y[wagons])


## Waggons auf die Spur legen (die Lage davor bleibt für das Rammen), dazu der Platz des nächsten.
func _place(dt: float) -> void:
	for k in wagons:
		var at := point_back(slot_distance(k))
		if k < cars:
			prev_x[k] = car_x[k]
			prev_y[k] = car_y[k]
		else:
			prev_x[k] = at.x
			prev_y[k] = at.y
		car_x[k] = at.x
		car_y[k] = at.y
		pop[k] = maxf(0.0, pop[k] - dt)
	cars = wagons
	ghost = point_back(slot_distance(wagons)) if wagons < capacity() else Vector2.INF


## Rammen: jeder Gegner, den ein Waggon auf seiner Strecke berührt (Weapon.swept_hits), Sperrzeit LOCK.
func _ram() -> void:
	var enemies := game.enemies
	var r := radius()
	var hurt := damage()
	var push := knock()
	for k in cars:
		var to := Vector2(car_x[k], car_y[k])
		var hits := swept_hits(Vector2(prev_x[k], prev_y[k]), to, r)
		for n in hits:
			if enemies.hit(swept_slots[n], hurt, source, to.x, to.y, push, LOCK):
				rams += 1


## Wie lange ein Raid dauert (Ankündigung, dann bis die letzte Spalte am anderen Ende ist).
func raid_end() -> float:
	return RAID_WARN + (2.0 * RAID_SPAN + (RAID_COLS - 1) * RAID_COL_GAP * area()) / RAID_SPEED


## Wo Emote e zur Zeit t des Raids ist (Vector2.INF: noch nicht oder nicht mehr auf der Bahn).
func emote_at(e: int, t: float) -> Vector2:
	if t < RAID_WARN:
		return Vector2.INF
	var scale := area()
	var row := e % RAID_ROWS
	var col := e / RAID_ROWS
	var along := -RAID_SPAN + RAID_SPEED * (t - RAID_WARN) - col * RAID_COL_GAP * scale
	if along < -RAID_SPAN or along > RAID_SPAN:
		return Vector2.INF
	var side := (row - (RAID_ROWS - 1) * 0.5 + (col % 2) * 0.5) * RAID_ROW_GAP * scale
	return raid_at + raid_dir * along + raid_dir.orthogonal() * side


## Raid: alle cooldown() Sekunden angekündigt (gezählt von Ankündigung zu Ankündigung), dann stürmen die Emotes über die Bahn und treffen, was sie berühren.
func _raid(dt: float) -> void:
	if raid_t >= 0.0:
		var before := raid_t
		raid_t += dt
		var enemies := game.enemies
		var hurt := damage() * RAID_SHARE
		var r := RAID_EMOTE * area()
		for e in RAID_ROWS * RAID_COLS:
			var to := emote_at(e, raid_t)
			if to == Vector2.INF:
				continue
			var from := emote_at(e, before)
			if from == Vector2.INF:
				from = to
			var hits := swept_hits(from, to, r)
			for n in hits:
				# Rückstoß in Laufrichtung der Emotes (sie schieben die Horde vor sich her)
				if enemies.hit(swept_slots[n], hurt, source, to.x - raid_dir.x * 20.0, to.y - raid_dir.y * 20.0, knock(), LOCK):
					raid_hits += 1
		# Die Abklingzeit läuft schon seit der Ankündigung (Codex 08.12.2026: vorher kam raid_end() jedes Mal dazu)
		raid_timer -= dt
		if raid_t >= raid_end():
			raid_t = -1.0
		return
	raid_timer -= dt
	if raid_timer > 0.0:
		return
	var dir := crowd_direction(RAID_LOOK, 1.0)
	if dir == Vector2.ZERO:
		raid_timer = RAID_RETRY
		return
	raid_t = 0.0
	raid_timer = cooldown()
	raid_at = holder.position
	raid_dir = dir
	raids += 1
	Sfx.play("horn", 1.5, -10.0)
	game.effects.text(holder.position.x - 10.0, holder.position.y - 34.0, Lang.t(RAID_CALL), RAID_PINK.lightened(0.3))


## Online-Koop: Waggons, Hype (Anteil) und Raid aus dem Spielstand (KoopSnapshot).
func take(wagons_: int, hype_share: float, raid_t_: float, at: Vector2, dir: Vector2) -> void:
	for k in range(wagons, mini(wagons_, MAX_WAGONS)):
		pop[k] = POP
	wagons = mini(wagons_, MAX_WAGONS)
	hype = hype_share * need()
	if raid_t_ < 0.0:
		raid_t = -1.0
		return
	raid_t = raid_t_
	raid_at = at
	raid_dir = dir


## Ab und zu ein Spruch über Henno. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := RAID_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), PURPLE.lightened(0.35))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)
	raid_timer = 1.5


## Am Boden: die Bahn des Raids (blass, in der Ankündigung kräftiger werdend).
func _draw() -> void:
	if raid_t < 0.0:
		return
	var scale := area()
	var half := (RAID_ROWS * 0.5 + 0.5) * RAID_ROW_GAP * scale
	var side := raid_dir.orthogonal() * half
	var a := raid_at - raid_dir * RAID_SPAN
	var b := raid_at + raid_dir * RAID_SPAN
	var strength := clampf(raid_t / RAID_WARN, 0.0, 1.0) * 0.16
	if raid_t > RAID_WARN:
		strength = 0.16 * clampf((raid_end() - raid_t) / 0.3, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([a - side, b - side, b + side, a + side]), Color(RAID_PINK, strength))


## Über den Figuren: Kupplungen, Waggons, der Rahmen für den nächsten, in der Ankündigung Pfeile, dann die Emotes.
func _draw_train() -> void:
	var items := Art.ITEMS
	var r := radius()
	if cars > 0:
		_lines.resize(0)
		_colors.resize(0)
		var last := holder.position
		var reach := maxf(Player.RADIUS + GAP + r, 2.0 * r + GAP) * COUPLE_SLACK
		for k in cars:
			var at := Vector2(car_x[k], car_y[k])
			if at.distance_squared_to(last) < reach * reach:
				_lines.append(last)
				_lines.append(at)
				_colors.append(COUPLING)
			last = at
		if not _lines.is_empty():
			top.draw_multiline_colors(_lines, _colors, 2.0)
		var body := Art.item_rect("raid" if evolved else "hypetrain")
		for k in cars:
			# Das Bild (11 Pixel) liegt mitten in einer Zelle zu 16: so groß, dass der Waggon 2r + 2 breit ist
			var half := (r + 1.0) * 16.0 / 11.0 * (1.0 + 0.35 * pop[k] / POP)
			top.draw_texture_rect_region(items, Rect2(car_x[k] - half, car_y[k] - half, half * 2.0, half * 2.0), body)
	if ghost != Vector2.INF:
		var box := Rect2(ghost - Vector2(r, r), Vector2(r, r) * 2.0)
		var share := clampf(hype / need(), 0.0, 1.0)
		top.draw_rect(Rect2(box.position.x, box.end.y - box.size.y * share, box.size.x, box.size.y * share),
			Color(PURPLE, 0.35))
		top.draw_rect(box, Color(PURPLE.lightened(0.3), 0.55), false, 1.0)
	if raid_t < 0.0:
		return
	if raid_t < RAID_WARN:
		# Drei Pfeile auf der Bahn, gleiten langsam in Laufrichtung
		_lines.resize(0)
		_colors.resize(0)
		var wing := RAID_ROW_GAP * area()
		for n in 3:
			var tip := raid_at + raid_dir * (60.0 + n * 90.0 + raid_t * 40.0)
			_lines.append(tip)
			_lines.append(tip - raid_dir * wing + raid_dir.orthogonal() * wing)
			_lines.append(tip)
			_lines.append(tip - raid_dir * wing - raid_dir.orthogonal() * wing)
			for c in 2:
				_colors.append(Color(RAID_PINK.lightened(0.4), 0.85))
		top.draw_multiline_colors(_lines, _colors, 2.0)
		return
	var size := (RAID_EMOTE * area() + 1.0) * 16.0 / 11.0
	for e in RAID_ROWS * RAID_COLS:
		var at := emote_at(e, raid_t)
		if at == Vector2.INF:
			continue
		# Wippen mit gut 1 Hz, jedes etwas versetzt
		at.y += sin(game.time * 7.0 + e * 1.7) * 1.5
		var pic := Art.item_rect(EMOTES[e % EMOTES.size()])
		top.draw_texture_rect_region(items, Rect2(at.x - size, at.y - size, size * 2.0, size * 2.0), pic)
