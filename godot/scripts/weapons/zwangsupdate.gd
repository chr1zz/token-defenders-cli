class_name Zwangsupdate
extends Weapon
## Zwangsupdate: startet Zonen bei Gegnern; wer drinsteht, wird im Takt neu gestartet. Mit dem
## WLAN-Repeater wird daraus der Patchday: Zonen folgen Marius und wachsen.

const BASE := {"damage": 8.0, "cooldown": 4.5, "amount": 1, "area": 1.0, "duration": 2.0, "tick": 0.45}
const UPGRADES := [{"amount": 1, "damage": 5.0}, {"area": 0.2, "duration": 0.5}, {"amount": 1, "damage": 5.0},
	{"area": 0.2, "duration": 0.3}, {"amount": 1, "damage": 5.0}, {"area": 0.2, "duration": 0.3}, {"damage": 5.0}]
const EVOLVED := {"damage": 24.0, "cooldown": 3.0, "amount": 4, "area": 1.5, "duration": 4.0, "tick": 0.3}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Zone", "Zonen", "zone", "zones", "zona", "zonas", "个区域", "个区域", "zona", "zonas", "ゾーン", "ゾーン"]
const RADIUS := 26.0
const FOLLOW := 38.0

## Zonen: [x, y, Radius, Alter, Dauer, Takt]
var zones: Array = []
## Zeichnen in Durchgängen je Art (Scheiben, Punkte, alle Bögen in zwei Linienzügen, Texte): vorher brach jede Zone mit
## Kreis, Bögen und Text die Bündelung, bis 40 Zeichenaufrufe (docs/leistung-review.md D1). Puffer bleiben stehen.
const ARC_POINTS := 40
static var percent: PackedStringArray = []
var ring_points := PackedVector2Array()
var ring_colors := PackedColorArray()
var bar_points := PackedVector2Array()
var bar_colors := PackedColorArray()
var drawn := false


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


func update(dt: float) -> void:
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		var targets := game.enemies.random_visible(amount(), game.view_rect())
		for k in amount():
			var at: Vector2
			if k < targets.size():
				at = Vector2(game.enemies.px[targets[k]], game.enemies.py[targets[k]])
				at += Vector2(game.rng.randf_range(-12.0, 12.0), game.rng.randf_range(-12.0, 12.0))
			else:
				at = holder.position + Vector2.from_angle(game.rng.randf() * TAU) * game.rng.randf_range(40.0, 110.0)
			zones.append([at.x, at.y, RADIUS * area(), 0.0, duration(), 0.0])
	var p := holder.position
	var tick := float(stats["tick"])
	var k := 0
	while k < zones.size():
		var zone: Array = zones[k]
		zone[3] += dt
		if zone[3] >= zone[4]:
			zones.remove_at(k)
			continue
		if evolved:
			var to := p - Vector2(zone[0], zone[1])
			if to.length() > 2.0:
				var move := to.normalized() * FOLLOW * dt
				zone[0] += move.x
				zone[1] += move.y
			zone[2] = RADIUS * area() * (1.0 + zone[3] / zone[4])
		zone[5] -= dt
		if zone[5] <= 0.0:
			zone[5] = tick
			for slot in game.enemies.query_circle(zone[0], zone[1], zone[2]):
				game.enemies.hit(slot, damage(), source, zone[0], zone[1], 10.0, tick * 0.9)
		k += 1
	# Nur neu zeichnen, solange es Zonen gibt, und einmal danach zum Leeren
	if not zones.is_empty() or drawn:
		drawn = not zones.is_empty()
		queue_redraw()


func _draw() -> void:
	if percent.is_empty():
		for p in 101:
			percent.append("%d %%" % p)
	var view := game.view_rect()
	var color := Color(0.35, 0.9, 0.5) if evolved else Color(0.3, 0.6, 1.0)
	var rim := color.lightened(0.5)
	var seen: Array[int] = []
	for k in zones.size():
		var zone: Array = zones[k]
		var reach: float = zone[2] + 24.0
		if view.grow(reach).has_point(Vector2(zone[0], zone[1])):
			seen.append(k)
	var segments := ARC_POINTS - 1
	ring_points.resize(seen.size() * segments * 2)
	ring_colors.resize(seen.size() * segments)
	bar_points.resize(seen.size() * segments * 2)
	bar_colors.resize(seen.size() * segments)
	var n := 0
	for k in seen:
		var zone: Array = zones[k]
		var center := Vector2(zone[0], zone[1])
		var age: float = zone[3]
		var share: float = age / zone[4]
		var r: float = zone[2] * minf(1.0, age * 8.0)
		var fade := clampf((zone[4] - age) / 0.25, 0.0, 1.0)
		draw_circle(center, r, Color(color, 0.2 * fade))
		# Bögen wie draw_arc mit ARC_POINTS Punkten: der Rand ganz herum, der Fortschritt ab zwölf Uhr
		var inner := maxf(1.0, r - 3.0)
		var start := -PI * 0.5
		var span := TAU * share
		var ring_color := Color(rim, 0.7 * fade)
		var bar_color := Color(1, 1, 1, 0.85 * fade)
		for s in segments:
			var a0 := TAU * s / segments
			var a1 := TAU * (s + 1) / segments
			ring_points[2 * n] = center + Vector2(cos(a0), sin(a0)) * r
			ring_points[2 * n + 1] = center + Vector2(cos(a1), sin(a1)) * r
			ring_colors[n] = ring_color
			var b0 := start + span * s / segments
			var b1 := start + span * (s + 1) / segments
			bar_points[2 * n] = center + Vector2(cos(b0), sin(b0)) * inner
			bar_points[2 * n + 1] = center + Vector2(cos(b1), sin(b1)) * inner
			bar_colors[n] = bar_color
			n += 1
	for k in seen:
		var zone: Array = zones[k]
		var center := Vector2(zone[0], zone[1])
		var age: float = zone[3]
		var fade := clampf((zone[4] - age) / 0.25, 0.0, 1.0)
		for d in 6:
			var a := age * 7.0 + TAU * d / 6.0
			draw_rect(Rect2(center + Vector2(cos(a), sin(a)) * 5.0 - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, (0.3 + 0.12 * d) * fade))
	if n > 0:
		draw_multiline_colors(ring_points, ring_colors, 1.0)
		draw_multiline_colors(bar_points, bar_colors, 2.0)
	var font := Art.font()
	for k in seen:
		var zone: Array = zones[k]
		var age: float = zone[3]
		var share: float = age / zone[4]
		var r: float = zone[2] * minf(1.0, age * 8.0)
		var fade := clampf((zone[4] - age) / 0.25, 0.0, 1.0)
		draw_string(font, Vector2(zone[0], zone[1]) + Vector2(-20.0, -r - 3.0), percent[clampi(int(share * 100.0), 0, 100)], HORIZONTAL_ALIGNMENT_CENTER, 40.0, Art.text_size(), Color(1, 1, 1, 0.75 * fade))
