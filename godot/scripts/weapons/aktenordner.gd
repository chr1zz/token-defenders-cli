class_name Aktenordner
extends Weapon
## Aktenordner (Mats): knallt ihn auf den Boden, die Druckwelle läuft als Ring nach außen, trifft jeden
## einmal und schleudert ihn weit weg. Mit Admin-Rechten wird daraus das Gutachten: 300 Seiten,
## beidseitig bedruckt, zwei Druckwellen kurz nacheinander, größer und härter.
## Seit 0.26 halber Rückstoß und schwächeres Gutachten (Schaden 36 → 22, Fläche 2,0 → 1,7): Mats lag weit vorn.
## Nachrunde 0.26: Takt 2,6 → 3,0 s (Mats verlor dazu seine +15 % Schaden); er lag noch 12,6 Pp über dem Mittel.

const BASE := {"damage": 15.0, "cooldown": 3.0, "area": 1.0, "knock": 120.0}
const UPGRADES := [{"damage": 8.0}, {"area": 0.25}, {"cooldown": -0.3}, {"damage": 10.0, "knock": 30.0},
	{"area": 0.25}, {"cooldown": -0.3}, {"damage": 16.0, "area": 0.25}]
const EVOLVED := {"damage": 22.0, "cooldown": 1.7, "area": 1.7, "knock": 180.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["", "", "", "", "", "", "", "", "", "", "", ""]
const RADIUS := 56.0
## So lange wächst der Ring, so lange verblasst er danach
const GROW := 0.3
const FADE := 0.25
## Abstand der zweiten Welle beim Gutachten
const SECOND := 0.32

## Laufende Druckwellen: [x, y, Alter, Radius]
var waves: Array = []
var second_in := -1.0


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
		_slam()
		if evolved:
			second_in = SECOND
	if second_in > 0.0:
		second_in -= dt
		if second_in <= 0.0:
			_slam()
	var e := game.enemies
	var k := 0
	while k < waves.size():
		var wave: Array = waves[k]
		var before: float = wave[2]
		wave[2] += dt
		if wave[2] > GROW + FADE:
			waves.remove_at(k)
			continue
		# Getroffen wird, wen die Front des Rings in diesem Schritt überstreicht
		var r_old: float = wave[3] * minf(1.0, before / GROW)
		var r_new: float = wave[3] * minf(1.0, wave[2] / GROW)
		if r_new > r_old:
			for slot in e.query_circle(wave[0], wave[1], r_new, false):
				var ox: float = e.px[slot] - wave[0]
				var oy: float = e.py[slot] - wave[1]
				if sqrt(ox * ox + oy * oy) + e.radius[slot] >= r_old:
					e.hit(slot, damage(), source, wave[0], wave[1], knock(), 0.3)
		k += 1
	queue_redraw()


func _slam() -> void:
	var at := holder.position + Vector2(0.0, 8.0)
	waves.append([at.x, at.y, 0.0, RADIUS * area()])
	game.shake = maxf(game.shake, 0.12)
	Sfx.play("boom", game.rng.randf_range(1.6, 1.8), -10.0)


func _draw() -> void:
	var folder := Art.icon("gutachten" if evolved else "aktenordner")
	for wave in waves:
		var center := Vector2(wave[0], wave[1])
		var age: float = wave[2]
		var grow := minf(1.0, age / GROW)
		var fade := 1.0 - clampf((age - GROW) / FADE, 0.0, 1.0)
		var r: float = wave[3] * grow
		# Staubring und ein zweiter, blasser dahinter
		draw_arc(center, r, 0.0, TAU, 40, Color(0.95, 0.9, 0.75, 0.75 * fade), 3.0)
		draw_arc(center, r * 0.82, 0.0, TAU, 40, Color(0.85, 0.78, 0.6, 0.35 * fade), 2.0)
		for d in 10:
			var a := TAU * d / 10.0 + float(wave[0]) * 0.05
			draw_rect(Rect2(center + Vector2(cos(a), sin(a) * 0.6) * r - Vector2(1, 1), Vector2(2, 2)), Color(0.9, 0.84, 0.7, 0.8 * fade))
		# Der Ordner selbst, kurz beim Aufprall
		if age < 0.22:
			draw_texture(folder, center - Vector2(8.0, 18.0 - age * 20.0), Color(1, 1, 1, 1.0 - age / 0.22))
