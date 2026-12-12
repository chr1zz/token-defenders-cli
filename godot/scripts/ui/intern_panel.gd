class_name InternPanel
extends Control
## Tafel „Praktikant gefunden!“ (seit 0.32, Game.find_intern): Bild, Name, was er macht und seine Aura in seiner Farbe.
## Die Runde steht derweil (State.PAUSED); Weiter, Enter, A, Esc, B oder die Pausetaste schließen (Game.close_intern).
## Die ersten Augenblicke zählt kein Knopf (wie beim Turbo, TurboPanel): Wer gerade noch lenkt oder drückt, klickt die
## Tafel nicht aus Versehen weg.

signal closed

const WIDTH := 400.0
## Das erste Laufbild, dreifach vergrößert (24 × 32 Pixel)
const PICTURE := Vector2(72.0, 96.0)

var picture: TextureRect
var name_label: Label
var title_label: Label
var aura_label: Label
var text_label: Label
var note_label: Label
var next_button: Button
var opened_at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.65))
	var list := UiTheme.center_panel(self, WIDTH)
	list.add_theme_constant_override("separation", 8)
	var heading := UiTheme.title(Lang.t("Praktikant gefunden!"))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	picture = TextureRect.new()
	picture.custom_minimum_size = PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(picture)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	name_label = UiTheme.label("", 17, UiTheme.GOLD, true, 4)
	texts.add_child(name_label)
	title_label = UiTheme.label("", 13, UiTheme.MUTED)
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title_label)
	aura_label = UiTheme.label("", 13, UiTheme.INK, true)
	texts.add_child(aura_label)
	text_label = UiTheme.label("", 13, UiTheme.INK)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(text_label)
	note_label = UiTheme.label("", 13, UiTheme.MUTED)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(note_label)
	next_button = UiTheme.button(Lang.t("Weiter"))
	next_button.custom_minimum_size.x = 140
	next_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	next_button.pressed.connect(_close)
	list.add_child(next_button)
	visible = false


## kept: gespeichert, ab jetzt im Charakterbildschirm wählbar (sonst hilft er nur in dieser Runde: Testkonto, Testtasten)
func open(id: String, kept: bool) -> void:
	var entry := Interns.get_intern(id)
	picture.texture = first_frame(id)
	name_label.text = str(entry.get("name", id))
	title_label.text = Lang.t(str(entry.get("title", "")))
	aura_label.text = Lang.t("Aura: %s") % Lang.t(str(entry.get("aura_name", "")))
	aura_label.add_theme_color_override("font_color", entry.get("color", UiTheme.INK))
	text_label.text = Lang.t(str(entry.get("text", "")))
	note_label.text = Lang.t("Läuft ab jetzt mit. Im Charakterbildschirm kannst du ihn als Kollegen mitnehmen.") if kept \
		else Lang.t("Läuft in dieser Runde mit.")
	visible = true
	opened_at = Time.get_ticks_msec()
	next_button.grab_focus()


## Das erste Laufbild des Praktikanten (Interns.texture, sechs Bilder nebeneinander), null ohne Bild.
static func first_frame(id: String) -> Texture2D:
	var strip := Interns.texture(id)
	if strip == null:
		return null
	var frame := AtlasTexture.new()
	frame.atlas = strip
	frame.region = Rect2(0, 0, strip.get_width() / 6.0, strip.get_height())
	return frame


func _close() -> void:
	if not visible or Time.get_ticks_msec() - opened_at < TurboPanel.GUARD_MS:
		return
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		_close()
		get_viewport().set_input_as_handled()
