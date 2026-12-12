class_name ShellSkript
extends Weapon
## Shell-Skript (Timo): springt vom nächsten Finance Bro zum nächsten, bis die Sprünge aufgebraucht
## sind, und trifft jeden auf dem Weg einmal. Mit Prompt-Engineering wird daraus der KI-Agent: springt
## weiter und öfter, findet auch entferntere Ziele und trifft jeden kurz darauf ein zweites Mal.

const BASE := {"damage": 11.0, "cooldown": 1.7, "amount": 3, "area": 1.0}
const UPGRADES := [{"amount": 1}, {"damage": 6.0}, {"cooldown": -0.25}, {"amount": 1, "damage": 4.0},
	{"area": 0.3, "damage": 5.0}, {"amount": 1}, {"damage": 10.0, "cooldown": -0.25}]
const EVOLVED := {"damage": 28.0, "cooldown": 0.9, "amount": 9, "area": 1.6}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Sprung", "Sprünge", "jump", "jumps", "salto", "saltos", "次跳跃", "次跳跃", "salto", "saltos", "ジャンプ", "ジャンプ"]
## Umkreis für den ersten Treffer, Weite eines Sprungs, beim KI-Agenten auch weiter weg
const REACH := 150.0
const JUMP := 70.0
const AGENT_REACH := 260.0
const SHOW := 0.3
const ECHO := 0.15

## Sichtbare Ketten: [Punkte, Alter]
var chains: Array = []
## Zweiter Durchlauf des KI-Agenten: [Plätze, Verzögerung]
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
		var path := _run(holder.position)
		if evolved and not path.is_empty():
			echoes.append([path, ECHO])
	var k := 0
	while k < echoes.size():
		echoes[k][1] -= dt
		if echoes[k][1] <= 0.0:
			_repeat(echoes[k][0])
			echoes.remove_at(k)
		else:
			k += 1
	k = 0
	while k < chains.size():
		chains[k][1] += dt
		if chains[k][1] > SHOW:
			chains.remove_at(k)
		else:
			k += 1
	queue_redraw()


## Ein Durchlauf: vom Startpunkt zum nächsten Gegner, von dort weiter. Liefert die getroffenen Plätze.
func _run(from: Vector2) -> PackedInt32Array:
	var e := game.enemies
	var hit := PackedInt32Array()
	var points := PackedVector2Array([from + Vector2(0.0, -6.0)])
	var at := from
	for k in amount():
		var reach := (REACH if k == 0 else JUMP) * area()
		var target := _nearest(at, reach, hit)
		if target < 0 and k == 0 and evolved:
			target = _nearest(at, AGENT_REACH * area(), hit)
		if target < 0:
			break
		hit.append(target)
		var to := Vector2(e.px[target], e.py[target])
		# Ein Kettentreffer kappt den Faden eines Subagents zu seinem Orchestrator (Cloud-Campus, Agents.cut)
		if e.hit(target, damage(), source, at.x, at.y, 30.0, 0.05) and e.kind[target] == EnemyTypes.SUBAGENT:
			game.bosses.agents.cut(target)
		points.append(to)
		at = to
	if points.size() > 1:
		chains.append([points, 0.0])
		Sfx.play("zap", game.rng.randf_range(1.3, 1.5), -4.0)
	return hit


## Der KI-Agent arbeitet die Liste ein zweites Mal ab, soweit die Gegner noch stehen.
func _repeat(path: PackedInt32Array) -> void:
	var e := game.enemies
	var points := PackedVector2Array([holder.position + Vector2(0.0, -6.0)])
	var walls := game.walls
	var walled := walls != null and walls.active()
	for slot in path:
		if not e.is_alive(slot):
			continue
		# Mauern: die Kette springt nur mit freier Sicht
		if walled and not walls.clear(points[points.size() - 1], Vector2(e.px[slot], e.py[slot]), Walls.SIGHT):
			continue
		if e.hit(slot, damage(), source, points[points.size() - 1].x, points[points.size() - 1].y, 30.0, 0.05) \
				and e.kind[slot] == EnemyTypes.SUBAGENT:
			game.bosses.agents.cut(slot)
		points.append(Vector2(e.px[slot], e.py[slot]))
	if points.size() > 1:
		chains.append([points, 0.0])


func _nearest(at: Vector2, reach: float, skip: PackedInt32Array) -> int:
	var e := game.enemies
	var best := -1
	var best_d2 := reach * reach
	# Mauern: Sprungketten brauchen freie Sicht (Entscheidung von chrizz, 29.11.2026; durch Glas und Gitter sieht man)
	var walls := game.walls
	var walled := walls != null and walls.active()
	for slot in e.query_circle(at.x, at.y, reach, false):
		if slot in skip:
			continue
		var ox := e.px[slot] - at.x
		var oy := e.py[slot] - at.y
		var d2 := ox * ox + oy * oy
		if d2 < best_d2:
			if walled and not walls.clear(at, Vector2(e.px[slot], e.py[slot]), Walls.SIGHT):
				continue
			best_d2 = d2
			best = slot
	return best


## Alle Ketten zusammen: je Schicht (dunkler Rand, Farbe, helle Mitte) ein Linienzug aus Einzelstrecken, darüber die
## Knoten. Bis 0.17.5 drei Linienzüge je Strecke, jeder ein eigener Zeichenaufruf (im Spätspiel über 50 je Bild).
func _draw() -> void:
	if chains.is_empty():
		return
	var color := Color(0.37, 0.83, 1.0) if evolved else Color(0.44, 0.88, 0.54)
	var light := color.lightened(0.6)
	var knot := color.lightened(0.5)
	var lines := PackedVector2Array()
	var dark := PackedColorArray()
	var main := PackedColorArray()
	var bright := PackedColorArray()
	for chain in chains:
		var points: PackedVector2Array = chain[0]
		# Erst hell, dann schnell weg, damit der Blitz auch zwischen vielen Figuren auffällt
		var alpha := 1.0 - pow(float(chain[1]) / SHOW, 3.0)
		for k in points.size() - 1:
			var a := points[k]
			var b := points[k + 1]
			# Zickzack über einen versetzten Mittelpunkt, wie ein Blitz
			var mid := (a + b) * 0.5 + (b - a).orthogonal().normalized() * sin(float(k) * 2.3 + a.x * 0.1) * 6.0
			lines.append_array([a, mid, mid, b])
			for n in 2:
				dark.append(Color(0.05, 0.04, 0.08, 0.8 * alpha))
				main.append(Color(color, alpha))
				bright.append(Color(light, alpha * 0.9))
	draw_multiline_colors(lines, dark, 4.0)
	draw_multiline_colors(lines, main, 2.0)
	draw_multiline_colors(lines, bright, 1.0)
	for chain in chains:
		var points: PackedVector2Array = chain[0]
		var alpha := 1.0 - pow(float(chain[1]) / SHOW, 3.0)
		for k in range(1, points.size()):
			draw_rect(Rect2(points[k] - Vector2(2, 2), Vector2(4, 4)), Color(knot, alpha))
