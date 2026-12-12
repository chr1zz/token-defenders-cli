class_name TurboPanel
extends Control
## Warnung vor dem Turbo (Game.ask_turbo, Skills.TURBO): Was passiert, dass es sich nicht zurücknehmen lässt und
## was weiter zählt; darunter Abbrechen und Starten. Abbrechen hat den Fokus: Ein schneller Druck auf Enter, Leertaste
## oder A bricht nur ab, starten muss man bewusst wählen. Die ersten Augenblicke nach dem Öffnen zählt kein Knopf (wie
## beim Aufstieg), und wer beim Öffnen noch lenkt (Stick, gehaltene Pfeiltaste), schiebt den Fokus nicht auf Starten:
## Stick und Tastenwiederholung wählen hier nie, in der Schutzzeit auch keine Richtung. Esc, B, P und die Menütaste brechen
## ab. Die Runde steht derweil (State.PAUSED); wohin es danach geht (Spiel oder Pausenmenü), entscheidet
## Game.answer_turbo. Links läuft dieselbe Szene wie in „Turbo frei!“ (TurboScene, Wunsch von chrizz 03.12.2026: „wer
## den turbo button drückt soll in dem popup auch die coole animation sehen“), still und nur, solange die Tafel zu sehen
## ist; rechts Titel, Text und Knöpfe. Mit Faltzone (iPhone Duo halb geöffnet) ohne Szene, schmal in einer Hälfte.
## Dazu, was Hud und Pausenmenü gemeinsam brauchen: den Knopf wie vorn am Gehäuse alter PCs („TURBO“ mit Leuchte, dress)
## und den Hinweis, wenn er noch gesperrt ist (locked_hint).

signal answered(yes: bool)

## Schutzzeit nach dem Öffnen wie beim Aufstieg (LevelUpPanel): mit Maus und Tasten kurz, mit dem Finger länger
const GUARD_MS := 250
const GUARD_TOUCH_MS := 400
const WIDTH := 520.0
## Mit Faltzone: so schmal wie vorher, damit SideCenter die Tafel in eine Hälfte rückt (dort ohne Szene)
const NARROW_WIDTH := 400.0
const BUTTON := 140.0
## Richtungen, mit denen Godot den Fokus wandern lässt
const DIRECTIONS := ["ui_left", "ui_right", "ui_up", "ui_down"]
## Wie der Knopf aussieht: gesperrt (vor dem ersten Feierabend, grau mit dunkler Leuchte), bereit (normal, Leuchte aus),
## an (Leuchte brennt grün, goldener Rahmen; der Knopf zeigt es nur noch an)
enum Look { LOCKED, READY, ON }
## Leuchte je Look: 6 × 6 mit dunklem Rand, an mit hellem Glanzpunkt
const LED_SIZE := 6
const LED_COLORS := [Color("#2a3042"), Color("#24402d"), Color("#6fe08a")]
const LED_SHINE := Color("#d8ffe0")
## Gesperrt: dunkler als ein normaler Knopf, Schrift grau wie bei abgeschalteten (UiTheme), beim Zeigen etwas heller
const LOCKED_FILL := Color("#161927")
const LOCKED_EDGE := Color("#2a3148")
const LOCKED_INK := Color("#5d6680")
const LOCKED_HOVER := Color("#7d88a6")
const ON_FILL := Color("#2a2410")

## Die Tafel selbst und ihre Mitte (für Tests: passt sie ins Bild?)
var panel: PanelContainer
var center: SideCenter
var scene: TurboScene
var title_label: Label
var text_label: Label
var note_label: Label
var cancel_button: Button
var start_button: Button
var opened_at := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.65))
	var list := UiTheme.center_panel(self, WIDTH)
	panel = list.get_parent() as PanelContainer
	center = panel.get_parent() as SideCenter
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	list.add_child(row)
	scene = TurboScene.new()
	scene.quiet = true
	scene.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(scene)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	title_label = UiTheme.title(Lang.t("Turbo drücken?"))
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(title_label)
	text_label = UiTheme.label("", 13, UiTheme.INK)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text_label)
	note_label = UiTheme.label(Lang.t("Zeiten, Erfolge und Bestenliste zählen weiter in Bürozeit."), 13, UiTheme.MUTED)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	cancel_button = UiTheme.button("")
	cancel_button.custom_minimum_size.x = BUTTON
	cancel_button.pressed.connect(_answer.bind(false))
	buttons.add_child(cancel_button)
	# Ohne eigene Farbe: Gold zeigt den Fokus, und der liegt auf Abbrechen
	start_button = UiTheme.button(Lang.t("Turbo drücken"))
	start_button.custom_minimum_size.x = BUTTON
	start_button.pressed.connect(_answer.bind(true))
	buttons.add_child(start_button)
	_label_cancel()
	InputPrompts.watch(_label_cancel)
	ScreenRegions.watch(self, _fit_fold)
	visible = false
	set_process(false)


## Mit Faltzone schmal und ohne Szene (SideCenter rückt die Tafel dann in eine Hälfte), sonst breit mit Szene.
func _fit_fold() -> void:
	var folded := ScreenRegions.fold_in(self).has_area()
	scene.visible = not folded
	center.width = NARROW_WIDTH if folded else WIDTH
	center._fit()


## Abbrechen mit Esc oder, am Gamepad, B.
func _label_cancel() -> void:
	cancel_button.text = Lang.t("Abbrechen") + "  " + InputPrompts.key("Esc", "B")


## Öffnen: Text mit dem Tempo, Fokus auf Abbrechen, die Szene von vorn.
func open() -> void:
	var pace := Fmt.num(Game.TURBO_PACE)
	text_label.text = Lang.t("Ab jetzt läuft diese Runde %s-mal so schnell, bis sie endet, auch in den Überstunden.") % pace \
		+ "\n" + Lang.t("Anders als am alten PC springt er nicht wieder heraus. Die nächste Runde beginnt wieder im normalen Tempo.")
	visible = true
	opened_at = Time.get_ticks_msec()
	scene.restart()
	set_process(true)
	if is_inside_tree():
		cancel_button.call_deferred("grab_focus")


## Die Szene läuft nur, solange die Tafel zu sehen ist (Hud.hide_panels und Game.answer_turbo blenden sie nur aus).
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		set_process(false)
		return
	scene.advance(delta)


func _guard() -> int:
	return GUARD_TOUCH_MS if DisplayServer.is_touchscreen_available() else GUARD_MS


## Ein Knopf: nach der Schutzzeit die Antwort.
func _answer(yes: bool) -> void:
	if not visible or Time.get_ticks_msec() - opened_at < _guard():
		return
	answered.emit(yes)


## Esc, B, P und die Menütaste brechen ab, bevor das Spiel sie als Pause nimmt (aus dem Pausenmenü geht es so dorthin
## zurück, nicht gleich ins Spiel). Abbrechen braucht keine Schutzzeit.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		if is_inside_tree():
			get_viewport().set_input_as_handled()
		answered.emit(false)
	elif steering(event, Time.get_ticks_msec() - opened_at < _guard()) and is_inside_tree():
		get_viewport().set_input_as_handled()


## Lenkt dieses Ereignis nur weiter, statt bewusst zu wählen? Stick (Achse), Tastenwiederholung und, in der Schutzzeit
## (early), jede Richtung.
static func steering(event: InputEvent, early: bool) -> bool:
	if not DIRECTIONS.any(func(action: String) -> bool: return event.is_action(action)):
		return false
	return early or event is InputEventJoypadMotion or (event is InputEventKey and event.is_echo())


# ---------------------------------------------------------------------------
# Der Knopf wie vorn am Gehäuse alter PCs (Hud neben der Minimap, Pausenmenü)

## Stile und Farben, die dress setzt und vorher wieder entfernt
const STYLES := ["normal", "hover", "pressed", "disabled"]
const FONT_COLORS := ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color",
	"font_disabled_color"]

static var _leds: Array[ImageTexture] = []
## Stile je Look, einmal gebaut ({Look: {Stil: StyleBoxFlat}})
static var _styles := {}


## Wie der Knopf für diese Runde aussieht.
static func look_of(game: Game) -> Look:
	if game.turbo_active():
		return Look.ON
	return Look.READY if game.turbo_ready else Look.LOCKED


## Knopf als Turbo-Knopf: „TURBO“ (dahinter, wenn gegeben, die Taste) mit der Leuchte links davon. Gesperrt bleibt er
## drückbar (dann kommt der Hinweis, locked_hint) und behält den Fokusrahmen; an ist er abgeschaltet (disabled), die
## Leuchte brennt trotzdem voll. Bei einem Wechsel aufrufen (Hud beim Schließen von Fenstern, Pausenmenü beim Öffnen).
static func dress(button: Button, look: Look, prompt: String = "") -> void:
	button.text = Lang.t("Turbo").to_upper() + (" " + prompt if prompt != "" else "")
	button.icon = led(look)
	button.add_theme_constant_override("h_separation", 4)
	button.add_theme_color_override("icon_disabled_color", Color.WHITE)
	button.disabled = look == Look.ON
	for state: String in STYLES:
		button.remove_theme_stylebox_override(state)
	for color: String in FONT_COLORS:
		button.remove_theme_color_override(color)
	var styles: Dictionary = _styles_of(look)
	for state: String in styles:
		button.add_theme_stylebox_override(state, styles[state])
	if look == Look.LOCKED:
		for color: String in FONT_COLORS:
			button.add_theme_color_override(color, LOCKED_INK if color == "font_color" else LOCKED_HOVER)
	elif look == Look.ON:
		button.add_theme_color_override("font_disabled_color", UiTheme.GOLD)


## Eigene Stile je Look (bereit: keine, das Theme gilt).
static func _styles_of(look: Look) -> Dictionary:
	if _styles.is_empty():
		_styles[Look.LOCKED] = {"normal": UiTheme.box(LOCKED_FILL, LOCKED_EDGE, 2, 6),
			"hover": UiTheme.box(LOCKED_FILL, UiTheme.EDGE, 2, 6), "pressed": UiTheme.box(UiTheme.SHADOW, UiTheme.EDGE, 2, 6)}
		_styles[Look.READY] = {}
		_styles[Look.ON] = {"disabled": UiTheme.box(ON_FILL, UiTheme.GOLD, 2, 6)}
	return _styles[look]


## Die Leuchte je Look (einmal gebaut).
static func led(look: Look) -> ImageTexture:
	if _leds.is_empty():
		for color: Color in LED_COLORS:
			var image := Image.create_empty(LED_SIZE, LED_SIZE, false, Image.FORMAT_RGBA8)
			image.fill(UiTheme.SHADOW)
			image.fill_rect(Rect2i(1, 1, LED_SIZE - 2, LED_SIZE - 2), color)
			if color == LED_COLORS[Look.ON]:
				image.set_pixel(2, 2, LED_SHINE)
			_leds.append(ImageTexture.create_from_image(image))
	return _leds[look]


## Was ein Druck auf den grauen Knopf sagt (Turbo noch nicht frei, Unlocks.turbo_open): wann er frei wird.
static func locked_hint() -> String:
	return Lang.t("Turbo: frei nach dem ersten Feierabend (bis 17 Uhr durchhalten).")


## Taste für die Beschriftung des Knopfs im Hud (Hud._mark_turbo): am Gamepad der Knopf, mit Tastatur und Maus die
## Taste (voreingestellt T, Controls.prompt), am Touchgerät nichts (dort tippt man ihn an, InputPrompts.touch), ebenso
## ohne belegte Taste (Controls.button_hint, wie an den Musik-Knöpfen).
static func key_label() -> String:
	return Controls.button_hint("turbo")
