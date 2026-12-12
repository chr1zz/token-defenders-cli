class_name UiTheme
## Aussehen der Oberfläche: Pixelschrift, dunkle Tafeln mit Pixelrahmen, Knöpfe mit gelbem Fokus.

const INK := Color("#e8ecf4")
const MUTED := Color("#9aa6c0")
const GOLD := Color("#ffd35a")
const RED := Color("#ff6a5a")
const GREEN := Color("#6fe08a")
const CYAN := Color("#5fd3ff")
const PANEL := Color("#141726f2")
const EDGE := Color("#3b4a6b")
const SHADOW := Color("#0b0a12")


## Das Theme aller Oberflächen, einmal gebaut (Stile und Bilder darin kosten beim Bau, und keiner ändert es danach);
## nur Schrift und Größe folgen der Sprache (Fusion Pixel bei Chinesisch), an Ort und Stelle.
static var _made: Theme
static var _made_language := ""


static func make() -> Theme:
	if _made == null:
		_made = _build()
	if _made_language != Lang.current:
		_made_language = Lang.current
		_made.default_font = Art.font()
		_made.default_font_size = Art.text_size()
	return _made


static func _build() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, EDGE, 2, 10))
	theme.set_stylebox("panel", "Panel", box(PANEL, EDGE, 2, 10))
	theme.set_stylebox("normal", "Button", box(Color("#222842"), EDGE, 2, 6))
	theme.set_stylebox("hover", "Button", box(Color("#2c3558"), Color("#5a6d99"), 2, 6))
	theme.set_stylebox("pressed", "Button", box(Color("#1b2036"), Color("#5a6d99"), 2, 6))
	theme.set_stylebox("disabled", "Button", box(Color("#1a1d2e"), Color("#2a3148"), 2, 6))
	var focus := box(Color(0, 0, 0, 0), GOLD, 2, 6)
	focus.draw_center = false
	theme.set_stylebox("focus", "Button", focus)
	# Lange Texte (Lizenzen): dunkle Mulde mit Pixelrahmen und Innenabstand, Fokus gelb wie bei Knöpfen. Godots
	# Standard war ein heller, geglätteter Rahmen mit runden Ecken, der 2 Pixel überstand; der Text klebte daran.
	theme.set_stylebox("normal", "RichTextLabel", box(Color("#0f1220"), EDGE, 2, 6))
	theme.set_stylebox("focus", "RichTextLabel", focus)
	# Textfelder (Spitzname, Raumcode, Charakter-Code) eckig wie die Knöpfe und genauso hoch (16 + 2 × 6 = 28); ohne
	# eigenen Stil kamen Godots runde Ecken, der hellgraue Fokus und die Schreibmarke direkt am Rand
	theme.set_stylebox("normal", "LineEdit", box(SHADOW, EDGE, 2, 6))
	theme.set_stylebox("read_only", "LineEdit", box(Color("#1a1d2e"), Color("#2a3148"), 2, 6))
	theme.set_stylebox("focus", "LineEdit", focus)
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color("#5d6680"))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_color("selection_color", "LineEdit", EDGE)
	theme.set_constant("caret_width", "LineEdit", 1)
	# Bildlaufleisten (Enzyklopädie, Lizenzen, Erfolge): schmal und eckig, der Griff heller als die Kartenränder,
	# sonst verschmilzt er mit ihnen
	var groove := box(SHADOW, SHADOW, 0, 0)
	groove.content_margin_left = 3
	groove.content_margin_right = 3
	theme.set_stylebox("scroll", "VScrollBar", groove)
	theme.set_stylebox("scroll_focus", "VScrollBar", groove)
	for state in [["grabber", Color("#5a6d99")], ["grabber_highlight", MUTED], ["grabber_pressed", GOLD]]:
		var grabber := box(state[1], state[1], 0, 0)
		grabber.content_margin_left = 3
		grabber.content_margin_right = 3
		theme.set_stylebox(state[0], "VScrollBar", grabber)
	theme.set_constant("scrollbar_h_separation", "ScrollContainer", 3)
	theme.set_constant("scrollbar_v_separation", "ScrollContainer", 3)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", GOLD)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_hover_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color("#5d6680"))
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_outline_color", "Label", SHADOW)
	theme.set_constant("line_spacing", "Label", 0)
	# Schieberegler (Lautstärke): dunkle Rille, gefüllt in Gold, Griff als kleiner Pixelblock
	var rail := box(SHADOW, EDGE, 1, 0)
	rail.content_margin_top = 3
	rail.content_margin_bottom = 3
	theme.set_stylebox("slider", "HSlider", rail)
	var filled := box(Color("#c99f2a"), Color("#c99f2a"), 1, 0)
	filled.content_margin_top = 3
	filled.content_margin_bottom = 3
	theme.set_stylebox("grabber_area", "HSlider", filled)
	var lit := filled.duplicate() as StyleBoxFlat
	lit.bg_color = GOLD
	lit.border_color = GOLD
	theme.set_stylebox("grabber_area_highlight", "HSlider", lit)
	theme.set_icon("grabber", "HSlider", _grabber(INK))
	theme.set_icon("grabber_highlight", "HSlider", _grabber(GOLD))
	theme.set_icon("grabber_disabled", "HSlider", _grabber(MUTED))
	theme.set_stylebox("focus", "HSlider", focus)
	return theme


static func _grabber(color: Color) -> ImageTexture:
	var image := Image.create_empty(8, 14, false, Image.FORMAT_RGBA8)
	image.fill(SHADOW)
	image.fill_rect(Rect2i(1, 1, 6, 12), color)
	return ImageTexture.create_from_image(image)


static func box(background: Color, edge: Color, border: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_content_margin_all(margin)
	style.anti_aliasing = false
	return style


static func label(text: String, size: int = 13, color: Color = INK, bold: bool = false, outline: int = 0) -> Label:
	var result := Label.new()
	result.text = text
	if Art.size(size) != Art.text_size():
		result.add_theme_font_size_override("font_size", Art.size(size))
	if bold:
		result.add_theme_font_override("font", Art.bold())
	result.add_theme_color_override("font_color", color)
	if outline > 0:
		result.add_theme_constant_override("outline_size", Art.outline(outline))
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return result


## Überschrift einer Tafel: Gold, fett, 32 Pixel, dunkle Kontur (wie Figurenwahl, Vibes, Sprache), überall gleich.
static func heading(text: String) -> Label:
	return label(text, 26, GOLD, true, 6)


## Titel einer Tafel in der Mitte (Aufstieg, Koffer, Ende): Pixel Operator lässt über den Großbuchstaben 8 Pixel frei
## (Oberlänge 26, Versalhöhe 18). 6 davon fallen weg, sonst sitzt der Titel doppelt so weit vom oberen Rand wie der
## Knopf vom unteren. Umlautpunkte dürfen in den Rand ragen. Fusion Pixel füllt die Zeile fast ganz und bleibt, wie sie ist.
static var _title_font: FontVariation


static func title(text: String, color: Color = GOLD) -> Label:
	var result := label(text, 26, color, true)
	if Lang.cjk():
		return result
	if _title_font == null:
		_title_font = FontVariation.new()
		_title_font.base_font = Art.bold()
		_title_font.spacing_top = -6
	result.add_theme_font_override("font", _title_font)
	return result


## Kleiner Text (16 Pixel) neben einer Überschrift (32 Pixel) auf deren Grundlinie: Pixel Operator hat 13/16 Oberlänge,
## die Überschrift ihre Grundlinie bei 26, eine 16er-Zeile bei 13; mittig saß der Zusatz 5 Pixel zu hoch.
static func on_title_line(content: Control, title_size: int = 26) -> MarginContainer:
	var lift := MarginContainer.new()
	lift.add_theme_constant_override("margin_top", roundi((Art.size(title_size) - Art.text_size()) * 13.0 / 16.0))
	lift.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lift.add_child(content)
	return lift


## Ein Pixel Schatten nach rechts unten statt Kontur: Bei 16 Pixeln füllt jede Kontur die engen Innenräume (e, a, g).
static func shadow(target: Label) -> Label:
	target.add_theme_color_override("font_shadow_color", SHADOW)
	target.add_theme_constant_override("shadow_offset_x", 1)
	target.add_theme_constant_override("shadow_offset_y", 1)
	target.add_theme_constant_override("shadow_outline_size", 0)
	return target


## Text mit Zusätzen hinter „ · “ (Fusion, Entwicklung, Set) für eine Spalte von width Pixeln: Passt der nächste Zusatz
## nicht mehr in die Zeile, beginnt er eine neue, statt dass der Punkt am Zeilenende hängt oder ein Wort allein umbricht.
static func join_parts(text: String, width: float, font: Font = null) -> String:
	var parts := text.split(" · ")
	var used := font if font != null else Art.font()
	var result := parts[0]
	var line := parts[0]
	for k in range(1, parts.size()):
		var joined := line + " · " + parts[k]
		if used.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Art.text_size()).x <= width:
			result += " · " + parts[k]
			line = joined
		else:
			result += "\n" + parts[k]
			line = parts[k]
	return result


static func icon_rect(icon_name: String, size: int = 32) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Art.icon(icon_name)
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func button(text: String) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(0, 26)
	result.focus_mode = Control.FOCUS_ALL
	result.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return result


## Rahmen eines Rechtecks aus vier Rechtecken (bündelt mit anderen Rechtecken), einen Pixel breit mittig auf der
## Kante wie draw_rect(…, false, 1.0).
static func outline(item: CanvasItem, rect: Rect2, color: Color) -> void:
	var p := rect.position - Vector2(0.5, 0.5)
	var size := rect.size
	item.draw_rect(Rect2(p, Vector2(size.x + 1.0, 1)), color)
	item.draw_rect(Rect2(p + Vector2(0, size.y), Vector2(size.x + 1.0, 1)), color)
	item.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, size.y - 1.0)), color)
	item.draw_rect(Rect2(p + Vector2(size.x, 1), Vector2(1, size.y - 1.0)), color)


## Abgedunkelter Hintergrund über die ganze Fläche, fängt Klicks ab.
static func dim(alpha: float = 0.55) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0.03, 0.03, 0.06, alpha)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	return rect


## Tafel mittig auf dem Bildschirm, mit senkrechter Liste darin.
static func center_panel(parent: Control, width: float) -> VBoxContainer:
	var center := SideCenter.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.width = width
	center.panel = panel
	center.add_child(panel)
	parent.add_child(center)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	panel.add_child(list)
	return list


## Textfeld, das beim Fokussieren gleich bearbeitet werden kann: Seit Godot 4.4 muss man sonst nach
## der Tastatursteuerung erst Enter drücken, bevor Buchstaben ankommen.
static func line_edit() -> LineEdit:
	var field := LineEdit.new()
	field.focus_entered.connect(func() -> void:
		if not field.is_editing():
			field.edit())
	return field
