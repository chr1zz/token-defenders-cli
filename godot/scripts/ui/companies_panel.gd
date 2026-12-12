class_name CompaniesPanel
extends PanelContainer
## Firmen im Titelbild (seit 0.28, docs/konzept-firmen.md): drei Plätze mit Name, Runden, Feierabenden und Erfolgen; je
## Platz Wechseln oder Gründen und Bearbeiten (umbenennen, löschen mit Rückfrage am selben Knopf). Dazu die Namenstafel:
## beim ersten Start „Wie heißt deine Firma?“, sonst zum Gründen und Bearbeiten; höchstens Companies.NAME_MAX Zeichen.
## „Vorschlag“ würfelt einen Namen. Mit Gamepad tippt man den Namen auf der eigenen Bildschirmtastatur (PadKeyboard, seit
## der Ablehnung durch Valve am 02.12.2026; vorher Steams schwebende Tastatur, die am Desktop oft fehlte oder das Spiel
## einfror): Sie öffnet sich mit A auf dem Feld und beim Gründen gleich von selbst, Fertig führt auf den Knopf daneben.
## Passt wie die anderen Fenster auf 600 × 320 Pixel (test_companies).

## Firma gewechselt, gegründet, umbenannt oder gelöscht: Das Titelbild zeigt den neuen Stand
signal changed
signal back_requested

const WIDTH := 560.0
const FIRST_OLD := "Spielstände heißen jetzt Firmen. Dein bisheriger Fortschritt gehört dieser Firma. Später kannst du bis zu drei gründen, Steam-Erfolge und Einstellungen gelten für alle."
const FIRST_NEW := "Ein Spielstand ist eine Firma: Figuren, Orte, Upskilling, Bestleistungen und Erfolge gehören ihr. Später kannst du bis zu drei gründen."
const NEW_TEXT := "Die neue Firma fängt bei null an. Deine anderen Firmen bleiben, wie sie sind; Steam-Erfolge und Einstellungen gelten für alle."

var list_view: VBoxContainer
## Je Platz: {"title", "info", "main", "edit"}
var rows: Array = []
var back_button: Button
var name_view: VBoxContainer
var name_title: Label
var name_text: Label
var name_edit: LineEdit
var idea_button: Button
var confirm_button: Button
var delete_button: Button
var name_back: Button
## Was die Namenstafel tut: „erste“ (beim ersten Start die aktive Firma benennen), „neu“ (auf Platz slot gründen),
## „bearbeiten“ (umbenennen oder löschen)
var mode := ""
var slot := 0
## Löschen wurde schon einmal gedrückt (Rückfrage), solange der Knopf den Fokus hat
var armed := false


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	var views := VBoxContainer.new()
	add_child(views)
	list_view = VBoxContainer.new()
	list_view.add_theme_constant_override("separation", 6)
	views.add_child(list_view)
	list_view.add_child(UiTheme.heading(Lang.t("Firmen")))
	var intro := UiTheme.label(Lang.t("Jede Firma ist ein eigener Spielstand mit Figuren, Orten, Upskilling, Bestleistungen und Erfolgen. Steam-Erfolge und Einstellungen gelten für alle."), 13, UiTheme.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_view.add_child(intro)
	for n in range(1, Companies.MAX + 1):
		list_view.add_child(_row(n))
	back_button = UiTheme.button(Lang.t("Zurück"))
	back_button.pressed.connect(func() -> void: back_requested.emit())
	list_view.add_child(back_button)
	name_view = VBoxContainer.new()
	name_view.add_theme_constant_override("separation", 6)
	views.add_child(name_view)
	name_title = UiTheme.heading("")
	name_view.add_child(name_title)
	name_text = UiTheme.label("", 13, UiTheme.MUTED)
	name_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_view.add_child(name_text)
	name_edit = LineEdit.new()
	name_edit.max_length = Companies.NAME_MAX
	name_edit.placeholder_text = Lang.t("Name der Firma")
	name_edit.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_edit.text_changed.connect(func(_text: String) -> void: _check_name())
	name_edit.text_submitted.connect(func(_text: String) -> void: _confirm())
	name_view.add_child(name_edit)
	# Auf iPhone und iPad bleiben Feld und Knöpfe über der Bildschirmtastatur (seit 0.33.1)
	KeyboardLift.watch(name_edit)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	name_view.add_child(buttons)
	idea_button = UiTheme.button(Lang.t("Vorschlag"))
	idea_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	idea_button.pressed.connect(_suggest)
	buttons.add_child(idea_button)
	confirm_button = UiTheme.button("")
	confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_button.pressed.connect(_confirm)
	buttons.add_child(confirm_button)
	# Mit Gamepad: Bildschirmtastatur, nach Fertig auf Los geht's, Gründen oder Umbenennen (ohne Namen zurück ins Feld)
	PadKeyboard.watch(name_edit, confirm_button)
	delete_button = UiTheme.button("")
	delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	delete_button.pressed.connect(_delete)
	# Die Rückfrage gilt nur, solange der Knopf den Fokus hat
	delete_button.focus_exited.connect(func() -> void: _arm(false))
	buttons.add_child(delete_button)
	name_back = UiTheme.button(Lang.t("Zurück"))
	name_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_back.pressed.connect(show_list)
	buttons.add_child(name_back)
	# Steuerkreuz: Die Knöpfe unter dem Feld der Reihe nach (im Kreis, verborgene überspringt Godot), hoch ins Feld, aus dem
	# Feld runter auf den Knopf zum Bestätigen. Ohne feste Nachbarn lag das breite Feld darüber näher als der Knopf daneben:
	# Links und rechts sprang der Fokus ins Feld, Vorschlag, Löschen und Zurück waren mit dem Gamepad nicht zu erreichen
	# (Prüfung „alles mit Controller“, 02.12.2026)
	var row: Array[Button] = [idea_button, confirm_button, delete_button, name_back]
	for k in row.size():
		row[k].focus_neighbor_left = row[k].get_path_to(row[k - 1])
		row[k].focus_neighbor_right = row[k].get_path_to(row[(k + 1) % row.size()])
		row[k].focus_neighbor_top = row[k].get_path_to(name_edit)
	name_edit.focus_neighbor_bottom = name_edit.get_path_to(confirm_button)
	name_view.visible = false
	visible = false


## Ein Platz: Name und Kurzfassung, rechts Wechseln (Aktiv) oder Gründen und Bearbeiten.
func _row(n: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	var title := UiTheme.label("", 13, UiTheme.INK, true)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(title)
	var info := UiTheme.label("", 13, UiTheme.MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(info)
	var main := UiTheme.button("")
	main.custom_minimum_size.x = 96
	main.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	main.pressed.connect(_on_main.bind(n))
	row.add_child(main)
	var edit := UiTheme.button(Lang.t("Bearbeiten"))
	edit.custom_minimum_size.x = 96
	edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit.pressed.connect(func() -> void:
		Sfx.play("select")
		open_name("bearbeiten", n))
	row.add_child(edit)
	rows.append({"title": title, "info": info, "main": main, "edit": edit})
	return row


## Die Liste der Firmen zeigen, Fokus auf der ersten Firma, die nicht aktiv ist (sonst Zurück).
func open() -> void:
	show_list()
	visible = true


func show_list() -> void:
	name_view.visible = false
	list_view.visible = true
	fill()
	var target: Control = back_button
	for row in rows:
		if not (row["main"] as Button).disabled:
			target = row["main"]
			break
	target.call_deferred("grab_focus")


func fill() -> void:
	for n in range(1, Companies.MAX + 1):
		var row: Dictionary = rows[n - 1]
		var used := Companies.exists(n)
		var active := used and n == Companies.active()
		var title: Label = row["title"]
		title.text = (Companies.name_of(n) if Companies.name_of(n) != "" else Lang.t("Firma ohne Namen")) if used \
			else Lang.t("Freier Platz")
		title.add_theme_color_override("font_color", UiTheme.GOLD if active else (UiTheme.INK if used else UiTheme.MUTED))
		var info: Label = row["info"]
		if used:
			var numbers := Companies.summary(n)
			info.text = Lang.t("Runden: %d · Feierabende: %d · Erfolge: %d/%d") % [numbers["runden"], numbers["siege"],
				numbers["erfolge"], Achievements.shown().size()]
		else:
			info.text = Lang.t("Neuer Spielstand, alles beginnt von vorn.")
		var main: Button = row["main"]
		main.text = Lang.t("Aktiv") if active else (Lang.t("Wechseln") if used else Lang.t("Gründen"))
		main.disabled = active
		main.focus_mode = Control.FOCUS_NONE if active else Control.FOCUS_ALL
		(row["edit"] as Button).visible = used


func _on_main(n: int) -> void:
	Sfx.play("select")
	if not Companies.exists(n):
		open_name("neu", n)
		return
	Companies.select(n)
	changed.emit()
	back_requested.emit()


## Namenstafel: kind wie mode, n der Platz.
func open_name(kind: String, n: int) -> void:
	mode = kind
	slot = n
	list_view.visible = false
	name_view.visible = true
	match kind:
		"erste":
			name_title.text = Lang.t("Wie heißt deine Firma?")
			name_text.text = Lang.t(FIRST_OLD if int(Achievements.stats.get("RUNS", 0)) > 0 else FIRST_NEW)
			confirm_button.text = Lang.t("Los geht's")
		"neu":
			name_title.text = Lang.t("Neue Firma gründen")
			name_text.text = Lang.t(NEW_TEXT)
			confirm_button.text = Lang.t("Gründen")
		_:
			name_title.text = Lang.t("Firma bearbeiten")
			confirm_button.text = Lang.t("Umbenennen")
	name_text.visible = kind != "bearbeiten"
	name_edit.text = Companies.name_of(n) if kind == "bearbeiten" else ""
	name_edit.caret_column = name_edit.text.length()
	delete_button.visible = kind == "bearbeiten"
	_arm(false)
	# Beim ersten Start gibt es kein Zurück: ohne Namen fragt das Spiel beim nächsten Start wieder
	name_back.visible = kind != "erste"
	_check_name()
	visible = true
	name_edit.call_deferred("grab_focus")
	# Mit Gamepad gleich die Bildschirmtastatur, wenn ein neuer Name gebraucht wird; beim Bearbeiten erst mit A auf dem
	# Feld (vielleicht will man nur löschen, und B löscht auf der Tastatur Zeichen)
	if InputPrompts.pad and kind != "bearbeiten":
		_open_keyboard.call_deferred()


## Die Bildschirmtastatur für den Namen, solange die Namenstafel noch zu sehen ist.
func _open_keyboard() -> void:
	if name_view.visible and name_edit.is_visible_in_tree() and not PadKeyboard.is_open():
		PadKeyboard.open(name_edit)


func _check_name() -> void:
	confirm_button.disabled = Companies.clean_name(name_edit.text) == ""


func _confirm() -> void:
	var text := Companies.clean_name(name_edit.text)
	if text == "" or not name_view.visible:
		return
	Sfx.play("select")
	if mode == "neu":
		Companies.create(slot, text)
	else:
		Companies.rename(slot, text)
	changed.emit()
	if mode == "bearbeiten":
		show_list()
	else:
		back_requested.emit()


## Löschen: erst die Rückfrage am Knopf, beim zweiten Druck weg. War es die letzte Firma, ist Platz 1 leer und braucht
## einen Namen.
func _delete() -> void:
	if not armed:
		Sfx.play("select", 0.8)
		_arm(true)
		return
	Sfx.play("hurt", 1.2)
	_arm(false)
	Companies.remove(slot)
	changed.emit()
	if Companies.needs_name():
		open_name("erste", Companies.active())
	else:
		show_list()


func _arm(on: bool) -> void:
	armed = on
	delete_button.text = Lang.t("Sicher?") if on else Lang.t("Löschen")
	if on:
		delete_button.add_theme_color_override("font_color", UiTheme.RED)
		delete_button.add_theme_color_override("font_focus_color", UiTheme.RED)
	else:
		delete_button.remove_theme_color_override("font_color")
		delete_button.remove_theme_color_override("font_focus_color")


## Ein Name aus Companies.ideas() (je Sprache), den noch keine Firma trägt und der nicht schon im Feld steht.
func _suggest() -> void:
	var taken: Array = Companies.all().values().map(func(entry: Dictionary) -> String: return str(entry.get("name", "")))
	var ideas: Array = Companies.ideas().filter(func(idea: String) -> bool: return not idea in taken and idea != name_edit.text)
	if ideas.is_empty():
		ideas = Companies.ideas().duplicate()
	name_edit.text = str(ideas[randi() % ideas.size()])
	name_edit.caret_column = name_edit.text.length()
	_check_name()
	Sfx.play("select", 1.1)
