class_name Firewall
extends Weapon
## Firewall: ein Flammenring um Marius, der alles darin im Takt trifft und leicht wegschiebt. Mit
## der Kaffeemaschine wird sie zu Zero Trust: riesig, heftig, jeder Treffer heilt ein wenig.

const BASE := {"damage": 5.0, "tick": 0.65, "area": 1.0, "knock": 30.0}
const UPGRADES := [{"area": 0.4, "damage": 2.0}, {"tick": -0.1, "damage": 1.0}, {"area": 0.2, "damage": 1.0},
	{"tick": -0.1, "damage": 2.0}, {"area": 0.2, "damage": 1.0}, {"tick": -0.1, "damage": 1.0},
	{"area": 0.2, "damage": 1.0}]
const EVOLVED := {"damage": 14.0, "tick": 0.3, "area": 2.2, "knock": 45.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["", "", "", "", "", "", "", "", "", "", "", ""]
const RADIUS := 30.0
const HEAL_PER_HIT := 0.3
const HEAL_MAX := 3.0

var spin := 0.0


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


func radius() -> float:
	return RADIUS * area()


func update(dt: float) -> void:
	spin += dt
	timer -= dt
	if timer <= 0.0:
		timer = float(stats["tick"]) * (0.5 + 0.5 * holder.cooldown)
		var p := holder.position
		var healed := 0.0
		for slot in game.enemies.query_circle(p.x, p.y, radius()):
			if game.enemies.hit(slot, damage(), source, p.x, p.y, knock(), timer * 0.9) and evolved:
				healed += HEAL_PER_HIT
		if healed > 0.0:
			game.heal(minf(healed, HEAL_MAX), false, holder)
	queue_redraw()


func _draw() -> void:
	var p := holder.position
	var r := radius()
	var pulse := 0.5 + 0.5 * sin(spin * 6.0)
	var glow := Color(0.55, 0.6, 1.0) if evolved else Color(1.0, 0.75, 0.3)
	draw_circle(p, r, Color(glow, 0.05 + 0.03 * pulse))
	draw_arc(p, r, 0.0, TAU, 48, Color(glow.lightened(0.3), 0.55), 1.0)
	var frames := ["bflame0", "bflame1"] if evolved else ["flame0", "flame1"]
	var count := maxi(8, int(TAU * r / 12.0))
	var flicker := int(spin * 8.0)
	for k in count:
		var a := float(k) / count * TAU + spin * 0.6
		var at := p + Vector2(cos(a), sin(a)) * r
		draw_texture_rect_region(Art.ITEMS, Rect2(at - Vector2(8, 13), Vector2(16, 16)),
			Art.item_rect(frames[(k + flicker) & 1]), Color(1, 1, 1, 0.9))
