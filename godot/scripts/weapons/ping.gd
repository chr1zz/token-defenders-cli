class_name Ping
extends Weapon
## Ping: schickt Pakete an den nächsten Finance Bro. Mit der mechanischen Tastatur wird daraus
## DDoS: pausenlos. Mit mehreren Paketen je Salve (amount) geht jedes an einen anderen, das zweite an den
## zweitnächsten und so weiter (Fund von chrizz, 28.11.2026: alle flogen an denselben); sind es weniger Gegner als
## Pakete, bekommt der nächste den Rest.

const BASE := {"damage": 10.0, "cooldown": 1.2, "amount": 1, "pierce": 1, "speed": 1.0, "knock": 25.0}
const UPGRADES := [{"amount": 1}, {"cooldown": -0.2}, {"amount": 1}, {"damage": 10.0}, {"amount": 1},
	{"pierce": 1}, {"damage": 10.0}]
const EVOLVED := {"damage": 30.0, "cooldown": 0.14, "amount": 1, "pierce": 2, "speed": 1.4, "knock": 25.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Ping", "Pings", "ping", "pings", "ping", "pings", "个 Ping", "个 Ping", "ping", "pings", "Ping", "Ping"]
## Mauern: so viele der nächsten Gegner prüft es auf eine freie Schusslinie (_clear_nearest)
const CLEAR_TRIES := 6
const SPEED := 230.0
const RANGE := 340.0

var burst := 0
var gap := 0.0
## Ziele der laufenden Salve: Platz und Seriennummer (wird ein Platz während der Salve neu belegt, zählt der Neue nicht
## als beschossen; Befund von Codex)
var aimed := PackedInt32Array()
var aimed_serial := PackedInt32Array()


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
		burst = amount()
		gap = 0.0
		timer = cooldown()
		aimed.clear()
		aimed_serial.clear()
	gap -= dt
	while burst > 0 and gap <= 0.0:
		if not _fire():
			burst = 0
			timer = minf(timer, 0.15)
			break
		burst -= 1
		gap += 0.1


func _fire() -> bool:
	var p := holder.position
	for k in range(aimed.size() - 1, -1, -1):
		if game.enemies.serial[aimed[k]] != aimed_serial[k]:
			aimed.remove_at(k)
			aimed_serial.remove_at(k)
	var target := _clear_nearest(p, aimed)
	if target < 0 and not aimed.is_empty():
		target = _clear_nearest(p, PackedInt32Array())
	if target < 0:
		return false
	aimed.append(target)
	aimed_serial.append(game.enemies.serial[target])
	var dir := (Vector2(game.enemies.px[target], game.enemies.py[target]) - p).normalized()
	var shot := game.projectiles.spawn(p, dir * SPEED * speed(), damage(), pierce(), 5.0, 1.6,
		"ddos" if evolved else "packet", source, knock(), 0.1)
	if shot >= 0:
		game.projectiles.trail[shot] = 1
		game.projectiles.tint[shot] = Color(1.0, 0.55, 0.5) if evolved else Color(0.6, 1.0, 0.7)
		Sfx.play("ping", game.rng.randf_range(0.95, 1.1))
	return true


## Nächster Gegner in Reichweite, den ein Paket erreicht: Mit Mauern (die Pakete enden an Wänden) nur mit freier Schusslinie,
## die nächsten der Reihe nach, höchstens CLEAR_TRIES; ohne Mauern einfach der nächste.
func _clear_nearest(p: Vector2, skip: PackedInt32Array) -> int:
	var walls := game.walls
	if walls == null or not walls.active():
		return game.enemies.nearest(p.x, p.y, RANGE, skip)
	var tried := skip.duplicate()
	for attempt in CLEAR_TRIES:
		var slot := game.enemies.nearest(p.x, p.y, RANGE, tried)
		if slot < 0:
			return -1
		if walls.clear(p, Vector2(game.enemies.px[slot], game.enemies.py[slot]), Walls.SHOT):
			return slot
		tried.append(slot)
	return -1
