class_name VerdictRow
extends FoldRow
## Urteil über die Runde im Fenster am Ende (Wunsch von chrizz, 22.10.2026, docs/ideen.md „Runde bewerten“): drei
## Knöpfe zu leicht, ausgewogen, zu schwer, nach jeder Runde, freiwillig. Davor die Frage, nach der Wahl an ihrer Stelle
## „Danke!“; die Wahl steht in Gold (wie der gewählte Effort in der Ortswahl) und lässt sich ändern, bis das Fenster
## verlassen wird. Erst dann geht sie in die Rundenstatistik (EndPanel._send_verdict, RunLog.judge). Am Ende der
## Überstunden fragt sie nach den Überstunden, die ein eigenes Urteil bekommen. Als FoldRow lässt die Reihe auf dem
## iPhone Duo die Falte frei.
##
## Fokus ohne Vorauswahl (chrizz: „die Knöpfe zuerst im Fokus“, aber nichts vorgewählt, sonst stimmt „ausgewogen“, wer
## Enter oder A durchdrückt): Beim Öffnen hat die Zeile als Ganzes den Fokus, mit goldenem Rahmen um die drei Knöpfe und
## dem Hinweis „← → wählen“ (am Gamepad mit Steuerkreuz, am Touch ohne). Links oder rechts (Tasten, Steuerkreuz, Stick)
## gehen auf den Knopf dieser Seite, erst dort zählt Enter oder A als Urteil; Enter oder A auf der Zeile gibt keins ab
## und geht weiter zu Nochmal (skipped). Maus und Touch wählen direkt.

## Gewählt, mit dem Wert für die Rundenstatistik
signal picked(value: String)
## Enter oder A auf der Zeile ohne gewählten Knopf: kein Urteil, weiter
signal skipped

## Werte für die Rundenstatistik (RunLog.VERDICTS) in der Reihenfolge der Knöpfe
const VALUES := ["leicht", "passt", "schwer"]

var prompt: Label
## Unter der Frage, solange die Zeile den Fokus hat: wie man wählt
var hint: Label
var prompt_box: VBoxContainer
var buttons: Array[Button] = []
## „leicht“, „passt“, „schwer“, leer ohne Wahl
var choice := ""
## Fragt nach den Überstunden statt nach dem Arbeitstag
var overtime := false
## Am Touch gespielt: kein Hinweis auf Pfeile
var touch := false
## Ob ein Druck schon zählt (EndPanel: Schutzzeit nach dem Öffnen, sonst wählt, wer noch spielte, aus Versehen)
var guard := Callable()


func _init() -> void:
	super()
	add_theme_constant_override("separation", 8)
	# Die Zeile selbst nimmt den Fokus (Tasten, Gamepad), aber keine Klicks: die gehen an die Knöpfe
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_box = VBoxContainer.new()
	prompt_box.add_theme_constant_override("separation", 0)
	prompt_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prompt_box)
	prompt = UiTheme.label("", 13, UiTheme.MUTED)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	prompt_box.add_child(prompt)
	hint = UiTheme.label("", 13, UiTheme.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_font_override("font", Art.small())
	hint.add_theme_font_size_override("font_size", Art.small_size())
	hint.visible = false
	prompt_box.add_child(hint)
	for value in VALUES:
		var button := UiTheme.button(label_for(value))
		button.pressed.connect(_pick.bind(value))
		buttons.append(button)
		add_child(button)


func _ready() -> void:
	super()
	InputPrompts.watch(_mark)


## Aufschrift des Knopfs zu einem Wert
static func label_for(value: String) -> String:
	match value:
		"leicht":
			return Lang.t("zu leicht")
		"schwer":
			return Lang.t("zu schwer")
	return Lang.t("ausgewogen")


## Hinweis unter der Frage: am Gamepad mit Steuerkreuz
static func hint_text() -> String:
	return Lang.t("Steuerkreuz ← → wählen") if InputPrompts.pad else Lang.t("← → wählen")


## Neues Fenster: keine Wahl, die Frage zum Arbeitstag oder zu den Überstunden.
func reset(for_overtime: bool) -> void:
	overtime = for_overtime
	choice = ""
	_show()


## Auf welchen Knopf ein Druck auf der Zeile geht: links auf „zu leicht“, rechts auf „zu schwer“, sonst keiner.
func steer(event: InputEvent) -> Button:
	if event.is_action_pressed("ui_left"):
		return buttons[0]
	if event.is_action_pressed("ui_right"):
		return buttons[buttons.size() - 1]
	return null


func _gui_input(event: InputEvent) -> void:
	var target := steer(event)
	if target != null:
		accept_event()
		if is_inside_tree():
			target.grab_focus()
	elif event.is_action_pressed("ui_accept"):
		# Kein Urteil ohne gewählten Knopf; in der Schutzzeit zählt der Druck gar nicht
		accept_event()
		if not guard.is_valid() or bool(guard.call()):
			skipped.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_ENTER or what == NOTIFICATION_FOCUS_EXIT:
		_mark()


## Rahmen und Hinweis, solange die Zeile selbst den Fokus hat.
func _mark() -> void:
	hint.text = hint_text()
	hint.visible = has_focus() and not touch
	queue_redraw()


func _draw() -> void:
	if not has_focus():
		return
	# Gold wie der Fokus eines Knopfs, zwei Pixel breit, um alle drei
	var area := buttons[0].get_rect().merge(buttons[buttons.size() - 1].get_rect()).grow(3.0)
	UiTheme.outline(self, area, UiTheme.GOLD)
	UiTheme.outline(self, area.grow(1.0), UiTheme.GOLD)


func _pick(value: String) -> void:
	if guard.is_valid() and not bool(guard.call()):
		return
	Sfx.play("select")
	choice = value
	_show()
	picked.emit(value)


## Frage oder Dank (gleich breit wie der längste davon und der Hinweis, sonst rückten die Knöpfe), die Wahl in Gold.
func _show() -> void:
	var ask := Lang.t("Wie waren die Überstunden?") if overtime else Lang.t("Wie war der Arbeitstag?")
	var thanks := Lang.t("Danke!")
	var font := prompt.get_theme_font("font")
	var font_size := prompt.get_theme_font_size("font_size")
	var small := hint.get_theme_font("font")
	var small_size := hint.get_theme_font_size("font_size")
	var width := 0.0
	for text in [ask, thanks]:
		width = maxf(width, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	for text in [Lang.t("← → wählen"), Lang.t("Steuerkreuz ← → wählen")]:
		width = maxf(width, small.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small_size).x)
	prompt_box.custom_minimum_size.x = ceilf(width)
	prompt.text = thanks if choice != "" else ask
	prompt.add_theme_color_override("font_color", UiTheme.GREEN if choice != "" else UiTheme.MUTED)
	for k in buttons.size():
		var button := buttons[k]
		if VALUES[k] == choice:
			button.add_theme_color_override("font_color", UiTheme.GOLD)
			button.add_theme_color_override("font_hover_color", UiTheme.GOLD)
		else:
			button.remove_theme_color_override("font_color")
			button.remove_theme_color_override("font_hover_color")
	_mark()
