class_name InputSetup
## Tasten und Gamepad. Laufen mit WASD, Pfeilen, Steuerkreuz oder linkem Stick; Esc oder P hält an.
## Menüs gehen auch mit W und S, bestätigt wird mit Enter, Leertaste oder A, zurück mit Esc oder B. Im Koop an einem Gerät
## läuft Spieler 1 mit WASD und dem ersten Gamepad, Spieler 2 mit den Pfeilen und dem zweiten, Spieler 3
## und 4 mit dem dritten und vierten Gamepad.
## Musik: N weiter, B zurück (Schultertasten jedes Gamepads), L aus und an (am Gamepad ohne Voreinstellung). Karte
## (Game.open_map, seit 0.32): M oder die Ansichtstaste. Neu würfeln: R oder Y (LevelUpPanel). Vollbild: F11 oder
## Alt+Enter. Online-Koop: Tab oder X gedrückt halten zeigt Ping und Verbindung (NetPanel; X ist sonst nirgends belegt). Turbo (öffnet die Warnung, vor dem ersten Feierabend nur den Hinweis,
## wie man ihn freischaltet): T oder der rechte Stick gedrückt (RS). Das ist die Voreinstellung: Laufen, Pause, Neu
## würfeln, Turbo, Musik und Ping lassen sich umbelegen (Controls, angewandt am Ende von setup).

static func setup() -> void:
	# Allein läuft die Figur mit jedem Gamepad (-1), nicht nur mit Gerät 0: Unter Windows und Linux bekommt ein
	# Xbox-Controller oft eine andere Nummer (virtuelles Gamepad von Steam Input, ein anderes Eingabegerät zuerst), dann
	# gingen die Menüs (ui_* hören auf alle), aber die Figur stand (chrizz, 09.12.2026). Im Koop an einem Gerät bleibt je
	# Spieler sein Gamepad (p1_ bis p4_).
	_add("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0, -1)
	_add("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0, -1)
	_add("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0, -1)
	_add("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0, -1)
	# Pause an jedem Gamepad (im Koop an einem Gerät darf jeder anhalten)
	_add("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START], -1, 0.0, -1)
	# -1: jedes Gerät (InputMap.ALL_DEVICES)
	_add("music_next", [KEY_N], [JOY_BUTTON_RIGHT_SHOULDER], -1, 0.0, -1)
	_add("music_prev", [KEY_B], [JOY_BUTTON_LEFT_SHOULDER], -1, 0.0, -1)
	_add("music_mute", [KEY_L], [], -1, 0.0, -1)
	# Kartenansicht: M oder die Ansichtstaste (Back, Select) an jedem Gamepad
	_add("map", [KEY_M], [JOY_BUTTON_BACK], -1, 0.0, -1)
	_add("net_stats", [KEY_TAB], [JOY_BUTTON_X], -1, 0.0, -1)
	_add("reroll", [KEY_R], [JOY_BUTTON_Y], -1, 0.0, -1)
	_add("turbo", [KEY_T], [JOY_BUTTON_RIGHT_STICK], -1, 0.0, -1)
	# Vollbild: F11 oder Alt+Enter
	if not InputMap.has_action("fullscreen"):
		_add("fullscreen", [KEY_F11], [], -1, 0.0)
		var alt_enter := InputEventKey.new()
		alt_enter.physical_keycode = KEY_ENTER
		alt_enter.alt_pressed = true
		InputMap.action_add_event("fullscreen", alt_enter)
	# Spieler 3 und 4 an einem Gerät nur mit dem dritten und vierten Gamepad
	for spec in [["p1_", [KEY_A, KEY_D, KEY_W, KEY_S], 0], ["p2_", [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN], 1],
			["p3_", [0, 0, 0, 0], 2], ["p4_", [0, 0, 0, 0], 3]]:
		var keys: Array = spec[1]
		_add(spec[0] + "left", [keys[0]], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0, spec[2])
		_add(spec[0] + "right", [keys[1]], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0, spec[2])
		_add(spec[0] + "up", [keys[2]], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0, spec[2])
		_add(spec[0] + "down", [keys[3]], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0, spec[2])
	_extend("ui_up", [KEY_W])
	_extend("ui_down", [KEY_S])
	_extend("ui_left", [KEY_A])
	_extend("ui_right", [KEY_D])
	# Godot belegt Bestätigen und Zurück nur mit Tasten: A bestätigt, B geht zurück, an jedem Gamepad
	_pad_button("ui_accept", JOY_BUTTON_A)
	_pad_button("ui_cancel", JOY_BUTTON_B)
	# Eigene Belegung (Einstellungen) über die Voreinstellung
	Controls.apply()


static func _add(action: String, keys: Array, buttons: Array, axis: int, axis_value: float, device: int = 0) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.25)
	_extend(action, keys)
	for button in buttons:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.device = device
		InputMap.action_add_event(action, event)
	if axis >= 0:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = axis_value
		motion.device = device
		InputMap.action_add_event(action, motion)


static func _pad_button(action: String, button: int) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	InputMap.action_add_event(action, event)


static func _extend(action: String, keys: Array) -> void:
	for key in keys:
		if key == 0:
			continue
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
