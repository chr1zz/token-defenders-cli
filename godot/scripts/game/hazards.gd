class_name Hazards
extends Node2D
## Was die Finance Bros ankündigen, ansetzen und werfen (Tactics): Bahnen (Sprung des Finance Bro,
## Ansturm des Investmentbankers, Ziellinien für Folien und Kurszettel), Meetings am Boden, in denen die
## Figur langsamer läuft, Kapitalabrufe der Private-Equity-Partner (ihr Ring wird rot und brennt) und Geschosse,
## die eine Figur treffen und dabei verschwinden (Schränke halten sie auf). Zeichnet am Boden Bahnen, Meetings und
## den goldenen (beim Kapitalabruf roten) Ring der Private-Equity-Partner, darüber
## die Geschosse und was über den Köpfen steht: Ausrufezeichen beim Ausholen, Folie oder Termin beim
## Unternehmensberater, Schweißtropfen beim Schreck. Online kommen Bahnen, Meetings und Geschosse mit dem
## Spielstand in den Browser (KoopSnapshot) und laufen dort nur fürs Auge weiter.

## Arten der Bahnen
const LUNGE := 0
const CHARGE := 1
const AIM := 2
## Arten der Geschosse: Präsentationsfolie (Unternehmensberater), Kurszettel (Hedgefonds-Manager), Kontoauszug (die
## Briefkastenfirma der Holding, Steueroase; trifft wie ein Kurszettel)
const SLIDE := 0
const TICKET := 1
const STATEMENT := 2
const SHOTS := 64
## Arten der Zonen: Meeting (bremst), Kapitalabruf (der Ring des Private-Equity-Partners brennt)
const MEETING := 0
const CALL := 1
const SHOT_RADIUS := 4.0
## Bilder in hazards.png, je 16 × 16 nebeneinander (Reihenfolge wie HAZARDS in tools/sprites.py)
const PIC_ALARM := 0
const PIC_SLIDE := 1
const PIC_TICKET := 2
const PIC_MEETING := 3
const PIC_SWEAT := 4
## Cloud-Campus: Aufträge der Subagents (Recherche, Budget, Audit), Abo des SaaS-Vertrieblers, Stecker des Vendor
## Lock-in, Krone der Primärinstanz des Hyperscalers, Ladepunkte im Latenzfeld
const PIC_LUPE := 5
const PIC_SACK := 6
const PIC_PEN := 7
const PIC_ABO := 8
const PIC_PLUG := 9
const PIC_CROWN := 10
const PIC_LAG := 11
## Mining-Halle: Thermometer über einer überhitzten Figur (HeatRule), Schraubenschlüssel über dem Miner beim Aufbauen
const PIC_HEAT := 12
const PIC_BUILD := 13
## Überstunden der Mining-Halle: Grafikkarte und Chip, die der CEO in Leather Jacket wirft (CeoLeder)
const PIC_GPU := 14
const PIC_CHIP := 15
## Steueroase: Welle über der Figur bei der Warnung vor der Flut (TideRule), blauer Abschreibungs-Schild über einem
## Finance Bro, den ein Steuerberater schützt (Offshore)
const PIC_WAVE := 16
const PIC_SHIELD := 17
## Steueroase, Teil 2: Champagnerkorken des Yacht-Investors, Kontoauszug der Briefkastenfirma, Prüfsiegel der
## Betriebsprüfung über dem markierten Boss
const PIC_CORK := 18
const PIC_STATEMENT := 19
const PIC_AUDIT := 20
## Phishing-Mail (Domir): Angelhaken über einem kompromittierten Finance Bro (Enemies.phished)
const PIC_HOOK := 21
## Singularität (hinten angehängt, nach den Bildzeichen des Metaverse): „?“ über Halluzinierten, Zeichen des Agenten für die
## kopierte Fähigkeit (Sprung, Ansturm, Rutschen; Folie und Meeting zeigt die Folie, PIC_SLIDE)
const PIC_DREAM := 34
const PIC_AGENT_LUNGE := 35
const PIC_AGENT_CHARGE := 36
const PIC_AGENT_GLIDE := 37
const TEXTURE := preload("res://assets/sprites/hazards.png")
## Bahnen und Meetings liegen am Boden: so weit unter der Körpermitte gezeichnet
const FLOOR := 6.0
## Goldener Ring der Private-Equity-Partner als dünnes Netz, alle Partner im Bild in einem MultiMesh: ein Zeichenaufruf,
## und gefüllt werden nur die Ringpixel. Bis 0.17.5 drei Bögen je Partner (im Spätspiel auf max bei bis zu 190 Partnern
## rund 580 Zeichenaufrufe je Bild); ein Bild je Partner wäre ein fast leeres 136er Quadrat (am Handy viel Füllrate).
## Kreis (Gold, 60 % deckend) und zwei hellere Striche, die sich mit der Instanz drehen; die Deckkraft im Ganzen kommt
## über self_modulate.
const RING_SEGMENTS := 48
## So schnell laufen die hellen Striche um (Bogenmaß je Sekunde), so lang ist jeder (Bogenmaß)
const RING_TURN := 0.8
const RING_DASH := 0.6

static var _ring_mesh: ArrayMesh
var rings: MultiMeshInstance2D

var game: Game
## Bahnen: [x, y, Richtung x, Richtung y, Länge, Breite, Alter, Vorwarnzeit, Dauer danach, Art, Besitzer
## (Platz in Enemies, -1 ohne), dessen Nummer (Enemies.serial), Winkelversatz zur Zielrichtung]
var lanes: Array = []
## Zonen: [x, y, Radius, Alter, Vorwarnzeit, Dauer danach, Art, Besitzer (Platz in Enemies, -1 ohne), dessen
## Nummer, Schaden je Takt, Alter beim nächsten Takt]; im Abbild (Online-Koop) nur bis zur Art
var zones: Array = []
## Geschosse als Felder
var shot_alive := PackedByteArray()
var shot_kind := PackedByteArray()
var shot_x := PackedFloat32Array()
var shot_y := PackedFloat32Array()
var shot_vx := PackedFloat32Array()
var shot_vy := PackedFloat32Array()
var shot_life := PackedFloat32Array()
var shot_power := PackedFloat32Array()
var shot_high := 0
var shot_free := PackedInt32Array()
## Ringe unter den Abgeworbenen (Abwerben): Teilstücke je Ring, Punkte einmal angelegt und je Bild über Indizes neu
## gefüllt (Länge bleibt, solange gleich viele zu sehen sind), Einheitskreis einmal vorab (Review PR #68)
const RING_STEPS := 10
var _rings := PackedVector2Array()
var _unit_ring := PackedVector2Array()
## Zeichnet unter Tokens und Figuren (Bahnen, Meetings, Ringe)
var ground: Node2D


func setup(game_: Game) -> void:
	game = game_
	shot_alive.resize(SHOTS)
	shot_kind.resize(SHOTS)
	for array_name in ["shot_x", "shot_y", "shot_vx", "shot_vy", "shot_life", "shot_power"]:
		var floats := PackedFloat32Array()
		floats.resize(SHOTS)
		set(array_name, floats)
	shot_free.resize(SHOTS)
	for i in SHOTS:
		shot_free[i] = SHOTS - 1 - i
	ground = Node2D.new()
	ground.z_as_relative = false
	ground.z_index = -6
	add_child(ground)
	ground.draw.connect(_draw_ground)


## Kündigt eine Bahn an: Art, Besitzer (-1 ohne), Anfang, Richtung (Länge 1), Länge, Breite, Vorwarnzeit, Dauer
## danach, Winkelversatz (Fächer). Während der Vorwarnung folgt der Anfang dem Besitzer.
func lane(kind: int, owner: int, x: float, y: float, dx: float, dy: float, length: float, width: float, warn: float,
		active: float, offset: float = 0.0) -> void:
	var dir := Vector2(dx, dy).rotated(offset)
	lanes.append([x, y, dir.x, dir.y, length, width, 0.0, warn, active, kind, owner,
		game.enemies.serial[owner] if owner >= 0 else 0, offset])


## Neue Zielrichtung für die Ziellinien eines Besitzers (zielt beim Ausholen mit).
func aim(owner: int, dx: float, dy: float) -> void:
	for entry in lanes:
		if entry[10] == owner and float(entry[6]) < float(entry[7]):
			var dir := Vector2(dx, dy).rotated(float(entry[12]))
			entry[2] = dir.x
			entry[3] = dir.y


## Setzt ein Meeting an (oder mit kind CALL einen Kapitalabruf): Mitte, Radius, Vorwarnzeit, Dauer; ein Besitzer
## nimmt die Zone mit, wenn er fällt, power ist der Schaden je Takt (Tactics.CALL_TICK).
func zone(x: float, y: float, radius: float, warn: float, seconds: float, kind: int = MEETING, owner: int = -1,
		power: float = 0.0) -> void:
	zones.append([x, y, radius, 0.0, warn, seconds, kind, owner, game.enemies.serial[owner] if owner >= 0 else 0, power, warn])


## Wirft ein Geschoss: Art, Lage, Geschwindigkeit, Flugzeit, Schaden.
func shoot(kind: int, x: float, y: float, velocity: Vector2, seconds: float, power: float) -> void:
	if shot_free.is_empty():
		return
	var i := shot_free[shot_free.size() - 1]
	shot_free.resize(shot_free.size() - 1)
	shot_alive[i] = 1
	shot_kind[i] = kind
	shot_x[i] = x
	shot_y[i] = y
	shot_vx[i] = velocity.x
	shot_vy[i] = velocity.y
	shot_life[i] = seconds
	shot_power[i] = power
	if i >= shot_high:
		shot_high = i + 1


## Wie viele Meetings gerade angesetzt sind oder laufen (ohne Kapitalabrufe).
func meetings() -> int:
	var count := 0
	for entry in zones:
		if int(entry[6]) == MEETING:
			count += 1
	return count


## Wie viele Geschosse dieser Art gerade fliegen.
func flying(kind: int) -> int:
	var count := 0
	for i in shot_high:
		if shot_alive[i] == 1 and shot_kind[i] == kind:
			count += 1
	return count


func update(dt: float) -> void:
	var e := game.enemies
	# Bahnen: während der Vorwarnung folgt der Anfang dem Besitzer; weg, sobald er nicht mehr dabei ist
	var k := 0
	while k < lanes.size():
		var entry: Array = lanes[k]
		entry[6] += dt
		var owner: int = entry[10]
		var gone: bool = float(entry[6]) > float(entry[7]) + float(entry[8])
		if owner >= 0 and not gone:
			if e.state[owner] != Enemies.ALIVE or e.serial[owner] != int(entry[11]) or e.act[owner] == Tactics.CHASE:
				gone = true
			elif float(entry[6]) < float(entry[7]):
				entry[0] = e.px[owner]
				entry[1] = e.py[owner]
		if gone:
			lanes.remove_at(k)
		else:
			k += 1
	k = 0
	while k < zones.size():
		var entry: Array = zones[k]
		entry[3] += dt
		var owner: int = entry[7]
		if float(entry[3]) > float(entry[4]) + float(entry[5]) \
				or (owner >= 0 and (e.state[owner] != Enemies.ALIVE or e.serial[owner] != int(entry[8]))):
			zones.remove_at(k)
			continue
		# Kapitalabruf: brennt im Takt, sobald die Vorwarnung vorbei ist
		if int(entry[6]) == CALL and float(entry[3]) >= float(entry[10]):
			entry[10] = float(entry[10]) + Tactics.CALL_TICK
			var middle := Vector2(entry[0], entry[1])
			var r: float = entry[2]
			for figure in game.players:
				if not figure.downed and figure.position.distance_squared_to(middle) < r * r:
					game.hurt_player(float(entry[9]), figure, Game.Hurt.CALL, owner)
		k += 1
	# Geschosse: fliegen geradeaus, Schränke halten sie auf, eine Figur trifft es nur einmal
	var obstacles := game.obstacles
	var walls := obstacles.active()
	var walled := game.walls != null and game.walls.active()
	var reach := SHOT_RADIUS + Player.RADIUS
	for i in shot_high:
		if shot_alive[i] == 0:
			continue
		shot_life[i] -= dt
		var x := shot_x[i] + shot_vx[i] * dt
		var y := shot_y[i] + shot_vy[i] * dt
		# Mauern: die ganze Strecke des Schritts, damit auch ein schneller Wurf keine dünne Wand überspringt (Befund von Codex)
		var through := walled and game.walls.shot_stop(Vector2(shot_x[i], shot_y[i]), Vector2(x, y)) <= 1.0
		shot_x[i] = x
		shot_y[i] = y
		# Möbel und Mauern halten Würfe auf, Gitter nicht (Obstacles.blocked_shot)
		if shot_life[i] <= 0.0 or through or (walls and obstacles.blocked_shot(x, y, 2.0)):
			_pop(i)
			continue
		for figure in game.players:
			if figure.downed:
				continue
			var ox := figure.position.x - x
			var oy := figure.position.y - y
			if ox * ox + oy * oy < reach * reach:
				game.hurt_player(shot_power[i], figure, Game.Hurt.SHOT, i)
				_pop(i)
				break
	_update_rings()
	queue_redraw()
	ground.queue_redraw()


## Keine Ränder (WrapRule.apply): Geschosse der Gegner in ihr Abbild nächst der Mitte (cx, cy) einer Welt aus w × h.
## Bahnen und Meetings liegen kurz und nahe an den Figuren, die bleiben.
func wrap(cx: float, cy: float, w: float, h: float) -> void:
	for i in shot_high:
		if shot_alive[i] == 0:
			continue
		shot_x[i] += -w * floorf((shot_x[i] - cx) / w + 0.5)
		shot_y[i] += -h * floorf((shot_y[i] - cy) / h + 0.5)


func _pop(i: int) -> void:
	shot_alive[i] = 0
	shot_free.append(i)
	game.effects.poof(shot_x[i], shot_y[i])
	while shot_high > 0 and shot_alive[shot_high - 1] == 0:
		shot_high -= 1


## Wie schnell eine Figur hier laufen kann (in einem Meeting langsamer).
func drag(p: Vector2) -> float:
	for entry in zones:
		var r: float = entry[2]
		if int(entry[6]) == MEETING and float(entry[3]) >= float(entry[4]) \
				and p.distance_squared_to(Vector2(entry[0], entry[1])) < r * r:
			return Tactics.MEETING_SLOW
	return 1.0


## Feierabend: alles weg.
func clear() -> void:
	lanes.clear()
	zones.clear()
	for i in shot_high:
		if shot_alive[i] == 1:
			shot_alive[i] = 0
			shot_free.append(i)
	shot_high = 0


## Not-Aus: Geschosse und Meetings im Bild sind weg (die Bahnen gehen mit ihren Besitzern).
func clear_view(view: Rect2) -> void:
	for i in shot_high:
		if shot_alive[i] == 1 and view.has_point(Vector2(shot_x[i], shot_y[i])):
			_pop(i)
	var k := 0
	while k < zones.size():
		if view.has_point(Vector2(zones[k][0], zones[k][1])):
			zones.remove_at(k)
		else:
			k += 1


## Liegt der Punkt (mit diesem Rand) in der Bahn?
static func in_lane(lane: Array, x: float, y: float, reach: float) -> bool:
	var dx := float(lane[2])
	var dy := float(lane[3])
	var rx := x - float(lane[0])
	var ry := y - float(lane[1])
	var along := rx * dx + ry * dy
	return along > -reach and along < float(lane[4]) + reach and absf(ry * dx - rx * dy) < float(lane[5]) * 0.5 + reach


## Für den Autopiloten: Liegt p in einer angekündigten Bahn, einem Meeting oder in den nächsten horizon Sekunden auf
## dem Weg eines Geschosses?
func blocks(p: Vector2, horizon: float) -> bool:
	var reach := Player.RADIUS + 4.0
	for entry in lanes:
		var far := float(entry[4]) + float(entry[5]) + reach
		if int(entry[9]) != AIM and absf(p.x - float(entry[0])) < far and absf(p.y - float(entry[1])) < far \
				and in_lane(entry, p.x, p.y, reach):
			return true
	for entry in zones:
		if p.distance_to(Vector2(entry[0], entry[1])) < float(entry[2]) + reach:
			return true
	var hit := SHOT_RADIUS + reach
	for i in shot_high:
		if shot_alive[i] == 0:
			continue
		var rx := p.x - shot_x[i]
		var ry := p.y - shot_y[i]
		var vx := shot_vx[i]
		var vy := shot_vy[i]
		var t := (rx * vx + ry * vy) / (vx * vx + vy * vy)
		if t > 0.0 and t < minf(horizon, shot_life[i]):
			var mx := rx - vx * t
			var my := ry - vy * t
			if mx * mx + my * my < hit * hit:
				return true
	return false


## Für den Autopiloten: wohin es drängt, wenn p in angekündigten Bahnen, auf dem Weg von Geschossen (innerhalb von
## horizon Sekunden) oder in Meetings liegt: je Gefahr zur nächsten Seite hinaus, gewichtet nach Dringlichkeit,
## alles zusammengezählt; sonst Vector2.ZERO.
func push(p: Vector2, horizon: float) -> Vector2:
	var reach := Player.RADIUS + 4.0
	var sum := Vector2.ZERO
	for entry in lanes:
		if int(entry[9]) == AIM:
			continue
		var dir := Vector2(entry[2], entry[3])
		var rel := p - Vector2(entry[0], entry[1])
		var along := rel.dot(dir)
		var across := rel.dot(dir.orthogonal())
		if along > -reach and along < float(entry[4]) + reach and absf(across) < float(entry[5]) * 0.5 + reach:
			var weight := 3.0 if int(entry[9]) == CHARGE else 2.0
			sum += dir.orthogonal() * (1.0 if across >= 0.0 else -1.0) * weight
	for i in shot_high:
		if shot_alive[i] == 0:
			continue
		var v := Vector2(shot_vx[i], shot_vy[i])
		var rel := p - Vector2(shot_x[i], shot_y[i])
		var closing := rel.dot(v)
		if closing <= 0.0:
			continue
		var t := closing / v.length_squared()
		if t > minf(horizon, shot_life[i]):
			continue
		var miss := rel - v * t
		if miss.length() < SHOT_RADIUS + reach:
			var side := v.orthogonal().normalized()
			sum += side * (1.0 if miss.dot(side) >= 0.0 else -1.0) * (1.0 + (horizon - t) / horizon)
	for entry in zones:
		var off := p - Vector2(entry[0], entry[1])
		if off.length() < float(entry[2]) + reach:
			sum += off.normalized() if off.length() > 0.5 else Vector2.RIGHT
	return sum


# ---------------------------------------------------------------------------
# Abbild im Browser (Online-Koop): Bahnen, Meetings und Geschosse kommen mit dem Spielstand

## Geschosse aus dem Spielstand: [Art, x, y, vx, vy, Flugzeit] je Geschoss.
func replica_shots(list: Array) -> void:
	clear_shots()
	for entry in list:
		shoot(int(entry[0]), float(entry[1]), float(entry[2]), Vector2(entry[3], entry[4]), float(entry[5]), 0.0)


func clear_shots() -> void:
	for i in shot_high:
		if shot_alive[i] == 1:
			shot_alive[i] = 0
			shot_free.append(i)
	shot_high = 0


## Zwischen den Spielständen: altern, Geschosse weiterfliegen, Bahnen folgen ihren Besitzern.
func replica_frame(dt: float) -> void:
	var e := game.enemies
	for entry in lanes:
		entry[6] += dt
		var owner: int = entry[10]
		if owner >= 0 and owner < Enemies.CAP and e.state[owner] == Enemies.ALIVE and float(entry[6]) < float(entry[7]):
			entry[0] = e.px[owner]
			entry[1] = e.py[owner]
	for entry in zones:
		entry[3] += dt
	for i in shot_high:
		if shot_alive[i] == 1:
			shot_x[i] += shot_vx[i] * dt
			shot_y[i] += shot_vy[i] * dt
			shot_life[i] -= dt
	_update_rings()
	queue_redraw()
	ground.queue_redraw()


# ---------------------------------------------------------------------------
# Zeichnen

static func _pic(index: int) -> Rect2:
	return Rect2(index * 16, 0, 16, 16)


## Singularität: über einem Halluzinierten das „?“ (wippt langsam; holt er aus, rückt es neben das Warnzeichen), über einem
## Agenten, solange er nichts ausholt, das Zeichen der kopierten Fähigkeit.
func _draw_model_mark(i: int, idle: bool) -> void:
	var e := game.enemies
	var head := Vector2(e.px[i], e.py[i] - e.lift[i] - 18.0 * e.sprites[i].scale.y - 10.0)
	if e.flags[i] & EnemyTypes.F_DREAM:
		var at := head + (Vector2(0.0, roundf(sin(game.time * 2.5 + i) * 1.5)) if idle else Vector2(11.0, 2.0))
		draw_texture_rect_region(TEXTURE, Rect2(at - Vector2(8, 8), Vector2(16, 16)), _pic(PIC_DREAM))
		return
	if e.kind[i] != EnemyTypes.AGENT or not idle:
		return
	var pic := -1
	match e.style[i]:
		EnemyTypes.Style.LUNGE:
			pic = PIC_AGENT_LUNGE
		EnemyTypes.Style.CHARGE:
			pic = PIC_AGENT_CHARGE
		EnemyTypes.Style.GLIDE:
			pic = PIC_AGENT_GLIDE
		EnemyTypes.Style.KEEP:
			pic = PIC_SLIDE
	if pic >= 0:
		draw_texture_rect_region(TEXTURE, Rect2(head - Vector2(8, 8), Vector2(16, 16)), _pic(pic))


## Ausschnitt eines Bildzeichens in hazards.png (PIC_…), für andere, die über Köpfen oder am Boden zeichnen.
static func pic(index: int) -> Rect2:
	return _pic(index)


## Bildzeichen des Metaverse in hazards.png, hinten angehängt (tools/sprites.py HAZARDS): Ladekreisel in vier Stufen, Ping,
## KI-Funkeln, Beine, Konfetti, Blockartefakte (GlitchRule, AvatarCeo)
const PIC_NAMED := {"kreisel0": 22, "kreisel1": 23, "kreisel2": 24, "kreisel3": 25, "ping": 26, "funke": 27, "beine": 28,
	"konfetti": 29, "artefakt0": 30, "artefakt1": 31, "artefakt2": 32, "artefakt3": 33, "verbuendet": 38, "eingefroren": 39}


static func pic_named(pic_name: String) -> Rect2:
	return _pic(int(PIC_NAMED.get(pic_name, PIC_ALARM)))


func _draw_ground() -> void:
	# Meetings: Kreis wächst während der Vorwarnung, dann violette Fläche mit Restzeit und Termin in der Mitte
	for entry in zones:
		if int(entry[6]) == CALL:
			_draw_call(entry)
			continue
		var at := Vector2(entry[0], entry[1])
		var r: float = entry[2]
		var age: float = entry[3]
		var warn: float = entry[4]
		var life: float = entry[5]
		if age < warn:
			var u := age / warn
			ground.draw_circle(at, r * u, Color(0.6, 0.45, 1.0, 0.14))
			ground.draw_arc(at, r, 0.0, TAU, 36, Color(0.75, 0.6, 1.0, 0.3 + 0.5 * u), 1.0)
			ground.draw_texture_rect_region(TEXTURE, Rect2(at - Vector2(8, 8), Vector2(16, 16)), _pic(PIC_MEETING), Color(1, 1, 1, 0.4 + 0.5 * u))
		else:
			var fade := clampf((warn + life - age) / 0.4, 0.0, 1.0)
			ground.draw_circle(at, r, Color(0.5, 0.36, 0.92, 0.24 * fade))
			ground.draw_arc(at, r, 0.0, TAU, 36, Color(0.78, 0.64, 1.0, 0.85 * fade), 1.0)
			var rest := clampf((warn + life - age) / life, 0.0, 1.0)
			ground.draw_arc(at, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * rest, 28, Color(1.0, 1.0, 1.0, 0.45 * fade), 1.0)
			ground.draw_texture_rect_region(TEXTURE, Rect2(at - Vector2(8, 8), Vector2(16, 16)), _pic(PIC_MEETING), Color(1, 1, 1, fade))
	for entry in lanes:
		_draw_lane(entry)


## Ringnetz (einmal erzeugt): Kreis aus RING_SEGMENTS Stücken und zwei hellere Striche zwei Pixel weiter innen, je ein
## Pixel breites Band aus Dreiecken, Farben je Ecke.
static func _ring() -> ArrayMesh:
	if _ring_mesh != null:
		return _ring_mesh
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var r := Tactics.BACKING_RADIUS
	_band(points, colors, r, 0.0, TAU, RING_SEGMENTS, Color(1.0, 0.82, 0.3, 0.6))
	for side in [0.0, PI]:
		_band(points, colors, r - 2.0, side, side + RING_DASH, 6, Color(1.0, 0.9, 0.5, 1.0))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	_ring_mesh = ArrayMesh.new()
	_ring_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _ring_mesh


static func _band(points: PackedVector2Array, colors: PackedColorArray, r: float, from: float, to: float, pieces: int,
		color: Color) -> void:
	for k in pieces:
		var a := Vector2.from_angle(from + (to - from) * k / pieces)
		var b := Vector2.from_angle(from + (to - from) * (k + 1) / pieces)
		points.append_array([a * (r - 0.5), a * (r + 0.5), b * (r + 0.5), a * (r - 0.5), b * (r + 0.5), b * (r - 0.5)])
		for n in 6:
			colors.append(color)


## Ringe der Partner im Bild ins MultiMesh (je Schritt, nur wo gezeichnet wird; der Server zeichnet nicht). Unter den
## Meetings und Bahnen des Bodens wie bisher (show_behind_parent).
func _update_rings() -> void:
	if not (game.with_hud or game.replica):
		return
	if rings == null:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_2D
		multi.mesh = _ring()
		multi.instance_count = Enemies.CAP
		multi.visible_instance_count = 0
		rings = MultiMeshInstance2D.new()
		rings.multimesh = multi
		rings.show_behind_parent = true
		ground.add_child(rings)
	var e := game.enemies
	var state := e.state
	var style := e.style
	var flags := e.flags
	var act := e.act
	var px := e.px
	var py := e.py
	var view := game.view_rect().grow(Tactics.BACKING_RADIUS + 4.0)
	var turn := game.time * RING_TURN
	var multi := rings.multimesh
	# Abgeworbene Partner (Abwerben) sichern nicht mehr ab (Tactics.finish), also kein Ring
	var now := game.time
	var loyal := e.turn_live > now
	var turned := e.turned
	var n := 0
	for i in e.high:
		if state[i] == Enemies.ALIVE and style[i] == EnemyTypes.Style.FLANK and not (flags[i] & EnemyTypes.F_RING) \
				and act[i] != Tactics.CAST and view.has_point(Vector2(px[i], py[i])) and not (loyal and turned[i] > now):
			multi.set_instance_transform_2d(n, Transform2D(turn, Vector2(px[i], py[i] + FLOOR)))
			n += 1
	multi.visible_instance_count = n
	rings.self_modulate = Color(1.0, 1.0, 1.0, 0.45 + 0.1 * sin(game.time * 4.0))


## Kapitalabruf am Boden: Der goldene Ring flackert während der Vorwarnung immer schneller und röter, dann brennt er
## rot mit Fläche, Funken laufen ringsum, die Restzeit läuft ab.
func _draw_call(entry: Array) -> void:
	var at := Vector2(entry[0], float(entry[1]) + FLOOR)
	var r: float = entry[2]
	var age: float = entry[3]
	var warn: float = entry[4]
	var life: float = entry[5]
	var gold := Color(1.0, 0.82, 0.3)
	var red := Color(1.0, 0.18, 0.12)
	if age < warn:
		var u := age / warn
		var flicker := 0.5 + 0.5 * sin(age * (10.0 + 26.0 * u))
		var color := gold.lerp(red, clampf(u * 0.6 + flicker * 0.5, 0.0, 1.0))
		ground.draw_circle(at, r, Color(red, 0.05 + 0.1 * u * flicker))
		ground.draw_arc(at, r, 0.0, TAU, 36, Color(color, 0.45 + 0.45 * flicker), 1.0 + u)
		return
	var fade := clampf((warn + life - age) / 0.3, 0.0, 1.0)
	var glow := 0.75 + 0.25 * sin(age * 18.0)
	ground.draw_circle(at, r, Color(red, 0.16 * fade))
	ground.draw_arc(at, r, 0.0, TAU, 36, Color(red, 0.9 * fade * glow), 2.0)
	var turn := age * 2.4
	for k in 3:
		var start := turn + TAU * k / 3.0
		ground.draw_arc(at, r - 3.0, start, start + 0.5, 6, Color(1.0, 0.55, 0.3, 0.8 * fade), 1.0)
	var rest := clampf((warn + life - age) / life, 0.0, 1.0)
	ground.draw_arc(at, r + 3.0, -PI * 0.5, -PI * 0.5 + TAU * rest, 28, Color(1.0, 0.4, 0.3, 0.5 * fade), 1.0)


## Bahn am Boden: rote Fläche, die sich während der Vorwarnung füllt, Pfeile wandern in Laufrichtung;
## Ziellinien gestrichelt, kurz vor dem Wurf fest und heller.
func _draw_lane(entry: Array) -> void:
	var start := Vector2(entry[0], float(entry[1]) + FLOOR)
	var dir := Vector2(entry[2], entry[3])
	var length: float = entry[4]
	var age: float = entry[6]
	var warn: float = entry[7]
	var end := start + dir * length
	if int(entry[9]) == AIM:
		var locked := warn - age < Tactics.SLIDE_LOCK
		ground.draw_dashed_line(start + dir * 8.0, end, Color(1.0, 0.62, 0.2, 0.85 if locked else 0.45), 1.0, 3.0)
		return
	var side := dir.orthogonal() * float(entry[5]) * 0.5
	var u := clampf(age / warn, 0.0, 1.0) if warn > 0.0 else 1.0
	var warning := age < warn
	var fill := Color(1.0, 0.2, 0.15, 0.08 + 0.22 * u) if warning else Color(1.0, 0.4, 0.2, 0.16)
	ground.draw_colored_polygon(PackedVector2Array([start + side, end + side, end - side, start - side]), fill)
	var edge := Color(1.0, 0.3, 0.2, 0.45 + 0.45 * u) if warning else Color(1.0, 0.5, 0.3, 0.4)
	ground.draw_line(start + side, end + side, edge, 1.0)
	ground.draw_line(start - side, end - side, edge, 1.0)
	ground.draw_line(end + side, end - side, edge, 1.0)
	if not warning:
		return
	# Pfeile als Einzelstrecken in einem Aufruf (je Pfeil ein Linienzug wäre je ein Zeichenaufruf)
	var spacing := 14.0
	var shift := fmod(age * 40.0, spacing)
	var arrows := int((length - 10.0) / spacing)
	var wing := side * 0.6
	var strokes := PackedVector2Array()
	for k in arrows:
		var c := start + dir * (shift + 8.0 + k * spacing)
		strokes.append_array([c + wing - dir * 2.0, c + dir * 2.0, c + dir * 2.0, c - wing - dir * 2.0])
	if not strokes.is_empty():
		ground.draw_multiline(strokes, edge, 1.0)


## Über allem: Geschosse und was über den Köpfen steht.
func _draw() -> void:
	var t := game.time
	for i in shot_high:
		if shot_alive[i] == 0:
			continue
		var slide := shot_kind[i] == SLIDE
		# Folien trudeln, Kurszettel fliegen mit der Spitze voran, Kontoauszüge flattern
		var turn := t * 7.0 + i if slide else atan2(shot_vy[i], shot_vx[i])
		var pic := PIC_SLIDE if slide else PIC_TICKET
		if shot_kind[i] == STATEMENT:
			turn = sin(t * 9.0 + i) * 0.5
			pic = PIC_STATEMENT
		draw_set_transform(Vector2(shot_x[i], shot_y[i]), turn, Vector2.ONE)
		draw_texture_rect_region(TEXTURE, Rect2(-8, -8, 16, 16), _pic(pic))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var e := game.enemies
	var blink := 0.75 + 0.25 * sin(t * 24.0)
	# Felder lokal: die Schleife läuft je Bild über alle Plätze
	var act := e.act
	var state := e.state
	var style := e.style
	# Phishing-Mail: ein kleiner Haken über jedem Kompromittierten, links neben dem, was sonst dort steht; wippt langsam, die letzte
	# Viertelsekunde verblasst er. Nur, solange irgendwer kompromittiert ist (sonst kostet es nichts)
	var phished := e.phished
	var hooks := e.phish_live > t
	var hook := _pic(PIC_HOOK)
	# Singularität: „?“ über jedem Halluzinierten, Zeichen über jedem Agenten (nur mit der Temperatur)
	var model := game.temperature != null
	# Stechuhr (Yusuf): eine kleine Stechuhr rechts über jedem Eingefrorenen, ruhig (kein Wippen), die letzte Viertelsekunde
	# verblasst sie. Abwerben (Jannik): grüner Ring unter jedem Abgeworbenen und das Abzeichen der Verbündeten darüber wie
	# beim Frontier-Modell (Frontier.ALLY_RING, „verbuendet“), mit der Übernahme dauerhaft. Beides nur, solange es welche gibt;
	# die Ringe zusammen in einem draw_multiline
	var frozen := e.frozen
	var frosts := e.freeze_live > t
	var frost := pic_named("eingefroren")
	var turned := e.turned
	var allies := e.turn_live > t
	var badge := pic_named("verbuendet")
	if _unit_ring.is_empty():
		_unit_ring.resize(RING_STEPS + 1)
		for n in RING_STEPS + 1:
			_unit_ring[n] = Vector2.from_angle(TAU * n / RING_STEPS)
	var ring_points := 0
	for i in e.high:
		if hooks and phished[i] > t and state[i] == Enemies.ALIVE:
			var top := Vector2(e.px[i] - 6.0, e.py[i] - e.lift[i] - 18.0 * e.sprites[i].scale.y - 9.0 + sin(t * 3.0 + i))
			draw_texture_rect_region(TEXTURE, Rect2(top - Vector2(8, 8), Vector2(16, 16)), hook,
				Color(1, 1, 1, clampf((phished[i] - t) * 4.0, 0.0, 1.0)))
		if frosts and frozen[i] > t and state[i] == Enemies.ALIVE:
			var top := Vector2(e.px[i] + 7.0, e.py[i] - e.lift[i] - 18.0 * e.sprites[i].scale.y - 8.0)
			draw_texture_rect_region(TEXTURE, Rect2(top - Vector2(8, 8), Vector2(16, 16)), frost,
				Color(1, 1, 1, clampf((frozen[i] - t) * 4.0, 0.0, 1.0)))
		if allies and turned[i] > t and state[i] == Enemies.ALIVE:
			var feet := Vector2(e.px[i], e.py[i] + e.radius[i] * 0.6)
			var r := e.radius[i] + 4.0
			var squash := Vector2(r, r * 0.6)
			if ring_points + RING_STEPS * 2 > _rings.size():
				_rings.resize(ring_points + RING_STEPS * 2)
			for n in RING_STEPS:
				_rings[ring_points] = feet + _unit_ring[n] * squash
				_rings[ring_points + 1] = feet + _unit_ring[n + 1] * squash
				ring_points += 2
			var head := Vector2(e.px[i], e.py[i] - e.lift[i] - 18.0 * e.sprites[i].scale.y - 12.0)
			draw_texture_rect_region(TEXTURE, Rect2(head - Vector2(8, 8), Vector2(16, 16)), badge)
		var a := act[i]
		var idle := a == Tactics.CHASE or a == Tactics.DASH or a == Tactics.RECOVER
		if model and state[i] == Enemies.ALIVE:
			_draw_model_mark(i, idle)
		if idle or state[i] != Enemies.ALIVE:
			continue
		var head := Vector2(e.px[i], e.py[i] - e.lift[i] - 18.0 * e.sprites[i].scale.y - 10.0)
		var pic := PIC_ALARM
		var color := Color(1, 1, 1, blink)
		if a == Tactics.SCARED:
			pic = PIC_SWEAT
			color = Color.WHITE
			head += Vector2(7.0, 6.0)
		elif a == Tactics.CAST:
			# Beim Kapitalabruf ein Ausrufezeichen, beim Meeting der Termin
			pic = PIC_ALARM if style[i] == EnemyTypes.Style.FLANK else PIC_MEETING
		elif style[i] == EnemyTypes.Style.KEEP:
			pic = PIC_SLIDE
		draw_texture_rect_region(TEXTURE, Rect2(head - Vector2(8, 8), Vector2(16, 16)), _pic(pic), color)
	if ring_points > 0:
		if _rings.size() != ring_points:
			_rings.resize(ring_points)
		draw_multiline(_rings, Frontier.ALLY_RING, 1.5)
