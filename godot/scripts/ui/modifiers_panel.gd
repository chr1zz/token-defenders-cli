class_name ModifiersPanel
extends PanelContainer
## Modifier (seit 0.29, Modifiers): eigenes Untermenü der Kartenwahl mit allen Modifiern (Wunsch von chrizz,
## 24.11.2026). Es gilt für den Ort im Fokus der Kartenwahl (open): Frei sind die Modifier dort erst nach einem Feierabend
## auf max. Je Modifier ein Schalter mit Bild, daneben was er tut, ob er an ist und was er bringt; unten der Zuschlag
## zusammen und Zurück. Passt auf 600 × 320 Pixel (test_modifiers).

## Ein Modifier wurde ein- oder ausgeschaltet
signal changed
signal back_requested

const WIDTH := 540.0
## Breite der Schalter links, damit die Erklärungen untereinander bündig stehen
const BUTTON_WIDTH := 150.0

var map_id := ""
var place_line: Label
## Kennung → {"button", "state"}
var rows := {}
var total_line: Label
var back_button: Button
var on_style: StyleBoxFlat


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	on_style = UiTheme.box(Color("#2c3558"), UiTheme.GOLD, 2, 6)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	add_child(list)
	list.add_child(UiTheme.heading(Lang.t("Modifier")))
	var intro := UiTheme.label(Lang.t("Jeder Modifier macht die Runde schwerer und bringt mehr Token-Cache. Runden mit Modifier kommen nicht in die Bestenliste."), 13, UiTheme.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(intro)
	place_line = UiTheme.label("", 13, UiTheme.INK, true)
	place_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(place_line)
	for modifier in Modifiers.LIST:
		list.add_child(_row(modifier))
	total_line = UiTheme.label("", 13, UiTheme.GOLD, true)
	list.add_child(total_line)
	back_button = UiTheme.button(Lang.t("Zurück"))
	back_button.pressed.connect(func() -> void: back_requested.emit())
	list.add_child(back_button)
	visible = false


func _row(modifier: Dictionary) -> HBoxContainer:
	var id := str(modifier["id"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var button := UiTheme.button(Lang.t(modifier["name"]))
	button.icon = Modifiers.icon(id)
	button.custom_minimum_size = Vector2(BUTTON_WIDTH, 26)
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_toggle.bind(id))
	row.add_child(button)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var text := UiTheme.label(Lang.t(modifier["text"]), 13, UiTheme.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(text)
	var state := UiTheme.label("", 13, UiTheme.MUTED)
	texts.add_child(state)
	rows[id] = {"button": button, "state": state}
	return row


## Für den Ort im Fokus der Kartenwahl: Fokus auf dem ersten Schalter, ist der Ort noch gesperrt, auf Zurück.
func open(id: String) -> void:
	map_id = id
	fill()
	visible = true
	var target: Control = back_button
	if Modifiers.unlocked(map_id) and not rows.is_empty():
		target = rows[Modifiers.LIST[0]["id"]]["button"]
	target.call_deferred("grab_focus")


func fill() -> void:
	var open_here := Modifiers.unlocked(map_id)
	var place := Maps.place(Maps.get_map(map_id))
	place_line.text = Lang.t("%s: frei.") % place if open_here else Lang.t("%s: noch gesperrt, dort erst auf max Feierabend machen.") % place
	place_line.add_theme_color_override("font_color", UiTheme.GREEN if open_here else UiTheme.MUTED)
	var chosen := Modifiers.chosen()
	for id in rows:
		var button: Button = rows[id]["button"]
		var on: bool = id in chosen
		button.disabled = not open_here
		button.focus_mode = Control.FOCUS_ALL if open_here else Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			if on and open_here:
				button.add_theme_stylebox_override(state, on_style)
			else:
				button.remove_theme_stylebox_override(state)
		if on and open_here:
			button.add_theme_color_override("font_color", UiTheme.GOLD)
			button.add_theme_color_override("font_focus_color", UiTheme.GOLD)
		else:
			button.remove_theme_color_override("font_color")
			button.remove_theme_color_override("font_focus_color")
		var bonus := Fmt.percent(float(Modifiers.get_modifier(id)["bonus"]))
		var state := Lang.t("Aus · %s Token-Cache") % bonus
		if on:
			# Gewählt gilt je Firma; auf einem Ort ohne max zählt er trotzdem nicht (wie die Summe darunter)
			state = Lang.t("An · %s Token-Cache") % bonus if open_here else Lang.t("Gewählt, gilt hier noch nicht · %s Token-Cache") % bonus
		(rows[id]["state"] as Label).text = state
	var active := Modifiers.active_for(map_id)
	total_line.text = Lang.t("Zusammen: %s Token-Cache") % Fmt.percent(Modifiers.bonus(active)) if not active.is_empty() \
		else Lang.t("Keiner an.")


func _toggle(id: String) -> void:
	if not Modifiers.unlocked(map_id):
		return
	Modifiers.set_chosen(id, not id in Modifiers.chosen())
	Sfx.play("select")
	fill()
	changed.emit()
