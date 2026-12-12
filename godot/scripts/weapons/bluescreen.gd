class_name Bluescreen
extends Weapon
## Bluescreen: schlägt bei zufälligen Gegnern im Bild ein, mit Blitz und traurigem Gesicht. Mit dem
## zweiten Monitor wird daraus die Kernel Panic: doppelter Einschlag, größer.

const BASE := {"damage": 20.0, "cooldown": 4.0, "amount": 2, "area": 1.0}
const UPGRADES := [{"amount": 1}, {"damage": 10.0, "area": 0.5}, {"amount": 1}, {"damage": 20.0, "area": 0.5},
	{"amount": 1}, {"damage": 20.0, "area": 0.5}, {"amount": 1}]
const EVOLVED := {"damage": 60.0, "cooldown": 3.0, "amount": 4, "area": 2.8}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Ziel", "Ziele", "target", "targets", "objetivo", "objetivos", "个目标", "个目标", "alvo", "alvos", "ターゲット", "ターゲット"]
const RADIUS := 12.0
const SHOW := 0.45
const ECHO := 0.18

## Sichtbare Einschläge: [x, y, Alter, Radius]
var strikes: Array = []
## Zweite Einschläge der Kernel Panic: [x, y, Verzögerung]
var echoes: Array = []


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
		for slot in game.enemies.random_visible(amount(), game.view_rect()):
			var x := game.enemies.px[slot]
			var y := game.enemies.py[slot]
			_strike(x, y)
			if evolved:
				echoes.append([x, y, ECHO])
	var k := 0
	while k < echoes.size():
		echoes[k][2] -= dt
		if echoes[k][2] <= 0.0:
			_strike(echoes[k][0], echoes[k][1])
			echoes.remove_at(k)
		else:
			k += 1
	k = 0
	while k < strikes.size():
		strikes[k][2] += dt
		if strikes[k][2] > SHOW:
			strikes.remove_at(k)
		else:
			k += 1
	queue_redraw()


func _strike(x: float, y: float) -> void:
	var r := RADIUS * area()
	for slot in game.enemies.query_circle(x, y, r):
		game.enemies.hit(slot, damage(), source, x, y, 20.0, 0.1)
	strikes.append([x, y, 0.0, r])
	Sfx.play("zap", game.rng.randf_range(0.9, 1.1))


func _draw() -> void:
	var font := Art.bold()
	for strike in strikes:
		var x: float = strike[0]
		var y: float = strike[1]
		var u: float = strike[2] / SHOW
		var r: float = strike[3]
		var a := 1.0 - u
		var screen := Color(0.08, 0.06, 0.1) if evolved else Color(0.16, 0.39, 0.82)
		draw_line(Vector2(x, y - 240.0), Vector2(x, y), Color(0.7, 0.85, 1.0, a * 0.8), 4.0)
		draw_line(Vector2(x, y - 240.0), Vector2(x, y), Color(1, 1, 1, a), 1.0)
		draw_arc(Vector2(x, y), r * (0.6 + u * 0.7), 0.0, TAU, 24, Color(0.6, 0.8, 1.0, a * 0.7), 1.0)
		var grow := minf(1.0, strike[2] * 12.0)
		var box := Rect2(x - 15.0 * grow, y - 18.0, 30.0 * grow, 20.0)
		draw_rect(box.grow(1.0), Color(0.05, 0.04, 0.08, a))
		draw_rect(box, Color(screen, a))
		if grow >= 1.0:
			var face_color := Color(1.0, 0.3, 0.3, a) if evolved else Color(1, 1, 1, a)
			draw_string(font, Vector2(x - 13.0, y - 4.0), ":(", HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), face_color)
