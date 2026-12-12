class_name Disketten
extends Weapon
## Disketten: kreisen eine Weile um Marius, dann Pause. Mit Uptime wird daraus das Cloud-Backup:
## Wolken kreisen ohne Unterlass.

const BASE := {"damage": 10.0, "cooldown": 3.0, "duration": 3.0, "amount": 1, "area": 1.0, "speed": 1.0, "knock": 45.0}
const UPGRADES := [{"amount": 1}, {"speed": 0.25, "damage": 10.0}, {"duration": 0.5, "area": 0.25}, {"amount": 1},
	{"speed": 0.25, "damage": 10.0}, {"duration": 0.5, "area": 0.25}, {"amount": 1}]
const EVOLVED := {"damage": 25.0, "cooldown": 0.0, "duration": 1.0, "amount": 4, "area": 1.6, "speed": 1.5, "knock": 55.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Diskette", "Disketten", "floppy", "floppies", "disquete", "disquetes", "张软盘", "张软盘", "disquete", "disquetes", "フロッピー", "フロッピー"]
const RADIUS := 44.0
const SPIN := 3.3
const HIT_RADIUS := 8.0

var active := 0.0
var angle := 0.0
var shown := 0.0
var spots := PackedVector2Array()


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


func update(dt: float) -> void:
	if evolved:
		active = 1.0
	spots.clear()
	if active > 0.0:
		if not evolved:
			active -= dt
		angle += SPIN * speed() * dt
		shown = minf(1.0, shown + dt * 6.0)
		var p := holder.position
		var r := RADIUS * area() * shown
		var count := amount()
		var hit_radius := HIT_RADIUS * sqrt(area())
		for k in count:
			var a := angle + TAU * k / count
			var at := p + Vector2(cos(a), sin(a)) * r
			spots.append(at)
			for slot in game.enemies.query_circle(at.x, at.y, hit_radius):
				game.enemies.hit(slot, damage(), source, p.x, p.y, knock(), 0.5)
		if active <= 0.0:
			timer = cooldown()
	else:
		shown = 0.0
		timer -= dt
		if timer <= 0.0:
			active = duration()
	queue_redraw()


func _draw() -> void:
	var item := Art.item_rect("cloud" if evolved else "floppy")
	var size := 1.0 + (area() - 1.0) * 0.5
	for at in spots:
		draw_set_transform(at, 0.0 if evolved else angle * 1.5, Vector2(size, size))
		draw_texture_rect_region(Art.ITEMS, Rect2(-8, -8, 16, 16), item)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
