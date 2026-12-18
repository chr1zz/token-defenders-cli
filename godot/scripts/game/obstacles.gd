class_name Obstacles
extends Node2D
## Was auf der Karte im Weg steht: Serverschränke, kaputte Maschinen, Sofas und Statuen, auf dem Cloud-Campus
## Schreibtischinseln und Umzugskartons, in der Mining-Halle Reihen von Rigs, in der Steueroase Briefkästen, Palmen,
## Liegestühle und auf manchen Inseln eine Villa (nur an Land, TideRule.shore). Fest aus der
## Lage gewürfelt in Feldern zu 256 Pixeln wie die Deko, beim Zurücklaufen also wieder genauso. Figur
## und Gegner kommen nicht hindurch, Geschosse und Tokens schon.
##
## Für schnelle Abfragen führt es ein grobes Raster (Zellen zu 32 Pixeln) um die Figur: Jede Zelle
## kennt die Hindernisse, die einem Körper darin nahe kommen können. Neu gebaut wird es erst, wenn die
## Figur 128 Pixel weiter ist. Die Bilder stehen y-sortiert zwischen Figur und Gegnern.
##
## Mauern (Walls, seit dem Konzept docs/konzept-mauern.md): Ihre Rechtecke kommen beim Neubau des Rasters dazu, je Rechteck
## mit seiner Art (rkind, Walls.KIND_*; Möbel 0). push_out und blocked halten an allen an, blocked_shot lässt durch, was
## Würfe nicht aufhält (Gitter), detour geht nur um Möbel (um Wände führt der Weg aus Walls). Möbel in den Grundrissen
## kommen über chunk dazu, zufälliges Mobiliar bleibt von Gebäuden und ihren Türen weg (Walls.keeps).

const CHUNK := 256
const CELL := 32.0
const GRID_W := 48
const GRID_H := 36
const SNAP := 128.0
## Zusammenstöße rechnen mit der Körpermitte (12 Pixel über den Füßen) und einem Kreis von 7 Pixeln.
## Damit die Füße am Rand der Grundfläche stehen bleiben, liegt das Rechteck für Zusammenstöße um so
## viel höher und ist entsprechend flacher, bei schmalen Grundflächen nur eine Linie.
const FEET := 12.0
const BODY := 7.0
## So weit reicht ein Hindernis ins Raster hinaus: größter Körper, der ausweicht (Gegner mit 80 %
## ihres Radius, die Heuschrecke also mit 16 Pixeln), und etwas Luft
const REACH := 18.0
## Um den Startpunkt bleibt alles frei
const START_FREE := 120.0
const VIEW_MARGIN := 64.0
## Reihen der Serverschränke im Feld (Unterkante), dazwischen breite Gänge
const RACK_ROWS := [60.0, 188.0]
const MACHINES := {"drehbank": 3.0, "presse": 2.0, "foerderband": 2.0, "paletten": 3.0, "stapler": 1.2, "faesser": 2.0}
const LOUNGE := {"pflanze": 4.0, "sofa": 2.0, "vitrine": 1.5, "stier": 0.8}
## Cloud-Campus: Schreibtischinseln (zwei Tische nebeneinander), halb abgebaute Plätze, Umzugskartons; dazu mit
## CAMPUS_RACKS ein kurzes Stück Serverschränke (CAMPUS_RACK_COUNT) auf einer der Reihen CAMPUS_RACK_ROWS
const CAMPUS := {"schreibtisch": 3.0, "abgebaut": 1.5, "kartons": 2.5}
const CAMPUS_RACKS := 0.7
const CAMPUS_RACK_COUNT := Vector2i(2, 3)
const CAMPUS_RACK_ROWS := [72.0, 200.0]
## Mining-Halle: eine Reihe Mining-Rigs je Feld (Unterkante RIG_ROW), in Stücken zu RIG_COUNT Rigs mit Lücken
## RIG_GAP, manche enden mit einem Heizlüfter; dazwischen ab und zu ein Palettenstapel (RIG_PALLETS). Rigs und
## Heizlüfter sind Wärmequellen (heat_gap, HeatRule); dicht an dicht wäre überall Hitze, deshalb nur eine Reihe je Feld
const RIG_ROW := 100.0
const RIG_COUNT := Vector2i(2, 3)
const RIG_GAP := Vector2(60.0, 110.0)
const RIG_KEEP := 0.85
const RIG_HEATER := 0.35
const RIG_PALLETS := 0.4
const HEAT_ITEMS := ["rig", "heizer"]
## Steueroase: Briefkästen in Reihen und einzeln, Palmen, Liegestühle, nur an Land (mindestens OASE_LAND hinter dem Strand
## bei Ebbe, TideRule.shore), je Feld OASE_COUNT; auf jeder VILLA_EVERY-ten Insel (auch der ersten) eine Villa, fest an
## VILLA_AT von der Inselmitte
const OASE := {"briefkaesten": 3.0, "briefkasten": 2.2, "palme": 2.4, "liegestuhl": 0.8}
const OASE_COUNT := Vector2i(2, 4)
const OASE_LAND := 24.0
const VILLA_EVERY := 3
const VILLA_AT := Vector2(230.0, -150.0)
## Metaverse: je Feld mit META_ROOM ein schwebender Meetingraum, sonst META_COUNT Teile aus META (Low-Poly-Bäume,
## schwebende Schreibtische, Holo-Sockel, Render-Server); Render-Server sind die Wärmequellen der Hitze (heat_gap,
## HeatRule). Mit META_MISSING wird ein Teil zum Würfel mit fehlender Textur (mit eigener, normaler Kollision). Die Welt
## wiederholt sich (WrapRule): Inhalt und Zufall eines Feldes hängen nur von seiner Lage modulo WrapRule.CHUNKS ab, und um
## jedes Abbild des Startpunkts bleibt es frei.
const META := {"polybaum": 2.4, "vr_desk": 2.0, "sockel": 1.2, "renderfarm": 1.3}
const META_ROOM := 0.3
const META_COUNT := Vector2i(1, 3)
const META_MISSING := 0.04
const META_HEAT := ["renderfarm"]
## Handelssaal: je Feld HANDEL_COUNT Teile aus HANDEL, nur an Land der achteckigen Pits (mindestens HANDEL_LAND hinter dem Strand
## bei Ebbe); Kurstafeln und Serverschränke der Händler sind die Wärmequellen der Hitze (heat_gap, HeatRule)
const HANDEL := {"kurstafel": 2.0, "pult": 2.4, "rack": 1.4, "zettelhaufen": 1.2}
const HANDEL_COUNT := Vector2i(2, 4)
const HANDEL_LAND := 24.0
const HANDEL_HEAT := ["kurstafel", "rack"]
## Singularität: je Feld SING_COUNT Teile aus SING (Knoten-Cluster, Gewichtsmatrizen, GPU-Racks, schwebende Kontextfenster)
const SING := {"knotencluster": 2.0, "gewichtsmatrix": 1.6, "gpu_rack": 1.4, "kontextfenster": 1.2}
const SING_COUNT := Vector2i(2, 4)
## Abstand, den ein Hindernis zu den anderen im Feld hält (Platz zum Durchlaufen)
const SPACING := 30.0
const BLINK := 0.45
## Wie weit über den eigenen Rand hinaus ein Boss nach Hindernissen schaut (detour)
const DETOUR_LOOK := 10.0

var game: Game
var kind := ""
## Feld → [Bilder [Name, links, Unterkante], Rechtecke (x0, y0, x1, y1 hintereinander)]
var chunks := {}
## Felder mit Bildern im Baum: Feld → Node2D
var views := {}
var layer: Node2D
## Rechtecke um die Figur und das Raster dazu: je Zelle eine verkettete Liste von Verweisen
var rx0 := PackedFloat32Array()
var ry0 := PackedFloat32Array()
var rx1 := PackedFloat32Array()
var ry1 := PackedFloat32Array()
var cell_first := PackedInt32Array()
var link_rect := PackedInt32Array()
var link_next := PackedInt32Array()
var grid_x0 := INF
var grid_y0 := INF
var blink := 0.0
var blink_step := 0
## Wärmequellen um die Figur (Mining-Halle): Grundflächen der Rigs und Heizlüfter als x0, y0, x1, y1 hintereinander,
## mit dem Raster neu gesammelt; dazu Hindernisse, die erst in der Runde entstehen (Rigs der Miner, set_extra)
var heat_rects := PackedFloat32Array()
var extra := PackedFloat32Array()
## Rechtecke je Feld außerhalb des Rasters (blocked_shot_wide), bis zum nächsten _rebuild
var _outer := {}
## Metaverse: Felder wiederholen sich (WrapRule), Inhalt aus dem Feld der Grundperiode
var periodic := false
## Handelssaal: achteckige Pits (TideRule.octagon)
var octagon := false
## Weitere Stellen, die frei bleiben wie der Start (keep_free: der Praktikant weit draußen, seit 0.32), je mit ihrem Radius
var free_spots: Array[Vector2] = []
## Rack 42 (Rack42.area samt Rand): Felder, die das berühren, bleiben ganz leer, auch im Metaverse (nicht periodisch)
var void_area := Rect2()
## Art je Rechteck im Raster (Walls.KIND_*, Möbel 0), Mauern der Karte (null ohne) und ob überhaupt etwas im Weg steht
var rkind := PackedByteArray()
var walls: Walls
var on := false
var free_radii: Array[float] = []


func setup(game_: Game, map: Dictionary) -> void:
	game = game_
	kind = str(map.get("obstacles", ""))
	periodic = "raender" in map.get("rules", [])
	octagon = bool(map.get("octagon", false))
	on = kind != ""
	cell_first.resize(GRID_W * GRID_H)
	cell_first.fill(-1)
	layer = Node2D.new()
	layer.y_sort_enabled = true
	game.world.add_child(layer)


## Mauern der Karte (Game.build, gleich nach setup): Mit Mauern steht auch auf Karten ohne Möbel etwas im Weg.
func use_walls(walls_: Walls) -> void:
	walls = walls_ if walls_ != null and walls_.active() else null
	on = kind != "" or walls != null


func active() -> bool:
	return on


## Raster um die Figur nachführen; neu gebaut wird nur, wenn sie 128 Pixel weiter ist.
func follow(center: Vector2) -> void:
	if not on:
		return
	var x0 := floorf(center.x / SNAP) * SNAP - GRID_W * CELL * 0.5
	var y0 := floorf(center.y / SNAP) * SNAP - GRID_H * CELL * 0.5
	if x0 == grid_x0 and y0 == grid_y0:
		return
	grid_x0 = x0
	grid_y0 = y0
	_rebuild()


func _rebuild() -> void:
	rx0.clear()
	ry0.clear()
	rx1.clear()
	ry1.clear()
	link_rect.clear()
	link_next.clear()
	rkind.clear()
	cell_first.fill(-1)
	heat_rects.clear()
	_outer.clear()
	var first := Vector2i(floori((grid_x0 - REACH) / CHUNK), floori((grid_y0 - REACH) / CHUNK))
	var last := Vector2i(floori((grid_x0 + GRID_W * CELL + REACH) / CHUNK), floori((grid_y0 + GRID_H * CELL + REACH) / CHUNK))
	for cy in range(first.y, last.y + 1):
		for cx in range(first.x, last.x + 1):
			var entry := chunk(Vector2i(cx, cy))
			var rects: PackedFloat32Array = entry[1]
			for k in range(0, rects.size(), 4):
				_link(rects[k], rects[k + 1], rects[k + 2], rects[k + 3])
			heat_rects.append_array(entry[2])
	for k in range(0, extra.size(), 4):
		_link(extra[k], extra[k + 1], extra[k + 2], extra[k + 3])
	# Mauern: Fenster in Walls um dieselbe Mitte, ihre Rechtecke mit Art
	if walls != null:
		walls.follow(Vector2(grid_x0 + GRID_W * CELL * 0.5, grid_y0 + GRID_H * CELL * 0.5))
		var area := Rect2(grid_x0 - REACH, grid_y0 - REACH, GRID_W * CELL + REACH * 2.0, GRID_H * CELL + REACH * 2.0)
		var rects := PackedFloat32Array()
		var kinds := PackedByteArray()
		walls.collect_rects(area, rects, kinds)
		for k in kinds.size():
			_link(rects[k * 4], rects[k * 4 + 1], rects[k * 4 + 2], rects[k * 4 + 3], kinds[k])
	# Felder weit weg vergessen, sie lassen sich jederzeit neu würfeln
	for key: Vector2i in chunks.keys():
		if (key.x < first.x - 2 or key.x > last.x + 2 or key.y < first.y - 2 or key.y > last.y + 2) and not views.has(key):
			chunks.erase(key)


func _link(x0: float, y0: float, x1: float, y1: float, kind_: int = 0) -> void:
	var index := rx0.size()
	rx0.append(x0)
	ry0.append(y0)
	rx1.append(x1)
	ry1.append(y1)
	rkind.append(kind_)
	var gx0 := maxi(0, floori((x0 - REACH - grid_x0) / CELL))
	var gx1 := mini(GRID_W - 1, floori((x1 + REACH - grid_x0) / CELL))
	var gy0 := maxi(0, floori((y0 - REACH - grid_y0) / CELL))
	var gy1 := mini(GRID_H - 1, floori((y1 + REACH - grid_y0) / CELL))
	for gy in range(gy0, gy1 + 1):
		for gx in range(gx0, gx1 + 1):
			var c := gy * GRID_W + gx
			link_rect.append(index)
			link_next.append(cell_first[c])
			cell_first[c] = link_rect.size() - 1


func _cell_of(x: float, y: float) -> int:
	var gx := floori((x - grid_x0) / CELL)
	var gy := floori((y - grid_y0) / CELL)
	if gx < 0 or gy < 0 or gx >= GRID_W or gy >= GRID_H:
		return -1
	return gy * GRID_W + gx


## Schiebt einen Körper (Mitte, Radius) aus allen Hindernissen hinaus und liefert die neue Lage. Zwei Durchläufe über
## die Rechtecke der Zelle: Was ein Rechteck herausschiebt, kann dicht neben dem nächsten landen (Rigs der Miner stehen
## manchmal nur 30 Pixel auseinander), das der erste Durchlauf schon hinter sich hatte; der zweite schiebt es heraus
## (Befund von Codex). Passt der Körper gar nicht dazwischen, bleibt eine Näherung, die der nächste Schritt weiterschiebt.
## Körper über REACH (die Saugflotte mit RAM-Upgrade, bis gut 20 Pixel) reichen über die Zelle der Mitte hinaus: Für sie
## gehen auch die Nachbarzellen mit, in die ihr Rand über REACH hinaus reicht (Befund von Codex); alle anderen fragen wie
## bisher genau eine Zelle ab.
func push_out(x: float, y: float, r: float) -> Vector2:
	if not on:
		return Vector2(x, y)
	var spread := maxf(0.0, r - REACH)
	for _pass in 2:
		var gx0 := floori((x - grid_x0) / CELL)
		var gy0 := floori((y - grid_y0) / CELL)
		if gx0 < 0 or gy0 < 0 or gx0 >= GRID_W or gy0 >= GRID_H:
			break
		var gx1 := gx0
		var gy1 := gy0
		if spread > 0.0:
			gx0 = maxi(0, floori((x - spread - grid_x0) / CELL))
			gx1 = mini(GRID_W - 1, floori((x + spread - grid_x0) / CELL))
			gy0 = maxi(0, floori((y - spread - grid_y0) / CELL))
			gy1 = mini(GRID_H - 1, floori((y + spread - grid_y0) / CELL))
		var moved := false
		for gy in range(gy0, gy1 + 1):
			for gx in range(gx0, gx1 + 1):
				var l := cell_first[gy * GRID_W + gx]
				while l >= 0:
					var k := link_rect[l]
					var nx := clampf(x, rx0[k], rx1[k])
					var ny := clampf(y, ry0[k], ry1[k])
					var ox := x - nx
					var oy := y - ny
					var d2 := ox * ox + oy * oy
					if d2 < r * r:
						moved = true
						if d2 > 0.0001:
							var d := sqrt(d2)
							x = nx + ox / d * r
							y = ny + oy / d * r
						else:
							# Mitte im Hindernis: zur nächsten Kante hinaus
							var left := x - rx0[k]
							var right := rx1[k] - x
							var up := y - ry0[k]
							var down := ry1[k] - y
							var least := minf(minf(left, right), minf(up, down))
							if least == left:
								x = rx0[k] - r
							elif least == right:
								x = rx1[k] + r
							elif least == up:
								y = ry0[k] - r
							else:
								y = ry1[k] + r
					l = link_next[l]
		if not moved:
			break
	return Vector2(x, y)


## Weg um ein Hindernis für Bosse und Elite (Bosses._toward, Enemies.update): Läuft ein Körper (Mitte at, Radius r)
## in Richtung dir gleich gegen ein Hindernis, geht es an dessen Kante entlang zu dem Ende, über das der Weg zum Ziel
## kürzer ist; sonst bleibt die Richtung. Bis 0.17.16 liefen sie geradewegs dagegen und blieben hängen, etwa der
## Heuschrecken-Partner an den Racks im Rechenzentrum, wenn ein Token dahinter lag. Die Racks einer Reihe haben
## Lücken von mindestens 40 Pixeln, das Ende einer Gruppe liegt also immer frei.
func detour(at: Vector2, target: Vector2, dir: Vector2, r: float) -> Vector2:
	if not on:
		return dir
	var probe := at + dir * (r + DETOUR_LOOK)
	var c := _cell_of(probe.x, probe.y)
	if c < 0:
		return dir
	var l := cell_first[c]
	while l >= 0:
		var k := link_rect[l]
		# Nur um Möbel; um Wände führt der Weg aus Walls (Flow-Field, route)
		if rkind[k] != Walls.KIND_FURNITURE:
			l = link_next[l]
			continue
		var ox := probe.x - clampf(probe.x, rx0[k], rx1[k])
		var oy := probe.y - clampf(probe.y, ry0[k], ry1[k])
		if ox * ox + oy * oy < r * r:
			return _around(k, at, target, dir, r)
		l = link_next[l]
	return dir


## Richtung an der Kante des Hindernisses k entlang. Steht der Körper schon schräg vor einer Ecke, bleibt die Richtung
## (push_out lässt ihn um die Ecke gleiten).
func _around(k: int, at: Vector2, target: Vector2, dir: Vector2, r: float) -> Vector2:
	var gap := r + 2.0
	if at.y < ry0[k] or at.y > ry1[k]:
		# Darüber oder darunter: waagerechte Kante, links oder rechts herum
		var left := rx0[k] - gap
		var right := rx1[k] + gap
		if at.x <= left or at.x >= right:
			return dir
		var via_left := absf(at.x - left) + absf(target.x - left)
		var via_right := absf(at.x - right) + absf(target.x - right)
		return Vector2(-1.0 if via_left <= via_right else 1.0, 0.0)
	# Daneben: senkrechte Kante, oben oder unten herum
	var top := ry0[k] - gap
	var bottom := ry1[k] + gap
	if at.y <= top or at.y >= bottom:
		return dir
	var via_top := absf(at.y - top) + absf(target.y - top)
	var via_bottom := absf(at.y - bottom) + absf(target.y - bottom)
	return Vector2(0.0, -1.0 if via_top <= via_bottom else 1.0)


## Hindernisse, die erst in der Runde entstehen (Rigs der Miner, Mining): Rechtecke für Zusammenstöße der Körpermitte als
## x0, y0, x1, y1 hintereinander (wie rect_for). Das Raster wird gleich neu gebaut.
func set_extra(rects: PackedFloat32Array) -> void:
	if rects == extra:
		return
	extra = rects.duplicate()
	if not on:
		return
	grid_x0 = INF
	follow(game.view_center())


## Rechteck für Zusammenstöße zu einer Grundfläche (links, Unterkante, Breite, Tiefe), wie bei den festen Hindernissen.
static func rect_for(left: float, bottom: float, width: float, foot: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var top := bottom - foot - 2.0 - (FEET - BODY)
	out.append_array([left + 1.0, top, left + width - 1.0, maxf(top, bottom + 2.0 - FEET - BODY)])
	return out


## Abstand eines Punkts (etwa der Füße) zur nächsten Wärmequelle der Reihen (Grundfläche eines Rigs oder Heizlüfters),
## INF ohne (alle Karten außer der Mining-Halle).
func heat_gap(x: float, y: float) -> float:
	var best := INF
	var rects := heat_rects
	for k in range(0, rects.size(), 4):
		var ox := x - clampf(x, rects[k], rects[k + 2])
		var oy := y - clampf(y, rects[k + 1], rects[k + 3])
		var d2 := ox * ox + oy * oy
		if d2 < best:
			best = d2
	return sqrt(best) if best < INF else INF


## Ob ein Körper (Mitte, Radius) ein Hindernis berührt.
func blocked(x: float, y: float, r: float) -> bool:
	if not on:
		return false
	var c := _cell_of(x, y)
	if c < 0:
		return false
	var l := cell_first[c]
	while l >= 0:
		var k := link_rect[l]
		var ox := x - clampf(x, rx0[k], rx1[k])
		var oy := y - clampf(y, ry0[k], ry1[k])
		if ox * ox + oy * oy < r * r:
			return true
		l = link_next[l]
	return false


## Wie blocked, für Würfe und Geschosse (Hazards, Grafikkarte): Möbel halten sie auf wie bisher, von den Wänden nur, was
## Würfe aufhält (Walls.SHOT: Wand, Glas, Stellwand, Block; Gitter nicht).
func blocked_shot(x: float, y: float, r: float) -> bool:
	if not on:
		return false
	var c := _cell_of(x, y)
	if c < 0:
		return false
	var l := cell_first[c]
	while l >= 0:
		var k := link_rect[l]
		var kd := rkind[k]
		if kd == Walls.KIND_FURNITURE or int(Walls.KIND_BITS[kd]) & Walls.SHOT:
			var ox := x - clampf(x, rx0[k], rx1[k])
			var oy := y - clampf(y, ry0[k], ry1[k])
			if ox * ox + oy * oy < r * r:
				return true
		l = link_next[l]
	return false


## Wie blocked_shot, aber auch außerhalb des Rasters um die Figur (GRID_W × GRID_H Zellen, auf SNAP gerundet: mindestens
## 640 px neben der Mitte). Ein breites Bild reicht weiter, und update_view zeichnet dort Möbel (Review PR #68). Draußen
## aus einer Liste je Feld (_outer_rects: alle Rechtecke, die Schüsse aufhalten und das Feld samt REACH berühren), einmal
## angelegt und bis zum nächsten Umbau des Rasters behalten: keine Listen je Abfrage (Stressball fragt je Ball und Schritt
## mehrmals, 9. Codex-Durchgang). Für Kreise bis REACH.
func blocked_shot_wide(x: float, y: float, r: float) -> bool:
	if not on:
		return false
	if _cell_of(x, y) >= 0:
		return blocked_shot(x, y, r)
	return _touches(_outer_rects(Vector2i(floori(x / CHUNK), floori(y / CHUNK))), x, y, r)


## Rechtecke, die Schüsse aufhalten und dieses Feld (samt REACH) berühren: aus den Feldern rundum (ein Möbel kann über die
## Feldgrenze ragen), den Zusatzrechtecken und den Mauern. Beim ersten Mal angelegt, _rebuild leert die Liste.
func _outer_rects(key: Vector2i) -> PackedFloat32Array:
	var known: Variant = _outer.get(key)
	if known != null:
		return known
	var area := Rect2(Vector2(key) * CHUNK, Vector2(CHUNK, CHUNK)).grow(REACH)
	var out := PackedFloat32Array()
	for ky in range(key.y - 1, key.y + 2):
		for kx in range(key.x - 1, key.x + 2):
			_keep_touching(chunk(Vector2i(kx, ky))[1], area, out)
	_keep_touching(extra, area, out)
	if walls != null:
		var rects := PackedFloat32Array()
		var kinds := PackedByteArray()
		walls.collect_rects(area, rects, kinds)
		for k in kinds.size():
			var kd := kinds[k]
			if kd == Walls.KIND_FURNITURE or int(Walls.KIND_BITS[kd]) & Walls.SHOT:
				_keep_touching(rects.slice(k * 4, k * 4 + 4), area, out)
	_outer[key] = out
	return out


## Die Rechtecke aus rects, die area berühren, an out anhängen.
static func _keep_touching(rects: PackedFloat32Array, area: Rect2, out: PackedFloat32Array) -> void:
	for k in range(0, rects.size(), 4):
		if rects[k + 2] >= area.position.x and rects[k] <= area.end.x and rects[k + 3] >= area.position.y \
				and rects[k + 1] <= area.end.y:
			out.append_array(rects.slice(k, k + 4))


## Berührt ein Kreis eines der Rechtecke (je vier Werte: links, oben, rechts, unten)?
static func _touches(rects: PackedFloat32Array, x: float, y: float, r: float) -> bool:
	for k in range(0, rects.size(), 4):
		var ox := x - clampf(x, rects[k], rects[k + 2])
		var oy := y - clampf(y, rects[k + 1], rects[k + 3])
		if ox * ox + oy * oy < r * r:
			return true
	return false


# ---------------------------------------------------------------------------
# Würfeln je Feld

## Inhalt eines Feldes, beim ersten Mal gewürfelt: [Bilder, Rechtecke].
func chunk(key: Vector2i) -> Array:
	if chunks.has(key):
		return chunks[key]
	if void_area.has_area() and void_area.intersects(Rect2(Vector2(key) * CHUNK, Vector2(CHUNK, CHUNK))):
		var empty := [[], PackedFloat32Array(), PackedFloat32Array()]
		chunks[key] = empty
		return empty
	# Ohne Ränder (Metaverse): dasselbe wie im Feld der Grundperiode, nur verschoben
	if periodic and WrapRule.base_chunk(key) != key:
		var base := WrapRule.base_chunk(key)
		var source := chunk(base)
		var offset := Vector2(key - base) * CHUNK
		var moved_items: Array = []
		for item: Array in source[0]:
			moved_items.append([item[0], float(item[1]) + offset.x, float(item[2]) + offset.y])
		var moved := [moved_items, _moved(source[1], offset), _moved(source[2], offset)]
		chunks[key] = moved
		return moved
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) ^ hash(kind)
	var items: Array = []
	var rects := PackedFloat32Array()
	var heat := PackedFloat32Array()
	var origin := Vector2(key) * CHUNK
	match kind:
		"racks":
			_racks(rng, origin, items, rects)
		"machines":
			_scatter(rng, origin, items, rects, MACHINES, 2, 4)
		"lounge":
			_scatter(rng, origin, items, rects, LOUNGE, 1, 3)
		"campus":
			_campus(rng, origin, items, rects)
		"rigs":
			_rigs(rng, origin, items, rects, heat)
		"oase":
			_oase(rng, origin, key, items, rects)
		"metaverse":
			_metaverse(rng, origin, items, rects, heat)
		"handel":
			_handel(rng, origin, items, rects, heat)
		"singularitaet":
			_scatter(rng, origin, items, rects, SING, SING_COUNT.x, SING_COUNT.y)
	# Möbel der Grundrisse (Walls): Schrankreihen, Schreibtische, Kartons in den Gebäuden
	if walls != null:
		walls.furniture_in(key, items, rects)
	var entry := [items, rects, heat]
	chunks[key] = entry
	return entry


## Zwei Reihen Serverschränke je Feld, in Stücken zu drei bis sechs Schränken mit Lücken dazwischen;
## manche Stücke enden mit einem Klimaschrank.
func _racks(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array) -> void:
	var unit: float = AtlasIndex.OBSTACLES["rack"][2]
	var cooler: float = AtlasIndex.OBSTACLES["klima"][2]
	for row_y: float in RACK_ROWS:
		var x := 16.0 + rng.randf_range(0.0, 40.0)
		while x < CHUNK - 16.0 - unit * 2.0:
			var count := mini(rng.randi_range(3, 6), int((CHUNK - 16.0 - x) / unit))
			var cooled := rng.randf() < 0.3 and x + count * unit + cooler <= CHUNK - 16.0
			var keep := rng.randf() < 0.88
			var width := count * unit + (cooler if cooled else 0.0)
			if count >= 2 and keep and _free_of_start(origin.x + x, origin.y + row_y, width):
				for k in count:
					items.append(["rack", origin.x + x + k * unit, origin.y + row_y])
				if cooled:
					items.append(["klima", origin.x + x + count * unit, origin.y + row_y])
				_rect(origin.x + x, origin.y + row_y, width, AtlasIndex.OBSTACLES["rack"][4], rects)
			x += width + rng.randf_range(40.0, 72.0)


## Einzelne Hindernisse locker verstreut, mit Platz zum Durchlaufen dazwischen.
func _scatter(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array, table: Dictionary, low: int, high: int) -> void:
	var taken: Array[Rect2] = []
	_scatter_around(rng, origin, items, rects, table, low, high, taken)


## Wie _scatter, nur dass schon Belegtes (taken, um SPACING vergrößert) frei bleibt. Ein Schreibtisch kommt als Insel
## aus zwei Tischen nebeneinander: ein Rechteck doppelter Breite, zwei Bilder.
func _scatter_around(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array, table: Dictionary,
		low: int, high: int, taken: Array[Rect2]) -> void:
	for k in rng.randi_range(low, high):
		var obstacle := _pick(rng, table)
		var info: Array = AtlasIndex.OBSTACLES[obstacle]
		var pieces := 2 if obstacle == "schreibtisch" else 1
		var width: float = float(info[2]) * pieces
		var foot: float = info[4]
		for attempt in 8:
			var left := origin.x + floorf(rng.randf_range(16.0, CHUNK - 16.0 - width))
			var bottom := origin.y + floorf(rng.randf_range(16.0 + info[3], CHUNK - 16.0))
			var area := Rect2(left, bottom - foot, width, foot).grow(SPACING)
			if taken.any(func(other: Rect2) -> bool: return other.intersects(area)):
				continue
			if _free_of_start(left, bottom, width):
				for piece in pieces:
					items.append([obstacle, left + piece * float(info[2]), bottom])
				_rect(left, bottom, width, foot, rects)
				taken.append(area)
			break


## Cloud-Campus: mit CAMPUS_RACKS ein kurzes Stück Serverschränke auf einer der Reihen (wie im Rechenzentrum, nur
## kürzer), dann zwei bis drei Schreibtischinseln, abgebaute Plätze und Kartonstapel drumherum.
func _campus(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array) -> void:
	var taken: Array[Rect2] = []
	if rng.randf() < CAMPUS_RACKS:
		var unit: float = AtlasIndex.OBSTACLES["rack"][2]
		var foot: float = AtlasIndex.OBSTACLES["rack"][4]
		var count := rng.randi_range(CAMPUS_RACK_COUNT.x, CAMPUS_RACK_COUNT.y)
		var width := count * unit
		var row_y: float = CAMPUS_RACK_ROWS[rng.randi_range(0, CAMPUS_RACK_ROWS.size() - 1)]
		var x := floorf(rng.randf_range(16.0, CHUNK - 16.0 - width))
		if _free_of_start(origin.x + x, origin.y + row_y, width):
			for k in count:
				items.append(["rack", origin.x + x + k * unit, origin.y + row_y])
			_rect(origin.x + x, origin.y + row_y, width, foot, rects)
			taken.append(Rect2(origin.x + x, origin.y + row_y - foot, width, foot).grow(SPACING))
	_scatter_around(rng, origin, items, rects, CAMPUS, 2, 3, taken)


## Mining-Halle: eine Reihe Rigs in Stücken zu zwei bis drei, manche mit Heizlüfter am Ende, große Lücken dazwischen;
## Grundflächen der Stücke als Wärmequellen (heat). Dazu mit RIG_PALLETS ein Palettenstapel zwischen den Reihen.
func _rigs(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array, heat: PackedFloat32Array) -> void:
	var unit: float = AtlasIndex.OBSTACLES["rig"][2]
	var foot: float = AtlasIndex.OBSTACLES["rig"][4]
	var warm: float = AtlasIndex.OBSTACLES["heizer"][2]
	var x := 12.0 + rng.randf_range(0.0, 50.0)
	while x < CHUNK - 12.0 - unit * 2.0:
		var count := mini(rng.randi_range(RIG_COUNT.x, RIG_COUNT.y), int((CHUNK - 12.0 - x) / unit))
		var heated := rng.randf() < RIG_HEATER and x + count * unit + warm <= CHUNK - 12.0
		var keep := rng.randf() < RIG_KEEP
		var width := count * unit + (warm if heated else 0.0)
		if count >= 2 and keep and _free_of_start(origin.x + x, origin.y + RIG_ROW, width):
			for k in count:
				items.append(["rig", origin.x + x + k * unit, origin.y + RIG_ROW])
			if heated:
				items.append(["heizer", origin.x + x + count * unit, origin.y + RIG_ROW])
			_rect(origin.x + x, origin.y + RIG_ROW, width, foot, rects)
			heat.append_array([origin.x + x, origin.y + RIG_ROW - foot, origin.x + x + width, origin.y + RIG_ROW])
		x += width + rng.randf_range(RIG_GAP.x, RIG_GAP.y)
	if rng.randf() < RIG_PALLETS:
		var info: Array = AtlasIndex.OBSTACLES["paletten"]
		var left := origin.x + floorf(rng.randf_range(16.0, CHUNK - 16.0 - float(info[2])))
		var bottom := origin.y + floorf(rng.randf_range(196.0, 236.0))
		if _free_of_start(left, bottom, float(info[2])):
			items.append(["paletten", left, bottom])
			_rect(left, bottom, float(info[2]), float(info[4]), rects)


## Steueroase: auf manchen Inseln die Villa (wenn ihre Stelle in diesem Feld liegt), dann Briefkästen, Palmen und
## Liegestühle locker verstreut, nur an Land.
func _oase(rng: RandomNumberGenerator, origin: Vector2, key: Vector2i, items: Array, rects: PackedFloat32Array) -> void:
	var taken: Array[Rect2] = []
	var seen := {}
	for corner in [Vector2.ZERO, Vector2(CHUNK, 0.0), Vector2(0.0, CHUNK), Vector2(CHUNK, CHUNK)]:
		var island := TideRule.island_of(origin + corner)
		if seen.has(island):
			continue
		seen[island] = true
		var anchor := island + VILLA_AT
		if Vector2i(floori(anchor.x / CHUNK), floori(anchor.y / CHUNK)) != key or not villa_on(island):
			continue
		var info: Array = AtlasIndex.OBSTACLES["villa"]
		var left := floorf(anchor.x - float(info[2]) * 0.5)
		var bottom := floorf(anchor.y)
		items.append(["villa", left, bottom])
		_rect(left, bottom, float(info[2]), float(info[4]), rects)
		taken.append(Rect2(left, bottom - float(info[3]), float(info[2]), float(info[3])).grow(SPACING))
	for k in rng.randi_range(OASE_COUNT.x, OASE_COUNT.y):
		var obstacle := _pick(rng, OASE)
		var info: Array = AtlasIndex.OBSTACLES[obstacle]
		var width: float = info[2]
		var foot: float = info[4]
		for attempt in 8:
			var left := origin.x + floorf(rng.randf_range(16.0, CHUNK - 16.0 - width))
			var bottom := origin.y + floorf(rng.randf_range(16.0 + info[3], CHUNK - 16.0))
			var area := Rect2(left, bottom - foot, width, foot).grow(SPACING)
			if taken.any(func(other: Rect2) -> bool: return other.intersects(area)):
				continue
			if not _on_land(left, bottom, width, foot, OASE_LAND, false):
				continue
			if _free_of_start(left, bottom, width):
				items.append([obstacle, left, bottom])
				_rect(left, bottom, width, foot, rects)
				taken.append(area)
			break


## Rechtecke (x0, y0, x1, y1 hintereinander) um offset verschoben.
static func _moved(rects: PackedFloat32Array, offset: Vector2) -> PackedFloat32Array:
	var out := rects.duplicate()
	for k in range(0, out.size(), 2):
		out[k] += offset.x
		out[k + 1] += offset.y
	return out


## Metaverse: mit META_ROOM ein schwebender Meetingraum mitten im Feld, sonst einzelne Teile locker verstreut; Render-Server
## heizen (heat), manchmal fehlt einem Teil die Textur (Karo-Würfel mit eigener Grundfläche).
func _metaverse(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array, heat: PackedFloat32Array) -> void:
	var taken: Array[Rect2] = []
	if rng.randf() < META_ROOM and AtlasIndex.OBSTACLES.has("meetingraum"):
		var info: Array = AtlasIndex.OBSTACLES["meetingraum"]
		var left := origin.x + floorf(rng.randf_range(24.0, CHUNK - 24.0 - float(info[2])))
		var bottom := origin.y + floorf(rng.randf_range(32.0 + float(info[3]), CHUNK - 24.0))
		if _free_of_start(left, bottom, float(info[2])):
			items.append(["meetingraum", left, bottom])
			_rect(left, bottom, float(info[2]), float(info[4]), rects)
			taken.append(Rect2(left, bottom - float(info[4]), float(info[2]), float(info[4])).grow(SPACING))
	for k in rng.randi_range(META_COUNT.x, META_COUNT.y):
		var obstacle := _pick(rng, META)
		# Manchmal fehlt die Textur: ein Karo-Würfel mit eigener Grundfläche (nie statt eines Render-Servers, der heizt)
		if rng.randf() < META_MISSING and obstacle != "renderfarm" and AtlasIndex.OBSTACLES.has("karowuerfel"):
			obstacle = "karowuerfel"
		if not AtlasIndex.OBSTACLES.has(obstacle):
			continue
		var info: Array = AtlasIndex.OBSTACLES[obstacle]
		var width: float = info[2]
		var foot: float = info[4]
		for attempt in 8:
			var left := origin.x + floorf(rng.randf_range(16.0, CHUNK - 16.0 - width))
			var bottom := origin.y + floorf(rng.randf_range(16.0 + info[3], CHUNK - 16.0))
			var area := Rect2(left, bottom - foot, width, foot).grow(SPACING)
			if taken.any(func(other: Rect2) -> bool: return other.intersects(area)):
				continue
			if _free_of_start(left, bottom, width):
				items.append([obstacle, left, bottom])
				_rect(left, bottom, width, foot, rects)
				taken.append(area)
				if obstacle in META_HEAT:
					heat.append_array([left, bottom - foot, left + width, bottom])
			break


## Handelssaal: Kurstafeln, Händlerpulte, Serverschränke und Zettelhaufen locker verstreut, nur an Land der Pits; Kurstafeln
## und Serverschränke heizen (heat).
func _handel(rng: RandomNumberGenerator, origin: Vector2, items: Array, rects: PackedFloat32Array, heat: PackedFloat32Array) -> void:
	var taken: Array[Rect2] = []
	for k in rng.randi_range(HANDEL_COUNT.x, HANDEL_COUNT.y):
		var obstacle := _pick(rng, HANDEL)
		var info: Array = AtlasIndex.OBSTACLES[obstacle]
		var width: float = info[2]
		var foot: float = info[4]
		for attempt in 8:
			var left := origin.x + floorf(rng.randf_range(16.0, CHUNK - 16.0 - width))
			var bottom := origin.y + floorf(rng.randf_range(16.0 + info[3], CHUNK - 16.0))
			var area := Rect2(left, bottom - foot, width, foot).grow(SPACING)
			if taken.any(func(other: Rect2) -> bool: return other.intersects(area)):
				continue
			if not _on_land(left, bottom, width, foot, HANDEL_LAND, true):
				continue
			if _free_of_start(left, bottom, width):
				items.append([obstacle, left, bottom])
				_rect(left, bottom, width, foot, rects)
				taken.append(area)
				if obstacle in HANDEL_HEAT:
					heat.append_array([left, bottom - foot, left + width, bottom])
			break


## Steht eine Villa auf dieser Insel (Mitte)? Jede VILLA_EVERY-te, die erste immer.
static func villa_on(island: Vector2) -> bool:
	var cx := roundi(island.x / TideRule.PERIOD.x)
	var cy := roundi(island.y / TideRule.PERIOD.y)
	return posmod(cx + 2 * cy, VILLA_EVERY) == 0


## Liegt die Grundfläche ganz an Land (land hinter dem Strand bei Ebbe, bei oct auf dem Achteck des Handelssaals)?
static func _on_land(left: float, bottom: float, width: float, foot: float, land: float, oct: bool) -> bool:
	for at in [Vector2(left, bottom), Vector2(left + width, bottom), Vector2(left, bottom - foot - 12.0),
			Vector2(left + width, bottom - foot - 12.0)]:
		if TideRule.shore(at.x, at.y, oct) > -land:
			return false
	return true


func _pick(rng: RandomNumberGenerator, table: Dictionary) -> String:
	var total := 0.0
	for weight: float in table.values():
		total += weight
	var roll := rng.randf() * total
	for obstacle: String in table:
		roll -= table[obstacle]
		if roll <= 0.0:
			return obstacle
	return table.keys()[0]


## Grundfläche (links, Unterkante, Breite, Tiefe) als Rechteck für Zusammenstöße der Körpermitte.
func _rect(left: float, bottom: float, width: float, foot: float, rects: PackedFloat32Array) -> void:
	var top := bottom - foot - 2.0 - (FEET - BODY)
	rects.append(left + 1.0)
	rects.append(top)
	rects.append(left + width - 1.0)
	rects.append(maxf(top, bottom + 2.0 - FEET - BODY))


func _free_of_start(left: float, bottom: float, width: float) -> bool:
	# Nicht auf Grundrissen und nicht vor ihren Türen (Walls.KEEP)
	if walls != null and walls.keeps(left, bottom, width):
		return false
	if not _free_of(Vector2.ZERO, left, bottom, width):
		return false
	for k in free_spots.size():
		if not _free_of(free_spots[k], left, bottom, width, free_radii[k]):
			return false
	return true


## Hält diese Stelle frei wie den Start (START_FREE ringsum, oder so weit radius sagt: der Kreis um den Praktikanten braucht
## mehr, InternSpot.CLEAR); vor dem ersten follow in ihrer Nähe aufrufen.
func keep_free(spot: Vector2, radius: float = START_FREE) -> void:
	free_spots.append(spot)
	free_radii.append(radius)


func _free_of(spot: Vector2, left: float, bottom: float, width: float, radius: float = START_FREE) -> bool:
	if periodic:
		# Jedes Abbild der Stelle bleibt frei: im Abbild nächst der Stelle prüfen
		var near := WrapRule.near(Vector2(left + width * 0.5, bottom), spot)
		left = near.x - width * 0.5
		bottom = near.y
	var area := Rect2(left, bottom - 48.0, width, 48.0)
	var nearest := Vector2(clampf(spot.x, area.position.x, area.end.x), clampf(spot.y, area.position.y, area.end.y))
	return nearest.distance_to(spot) > radius


# ---------------------------------------------------------------------------
# Bilder

## Bilder für die Felder im Bild anlegen und die übrigen wegräumen; Serverschränke blinken.
func update_view(center: Vector2, size: Vector2, delta: float) -> void:
	if not on:
		return
	var reach := size * 0.5 + Vector2(VIEW_MARGIN, VIEW_MARGIN + 48.0)
	var first := Vector2i(floori((center.x - reach.x) / CHUNK), floori((center.y - reach.y) / CHUNK))
	var last := Vector2i(floori((center.x + reach.x) / CHUNK), floori((center.y + reach.y) / CHUNK))
	var wanted := {}
	for cy in range(first.y, last.y + 1):
		for cx in range(first.x, last.x + 1):
			var key := Vector2i(cx, cy)
			wanted[key] = true
			if not views.has(key):
				views[key] = _make_view(key)
	for key: Vector2i in views.keys():
		if not wanted.has(key):
			views[key].queue_free()
			views.erase(key)
	blink += delta
	if blink >= BLINK:
		blink = 0.0
		blink_step += 1
		for view: Node2D in views.values():
			for sprite: Sprite2D in view.get_meta("blinking", []):
				var info: Array = AtlasIndex.OBSTACLES[sprite.get_meta("obstacle", "rack")]
				var frame := (blink_step + int(sprite.get_meta("phase", 0))) & 1
				sprite.region_rect.position.x = info[0] + frame * info[2]


func _make_view(key: Vector2i) -> Node2D:
	var view := Node2D.new()
	view.y_sort_enabled = true
	var blinking: Array[Sprite2D] = []
	for item: Array in chunk(key)[0]:
		var info: Array = AtlasIndex.OBSTACLES[item[0]]
		var sprite := Sprite2D.new()
		sprite.texture = Art.OBSTACLES
		sprite.centered = false
		sprite.region_enabled = true
		sprite.region_rect = Rect2(info[0], info[1], info[2], info[3])
		# Sortiert wird nach der Lage: so hoch wie die Körpermitte einer Figur, die an der Unterkante steht
		sprite.position = Vector2(item[1], item[2] - 12.0)
		sprite.offset = Vector2(0.0, 12.0 - float(info[3]))
		if int(info[5]) > 1:
			sprite.set_meta("phase", int(item[1] / 20.0) % 3)
			sprite.set_meta("obstacle", item[0])
			blinking.append(sprite)
		view.add_child(sprite)
	view.set_meta("blinking", blinking)
	layer.add_child(view)
	return view


## Weltriss (Metaverse, GlitchRule): Bilder, deren Unterkante im Band y bis y + height liegt, um shift zur Seite; shift 0
## setzt alle zurück. Nur das Bild, die Rechtecke bleiben.
func tear(y: float, height: float, shift: float) -> void:
	for view: Node2D in views.values():
		for sprite in view.get_children():
			if not sprite is Sprite2D:
				continue
			var foot := (sprite as Sprite2D).position.y + 12.0
			(sprite as Sprite2D).offset.x = shift if shift != 0.0 and foot >= y and foot < y + height else 0.0
