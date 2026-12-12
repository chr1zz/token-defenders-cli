class_name Explored
extends RefCounted
## Erkundete Fläche einer Runde (seit 0.32, Kartenansicht MapView): merkt sich, welche Felder zu CELL Weltpixeln schon im
## Bild lagen. Game ruft mark ein paar Mal je Sekunde mit dem sichtbaren Ausschnitt (Game.view_rect); jedes Feld, das der
## Ausschnitt auch nur streift, zählt. Mehr als ein Wörterbuch aus Feldern braucht es nicht: Ein Lauf quer über die Karte
## sind einige hundert Felder, und mark tut nichts, solange der Ausschnitt über denselben Feldern liegt.
##
## Im Metaverse (WrapRule, Torus) liegen die Felder modulo der Periode (period, ab origin, der Ecke der Zelle um den
## Start): Wer durch ein Portal läuft, steht in einer Kopie derselben Welt, das Feld dort ist dasselbe wie in der Zelle
## davor. So füllt sich die ganze Zelle, und die Kartenansicht zeigt sie wie die Minimap (jedes Feld an seinem Platz in
## der Zelle, key · CELL ab origin; die Schlüssel gehen dort von 0 bis zur Periode). Sonst sind die Schlüssel absolut, Feld
## (0, 0) liegt rechts unterhalb des Starts.

const CELL := 128.0

## Schlüssel (Vector2i, Feld ab origin gezählt) → true
var cells := {}
## Kleinster und größter Schlüssel aller Felder (nur mit Feldern gültig; im Torus der Bereich der gemerkten Felder)
var low := Vector2i.ZERO
var high := Vector2i.ZERO
## Zählt hoch, wenn Felder dazukamen: Die Kartenansicht baut ihr Bild nur dann neu
var version := 0
## Ecke von Feld (0, 0) und, im Torus, wie viele Felder eine Periode breit und hoch ist (sonst Vector2i.ZERO)
var origin := Vector2.ZERO
var wrap := Vector2i.ZERO
## Felder des zuletzt gemerkten Ausschnitts: Liegt der nächste über denselben, gibt es nichts zu tun
var _last := Rect2i()


## Ohne Angaben eine Karte mit Rand (absolute Felder); mit der Periode des Metaverse (WrapRule.PERIOD, WrapRule.ORIGIN)
## ein Torus.
func _init(period: Vector2 = Vector2.ZERO, origin_: Vector2 = Vector2.ZERO) -> void:
	origin = origin_
	if period != Vector2.ZERO:
		wrap = Vector2i(maxi(1, roundi(period.x / CELL)), maxi(1, roundi(period.y / CELL)))


func is_torus() -> bool:
	return wrap != Vector2i.ZERO


func count() -> int:
	return cells.size()


## Merkt alle Felder, die rect berührt (ein Rand genau auf der Feldgrenze zählt das Feld dahinter nicht). Gibt zurück, wie
## viele neu waren.
func mark(rect: Rect2) -> int:
	var x0 := floori((rect.position.x - origin.x) / CELL)
	var y0 := floori((rect.position.y - origin.y) / CELL)
	var x1 := maxi(x0, ceili((rect.end.x - origin.x) / CELL) - 1)
	var y1 := maxi(y0, ceili((rect.end.y - origin.y) / CELL) - 1)
	var span := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
	if span == _last:
		return 0
	_last = span
	var added := 0
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			var key := Vector2i(cx, cy)
			if wrap != Vector2i.ZERO:
				key = Vector2i(posmod(cx, wrap.x), posmod(cy, wrap.y))
			if cells.has(key):
				continue
			if cells.is_empty():
				low = key
				high = key
			else:
				low = low.min(key)
				high = high.max(key)
			cells[key] = true
			added += 1
	if added > 0:
		version += 1
	return added


## Feld, in dem ein Punkt der Welt liegt (im Torus modulo der Periode).
func key_of(world: Vector2) -> Vector2i:
	var key := Vector2i(floori((world.x - origin.x) / CELL), floori((world.y - origin.y) / CELL))
	if wrap != Vector2i.ZERO:
		key = Vector2i(posmod(key.x, wrap.x), posmod(key.y, wrap.y))
	return key


func has_world(world: Vector2) -> bool:
	return cells.has(key_of(world))


## Das Feld mit diesem Schlüssel in Weltpixeln (im Torus in der Zelle ab origin; die Kartenansicht schiebt es in die Zelle,
## in der die Figuren stehen).
func world_rect(key: Vector2i) -> Rect2:
	return Rect2(origin + Vector2(key) * CELL, Vector2(CELL, CELL))


## Alle Felder zusammen in Weltpixeln (leer ohne Felder). Im Torus die ganze Zelle ab origin.
func bounds() -> Rect2:
	if cells.is_empty():
		return Rect2()
	if wrap != Vector2i.ZERO:
		return Rect2(origin, Vector2(wrap) * CELL)
	return Rect2(origin + Vector2(low) * CELL, Vector2(high - low + Vector2i.ONE) * CELL)


## Die Felder als Bild, ein Pixel je Feld, bounds() groß (im Torus wrap Pixel): erkundete in color, die anderen ganz
## durchsichtig. Die Kartenansicht legt es über ihre Fläche und lässt es von der Grafikkarte vergrößern.
func to_image(color: Color) -> Image:
	var size := wrap if wrap != Vector2i.ZERO else high - low + Vector2i.ONE
	if cells.is_empty():
		size = Vector2i.ONE
	var image := Image.create_empty(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	var shift := Vector2i.ZERO if wrap != Vector2i.ZERO else low
	for key: Vector2i in cells:
		image.set_pixelv(key - shift, color)
	return image
