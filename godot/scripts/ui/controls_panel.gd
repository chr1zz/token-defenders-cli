class_name ControlsPanel
extends Control
## Tasten und Knöpfe selbst belegen (Controls): je Aktion eine Zeile mit Taste, zweiter Taste und Gamepad-Knopf. Platz
## wählen, dann die neue Taste oder den neuen Knopf drücken; Esc oder B brechen ab, Entf leert den Platz. Hatte eine
## andere Aktion die Taste, tauschen die beiden (steht unten). Feste Belegungen stehen grau da. Zurücksetzen stellt alles
## wie geliefert, B oder Esc gehen zurück (back_requested), solange kein Platz gewählt ist. Aus „Steuerung“ im Titelbild
## und aus der Pause; hält nichts an (online läuft die Runde weiter).

signal back_requested
## Eine Belegung hat sich geändert (Hinweise mit Tasten neu schreiben)
signal changed

## Die ersten Augenblicke nach dem Öffnen und nach dem Wählen zählt kein Druck (der, der geöffnet oder gewählt hat)
const GUARD_MS := 200
## Zeilen 18 hoch mit 1 Pixel Abstand: Seit dem Turbo waren es elf Aktionen, die Tafel blieb so hoch wie mit zehn (19 und
## 2), sonst ragte sie bei 640 × 323 (Browser mit Leisten an Full HD) aus dem Bild. Seit der Karte (0.32) sind es zwölf,
## und Pixel Operator (seit 0.17.12) hat bei 16 Pixeln 22 Pixel Zeilenhöhe statt der 18 von damals: Die Zeilen wären 22
## hoch und die Tafel 417 Pixel (vorher 394, schon zu hoch für 360). tight_font nimmt der Schrift oben die 4 leeren
## Pixel, dann bleibt es bei 18 und die Tafel passt wieder in 360 Pixel Höhe (640 × 323 nicht, das ging schon vor der
## Karte nicht mehr).
const CELL := Vector2(118, 18)
const ROW_GAP := 1

## Platz → Knopf in der Tafel („move_up:0“, Platz 2 ist der Gamepad-Knopf)
var cells := {}
## Gewählter Platz, solange auf die neue Taste gewartet wird
var waiting := ""
var waited_at := 0
var opened_at := 0
var status: Label
var reset_button: Button
var back_button: Button
## Schrift mit der Zeilenhöhe von CELL (tight_font), null, wo die Schrift ohnehin nicht höher ist
var tight: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.75))
	tight = tight_font()
	var list := UiTheme.center_panel(self, 560.0)
	# Kopf mit den Knöpfen, darunter die Tafel und eine Zeile für Hinweise: passt so auch in 360 Pixel Höhe
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	list.add_child(head)
	var title := UiTheme.label(Lang.t("Tasten belegen"), 26, UiTheme.GOLD, true, 6)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	reset_button = UiTheme.button(Lang.t("Zurücksetzen"))
	reset_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reset_button.pressed.connect(_reset)
	head.add_child(reset_button)
	back_button = UiTheme.button(Lang.t("Zurück"))
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(close)
	head.add_child(back_button)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", ROW_GAP)
	list.add_child(grid)
	for text in ["", "Taste", "Zweite Taste", "Gamepad"]:
		var header := _tighten(UiTheme.label(Lang.t(text) if text != "" else "", 13, UiTheme.MUTED))
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(header)
	for spec in Controls.ACTIONS:
		var id: String = spec["id"]
		var name := _tighten(UiTheme.label(Lang.t(spec["name"]), 13, UiTheme.INK))
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name)
		for slot in 3:
			if slot == 2 and Controls.pad_fixed(id):
				# Feste Belegung als randloser, gesperrter Platz: der Text steht so auf derselben Linie wie in den Knöpfen
				# (als Label saß er einen Pixel höher)
				var fixed := _cell()
				fixed.text = Lang.t(Controls.FIXED_PAD[id])
				fixed.disabled = true
				fixed.focus_mode = Control.FOCUS_NONE
				fixed.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var bare := StyleBoxEmpty.new()
				for state in ["normal", "hover", "pressed", "disabled", "focus"]:
					fixed.add_theme_stylebox_override(state, bare)
				fixed.add_theme_color_override("font_disabled_color", UiTheme.MUTED)
				grid.add_child(fixed)
				continue
			var cell := _cell()
			cell.pressed.connect(_choose.bind(id, slot))
			grid.add_child(cell)
			cells["%s:%d" % [id, slot]] = cell
	status = _tighten(UiTheme.label("", 13, UiTheme.MUTED))
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(status)
	visible = false


## Öffnen: Belegung frisch zeigen, Fokus auf den ersten Platz.
func open() -> void:
	waiting = ""
	_fill()
	_say(_hint(), UiTheme.MUTED)
	visible = true
	opened_at = Time.get_ticks_msec()
	if is_inside_tree():
		(cells["move_up:0"] as Button).call_deferred("grab_focus")


func close() -> void:
	if not visible:
		return
	waiting = ""
	visible = false
	back_requested.emit()


func _choose(action: String, slot: int) -> void:
	if Time.get_ticks_msec() - opened_at < GUARD_MS:
		return
	waiting = "%s:%d" % [action, slot]
	waited_at = Time.get_ticks_msec()
	_fill()
	_say(Lang.t("Neuen Knopf drücken (B bricht ab)") if slot == 2
		else Lang.t("Neue Taste drücken (Esc bricht ab, Entf leert)"), UiTheme.GOLD)


## Während ein Platz gewählt ist, gehört jeder Tastendruck und Knopf der Tafel (vor Menü, Musik und Pause).
func _input(event: InputEvent) -> void:
	if waiting == "" or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed:
		# Ein Klick woandershin bricht ab (auf einen anderen Platz wählt danach diesen)
		_stop("", false)
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or (event is InputEventKey and event.echo) or Time.get_ticks_msec() - waited_at < GUARD_MS:
		return
	var parts := waiting.split(":")
	var action := parts[0]
	var slot := int(parts[1])
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if key == KEY_ESCAPE:
			_stop("", false)
		elif slot == 2:
			_say(Lang.t("Bitte einen Knopf am Gamepad drücken (Esc bricht ab)"), UiTheme.MUTED)
		elif key == KEY_DELETE:
			Controls.set_key(action, slot, 0)
			_stop(Lang.t("Platz geleert."), true)
		elif not Controls.can_use_key(key):
			_say(Lang.t("Enter, Leertaste, Esc, Entf, Ziffern und F11 bleiben fest."), UiTheme.RED)
		else:
			_stop(_swapped(Controls.set_key(action, slot, key)), true)
	else:
		var button: int = event.button_index
		if button == JOY_BUTTON_B:
			_stop("", false)
		elif slot != 2:
			_say(Lang.t("Bitte eine Taste drücken (B bricht ab)"), UiTheme.MUTED)
		elif not Controls.can_use_button(button):
			_say(Lang.t("A, B, Steuerkreuz, Menü- und Xbox-Taste bleiben fest."), UiTheme.RED)
		else:
			_stop(_swapped(Controls.set_pad(action, button)), true)


## Zurück mit B, Esc oder der Pausetaste, solange kein Platz gewählt ist.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or waiting != "":
		return
	if event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()
		close()


func _stop(text: String, done: bool) -> void:
	var cell: Button = cells.get(waiting)
	waiting = ""
	_fill()
	_say(text if text != "" else _hint(), UiTheme.GREEN if done else UiTheme.MUTED)
	if cell != null:
		cell.call_deferred("grab_focus")
	if done:
		changed.emit()


func _reset() -> void:
	waiting = ""
	Controls.reset()
	_fill()
	_say(Lang.t("Alles wie geliefert."), UiTheme.GREEN)
	changed.emit()


func _swapped(other: String) -> String:
	if other == "":
		return Lang.t("Gemerkt.")
	return Lang.t("Getauscht mit „%s“.") % Lang.t(Controls.entry(other)["name"])


func _hint() -> String:
	return Lang.t("Platz wählen, dann die neue Taste oder den Knopf drücken. Die zweite Lauftaste ist Spieler 2 im Koop an einem Gerät.")


func _say(text: String, color: Color) -> void:
	status.text = text
	status.add_theme_color_override("font_color", color)


## Belegung in die Plätze schreiben, der gewählte zeigt „…“.
func _fill() -> void:
	for place in cells:
		var parts: PackedStringArray = (place as String).split(":")
		var slot := int(parts[1])
		var text := ""
		if place == waiting:
			text = "…"
		elif slot == 2:
			text = Controls.button_name(Controls.pad(parts[0]))
		else:
			text = Controls.key_name(Controls.keys(parts[0])[slot])
		(cells[place] as Button).text = text


## Die Schrift der Tafel mit der Zeilenhöhe von CELL: Was die Schrift bei der Textgröße über CELL.y hinaus hoch ist, nimmt
## sie oben weg (Pixel Operator lässt dort 5 Pixel über den Oberlängen frei, die Umlautpunkte passen noch). null, wenn sie
## ohnehin nicht höher ist (Chinesisch).
static func tight_font() -> Font:
	var extra := ceili(Art.font().get_height(Art.text_size())) - int(CELL.y)
	if extra <= 0:
		return null
	var font := FontVariation.new()
	font.base_font = Art.font()
	font.spacing_top = -extra
	return font


func _tighten(label: Label) -> Label:
	if tight != null:
		label.add_theme_font_override("font", tight)
	return label


## Platz in der Tafel: ein flacher Knopf (die Tafel muss mit zwölf Zeilen in 360 Pixel Höhe passen).
func _cell() -> Button:
	var cell := UiTheme.button("")
	cell.custom_minimum_size = CELL
	cell.clip_text = true
	if tight != null:
		cell.add_theme_font_override("font", tight)
	var theme := UiTheme.make()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := theme.get_stylebox(state, "Button").duplicate() as StyleBox
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		style.content_margin_left = 4
		style.content_margin_right = 4
		cell.add_theme_stylebox_override(state, style)
	return cell
