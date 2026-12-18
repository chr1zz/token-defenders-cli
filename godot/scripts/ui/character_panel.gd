class_name CharacterPanel
extends PanelContainer
## Charakterbildschirm (seit 0.28, docs/konzept-firmen.md): nach der Figurenwahl (allein) die Figur mit ihren
## Eigenschaften (Leben, Tempo, Vorteile; die bleiben bei jeder Startwaffe) und die Startwaffe aus allem, was
## freigeschaltet ist (Loadout.choices: die eigene der Figur, die offenen, die beschafften und die der freigeschalteten
## Figuren), gemerkt je Figur und Firma;
## darunter der Platz „Kollege“ für einen gefundenen Praktikanten (seit 0.32, Interns, gemerkt je Firma): seit
## 03.12.2026 (Wunsch von chrizz: „die waffen auswahl soll auch eine intern auswahl haben im stile der waffenauswahl“)
## eine Reihe Zellen wie die Waffen, „Keiner“ vorn, dann alle Praktikanten in der Reihenfolge von Interns.LIST: gefunden
## mit ihrem ersten Laufbild über ihrer Aura, noch nicht gefunden als dunkle Silhouette mit dem Fundort. Zeigen oder
## Fokus beschreibt Waffe oder Praktikant im selben Platz darunter. A auf einer Waffe wählt sie und springt auf „Weiter“
## (zur Kartenwahl), A auf einem Praktikanten wählt ihn (der Fokus bleibt), „Zurück“ geht zur Figurenwahl. Passt auf 320
## Pixel Höhe (wenn nötig ohne die Überschrift „Startwaffe“, _fit).

signal continue_requested
signal back_requested

const WIDTH := 540.0
const COLUMNS := 10
## Zelle einer Waffe: Bildzeichen 16 × 16 doppelt groß, 4 Pixel Rand (wie die Erfolge mit 24er-Zellen)
const CELL := 40
## Mehr Waffen als zwei Reihen (seit Henno, 21 und mit der Grafikkarte 22): elf Spalten zu 36 Pixeln, das Bildzeichen
## bleibt doppelt groß (2 Pixel Rand statt 4), so bleiben es zwei Reihen und die Tafel passt auf 320 Pixel Höhe
const CROWDED_COLUMNS := 11
const CROWDED_CELL := 36
## Mehr als zwei Reihen zu elf (seit Yusuf, Jannik und Malte, 25 Waffen): dreizehn Spalten zu 36 Pixeln mit 2 Pixeln
## Abstand, die Tafel dafür PACKED_WIDTH breit (passt in 600 Pixel Breite), so bleiben es zwei Reihen
const PACKED_COLUMNS := 13
const PACKED_GAP := 2
const PACKED_WIDTH := 586.0
## Mehr als zwei Reihen zu dreizehn (seit Greta, 27 Waffen; Zweig figuren-ogm): vierzehn Spalten zu 34 Pixeln (1 Pixel Rand
## um das doppelt große Bildzeichen) mit 2 Pixeln Abstand, die Tafel TIGHT_WIDTH breit (passt in 600), zwei Reihen
const TIGHT_COLUMNS := 14
const TIGHT_CELL := 34
const TIGHT_WIDTH := 596.0
## Zelle eines Praktikanten: sein erstes Laufbild 24 × 32 einfach groß, 4 Pixel Rand, so hoch wie die Waffen
const INTERN_CELL := Vector2(32, 40)
## Noch nicht gefunden: Zelle dunkel wie der gesperrte Turbo-Knopf, die Figur als Silhouette
const LOCKED_FILL := Color("#161927")
const LOCKED_EDGE := Color("#2a3148")
const SILHOUETTE := Color("#3a4362")

var hero_id := ""
var chosen := ""
var picture: TextureRect
var hero_name: Label
var hero_role: Label
## Eigenschaften der Figur (Leben, Tempo, Vorteile): Sie bleiben, egal mit welcher Waffe sie startet
var hero_traits: Label
## Überschrift „Startwaffe“: fällt weg, wenn die Tafel sonst nicht ins Bild passt (_fit)
var weapon_heading: Label
var grid: GridContainer
## Waffe → Knopf
var weapon_buttons := {}
var weapon_name: Label
var weapon_text: Label
var next_button: Button
var back_button: Button
## Kennung des Praktikanten ("" für keinen) → Zelle, in der Reihenfolge der Reihe
var intern_buttons := {}
var intern_row: HBoxContainer
var chosen_style: StyleBoxFlat
var locked_style: StyleBoxFlat
## Silhouetten je Praktikant (einmal gebaut)
static var _silhouettes := {}


func _ready() -> void:
	custom_minimum_size = Vector2(WIDTH, 0)
	chosen_style = UiTheme.box(Color("#2c3558"), UiTheme.GOLD, 2, 4)
	locked_style = UiTheme.box(LOCKED_FILL, LOCKED_EDGE, 2, 4)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	add_child(list)
	# Links die Figur, rechts die Ausrüstung: So macht eine große Figur (Chris) die Tafel nicht höher
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	list.add_child(columns)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(64, 64)
	picture.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	columns.add_child(picture)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	# Überschrift, daneben auf ihrer Grundlinie Name und Rolle der Figur
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	right.add_child(head)
	head.add_child(UiTheme.heading(Lang.t("Charakter")))
	hero_name = UiTheme.label("", 13, UiTheme.GOLD, true)
	head.add_child(UiTheme.on_title_line(hero_name))
	hero_role = UiTheme.label("", 13, UiTheme.MUTED)
	hero_role.clip_text = true
	hero_role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var role_line := UiTheme.on_title_line(hero_role)
	role_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(role_line)
	hero_traits = UiTheme.label("", 13, UiTheme.GREEN)
	DetailFit.make_fixed(hero_traits)
	right.add_child(hero_traits)
	weapon_heading = UiTheme.label(Lang.t("Startwaffe"), 13, UiTheme.GOLD, true)
	right.add_child(weapon_heading)
	grid = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	right.add_child(grid)
	# Die Praktikanten: Überschrift vorn in der Zeile, dann die Zellen
	intern_row = HBoxContainer.new()
	intern_row.add_theme_constant_override("separation", 4)
	right.add_child(intern_row)
	var colleague_label := UiTheme.label(Lang.t("Kollege"), 13, UiTheme.GOLD, true)
	colleague_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	intern_row.add_child(colleague_label)
	weapon_name = UiTheme.label("", 13, UiTheme.INK, true)
	weapon_name.clip_text = true
	weapon_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(weapon_name)
	# Fester Platz für den höchsten Text (DetailFit, _fit), damit die Tafel nicht springt, wenn die Maus über die Waffen fährt
	weapon_text = UiTheme.label("", 13, UiTheme.MUTED)
	DetailFit.make_fixed(weapon_text)
	right.add_child(weapon_text)
	# Unten rechts Weiter und Zurück
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	list.add_child(bottom)
	next_button = UiTheme.button(Lang.t("Weiter"))
	next_button.custom_minimum_size.x = 96
	next_button.pressed.connect(func() -> void:
		Sfx.play("select")
		continue_requested.emit())
	bottom.add_child(next_button)
	back_button = UiTheme.button(Lang.t("Zurück"))
	back_button.custom_minimum_size.x = 96
	back_button.pressed.connect(func() -> void: back_requested.emit())
	bottom.add_child(back_button)
	visible = false


## Für die gewählte Figur: Waffen zur Wahl, die gemerkte (Loadout.weapon) markiert, Fokus auf „Weiter“.
func open(id: String) -> void:
	hero_id = id
	var hero := Characters.get_hero(id)
	var choices := Loadout.choices(id)
	var crowded := choices.size() > 2 * COLUMNS
	var packed := choices.size() > 2 * CROWDED_COLUMNS
	var tight := choices.size() > 2 * PACKED_COLUMNS
	custom_minimum_size.x = TIGHT_WIDTH if tight else PACKED_WIDTH if packed else WIDTH
	grid.columns = TIGHT_COLUMNS if tight else PACKED_COLUMNS if packed else CROWDED_COLUMNS if crowded else COLUMNS
	grid.add_theme_constant_override("h_separation", PACKED_GAP if packed else 4)
	var texture := Characters.texture(hero["id"])
	picture.texture = Art.frame(texture, 0)
	picture.custom_minimum_size = Vector2(64, texture.get_height() * 2)
	hero_name.text = str(hero["name"])
	hero_role.text = Lang.t(hero["role"])
	var traits := PackedStringArray([Lang.t("Leben %d · Tempo %d %%") % [roundi(hero["hp"]), roundi(float(hero["move"]) * 100.0)]])
	for perk in hero.get("perks", []):
		traits.append(Lang.t(perk))
	hero_traits.text = " · ".join(traits)
	# Höhe gleich gerechnet: Ein Label mit Umbruch kennt sie erst nach dem Layout und meldet vorher zu viel, dann hielte
	# _fit die Tafel für zu hoch und kürzte die Beschreibung der Waffe
	hero_traits.custom_minimum_size.y = DetailFit.height(hero_traits.text, _column_width())
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	weapon_buttons.clear()
	for weapon in choices:
		grid.add_child(_cell(weapon, crowded, tight))
	chosen = Loadout.weapon(id)
	_mark()
	_describe(chosen)
	_show_interns()
	visible = true
	_fit()
	next_button.call_deferred("grab_focus")


func _fit() -> void:
	if not is_inside_tree():
		return
	var texts: Array = weapon_buttons.keys().map(func(weapon: String) -> String: return Lang.t(Items.WEAPONS[weapon]["text"]))
	# Dort beschreiben sich auch die Praktikanten (seit 0.32): ihr Text, „Keiner“ oder der Hinweis ohne Fund
	texts.append(_hint())
	texts.append(_none_text())
	for id in Interns.found():
		texts.append(Lang.t(Interns.get_intern(id)["text"]))
	var limit := get_viewport().get_visible_rect().size.y
	weapon_heading.visible = true
	DetailFit.fit(weapon_text, texts, _column_width(), self, limit)
	# Mit allen Waffen (zwei Reihen) und der Reihe der Praktikanten reicht es bei 320 Pixeln nicht: dann ohne Überschrift
	# über den Waffen, die Zellen erklären sich selbst (Name und Text darunter)
	if get_combined_minimum_size().y > limit:
		weapon_heading.visible = false
		DetailFit.fit(weapon_text, texts, _column_width(), self, limit)


## Breite der rechten Spalte: Tafel ohne Rand (10 Pixel, UiTheme), Bild und Abstand
func _column_width() -> float:
	return custom_minimum_size.x - 20.0 - 64.0 - 10.0


func _cell(weapon: String, crowded := false, tight := false) -> Button:
	var cell := UiTheme.button("")
	var size := TIGHT_CELL if tight else CROWDED_CELL if crowded else CELL
	var inset := 1.0 if tight else 2.0 if crowded else 4.0
	cell.custom_minimum_size = Vector2(size, size)
	cell.tooltip_text = Lang.t(Items.WEAPONS[weapon]["name"])
	var icon := TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = inset
	icon.offset_top = inset
	icon.offset_right = -inset
	icon.offset_bottom = -inset
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = Art.icon(weapon)
	cell.add_child(icon)
	cell.pressed.connect(_pick.bind(weapon))
	cell.focus_entered.connect(_describe.bind(weapon))
	cell.mouse_entered.connect(_describe.bind(weapon))
	cell.mouse_exited.connect(func() -> void: _describe(chosen))
	weapon_buttons[weapon] = cell
	return cell


func _pick(weapon: String) -> void:
	Sfx.play("select", 1.1)
	chosen = weapon
	Loadout.choose(hero_id, weapon)
	_mark()
	_describe(weapon)
	next_button.grab_focus()


## Die gewählte Waffe mit goldenem Rahmen.
func _mark() -> void:
	for weapon in weapon_buttons:
		var cell: Button = weapon_buttons[weapon]
		for state in ["normal", "hover", "pressed"]:
			if weapon == chosen:
				cell.add_theme_stylebox_override(state, chosen_style)
			else:
				cell.remove_theme_stylebox_override(state)


## Name, Startstufe und Text einer Waffe unter dem Raster.
func _describe(weapon: String) -> void:
	if not Items.WEAPONS.has(weapon):
		return
	var own := weapon == Loadout.own_weapon(hero_id)
	var level := int(Characters.get_hero(hero_id).get("weapon_level", 1)) if own else 1
	var parts: Array = [Lang.t(Items.WEAPONS[weapon]["name"])]
	if own:
		parts.append(Lang.t("eigene Waffe"))
	parts.append(Lang.t("startet auf Stufe %d") % level)
	if weapon == chosen:
		parts.append(Lang.t("gewählt"))
	weapon_name.text = " · ".join(parts)
	weapon_name.remove_theme_color_override("font_color")
	weapon_text.text = Lang.t(Items.WEAPONS[weapon]["text"])


## Reihe „Kollege“ neu: „Keiner“, dann jeder Praktikant (gefunden oder gesperrt), der gewählte mit goldenem Rahmen.
func _show_interns() -> void:
	for id in intern_buttons:
		var cell: Button = intern_buttons[id]
		intern_row.remove_child(cell)
		cell.queue_free()
	intern_buttons.clear()
	intern_buttons[""] = _intern_cell("")
	for entry in Interns.LIST:
		intern_buttons[entry["id"]] = _intern_cell(entry["id"])
	var cells: Array = intern_buttons.values()
	for k in cells.size():
		var cell: Button = cells[k]
		intern_row.add_child(cell)
		# Feste Nachbarn in der Reihe: Godot nähme sonst auch die Waffe schräg darüber
		if k > 0:
			cell.focus_neighbor_left = cell.get_path_to(cells[k - 1])
			(cells[k - 1] as Button).focus_neighbor_right = (cells[k - 1] as Button).get_path_to(cell)
	_mark_interns()


## Zelle eines Praktikanten ("": keiner, ein Strich): gefunden sein erstes Laufbild über einem Fleck seiner Aura,
## gesperrt dunkel mit Silhouette. Zeigen oder Fokus beschreibt ihn, A oder Klick wählt (gesperrt nichts).
func _intern_cell(id: String) -> Button:
	var cell := UiTheme.button("")
	cell.custom_minimum_size = INTERN_CELL
	var open := id == "" or Interns.is_found(id)
	if id == "":
		cell.text = "–"
		cell.add_theme_color_override("font_color", UiTheme.MUTED)
		cell.tooltip_text = Lang.t("Keiner")
	elif open:
		var entry := Interns.get_intern(id)
		cell.tooltip_text = str(entry["name"])
		cell.add_child(_aura_spot(entry["color"]))
		cell.add_child(_figure(InternPanel.first_frame(id)))
	else:
		cell.tooltip_text = Lang.t("Noch nicht gefunden")
		cell.add_child(_figure(silhouette(id)))
		for state in ["normal", "hover", "pressed"]:
			cell.add_theme_stylebox_override(state, locked_style)
	if open:
		cell.pressed.connect(_pick_intern.bind(id))
	cell.focus_entered.connect(_describe_intern.bind(id))
	cell.mouse_entered.connect(_describe_intern.bind(id))
	cell.mouse_exited.connect(func() -> void: _describe(chosen))
	cell.focus_exited.connect(func() -> void: _describe(chosen))
	return cell


## Bild mittig in der Zelle, einfach groß (24 × 32)
func _figure(texture: Texture2D) -> TextureRect:
	var figure := TextureRect.new()
	figure.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	figure.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	figure.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figure.texture = texture
	return figure


## Fleck der Aura unter den Füßen: flache Ellipse aus drei Streifen in seiner Farbe
func _aura_spot(color: Color) -> Control:
	var spot := Control.new()
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spot.position = Vector2(4, INTERN_CELL.y - 9.0)
	spot.size = Vector2(24, 5)
	spot.draw.connect(func() -> void:
		spot.draw_rect(Rect2(6, 0, 12, 1), Color(color, 0.55))
		spot.draw_rect(Rect2(2, 1, 20, 3), Color(color, 0.55))
		spot.draw_rect(Rect2(6, 4, 12, 1), Color(color, 0.55)))
	return spot


## Silhouette des ersten Laufbilds (alle sichtbaren Pixel in SILHOUETTE), null ohne Bild.
static func silhouette(id: String) -> Texture2D:
	if _silhouettes.has(id):
		return _silhouettes[id]
	var frame := InternPanel.first_frame(id)
	var result: Texture2D = null
	if frame != null:
		var image := frame.get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.0:
					image.set_pixel(x, y, SILHOUETTE)
		result = ImageTexture.create_from_image(image)
	_silhouettes[id] = result
	return result


## Der gewählte Praktikant (oder Keiner) mit goldenem Rahmen; gesperrte behalten ihren dunklen Stil. Feste Wege fürs
## Steuerkreuz: aus der Reihe ↓ zu Weiter, von Weiter und Zurück ↑ zum gewählten (zu den Waffen findet Godot selbst).
func _mark_interns() -> void:
	var picked := Interns.chosen()
	var picked_cell: Button = intern_buttons.get(picked, intern_buttons[""])
	for button: Button in [next_button, back_button]:
		button.focus_neighbor_top = button.get_path_to(picked_cell)
	for id in intern_buttons:
		var cell: Button = intern_buttons[id]
		cell.focus_neighbor_bottom = cell.get_path_to(next_button)
		if id != "" and not Interns.is_found(id):
			continue
		for state in ["normal", "hover", "pressed"]:
			if id == picked:
				cell.add_theme_stylebox_override(state, chosen_style)
			else:
				cell.remove_theme_stylebox_override(state)


func _pick_intern(id: String) -> void:
	Sfx.play("select", 1.1)
	Interns.set_chosen(id)
	_mark_interns()
	_describe_intern(id)


## Was „Keiner“ sagt: ohne Fund der Hinweis, wo sie sitzen, sonst wie man wählt
func _none_text() -> String:
	return _hint() if Interns.found().is_empty() else Lang.t("Drücken wählt einen gefundenen Praktikanten: Er läuft mit, seine Aura wirkt.")


func _hint() -> String:
	return Lang.t("Praktikanten sitzen weit draußen auf den Karten. Wer einen findet, kann ihn hier mitnehmen.")


## Im Platz der Waffenbeschreibung: Name, Titel und Aura in seiner Farbe mit seinem Text; „Keiner“; gesperrt der Fundort
## und der Hinweis.
func _describe_intern(id: String) -> void:
	weapon_name.remove_theme_color_override("font_color")
	var picked := id == Interns.chosen()
	if id == "":
		var found := Interns.found().size()
		weapon_name.text = Lang.t("Noch keinen gefunden") if found == 0 else Lang.t("Keiner (%d gefunden)") % found
		if picked:
			weapon_name.text += " · " + Lang.t("gewählt")
		weapon_text.text = _none_text()
		return
	var entry := Interns.get_intern(id)
	if not Interns.is_found(id):
		weapon_name.text = "%s · %s" % [Lang.t("Noch nicht gefunden"), Lang.t("Fundort: %s") % Maps.place(Maps.get_map(entry["map"]))]
		weapon_text.text = _hint()
		return
	var parts: Array = [entry["name"], Lang.t(entry["title"]), Lang.t("Aura: %s") % Lang.t(entry["aura_name"])]
	if picked:
		parts.append(Lang.t("gewählt"))
	weapon_name.text = " · ".join(parts)
	weapon_name.add_theme_color_override("font_color", entry["color"])
	weapon_text.text = Lang.t(entry["text"])
