class_name HeroCard
extends PanelContainer
## Eine Spielfigur in der Auswahl als kleine Zelle (seit 09.12.2026, Wunsch von chrizz: „zu in your face, lieber dezenter
## wie die Waffenwahl“): die Figur einfach groß unten bündig, sonst nichts; Name und Einzelheiten stehen in der Tafel
## darunter (TitleScreen), sobald die Zelle den Fokus hat, der Name auch als Tooltip. Die Zufallszelle (Kennung „zufall“)
## zeigt ein „?“. Klick, Tippen oder A wählt die Figur aus (goldener Rahmen, set_chosen), weiter geht es mit „Weiter“;
## Zifferntasten wählen wie bisher gleich. Gesperrte Figuren (Unlocks) erscheinen als dunkle Silhouette in einer dunklen
## Zelle wie die noch nicht gefundenen Praktikanten in der Waffenwahl; geplante (Characters.is_planned) bleiben immer
## gesperrt und noch blasser. Frisch Freigeschaltete tragen einen goldenen Punkt, bis man sie angesehen hat.
##
## Die Zellen stehen in einer ScrollContainer (TitleScreen): Gewählt wird erst beim Loslassen, und nur, wenn sich der
## Finger oder die Maus seit dem Drücken kaum bewegt hat. Wer zieht, scrollt die Liste (auch auf dem Handy); das Rad
## geht an die ScrollContainer weiter (mouse_filter PASS).
##
## Touch (seit 0.26.1, Rückmeldung chrizz vom iPhone: Wischen markierte Karten statt zu scrollen): Finger werden direkt
## als InputEventScreenTouch/-Drag behandelt, die daraus nachgebildeten Mausereignisse nicht. Berühren markiert nichts
## (kein Fokus beim Überfahren), Wischen scrollt die Liste, das erste Antippen gibt der Zelle den Fokus (TitleScreen
## wählt die Figur dann schon aus), ein zweites Antippen meldet picked.
##
## Rahmen: Hat die Figur schon Feierabend gemacht, trägt die Zelle die Farbe ihres höchsten Efforts
## (Achievements.frame_effort, Efforts.color): die Kante in der Farbe, eine Linie innen und den Grund leicht getönt (Wahl
## von chrizz, 01.11.2026, von drei Mustern). Im Fokus wird die Kante gold, Linie und Tönung bleiben.

signal picked
signal focused

## Größe einer Zelle: die Figur (24 × 32, Chris und Naomi 36 hoch) auf 4 Pixeln Boden, so breit wie die Waffen der
## Waffenwahl; so passen alle drei Reihen samt Tafel auch in 320 Pixel Höhe
const CELL := Vector2(40, 42)
## Abstand der Füße vom unteren Rand
const FOOT := 4.0
## Ab so vielen Pixeln Bewegung ist es Ziehen (Scrollen), kein Antippen
const DRAG_SLOP := 6.0
## Grund der Zelle, im Fokus heller; mit Rahmen um so viel zur Farbe des Efforts hin getönt
const GROUND := Color("#1d2238")
const GROUND_FOCUS := Color("#2a3152")
const FRAME_TINT := 0.14
## Ausgewählt (Weiter nimmt diese): Grund wie die gewählte Waffe, Kante gold
const GROUND_CHOSEN := Color("#2c3558")
## Gesperrt: wie die noch nicht gefundenen Praktikanten (CharacterPanel), geplante noch blasser
const LOCKED_FILL := Color("#161927")
const LOCKED_EDGE := Color("#2a3148")
const SHADE := Color("#3a4362")
const PLANNED_FILL := Color("#121522")
const PLANNED_EDGE := Color("#1f2436")
const PLANNED_SHADE := Color("#232941")

var hero: Dictionary
var figure: TextureRect
## Das erste Laufbild der Figur (offen) und ihre Silhouette (gesperrt)
var frame_texture: AtlasTexture
## Zufall: „?“
var question: Label
var locked := false
## Geplant: noch nicht spielbar, immer gesperrt
var planned := false
## Ausgewählt (TitleScreen.hero_selected)
var chosen := false
## Fokus kam von der Maus oder dem Finger (TitleScreen scrollt dann nicht nach)
var pointer_focus := false
## Ein Finger hat das Gerät schon berührt: Überfahren mit der (nachgebildeten) Maus gibt dann keinen Fokus mehr
static var touch_used := false
## Karte mit Fokus (für die Rückgabe, wenn ein Wischen auf einer anderen Karte begann)
static var current: HeroCard
## Silhouetten je Figur (weiße Pixel, getönt über modulate), einmal gebaut
static var _silhouettes := {}
## Godot setzt den Fokus schon beim nachgebildeten Mausdruck, der vor dem Finger ankommt: Bild, in dem der Fokus kam,
## und ob er so von diesem Finger kam (dann zeigt Loslassen nur, und ein Wischen gibt ihn an die vorige Karte zurück)
var _focus_frame := -1
var _focus_from_touch := false
var _previous: HeroCard
## Drücken: wo (in der Karte) und Stand der Liste; Vector2.INF heißt nicht gedrückt
var _press_at := Vector2.INF
var _dragging := false
## Goldener Punkt oben rechts für frisch Freigeschaltete, bis man sie angesehen hat
var badge: ColorRect
var normal_style: StyleBoxFlat
var focus_style: StyleBoxFlat
## Höchster Effort mit Feierabend ("" ohne): Farbe des Rahmens
var frame_effort := ""


func setup(_number: int, hero_: Dictionary) -> void:
	hero = hero_
	planned = not is_random() and Characters.is_planned(str(hero["id"]))
	custom_minimum_size = CELL
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = str(hero["name"])
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	figure = TextureRect.new()
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_SCALE
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figure.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	if is_random():
		question = UiTheme.label("?", 26, UiTheme.MUTED, true)
		question.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stage.add_child(question)
	else:
		var texture := Characters.texture(hero["id"])
		frame_texture = Art.frame(texture, 0)
		figure.texture = frame_texture
		# Unten bündig, FOOT über dem Boden der Zelle (sie hat keinen Innenrand, die Kante gehört zu den 4 Pixeln)
		figure.offset_left = -12
		figure.offset_right = 12
		figure.offset_top = -texture.get_height() - FOOT
		figure.offset_bottom = -FOOT
		stage.add_child(figure)
	badge = ColorRect.new()
	badge.color = UiTheme.GOLD
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -6
	badge.offset_right = -2
	badge.offset_top = 2
	badge.offset_bottom = 6
	badge.visible = false
	stage.add_child(badge)
	_restyle()


## Die Zelle hat keinen Innenrand: Bild und Punkt liegen selbst im Rahmen (der Rand ist die Kante von 2 Pixeln)
func _box(fill: Color, edge: Color) -> StyleBoxFlat:
	return UiTheme.box(fill, edge, 2, 0)


func is_random() -> bool:
	return hero["id"] == "zufall"


## Gesperrt: Figur als dunkle Silhouette in einer dunklen Zelle. Geplante bleiben gesperrt, noch blasser.
func set_locked(value: bool) -> void:
	locked = value or planned
	if frame_texture != null:
		figure.texture = silhouette(str(hero["id"])) if locked else frame_texture
		figure.modulate = (PLANNED_SHADE if planned else SHADE) if locked else Color.WHITE
	if locked:
		set_frame("")
	_restyle()


func set_new(value: bool) -> void:
	badge.visible = value and not planned


## Ausgewählt: Weiter nimmt diese Figur (goldener Rahmen wie die gewählte Waffe)
func set_chosen(value: bool) -> void:
	chosen = value
	_restyle()


## Rahmen nach dem höchsten Effort mit Feierabend ("" ohne); gesperrte, geplante und die Zufallszelle haben keinen.
func set_frame(effort: String) -> void:
	frame_effort = effort if not locked and not planned and not is_random() else ""
	_restyle()


## Stile für Ruhe und Fokus nach Zustand: gesperrt dunkel, ausgewählt gold, mit Rahmen in der Farbe des Efforts.
func _restyle() -> void:
	if planned:
		normal_style = _box(PLANNED_FILL, PLANNED_EDGE)
		focus_style = _box(PLANNED_FILL, UiTheme.GOLD)
	elif locked:
		normal_style = _box(LOCKED_FILL, LOCKED_EDGE)
		focus_style = _box(LOCKED_FILL, UiTheme.GOLD)
	elif chosen:
		normal_style = _box(GROUND_CHOSEN, UiTheme.GOLD)
		focus_style = _box(GROUND_CHOSEN.lightened(0.08), UiTheme.GOLD)
	else:
		var color := Efforts.color(frame_effort) if frame_effort != "" else UiTheme.EDGE
		var tint := FRAME_TINT if frame_effort != "" else 0.0
		normal_style = _box(GROUND.lerp(color, tint), color)
		focus_style = _box(GROUND_FOCUS.lerp(color, tint), UiTheme.GOLD)
	add_theme_stylebox_override("panel", focus_style if has_focus() else normal_style)
	queue_redraw()


## Silhouette des ersten Laufbilds (alle sichtbaren Pixel weiß, getönt über modulate), je Figur einmal gebaut.
static func silhouette(id: String) -> Texture2D:
	if _silhouettes.has(id):
		return _silhouettes[id]
	var image := Art.frame(Characters.texture(id), 0).get_image()
	image.convert(Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				image.set_pixel(x, y, Color.WHITE)
	var result := ImageTexture.create_from_image(image)
	_silhouettes[id] = result
	return result


## Die Linie innen an der Kante (Rahmen nach Effort), ausgewählt ein goldener Strich unter den Füßen.
func _draw() -> void:
	if chosen and not locked:
		draw_rect(Rect2(size.x / 2.0 - 8.0, size.y - 4.0, 16, 1), UiTheme.GOLD)
	if frame_effort == "" or chosen:
		return
	var color := Efforts.color(frame_effort)
	var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, 1)), color)
	draw_rect(Rect2(inner.position.x, inner.end.y - 1, inner.size.x, 1), color)
	draw_rect(Rect2(inner.position.x, inner.position.y + 1, 1, inner.size.y - 2), color)
	draw_rect(Rect2(inner.end.x - 1, inner.position.y + 1, 1, inner.size.y - 2), color)


## Bild für den Augenblick: Wer im Fokus ist, läuft, die anderen atmen; Gesperrte und Zufall stehen still.
func animate(time: float) -> void:
	if frame_texture == null or locked:
		return
	var height := frame_texture.atlas.get_height()
	var column := 2 + (int(time * 8.0) & 3) if has_focus() else int(time * 2.0) & 1
	# Nur bei neuem Bild setzen: Jede Änderung der Textur zeichnet die Zelle neu
	var region := Rect2(column * 24, 0, 24, height)
	if frame_texture.region != region:
		frame_texture.region = region


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch_input(event)
		return
	# Aus Fingern nachgebildete Mausereignisse: Den Finger behandelt _touch_input schon
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		accept_event()
		if event is InputEventMouseButton and event.pressed and _focus_frame == Engine.get_process_frames():
			_focus_from_touch = true
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			_press_at = event.position
			_dragging = false
		elif _press_at != Vector2.INF:
			var tapped := not _dragging and Rect2(Vector2.ZERO, size).has_point(event.position)
			_press_at = Vector2.INF
			_dragging = false
			if tapped:
				picked.emit()
	elif event is InputEventMouseMotion and _press_at != Vector2.INF:
		accept_event()
		var scroll := _scroll()
		if not _dragging and event.position.distance_to(_press_at) >= DRAG_SLOP:
			_dragging = true
		if _dragging and scroll != null:
			scroll.scroll_vertical -= roundi(event.relative.y)
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		picked.emit()


## Finger: Wischen scrollt die Liste, Antippen zeigt die Figur, ein zweites Antippen wählt sie.
func _touch_input(event: InputEvent) -> void:
	accept_event()
	touch_used = true
	if event.index != 0:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press_at = event.position
			_dragging = false
			return
		if _press_at == Vector2.INF:
			return
		var tapped: bool = not event.canceled and not _dragging and Rect2(Vector2.ZERO, size).has_point(event.position)
		var from_touch := _focus_from_touch
		_press_at = Vector2.INF
		_dragging = false
		_focus_from_touch = false
		if not tapped:
			if from_touch:
				_give_back()
		elif has_focus() and not from_touch:
			picked.emit()
		elif not has_focus() and is_inside_tree():
			pointer_focus = true
			grab_focus()
	elif _press_at != Vector2.INF:
		if not _dragging and event.position.distance_to(_press_at) >= DRAG_SLOP:
			_dragging = true
			if _focus_from_touch:
				_give_back()
				_focus_from_touch = false
		var scroll := _scroll()
		if _dragging and scroll != null:
			scroll.scroll_vertical -= roundi(event.relative.y)


## Den Fokus, den das Berühren dieser Karte gebracht hat, an die vorige Karte zurückgeben (ohne nachzuscrollen).
func _give_back() -> void:
	if not is_inside_tree():
		return
	# Der Fokuswechsel setzt beim Verlassen den Druck zurück (NOTIFICATION_FOCUS_EXIT); das Wischen läuft aber weiter
	var press := _press_at
	var dragging := _dragging
	_hand_focus_back()
	_press_at = press
	_dragging = dragging


func _hand_focus_back() -> void:
	if _previous != null and is_instance_valid(_previous) and _previous.is_inside_tree():
		_previous.pointer_focus = true
		_previous.grab_focus()
	else:
		release_focus()
		add_theme_stylebox_override("panel", normal_style)


## Die Liste, in der die Karte steht (oder null)
func _scroll() -> ScrollContainer:
	var node := get_parent()
	while node != null and not node is ScrollContainer:
		node = node.get_parent()
	return node as ScrollContainer


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER:
			_focus_frame = Engine.get_process_frames()
			# Die Figurenwahl wird nach jeder Runde neu gebaut: Karten von vorher sind dann freigegeben
			if not is_instance_valid(current):
				current = null
			if current != self:
				_previous = current
			current = self
			add_theme_stylebox_override("panel", focus_style)
			focused.emit()
			pointer_focus = false
		NOTIFICATION_MOUSE_ENTER:
			if not has_focus() and not touch_used:
				pointer_focus = true
				grab_focus()
		NOTIFICATION_PREDELETE:
			if current == self:
				current = null
		NOTIFICATION_FOCUS_EXIT:
			add_theme_stylebox_override("panel", normal_style)
			_press_at = Vector2.INF
			_dragging = false
