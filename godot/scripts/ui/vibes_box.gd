class_name VibesBox
extends VBoxContainer
## Musik-Player für Pause und Titelbild: laufendes Stück, zurück und weiter, Art der Wiedergabe, lange Fassungen an
## oder aus (Knopf „Lang“, an mit goldenem Rahmen), Lautstärke von Musik und Effekten. Folgt Sfx, auch wenn dort per Taste etwas geändert wird. Ist nur ein Stück
## offen (Unlocks.VIBES), sagt der Titel nach « oder » kurz, wo es mehr gibt (Sfx.skip_blocked).

## Ein Knopf oder Regler des Players hat den Fokus bekommen (die Vibes im Titelbild stellen dann ihren Hinweis zurück)
signal focused

## So lange steht der Hinweis im Titel (Sekunden)
const BLOCKED_TIME := 2.0

var title: Label
var mode_button: Button
## Lange Fassungen (Sfx.set_long_versions): kurz, damit die Zeile auch in den schmalen Vibes des Titelbilds passt
var long_button: Button
var long_on_style: StyleBoxFlat
var next_button: Button
var sliders := {}
var values := {}
## Zählt die Hinweise mit, damit nur der letzte den Titel zurückstellt
var blocked := 0


func _ready() -> void:
	add_theme_constant_override("separation", 5)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	add_child(head)
	head.add_child(UiTheme.icon_rect("note", 16))
	title = UiTheme.label("", 13, UiTheme.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	# Was nicht passt (lange Namen, Hinweise in anderen Sprachen), endet mit … statt mitten im Wort
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	var back := UiTheme.button("«")
	back.custom_minimum_size = Vector2(30, 26)
	back.pressed.connect(func() -> void: Sfx.skip(-1))
	row.add_child(back)
	next_button = UiTheme.button("»")
	next_button.custom_minimum_size = Vector2(30, 26)
	next_button.pressed.connect(func() -> void: Sfx.skip(1))
	row.add_child(next_button)
	mode_button = UiTheme.button("")
	mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_button.pressed.connect(func() -> void: Sfx.cycle_mode())
	row.add_child(mode_button)
	long_on_style = UiTheme.box(Color("#2c3558"), UiTheme.GOLD, 2, 6)
	long_button = UiTheme.button(Lang.t("Lang"))
	long_button.tooltip_text = Lang.t("Lange Fassungen: die Stücke in voller Länge mit Intro und Schluss, wie auf dem Soundtrack.")
	long_button.pressed.connect(func() -> void: Sfx.set_long_versions(not Sfx.long_versions()))
	row.add_child(long_button)
	for bus in [Sfx.MUSIC_BUS, Sfx.EFFECTS_BUS]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		add_child(line)
		var name := UiTheme.label(Lang.t(bus), 13, UiTheme.MUTED)
		name.custom_minimum_size = Vector2(52, 0)
		line.add_child(name)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(80, 18)
		# Beim Ziehen nur hören, gemerkt wird beim Loslassen (sonst schriebe jeder Zwischenwert die Einstellungen);
		# mit Tasten und Gamepad gleich
		slider.drag_started.connect(func() -> void: slider.set_meta("ziehen", true))
		slider.drag_ended.connect(func(_changed: bool) -> void:
			slider.set_meta("ziehen", false)
			Sfx.set_volume(bus, slider.value))
		slider.value_changed.connect(func(value: float) -> void: Sfx.set_volume(bus, value, not slider.get_meta("ziehen", false)))
		line.add_child(slider)
		var value := UiTheme.label("", 13, UiTheme.INK)
		value.custom_minimum_size = Vector2(38, 0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(value)
		sliders[bus] = slider
		values[bus] = value
	for control: Control in [back, next_button, mode_button, long_button] + sliders.values():
		control.focus_entered.connect(func() -> void: focused.emit())
	if Sfx.main != null:
		Sfx.main.track_changed.connect(refresh)
		Sfx.main.settings_changed.connect(refresh)
		Sfx.main.skip_blocked.connect(_on_skip_blocked)
	refresh()


## Weiterschalten ging nicht, weil erst ein Stück offen ist: kurz „Mehr Vibes mit Erfolgen“, dann wieder das Stück.
## Der Zeitgeber läuft auch in der Pause.
func _on_skip_blocked() -> void:
	blocked += 1
	title.text = Lang.t("Mehr Vibes mit Erfolgen")
	title.add_theme_color_override("font_color", UiTheme.MUTED)
	if is_inside_tree():
		get_tree().create_timer(BLOCKED_TIME, true).timeout.connect(_end_blocked.bind(blocked))


func _end_blocked(number: int) -> void:
	if number != blocked:
		return
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	refresh()


func refresh() -> void:
	title.text = Sfx.track_title()
	mode_button.text = Sfx.mode_label()
	var long := Sfx.long_versions()
	for state in ["normal", "hover", "pressed"]:
		if long:
			long_button.add_theme_stylebox_override(state, long_on_style)
		else:
			long_button.remove_theme_stylebox_override(state)
	if long:
		long_button.add_theme_color_override("font_color", UiTheme.GOLD)
		long_button.add_theme_color_override("font_focus_color", UiTheme.GOLD)
	else:
		long_button.remove_theme_color_override("font_color")
		long_button.remove_theme_color_override("font_focus_color")
	for bus in sliders:
		var level := Sfx.volume(bus)
		(sliders[bus] as HSlider).set_value_no_signal(level)
		(values[bus] as Label).text = Lang.t("aus") if level <= 0.0 else "%d%s%%" % [roundi(level * 100.0), "" if Lang.point_numbers() else " "]
