class_name KeyboardLift
extends Node
## Bildschirmtastatur (iPhone, iPad, seit 0.33.1): Solange ein Textfeld den Fokus hat und die Tastatur des Geräts steht,
## rückt seine Tafel über sie (Fund von chrizz auf dem iPad, 28.11.2026: beim Namen der Firma lagen Feld und Knöpfe unter
## der Tastatur). Hängt als Kind am Feld (watch) und verschiebt die Hülle der Tafel, den nächsten CenterContainer über dem
## Feld (TitleScreen._centered, UiTheme.center_panel): unten um die Tastatur gekürzt, die Tafel steht mittig im Rest. Ist
## sie dafür zu hoch, steht ihr unteres Ende knapp über der Tastatur (Knöpfe unter dem Feld bleiben sichtbar), aber nie so
## hoch, dass das Feld selbst oben hinausragt. Ohne Tastatur (PC, Gamepad, Tastatur am iPad) tut es nichts.

const GAP := 6.0
## In Tests: Höhe der Tastatur in Spielpixeln (sonst -1, dann DisplayServer.virtual_keyboard_get_height in Bildschirmpixeln)
static var simulated := -1.0

var field: Control
var _lift := 0.0
var _holder: Control


## Hängt den Helfer an ein Textfeld.
static func watch(target: Control) -> KeyboardLift:
	var lift := KeyboardLift.new()
	lift.field = target
	target.add_child(lift)
	return lift


func _process(_delta: float) -> void:
	var height := _wanted()
	if height <= 0.0:
		_release()
		return
	if _holder == null:
		_holder = _find_holder()
	if _holder == null or _holder.get_child_count() == 0:
		return
	# Jedes Bild nachgeführt (Befund von Codex: Tafel und Feld können sich bei gleicher Tastatur verschieben, etwa durch
	# Rollen am Rundenende); geschrieben wird nur, was sich ändert
	var panel := _holder.get_child(0) as Control
	var field_top := field.get_global_rect().position.y - panel.get_global_rect().position.y
	var offsets := offsets_for(field.get_viewport_rect().size.y, height, panel.get_combined_minimum_size().y, field_top)
	if absf(_holder.offset_top - offsets.x) > 0.5 or absf(_holder.offset_bottom - offsets.y) > 0.5:
		_holder.offset_top = offsets.x
		_holder.offset_bottom = offsets.y


## Wie hoch zu heben ist: mit Fokus im Feld so hoch wie die Tastatur. Wandert der Fokus auf einen Knopf derselben Tafel
## (Antippen von „Los geht's“: der Knopf nimmt den Fokus schon beim Drücken), bleibt die Tafel, wo sie ist, bis sie
## verschwindet oder der Fokus sie verlässt; sonst spränge der Knopf unter dem Finger weg (Befund von Codex).
func _wanted() -> float:
	if not field.is_visible_in_tree():
		return 0.0
	if field.has_focus():
		_lift = keyboard_height()
		return _lift
	if _lift > 0.0 and _holder != null:
		var owner := field.get_viewport().gui_get_focus_owner()
		if owner != null and _holder.is_ancestor_of(owner):
			return _lift
	return 0.0


func _release() -> void:
	_lift = 0.0
	if _holder != null:
		_holder.offset_top = 0.0
		_holder.offset_bottom = 0.0
		_holder = null


## Höhe der Bildschirmtastatur in Spielpixeln, 0 ohne.
func keyboard_height() -> float:
	if simulated >= 0.0:
		return simulated
	# Ohne Bildschirmtastatur (PC, Browser am Rechner, headless) gäbe die Abfrage jedes Bild einen Fehler
	if not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var pixels := DisplayServer.virtual_keyboard_get_height()
	if pixels <= 0:
		return 0.0
	return float(pixels) * field.get_viewport_rect().size.y / float(maxi(DisplayServer.window_get_size().y, 1))


func _find_holder() -> Control:
	var node := field.get_parent()
	while node != null:
		if node is CenterContainer:
			return node as Control
		node = node.get_parent()
	return null


## Ränder der Hülle: x oben, y unten. Passt die Tafel über die Tastatur, mittig darüber; sonst ihr unteres Ende GAP über
## der Tastatur, höchstens so weit hinauf, dass das Feld (field_top unter ihrem oberen Rand) GAP unter dem Bildrand steht.
static func offsets_for(view_height: float, keyboard: float, panel_height: float, field_top: float) -> Vector2:
	if keyboard <= 0.0:
		return Vector2.ZERO
	var bottom := view_height - keyboard
	if panel_height <= bottom - 2.0 * GAP:
		return Vector2(0.0, -keyboard)
	var panel_top := maxf(bottom - GAP - panel_height, GAP - field_top)
	# Mittig zwischen oben (Rand x) und unten: panel_top = (x + bottom - panel_height) / 2
	return Vector2(minf(0.0, 2.0 * panel_top - bottom + panel_height), -keyboard)
