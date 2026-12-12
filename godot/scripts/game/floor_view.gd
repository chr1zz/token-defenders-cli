class_name FloorView
extends Node2D
## Endloser Boden der Karte: eine wiederholte Bodentextur unter der Kamera (Teppich, Doppelboden,
## Estrich, Marmor) und Deko in Feldern zu 256 Pixeln. Die Deko eines Feldes ist fest aus seiner Lage
## gewürfelt und liegt beim Zurücklaufen wieder genauso da.
##
## Metaverse (Kartenregel „raender“, WrapRule): Die Deko würfelt aus der Lage modulo WrapRule.CHUNKS, die Welt wiederholt
## sich also mit WrapRule.PERIOD. Dort ist fest je Feld etwa jedes MISSING_SHARE-te Teil das Schachbrett „Textur fehlt“
## (fehltextur); GlitchRule lässt ab und zu ein sichtbares Teil kurz zum Karo werden (flash_missing) und einen waagerechten
## Streifen des Bodens zur Seite rutschen (tear: ein zweiter Sprite2D mit derselben Textur, kein Bildschirm-Shader).

const CHUNK := 256
const MARGIN := 96.0
## Deko, die genau auf einer Bodenplatte liegen muss (gelochte Platten im Rechenzentrum)
const ALIGNED := ["lochplatte"]
const DECOR_COLUMNS := 16

var ground: Sprite2D
## Seitenlänge der Bodentextur: Um so viel springt sie mit, damit das Muster stillsteht
var tile := 64.0
## Deko-Sorte → Gewicht, aus Maps.LIST
var decor := {}
var decor_count: Array = [3, 7]
var salt := 0
var chunks := {}
## Metaverse: Welt wiederholt sich (WrapRule), Teile mit fehlender Textur, Weltriss und kurz verkarotes Teil
var periodic := false
var tear: Sprite2D
var flashed: Node2D
var flashed_piece := -1
const MISSING_SHARE := 0.015
const MISSING := "fehltextur"


func setup(map: Dictionary) -> void:
	decor = map["decor"]
	decor_count = map.get("decor_count", [3, 7])
	# Das Großraumbüro sieht aus wie vor den Karten, die anderen würfeln anders
	salt = 0 if map["id"] == "buero" else hash(map["id"])
	ground = Sprite2D.new()
	ground.texture = Art.floor_texture(map["id"])
	tile = float(ground.texture.get_width())
	ground.centered = false
	ground.region_enabled = true
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	add_child(ground)
	periodic = "raender" in map.get("rules", [])
	if periodic:
		tear = Sprite2D.new()
		tear.texture = ground.texture
		tear.centered = false
		tear.region_enabled = true
		tear.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		tear.visible = false
		add_child(tear)


func update_view(center: Vector2, size: Vector2) -> void:
	var top_left := center - size * 0.5 - Vector2(MARGIN, MARGIN)
	var origin := (top_left / tile).floor() * tile
	ground.position = origin
	ground.region_rect = Rect2(0, 0, size.x + MARGIN * 2.0 + tile, size.y + MARGIN * 2.0 + tile)
	var first := Vector2i(floori(top_left.x / CHUNK), floori(top_left.y / CHUNK))
	var bottom_right := center + size * 0.5 + Vector2(MARGIN, MARGIN)
	var last := Vector2i(floori(bottom_right.x / CHUNK), floori(bottom_right.y / CHUNK))
	var wanted := {}
	for cy in range(first.y, last.y + 1):
		for cx in range(first.x, last.x + 1):
			var key := Vector2i(cx, cy)
			wanted[key] = true
			if not chunks.has(key):
				chunks[key] = _make_chunk(key)
	for key in chunks.keys():
		if not wanted.has(key):
			chunks[key].queue_free()
			chunks.erase(key)


func _make_chunk(key: Vector2i) -> Node2D:
	var chunk := Node2D.new()
	chunk.position = Vector2(key) * CHUNK
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(WrapRule.base_chunk(key) if periodic else key) ^ 0x5eed ^ salt
	var pieces: Array = []
	var total := 0.0
	for weight in decor.values():
		total += weight
	for k in rng.randi_range(decor_count[0], decor_count[1]):
		var roll := rng.randf() * total
		var chosen := ""
		for decor_name in decor:
			roll -= decor[decor_name]
			if roll <= 0.0:
				chosen = decor_name
				break
		if chosen == "":
			chosen = decor.keys()[0]
		var at := Vector2(rng.randf_range(16, CHUNK - 48), rng.randf_range(16, CHUNK - 48)).floor()
		if chosen in ALIGNED:
			at = (at / 32.0).floor() * 32.0
		var flip := rng.randf() < 0.5 and not chosen in ALIGNED
		# Metaverse: fest je Feld manchmal das Schachbrett „Textur fehlt“
		if periodic and rng.randf() < MISSING_SHARE and AtlasIndex.DECOR.has(MISSING):
			chosen = MISSING
		pieces.append([chosen, at, flip])
	chunk.set_meta("pieces", pieces.size())
	chunk.draw.connect(_draw_chunk.bind(chunk, pieces))
	add_child(chunk)
	return chunk


func _draw_chunk(chunk: Node2D, pieces: Array) -> void:
	for k in pieces.size():
		var piece: Array = pieces[k]
		var shown: String = piece[0]
		if chunk == flashed and k == flashed_piece and AtlasIndex.DECOR.has(MISSING):
			shown = MISSING
		var cell: int = AtlasIndex.DECOR[shown]
		var source := Rect2((cell % DECOR_COLUMNS) * 32, (cell / DECOR_COLUMNS) * 32, 32, 32)
		var target := Rect2(piece[1], Vector2(32, 32))
		if piece[2]:
			target = Rect2(target.position + Vector2(32, 0), Vector2(-32, 32))
		chunk.draw_texture_rect_region(Art.DECOR, target, source, Color(1, 1, 1, 0.92))


## Metaverse (GlitchRule): ein Deko-Teil in einem Feld im Bild view für eine Weile als Schachbrett zeichnen; liefert, ob
## eines da war. rng ist der kosmetische Zufall der Regel.
func flash_missing(view: Rect2, rng: RandomNumberGenerator) -> bool:
	restore_missing()
	var keys: Array = []
	for key: Vector2i in chunks.keys():
		if view.intersects(Rect2(Vector2(key) * CHUNK, Vector2(CHUNK, CHUNK))):
			keys.append(key)
	if keys.is_empty():
		return false
	var chunk: Node2D = chunks[keys[rng.randi_range(0, keys.size() - 1)]]
	var count := int(chunk.get_meta("pieces", 0))
	if count == 0:
		return false
	flashed = chunk
	flashed_piece = rng.randi_range(0, count - 1)
	chunk.queue_redraw()
	return true


func restore_missing() -> void:
	if flashed != null and is_instance_valid(flashed):
		flashed.queue_redraw()
	flashed = null
	flashed_piece = -1


## Metaverse (GlitchRule): Weltriss, ein Streifen des Bodens von y bis y + height, um shift zur Seite; shift 0 räumt ihn weg.
func set_tear(view: Rect2, y: float, height: float, shift: float) -> void:
	if tear == null:
		return
	tear.visible = shift != 0.0
	if not tear.visible:
		return
	tear.position = Vector2(view.position.x - tile, y)
	tear.region_rect = Rect2(fposmod(view.position.x - tile - shift, tile), fposmod(y, tile), view.size.x + tile * 2.0, height)
