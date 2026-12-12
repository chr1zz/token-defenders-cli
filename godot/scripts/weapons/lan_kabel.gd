class_name LanKabel
extends Weapon
## LAN-Kabel: peitscht waagerecht in Blickrichtung, ab Stufe 2 auch nach hinten. Mit dem Ergo-Stuhl
## wird es zur Glasfaser: mehr Schaden und Fläche, jeder Hieb mit Treffern heilt Marius.

const BASE := {"damage": 12.0, "cooldown": 1.2, "area": 1.0, "amount": 1, "knock": 70.0}
const UPGRADES := [{"amount": 1}, {"damage": 6.0}, {"area": 0.1, "damage": 6.0}, {"damage": 6.0},
	{"area": 0.1, "damage": 6.0}, {"damage": 6.0}, {"damage": 6.0}]
const EVOLVED := {"damage": 45.0, "cooldown": 1.0, "area": 1.4, "amount": 2, "knock": 90.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Hieb", "Hiebe", "lash", "lashes", "latigazo", "latigazos", "道鞭击", "道鞭击", "chicotada", "chicotadas", "打撃", "打撃"]
const LENGTH := 84.0
const HEIGHT := 32.0
const SHOW := 0.22
const HEAL := 2.0

## Noch auszuführende Hiebe: [Verzögerung, Seite, Reihe]
var pending: Array = []
## Sichtbare Hiebe: [x, y, Seite, Länge, Höhe, Alter]
var slashes: Array = []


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
		var side := holder.facing_x
		for k in amount():
			pending.append([k * 0.1, side if k % 2 == 0 else -side, k >> 1])
	var k := 0
	while k < pending.size():
		pending[k][0] -= dt
		if pending[k][0] <= 0.0:
			_strike(pending[k][1], pending[k][2])
			pending.remove_at(k)
		else:
			k += 1
	k = 0
	while k < slashes.size():
		slashes[k][5] += dt
		if slashes[k][5] > SHOW:
			slashes.remove_at(k)
		else:
			k += 1
	queue_redraw()


func _strike(side: float, row: int) -> void:
	var p := holder.position
	var length := LENGTH * area()
	var height := HEIGHT * area()
	var y := p.y - 3.0 - row * 9.0
	var x0 := p.x + side * 5.0
	# Mauern: Der Hieb endet an der Wand
	if game.walls != null and game.walls.active():
		var stop := game.walls.shot_stop(Vector2(x0, y), Vector2(x0 + side * length, y))
		if stop <= 1.0:
			length *= stop
	var rect := Rect2(minf(x0, x0 + side * length), y - height * 0.5, length, height)
	var landed := false
	for slot in game.enemies.query_rect(rect):
		# Sperre kürzer als der Abstand der Hiebe (0,2 s), sonst verpuffen zusätzliche Hiebe auf derselben Seite
		if game.enemies.hit(slot, damage(), source, p.x, y, knock(), 0.15):
			landed = true
	if landed and evolved:
		game.heal(HEAL, false, holder)
	slashes.append([x0, y, side, length, height, 0.0])
	Sfx.play("whip", game.rng.randf_range(0.9, 1.1))


func _draw() -> void:
	for slash in slashes:
		var age: float = slash[5]
		var u := age / SHOW
		var reach := minf(1.0, age / 0.06)
		var x0: float = slash[0]
		var y: float = slash[1]
		var side: float = slash[2]
		var length: float = slash[3]
		var height: float = slash[4]
		var alpha := 1.0 - maxf(0.0, (u - 0.5) * 2.0)
		# Luftzug über die getroffene Fläche
		var sweep := PackedVector2Array()
		for k in 9:
			var f := float(k) / 8.0 * reach
			sweep.append(Vector2(x0 + side * length * f, y - height * 0.45 * sin(f * PI)))
		draw_polyline(sweep, Color(1, 1, 1, 0.35 * alpha), 2.0)
		var points := PackedVector2Array()
		for k in 15:
			var f := float(k) / 14.0 * reach
			var wave := sin(f * 9.0 - age * 30.0) * 4.0 * (1.0 - f * 0.5) * (1.0 - u)
			points.append(Vector2(x0 + side * length * f, y + wave))
		if evolved:
			draw_polyline(points, Color(0.37, 0.83, 1.0, 0.35 * alpha), 7.0)
			draw_polyline(points, Color(0.1, 0.12, 0.2, alpha), 3.0)
			draw_polyline(points, Color(0.75, 0.97, 1.0, alpha), 1.5)
		else:
			draw_polyline(points, Color(0.09, 0.07, 0.12, alpha), 4.0)
			draw_polyline(points, Color(0.25, 0.5, 0.88, alpha), 2.0)
		var tip := points[points.size() - 1]
		draw_set_transform(tip, 0.0, Vector2(side, 1.0))
		draw_texture_rect_region(Art.ITEMS, Rect2(-4, -8, 16, 16), Art.item_rect("plug"), Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
