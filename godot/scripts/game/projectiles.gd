class_name Projectiles
extends Node2D
## Alles, was fliegt: Mäuse, Pings, Tassen, Kannen. Felder statt Knoten; trifft über das Raster der
## Gegner. Die Waffe gibt beim Abschuss Schaden, Durchschlag, Sperrzeit und Bild mit. Mauern (Walls) halten sie auf
## (Wand, Glas, Stellwand, Block; durch Gitter fliegen sie), über Möbel fliegen sie wie bisher.

const CAP := 500
const STRAIGHT := 0
## Kreist um die Figur und entfernt sich dabei (Koffeinschock)
const SPIRAL := 1
const TOO_FAR := 700.0

var game: Game
var alive := PackedByteArray()
var mode := PackedByteArray()
var trail := PackedByteArray()
var drip := PackedByteArray()
var px := PackedFloat32Array()
var py := PackedFloat32Array()
var vx := PackedFloat32Array()
var vy := PackedFloat32Array()
var life := PackedFloat32Array()
var damage := PackedFloat32Array()
var radius := PackedFloat32Array()
var rot := PackedFloat32Array()
var spin := PackedFloat32Array()
var gravity := PackedFloat32Array()
var knock := PackedFloat32Array()
var lock := PackedFloat32Array()
var size := PackedFloat32Array()
var angle := PackedFloat32Array()
var orbit := PackedFloat32Array()
var orbit_speed := PackedFloat32Array()
var orbit_grow := PackedFloat32Array()
var pierce := PackedInt32Array()
## Im Abbild: welche Gegner zuletzt berührt wurden (der letzte und der davor), damit sie nicht jedes Bild zählen; mit nur
## einem Merker zählte ein Geschoss, das zwei Gegner zugleich berührt, in jedem Bild einen „neuen“ und war nach ein, zwei
## Bildern verbraucht (Befund von Codex)
var last_hit := PackedInt32Array()
var prev_hit := PackedInt32Array()
var source := PackedInt32Array()
var image := PackedInt32Array()
var tint := PackedColorArray()
var free_slots := PackedInt32Array()
var high := 0
var drip_timer := 0.0


func setup(game_: Game) -> void:
	game = game_
	for array_name in ["alive", "mode", "trail", "drip"]:
		var bytes := PackedByteArray()
		bytes.resize(CAP)
		set(array_name, bytes)
	for array_name in ["px", "py", "vx", "vy", "life", "damage", "radius", "rot", "spin", "gravity", "knock",
			"lock", "size", "angle", "orbit", "orbit_speed", "orbit_grow"]:
		var floats := PackedFloat32Array()
		floats.resize(CAP)
		set(array_name, floats)
	for array_name in ["pierce", "source", "image", "last_hit", "prev_hit"]:
		var ints := PackedInt32Array()
		ints.resize(CAP)
		set(array_name, ints)
	tint.resize(CAP)
	free_slots.resize(CAP)
	for i in CAP:
		free_slots[i] = CAP - 1 - i


## Neues Geschoss; liefert den Platz oder -1. Weitere Eigenschaften (Drehung, Schwerkraft, Spur,
## Farbe) setzt die Waffe danach direkt in den Feldern.
func spawn(at: Vector2, velocity: Vector2, dmg: float, hits: int, hit_radius: float, seconds: float,
		item: String, from_source: int, push: float = 20.0, hit_lock: float = 0.2) -> int:
	if free_slots.is_empty():
		return -1
	var i := free_slots[free_slots.size() - 1]
	free_slots.resize(free_slots.size() - 1)
	alive[i] = 1
	mode[i] = STRAIGHT
	trail[i] = 0
	drip[i] = 0
	px[i] = at.x
	py[i] = at.y
	vx[i] = velocity.x
	vy[i] = velocity.y
	life[i] = seconds
	damage[i] = dmg
	radius[i] = hit_radius
	rot[i] = velocity.angle()
	spin[i] = 0.0
	gravity[i] = 0.0
	knock[i] = push
	lock[i] = hit_lock
	size[i] = 1.0
	pierce[i] = hits
	last_hit[i] = -1
	prev_hit[i] = -1
	source[i] = from_source
	image[i] = AtlasIndex.ITEMS[item]
	tint[i] = Color.WHITE
	if i >= high:
		high = i + 1
	return i


## Macht ein Geschoss zur Kreisbahn um seine Figur: Startwinkel, Abstand, Winkel- und Wachstumstempo.
func make_spiral(i: int, start_angle: float, start_orbit: float, turn: float, grow: float) -> void:
	mode[i] = SPIRAL
	angle[i] = start_angle
	orbit[i] = start_orbit
	orbit_speed[i] = turn
	orbit_grow[i] = grow


func update(dt: float) -> void:
	var enemies := game.enemies
	var figures := game.players
	# Ohne Ränder (Metaverse) fliegt ein Geschoss einmal herum, bis seine Zeit um ist (WrapRule)
	var far2 := TOO_FAR * TOO_FAR if game.wrap == null else INF
	var walls := game.walls
	var walled := walls != null and walls.active()
	drip_timer -= dt
	var dripping := drip_timer <= 0.0
	if dripping:
		drip_timer = 0.08
	for i in high:
		if alive[i] == 0:
			continue
		life[i] -= dt
		if life[i] <= 0.0:
			_free(i)
			continue
		var old_x := px[i]
		var old_y := py[i]
		# Kreisbahnen und Reichweite gehören zur Figur, deren Waffe das Geschoss ist
		var center := figures[mini(source[i] / Inventory.BLOCK, figures.size() - 1)].position
		if mode[i] == SPIRAL:
			angle[i] += orbit_speed[i] * dt
			orbit[i] += orbit_grow[i] * dt
			px[i] = center.x + cos(angle[i]) * orbit[i]
			py[i] = center.y + sin(angle[i]) * orbit[i]
			rot[i] += spin[i] * dt
		else:
			vy[i] += gravity[i] * dt
			px[i] += vx[i] * dt
			py[i] += vy[i] * dt
			if spin[i] != 0.0:
				rot[i] += spin[i] * dt
		var ox := px[i] - center.x
		var oy := py[i] - center.y
		if ox * ox + oy * oy > far2:
			_free(i)
			continue
		# An einer Wand endet es (auch Würfe wie die Kaffeetasse, Entscheidung von chrizz vom 29.11.2026)
		if walled and walls.shot_stop(Vector2(old_x, old_y), Vector2(px[i], py[i])) <= 1.0:
			_free(i)
			continue
		if dripping and drip[i] == 1:
			game.effects.drop(px[i], py[i])
		var hits := enemies.query_circle(px[i], py[i], radius[i])
		for slot in hits:
			var landed := enemies.hit(slot, damage[i], source[i], old_x - (px[i] - old_x) * 4.0, old_y - (py[i] - old_y) * 4.0, knock[i], lock[i])
			# Im Abbild (Online-Koop) trifft nur der Server; hier wird das Geschoss nur fürs Auge verbraucht
			if not landed and game.replica and last_hit[i] != slot and prev_hit[i] != slot:
				prev_hit[i] = last_hit[i]
				last_hit[i] = slot
				landed = true
			if landed:
				pierce[i] -= 1
				if pierce[i] <= 0:
					_free(i)
					break
	queue_redraw()


## Keine Ränder (WrapRule.apply): Geschosse auf gerader Bahn in ihr Abbild nächst der Mitte (cx, cy) einer Welt aus
## w × h; Kreisbahnen hängen an ihrer Figur.
func wrap(cx: float, cy: float, w: float, h: float) -> void:
	for i in high:
		if alive[i] == 0 or mode[i] == SPIRAL:
			continue
		px[i] += -w * floorf((px[i] - cx) / w + 0.5)
		py[i] += -h * floorf((py[i] - cy) / h + 0.5)


func _free(i: int) -> void:
	alive[i] = 0
	free_slots.append(i)
	while high > 0 and alive[high - 1] == 0:
		high -= 1


func clear() -> void:
	for i in high:
		if alive[i] == 1:
			_free(i)


func _draw() -> void:
	var texture := Art.ITEMS
	for i in high:
		if alive[i] == 0:
			continue
		var at := Vector2(px[i], py[i])
		if trail[i] == 1:
			var back := Vector2(vx[i], vy[i]) * 0.07
			draw_line(at - back, at, Color(tint[i], 0.45), 3.0)
		draw_set_transform(at, rot[i], Vector2(size[i], size[i]))
		draw_texture_rect_region(texture, Rect2(-8, -8, 16, 16), Art.cell_rect(image[i]), tint[i])
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
