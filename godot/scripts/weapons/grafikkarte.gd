class_name Grafikkarte
extends Weapon
## Die Grafikkarte (geheime Waffe, Beute des CEO in Leather Jacket): Raytracing. Schießt Lichtstrahlen, die von Hindernissen
## abprallen (Racks, Rigs, Schreibtische, Sofas, Kisten, Mauern bis auf Gitter: Obstacles.blocked_shot) und jeden Gegner auf ihrem Weg einmal je Strahl treffen; jeder Abprall
## macht den Strahl stärker (bonus). Auf Karten mit vielen Hindernissen stark, im leeren Raum fliegt der Strahl nur
## geradeaus und endet nach length. Mit dem RAM-Upgrade wird daraus der Supercluster: Jeder Strahl teilt sich bei jedem
## Abprall in zwei (höchstens MAX_RAYS Strahlen je Salve).
##
## Gerechnet wird je Salve (nicht je Bild): der Strahl wandert in Schritten zu STEP Pixeln, prallt am Hindernis ab
## (Achse nach der freien Seite), Treffer über query_circle entlang der Strecke. Gezeichnet in drei Schichten mit je einem
## draw_multiline_colors über wiederverwendete Felder (keine Allokation je Bild).

const BASE := {"damage": 22.0, "cooldown": 1.4, "amount": 1, "bounces": 2, "bonus": 0.3, "length": 360.0}
const UPGRADES := [{"amount": 1}, {"damage": 8.0}, {"bounces": 1}, {"bonus": 0.2, "damage": 6.0}, {"amount": 1},
	{"bounces": 1, "cooldown": -0.2}, {"damage": 12.0, "bonus": 0.2}]
const EVOLVED := {"damage": 52.0, "cooldown": 0.9, "amount": 3, "bounces": 5, "bonus": 0.8, "length": 440.0, "split": 1}
const WORDS := ["Strahl", "Strahlen", "ray", "rays", "rayo", "rayos", "道光线", "道光线", "raio", "raios", "光線", "光線"]
## Schrittweite beim Wandern, Breite des Strahls (Treffer), Reichweite fürs Zielen, Fächer mehrerer Strahlen
const STEP := 3.0
const WIDTH := 7.0
const AIM := 320.0
const SPREAD := 0.5
## Obergrenze der Strahlen je Salve (Supercluster teilt sich bei jedem Abprall)
const MAX_RAYS := 16
## So lange stehen die Strahlen im Bild
const SHOW := 0.25

## Sichtbare Strecken: je Strecke zwei Punkte in segments, dazu ihr Alter und die Zahl der Abpraller davor
var segments := PackedVector2Array()
var ages := PackedFloat32Array()
var hops := PackedInt32Array()
var _lines := PackedVector2Array()
var _dark := PackedColorArray()
var _main := PackedColorArray()
var _bright := PackedColorArray()
var _hit := {}


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	var delta: Dictionary = UPGRADES[next_level - 2]
	var parts: PackedStringArray = []
	var rest := {}
	for key in delta:
		match key:
			"bounces":
				parts.append(Lang.t("+%d Abpraller") % int(delta[key]))
			"bonus":
				parts.append(Lang.t("+%d %% Schaden je Abprall") % roundi(float(delta[key]) * 100.0))
			_:
				rest[key] = delta[key]
	var text := Weapon.describe_delta(rest, WORDS)
	if text != "":
		parts.insert(0, text)
	return Lang.list_separator().join(parts)


func update(dt: float) -> void:
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		_salvo()
	if ages.is_empty():
		return
	var k := 0
	while k < ages.size():
		ages[k] += dt
		if ages[k] > SHOW:
			ages.remove_at(k)
			hops.remove_at(k)
			segments.remove_at(2 * k + 1)
			segments.remove_at(2 * k)
		else:
			k += 1
	queue_redraw()


## Eine Salve: Strahlen in Richtung des nächsten Gegners (ohne Ziel in Blickrichtung), mehrere im Fächer.
func _salvo() -> void:
	var from := holder.position + Vector2(0.0, -6.0)
	var target := game.enemies.nearest(from.x, from.y, AIM * area())
	var dir := Vector2(holder.facing_x, 0.0)
	if target >= 0:
		dir = (Vector2(game.enemies.px[target], game.enemies.py[target]) - from).normalized()
	var count := amount()
	_hit.clear()
	var rays: Array = []
	for k in count:
		rays.append([from, dir.rotated(SPREAD * (k - (count - 1) * 0.5)), float(stats["length"]) * area(), 0])
	var cast := 0
	var bounces := int(stats["bounces"])
	var split := int(stats.get("split", 0)) > 0
	while not rays.is_empty() and cast < MAX_RAYS:
		var ray: Array = rays.pop_back()
		cast += 1
		var at: Vector2 = ray[0]
		var heading: Vector2 = ray[1]
		var left: float = ray[2]
		var hop: int = ray[3]
		var start := at
		# Jeder Strahl trifft jeden Gegner auf seinem Weg einmal (nach einem Abprall also auch noch einmal)
		_hit.clear()
		while left > 0.0:
			var next := at + heading * STEP
			if game.obstacles.active() and game.obstacles.blocked_shot(next.x, next.y, 2.0):
				_segment(start, at, hop)
				if hop >= bounces:
					left = 0.0
					start = at
					break
				# Abprall: die Achse spiegeln, auf der der Weg frei wird
				var flip_x := not game.obstacles.blocked_shot(at.x - heading.x * STEP, next.y, 2.0)
				var flip_y := not game.obstacles.blocked_shot(next.x, at.y - heading.y * STEP, 2.0)
				if flip_y and not flip_x:
					heading.y = -heading.y
				elif flip_x and not flip_y:
					heading.x = -heading.x
				else:
					heading = -heading
				hop += 1
				start = at
				if split and rays.size() + cast < MAX_RAYS:
					rays.append([at, heading.rotated(0.5), left, hop])
					heading = heading.rotated(-0.5)
				continue
			at = next
			left -= STEP
		if left <= 0.0 and start != at:
			_segment(start, at, hop)
	if cast > 0:
		Sfx.play("zap", game.rng.randf_range(1.6, 1.9), -8.0)


## Eine Strecke des Strahls: Treffer für jeden Gegner darauf (je Strahl einmal), Schaden mit dem Bonus der Abpraller davor.
func _segment(a: Vector2, b: Vector2, hop: int) -> void:
	if a.distance_squared_to(b) < 1.0:
		return
	segments.append(a)
	segments.append(b)
	ages.append(0.0)
	hops.append(hop)
	if game.replica:
		return
	var e := game.enemies
	var mid := (a + b) * 0.5
	var reach := a.distance_to(b) * 0.5 + WIDTH + 12.0
	var amount_now := damage() * (1.0 + float(stats["bonus"]) * hop)
	for slot in e.query_circle(mid.x, mid.y, reach, false):
		if _hit.has(slot):
			continue
		var p := Vector2(e.px[slot], e.py[slot])
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= e.radius[slot] + WIDTH:
			_hit[slot] = true
			e.hit(slot, amount_now, source, a.x, a.y, 20.0, 0.0)


## Alle Strahlen zusammen in drei Schichten (dunkler Rand, Farbe, helle Mitte); nach Abprallern heller.
func _draw() -> void:
	if ages.is_empty():
		return
	_lines.clear()
	_dark.clear()
	_main.clear()
	_bright.clear()
	var base := Color(0.55, 1.0, 0.85) if not evolved else Color(0.75, 0.6, 1.0)
	for k in ages.size():
		var alpha := 1.0 - pow(ages[k] / SHOW, 2.0)
		_lines.append(segments[2 * k])
		_lines.append(segments[2 * k + 1])
		var color := base.lightened(minf(0.6, 0.15 * hops[k]))
		_dark.append(Color(0.04, 0.05, 0.1, 0.7 * alpha))
		_main.append(Color(color, alpha))
		_bright.append(Color(1.0, 1.0, 1.0, 0.8 * alpha))
	draw_multiline_colors(_lines, _dark, 4.0)
	draw_multiline_colors(_lines, _main, 2.0)
	draw_multiline_colors(_lines, _bright, 1.0)
