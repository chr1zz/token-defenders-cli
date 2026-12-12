class_name Kaffeetasse
extends Weapon
## Kaffeetasse: fliegt im hohen Bogen, trifft hart und mehrere Gegner, spritzt Kaffee. Mit dem
## RAM-Upgrade wird daraus der Koffeinschock: Kannen kreisen spiralförmig nach außen.

const BASE := {"damage": 20.0, "cooldown": 3.5, "amount": 1, "pierce": 3, "speed": 1.0, "area": 1.0, "knock": 40.0}
const UPGRADES := [{"amount": 1}, {"damage": 20.0}, {"pierce": 2}, {"amount": 1}, {"damage": 20.0}, {"pierce": 2},
	{"damage": 20.0}]
const EVOLVED := {"damage": 40.0, "cooldown": 2.4, "amount": 6, "pierce": 999, "speed": 1.0, "area": 1.4, "knock": 50.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Tasse", "Tassen", "mug", "mugs", "taza", "tazas", "个咖啡杯", "个咖啡杯", "caneca", "canecas", "カップ", "カップ"]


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
	if timer > 0.0:
		return
	timer = cooldown()
	if evolved:
		_spiral()
	else:
		for k in amount():
			_throw()
	Sfx.play("throw", 0.8)


func _throw() -> void:
	var p := holder.position
	var vx := game.rng.randf_range(-75.0, 75.0) + holder.facing_x * 25.0
	var vy := -250.0 * speed() - game.rng.randf_range(0.0, 40.0)
	var shot := game.projectiles.spawn(p + Vector2(0, -6), Vector2(vx, vy), damage(), pierce(), 7.0 * area(), 2.2,
		"mug", source, knock(), 0.3)
	if shot < 0:
		return
	game.projectiles.gravity[shot] = 560.0
	game.projectiles.spin[shot] = game.rng.randf_range(8.0, 12.0) * (1.0 if vx >= 0.0 else -1.0)
	game.projectiles.size[shot] = area()
	game.projectiles.drip[shot] = 1


func _spiral() -> void:
	var count := amount()
	var start := game.rng.randf() * TAU
	for k in count:
		var shot := game.projectiles.spawn(holder.position, Vector2.ZERO, damage(), pierce(), 9.0 * area(), 2.6,
			"pot", source, knock(), 0.4)
		if shot < 0:
			return
		game.projectiles.make_spiral(shot, start + TAU * k / count, 12.0, 2.6, 80.0 * speed())
		game.projectiles.spin[shot] = 6.0
		game.projectiles.size[shot] = area()
		game.projectiles.drip[shot] = 1
