class_name TurboFreePanel
extends Control
## „Turbo frei!“ (seit 0.33, Wunsch von chrizz, 27.11.2026): Ist der Turbo frei (nach dem ersten Feierabend der Firma,
## Unlocks.turbo_earned), zeigt das Hauptmenü dieses Fenster einmal je Firma über allem (TitleScreen._show, due). Links
## eine kleine Szene (TurboScene): ein beiges PC-Gehäuse aus den Neunzigern, eine Hand drückt seinen TURBO-Knopf (so, wie der
## Knopf im Hud aussieht, TurboPanel.dress), der blinkt rot, die Taktanzeige springt von 44 auf 66 (1,5-mal), und das
## Gehäuse spielt verrückt: wackelt, hüpft, die Leuchten flackern, es raucht und funkt. Rechts, was der Turbo tut (der
## Text der Sonderfähigkeit), wie man ihn drückt (passend zum Gerät: Taste, Knopf am Gamepad, am Touch der Knopf neben
## der Minimap) und OK. OK, Enter, Leertaste, A, Esc und B schließen es, aber erst nach GUARD_MS: Wer gerade noch durch
## das Ende der Runde drückt, soll es sehen. Als gezeigt gemerkt (SHOWN, je Firma) wird es schon beim Öffnen. Die Szene
## läuft nur, solange das Fenster zu sehen ist, und zeichnet nur bei einem neuen Bild (TurboScene.FPS), damit das Titelbild
## im Leerlauf sparsam bleibt (Main._update_idle).

signal closed

## Einstellung je Firma (Settings.COMPANY): das Fenster wurde gezeigt
const SHOWN := "turbo_gezeigt"
const WIDTH := 520.0
const OK_WIDTH := 120.0
## Schutzzeit nach dem Öffnen: länger als beim Aufstieg, das Fenster kommt oft mitten aus dem Drücken am Ende der Runde
const GUARD_MS := 600

## Die Tafel selbst (für Tests: passt sie ins Bild?)
var panel: PanelContainer
var scene: TurboScene
var title_label: Label
var text_label: Label
var keys_label: Label
var ok_button: Button
var opened_at := 0


## Steht das Fenster für die aktive Firma noch aus? Sobald der Turbo ohne „Alles entsperren“ frei ist, einmal.
static func due() -> bool:
	return Unlocks.turbo_earned() and not bool(Settings.read(SHOWN, false))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.65))
	var list := UiTheme.center_panel(self, WIDTH)
	panel = list.get_parent() as PanelContainer
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	scene = TurboScene.new()
	scene.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(scene)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	title_label = UiTheme.title(Lang.t("Turbo frei!"))
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title_label)
	text_label = UiTheme.label(Lang.t(Skills.get_skill(Skills.TURBO)["text"]), 13, UiTheme.INK)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text_label)
	keys_label = UiTheme.label("", 13, UiTheme.CYAN)
	keys_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(keys_label)
	ok_button = UiTheme.button("")
	ok_button.custom_minimum_size.x = OK_WIDTH
	ok_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok_button.pressed.connect(_answer)
	column.add_child(ok_button)
	# Der Fokus bleibt auf OK: Pfeile und Tab führen nicht zu den Knöpfen des Menüs dahinter
	var here := ok_button.get_path_to(ok_button)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		ok_button.set_focus_neighbor(side, here)
	ok_button.focus_next = here
	ok_button.focus_previous = here
	_label()
	InputPrompts.watch(_label)
	visible = false
	set_process(false)


## Wie man ihn drückt, passend zum Gerät (am Gamepad ohne Tastaturhinweise, Steam Deck), und OK mit seiner Taste.
func _label() -> void:
	if InputPrompts.pad:
		keys_label.text = Lang.t("Drück in der Runde %s oder wähle ihn im Pausenmenü.") % Controls.prompt("turbo")
	elif InputPrompts.touch():
		keys_label.text = Lang.t("Tipp in der Runde auf den Knopf.")
	else:
		keys_label.text = Lang.t("Drück in der Runde %s oder klick auf den Knopf.") % Controls.prompt("turbo")
	ok_button.text = Lang.t("OK") + ("" if InputPrompts.touch() else "  " + InputPrompts.key("Enter", "A"))


## Zeigen und als gezeigt merken; die Szene beginnt von vorn.
func open() -> void:
	Settings.write(SHOWN, true)
	_label()
	visible = true
	opened_at = Time.get_ticks_msec()
	scene.restart()
	set_process(true)
	if is_inside_tree():
		_focus_ok.call_deferred()


## Nach dem Menü (das Spielen fokussiert) OK in den Fokus, solange das Fenster noch offen ist.
func _focus_ok() -> void:
	if visible and ok_button.is_visible_in_tree():
		ok_button.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	closed.emit()


## OK (Knopf, Enter, A, Esc, B): nach der Schutzzeit zu.
func _answer() -> void:
	if visible and Time.get_ticks_msec() - opened_at >= GUARD_MS:
		close()


func _process(delta: float) -> void:
	scene.advance(delta)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		_answer()
