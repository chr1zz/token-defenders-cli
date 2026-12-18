class_name DailyPanel
extends PanelContainer
## Tagesauftrag im Titelbild: die Bedingungen von heute vor dem Start, links Figur, Model und Effort (was noch
## gesperrt ist, spielt hier als Gastauftritt mit), rechts die Besonderheit, die Tagesliste (Leaderboard) und das
## eigene Beste des Tages. Passt wie die anderen Fenster auf 320 Pixel Höhe. „Los!“ startet die Runde (TitleScreen.daily_requested), „Zurück“ geht ins Menü. Kein
## Zähler für Tage am Stück, keine Belohnung fürs tägliche Spielen: ein Angebot, kein Termin.

signal start_requested(day: Dictionary)
signal back_requested

const LIST_ROWS := 5

var day: Dictionary
var date_label: Label
var hero_picture: TextureRect
var hero_name: Label
var hero_role: Label
var hero_weapon: Label
var map_picture: TextureRect
var map_name: Label
var map_place: Label
var effort_label: Label
var rule_name: Label
var rule_text: Label
var best_label: Label
var list_grid: GridContainer
var list_status: Label
## Nummer der zuletzt gestellten Anfrage an die Bestenliste: ältere Antworten zählen nicht
var _request := 0
var start_button: Button
var board: Leaderboard


func _ready() -> void:
	custom_minimum_size = Vector2(600, 0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	add_child(list)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(head)
	head.add_child(UiTheme.label(Lang.t("Tagesauftrag"), 26, UiTheme.GOLD, true, 6))
	date_label = UiTheme.label("", 13, UiTheme.CYAN, true)
	head.add_child(UiTheme.on_title_line(date_label))
	var intro := UiTheme.label(Lang.t("Eine feste Runde für alle, jeden Tag neu. Ohne Upskilling, so oft du willst."), 13, UiTheme.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.custom_minimum_size = Vector2(580, 0)
	list.add_child(intro)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	list.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	left.custom_minimum_size = Vector2(270, 0)
	columns.add_child(left)
	var hero_row := HBoxContainer.new()
	hero_row.add_theme_constant_override("separation", 8)
	left.add_child(hero_row)
	hero_picture = TextureRect.new()
	hero_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero_picture.custom_minimum_size = Vector2(64, 72)
	hero_row.add_child(hero_picture)
	var hero_lines := VBoxContainer.new()
	hero_lines.add_theme_constant_override("separation", 0)
	hero_lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(hero_lines)
	hero_name = UiTheme.label("", 13, UiTheme.GOLD, true)
	hero_lines.add_child(hero_name)
	hero_role = UiTheme.label("", 13, UiTheme.MUTED)
	hero_lines.add_child(hero_role)
	hero_weapon = UiTheme.label("", 13, UiTheme.INK)
	hero_lines.add_child(hero_weapon)
	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	left.add_child(map_row)
	map_picture = TextureRect.new()
	map_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_picture.stretch_mode = TextureRect.STRETCH_SCALE
	# Halbe Postkarte wie im Kartenbaum: pixelgenau (0,75 ließ jede vierte Pixelreihe fallen)
	map_picture.custom_minimum_size = Vector2(Art.POSTCARD) / 2
	map_picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map_row.add_child(map_picture)
	var map_lines := VBoxContainer.new()
	map_lines.add_theme_constant_override("separation", 0)
	map_lines.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map_row.add_child(map_lines)
	map_name = UiTheme.label("", 13, UiTheme.GOLD, true)
	map_lines.add_child(map_name)
	map_place = UiTheme.label("", 13, UiTheme.MUTED)
	map_lines.add_child(map_place)
	# Effort als dritte Zeile wie die Startwaffe bei der Figur (nicht fett: keine Überschrift)
	effort_label = UiTheme.label("", 13, UiTheme.CYAN)
	map_lines.add_child(effort_label)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	rule_name = UiTheme.label("", 13, UiTheme.GREEN, true)
	right.add_child(rule_name)
	rule_text = UiTheme.label("", 13, UiTheme.INK)
	rule_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(rule_text)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 4)
	right.add_child(gap)
	right.add_child(UiTheme.label(Lang.t("Tagesliste"), 13, UiTheme.GOLD, true))
	list_grid = GridContainer.new()
	list_grid.columns = 4
	list_grid.add_theme_constant_override("h_separation", 8)
	list_grid.add_theme_constant_override("v_separation", 0)
	right.add_child(list_grid)
	list_status = UiTheme.label("", 13, UiTheme.MUTED)
	list_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(list_status)
	best_label = UiTheme.label("", 13, UiTheme.INK)
	best_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(best_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	list.add_child(buttons)
	start_button = UiTheme.button(Lang.t("Los!"))
	start_button.custom_minimum_size.x = 96
	start_button.pressed.connect(func() -> void:
		Sfx.play("select")
		start_requested.emit(day))
	buttons.add_child(start_button)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.custom_minimum_size.x = 96
	back.pressed.connect(func() -> void: back_requested.emit())
	buttons.add_child(back)
	board = Leaderboard.new()
	board.listed.connect(_listed)
	board.failed.connect(func(reason: String, _kind: String, request: int) -> void:
		if request == _request:
			list_status.text = reason)
	add_child(board)
	visible = false


## Den Auftrag eines Tages zeigen (ohne Angabe: heute), die Tagesliste laden, Fokus auf „Los!“.
func open(key: String = "") -> void:
	show_day(key)
	if Leaderboard.available():
		list_status.text = Lang.t("Lädt …")
		_request = board.fetch_daily(day)
	visible = true
	start_button.call_deferred("grab_focus")


## Bedingungen, eigenes Bestes und leere Tagesliste eines Tages eintragen (ohne Angabe: heute).
func show_day(key: String = "") -> void:
	day = Daily.for_day(key if key != "" else Daily.today_key())
	date_label.text = Daily.date_label(str(day["key"]))
	var hero := Characters.get_hero(str(day["hero"]))
	var texture := Characters.texture(hero["id"])
	hero_picture.texture = Art.frame(texture, 0)
	# 64 breit wie die Postkarte: Figur genau 2× mittig, die Texte beider Zeilen fluchten
	hero_picture.custom_minimum_size = Vector2(64, texture.get_height() * 2)
	hero_name.text = str(hero["name"]) + _guest(Unlocks.hero_open(hero["id"]))
	hero_role.text = Lang.t(hero["role"])
	hero_weapon.text = Lang.t("Startwaffe: %s") % Lang.t(Items.WEAPONS[hero["weapon"]]["name"])
	var map := Maps.get_map(str(day["map"]))
	map_picture.texture = Art.postcard(map["id"])
	map_name.text = Maps.place(map) + _guest(Unlocks.map_open(map["id"]))
	map_place.text = Lang.t(map["role"])
	var effort := Efforts.get_effort(str(day["effort"]))
	effort_label.text = Lang.t("Effort %s") % Lang.t(effort["name"]) + _guest(Unlocks.effort_open(effort["id"]))
	effort_label.tooltip_text = Lang.t(effort["text"])
	var rule := Daily.get_rule(str(day["rule"]))
	rule_name.text = Lang.t("Besonderheit: %s") % Lang.t(rule["name"])
	rule_text.text = Lang.t(rule["text"])
	var best := Daily.best(str(day["key"]))
	best_label.text = Lang.t("Heute noch nicht gespielt.") if best.is_empty() else \
		Lang.t("Dein Bestes heute: bis %s Uhr · Stufe %d") % [Fmt.clock(float(best.get("zeit", 0.0))), int(best.get("stufe", 1))]
	_fill([])
	list_status.text = "" if Leaderboard.available() else Lang.t("Nur im Browser und unter Steam.")


## Hinweis hinter Figur oder Model, die noch gesperrt sind: hier spielen sie trotzdem mit.
static func _guest(open_: bool) -> String:
	return "" if open_ else " " + Lang.t("(Gastauftritt)")


func _listed(entries: Array, _place: int, total: int, _kind: String, _map_place: int, request: int) -> void:
	# Nur die zuletzt geladene Tagesliste (ein anderer Tag kann schneller oder langsamer antworten)
	if request != _request:
		return
	_fill(entries)
	list_status.text = Lang.t("Heute noch keine Einträge.") if entries.is_empty() else \
		(Lang.t("1 Runde eingetragen") if total == 1 else Lang.t("%d Runden eingetragen") % total)


func _fill(entries: Array) -> void:
	for child in list_grid.get_children():
		list_grid.remove_child(child)
		child.queue_free()
	if entries.is_empty():
		return
	for header in ["#", "Name", "Bis", "Stufe"]:
		list_grid.add_child(UiTheme.label(Lang.t(header), 13, UiTheme.MUTED, true))
	var mine := (str(SteamBridge.steam.call("getPersonaName")) if Leaderboard.on_steam() else Leaderboard.nickname()).to_lower()
	for k in mini(entries.size(), LIST_ROWS):
		var entry: Dictionary = entries[k]
		var own: bool = mine != "" and str(entry.get("name", "")).to_lower() == mine
		var color := UiTheme.GOLD if own else UiTheme.INK
		list_grid.add_child(UiTheme.label(str(k + 1), 13, color))
		var cell := UiTheme.label(str(entry.get("name", "")), 13, color)
		cell.custom_minimum_size = Vector2(110, 0)
		cell.clip_text = true
		list_grid.add_child(cell)
		var won: bool = entry.get("feierabend", false)
		list_grid.add_child(UiTheme.label(Fmt.clock(float(entry.get("zeit", 0))), 13, UiTheme.GREEN if won else color))
		list_grid.add_child(UiTheme.label(str(int(entry.get("stufe", 0))), 13, color))
