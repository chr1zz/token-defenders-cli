class_name Funkmaus
extends Weapon
## Funkmaus: wirft Mäuse in Laufrichtung, mehrere kurz nacheinander. Mit Mate wird sie zur
## Gaming-Maus: Dauerfeuer in RGB.

const BASE := {"damage": 10.0, "cooldown": 0.85, "amount": 1, "pierce": 1, "speed": 1.0, "knock": 30.0}
const UPGRADES := [{"amount": 1}, {"amount": 1, "damage": 5.0}, {"amount": 1}, {"pierce": 1}, {"amount": 1},
	{"amount": 1, "damage": 5.0}, {"pierce": 1}]
const EVOLVED := {"damage": 22.0, "cooldown": 0.12, "amount": 1, "pierce": 4, "speed": 1.4, "knock": 30.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Maus", "Mäuse", "mouse", "mice", "ratón", "ratones", "只鼠标", "只鼠标", "mouse", "mouses", "マウス", "マウス"]
const SPEED := 300.0

var burst := 0
var gap := 0.0
var hue := 0.0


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
	if timer <= 0.0 and burst == 0:
		timer = cooldown()
		burst = amount()
		gap = 0.0
	gap -= dt
	while burst > 0 and gap <= 0.0:
		_throw()
		burst -= 1
		gap += 0.0 if evolved else 0.07


func _throw() -> void:
	var dir := holder.facing.rotated(game.rng.randf_range(-0.09, 0.09))
	var start := holder.position + dir.orthogonal() * game.rng.randf_range(-4.0, 4.0)
	var shot := game.projectiles.spawn(start, dir * SPEED * speed(), damage(), pierce(), 5.0, 1.1, "mouse", source, knock(), 0.12)
	if shot < 0:
		return
	if evolved:
		hue = fmod(hue + 0.13, 1.0)
		game.projectiles.tint[shot] = Color.from_hsv(hue, 0.55, 1.0)
	Sfx.play("throw", game.rng.randf_range(1.1, 1.3))
