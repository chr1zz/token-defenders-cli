class_name LatencyRule
extends MapRule
## Kartenregel des Cloud-Campus: Latenz (Kartenbaum, Ebene 2; docs/kartenbaum.md). Wolkenfelder ziehen langsam mit
## dem Wind über die Karte: erst WARN Sekunden angekündigt (ein heller Fleck füllt sich, gestrichelter Rand), dann
## aktiv, am Ende blassen sie über FADE aus. Wer in einem aktiven Feld steht, feuert verzögert: Jede Waffe der Figur
## läuft DELAY Sekunden hinter der Uhr her, wie bei echter Latenz (Wunsch aus der Durchsicht: eine echte Verzögerung,
## kein langsamerer Takt). Beim Betreten steht sie, bis die Verzögerung aufgebaut ist; drinnen kommt jeder Schuss
## DELAY später, als er sonst käme; beim Verlassen holt sie die gestauten Schüsse mit doppeltem Takt nach, keiner geht
## verloren. Gerechnet wird das als Verzögerungsleitung je Figur (lag, aufgebaut und abgebaut mit der Uhr) über den
## Haken weapon_pace: Takt 0, solange sie sich aufbaut, 1 drinnen, 2, solange sie sich abbaut (Game.step,
## KoopClient._replica_pace). Der Hyperscaler hinterlässt bei der Landung eines Migrations-Sprints eine
## Landewolke (drop), die nicht zieht.
##
## Wie viele Felder ziehen (wanted): bis 10:30 zwei, bis 13:00 drei, danach vier; mit Pflichttermin bis zur
## Feierabendrunde drei; das erste ab FIRST. Neue entstehen gegen den Wind (focus − Wind × SPAWN_NEAR…SPAWN_FAR,
## quer bis SPAWN_SIDE), damit sie durchs Bild ziehen, höchstens eins je SPAWN_GAP; weiter als FAR weg sind sie weg.
## Zufall nur aus game.rng, und nur hier (auf Ebene 1 gibt es die Regel nicht). Bots: Der Autopilot meidet aktive
## Felder (blocks), das Spielermodell rechnet sie als Gefahr DANGER, wo sie zu seinem Zeitpunkt liegen (danger).

## Verzögerung der Waffen im Feld (Sekunden)
const DELAY := 0.4
## Erste Wolke, Sollzahl nach der Uhr: [bis Spielsekunde, Zahl], danach MORE; mit Pflichttermin DUTY_COUNT
const FIRST := 20.0
const COUNTS := [[168.75, 2], [450.0, 3]]
const MORE := 4
const DUTY_COUNT := 3
## Je Wolke: Radius, Tempo (Pixel je Sekunde), Streuung um den Wind (Bogenmaß), Lebensdauer nach der Ankündigung,
## Ankündigung, Ausblenden am Ende
const RADIUS := Vector2(44.0, 68.0)
const SPEED := Vector2(8.0, 16.0)
const WIND_SPREAD := 0.5
const LIFE := Vector2(24.0, 36.0)
const WARN := 2.0
const FADE := 1.5
## Wo neue entstehen (gegen den Wind, quer), wie oft höchstens, ab wann sie zu weit weg sind
const SPAWN_NEAR := 200.0
const SPAWN_FAR := 420.0
const SPAWN_SIDE := 260.0
const SPAWN_GAP := 2.5
const FAR := 900.0
## Landewolke des Hyperscalers (drop)
const LANDING_RADIUS := 60.0
const LANDING_LIFE := 10.0
const LANDING_WARN := 0.5
## Bots: so weit innen meidet der Autopilot ein Feld, so viel Gefahr zählt das Spielermodell
const BOT_MARGIN := 6.0
const DANGER := 2.5
## Gestrichelter Rand: Striche je Wolke, Ring um die Füße einer Figur, die gerade nachzieht
const DASHES := 24
const FEET_RING := 11.0
const FEET_DASHES := 12

## Wolken: [x, y, Radius, Alter, Ankündigung, Dauer danach, vx, vy, Landewolke]
var clouds: Array = []
## Richtung des Winds (Bogenmaß), einmal je Runde gewürfelt
var wind := 0.0
## Je Figur: aufgebaute Verzögerung (0 bis DELAY) und Takt der Waffen in diesem Schritt
var lag := PackedFloat32Array()
var paces := PackedFloat32Array()
## Bis wann keine neue Wolke entsteht
var _next := 0.0
## Gestrichelte Ränder, wiederverwendet
var _dashes := PackedVector2Array()
var _colors := PackedColorArray()


func setup(game_: Game) -> void:
	super(game_)
	wind = game.rng.randf() * TAU
	_fit()


func _fit() -> void:
	var count := game.players.size()
	if lag.size() != count:
		lag.resize(count)
		lag.fill(0.0)
		paces.resize(count)
		paces.fill(1.0)


## Wie viele ziehende Wolken es gerade geben soll (Landewolken zählen nicht).
func wanted() -> int:
	var t := game.time
	if t < FIRST:
		return 0
	if game.duty and t >= Game.RUN_LENGTH and game.overtime_from < 0.0:
		return DUTY_COUNT
	for step in COUNTS:
		if t < float(step[0]):
			return int(step[1])
	return MORE


func update(dt: float) -> void:
	_age(dt)
	var focus := game.focus
	var k := 0
	var drifting := 0
	while k < clouds.size():
		var cloud: Array = clouds[k]
		if float(cloud[3]) > float(cloud[4]) + float(cloud[5]) \
				or focus.distance_squared_to(Vector2(cloud[0], cloud[1])) > FAR * FAR:
			clouds.remove_at(k)
			continue
		if not cloud[8]:
			drifting += 1
		k += 1
	if drifting < wanted() and game.time >= _next:
		_spawn()
		_next = game.time + SPAWN_GAP
	_track(dt)


## Wolken altern und ziehen mit.
func _age(dt: float) -> void:
	for cloud in clouds:
		cloud[3] = float(cloud[3]) + dt
		cloud[0] = float(cloud[0]) + float(cloud[6]) * dt
		cloud[1] = float(cloud[1]) + float(cloud[7]) * dt


## Eine neue Wolke gegen den Wind, damit sie durchs Bild zieht.
func _spawn() -> void:
	var rng := game.rng
	var dir := Vector2.from_angle(wind + rng.randf_range(-WIND_SPREAD, WIND_SPREAD))
	var speed := rng.randf_range(SPEED.x, SPEED.y)
	var r := rng.randf_range(RADIUS.x, RADIUS.y)
	var life := rng.randf_range(LIFE.x, LIFE.y)
	var at := game.focus - dir * rng.randf_range(SPAWN_NEAR, SPAWN_FAR) + dir.orthogonal() * rng.randf_range(-SPAWN_SIDE, SPAWN_SIDE)
	clouds.append([at.x, at.y, r, 0.0, WARN, life, dir.x * speed, dir.y * speed, false])


## Landewolke des Hyperscalers: zieht nicht, kurz angekündigt.
func drop(at: Vector2, r: float = LANDING_RADIUS, life: float = LANDING_LIFE, warn: float = LANDING_WARN) -> void:
	clouds.append([at.x, at.y, minf(r, 255.0), 0.0, warn, life, 0.0, 0.0, true])


## Keine Ränder (Metaverse, WrapRule): Wolken in ihr Abbild nächst center.
func wrap(center: Vector2, _period: Vector2) -> void:
	for cloud in clouds:
		var at := WrapRule.near(Vector2(cloud[0], cloud[1]), center)
		cloud[0] = at.x
		cloud[1] = at.y


## Steht p in einer aktiven Wolke (nach der Ankündigung, vor dem Ende), um margin nach innen? Abgelaufene zählen nicht: Am
## Host räumt update sie gleich ab, im Abbild altern sie nur (replica_frame) bis zum nächsten Spielstand und bremsten
## sonst weiter (Befund von Codex).
func inside(p: Vector2, margin: float = 0.0) -> bool:
	for cloud in clouds:
		if float(cloud[3]) < float(cloud[4]) or float(cloud[3]) > float(cloud[4]) + float(cloud[5]):
			continue
		var r := float(cloud[2]) - margin
		if p.distance_squared_to(Vector2(cloud[0], cloud[1])) < r * r:
			return true
	return false


## Verzögerung je Figur auf- und abbauen und daraus den Takt dieses Schritts (weapon_pace).
func _track(dt: float) -> void:
	_fit()
	if dt <= 0.0:
		return
	for k in game.players.size():
		var figure := game.players[k]
		var debt := lag[k]
		var pace := 1.0
		if not figure.downed and inside(figure.position):
			var add := minf(DELAY - debt, dt)
			if add > 0.0:
				debt += add
				pace = (dt - add) / dt
		else:
			var pay := minf(debt, dt)
			if pay > 0.0:
				debt -= pay
				pace = (dt + pay) / dt
		lag[k] = debt
		paces[k] = pace


## Zieht die Figur gerade nach (Verzögerung aufgebaut oder noch nicht abgebaut)?
func lagging(figure: Player) -> bool:
	return figure.index < lag.size() and lag[figure.index] > 0.0


func weapon_pace(figure: Player, _weapon: Weapon) -> float:
	return paces[figure.index] if figure.index < paces.size() else 1.0


func blocks(p: Vector2) -> bool:
	return inside(p, BOT_MARGIN)


func danger(p: Vector2, at: float) -> float:
	for cloud in clouds:
		var age := float(cloud[3]) + at
		if age < float(cloud[4]) or age > float(cloud[4]) + float(cloud[5]):
			continue
		var middle := Vector2(float(cloud[0]) + float(cloud[6]) * at, float(cloud[1]) + float(cloud[7]) * at)
		var r := float(cloud[2])
		if p.distance_squared_to(middle) < r * r:
			return DANGER
	return 0.0


func replica_frame(dt: float) -> void:
	_age(dt)
	_track(dt)


## Am Boden: je Wolke ein heller Fleck (während der Ankündigung blasser, am Ende ausblendend), alle gestrichelten
## Ränder in einem Aufruf (nach der Ankündigung pulsierend), in der Mitte die Ladepunkte; um die Füße jeder Figur, die
## gerade nachzieht, ein gestrichelter Ring und die Ladepunkte daneben.
func draw_ground(canvas: CanvasItem) -> void:
	var view := game.view_rect().grow(80.0)
	var t := game.time
	_dashes.clear()
	_colors.clear()
	var pics: Array = []
	for cloud in clouds:
		var at := Vector2(cloud[0], float(cloud[1]) + Hazards.FLOOR)
		var r := float(cloud[2])
		if not view.has_point(at):
			continue
		var age := float(cloud[3])
		var warn := float(cloud[4])
		var end := warn + float(cloud[5])
		var fade := clampf((end - age) / FADE, 0.0, 1.0)
		var alpha := (0.10 + 0.12 * clampf(age / maxf(warn, 0.01), 0.0, 1.0)) if age < warn else 0.22 * fade
		canvas.draw_circle(at, r, Color(0.85, 0.9, 1.0, alpha))
		var edge := 0.55 + 0.35 * clampf(age / maxf(warn, 0.01), 0.0, 1.0) if age < warn else (0.7 + 0.25 * sin(t * 4.0)) * fade
		var spin := t * 0.3
		for k in DASHES:
			if k % 2 == 1:
				continue
			var from := TAU * k / DASHES + spin
			_dashes.append(at + Vector2.from_angle(from) * r)
			_dashes.append(at + Vector2.from_angle(from + TAU / DASHES) * r)
			_colors.append(Color(0.92, 0.96, 1.0, edge))
		pics.append([at, edge])
	for figure in game.players:
		if figure.downed or not lagging(figure):
			continue
		var feet := figure.position + Vector2(0.0, 10.0)
		var spin := -t * 3.0
		for k in FEET_DASHES:
			if k % 2 == 1:
				continue
			var from := TAU * k / FEET_DASHES + spin
			_dashes.append(feet + Vector2.from_angle(from) * Vector2(FEET_RING, FEET_RING * 0.5))
			_dashes.append(feet + Vector2.from_angle(from + TAU / FEET_DASHES) * Vector2(FEET_RING, FEET_RING * 0.5))
			_colors.append(Color(0.75, 0.88, 1.0, 0.9))
		pics.append([figure.position + Vector2(14.0, 2.0), 1.0])
	if not _dashes.is_empty():
		canvas.draw_multiline_colors(_dashes, _colors, 1.0)
	for pic in pics:
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(pic[0] - Vector2(8, 8), Vector2(16, 16)),
			Hazards.pic(Hazards.PIC_LAG), Color(1, 1, 1, float(pic[1])))


## Je Wolke: Lage (relativ zur Mitte), Radius, Alter, Ankündigung, Dauer, Zug, Landewolke.
func encode(center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	var count := mini(clouds.size(), 255)
	b.put_u8(count)
	for k in count:
		var cloud: Array = clouds[k]
		b.put_16(clampi(roundi(float(cloud[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(cloud[1]) - center.y), -32768, 32767))
		b.put_u8(clampi(roundi(float(cloud[2])), 0, 255))
		b.put_u16(clampi(roundi(float(cloud[3]) * 100.0), 0, 65535))
		b.put_u8(clampi(roundi(float(cloud[4]) * 50.0), 0, 255))
		b.put_u16(clampi(roundi(float(cloud[5]) * 10.0), 0, 65535))
		b.put_8(clampi(roundi(float(cloud[6])), -128, 127))
		b.put_8(clampi(roundi(float(cloud[7])), -128, 127))
		b.put_u8(1 if cloud[8] else 0)
	return b.data_array


func decode(data: PackedByteArray, center: Vector2) -> void:
	clouds.clear()
	if data.is_empty():
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var r := float(b.get_u8())
		var age := b.get_u16() / 100.0
		var warn := b.get_u8() / 50.0
		var life := b.get_u16() / 10.0
		var vx := float(b.get_8())
		var vy := float(b.get_8())
		clouds.append([x, y, r, age, warn, life, vx, vy, b.get_u8() == 1])


func clear() -> void:
	clouds.clear()
	lag.fill(0.0)
	paces.fill(1.0)
