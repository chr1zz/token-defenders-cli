class_name Walls
extends Node2D
## Mauern und Gebäude auf den Karten (Konzept docs/konzept-mauern.md; Wunsch von chrizz, 29.11.2026: „auf den karten muss
## es auch gebäude ähnliche mauern und hindernisse geben“). Die Grundrisse stehen als Daten in WallPlans; hier entstehen
## sie je Runde aus dem Seed, und alles, was im Spiel nach ihnen fragt, fragt hier.
##
## Entscheidungen von chrizz (29.11.2026): Grundrisse je Runde aus festen Bausteinen über den Seed, Start immer frei; Wände
## niedrig in Dreiviertelansicht unter der Welt; keine zerstörbaren Wände; Wände halten alle Geschosse auf, auch die eigenen
## Waffen der Figuren (Tabelle „Was Wände aufhalten“ im Konzept); gegen Camping offene Räume, „Raum gebucht“ und Schwärme
## über Wände (die beiden letzten in Stufe 2), kein Camper-Bot.
##
## Blöcke: Die Karte ist in Blöcke zu BLOCK Zellen geteilt, Block (0, 0) liegt mittig um den Start und bleibt frei. Am
## möglichen Fundort des Praktikanten (InternSpot.choose) steht immer der Praktikantenraum (WallPlans.INTERN_ROOM,
## intern_room), mittig auf der Stelle, auch wenn diesmal keiner draußen sitzt: Der Kreis liegt ganz darin, die Blöcke um ihn
## bleiben frei. In jedem anderen Block steht mit WallPlans „free“ keiner, sonst ein Grundriss, gewählt nach Gewicht,
## gespiegelt und im Block versetzt (MARGIN Zellen Abstand zum Rand). Der Zufall kommt aus dem Rundenseed, aber aus eigenen Generatoren je Block (wie
## InternSpot.choose): Der Spielzufall bleibt, wie er war, gleicher Seed gibt dieselben Wände, auch im Abbild beim
## Online-Koop (ohne Zusatzdaten im Spielstand) und im Tagesauftrag. Gebaut wird ein Block erst, wenn jemand nach ihm fragt.
##
## Je Zelle zählen Bits (WALK, SHOT, SIGHT, JUMP, FLOW): Was hält sie auf? Für schnelle Fragen führt Walls ein Fenster
## aus WIN_W × WIN_H Zellen um die Bildmitte (ein Image im Format R8, die Gebäude werden mit blit_rect hineinkopiert, neu
## gesetzt, wenn Obstacles sein Raster verschiebt).
##
## Körper: Die Wände kommen als Rechtecke in Obstacles (collect_rects), wie die Möbel und mit ihrer Art (KIND_*): Figur und
## Gegner schiebt dasselbe push_out, wer springt, kommt nur über Möbel und Stellwände (Enemies._avoid_obstacles). Die
## Rechtecke liegen wie bei den Möbeln um FEET höher (Lage ist die Körpermitte): Die Füße bleiben vor der gezeichneten Wand
## stehen, niemand steht hinter einer Front. Wo zwei Rechtecke aneinanderstoßen (Ecke, Wandstück an Wandstück), greifen sie
## JOIN Pixel ineinander, sonst bliebe dort eine Lücke, durch die kleine Körper schlüpfen.
##
## Weg der Gegner: Flow-Field (Breitensuche ab den Zellen der stehenden Figuren) über FIELD_W × FIELD_H Zellen um die
## Bildmitte, neu, wenn eine Figur die Zelle wechselt oder das Feld weiterrückt, höchstens alle FIELD_EVERY Sekunden. Ist der
## Weg einer Zelle so lang wie die Manhattan-Entfernung zur nächsten Figur, steht keine Wand im Weg, die einen Umweg verlangt:
## Der Gegner läuft wie bisher geradeaus (mit allen Laufstilen). Sonst zeigt flow_code die Richtung zum steilsten der acht
## Nachbarn (schräg nur, wenn beide Nachbarzellen frei sind), die Laufstile biegen davon ab. Ohne Wand im Feld wird nichts
## gerechnet. Bots und Bosse mit anderen Zielen (Token, Koffer) fragen route: eine Breitensuche ab dem Ziel, kurz gemerkt.

const CELL := 16.0
## Blockgröße in Zellen (768 Pixel = 3 × 3 Felder zu 256) und Abstand der Gebäude zum Rand des Blocks
const BLOCK := 48
const BLOCK_PX := 768.0
const MARGIN := 3
## So weit hält sich zufälliges Mobiliar (Obstacles) von einem Gebäude fern (Pixel): auch vor den Türen bleibt es frei
const KEEP := 32.0
## Fenster in Zellen, Raster des Verschiebens (Pixel, wie Obstacles.SNAP)
const WIN_W := 160
const WIN_H := 120
const SNAP := 128.0
## Flow-Field: Zellen um die Bildmitte, Raster des Weiterrückens (Zellen), höchstens so oft neu (Sekunden)
const FIELD_W := 64
const FIELD_H := 48
const FIELD_SNAP := 4
const FIELD_EVERY := 0.1
## Füße 12 Pixel unter der Körpermitte (Obstacles.FEET)
const FEET := 12.0
## Rechtecke an einer Fuge so weit ineinander (Pixel)
const JOIN := 4.0
## Was eine Zelle aufhält (Bits): Körper, Geschosse und Würfe, die Sicht (Sprungketten, Laserpointer), wer springt, den Weg
## der Gegner (auch Möbel im Grundriss, damit das Feld um die Schrankreihen führt)
const WALK := 1
const SHOT := 2
const SIGHT := 4
const JUMP := 8
const FLOW := 16
## Art eines Rechtecks in Obstacles (rkind): Möbel wie bisher, dann die Wände
const KIND_FURNITURE := 0
const KIND_WALL := 1
const KIND_GLASS := 2
const KIND_CAGE := 3
const KIND_PARTITION := 4
const KIND_BLOCK := 5
## Bits je Art (Möbel: nur Körper, und wer springt, kommt drüber)
const KIND_BITS := [WALK, 31, 27, 25, 19, 31]
## Je Code aus WallPlans bis FURNISHED: Bits, Art des Rechtecks (−1: keins), Zeile der Kachel im Thema (−1: keine Wand);
## Möbel (ab FURNISHED) haben nur FLOW, kein Rechteck der Wände und keine Kachel
const CODE_BITS := [0, 31, 31, 27, 25, 19, 31, 31, 0, 0, 0, 0, 0, 0, 31, 0]
const CODE_KIND := [-1, KIND_WALL, KIND_WALL, KIND_GLASS, KIND_CAGE, KIND_PARTITION, KIND_BLOCK, KIND_BLOCK, -1, -1, -1, -1,
	-1, -1, KIND_BLOCK, -1]
const CODE_ROW := [-1, 0, 0, 1, 2, 4, 3, 3, -1, -1, -1, -1, -1, -1, 3, -1]
## Richtungen des Wegs: flow_code 2 bis 9 (Osten, Südosten, Süden, Südwesten, Westen, Nordwesten, Norden, Nordosten);
## STRAIGHT heißt geradeaus wie bisher, 0 ist noch nicht gerechnet
const STRAIGHT := 1
const DIRS := [Vector2(1.0, 0.0), Vector2(0.70710678, 0.70710678), Vector2(0.0, 1.0), Vector2(-0.70710678, 0.70710678),
	Vector2(-1.0, 0.0), Vector2(-0.70710678, -0.70710678), Vector2(0.0, -1.0), Vector2(0.70710678, -0.70710678)]
const DX := [1, 1, 0, -1, -1, -1, 0, 1]
const DY := [0, 1, 1, 1, 0, -1, -1, -1]
## Wege für Bots und Bosse (route): Feld um Start und Ziel (Zellen), so lange gemerkt (Sekunden), so weit voraus gezielt
const ROUTE_SIZE := 48
const ROUTE_LIFE := 0.5
const ROUTE_AHEAD := 6
## Freie Stelle suchen (free_spot): so viele Ringe um die Zelle
const SEARCH := 12
## Bilder: so weit über das Bild hinaus stehen die Gebäude schon
const VIEW_MARGIN := 96.0


## Ein Gebäude: ein Grundriss an seiner Stelle, gespiegelt, mit allem, was daraus folgt.
class Building:
	var id := ""
	## Ecke oben links in Zellen der Welt, Größe in Zellen
	var cell := Vector2i.ZERO
	var size := Vector2i.ZERO
	## Je Zelle der Code (WallPlans) und die Bits, die Bits auch als Bild (R8) zum Kopieren ins Fenster
	var codes := PackedByteArray()
	var bits := PackedByteArray()
	var image: Image
	## Rechtecke für Zusammenstöße der Körpermitte (x0, y0, x1, y1 hintereinander) und ihre Art
	var rects := PackedFloat32Array()
	var kinds := PackedByteArray()
	## Die Wände als Rechtecke in Zellen der Welt für Minimap und Kartenansicht: x0, y0, x1, y1 (ohne Ende), Art
	var outline := PackedInt32Array()
	## Möbel im Grundriss je Feld (Obstacles.CHUNK): Feld → [Bilder [Name, links, Unterkante], Rechtecke]
	var furniture := {}
	## Kacheln zum Zeichnen: x, y (Pixel ab der Ecke), Nummer in walls.png; erst beim ersten Bild gerechnet
	var tiles := PackedInt32Array()
	var tiled := false
	## Fläche in Weltpixeln und die Fläche, von der zufälliges Mobiliar wegbleibt
	var bounds := Rect2()
	var keep := Rect2()
	var view: Node2D
	## Buchbare Räume („Raum gebucht“, RoomBooking): je Zelle die Nummer des Raums plus 1 (0: keiner; leer, wenn das Gebäude
	## keinen hat), je Raum die Fläche in Weltpixeln (umschließendes Rechteck der Zellen mit „:“)
	var room_of := PackedByteArray()
	var room_rects: Array[Rect2] = []
	## Notausgangsschilder (Themen mit „signs“): Mitte jedes Schilds in Weltpixeln, für die Lichtpunkte im Dunkeln
	var signs := PackedVector2Array()


var game: Game
## Satz aus WallPlans.SETS ("" ohne Mauern), erste Zeile des Themas in walls.png, Notausgangsschilder über den Türen, Anteil
## freier Blöcke, Grundrisse
var set_id := ""
var theme_row := 0
var with_signs := false
var free_share := 0.25
var plans: Array = []
var total_weight := 0.0
## Zufall der Mauern aus dem Seed
var salt := 0
## Blöcke ohne zufälligen Grundriss (der Start)
var reserved: Array[Vector2i] = []
## Block → Building (null: frei), beim ersten Fragen gebaut
var blocks := {}
## Der Praktikantenraum am Fundort (null ohne Mauern oder ohne Stelle) und weitere fest gesetzte Räume (place_room)
var intern_room: Building
var fixed: Array[Building] = []
## Fenster: Ecke in Zellen, Bits als Bild und als Feld
var win_x0 := 0
var win_y0 := 0
var win_img: Image
var win_bits := PackedByteArray()
var win_ready := false
## Flow-Field: an, wenn es gerechnet ist und eine Wand darin liegt; Ecke in Zellen, Weg je Zelle (−1: nicht erreichbar oder
## zu), Richtung je Zelle (Cache, 0 noch nicht gerechnet), Bits, Zellen der Figuren (x, y im Feld)
var flow_on := false
var flow_x0 := 0
var flow_y0 := 0
var flow_dist := PackedInt32Array()
var flow_code := PackedByteArray()
var flow_bits := PackedByteArray()
var flow_src := PackedInt32Array()
var flow_queue := PackedInt32Array()
var flow_left := 0.0
var _flow_key := PackedInt32Array()
## Wege (route): Zielzelle → [Zeit, Ecke x, Ecke y, Breite, Höhe, Weg je Zelle, Bits]
var routes := {}
## Gebäude mit Bild im Baum
var shown: Array[Building] = []


func setup(game_: Game, map: Dictionary) -> void:
	game = game_
	var entry: Dictionary = WallPlans.SETS.get(str(map.get("walls", "")), {})
	# Ohne Ränder (Metaverse) gibt es keine Mauern: Die Blöcke müssten die Periode teilen (Konzept, Ausblick)
	if entry.is_empty() or "raender" in map.get("rules", []):
		return
	set_id = str(map.get("walls", ""))
	var theme: Dictionary = WallPlans.THEMES.get(str(entry.get("theme", "rz")), {"row": 0})
	theme_row = int(theme["row"])
	with_signs = bool(theme.get("signs", false))
	free_share = float(entry.get("free", 0.25))
	plans = entry.get("plans", [])
	for plan: Dictionary in plans:
		total_weight += float(plan.get("weight", 1.0))
	var map_id := str(map.get("id", ""))
	salt = hash("%d/mauern/%s" % [game.rng.seed, map_id])
	reserved.append(Vector2i.ZERO)
	win_img = Image.create(WIN_W, WIN_H, false, Image.FORMAT_R8)
	flow_dist.resize(FIELD_W * FIELD_H)
	flow_code.resize(FIELD_W * FIELD_H)
	flow_queue.resize(FIELD_W * FIELD_H)
	# Fundort des Praktikanten: der Praktikantenraum in jeder Art Runde, auch wenn diesmal keiner draußen sitzt (so bleiben
	# die Wände bei gleichem Seed überall gleich, im Tagesauftrag, bei Bots und im Abbild beim Online-Koop)
	var spot := InternSpot.choose(game.rng.seed, map_id, game.tide)
	if spot != Vector2.INF:
		intern_room = _set_room(WallPlans.INTERN_ROOM, spot)


## Gibt es auf dieser Karte Mauern?
func active() -> bool:
	return set_id != ""


# ---------------------------------------------------------------------------
# Blöcke und Gebäude

## Block, in dem ein Punkt der Welt liegt.
static func block_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x + BLOCK_PX * 0.5) / BLOCK_PX), floori((p.y + BLOCK_PX * 0.5) / BLOCK_PX))


## Das Gebäude dieses Blocks (null: frei), beim ersten Fragen gebaut.
func building_of(key: Vector2i) -> Building:
	if blocks.has(key):
		return blocks[key]
	var made: Building = null
	if not key in reserved and not plans.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([salt, key.x, key.y])
		if rng.randf() >= free_share:
			var plan := _pick(rng)
			var mirror := str(plan.get("mirror", ""))
			var flip_x := "x" in mirror and rng.randf() < 0.5
			var flip_y := "y" in mirror and rng.randf() < 0.5
			var rows: Array = plan["rows"]
			var w := str(rows[0]).length()
			var h := rows.size()
			var ox := MARGIN + rng.randi_range(0, maxi(0, BLOCK - w - 2 * MARGIN))
			var oy := MARGIN + rng.randi_range(0, maxi(0, BLOCK - h - 2 * MARGIN))
			made = make_building(plan, Vector2i(key.x * BLOCK - BLOCK / 2 + ox, key.y * BLOCK - BLOCK / 2 + oy), flip_x, flip_y)
	blocks[key] = made
	return made


func _pick(rng: RandomNumberGenerator) -> Dictionary:
	var roll := rng.randf() * total_weight
	for plan: Dictionary in plans:
		roll -= float(plan.get("weight", 1.0))
		if roll <= 0.0:
			return plan
	return plans[plans.size() - 1]


## Setzt einen Raum mittig auf diese Stelle (die Füße einer Figur, die dort steht, liegen in der Mitte); die Blöcke, die er
## samt MARGIN Zellen Flur berührt, bekommen keinen eigenen Grundriss. Vor dem ersten Fragen in der Nähe aufrufen (wie
## Obstacles.keep_free), also beim Aufbau der Runde. Den Praktikantenraum setzt setup selbst (intern_room).
func place_room(plan: Dictionary, center: Vector2) -> Building:
	if set_id == "":
		return null
	var room := _set_room(plan, center)
	fixed.append(room)
	return room


func _set_room(plan: Dictionary, center: Vector2) -> Building:
	var rows: Array = plan["rows"]
	var w := str(rows[0]).length()
	var h := rows.size()
	var corner := Vector2i(roundi(center.x / CELL - w * 0.5), roundi((center.y + FEET) / CELL - h * 0.5))
	var room := make_building(plan, corner, false, false)
	# Ringsum wenigstens so viel Flur wie zwischen zwei Gebäuden in Blöcken (zweimal MARGIN)
	var clear_of := room.bounds.grow(MARGIN * CELL)
	var first := block_of(clear_of.position)
	var last := block_of(clear_of.end)
	for by in range(first.y, last.y + 1):
		for bx in range(first.x, last.x + 1):
			blocks[Vector2i(bx, by)] = null
	win_ready = false
	return room


## Kein Gebäude in diesem Bereich (Rack 42 liegt abseits der Welt, Rack42.setup): Die Blöcke bleiben frei.
func clear_area(area: Rect2) -> void:
	if set_id == "":
		return
	var first := block_of(area.position)
	var last := block_of(area.end)
	for by in range(first.y, last.y + 1):
		for bx in range(first.x, last.x + 1):
			blocks[Vector2i(bx, by)] = null
	win_ready = false


## Der fest gesetzte Raum (Praktikantenraum oder place_room), in dem die Füße eines Körpers mit der Mitte p stehen; null,
## wenn keiner.
func room_around(p: Vector2) -> Building:
	var feet := Vector2(p.x, p.y + FEET)
	if intern_room != null and intern_room.bounds.has_point(feet):
		return intern_room
	for room in fixed:
		if room.bounds.has_point(feet):
			return room
	return null


## Baut ein Gebäude aus einem Grundriss an dieser Ecke (Zellen der Welt), gespiegelt nach Wunsch.
func make_building(plan: Dictionary, corner: Vector2i, flip_x: bool, flip_y: bool) -> Building:
	var rows: Array = plan["rows"]
	var h := rows.size()
	var w := str(rows[0]).length()
	var b := Building.new()
	b.id = str(plan.get("id", ""))
	b.cell = corner
	b.size = Vector2i(w, h)
	b.codes.resize(w * h)
	b.bits.resize(w * h)
	for y in h:
		var line := str(rows[h - 1 - y if flip_y else y])
		for x in w:
			var at := w - 1 - x if flip_x else x
			var code := int(WallPlans.LEGEND.get(line[at], WallPlans.FLOOR)) if at < line.length() else WallPlans.FLOOR
			b.codes[y * w + x] = code
			b.bits[y * w + x] = CODE_BITS[code] if code < WallPlans.FURNISHED else FLOW
	b.image = Image.create_from_data(w, h, false, Image.FORMAT_R8, b.bits)
	b.bounds = Rect2(Vector2(corner) * CELL, Vector2(w, h) * CELL)
	b.keep = b.bounds.grow(KEEP)
	_wall_rects(b)
	_furniture(b)
	_rooms(b)
	if with_signs:
		_signs(b)
	return b


## Art des Rechtecks und Zeile der Kachel je Code (Möbel: keine).
static func code_kind(code: int) -> int:
	return CODE_KIND[code] if code < WallPlans.FURNISHED else -1


static func code_row(code: int) -> int:
	return CODE_ROW[code] if code < WallPlans.FURNISHED else -1


## Buchbare Räume: zusammenhängende Flächen aus „:“ (vier Nachbarn), je eine Nummer und ihr Rechteck. Möbel im Raum gehören
## dazu (wer am Konferenztisch steht, steht im Raum); Türen nicht. Vor Türen stehen nie Möbel (Bauregeln), also wächst kein
## Raum über sie hinaus.
func _rooms(b: Building) -> void:
	var w := b.size.x
	var h := b.size.y
	if b.codes.find(WallPlans.MEETING) < 0:
		return
	b.room_of.resize(w * h)
	for start in w * h:
		if b.codes[start] != WallPlans.MEETING or b.room_of[start] != 0:
			continue
		var number := b.room_rects.size() + 1
		var queue := PackedInt32Array([start])
		b.room_of[start] = number
		var x0 := w
		var y0 := h
		var x1 := 0
		var y1 := 0
		var head := 0
		while head < queue.size():
			var c := queue[head]
			head += 1
			var x := c % w
			var y := c / w
			x0 = mini(x0, x)
			y0 = mini(y0, y)
			x1 = maxi(x1, x + 1)
			y1 = maxi(y1, y + 1)
			for n in [c - 1 if x > 0 else -1, c + 1 if x < w - 1 else -1, c - w, c + w]:
				if n >= 0 and n < w * h and b.room_of[n] == 0 and (b.codes[n] == WallPlans.MEETING
						or b.codes[n] >= WallPlans.FURNISHED):
					b.room_of[n] = number
					queue.append(n)
		b.room_rects.append(Rect2(Vector2(b.cell.x + x0, b.cell.y + y0) * CELL, Vector2(x1 - x0, y1 - y0) * CELL))


## Notausgangsschilder: eines je Tür und Tor (zusammenhängende Zellen mit „+“ oder „=“), in der obersten Reihe der Öffnung
## mittig; dort zeichnet tiles_of die Kachel DECO_SIGN.
func _signs(b: Building) -> void:
	var w := b.size.x
	var taken := PackedByteArray()
	taken.resize(w * b.size.y)
	for start in w * b.size.y:
		var code := b.codes[start]
		if (code != WallPlans.DOOR and code != WallPlans.GATE) or taken[start] == 1:
			continue
		var queue := PackedInt32Array([start])
		taken[start] = 1
		var top := b.size.y
		var head := 0
		while head < queue.size():
			var c := queue[head]
			head += 1
			top = mini(top, c / w)
			var x := c % w
			for n in [c - 1 if x > 0 else -1, c + 1 if x < w - 1 else -1, c - w, c + w]:
				if n >= 0 and n < taken.size() and taken[n] == 0 and (b.codes[n] == WallPlans.DOOR or b.codes[n] == WallPlans.GATE):
					taken[n] = 1
					queue.append(n)
		var xs: Array[int] = []
		for c in queue:
			if c / w == top:
				xs.append(c % w)
		xs.sort()
		var middle := xs[xs.size() / 2]
		b.signs.append(Vector2((b.cell.x + middle + 0.5) * CELL, (b.cell.y + top + 0.5) * CELL))


## Wände als wenige große Rechtecke: Zeile für Zeile nach rechts, dann so weit nach unten, wie die Reihe gleich bleibt
## (je Art, damit Glas und Gitter ihre eigenen Rechtecke haben).
func _wall_rects(b: Building) -> void:
	var w := b.size.x
	var h := b.size.y
	var used := PackedByteArray()
	used.resize(w * h)
	for y in h:
		for x in w:
			var i := y * w + x
			if used[i] == 1:
				continue
			var kind := code_kind(b.codes[i])
			if kind < 0:
				continue
			var x1 := x + 1
			while x1 < w and used[y * w + x1] == 0 and code_kind(b.codes[y * w + x1]) == kind:
				x1 += 1
			var y1 := y + 1
			while y1 < h:
				var same := true
				for xx in range(x, x1):
					var j := y1 * w + xx
					if used[j] == 1 or code_kind(b.codes[j]) != kind:
						same = false
						break
				if not same:
					break
				y1 += 1
			for yy in range(y, y1):
				for xx in range(x, x1):
					used[yy * w + xx] = 1
			_add_rect(b, x, y, x1, y1, kind)


## Ein Rechteck (Zellen des Grundrisses, ohne Ende) für die Körpermitte: um FEET höher; an freien Seiten wie bei den Möbeln
## (Obstacles._rect) etwas schmaler, damit die Füße dicht davor stehen; an Fugen JOIN in das Nachbarstück hinein.
func _add_rect(b: Building, x0: int, y0: int, x1: int, y1: int, kind: int) -> void:
	var px0 := float(b.cell.x + x0) * CELL
	var px1 := float(b.cell.x + x1) * CELL
	var py0 := float(b.cell.y + y0) * CELL
	var py1 := float(b.cell.y + y1) * CELL
	var shrink := Obstacles.BODY - 2.0
	var left := px0 + (1.0 if not _column_walls(b, x0 - 1, y0, y1) else -JOIN)
	var right := px1 - (1.0 if not _column_walls(b, x1, y0, y1) else -JOIN)
	var top := py0 - FEET + (shrink if not _row_walls(b, y0 - 1, x0, x1) else -JOIN)
	var bottom := py1 - FEET - (shrink if not _row_walls(b, y1, x0, x1) else -JOIN)
	b.rects.append_array([left, top, right, maxf(top, bottom)])
	b.kinds.append(kind)
	b.outline.append_array([b.cell.x + x0, b.cell.y + y0, b.cell.x + x1, b.cell.y + y1, kind])


## Ist die ganze Zeile y (Spalten x0 bis x1, ohne Ende) des Grundrisses Wand? Außerhalb nie.
static func _row_walls(b: Building, y: int, x0: int, x1: int) -> bool:
	if y < 0 or y >= b.size.y:
		return false
	for x in range(x0, x1):
		if b.bits[y * b.size.x + x] & WALK == 0:
			return false
	return true


static func _column_walls(b: Building, x: int, y0: int, y1: int) -> bool:
	if x < 0 or x >= b.size.x:
		return false
	for y in range(y0, y1):
		if b.bits[y * b.size.x + x] & WALK == 0:
			return false
	return true


## Möbel im Grundriss: Jede Reihe gleicher Großbuchstaben wird eine Reihe dieses Möbels, so viele, wie hineinpassen, mittig.
## Bilder und Rechteck gehören zum Feld (Obstacles.CHUNK) ihrer linken unteren Ecke, eine Reihe über zwei Felder wird geteilt.
func _furniture(b: Building) -> void:
	var w := b.size.x
	for y in b.size.y:
		var x := 0
		while x < w:
			var code := b.codes[y * w + x]
			if code < WallPlans.FURNISHED:
				x += 1
				continue
			var x1 := x + 1
			while x1 < w and b.codes[y * w + x1] == code:
				x1 += 1
			var item: String = WallPlans.FURNITURE[code - WallPlans.FURNISHED]
			var info: Array = AtlasIndex.OBSTACLES[item]
			var unit := float(info[2])
			var foot := float(info[4])
			var span := float(x1 - x) * CELL
			var count := maxi(1, int(span / unit))
			var left := float(b.cell.x + x) * CELL + floorf((span - count * unit) * 0.5)
			var bottom := float(b.cell.y + y + 1) * CELL
			var start := 0
			for k in range(1, count + 1):
				if k < count and _chunk_of(left + k * unit, bottom) == _chunk_of(left + start * unit, bottom):
					continue
				var key := _chunk_of(left + start * unit, bottom)
				if not b.furniture.has(key):
					b.furniture[key] = [[], PackedFloat32Array()]
				var piece: Array = b.furniture[key]
				for n in range(start, k):
					(piece[0] as Array).append([item, left + n * unit, bottom])
				var rects: PackedFloat32Array = piece[1]
				rects.append_array(Obstacles.rect_for(left + start * unit, bottom, (k - start) * unit, foot))
				piece[1] = rects
				start = k
			x = x1


static func _chunk_of(left: float, bottom: float) -> Vector2i:
	return Vector2i(floori(left / Obstacles.CHUNK), floori((bottom - 1.0) / Obstacles.CHUNK))


## Alle Gebäude, die diese Fläche (Weltpixel) berühren.
func buildings_in(area: Rect2) -> Array[Building]:
	var found: Array[Building] = []
	if set_id == "":
		return found
	var first := block_of(area.position)
	var last := block_of(area.end)
	for by in range(first.y, last.y + 1):
		for bx in range(first.x, last.x + 1):
			var b := building_of(Vector2i(bx, by))
			if b != null and b.bounds.intersects(area):
				found.append(b)
	if intern_room != null and intern_room.bounds.intersects(area):
		found.append(intern_room)
	for room in fixed:
		if room.bounds.intersects(area):
			found.append(room)
	return found


# ---------------------------------------------------------------------------
# Für Obstacles

## Fenster um diese Stelle (die Mitte des Rasters von Obstacles, dort neu gebaut).
func follow(center: Vector2) -> void:
	if set_id == "":
		return
	var step := int(SNAP / CELL)
	var x0 := floori(center.x / SNAP) * step - WIN_W / 2
	var y0 := floori(center.y / SNAP) * step - WIN_H / 2
	if win_ready and x0 == win_x0 and y0 == win_y0:
		return
	win_x0 = x0
	win_y0 = y0
	win_ready = true
	win_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var area := Rect2(Vector2(x0, y0) * CELL, Vector2(WIN_W, WIN_H) * CELL)
	for b in buildings_in(area):
		win_img.blit_rect(b.image, Rect2i(Vector2i.ZERO, b.size), b.cell - Vector2i(x0, y0))
	win_bits = win_img.get_data()


## Rechtecke der Wände, die diese Fläche (Weltpixel) berühren, samt Art, angehängt an rects und kinds.
func collect_rects(area: Rect2, rects: PackedFloat32Array, kinds: PackedByteArray) -> void:
	for b in buildings_in(area):
		rects.append_array(b.rects)
		kinds.append_array(b.kinds)


## Möbel der Grundrisse in diesem Feld (Obstacles.chunk), angehängt an items und rects.
func furniture_in(key: Vector2i, items: Array, rects: PackedFloat32Array) -> void:
	var area := Rect2(Vector2(key) * Obstacles.CHUNK, Vector2(Obstacles.CHUNK, Obstacles.CHUNK))
	for b in buildings_in(area.grow(BLOCK_PX * 0.5)):
		if b.furniture.has(key):
			var piece: Array = b.furniture[key]
			items.append_array(piece[0])
			rects.append_array(piece[1])


## Darf hier kein zufälliges Möbelstück stehen (Grundfläche links, Unterkante, Breite, wie Obstacles._free_of_start)?
func keeps(left: float, bottom: float, width: float) -> bool:
	var area := Rect2(left, bottom - 48.0, width, 48.0)
	for b in buildings_in(area.grow(KEEP)):
		if b.keep.intersects(area):
			return true
	return false


# ---------------------------------------------------------------------------
# Fragen nach Zellen, Strecken und freien Stellen

## Bits der Zelle (Zellen der Welt).
func cell_bits(cx: int, cy: int) -> int:
	if set_id == "":
		return 0
	var gx := cx - win_x0
	var gy := cy - win_y0
	if win_ready and gx >= 0 and gy >= 0 and gx < WIN_W and gy < WIN_H:
		return win_bits[gy * WIN_W + gx]
	# Außerhalb des Fensters (selten): beim Gebäude nachsehen
	var p := Vector2((cx + 0.5) * CELL, (cy + 0.5) * CELL)
	for b in buildings_in(Rect2(p, Vector2.ONE)):
		var lx := cx - b.cell.x
		var ly := cy - b.cell.y
		if lx >= 0 and ly >= 0 and lx < b.size.x and ly < b.size.y:
			return b.bits[ly * b.size.x + lx]
	return 0


## Der buchbare Raum („Raum gebucht“) unter den Füßen eines Körpers mit der Mitte p: [Gebäude, Nummer ab 1], leer, wenn
## er in keinem steht.
func meeting_room_at(p: Vector2) -> Array:
	if set_id == "":
		return []
	var cx := floori(p.x / CELL)
	var cy := floori((p.y + FEET) / CELL)
	for b in buildings_in(Rect2((cx + 0.5) * CELL, (cy + 0.5) * CELL, 1.0, 1.0)):
		if b.room_of.is_empty():
			continue
		var lx := cx - b.cell.x
		var ly := cy - b.cell.y
		if lx >= 0 and ly >= 0 and lx < b.size.x and ly < b.size.y and b.room_of[ly * b.size.x + lx] > 0:
			return [b, int(b.room_of[ly * b.size.x + lx])]
	return []


## Bits der Zelle unter den Füßen eines Körpers mit der Mitte (x, y).
func bits_at(x: float, y: float) -> int:
	return cell_bits(floori(x / CELL), floori((y + FEET) / CELL))


## Steht dort (Körpermitte) eine Wand, die Körper aufhält?
func solid(p: Vector2) -> bool:
	return bits_at(p.x, p.y) & WALK != 0


## Wo auf der Strecke von from nach to (Körpermitten, Füße darunter) die erste Zelle liegt, die mask aufhält: Anteil der
## Strecke (0 bis 1), 2.0, wenn nichts im Weg ist. Liegt schon der Anfang in so einer Zelle, 0. Zellen nacheinander wie beim
## Strahl durch ein Raster (Amanatides und Woo); meist bleibt eine Strecke in einer Zelle, dann ist es ein Blick.
func shot_stop(from: Vector2, to: Vector2, mask: int = SHOT) -> float:
	if set_id == "" or not win_ready:
		return 2.0
	var fx := from.x / CELL - win_x0
	var fy := (from.y + FEET) / CELL - win_y0
	var tx := to.x / CELL - win_x0
	var ty := (to.y + FEET) / CELL - win_y0
	var cx := floori(fx)
	var cy := floori(fy)
	var ex := floori(tx)
	var ey := floori(ty)
	var bits := win_bits
	if cx >= 0 and cy >= 0 and cx < WIN_W and cy < WIN_H and bits[cy * WIN_W + cx] & mask:
		return 0.0
	if cx == ex and cy == ey:
		return 2.0
	var dx := tx - fx
	var dy := ty - fy
	var step_x := 1 if dx > 0.0 else -1
	var step_y := 1 if dy > 0.0 else -1
	var next_x := (float(cx + (1 if dx > 0.0 else 0)) - fx) / dx if dx != 0.0 else INF
	var next_y := (float(cy + (1 if dy > 0.0 else 0)) - fy) / dy if dy != 0.0 else INF
	var delta_x := absf(1.0 / dx) if dx != 0.0 else INF
	var delta_y := absf(1.0 / dy) if dy != 0.0 else INF
	for guard in absi(ex - cx) + absi(ey - cy) + 2:
		var t: float
		if next_x < next_y:
			cx += step_x
			t = next_x
			next_x += delta_x
		else:
			cy += step_y
			t = next_y
			next_y += delta_y
		if t > 1.0:
			return 2.0
		if cx >= 0 and cy >= 0 and cx < WIN_W and cy < WIN_H and bits[cy * WIN_W + cx] & mask:
			return t
		if cx == ex and cy == ey:
			return 2.0
	return 2.0


## Ist die Strecke frei von allem, was mask aufhält?
func clear(from: Vector2, to: Vector2, mask: int) -> bool:
	return shot_stop(from, to, mask) > 1.0


## Nächste Stelle (Körpermitte), an der ein Körper stehen kann: Liegen die Füße schon in einer freien Zelle, bleibt p (das
## Hinausschieben macht den Rest). Sonst die Mitte der nächsten Zelle, um die ringsum room Zellen frei sind. Ohne Zufall.
func free_spot(p: Vector2, mask: int = WALK | FLOW, room: int = 1) -> Vector2:
	if set_id == "":
		return p
	var cx := floori(p.x / CELL)
	var cy := floori((p.y + FEET) / CELL)
	if cell_bits(cx, cy) & mask == 0:
		return p
	var feet := Vector2(p.x, p.y + FEET)
	for ring in range(1, SEARCH + 1):
		var best := Vector2.INF
		var best_d := INF
		for y in range(cy - ring, cy + ring + 1):
			for x in range(cx - ring, cx + ring + 1):
				if maxi(absi(x - cx), absi(y - cy)) != ring or not _free_area(x, y, room, mask):
					continue
				var at := Vector2((x + 0.5) * CELL, (y + 0.5) * CELL)
				var d := at.distance_squared_to(feet)
				if d < best_d:
					best_d = d
					best = at
		if best != Vector2.INF:
			return Vector2(best.x, best.y - FEET)
	return p


func _free_area(cx: int, cy: int, room: int, mask: int) -> bool:
	for y in range(cy - room, cy + room + 1):
		for x in range(cx - room, cx + room + 1):
			if cell_bits(x, y) & mask:
				return false
	return true


# ---------------------------------------------------------------------------
# Flow-Field

## Einmal je Schritt (Game.step, vor Bossen und Gegnern): neu rechnen, wenn eine Figur die Zelle gewechselt hat oder das
## Feld weiterrückt, höchstens alle FIELD_EVERY Sekunden; bis dahin gilt das alte.
func update_flow(dt: float) -> void:
	if set_id == "":
		return
	flow_left -= dt
	if flow_left > 0.0:
		return
	var center := game.view_center()
	var key := PackedInt32Array([floori(center.x / (CELL * FIELD_SNAP)) * FIELD_SNAP - FIELD_W / 2,
		floori((center.y + FEET) / (CELL * FIELD_SNAP)) * FIELD_SNAP - FIELD_H / 2])
	for figure in game.players:
		if not figure.downed:
			key.append(floori(figure.position.x / CELL))
			key.append(floori((figure.position.y + FEET) / CELL))
	if key == _flow_key:
		return
	_flow_key = key
	flow_left = FIELD_EVERY
	_compute_flow(key)


## Breitensuche mit vier Nachbarn ab den Zellen der stehenden Figuren (im Koop zur nächsten nach Weg).
func _compute_flow(key: PackedInt32Array) -> void:
	var ox := key[0]
	var oy := key[1]
	var rx := ox - win_x0
	var ry := oy - win_y0
	flow_on = false
	if not win_ready or rx < 0 or ry < 0 or rx + FIELD_W > WIN_W or ry + FIELD_H > WIN_H or key.size() < 4:
		return
	var bits := win_img.get_region(Rect2i(rx, ry, FIELD_W, FIELD_H)).get_data()
	# Keine Wand im Feld: alle laufen geradeaus, nichts zu rechnen
	if bits.count(0) == bits.size():
		return
	flow_x0 = ox
	flow_y0 = oy
	flow_bits = bits
	# Die Felder lokal und allein (sonst kopierte Godot sie beim ersten Schreiben)
	var dist := flow_dist
	var queue := flow_queue
	flow_dist = PackedInt32Array()
	flow_queue = PackedInt32Array()
	dist.fill(-1)
	flow_src.clear()
	var w := FIELD_W
	var size := FIELD_W * FIELD_H
	var head := 0
	var tail := 0
	for k in range(2, key.size(), 2):
		var sx := key[k] - ox
		var sy := key[k + 1] - oy
		if sx < 0 or sy < 0 or sx >= w or sy >= FIELD_H:
			continue
		flow_src.append(sx)
		flow_src.append(sy)
		var c := sy * w + sx
		if dist[c] == 0:
			continue
		dist[c] = 0
		queue[tail] = c
		tail += 1
	while head < tail:
		var c := queue[head]
		head += 1
		var d := dist[c] + 1
		var x := c % w
		if x > 0 and dist[c - 1] < 0 and bits[c - 1] == 0:
			dist[c - 1] = d
			queue[tail] = c - 1
			tail += 1
		if x < w - 1 and dist[c + 1] < 0 and bits[c + 1] == 0:
			dist[c + 1] = d
			queue[tail] = c + 1
			tail += 1
		if c >= w and dist[c - w] < 0 and bits[c - w] == 0:
			dist[c - w] = d
			queue[tail] = c - w
			tail += 1
		if c < size - w and dist[c + w] < 0 and bits[c + w] == 0:
			dist[c + w] = d
			queue[tail] = c + w
			tail += 1
	flow_dist = dist
	flow_queue = queue
	flow_code.resize(size)
	flow_code.fill(0)
	flow_on = tail > 0


## Richtung für die Zelle c des Felds (Code wie flow_code: STRAIGHT oder 2 bis 9). Schreibt nichts; wer viele fragt
## (Enemies.update), merkt sich die Antwort in flow_code.
func descend(c: int) -> int:
	var w := FIELD_W
	var x := c % w
	var y := c / w
	var dist := flow_dist
	var d := dist[c]
	if d < 0:
		if flow_bits[c] == 0:
			return STRAIGHT
		# Die Füße stehen in einer Wandzelle (kleiner Körper dicht an der Wand): zur freien Nachbarzelle mit dem kürzesten Weg
		var out := -1
		var out_d := 1 << 30
		for k in range(0, 8, 2):
			var nx: int = x + DX[k]
			var ny: int = y + DY[k]
			if nx < 0 or ny < 0 or nx >= w or ny >= FIELD_H:
				continue
			var nd := dist[ny * w + nx]
			if nd >= 0 and nd < out_d:
				out_d = nd
				out = k
		return 2 + out if out >= 0 else STRAIGHT
	if d == 0:
		return STRAIGHT
	# Geradeaus nur mit freier Bahn zur nächsten Figur: Der Weg ist dann so lang wie die Manhattan-Entfernung (billiger
	# Vorfilter), und die Gerade zwischen den Zellmitten berührt keine Wand. Gleich lang allein reicht nicht, in einer Mulde
	# vor der Figur bliebe er sonst hängen (Befund von Codex).
	var manhattan := 1 << 30
	var sx := x
	var sy := y
	for k in range(0, flow_src.size(), 2):
		var m := absi(x - flow_src[k]) + absi(y - flow_src[k + 1])
		if m < manhattan:
			manhattan = m
			sx = flow_src[k]
			sy = flow_src[k + 1]
	if d <= manhattan and _field_line(x, y, sx, sy):
		return STRAIGHT
	var best := -1
	var best_d := d
	for k in 8:
		var nx: int = x + DX[k]
		var ny: int = y + DY[k]
		if nx < 0 or ny < 0 or nx >= w or ny >= FIELD_H:
			continue
		var nd := dist[ny * w + nx]
		if nd < 0 or nd >= best_d:
			continue
		# Schräg nur, wenn beide Nachbarzellen frei sind, sonst schneidet der Weg die Ecke
		if k & 1 == 1 and (dist[y * w + nx] < 0 or dist[ny * w + x] < 0):
			continue
		best_d = nd
		best = k
	return 2 + best if best >= 0 else STRAIGHT


## Ist die Gerade zwischen den Mitten zweier Zellen des Felds frei (keine Wand, kein Möbel des Grundrisses)? Schritt für Schritt
## waagerecht oder senkrecht; geht sie genau durch eine Ecke, müssen beide Zellen daneben frei sein. So schlüpft sie an
## keiner Ecke durch.
func _field_line(x0: int, y0: int, x1: int, y1: int) -> bool:
	var bits := flow_bits
	var w := FIELD_W
	var nx := absi(x1 - x0)
	var ny := absi(y1 - y0)
	var step_x := 1 if x1 > x0 else -1
	var step_y := 1 if y1 > y0 else -1
	var x := x0
	var y := y0
	var ix := 0
	var iy := 0
	while ix < nx or iy < ny:
		var across := (0.5 + ix) * ny
		var down := (0.5 + iy) * nx
		if across == down:
			# Genau durch eine Ecke: beide Nachbarzellen müssen frei sein, dann schräg weiter (Befund von Codex)
			if bits[y * w + x + step_x] != 0 or bits[(y + step_y) * w + x] != 0:
				return false
			x += step_x
			y += step_y
			ix += 1
			iy += 1
		elif across < down:
			x += step_x
			ix += 1
		else:
			y += step_y
			iy += 1
		if bits[y * w + x] != 0:
			return false
	return true


## Zelle des Felds unter den Füßen eines Körpers mit der Mitte (x, y), −1 außerhalb (oder ohne Feld).
func field_cell(x: float, y: float) -> int:
	if not flow_on:
		return -1
	var gx := floori(x / CELL) - flow_x0
	var gy := floori((y + FEET) / CELL) - flow_y0
	if gx < 0 or gy < 0 or gx >= FIELD_W or gy >= FIELD_H:
		return -1
	return gy * FIELD_W + gx


## Richtung zur nächsten Figur nach dem Feld für einen Körper bei p (Vector2.ZERO: geradeaus wie bisher).
func flow_toward(p: Vector2) -> Vector2:
	var c := field_cell(p.x, p.y)
	if c < 0:
		return Vector2.ZERO
	var code := flow_code[c]
	if code == 0:
		code = descend(c)
		flow_code[c] = code
	return DIRS[code - 2] if code >= 2 else Vector2.ZERO


# ---------------------------------------------------------------------------
# Wege für Bots und Bosse

## Richtung von from zu to um die Wände herum (Körpermitten). Frei: geradewegs. Sonst eine Breitensuche ab dem Ziel über ein
## Feld um beide (ROUTE_SIZE Zellen), ROUTE_LIFE Sekunden gemerkt; gezielt wird auf die fernste Zelle des Wegs bis
## ROUTE_AHEAD voraus, die noch geradewegs zu erreichen ist. Liegt from außerhalb oder führt kein Weg hin, geradewegs.
func route(from: Vector2, to: Vector2) -> Vector2:
	var off := to - from
	if off.length() < 0.5:
		return Vector2.ZERO
	var direct := off.normalized()
	if set_id == "" or clear(from, to, WALK):
		return direct
	var target := Vector2i(floori(to.x / CELL), floori((to.y + FEET) / CELL))
	var entry: Array = routes.get(target, [])
	var start := Vector2i(floori(from.x / CELL), floori((from.y + FEET) / CELL))
	if entry.is_empty() or game.time - float(entry[0]) > ROUTE_LIFE or not _in_route(entry, start):
		entry = _route_field(target, start)
		if routes.size() > 12:
			routes.clear()
		routes[target] = entry
	if entry.size() < 7 or not _in_route(entry, start):
		return direct
	var x0: int = entry[1]
	var y0: int = entry[2]
	var w: int = entry[3]
	var h: int = entry[4]
	var dist: PackedInt32Array = entry[5]
	var cx := start.x - x0
	var cy := start.y - y0
	if dist[cy * w + cx] < 0:
		# Die Füße in einer Wandzelle oder abgeschnitten: zur besten freien Nachbarzelle
		var best := -1
		var best_d := 1 << 30
		for k in 8:
			var nx: int = cx + DX[k]
			var ny: int = cy + DY[k]
			if nx >= 0 and ny >= 0 and nx < w and ny < h and dist[ny * w + nx] >= 0 and dist[ny * w + nx] < best_d:
				best_d = dist[ny * w + nx]
				best = k
		return DIRS[best] if best >= 0 else direct
	# Bergab, bis zu ROUTE_AHEAD Zellen, und die fernste, die geradewegs frei ist
	var aim := Vector2.INF
	var x := cx
	var y := cy
	for n in ROUTE_AHEAD:
		var best := -1
		var best_d := dist[y * w + x]
		for k in 8:
			var nx: int = x + DX[k]
			var ny: int = y + DY[k]
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var nd := dist[ny * w + nx]
			if nd < 0 or nd >= best_d:
				continue
			if k & 1 == 1 and (dist[y * w + nx] < 0 or dist[ny * w + x] < 0):
				continue
			best_d = nd
			best = k
		if best < 0:
			break
		x += DX[best]
		y += DY[best]
		var spot := Vector2((x0 + x + 0.5) * CELL, (y0 + y + 0.5) * CELL - FEET)
		if n == 0 or clear(from, spot, WALK):
			aim = spot
		if best_d == 0:
			break
	if aim == Vector2.INF or aim.distance_to(from) < 0.5:
		return direct
	return (aim - from).normalized()


static func _in_route(entry: Array, cell: Vector2i) -> bool:
	if entry.size() < 7:
		return false
	return cell.x >= int(entry[1]) and cell.y >= int(entry[2]) and cell.x < int(entry[1]) + int(entry[3]) \
		and cell.y < int(entry[2]) + int(entry[4])


## Breitensuche ab der Zielzelle (liegt sie in einer Wand, ab der nächsten freien) über ein Feld um Ziel und Start.
func _route_field(target: Vector2i, start: Vector2i) -> Array:
	var w := ROUTE_SIZE
	var h := ROUTE_SIZE
	var x0 := (target.x + start.x) / 2 - w / 2
	var y0 := (target.y + start.y) / 2 - h / 2
	var rx := x0 - win_x0
	var ry := y0 - win_y0
	if not win_ready or rx < 0 or ry < 0 or rx + w > WIN_W or ry + h > WIN_H:
		return [game.time]
	var bits := win_img.get_region(Rect2i(rx, ry, w, h)).get_data()
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	var tx := target.x - x0
	var ty := target.y - y0
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return [game.time]
	if bits[ty * w + tx] != 0:
		var spot := free_spot(Vector2((target.x + 0.5) * CELL, (target.y + 0.5) * CELL - FEET), WALK | FLOW, 0)
		tx = floori(spot.x / CELL) - x0
		ty = floori((spot.y + FEET) / CELL) - y0
		if tx < 0 or ty < 0 or tx >= w or ty >= h or bits[ty * w + tx] != 0:
			return [game.time]
	var queue := PackedInt32Array()
	queue.resize(w * h)
	var c0 := ty * w + tx
	dist[c0] = 0
	queue[0] = c0
	var head := 0
	var tail := 1
	var size := w * h
	while head < tail:
		var c := queue[head]
		head += 1
		var d := dist[c] + 1
		var x := c % w
		if x > 0 and dist[c - 1] < 0 and bits[c - 1] == 0:
			dist[c - 1] = d
			queue[tail] = c - 1
			tail += 1
		if x < w - 1 and dist[c + 1] < 0 and bits[c + 1] == 0:
			dist[c + 1] = d
			queue[tail] = c + 1
			tail += 1
		if c >= w and dist[c - w] < 0 and bits[c - w] == 0:
			dist[c - w] = d
			queue[tail] = c - w
			tail += 1
		if c < size - w and dist[c + w] < 0 and bits[c + w] == 0:
			dist[c + w] = d
			queue[tail] = c + w
			tail += 1
	return [game.time, x0, y0, w, h, dist, bits]


# ---------------------------------------------------------------------------
# Bilder

## Bilder der Gebäude im Bild anlegen, die übrigen wegräumen (nur mit Bildschirm oder im Abbild).
func update_view(center: Vector2, size: Vector2) -> void:
	if set_id == "" or game == null or not (game.with_hud or game.replica):
		return
	var area := Rect2(center - size * 0.5, size).grow(VIEW_MARGIN)
	var wanted := buildings_in(area)
	for k in range(shown.size() - 1, -1, -1):
		var b := shown[k]
		if not b in wanted:
			if b.view != null:
				b.view.queue_free()
				b.view = null
			shown.remove_at(k)
	for b in wanted:
		if b.view != null:
			continue
		if not b.tiled:
			tiles_of(b)
		var view := Node2D.new()
		view.position = b.bounds.position
		view.draw.connect(_draw_building.bind(view, b))
		add_child(view)
		b.view = view
		shown.append(b)


## Kacheln eines Gebäudes, in Zeichenreihenfolge: Boden (Kaltgang, Schwellen, Tore), Schatten, Wände, Geräte auf den Fronten,
## offene Glastüren. Je Wand die Kachel nach den Nachbarn derselben Art (oben 1, rechts 2, unten 4, links 8); eine Zelle mit
## Wand derselben Art darunter ist Krone, sonst Front.
func tiles_of(b: Building) -> PackedInt32Array:
	b.tiled = true
	b.tiles.clear()
	var w := b.size.x
	var h := b.size.y
	var deco := (theme_row + WallPlans.DECO_ROW) * 16
	var late := PackedInt32Array()
	var walls := PackedInt32Array()
	var shade := PackedInt32Array()
	for y in h:
		for x in w:
			var code := b.codes[y * w + x]
			var px := x * int(CELL)
			var py := y * int(CELL)
			var row := code_row(code)
			if row >= 0:
				var mask := 0
				if _same(b, x, y - 1, row):
					mask |= 1
				if _same(b, x + 1, y, row):
					mask |= 2
				if _same(b, x, y + 1, row):
					mask |= 4
				if _same(b, x - 1, y, row):
					mask |= 8
				walls.append_array([px, py, (theme_row + row) * 16 + mask])
				var front := mask & 4 == 0
				if front and code == WallPlans.MONITOR:
					late.append_array([px, py, deco + WallPlans.DECO_MONITOR])
				elif front and code == WallPlans.DEVICE:
					late.append_array([px, py, deco + WallPlans.DECO_DEVICE])
				elif front and code == WallPlans.DEVICE2:
					late.append_array([px, py, deco + WallPlans.DECO_DEVICE2])
				# Schatten auf den Boden südlich und östlich massiver Wände
				if row == 0 or row == 3:
					if y + 1 < h and b.bits[(y + 1) * w + x] & WALK == 0:
						shade.append_array([px, py + int(CELL), deco + WallPlans.DECO_SHADOW_DOWN])
					if x + 1 < w and b.bits[y * w + x + 1] & WALK == 0:
						shade.append_array([px + int(CELL), py, deco + WallPlans.DECO_SHADOW_RIGHT])
				continue
			if code == WallPlans.COLD:
				b.tiles.append_array([px, py, deco + WallPlans.DECO_COLD])
			elif code == WallPlans.MEETING or (code >= WallPlans.FURNISHED and not b.room_of.is_empty()
					and b.room_of[y * w + x] > 0):
				# Teppich buchbarer Räume, auch unter ihren Möbeln
				b.tiles.append_array([px, py, deco + WallPlans.DECO_MEETING])
			elif code == WallPlans.RUBBLE:
				b.tiles.append_array([px, py, deco + WallPlans.DECO_RUBBLE])
			elif code == WallPlans.OPEN:
				late.append_array([px, py, deco + WallPlans.DECO_OPEN])
			elif code == WallPlans.DOOR or code == WallPlans.GATE:
				var across := _door_across(b, x, y, code)
				if code == WallPlans.GATE:
					b.tiles.append_array([px, py, deco + (WallPlans.DECO_GATE_H if across else WallPlans.DECO_GATE_V)])
				elif _door_edge(b, x, y, code, across):
					var glass := _door_glass(b, x, y, code, across)
					var tile := (WallPlans.DECO_GLASSDOOR_H if across else WallPlans.DECO_GLASSDOOR_V) if glass \
						else (WallPlans.DECO_DOOR_H if across else WallPlans.DECO_DOOR_V)
					b.tiles.append_array([px, py, deco + tile])
	b.tiles.append_array(shade)
	b.tiles.append_array(walls)
	b.tiles.append_array(late)
	for sign in b.signs:
		b.tiles.append_array([int(sign.x - b.bounds.position.x - CELL * 0.5), int(sign.y - b.bounds.position.y - CELL * 0.5),
			deco + WallPlans.DECO_SIGN])
	return b.tiles


func _same(b: Building, x: int, y: int, row: int) -> bool:
	if x < 0 or y < 0 or x >= b.size.x or y >= b.size.y:
		return false
	return code_row(b.codes[y * b.size.x + x]) == row


## Liegt die Tür quer (in einer waagerechten Wand, die Öffnung reicht nach links und rechts)?
static func _door_across(b: Building, x: int, y: int, code: int) -> bool:
	var w := b.size.x
	var left := x > 0 and b.codes[y * w + x - 1] == code
	var right := x < w - 1 and b.codes[y * w + x + 1] == code
	if left or right:
		return true
	var up := y > 0 and b.codes[(y - 1) * w + x] == code
	var down := y < b.size.y - 1 and b.codes[(y + 1) * w + x] == code
	if up or down:
		return false
	return x > 0 and b.bits[y * w + x - 1] & WALK != 0


## Schwelle nur in der vordersten Reihe einer Tür in einer zwei Zellen tiefen Wand (bei senkrechten Türen jede Zelle).
static func _door_edge(b: Building, x: int, y: int, code: int, across: bool) -> bool:
	if not across:
		return true
	return y == b.size.y - 1 or b.codes[(y + 1) * b.size.x + x] != code


## Glastür: Die Wand neben der Öffnung ist Glas.
static func _door_glass(b: Building, x: int, y: int, code: int, across: bool) -> bool:
	var w := b.size.x
	var step := Vector2i(1, 0) if across else Vector2i(0, 1)
	for dir in [-1, 1]:
		var at := Vector2i(x, y)
		while at.x >= 0 and at.y >= 0 and at.x < w and at.y < b.size.y and b.codes[at.y * w + at.x] == code:
			at += step * dir
		if at.x >= 0 and at.y >= 0 and at.x < w and at.y < b.size.y and b.codes[at.y * w + at.x] == WallPlans.GLASS:
			return true
	return false


func _draw_building(view: Node2D, b: Building) -> void:
	var atlas := Art.WALLS
	var tiles := b.tiles
	for k in range(0, tiles.size(), 3):
		var t := tiles[k + 2]
		view.draw_texture_rect_region(atlas, Rect2(tiles[k], tiles[k + 1], CELL, CELL),
			Rect2((t % 16) * CELL, (t / 16) * CELL, CELL, CELL))


# ---------------------------------------------------------------------------
# Karte und Minimap

## Wände der Gebäude in dieser Fläche (Weltpixel) als Rechtecke in Weltpixeln, für Minimap und Kartenansicht.
func outline_rects(area: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b in buildings_in(area):
		var o := b.outline
		for k in range(0, o.size(), 5):
			out.append(Rect2(o[k] * CELL, o[k + 1] * CELL, (o[k + 2] - o[k]) * CELL, (o[k + 3] - o[k + 1]) * CELL))
	return out
