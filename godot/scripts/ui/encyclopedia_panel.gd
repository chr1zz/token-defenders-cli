class_name EncyclopediaPanel
extends Control
## Enzyklopädie im Spiel: links die Abschnitte wie auf der Infoseite, rechts ihre Einträge mit Bild, Namen, Text und
## Werten (Encyclopedia, dieselben Daten wie tokendefenders.com/encyclopedia/). Querverweise (Startwaffe, Partner-
## Gegenstand, Entwicklung, Fusion, Set, Model und Endboss) sind Knöpfe im Text: Sie wechseln den Abschnitt, scrollen
## zum Eintrag und lassen ihn kurz aufleuchten. Was der Spieler noch nicht hat (Figuren, Models, Waffen), steht trotzdem
## da, mit Schloss und Bedingung (Unlocks), bei Waffen mit Preis wie in der Beschaffung.
##
## Bedienung wie in den anderen Menüs: Steuerkreuz oder Stick gehen durch Abschnitte, Einträge und Verweise (links zu
## den Abschnitten, rechts zu den Verweisen eines Eintrags), LB/RB oder Q/E wechseln den Abschnitt, der rechte Stick und
## Bild auf/ab scrollen, B oder Esc gehen zurück (back_requested). Mausrad und Wischen scrollen; nur bei Tastatur und
## Gamepad scrollt die Liste dem Fokus nach. Die ersten Augenblicke nach dem Öffnen zählt keine Bestätigung (GUARD_MS),
## damit der Druck, der die Enzyklopädie geöffnet hat, darin nichts auslöst.
##
## Leistung: Die Einträge eines Abschnitts entstehen erst, wenn er drankommt. Jedes Öffnen fängt neu an
## (Freischaltungen können sich geändert haben), Schließen räumt alles weg. Geöffnet aus dem Titelbild und aus der
## Pause.

signal back_requested

## Chinesisch und Japanisch: Stücke zu so vielen Zeichen fließen um (_sentence)
const CJK_CHUNK := 2
## Zeichen, die keine Zeile beginnen (Satzzeichen, kleine Kana, Dehnungsstrich)
const CJK_NO_START := "、。，．・：；！？）」』】〕〉》ーぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ～…%"
const GUARD_MS := 400
## Rand um die Tafel; auf breiten Schirmen ist sie höchstens so breit und steht mittig
const MARGIN := 6.0
const MAX_WIDTH := 760.0
## Scrollen mit dem rechten Stick (Pixel je Sekunde bei vollem Ausschlag, tote Zone) und mit Bild auf/ab (Anteil)
const STICK_SPEED := 420.0
const STICK_DEAD := 0.25
const PAGE := 0.8
## Breite der Bildspalte je Abschnitt: Bilder doppelt so groß wie im Spiel, Postkarten der Models einfach
const PICTURE_WIDTH := {"heroes": 48, "weapons": 32, "evolutions": 32, "fusions": 32, "passives": 32, "sets": 104,
	"enemies": 48, "bosses": 100, "maps": 128, "pickups": 48, "interns": 48}
## Gesperrtes ist nur gedämpft, kein Schatten wie in der Figurenwahl: Ein Nachschlagewerk versteckt nichts
const LOCKED_TINT := Color(0.5, 0.5, 0.6)
## Aufleuchten nach einem Sprung
const FLASH := Color(1.7, 1.5, 0.8)
const FLASH_TIME := 0.9

## Zuletzt gezeigter Abschnitt (bis zum Neustart): Dort geht es beim nächsten Öffnen weiter
static var last_section := ""
static var _slim_styles := {}
static var _link_styles := {}
static var _card_styles: Array = []
static var _space := 0

## Abschnitt, der gerade zu sehen ist (Schlüssel aus Encyclopedia.SECTIONS)
var current := ""
## Zuletzt angesprungener Eintrag als „Abschnitt:Kennung“
var highlighted := ""
var opened_at := 0
## Kam die letzte Eingabe von Maus oder Finger? Dann scrollt die Liste dem Fokus nicht nach
var pointer := false
## Einträge aus Encyclopedia.collect in der eingestellten Sprache, Bilder unter ihren Namen
var data := {}
var images := {}
## Steht oben statt der Tastenhinweise (online aus dem Menü: Die Runde läuft weiter)
var note := ""
var frame: PanelContainer
var hint: Label
var back_button: Button
## Abschnitt → Knopf links
var tabs := {}
var scroll: ScrollContainer
var content: VBoxContainer
## Je Abschnitt: seine Liste (erst beim ersten Zeigen gebaut), Kennung → Eintrag und alles Anwählbare der Reihe nach
## (Einträge und ihre Verweise)
var boxes := {}
var cards := {}
var stops := {}
var _building: Array = []
var _card_now: Control
## Was _process sichtbar halten soll (Fokus mit Tastatur oder Gamepad) und wohin es nach einem Sprung scrollt
var _keep_visible: Control
var _reveal_target: Control
var _reveal_wait := 0
var _stick_rest := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.75))
	frame = PanelContainer.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Die Tafel deckt alles ab: ganz deckend, sonst schimmert das Menü oder die Runde dahinter durch
	frame.add_theme_stylebox_override("panel", UiTheme.box(Color(UiTheme.PANEL, 1.0), UiTheme.EDGE, 2, 6))
	add_child(frame)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	frame.add_child(layout)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	layout.add_child(head)
	head.add_child(UiTheme.heading(Lang.t("Enzyklopädie")))
	# Der Hinweis nimmt den Platz dazwischen und wird auf schmalen Schirmen gekürzt
	hint = UiTheme.label("", 13, UiTheme.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(hint)
	back_button = UiTheme.button(Lang.t("Zurück"))
	back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_button.pressed.connect(close)
	head.add_child(back_button)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(body)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 2)
	body.add_child(side)
	for key in Encyclopedia.SECTIONS:
		var tab := UiTheme.button(section_name(key))
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_slim(tab)
		tab.pressed.connect(_pick_tab.bind(key))
		tab.focus_entered.connect(_on_tab_focus.bind(key))
		side.add_child(tab)
		tabs[key] = tab
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Dem Fokus folgt die Liste selbst (_on_stop_focus), nur bei Tastatur und Gamepad: Sonst springt sie beim Antippen
	scroll.follow_focus = false
	scroll.scroll_deadzone = 6
	body.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	_link_tabs()
	resized.connect(_fit)
	_fit()
	InputPrompts.watch(_label_hint)
	_label_hint()
	visible = false
	set_process(false)


## Name eines Abschnitts in der eingestellten Sprache.
static func section_name(key: String) -> String:
	match key:
		"heroes":
			return Lang.t("Figuren")
		"weapons":
			return Lang.t("Waffen")
		"evolutions":
			return Lang.t("Entwicklungen")
		"fusions":
			return Lang.t("Fusionen")
		"passives":
			return Lang.t("Gegenstände")
		"sets":
			return Lang.t("Büro-Sets")
		"enemies":
			return Lang.t("Finance Bros")
		"bosses":
			return Lang.t("Bosse")
		"maps":
			return Lang.t("Orte")
		"interns":
			return Lang.t("Praktikanten")
	return Lang.t("Fundstücke")


## Öffnen: Einträge frisch aus den Spieldaten, der zuletzt gezeigte Abschnitt (beim ersten Mal fallback), Fokus auf
## seinen Knopf links. note steht oben statt der Tastenhinweise.
func open(fallback: String = "heroes", note_text: String = "") -> void:
	_clear()
	images = {}
	data = Encyclopedia.collect("", images)
	note = note_text
	_label_hint()
	visible = true
	set_process(true)
	opened_at = Time.get_ticks_msec()
	current = ""
	show_section(last_section if last_section in Encyclopedia.SECTIONS else fallback)
	if is_inside_tree():
		(tabs[current] as Control).call_deferred("grab_focus")


## Zurück (Knopf, B, Esc): alles wegräumen und Bescheid sagen; wohin es geht, entscheidet, wer geöffnet hat.
func close() -> void:
	if not visible:
		return
	visible = false
	set_process(false)
	_clear()
	back_requested.emit()


## Einen Abschnitt zeigen; seine Einträge entstehen beim ersten Mal.
func show_section(key: String) -> void:
	if not key in Encyclopedia.SECTIONS:
		key = Encyclopedia.SECTIONS[0]
	if not boxes.has(key):
		boxes[key] = _build_section(key)
	for section in boxes:
		(boxes[section] as Control).visible = section == key
	if key != current:
		scroll.scroll_vertical = 0
	current = key
	last_section = key
	_mark_tabs()
	# Rechts aus den Abschnitten geht es zum ersten Eintrag, runter vom Zurück-Knopf zum eigenen Abschnitt
	var first: Control = stops[key][0]
	for section in tabs:
		var tab: Control = tabs[section]
		tab.focus_neighbor_right = tab.get_path_to(first)
	back_button.focus_neighbor_bottom = back_button.get_path_to(tabs[key])


## Zu einem Eintrag springen: Abschnitt wechseln, Fokus auf den Eintrag, kurz aufleuchten lassen und hinscrollen,
## sobald das Layout steht (_process).
func jump(section: String, id: String) -> void:
	show_section(section)
	var card: Control = (cards[current] as Dictionary).get(id)
	if card == null:
		return
	highlighted = "%s:%s" % [current, id]
	card.modulate = FLASH
	if card.is_inside_tree():
		card.create_tween().tween_property(card, "modulate", Color.WHITE, FLASH_TIME)
		_reveal_target = card
		_reveal_wait = 2
		card.grab_focus()


func _clear() -> void:
	for key in boxes:
		var box: Control = boxes[key]
		content.remove_child(box)
		box.queue_free()
	boxes.clear()
	cards.clear()
	stops.clear()
	highlighted = ""
	_reveal_target = null
	_keep_visible = null


func _build_section(key: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(box)
	cards[key] = {}
	_building = []
	for entry in data[key]:
		var id := str(entry["id"]) if entry.has("id") else str(entry["kind"])
		var card := _card(key, id, entry)
		box.add_child(card)
		cards[key][id] = card
	stops[key] = _building
	_chain(key, _building)
	return box


## Ein Eintrag wie auf der Infoseite (tools/unterseiten.py): Bild, Name, Werte, Text und Sätze mit Verweisen.
func _card(key: String, id: String, entry: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.focus_mode = Control.FOCUS_ALL
	# Klicks und Wischen gehen an die Liste weiter (Scrollen)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", _card_style(false))
	card.focus_entered.connect(func() -> void:
		card.add_theme_stylebox_override("panel", _card_style(true))
		_on_stop_focus(card))
	card.focus_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", _card_style(false)))
	card.set_meta("card", card)
	_building.append(card)
	_card_now = card
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var locked := _locked(key, id)
	# Der geheime Boss vor der ersten Begegnung: nur ein Schloss, „???“ und ein Hinweis
	var secret: bool = locked and (bool(entry.get("secret", false)) or key == "interns") and _hidden(key, id)
	row.add_child(_pictures(key, {"img": entry["lock"]} if secret or (key == "interns" and not entry.has("img")) else entry, locked and not secret))
	var lines := VBoxContainer.new()
	# Wie umbrochene Zeilen im selben Label: 16 Pixel von Grundlinie zu Grundlinie
	lines.add_theme_constant_override("separation", 0)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(head)
	head.add_child(UiTheme.label("???" if secret else _title(key, entry), 13, UiTheme.MUTED if locked else UiTheme.GOLD, true))
	if secret:
		var kind := "Geheimer Boss" if key == "bosses" else ("Geheimes Fundstück" if key == "pickups" else \
			("Geheimer Gegenstand" if key == "passives" else ("Noch nicht gefunden" if key == "interns" else "Geheime Waffe")))
		head.add_child(UiTheme.label(Lang.t(kind), 13, UiTheme.MUTED))
	elif locked:
		head.add_child(UiTheme.label(Lang.t("gesperrt"), 13, UiTheme.MUTED))
	if secret and key == "interns":
		# Wo er sitzt, verrät schon das Gerücht in der Runde: Fundort mit Verweis, dazu der Hinweis
		lines.add_child(_sentence(Lang.t("Fundort: %s"), [_link("maps", entry["map"], entry["place"])]))
		lines.add_child(_prose(entry["hint"], UiTheme.GOLD))
		return card
	if secret and key != "bosses":
		lines.add_child(_prose(entry["hint"], UiTheme.GOLD))
		return card
	match key:
		"heroes":
			lines.add_child(_text("%s · %s" % [entry["role"], entry["group"]], UiTheme.MUTED))
			var values := Lang.t("Leben %d · Tempo %d %%") % [int(entry["hp"]), int(entry["speed"])]
			lines.add_child(_text(values, UiTheme.INK))
			var weapon := _link("weapons", entry["weapon_id"], entry["weapon"])
			lines.add_child(_sentence(Lang.t("Startwaffe: %s"), [weapon]))
			if not (entry["perks"] as Array).is_empty():
				lines.add_child(_text(" · ".join(PackedStringArray(entry["perks"])), UiTheme.GREEN))
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			if locked:
				lines.add_child(_text(Unlocks.hero_hint(id), UiTheme.GOLD))
		"weapons":
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			lines.add_child(_sentence(Lang.t("Wird mit %s zu %s."), [
				_link("passives", entry["partner_id"], entry["partner"]),
				_link("evolutions", entry["evolution_id"], entry["evolution"])]))
			var fusion: String = entry["fusion_id"]
			if fusion != "":
				var pair: Array = Items.FUSIONS[fusion]["from"]
				var other: String = pair[1] if pair[0] == id else pair[0]
				lines.add_child(_sentence(Lang.t("Verschmilzt mit %s zu %s."), [
					_link("weapons", other, Lang.t(Items.WEAPONS[other]["name"])),
					_link("fusions", fusion, entry["fusion"])]))
			lines.add_child(_weapon_state(id))
		"evolutions":
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			lines.add_child(_sentence(Lang.t("%s auf Höchststufe mit %s, im Aktenkoffer."), [
				_link("weapons", entry["from_id"], entry["from"]),
				_link("passives", entry["partner_id"], entry["partner"])]))
		"fusions":
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			lines.add_child(_sentence(Lang.t("%s und %s auf Höchststufe, im Aktenkoffer."), [
				_link("weapons", entry["from_ids"][0], entry["from"][0]),
				_link("weapons", entry["from_ids"][1], entry["from"][1])]))
		"passives":
			lines.add_child(_text(entry["text"], UiTheme.GREEN))
			lines.add_child(_text(Lang.t("Höchststufe %d") % int(entry["max"]), UiTheme.INK))
			if entry["weapon_id"] != "":
				var evolves := _link("weapons", entry["weapon_id"], entry["weapon"])
				lines.add_child(_sentence(Lang.t("Entwickelt %s."), [evolves]))
			if entry["set_id"] != "":
				var in_set := _link("sets", entry["set_id"], entry["set"])
				lines.add_child(_sentence(Lang.t("Gehört zum Set %s."), [in_set]))
		"sets":
			lines.add_child(_text(entry["text"], UiTheme.GREEN))
			var parts: Array = []
			for k in (entry["part_ids"] as Array).size():
				parts.append(_link("passives", entry["part_ids"][k], entry["parts"][k]))
			lines.add_child(_sentence(Lang.t("%s, %s und %s."), parts))
		"enemies":
			lines.add_child(_text(_stats(entry), UiTheme.INK))
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
		"bosses":
			if secret:
				lines.add_child(_prose(entry["hint"], UiTheme.GOLD))
				return card
			if entry.get("secret", false):
				var where := Lang.t("Kommt in den Überstunden der Mining-Halle")
				if id == str(EnemyTypes.YACHT_INVESTOR):
					where = Lang.t("Kommt in den Überstunden der Steueroase")
				elif id == str(EnemyTypes.HAUSMEISTER):
					where = Lang.t("Kommt in den Überstunden der Singularität")
				lines.add_child(_text(where, UiTheme.INK))
				lines.add_child(_text(_stats(entry), UiTheme.INK))
				lines.add_child(_prose(entry["text"], UiTheme.MUTED))
				return card
			lines.add_child(_text(Lang.t("Kommt um %s Uhr") % str(entry.get("time", "")), UiTheme.INK))
			var map := Encyclopedia.map_of_boss(int(entry["kind"]))
			if map != "":
				lines.add_child(_sentence(Lang.t("Endboss der Karte %s"), [_link("maps", map, entry["model"])]))
			lines.add_child(_text(_stats(entry), UiTheme.INK))
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
		"maps":
			lines.add_child(_text(str(entry["role"]), UiTheme.MUTED))
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			var perks: Array = Maps.get_map(id)["perks"]
			if not perks.is_empty():
				var translated := PackedStringArray(perks.map(func(p: String) -> String: return Lang.t(p)))
				lines.add_child(_text(" · ".join(translated), UiTheme.GREEN))
			if Maps.get_map(id).has("rule"):
				lines.add_child(_text(Lang.t("Kartenregel: %s") % Lang.t(str(Maps.get_map(id)["rule"])), UiTheme.GOLD))
			# Solange der Endboss einer Karte gebaut wird (Probelauf, F_DRAFT), nur sein Name ohne Verweis
			var boss := Encyclopedia.boss_of_map(id)
			var finale: Variant = str(entry["finale"]) if int(EnemyTypes.TYPES[boss].get("flags", 0)) & EnemyTypes.F_DRAFT \
				else _link("bosses", str(boss), entry["finale"])
			if Maps.has_duty(id):
				# Ab Ebene 2: um 16 Uhr die Altlasten, um 17 Uhr der Pflichttermin
				lines.add_child(_sentence(Lang.t("Endboss um 17 Uhr: %s"), [finale]))
			else:
				lines.add_child(_sentence(Lang.t("Endboss um 16 Uhr: %s"), [finale]))
			if locked:
				lines.add_child(_text(Unlocks.map_hint(id), UiTheme.GOLD))
		"interns":
			lines.add_child(_text(str(entry["title"]), UiTheme.MUTED))
			var aura := _text(Lang.t("Aura: %s") % entry["aura"], Interns.get_intern(id)["color"])
			lines.add_child(aura)
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
			lines.add_child(_sentence(Lang.t("Fundort: %s"), [_link("maps", entry["map"], entry["place"])]))
			lines.add_child(_text(Lang.t("Gefunden: im Charakterbildschirm als Kollege wählbar."), UiTheme.GREEN))
		_:
			lines.add_child(_prose(entry["text"], UiTheme.MUTED))
	return card


## Was der Spieler noch nicht hat: Figuren und Models (Unlocks), Waffen, die nicht in seinem Pool sind, der geheime Boss
## vor der ersten Begegnung.
func _locked(key: String, id: String) -> bool:
	match key:
		"heroes":
			return not Unlocks.hero_open(id)
		"maps":
			return not Unlocks.map_open(id)
		"weapons":
			return not Profile.has_weapon(id)
		"evolutions":
			# Die geheime Entwicklung erst, wenn die geheime Waffe frei ist
			return id in Items.SECRET_EVOLUTIONS and not Unlocks.weapon_ready(Items.SECRET[0])
		"bosses":
			# Die geheimen Bosse (Mining-Halle, Steueroase, Singularität) erst nach der ersten Begegnung
			if id == str(EnemyTypes.CEO_LEDER):
				return not Unlocks.boss_seen()
			if id == str(EnemyTypes.HAUSMEISTER):
				return not Unlocks.boss_seen(Unlocks.SECRET_HAUSMEISTER)
			return id == str(EnemyTypes.YACHT_INVESTOR) and not Unlocks.boss_seen(Unlocks.SECRET_YACHT)
		"pickups":
			# Der Backofen erst, wenn Die Grafikkarte gefunden ist (er bringt sie), der Schließfach-Koffer mit dem Konto
			if id == "schliessfach":
				return not Unlocks.offshore_found()
			return id == "backofen" and not Unlocks.weapon_ready(Items.SECRET[0])
		"passives":
			# Das Offshore-Konto erst nach dem Fund
			return id in Items.SECRET_PASSIVES and not Unlocks.offshore_found()
		"interns":
			# Erst gefunden (mit „Alles entsperren“ alle)
			return not Interns.is_found(id)
	return false


## Gesperrt und dazu ganz verborgen („???“ statt Name und Bild): Bosse vor der ersten Begegnung, die geheime Waffe vor
## ihrem Fund, das Offshore-Konto und sein Koffer vor dem Fund, Praktikanten vor ihrem Fund.
func _hidden(key: String, id: String) -> bool:
	match key:
		"bosses", "passives", "interns":
			return true
		"pickups":
			return id == "schliessfach" or not Unlocks.weapon_ready(Items.SECRET[0])
	return not Unlocks.weapon_ready(Items.SECRET[0])


func _title(key: String, entry: Dictionary) -> String:
	if key == "maps":
		return str(entry["model"])
	if entry.get("twins", false):
		return Lang.t("Synergie-Zwillinge")
	return str(entry["name"])


## Stand einer Waffe wie in der Beschaffung: von Anfang an im Pool, beschafft, zu beschaffen (Preis) oder gesperrt
## (Bedingung mit Stand, Preis danach).
func _weapon_state(id: String) -> Label:
	var cost := Fmt.integer(Skills.price(Skills.weapon_key(id), 0))
	if id in Skills.OPEN_WEAPONS:
		return _text(Lang.t("Von Anfang an im Pool."), UiTheme.MUTED)
	if Profile.has_weapon(id):
		return _text(Lang.t("Beschafft: im Pool aller Figuren."), UiTheme.GREEN)
	if Unlocks.weapon_ready(id):
		return _text(Lang.t("Zu beschaffen für %s Token-Cache.") % cost, UiTheme.CYAN)
	return _text(Unlocks.weapon_hint(id) + " " + Lang.t("Preis danach: %s Token-Cache.") % cost, UiTheme.GOLD)


## Leben, Tempo und Schaden eines Gegners; beim Aufsichtsrat drei Köpfe zu je diesem Leben.
func _stats(entry: Dictionary) -> String:
	var kind := int(entry["kind"])
	var hp := Fmt.integer(float(EnemyTypes.TYPES[kind]["hp"]))
	if kind in Bosses.BOARD:
		hp = "%d × %s" % [Bosses.BOARD.size(), hp]
	return Lang.t("Leben %s · Tempo %d · Schaden %d") % [hp, int(entry["speed"]), int(entry["power"])]


## Bilder eines Eintrags in der Bildspalte: Sets zeigen ihre drei Gegenstände, Bosse ihre weiteren Köpfe (zwei Spalten).
func _pictures(key: String, entry: Dictionary, locked: bool) -> Control:
	var names: Array = []
	if key == "sets":
		for part in entry["part_ids"]:
			for passive in data["passives"]:
				if passive["id"] == part:
					names.append(passive["img"])
	else:
		names.append(entry["img"])
		names.append_array(entry.get("more", []))
	var holder := HBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.custom_minimum_size.x = PICTURE_WIDTH[key]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grid := GridContainer.new()
	# Gegner mit Kartenkleidung zeigen das zweite Bild darunter, damit die Bildspalte schmal bleibt
	grid.columns = 3 if key == "sets" else (1 if key == "enemies" else 2)
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(grid)
	for name in names:
		grid.add_child(_picture(name, 1 if key == "maps" else 2, locked))
	return holder


## Ein Bild aus den Spiel-Atlanten, ganzzahlig vergrößert; gesperrt gedämpft mit Schloss (auf großen Bildern mittig,
## an Bildzeichen unten rechts).
func _picture(name: String, scale: int, locked: bool) -> TextureRect:
	var pic: Array = images[name]
	var atlas := AtlasTexture.new()
	atlas.atlas = pic[0]
	atlas.region = pic[1]
	var rect := TextureRect.new()
	rect.texture = atlas
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.custom_minimum_size = (pic[1] as Rect2).size * scale
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if locked:
		rect.self_modulate = LOCKED_TINT
		var lock := TextureRect.new()
		lock.texture = Art.icon("schloss")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_SCALE
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if rect.custom_minimum_size.x > 32.0:
			lock.set_anchors_preset(Control.PRESET_CENTER)
			lock.offset_left = -16
			lock.offset_top = -16
			lock.offset_right = 16
			lock.offset_bottom = 16
		else:
			lock.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			lock.offset_left = -11
			lock.offset_top = -11
			lock.offset_right = 5
			lock.offset_bottom = 5
		rect.add_child(lock)
	return rect


func _text(text: String, color: Color) -> Label:
	var label := UiTheme.label(text, 13, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Fließtext eines Eintrags: die letzten beiden Wörter fest verbunden (geschütztes Leerzeichen, steht in der Schrift),
## damit nie ein einzelnes Wort allein in der letzten Zeile steht.
func _prose(text: String, color: Color) -> Label:
	var cut := text.rfind(" ")
	if cut > 0:
		text = text.substr(0, cut) + char(0xA0) + text.substr(cut + 1)
	return _text(text, color)


## Satz mit Verweisen: Jedes %s im (schon übersetzten) Satz wird der nächste Verweis. Die Wörter fließen einzeln um; was
## ohne Leerzeichen an einem Verweis hängt (Satzzeichen), bleibt bei ihm. Chinesisch und Japanisch kennen keine
## Leerzeichen: Dort fließt der Text in Stücken zu CJK_CHUNK Zeichen um (ohne Lücke dazwischen), Satzzeichen und kleine
## Kana bleiben am Stück davor (bis 09.12.2026 war der ganze Satz ein Stück und machte die Enzyklopädie auf Japanisch
## breiter als das Bild, gefunden mit tools/textcheck.gd --raender=1).
func _sentence(template: String, links: Array) -> HFlowContainer:
	var cjk := Lang.cjk()
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 0 if cjk else _space_width())
	flow.add_theme_constant_override("v_separation", 0)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Gruppen ohne Leerzeichen dazwischen: Wörter als Text, Verweise als Knöpfe
	var groups: Array = [[]]
	var word := ""
	var next := 0
	var k := 0
	while k < template.length():
		if template.substr(k, 2) == "%s":
			if word != "":
				groups[-1].append(word)
				word = ""
			groups[-1].append(links[next] if next < links.size() else "")
			next += 1
			k += 2
			continue
		var c := template[k]
		if c == " ":
			if cjk:
				word += c
			if word != "":
				groups[-1].append(word)
				word = ""
			if not (groups[-1] as Array).is_empty():
				groups.append([])
		elif cjk and c.unicode_at(0) > 0x2FF and not c in CJK_NO_START and _cjk_run(word) >= CJK_CHUNK:
			# Neues Stück: Was bisher da ist, endet hier
			groups[-1].append(word)
			word = ""
			groups.append([])
			word = c
		elif cjk and c.unicode_at(0) > 0x2FF and not c in CJK_NO_START and not (groups[-1] as Array).is_empty() \
				and word == "" and groups[-1][-1] is Control:
			# Nach einem Verweis darf umgebrochen werden
			groups.append([])
			word = c
		else:
			word += c
		k += 1
	if word != "":
		groups[-1].append(word)
	for group in groups:
		if group.size() == 1:
			flow.add_child(_piece(group[0]))
		elif group.size() > 1:
			var glued := HBoxContainer.new()
			glued.add_theme_constant_override("separation", 0)
			glued.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for part in group:
				glued.add_child(_piece(part))
			flow.add_child(glued)
	return flow


## CJK-Zeichen am Ende eines Worts (lateinische Wörter darin wie „Ping“ zählen nicht)
static func _cjk_run(word: String) -> int:
	var count := 0
	for i in range(word.length() - 1, -1, -1):
		if word.unicode_at(i) <= 0x2FF:
			break
		count += 1
	return count


func _piece(part: Variant) -> Control:
	return part if part is Control else UiTheme.label(str(part), 13, UiTheme.INK)


## Verweis auf einen anderen Eintrag: Knopf im Satz, cyan unterstrichen, mit Fokus golden umrahmt. Wischen über ihn
## scrollt trotzdem (Maus geht an die Liste weiter).
func _link(section: String, id: String, text: String) -> Button:
	var link := Button.new()
	link.text = text
	link.focus_mode = Control.FOCUS_ALL
	link.mouse_filter = Control.MOUSE_FILTER_PASS
	link.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var styles := _link_look()
	for state in styles:
		link.add_theme_stylebox_override(state, styles[state])
	link.add_theme_color_override("font_color", UiTheme.CYAN)
	link.add_theme_color_override("font_hover_color", Color.WHITE)
	link.add_theme_color_override("font_focus_color", UiTheme.GOLD)
	link.add_theme_color_override("font_pressed_color", UiTheme.GOLD)
	link.add_theme_color_override("font_hover_pressed_color", UiTheme.GOLD)
	link.set_meta("target", [section, id])
	link.set_meta("card", _card_now)
	link.pressed.connect(_follow.bind(section, id))
	link.focus_entered.connect(_on_stop_focus.bind(link))
	_building.append(link)
	return link


func _follow(section: String, id: String) -> void:
	if Time.get_ticks_msec() - opened_at < GUARD_MS:
		return
	Sfx.play("select")
	jump(section, id)


## Fokus der Reihe nach: hoch und runter durch Einträge und Verweise, rechts zum nächsten Verweis im selben Eintrag,
## links zurück (im Eintrag zum vorigen Verweis, sonst zu den Abschnitten). Über dem ersten liegt der Zurück-Knopf.
func _chain(key: String, list: Array) -> void:
	for k in list.size():
		var stop: Control = list[k]
		var before: Control = list[k - 1] if k > 0 else back_button
		var after: Control = list[k + 1] if k + 1 < list.size() else stop
		stop.focus_neighbor_top = stop.get_path_to(before)
		stop.focus_neighbor_bottom = stop.get_path_to(after)
		var inside_before: bool = stop is Button and before.get_meta("card", null) == stop.get_meta("card")
		stop.focus_neighbor_left = stop.get_path_to(before if inside_before else tabs[key])
		var inside_after: bool = after != stop and after is Button and after.get_meta("card") == stop.get_meta("card")
		stop.focus_neighbor_right = stop.get_path_to(after if inside_after else stop)


## Abschnitte untereinander, darüber der Zurück-Knopf; links bleibt man stehen.
func _link_tabs() -> void:
	var keys := Encyclopedia.SECTIONS
	for k in keys.size():
		var tab: Control = tabs[keys[k]]
		tab.focus_neighbor_top = tab.get_path_to(tabs[keys[k - 1]] if k > 0 else back_button)
		tab.focus_neighbor_bottom = tab.get_path_to(tabs[keys[k + 1]] if k + 1 < keys.size() else tab)
		tab.focus_neighbor_left = tab.get_path_to(tab)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT]:
		back_button.set_focus_neighbor(side, back_button.get_path_to(back_button))


## Mit Tastatur oder Gamepad zu einem Abschnitt: gleich zeigen (Blättern mit dem Steuerkreuz).
func _on_tab_focus(key: String) -> void:
	if key != current:
		Sfx.play("select", 0.9)
		show_section(key)


## Abschnitt angeklickt, angetippt oder mit Enter/A gewählt: zeigen; mit Tastatur oder Gamepad weiter zum ersten Eintrag.
func _pick_tab(key: String) -> void:
	if Time.get_ticks_msec() - opened_at < GUARD_MS:
		return
	if key != current:
		Sfx.play("select", 0.9)
	show_section(key)
	if not pointer and is_inside_tree():
		(stops[key][0] as Control).grab_focus()


## Abschnitt vor oder zurück (LB/RB, Q/E), im Kreis. Wer gerade in den Abschnitten ist, bleibt dort, sonst geht es zum
## ersten Eintrag.
func _step(direction: int) -> void:
	var keys := Encyclopedia.SECTIONS
	var key: String = keys[posmod(keys.find(current) + direction, keys.size())]
	var in_tabs := is_inside_tree() and get_viewport().gui_get_focus_owner() in tabs.values()
	Sfx.play("select", 0.9)
	show_section(key)
	if is_inside_tree():
		((tabs[key] if in_tabs else stops[key][0]) as Control).grab_focus()


## Tastatur und Gamepad: Fokus sichtbar halten, in _process, wenn das Layout steht (nach einem Wechsel des Abschnitts ist
## die Liste gerade erst gebaut). Nach einem Sprung scrollt _reveal_target, bei Maus und Finger nichts.
func _on_stop_focus(control: Control) -> void:
	if pointer or control == _reveal_target:
		return
	_keep_visible = control


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _keep_visible != null:
		if is_instance_valid(_keep_visible) and _keep_visible.is_visible_in_tree():
			scroll.ensure_control_visible(_keep_visible)
		_keep_visible = null
	# Nach einem Sprung den Eintrag nach oben holen, sobald das Layout steht (ein Bild später)
	if _reveal_target != null:
		_reveal_wait -= 1
		if _reveal_wait <= 0:
			if is_instance_valid(_reveal_target) and _reveal_target.is_visible_in_tree():
				scroll.scroll_vertical = maxi(0, int(_reveal_target.global_position.y - content.global_position.y) - 2)
			_reveal_target = null
	# Rechter Stick scrollt (jedes Gamepad)
	var push := 0.0
	for device in Input.get_connected_joypads():
		var value := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		if absf(value) > absf(push):
			push = value
	if absf(push) < STICK_DEAD:
		_stick_rest = 0.0
		return
	_stick_rest += push * STICK_SPEED * delta
	var whole := int(_stick_rest)
	_stick_rest -= whole
	scroll.scroll_vertical += whole


## Woher die letzte Eingabe kam (Maus und Finger oder Tasten und Gamepad); nichts wird hier verbraucht.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
		pointer = true
	elif event is InputEventKey or event is InputEventJoypadButton:
		pointer = false
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		pointer = false


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and handle(event):
		get_viewport().set_input_as_handled()


## Tasten und Knöpfe der Enzyklopädie, true, wenn verbraucht: Zurück mit B, Esc und der Menütaste (sie gehen so nicht an
## die Pause oder das Titelbild weiter), Abschnitte mit LB/RB und Q/E (die Schultertasten schalten hier nicht die Musik
## weiter), Bild auf/ab scrollt.
func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if event.is_action_pressed("ui_cancel") or (InputMap.has_action("pause") and event.is_action_pressed("pause")):
		close()
		return true
	var step := 0
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			step = -1
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			step = 1
	elif event is InputEventKey and event.pressed:
		var key: int = event.physical_keycode
		if key == KEY_PAGEUP or key == KEY_PAGEDOWN:
			var page := int(scroll.size.y * PAGE)
			scroll.scroll_vertical += -page if key == KEY_PAGEUP else page
			return true
		if not event.echo and key == KEY_Q:
			step = -1
		elif not event.echo and key == KEY_E:
			step = 1
	if step == 0:
		return false
	_step(step)
	return true


## Die Tafel füllt den Schirm bis auf einen schmalen Rand, auf breiten Schirmen höchstens MAX_WIDTH breit und mittig.
func _fit() -> void:
	var side := MARGIN + floorf(maxf(0.0, size.x - 2.0 * MARGIN - MAX_WIDTH) / 2.0)
	frame.offset_left = side
	frame.offset_right = -side
	frame.offset_top = MARGIN
	frame.offset_bottom = -MARGIN


## Oben: womit man die Abschnitte wechselt (passend zum Gerät), oder der Hinweis von open.
func _label_hint() -> void:
	if note != "":
		hint.text = note
		hint.add_theme_color_override("font_color", UiTheme.GOLD)
		return
	hint.add_theme_color_override("font_color", UiTheme.MUTED)
	if OS.has_feature("mobile") and not InputPrompts.pad:
		hint.text = ""
	else:
		hint.text = Lang.t("%s %s Abschnitt wechseln") % [InputPrompts.key("Q", "LB"), InputPrompts.key("E", "RB")]


## Der gezeigte Abschnitt links in Gold und eingedrückt.
func _mark_tabs() -> void:
	for key in tabs:
		var tab: Button = tabs[key]
		if key == current:
			tab.add_theme_color_override("font_color", UiTheme.GOLD)
			tab.add_theme_stylebox_override("normal", _slim_styles["pressed"])
		else:
			tab.remove_theme_color_override("font_color")
			tab.add_theme_stylebox_override("normal", _slim_styles["normal"])


## Knöpfe der Abschnitte: wie alle Knöpfe (UiTheme), aber flacher, damit alle elf auch auf 320 Pixel Höhe passen. Seit
## den Praktikanten (elfter Abschnitt) in der engen Schrift der Karten (OptionCard.font, 17 statt 22 Pixel Zeilenhöhe):
## Sonst stand der letzte Reiter in den lateinischen Sprachen bei 600 × 320 unter dem Bildrand (Review zu #53).
static func _slim(button: Button) -> void:
	button.add_theme_font_override("font", OptionCard.font("regular"))
	button.add_theme_font_size_override("font_size", OptionCard.font_size("regular"))
	if _slim_styles.is_empty():
		var theme := UiTheme.make()
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var style := theme.get_stylebox(state, "Button").duplicate() as StyleBox
			style.content_margin_top = 1
			style.content_margin_bottom = 1
			_slim_styles[state] = style
	for state in _slim_styles:
		button.add_theme_stylebox_override(state, _slim_styles[state])
	button.custom_minimum_size = Vector2(0, 18)


## Aussehen der Verweise: ohne Fläche, unten eine Linie, beim Überfahren hinterlegt, mit Fokus golden umrahmt.
static func _link_look() -> Dictionary:
	if _link_styles.is_empty():
		var normal := UiTheme.box(Color(0, 0, 0, 0), Color("#3d7f9e"), 0, 0)
		normal.draw_center = false
		normal.border_width_bottom = 1
		# Ohne Rand links und rechts: bündig mit dem Text, Satzzeichen rücken heran
		normal.content_margin_bottom = 1
		var hover := normal.duplicate() as StyleBoxFlat
		hover.draw_center = true
		hover.bg_color = Color("#2c3558")
		hover.border_color = UiTheme.CYAN
		hover.expand_margin_left = 1
		hover.expand_margin_right = 1
		var focus := UiTheme.box(Color(0, 0, 0, 0), UiTheme.GOLD, 1, 0)
		focus.draw_center = false
		focus.expand_margin_left = 1
		focus.expand_margin_right = 1
		_link_styles = {"normal": normal, "hover": hover, "pressed": hover, "hover_pressed": hover, "disabled": normal,
			"focus": focus}
	return _link_styles


static func _card_style(focused: bool) -> StyleBoxFlat:
	if _card_styles.is_empty():
		# Wie bis 0.34 die Angebote beim Aufstieg (als Liste, seitdem Karten)
		_card_styles = [UiTheme.box(Color("#1d2238"), UiTheme.EDGE, 2, 5),
			UiTheme.box(Color("#2a3152"), UiTheme.GOLD, 2, 5)]
	return _card_styles[1 if focused else 0]


## Abstand zwischen den Wörtern eines Satzes mit Verweisen: so breit wie ein Leerzeichen der Schrift.
static func _space_width() -> int:
	if _space <= 0:
		_space = maxi(3, roundi(Art.font().get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x))
	return _space
