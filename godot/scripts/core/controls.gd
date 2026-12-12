class_name Controls
## Tasten und Gamepad-Knöpfe selbst belegen (Wunsch von chrizz, 0.17.7; Tafel: ControlsPanel unter „Steuerung“ im
## Titelbild und in der Pause). Je Aktion zwei Tasten und ein Knopf. Beim Laufen läuft im Koop an einem Gerät Spieler 1
## mit den ersten und Spieler 2 mit den zweiten Tasten; allein gehen beide, im Menü die ersten und die Pfeile.
##
## Damit man sich nicht aussperrt, bleiben fest: Esc und die Menütaste halten an, am Gamepad läuft man mit Stick und
## Steuerkreuz, Enter, Leertaste, Esc, die Ziffern (Karten, Figurenwahl), Entf (leert beim Belegen) und F11 sind nicht
## belegbar, am Gamepad A und B (Menüs), Steuerkreuz, Menü- und Xbox-Taste. Belegt man eine Taste, die schon eine andere
## Aktion (oder der andere Platz) hat, tauschen die beiden.
##
## Tasten zählen nach ihrer Lage auf der Tastatur (physical_keycode): Auf einer französischen Tastatur ist die
## Voreinstellung ZQSD, angezeigt wird die Beschriftung des Layouts. Gespeichert in den Einstellungen (SETTING, nur was
## von der Voreinstellung abweicht), angewandt am Ende von InputSetup.setup() und nach jeder Änderung.

const SETTING := "tasten"
## Knopf einer belegbaren Aktion, die keinen voreingestellten hat (Musik aus und an seit 0.32: die Ansichtstaste gehört der
## Karte); -1 ist der feste Knopf (FIXED_PAD)
const NO_PAD := -2
## Was sich belegen lässt, in der Reihenfolge der Tafel: Aktion (InputMap), Name, voreingestellte Tasten (0: keine) und
## Knopf (-1: fest, siehe FIXED_PAD; NO_PAD: frei, ohne Voreinstellung)
const ACTIONS := [
	{"id": "move_up", "name": "Laufen hoch", "keys": [KEY_W, KEY_UP], "pad": -1},
	{"id": "move_down", "name": "Laufen runter", "keys": [KEY_S, KEY_DOWN], "pad": -1},
	{"id": "move_left", "name": "Laufen links", "keys": [KEY_A, KEY_LEFT], "pad": -1},
	{"id": "move_right", "name": "Laufen rechts", "keys": [KEY_D, KEY_RIGHT], "pad": -1},
	{"id": "pause", "name": "Anhalten", "keys": [KEY_P, 0], "pad": -1},
	{"id": "reroll", "name": "Neu würfeln", "keys": [KEY_R, 0], "pad": JOY_BUTTON_Y},
	# Turbo (Skills.TURBO): öffnet nur die Warnung (gesperrt den Hinweis), gestartet wird dort; RS drückt man nicht aus
	# Versehen
	{"id": "turbo", "name": "Turbo", "keys": [KEY_T, 0], "pad": JOY_BUTTON_RIGHT_STICK},
	# Kartenansicht (0.32, Game.open_map): hält die Runde an; die Ansichtstaste war bis dahin bei Musik aus und an
	{"id": "map", "name": "Karte", "keys": [KEY_M, 0], "pad": JOY_BUTTON_BACK},
	{"id": "music_next", "name": "Nächstes Stück", "keys": [KEY_N, 0], "pad": JOY_BUTTON_RIGHT_SHOULDER},
	{"id": "music_prev", "name": "Voriges Stück", "keys": [KEY_B, 0], "pad": JOY_BUTTON_LEFT_SHOULDER},
	# Seit 0.32 auf L, am Gamepad ohne Voreinstellung (NO_PAD), aber frei wählbar
	{"id": "music_mute", "name": "Musik aus und an", "keys": [KEY_L, 0], "pad": NO_PAD},
	{"id": "net_stats", "name": "Ping (online, halten)", "keys": [KEY_TAB, 0], "pad": JOY_BUTTON_X},
]
## Was je Aktion fest dazugehört: Taste vor den belegbaren, Knopf statt eines belegbaren (so steht es in der Tafel)
const FIXED_KEYS := {"pause": KEY_ESCAPE}
const FIXED_PAD := {"move_up": "Stick, Steuerkreuz", "move_down": "Stick, Steuerkreuz", "move_left": "Stick, Steuerkreuz",
	"move_right": "Stick, Steuerkreuz", "pause": "Menütaste"}
const RESERVED_KEYS := [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_DELETE, KEY_F11, KEY_META, KEY_0, KEY_1, KEY_2,
	KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
const RESERVED_BUTTONS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_GUIDE, JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
## Laufen: Aktion → Richtung der Aktionen je Spieler (p1_up …) und im Menü (ui_up …), dort bleiben die Pfeile immer
const DIRECTIONS := {"move_up": "up", "move_down": "down", "move_left": "left", "move_right": "right"}
const ARROWS := {"up": KEY_UP, "down": KEY_DOWN, "left": KEY_LEFT, "right": KEY_RIGHT}
## Namen von Tasten ohne Beschriftung (sonst die Beschriftung des Layouts)
const KEY_NAMES := {KEY_UP: "Pfeil hoch", KEY_DOWN: "Pfeil runter", KEY_LEFT: "Pfeil links", KEY_RIGHT: "Pfeil rechts",
	KEY_SPACE: "Leertaste", KEY_ESCAPE: "Esc", KEY_TAB: "Tab", KEY_SHIFT: "Umschalt", KEY_CTRL: "Strg", KEY_ALT: "Alt",
	KEY_BACKSPACE: "Rücktaste", KEY_ENTER: "Enter", KEY_CAPSLOCK: "Feststelltaste", KEY_INSERT: "Einfg", KEY_HOME: "Pos1",
	KEY_END: "Ende", KEY_PAGEUP: "Bild auf", KEY_PAGEDOWN: "Bild ab"}
## Knöpfe wie auf Deck und Xbox (InputPrompts)
const BUTTON_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "LS",
	JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_BACK: "Ansichtstaste", JOY_BUTTON_START: "Menütaste",
	JOY_BUTTON_GUIDE: "Xbox-Taste", JOY_BUTTON_MISC1: "Teilen", JOY_BUTTON_PADDLE1: "Hintertaste 1",
	JOY_BUTTON_PADDLE2: "Hintertaste 2", JOY_BUTTON_PADDLE3: "Hintertaste 3", JOY_BUTTON_PADDLE4: "Hintertaste 4",
	JOY_BUTTON_TOUCHPAD: "Touchpad"}

## Wo Godot die Beschriftung einer Taste im Layout kennt (sonst, etwa im Browser, die Namen der US-Tastatur)
const LAYOUT_SERVERS := ["X11", "Windows", "macOS", "Wayland"]

## Abweichende Belegung: Aktion → [Taste, Taste, Knopf]
static var custom := {}
static var loaded := false


## Belegung anwenden: alle Tasten und Knöpfe der Aktionen neu setzen (Achsen und die Knöpfe der Spieler im Koop bleiben).
static func apply() -> void:
	if not loaded:
		load_saved()
	for spec in ACTIONS:
		var id: String = spec["id"]
		if not InputMap.has_action(id):
			InputMap.add_action(id, 0.25)
		var list: Array = keys(id).duplicate()
		if FIXED_KEYS.has(id):
			list.push_front(FIXED_KEYS[id])
		_set_keys(id, list)
		if not pad_fixed(id):
			_set_button(id, pad(id))
	for id in DIRECTIONS:
		var direction: String = DIRECTIONS[id]
		var both := keys(id)
		_set_keys("p1_" + direction, [both[0]])
		_set_keys("p2_" + direction, [both[1]])
		_set_keys("ui_" + direction, [ARROWS[direction], both[0]])


## Die beiden Tasten einer Aktion (0: keine).
static func keys(action: String) -> Array:
	if custom.has(action):
		return [custom[action][0], custom[action][1]]
	return (entry(action)["keys"] as Array).duplicate()


## Hat die Aktion am Gamepad einen festen Knopf (kein belegbarer, FIXED_PAD)?
static func pad_fixed(action: String) -> bool:
	return int(entry(action)["pad"]) == -1


## Hat die Aktion gerade einen Knopf am Gamepad, fest oder belegt (Musik aus und an hat seit 0.32 erst einen, wenn man ihn
## wählt)?
static func has_pad(action: String) -> bool:
	return pad_fixed(action) or pad(action) >= 0


## Der belegbare Knopf einer Aktion, -1 bei festem Knopf, NO_PAD ohne.
static func pad(action: String) -> int:
	if custom.has(action):
		return int(custom[action][2])
	return int(entry(action)["pad"])


static func can_use_key(key: int) -> bool:
	return key != 0 and not key in RESERVED_KEYS


static func can_use_button(button: int) -> bool:
	return button >= 0 and not button in RESERVED_BUTTONS


## Taste auf einen Platz (0 oder 1) legen, 0 leert ihn. Hatte eine andere Aktion oder der andere Platz die Taste, bekommt
## er die bisherige Taste dieses Platzes (Tausch). Liefert die Aktion, mit der getauscht wurde, sonst "".
static func set_key(action: String, slot: int, key: int) -> String:
	if key != 0 and not can_use_key(key):
		return ""
	var mine := keys(action)
	var old: int = mine[slot]
	var swapped := ""
	if key != 0:
		for spec in ACTIONS:
			var other: String = spec["id"]
			var theirs := mine if other == action else keys(other)
			for k in 2:
				if theirs[k] == key and not (other == action and k == slot):
					theirs[k] = old
					swapped = other
			if other != action and swapped == other:
				_store(other, theirs, pad(other))
	mine[slot] = key
	_store(action, mine, pad(action))
	_save()
	apply()
	return swapped


## Knopf belegen; hatte eine andere Aktion ihn, bekommt sie den bisherigen. Liefert die Aktion, mit der getauscht wurde.
static func set_pad(action: String, button: int) -> String:
	if pad_fixed(action) or not can_use_button(button):
		return ""
	var old := pad(action)
	var swapped := ""
	for spec in ACTIONS:
		var other: String = spec["id"]
		if other != action and pad(other) == button:
			_store(other, keys(other), old)
			swapped = other
	_store(action, keys(action), button)
	_save()
	apply()
	return swapped


## Alles wie geliefert.
static func reset() -> void:
	custom = {}
	loaded = true
	Settings.write(SETTING, {})
	apply()


## Beim nächsten Zugriff neu aus den Einstellungen lesen (Tests).
static func forget() -> void:
	custom = {}
	loaded = false


static func load_saved() -> void:
	loaded = true
	custom = {}
	var saved: Variant = Settings.read(SETTING, {})
	if not saved is Dictionary:
		return
	for spec in ACTIONS:
		var id: String = spec["id"]
		var stored: Variant = (saved as Dictionary).get(id)
		if stored is Array and (stored as Array).size() == 3:
			var first := int(stored[0])
			var second := int(stored[1])
			# Ein gespeicherter „kein Knopf“ gilt auch (Tausch mit einer Aktion ohne Knopf: die Karte gab ihre Ansichtstaste ab)
			var raw := int(stored[2])
			var button := raw if not pad_fixed(id) and (can_use_button(raw) or raw == NO_PAD) else int(spec["pad"])
			custom[id] = [first if can_use_key(first) else 0, second if can_use_key(second) else 0, button]
	_yield_defaults()


## Neue Aktionen (seit dem Turbo: T und RS) bringen Voreinstellungen mit, die jemand schon selbst für eine andere Aktion
## belegt haben kann. Dann gilt die eigene Belegung, eine Taste soll nicht zwei Dinge tun: Die Taste der neuen Aktion
## bleibt leer, ihr Knopf wird wie beim Tausch der frühere der anderen Aktion, sofern ihn keine hat (sonst bleibt auch sie
## ohne Knopf; bis 0.32 blieb er ihr und doppelte sich).
## Nur im Speicher; gespeichert wird erst, was man selbst belegt. Seit 0.32 gilt das auch für die Karte (M, Ansichtstaste),
## deren Voreinstellung vorher Musik aus und an hatte.
static func _yield_defaults() -> void:
	for spec in ACTIONS:
		var id: String = spec["id"]
		if custom.has(id):
			continue
		var mine: Array = (spec["keys"] as Array).duplicate()
		var button := int(spec["pad"])
		for other in custom:
			var theirs: Array = custom[other]
			for slot in 2:
				if int(mine[slot]) != 0 and (int(mine[slot]) == int(theirs[0]) or int(mine[slot]) == int(theirs[1])):
					mine[slot] = 0
			if button >= 0 and int(theirs[2]) == button:
				# Der Knopf gehört der anderen. Die neue bekommt deren früheren, sofern ihn keine hat; sonst keinen (auch
				# wenn die andere von sich aus keinen mehr hat, Musik aus und an seit 0.32): ein Knopf tut nicht zwei Dinge
				var before := int(entry(other)["pad"])
				var taken := ACTIONS.any(func(each: Dictionary) -> bool: return pad(each["id"]) == before)
				button = before if before >= 0 and not taken else NO_PAD
		if mine != (spec["keys"] as Array) or button != int(spec["pad"]):
			custom[id] = [int(mine[0]), int(mine[1]), button]


# ---------------------------------------------------------------------------
# Namen für Tafel und Hinweise

## Name einer Taste: Pfeile und Sondertasten mit Namen, sonst die Beschriftung des Layouts; „—“ für keine.
static func key_name(key: int) -> String:
	if key == 0:
		return "—"
	if KEY_NAMES.has(key):
		return Lang.t(KEY_NAMES[key])
	var label := key
	if DisplayServer.get_name() in LAYOUT_SERVERS:
		var mapped := DisplayServer.keyboard_get_keycode_from_physical(key)
		if mapped != KEY_NONE:
			label = mapped
	return OS.get_keycode_string(label)


static func button_name(button: int) -> String:
	if button < 0:
		return "—"
	return Lang.t(BUTTON_NAMES[button]) if BUTTON_NAMES.has(button) else Lang.t("Knopf %d") % button


## Lauftasten eines Platzes als ein Wort: „WASD“ (auf anderem Layout etwa „ZQSD“), „Pfeiltasten“, sonst hoch, links,
## runter, rechts nacheinander.
static func move_keys(slot: int) -> String:
	var order := ["move_up", "move_left", "move_down", "move_right"]
	var names := PackedStringArray()
	var arrows := true
	for id in order:
		var key: int = keys(id)[slot]
		arrows = arrows and key == ARROWS[DIRECTIONS[id]]
		names.append(key_name(key))
	if arrows:
		return Lang.t("Pfeiltasten")
	var short := true
	for name in names:
		short = short and name.length() == 1
	return "".join(names) if short else "/".join(names)


## Alle Tasten einer Aktion lesbar, die feste zuerst: „P“, „Esc oder P“, „—“.
static func keys_text(action: String) -> String:
	var names := PackedStringArray()
	if FIXED_KEYS.has(action):
		names.append(key_name(FIXED_KEYS[action]))
	for key in keys(action):
		if key != 0:
			names.append(key_name(key))
	return Lang.t(" oder ").join(names) if not names.is_empty() else "—"


## Knopf einer Aktion lesbar (der feste, falls sie keinen belegbaren hat).
static func pad_text(action: String) -> String:
	if pad(action) >= 0:
		return button_name(pad(action))
	return Lang.t(FIXED_PAD.get(action, "—"))


## Hinweis in eckigen Klammern wie InputPrompts.key: mit Gamepad der Knopf, sonst die erste Taste.
static func prompt(action: String) -> String:
	if InputPrompts.pad:
		return "[%s]" % pad_text(action)
	var first: int = FIXED_KEYS.get(action, 0)
	if first == 0:
		for key in keys(action):
			if key != 0:
				first = key
				break
	return "[%s]" % key_name(first)


## Taste für die Beschriftung eines Knopfs im Hud (Turbo, Musik): wie prompt (am Gamepad der Knopf, mit Tastatur und Maus
## die Taste), am Touchgerät nichts (dort tippt man ihn an, InputPrompts.touch), ebenso ohne Belegung.
static func button_hint(action: String) -> String:
	if InputPrompts.touch():
		return ""
	var hint := prompt(action)
	return "" if hint == "[—]" else hint


# ---------------------------------------------------------------------------

static func entry(action: String) -> Dictionary:
	for spec in ACTIONS:
		if spec["id"] == action:
			return spec
	push_error("Controls: unbekannte Aktion " + action)
	return {"keys": [0, 0], "pad": -1}


## Merken, nur wenn es von der Voreinstellung abweicht.
static func _store(action: String, both: Array, button: int) -> void:
	var spec := entry(action)
	if both == (spec["keys"] as Array) and button == int(spec["pad"]):
		custom.erase(action)
	else:
		custom[action] = [int(both[0]), int(both[1]), button]


static func _save() -> void:
	Settings.write(SETTING, custom.duplicate(true))


static func _set_keys(action: String, list: Array) -> void:
	if not InputMap.has_action(action):
		return
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	for key in list:
		if int(key) != 0:
			var event := InputEventKey.new()
			event.physical_keycode = int(key)
			InputMap.action_add_event(action, event)


static func _set_button(action: String, button: int) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton:
			InputMap.action_erase_event(action, event)
	if button < 0:
		return
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1
	InputMap.action_add_event(action, event)
