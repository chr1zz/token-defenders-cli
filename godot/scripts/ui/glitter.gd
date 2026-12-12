class_name Glitter
extends RefCounted
## Schein und Funken, wie der Token-Cache im Hauptmenü glitzert (TokenCounter, seit 0.31) und wie jede Einblendung im
## Fenster am Ende der Runde aufspringt (EndReveal, seit 0.33): ein weicher Kreis, hell dazugemischt (additives
## Material), und kleine Funken aus items.png (Art.item_rect("spark")), die ausfliegen, sich drehen, schrumpfen und
## verblassen. Alles Controls und Tweens am Elternknoten; ohne Baum (Tests ohne Bildschirm) geschieht nichts.

## Funken heller als das Bild selbst, wie Glitzer
const SPARK_COLOR := Color(1.9, 1.7, 1.1)
## Seitenlänge der Textur des Scheins in Pixeln (weich, wächst beim Aufblitzen auf ein Mehrfaches)
const GLOW_PIXELS := 64

static var _spark: AtlasTexture
static var _glow: GradientTexture2D


## Der Funke aus dem Gegenstandsatlas (einmal gebaut, alle teilen ihn).
static func spark_texture() -> AtlasTexture:
	if _spark == null:
		_spark = AtlasTexture.new()
		_spark.atlas = Art.ITEMS
		_spark.region = Art.item_rect("spark")
	return _spark


## Weicher Kreis in Weiß, innen deckend, außen durchsichtig; die Farbe kommt aus modulate des Rects (glow).
static func glow_texture(pixels: int = GLOW_PIXELS) -> GradientTexture2D:
	if pixels == GLOW_PIXELS and _glow != null:
		return _glow
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(Color.WHITE, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = pixels
	texture.height = pixels
	if pixels == GLOW_PIXELS:
		_glow = texture
	return texture


## Ein Schein der Größe size mit der Mitte bei center (Koordinaten des Elternknotens): TextureRect mit additivem Material
## in der Farbe color (der Alphawert ist die Anfangsstärke), noch ohne Elternknoten. Wächst um die Mitte (pivot_offset).
static func glow(color: Color, size: Vector2, center: Vector2 = Vector2.ZERO, pixels: int = GLOW_PIXELS) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = glow_texture(pixels)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.size = size
	rect.position = center - size / 2.0
	rect.pivot_offset = size / 2.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	rect.material = light
	rect.modulate = color
	return rect


## Aufblitzen: ein Schein in parent, wächst um die Mitte aufs grow-Fache und verblasst in time Sekunden, dann ist er weg.
static func flash(parent: Control, center: Vector2, size: Vector2, color: Color, time: float, grow: float = 1.8) -> void:
	if not parent.is_inside_tree():
		return
	var rect := glow(color, size, center)
	rect.scale = Vector2(0.6, 0.6)
	parent.add_child(rect)
	var shine := rect.create_tween().set_parallel()
	shine.tween_property(rect, "scale", Vector2(grow, grow), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	shine.tween_property(rect, "modulate:a", 0.0, time).set_ease(Tween.EASE_IN)
	shine.chain().tween_callback(rect.queue_free)


## Funken sprühen aus der Mitte center (Koordinaten von parent): count Funken der Seitenlänge size, sie fliegen reach.x bis
## reach.y Pixel weit (senkrecht nur flat so weit, damit sie in einer Zeile bleiben), drehen sich, schrumpfen und
## verblassen in etwa time Sekunden. spread streut die Startpunkte waagrecht um die Mitte (breite Zeilen: die Funken
## kommen aus dem ganzen Wort).
static func sparks(parent: Control, center: Vector2, count: int, size: float, reach: Vector2, flat: float, time: float,
		spread: float = 0.0, color: Color = SPARK_COLOR) -> void:
	if not parent.is_inside_tree():
		return
	var texture := spark_texture()
	var origin := center - Vector2(size, size) / 2.0
	for k in count:
		var spark := TextureRect.new()
		spark.texture = texture
		# Erst ohne Mindestgröße, sonst bliebe der Funke so groß wie das Bild
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.stretch_mode = TextureRect.STRETCH_SCALE
		spark.size = Vector2(size, size)
		var start := origin + Vector2(randf_range(-spread, spread), 0.0)
		spark.position = start
		spark.pivot_offset = spark.size / 2.0
		spark.modulate = color
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(spark)
		var angle := TAU * k / count + randf_range(-0.3, 0.3)
		var target := start + Vector2.from_angle(angle) * randf_range(reach.x, reach.y) * Vector2(1.0, flat)
		var fly_time := time * randf_range(0.7, 1.0)
		var fly := spark.create_tween().set_parallel()
		fly.tween_property(spark, "position", target, fly_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(spark, "rotation", randf_range(-PI, PI), fly_time)
		fly.tween_property(spark, "scale", Vector2(0.5, 0.5), fly_time).set_ease(Tween.EASE_IN)
		fly.tween_property(spark, "modulate:a", 0.0, fly_time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		fly.chain().tween_callback(spark.queue_free)
