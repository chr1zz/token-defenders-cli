class_name InputPrompts
extends Node
## Hinweise passend zum Gerät, mit dem zuletzt gespielt wurde: Tasten oder Knöpfe des Gamepads. Mit
## Gamepad (und auf dem Steam Deck von Anfang an) heißen die Knöpfe wie auf Deck und Xbox: A, B, X, Y,
## LB, RB, Ansichts- und Menütaste. Valve verlangt für „Steam Deck Verified“, dass dann keine
## Tastaturhinweise zu sehen sind. Ziffern auf Karten tragen die Gruppe GROUP und verschwinden mit
## Gamepad, der Mauszeiger auch.

signal changed

const GROUP := "tastenhinweis"

static var main: InputPrompts
static var pad := false
## Für Tests: so tun, als liefe das Spiel auf einem Touchgerät (touch)
static var simulated_touch := false


func _ready() -> void:
	main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	if SteamBridge.on_deck():
		set_pad(true)


func _input(event: InputEvent) -> void:
	set_pad(uses_pad(event, pad))


## Gamepad oder nicht nach diesem Ereignis: Knöpfe und deutliche Stickbewegung heißen Gamepad, Tasten,
## Klicks, deutliche Mausbewegung und Berührung heißen nicht; alles andere lässt es, wie es war.
static func uses_pad(event: InputEvent, before: bool) -> bool:
	if event is InputEventJoypadButton:
		return true if event.pressed else before
	if event is InputEventJoypadMotion:
		return true if absf(event.axis_value) > 0.5 else before
	if event is InputEventKey or event is InputEventMouseButton:
		return false if event.pressed else before
	if event is InputEventMouseMotion:
		return false if event.relative.length() > 6.0 else before
	if event is InputEventScreenTouch:
		return false
	return before


func set_pad(value: bool) -> void:
	if value == pad:
		return
	pad = value
	if OS.has_feature("pc") or OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if pad else Input.MOUSE_MODE_VISIBLE
	get_tree().call_group(GROUP, "set_visible", not pad)
	changed.emit()


## Hinweis in eckigen Klammern: die Taste oder, mit Gamepad, der Knopf (übersetzt, wo nötig).
static func key(keyboard: String, button: String) -> String:
	return "[%s]" % (Lang.t(button) if pad else keyboard)


## Am Touchgerät ohne Gamepad, wo es keine Taste zu nennen gibt (Turbo-Knopf im Hud, Fenster „Turbo frei!“)? Wie bei der
## Größe der Touch-Knöpfe (ScreenFit.touch_scale): iPhone und iPad oder im Browser ein grober Zeiger (Finger statt
## Maus); ein Laptop mit Touchscreen, auf dem die Maus der Zeiger ist, zählt nicht.
static func touch() -> bool:
	return not pad and (simulated_touch or OS.has_feature("mobile") or ScreenFit.coarse_pointer())


## Ziffer auf einer Karte (Kurzwahl mit der Tastatur): mit Gamepad ausgeblendet.
static func digit(label: Label) -> Label:
	label.add_to_group(GROUP)
	label.visible = not pad
	return label


## Bei jedem Wechsel callback aufrufen (eine Methode, damit die Verbindung mit ihrem Knoten verschwindet).
static func watch(callback: Callable) -> void:
	if main != null:
		main.changed.connect(callback)
