class_name MapCard
extends PanelContainer
## Eine Karte im Kartenbaum der Kartenwahl: ihre Postkarte als Vorschau (Wunsch von chrizz, wie in der Reihe bis 0.17.8),
## als Ausschnitt aus der Mitte, so groß, wie Platz ist (TitleScreen._layout_tree, resize), immer in Originalpixeln;
## darunter der Ort (seit 0.17.15 ohne Model-Namen, Wunsch von chrizz).
## Alle Einzelheiten zeigt die Tafel unter dem Baum, sobald das Kärtchen den Fokus hat. Wählbar mit Maus, Tippen, Enter oder
## Zifferntaste (gebaute Karten, Platz in Maps.LIST). Gesperrte (Unlocks) erscheinen dunkel mit Schloss; noch nicht gebaute
## (Maps.PLANNED) zeigen eine Postkarte aus ihren beiden Eltern (Art.tree_postcard) und bleiben gesperrt.
## Teaser (PLANNED „teaser“): „glitch“ (Metaverse) zeigt die Postkarte leicht verglitcht (Art.glitch_postcard), alle
## 4–7 s ruckelt sie eine Viertelsekunde stärker und der Name heißt kurz „Fehler 404“ (animate, aus dem Titelbild).
## Höchstens ein Ausbruch je 1,5 s und keine Aufhellung: kein Flackern.

signal picked
signal focused

## Rahmen um die Postkarte (je Seite)
const BORDER := 2.0
## Abstand zwischen Postkarte und Zeilen darunter, und zwischen den Zeilen
const CAPTION_GAP := 2

var map: Dictionary
var picture: TextureRect
var lock: TextureRect
var locked := false
## Noch nicht gebaut (Maps.PLANNED): immer gesperrt
var planned := false
## „Neu!“ für frisch Freigeschaltete, bis man sie angesehen hat
var badge: Label
## Unter der Postkarte: der Ort
var caption: Label
var normal_style: StyleBoxFlat
var focus_style: StyleBoxFlat
## Teaser aus Maps.PLANNED („glitch“), sonst leer
var teaser := ""
## Takt des Teasers in Achtelsekunden (wie die Figuren im Titelbild): letzter Schritt, nächster Ausbruch, Ende des
## laufenden Ausbruchs, letzter Ausbruch
var teaser_step := -1
var next_burst := -1
var burst_end := -1
var last_burst := -100
var burst_b := false
## Eigener Zufall, nie der des Spiels
var teaser_rng := RandomNumberGenerator.new()


func setup(number: int, map_: Dictionary) -> void:
	map = map_
	planned = Maps.is_planned(str(map["id"]))
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	normal_style = UiTheme.box(Color("#1d2238"), UiTheme.EDGE, 2, 2)
	focus_style = UiTheme.box(Color("#2a3152"), UiTheme.GOLD, 2, 2)
	add_theme_stylebox_override("panel", normal_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", CAPTION_GAP)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# Ausschnitt aus der Mitte der Postkarte in Originalpixeln
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.clip_contents = true
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	teaser = str(map.get("teaser", ""))
	picture.texture = Art.glitch_postcard(map["id"], "ruhe") if teaser == "glitch" else Art.tree_postcard(map["id"])
	teaser_rng.seed = hash(str(map["id"]))
	column.add_child(picture)
	lock = TextureRect.new()
	lock.texture = Art.icon("schloss")
	lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lock.stretch_mode = TextureRect.STRETCH_SCALE
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.set_anchors_preset(Control.PRESET_CENTER)
	# Originalgröße 16 × 16 (1:1), passt auch in die niedrigen Ausschnitte bei 640 × 360
	lock.offset_left = -8
	lock.offset_right = 8
	lock.offset_top = -8
	lock.offset_bottom = 8
	lock.visible = false
	picture.add_child(lock)
	badge = UiTheme.label(Lang.t("Neu!"), 13, UiTheme.GOLD, true, 4)
	badge.position = Vector2(1, -3)
	badge.visible = false
	picture.add_child(badge)
	if number > 0 and number <= 10:
		# Die zehnte Karte wählt die 0 (TitleScreen, wie bei den Figuren)
		var digit := InputPrompts.digit(UiTheme.label(str(number % 10), 13, UiTheme.INK, false, 4))
		digit.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		digit.offset_left = -10
		digit.offset_top = -3
		# Rechtsbündig: Kontur an der rechten Kante, spiegelbildlich zu „Neu!“ links
		digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		picture.add_child(digit)
	caption = _caption(Maps.place(map), UiTheme.GOLD)
	column.add_child(caption)
	set_picture_size(Vector2(64, 36))
	if planned:
		set_locked(true)


## Höhe der Zeile unter der Postkarte samt Abständen
static func caption_height() -> float:
	return Art.text_size() + CAPTION_GAP + BORDER


## Größe des ganzen Kärtchens für eine Postkarte dieser Größe
static func card_size(picture_size: Vector2) -> Vector2:
	return picture_size + Vector2.ONE * BORDER * 2.0 + Vector2(0, caption_height())


## Größe des Ausschnitts (höchstens die ganze Postkarte). Zu lange Namen enden mit „…“.
func set_picture_size(picture_size: Vector2) -> void:
	picture.custom_minimum_size = picture_size
	caption.custom_minimum_size.x = picture_size.x
	custom_minimum_size = card_size(picture_size)
	size = custom_minimum_size


## Gesperrt: Postkarte dunkel mit Schloss; noch nicht gebaute bleiben gesperrt.
func set_locked(value: bool) -> void:
	locked = value or planned
	lock.visible = locked
	picture.self_modulate = Color(0.3, 0.3, 0.38) if locked else Color.WHITE
	caption.add_theme_color_override("font_color", UiTheme.MUTED if locked else UiTheme.GOLD)


func _caption(text: String, color: Color) -> Label:
	var line := UiTheme.label(text, 13, color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## Teaser weiterschalten (title_screen._process, nur solange die Kartenwahl zu sehen ist); macht nur bei einem neuen
## Achtelschritt etwas, Ausbrüche dauern zwei Schritte. Mit Fokus kommt alle 2–3 s einer, sonst alle 4–7 s.
func animate(time: float) -> void:
	# Grafikfehler „sanft“ oder „aus“ (GlitchRule): kein Ruckeln am Kärtchen, das Ruhebild bleibt
	if teaser != "glitch":
		return
	if Settings.read(GlitchRule.SETTING, "") in ["sanft", "aus"]:
		# Ein laufender Ausbruch endet sofort: Ruhebild und Ort zurück
		if burst_end >= 0:
			burst_end = -1
			picture.texture = Art.glitch_postcard(map["id"], "ruhe")
			caption.text = Maps.place(map)
		return
	var step := int(time * 8.0)
	if step == teaser_step:
		return
	teaser_step = step
	if burst_end >= 0:
		if step >= burst_end:
			burst_end = -1
			picture.texture = Art.glitch_postcard(map["id"], "ruhe")
			caption.text = Maps.place(map)
			next_burst = step + (teaser_rng.randi_range(16, 24) if has_focus() else teaser_rng.randi_range(32, 56))
		return
	if next_burst < 0:
		next_burst = step + teaser_rng.randi_range(32, 56)
	if step >= next_burst and step - last_burst >= 12:
		burst_b = not burst_b
		last_burst = step
		burst_end = step + 2
		picture.texture = Art.glitch_postcard(map["id"], "b" if burst_b else "a")
		caption.text = Lang.t("Fehler 404")


func set_new(value: bool) -> void:
	badge.visible = value and not locked


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit()
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		picked.emit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER:
			add_theme_stylebox_override("panel", focus_style)
			# Beim Darüberfahren gleich ruckeln (die Sperre von 1,5 s gilt trotzdem)
			if teaser != "" and burst_end < 0:
				next_burst = teaser_step + 1
			focused.emit()
		NOTIFICATION_MOUSE_ENTER:
			if not has_focus():
				grab_focus()
		NOTIFICATION_FOCUS_EXIT:
			add_theme_stylebox_override("panel", normal_style)
