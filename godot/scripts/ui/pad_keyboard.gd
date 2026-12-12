class_name PadKeyboard
extends CanvasLayer
## Bildschirmtastatur fürs Gamepad. Anlass: Valve lehnte den Steam-Build am 02.12.2026 ab („The user is unable to
## properly enter a company name while using only a controller. The virtual keyboard freezes the game/makes the game
## really slow.“). Steams schwebende Tastatur (showFloatingGamepadTextInput) bot der normale Desktop oft gar nicht an, und
## wo sie kam, stand sie im Leerlauf des Titelbilds (Main._update_idle). Die eigene ist überall gleich, auch auf dem Steam
## Deck (eigene Tastaturen sind für „Verified“ erlaubt). Sie öffnet sich mit A auf einem Textfeld, solange das Gamepad die
## Eingabe ist (InputPrompts.pad, watch), und gleich mit einer Tafel, die nach einem neuen Namen fragt
## (CompaniesPanel.open_name). Auf iPhone und iPad bleibt für Touch die Tastatur des Geräts (KeyboardLift); mit Gamepad
## fragt ein angemeldetes Feld sie nicht an.
##
## Tasten: Ziffern, Buchstaben je Sprache (deutsch QWERTZ mit Ä Ö Ü ß, spanisch mit Ñ, ¿ ¡ und Akzenttaste,
## portugiesisch mit Ç und den Akzenttasten ´ ~ ^, sonst QWERTY), Bindestrich, Punkt, & und Apostroph, darunter
## Groß/klein, Leerzeichen, Löschen und Fertig. Akzenttasten sind Tottasten: Sie leuchten, die Vokale zeigen schon die
## Form mit Akzent, der nächste Buchstabe bekommt ihn (´ dann e: é); zweimal ´ gibt spanisch ¨ (ü), portugiesisch ` (à),
## ein Buchstabe ohne Form kommt ohne Akzent, Leerzeichen tippt den Akzent selbst, B oder Löschen hebt ihn auf.
##
## Chinesisch (außer bei Codes): Pinyin. Buchstaben gehen erst in die Silbe (golden hinter dem Text), darüber eine Reihe mit
## bis zu acht passenden Zeichen, häufige zuerst (PinyinData; die Silbe selbst zuerst, dann längere, die so anfangen).
## Steuerkreuz hoch in die Reihe, A setzt das Zeichen ein, LB/RB oder < > blättern, X nimmt das erste, B löscht erst in
## der Silbe; Fertig übernimmt eine offene Silbe als Buchstaben. „拼音/ABC“ (auch Y) schaltet auf lateinische
## Buchstaben, etwa für „AI 科技“; Groß/klein steht daneben als Taste (im Pinyin grau, dort ist alles klein).
##
## Japanisch (außer bei Codes): Kana ohne Kanji. Buchstaben sammeln sich als Romaji (golden hinter dem Text), bis sie eine
## Silbe ergeben (Kana: ka → か, kya → きゃ, kk → っk), - gibt ー. „かな/カナ/ABC“ (auch Y) schaltet reihum zwischen
## Hiragana, Katakana und lateinischen Buchstaben; Fertig, Leerzeichen und Ziffern übernehmen eine offene Silbe (n → ん).
##
## Steuerkreuz oder Stick wählen (am Rand geht es auf der anderen Seite
## weiter), A tippt, B löscht ein Zeichen und schließt bei leerem Feld, X Leerzeichen, Y groß oder klein, die Menütaste
## ist fertig; die Zeile unten sagt es. Der erste Buchstabe und jeder nach einem Leerzeichen kommt groß (Firmennamen), sonst
## klein; Y schaltet für den nächsten um. Getippt wird gleich ins Feld (mit text_changed wie beim Tippen), höchstens
## max_length Zeichen. Nach Fertig hat next den Fokus (etwa „Gründen“), nach dem Schließen mit B wieder das Feld.
##
## Liegt als eigene Ebene über allem (auch über dem Hud und dem Fenster am Rundenende), die Tafel dahinter abgedunkelt; der
## Fokus bleibt in ihr (eigene Wurzel, Nachbarn je Taste). Gamepad und Tasten gehen nur an den Fokus: B, X, Y, die
## Menütaste und die Schultertasten fängt deshalb jede Taste selbst ab (_key_input), dann kommen sie weder beim Titelbild
## (B zurück) noch bei der Musik (Schultertasten) an. Passt auf 600 × 320 Pixel in jeder Sprache (test_pad_keyboard).

## Zu (done: mit Fertig, sonst mit B)
signal closed(done: bool)

## Über Hud (10), unter der Meldung neuer Erfolge (50)
const LAYER := 40
## Reihen mit Zeichen: deutsch QWERTZ mit Umlauten und ß, spanisch und portugiesisch QWERTY mit ihren Buchstaben und
## Akzenttasten (je 11 Spalten), sonst QWERTY (10 Spalten)
const ROWS_DE := ["1234567890ß", "qwertzuiopü", "asdfghjklöä", "yxcvbnm-.&'"]
const ROWS_ES := ["1234567890'", "qwertyuiop´", "asdfghjklñ&", "zxcvbnm-.¿¡"]
const ROWS_PT := ["1234567890'", "qwertyuiop´", "asdfghjklç~", "zxcvbnm-.^&"]
const ROWS_LATIN := ["1234567890", "qwertyuiop", "asdfghjkl'", "zxcvbnm-.&"]
## Unterste Reihe: Taste und Breite in Spalten, zusammen so breit wie die Reihen darüber
const SPECIALS_WIDE := [["shift", 3], ["space", 4], ["delete", 2], ["done", 2]]
const SPECIALS_LATIN := [["shift", 3], ["space", 3], ["delete", 2], ["done", 2]]
## Chinesisch und Japanisch: mit Umschalter (Pinyin/ABC, かな/カナ/ABC)
const SPECIALS_ZH := [["mode", 2], ["shift", 2], ["space", 2], ["delete", 2], ["done", 2]]
## Japanisch: Anzeige des Umschalters je Art (Hiragana, Katakana, lateinisch)
const KANA_MODES := ["かな", "カナ", "ABC"]
## Zeichen je Seite der Pinyin-Auswahl, längste Silbe, höchstens so viele Zeichen zur Wahl
const CANDIDATES := 8
const SPELL_MAX := 6
const CANDIDATES_MAX := 96
## Akzente der Tottasten und was sie aus einem Buchstaben machen (¨ und ` nur über zweimal ´)
const ACCENTS := {
	"´": {"a": "á", "e": "é", "i": "í", "o": "ó", "u": "ú"},
	"¨": {"u": "ü"},
	"`": {"a": "à"},
	"~": {"a": "ã", "o": "õ", "n": "ñ"},
	"^": {"a": "â", "e": "ê", "o": "ô"},
}
## Zweimal ´ je Sprache
const DOUBLE_ACUTE := {"es": "¨", "pt": "`"}
const SPECIAL_TEXTS := {"shift": "Groß/klein", "space": "Leerzeichen", "delete": "Löschen", "done": "Fertig"}
## Eine Taste: Pixel Operator ist bei 16 Pixeln 22 hoch, dazu je 2 Innenabstand (Knöpfe sonst 34)
const KEY := Vector2(34, 26)
const GAP := 3
## Rand der Tafel (UiTheme: PanelContainer) links und rechts zusammen
const PANEL_MARGIN := 20.0
## Wo der Fokus beim Öffnen steht: Reihe und Spalte (q)
const START := Vector2i(1, 0)
## Höchstens so viele Zeichen, wenn das Feld selbst keine Grenze hat
const FREE_MAX := 32

## Die offene Tastatur (höchstens eine), sonst null
static var current: PadKeyboard
## Stile der Tasten (wie UiTheme, nur mit kleinerem Innenabstand), einmal gebaut
static var _styles := {}

var field: LineEdit
## Bekommt nach Fertig den Fokus, wenn es geht (sichtbar, nicht gesperrt), sonst das Feld
var next: Control
## Nur Großbuchstaben (Codes)
var caps := false
## Buchstaben kommen gerade groß
var upper := false
## Akzent der gedrückten Tottaste für den nächsten Buchstaben, sonst leer
var accent := ""
## Chinesisch mit Pinyin-Reihe (nicht bei Codes); Pinyin an (sonst lateinisch), die Silbe, ihre Zeichen und die Seite
var chinese := false
var pinyin_on := false
var spelling := ""
var candidates := ""
var page := 0
var spell: Label
var mode_key: Button
## Japanisch mit Kana (nicht bei Codes); Art der Eingabe aus KANA_MODES (0 Hiragana, 1 Katakana, 2 lateinisch), die
## Romaji der offenen Silbe stehen wie das Pinyin in spelling
var japanese := false
var kana_mode := 0
## Rang je Zeichen aus PinyinData.ORDER, einmal gebaut
static var _rank := {}
## Je Reihe die Tasten als [Knopf, erste Spalte, Breite, Zeichen oder Art]
var rows: Array = []
var panel: PanelContainer
var caption: Label
var preview: Label
var caret: ColorRect
var counter: Label
var hint: Label
var shift_key: Button
var _root: Control
## Die Taste mit dem Fokus (und zuletzt davor), für den Weg aus breiten Tasten zurück in die Spalte, aus der man kam
var _last: Button
## Zuletzt gewählte Taste außerhalb der Reihe der Zeichen (Chinesisch): dorthin nach der Wahl eines Zeichens
var _letters_last: Button
var _blink := 0.0


## Ist gerade eine Tastatur offen? (Das Titelbild blättert dann nicht mit links und rechts durch die Bestenliste.)
static func is_open() -> bool:
	return current != null and is_instance_valid(current) and not current.is_queued_for_deletion()


## Meldet ein Textfeld an: A öffnet die Tastatur, solange das Gamepad die Eingabe ist; after bekommt nach Fertig den
## Fokus; only_caps tippt nur Großbuchstaben (Codes).
static func watch(target: LineEdit, after: Control = null, only_caps := false) -> void:
	var watcher := Watcher.new()
	watcher.name = Watcher.NAME
	watcher.next = after
	watcher.caps = only_caps
	target.add_child(watcher)


## Öffnet die Tastatur für ein Feld, mit den Angaben aus watch, wenn es angemeldet ist.
static func open(target: LineEdit) -> PadKeyboard:
	if is_open():
		current.close(false)
	var keyboard := PadKeyboard.new()
	keyboard.field = target
	var watcher := target.get_node_or_null(Watcher.NAME) as Watcher
	if watcher != null:
		keyboard.next = watcher.next
		keyboard.caps = watcher.caps
	current = keyboard
	target.add_child(keyboard)
	return keyboard


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := UiTheme.dim(0.7)
	add_child(dim)
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.make()
	ScreenFit.keep_safe(_root)
	add_child(_root)
	var layout := layout_for(Lang.current)
	chinese = Lang.current == "zh" and not caps
	pinyin_on = chinese
	japanese = Lang.current == "ja" and not caps
	var columns := (layout[0] as String).length()
	var width := columns * KEY.x + (columns - 1) * GAP
	var list := UiTheme.center_panel(_root, width + PANEL_MARGIN)
	panel = list.get_parent() as PanelContainer
	# Oben, was ins Feld gehört, rechts daneben wie viele Zeichen es sind
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	list.add_child(head)
	caption = UiTheme.label(field.placeholder_text, 13, UiTheme.GOLD, true)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.clip_text = true
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(caption)
	counter = UiTheme.label("", 13, UiTheme.MUTED)
	head.add_child(counter)
	# Darunter der Text mit Schreibmarke: Das Feld selbst liegt unter der Abdunklung
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.SHADOW, UiTheme.GOLD, 2, 3))
	list.add_child(box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 1)
	box.add_child(line)
	preview = UiTheme.label("", 13, UiTheme.INK)
	preview.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(preview)
	spell = UiTheme.label("", 13, UiTheme.GOLD)
	spell.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.add_child(spell)
	caret = ColorRect.new()
	caret.color = UiTheme.GOLD
	caret.custom_minimum_size = Vector2(2, Art.text_size() - 2)
	caret.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caret.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(caret)
	var keys := VBoxContainer.new()
	keys.add_theme_constant_override("separation", GAP)
	list.add_child(keys)
	if chinese:
		var choice := _row(keys)
		var entries: Array = [_key(choice, "prev", 0, 0, 1)]
		for k in CANDIDATES:
			entries.append(_key(choice, "cand%d" % k, 0, k + 1, 1))
		entries.append(_key(choice, "next", 0, CANDIDATES + 1, 1))
		for entry in entries:
			(entry[0] as Button).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		rows.append(entries)
	for text: String in layout:
		var row := _row(keys)
		var entries: Array = []
		for k in text.length():
			entries.append(_key(row, text[k], rows.size(), k, 1))
		rows.append(entries)
	var bottom := _row(keys)
	var specials: Array = SPECIALS_ZH if chinese or japanese else (SPECIALS_WIDE if columns == 11 else SPECIALS_LATIN)
	var last_row: Array = []
	var column := 0
	for spec: Array in specials:
		last_row.append(_key(bottom, spec[0], rows.size(), column, spec[1]))
		column += int(spec[1])
	rows.append(last_row)
	shift_key = _find("shift")
	mode_key = _find("mode")
	if mode_key != null:
		mode_key.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_link()
	_refresh()
	_refresh_kana()
	hint = UiTheme.label("", 13, UiTheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.custom_minimum_size.x = width
	list.add_child(hint)
	_label()
	InputPrompts.watch(_label)
	# Mit Gamepad fragt das Feld die Tastatur des Geräts nicht an (Watcher); falls doch eine steht (Touch), weg damit
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	field.caret_column = field.text.length()
	_auto_case()
	_show_text()
	var first: Button = rows[START.x + (1 if chinese else 0)][START.y][0]
	first.grab_focus()


## Die Reihen mit Zeichen für eine Sprache.
static func layout_for(code: String) -> Array:
	match code:
		"de":
			return ROWS_DE
		"es":
			return ROWS_ES
		"pt":
			return ROWS_PT
	return ROWS_LATIN


func _row(keys: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	keys.add_child(row)
	return row


## Eine Taste: Zeichen (what mit einer Stelle) oder Art (SPECIAL_TEXTS), in Reihe row ab Spalte column, span Spalten breit.
## Tippt schon beim Drücken (nicht erst beim Loslassen), so geht schnelles Tippen.
func _key(parent: HBoxContainer, what: String, row: int, column: int, span: int) -> Array:
	var key := UiTheme.button(Lang.t(SPECIAL_TEXTS[what]) if SPECIAL_TEXTS.has(what) else what)
	key.custom_minimum_size = Vector2(span * KEY.x + (span - 1) * GAP, KEY.y)
	key.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for state in ["normal", "hover", "pressed", "focus"]:
		key.add_theme_stylebox_override(state, _style(state))
	key.set_meta("place", Vector3i(row, column, span))
	key.pressed.connect(_press.bind(what))
	key.gui_input.connect(_key_input.bind(key))
	key.focus_entered.connect(_focused.bind(key))
	parent.add_child(key)
	return [key, column, span, what]


## Stil einer Taste: wie die Knöpfe (UiTheme), aber mit 4 Pixeln Innenabstand seitlich und 2 oben und unten.
static func _style(state: String) -> StyleBox:
	if not _styles.has(state):
		var style := UiTheme.make().get_stylebox(state, "Button").duplicate() as StyleBox
		style.content_margin_left = 4.0
		style.content_margin_right = 4.0
		style.content_margin_top = 2.0
		style.content_margin_bottom = 2.0
		_styles[state] = style
	return _styles[state]


## Nachbarn je Taste: links und rechts im Kreis durch die Reihe, hoch und runter die Taste über der Mitte (von der
## obersten Reihe hoch in die unterste und umgekehrt). Tab geht wie rechts und links.
func _link() -> void:
	for r in rows.size():
		var entries: Array = rows[r]
		for k in entries.size():
			var key: Button = entries[k][0]
			var middle := float(entries[k][1]) + float(entries[k][2]) * 0.5
			key.focus_neighbor_left = key.get_path_to(entries[k - 1][0])
			key.focus_neighbor_right = key.get_path_to(entries[(k + 1) % entries.size()][0])
			key.focus_neighbor_top = key.get_path_to(_at(rows[posmod(r - 1, rows.size())], middle))
			key.focus_neighbor_bottom = key.get_path_to(_at(rows[(r + 1) % rows.size()], middle))
			key.focus_previous = key.focus_neighbor_left
			key.focus_next = key.focus_neighbor_right


## Die Taste einer Reihe, die über Spalte middle liegt (sonst die letzte).
static func _at(entries: Array, middle: float) -> Button:
	for entry in entries:
		if middle < float(entry[1]) + float(entry[2]):
			return entry[0]
	return entries[entries.size() - 1][0]


func _find(what: String) -> Button:
	for entries in rows:
		for entry in entries:
			if entry[3] == what:
				return entry[0]
	return null


## Die Taste für ein Zeichen oder eine Art (für Tests und Fotos), null ohne.
func key_for(what: String) -> Button:
	return _find(what.to_lower() if what.length() == 1 else what)


## Fokus auf einer Taste. Kam er aus einer anderen Reihe auf eine breite Taste (Leerzeichen), führt der Weg zurück in die
## Spalte, aus der er kam, nicht in die Mitte der Taste.
func _focused(key: Button) -> void:
	var before := _last
	_last = key
	if not chinese or (key.get_meta("place") as Vector3i).x != 0:
		_letters_last = key
	if before == null or not is_instance_valid(before):
		return
	var from: Vector3i = before.get_meta("place")
	var to: Vector3i = key.get_meta("place")
	if to.z == 1 or from.x == to.x or from.y < to.y or from.y >= to.y + to.z:
		return
	if from.x == posmod(to.x - 1, rows.size()):
		key.focus_neighbor_top = key.get_path_to(before)
	elif from.x == (to.x + 1) % rows.size():
		key.focus_neighbor_bottom = key.get_path_to(before)


## B, X, Y, die Menütaste und die Schultertasten auf jeder Taste; A drückt die Taste selbst, das Steuerkreuz wählt.
func _key_input(event: InputEvent, key: Button) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()
	elif event is InputEventJoypadButton and event.pressed:
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_X:
				_press("space")
			JOY_BUTTON_Y:
				_press("mode" if chinese or japanese else "shift")
			JOY_BUTTON_START:
				_press("done")
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				# Auf Chinesisch blättern sie die Zeichen, sonst geschluckt: beim Tippen keine Musik weiterschalten
				if chinese:
					_press("prev" if (event as InputEventJoypadButton).button_index == JOY_BUTTON_LEFT_SHOULDER else "next")
			JOY_BUTTON_BACK:
				pass
			_:
				return
	else:
		return
	if key.is_inside_tree():
		key.accept_event()


func _press(what: String) -> void:
	if is_queued_for_deletion():
		return
	if chinese and _press_pinyin(what):
		return
	if japanese and _press_kana(what):
		return
	match what:
		"shift":
			upper = not upper or caps
			Sfx.play("select", 1.1, -4.0)
			_mark_case()
		"space":
			if accent.is_empty():
				_type(" ")
			else:
				# Tottaste und Leerzeichen: der Akzent selbst
				var mark := accent
				accent = ""
				_type(mark)
				_mark_case()
		"delete":
			if not _drop_accent():
				_delete()
		"done":
			accent = ""
			if not spelling.is_empty():
				_commit_letters()
			Sfx.play("select")
			close(true)
		_:
			if ACCENTS.has(what):
				_dead(what)
			else:
				var piece: String = (ACCENTS[accent] as Dictionary).get(what, what) if not accent.is_empty() else what
				accent = ""
				_type(piece.to_upper() if upper else piece)
				_mark_case()


## Pinyin (nur chinesisch): Silbe, Zeichenwahl, Blättern, Umschalten. true, wenn erledigt.
func _press_pinyin(what: String) -> bool:
	if what == "mode":
		if not spelling.is_empty():
			_commit_letters()
		pinyin_on = not pinyin_on
		Sfx.play("select", 1.1, -4.0)
		_auto_case()
		_refresh()
		return true
	if what == "prev" or what == "next":
		var pages := ceili(float(candidates.length()) / CANDIDATES)
		var turned := clampi(page + (-1 if what == "prev" else 1), 0, maxi(pages - 1, 0))
		if turned == page:
			Sfx.play("hurt", 1.3)
		else:
			page = turned
			Sfx.play("select", 1.2, -4.0)
			_refresh()
		return true
	if what.begins_with("cand"):
		_choose(page * CANDIDATES + int(what.substr(4)))
		return true
	if not pinyin_on:
		return false
	if what == "shift":
		Sfx.play("hurt", 1.3)
		return true
	if what.length() == 1 and what >= "a" and what <= "z":
		var limit := field.max_length if field.max_length > 0 else FREE_MAX
		if spelling.length() >= SPELL_MAX or field.text.length() >= limit:
			Sfx.play("hurt", 1.3)
		else:
			spelling += what
			page = 0
			candidates = lookup(spelling)
			Sfx.play("select", 1.3, -4.0)
			_refresh()
		return true
	if spelling.is_empty():
		return false
	match what:
		"delete":
			spelling = spelling.left(-1)
			page = 0
			candidates = lookup(spelling)
			Sfx.play("select", 0.9, -4.0)
			_refresh()
		"done":
			_commit_letters()
			return false
		"space":
			# Das erste sichtbare Zeichen, ohne passendes die Buchstaben
			if candidates.is_empty():
				_commit_letters()
			else:
				_choose(page * CANDIDATES)
		_:
			# Ziffern und Zeichen: erst das erste Zeichen der Silbe, dann sie selbst
			if candidates.is_empty():
				_commit_letters()
			else:
				_choose(page * CANDIDATES)
			return false
	return true


## Kana (nur japanisch): Romaji sammeln und umwandeln, Umschalten, ー. true, wenn erledigt.
func _press_kana(what: String) -> bool:
	if what == "mode":
		if not spelling.is_empty():
			_commit_letters()
		kana_mode = (kana_mode + 1) % KANA_MODES.size()
		Sfx.play("select", 1.1, -4.0)
		_auto_case()
		_refresh_kana()
		return true
	if not kana_on():
		return false
	if what == "shift":
		Sfx.play("hurt", 1.3)
		return true
	if what.length() == 1 and ((what >= "a" and what <= "z") or (what == "'" and not spelling.is_empty())):
		var limit := field.max_length if field.max_length > 0 else FREE_MAX
		if spelling.length() >= SPELL_MAX or field.text.length() >= limit:
			Sfx.play("hurt", 1.3)
			return true
		var made := Kana.feed(spelling + what)
		# Eine Silbe kommt nur ganz ins Feld (kya → きゃ, zwei Zeichen): passt sie nicht mehr, bleibt alles, wie es war
		if field.text.length() + (made[0] as String).length() > limit:
			Sfx.play("hurt", 1.3)
			return true
		spelling = made[1]
		if not (made[0] as String).is_empty():
			_set_text(field.text + _kana(made[0]))
		Sfx.play("select", 1.3, -4.0)
		_refresh_kana()
		return true
	if what == "delete" and not spelling.is_empty():
		spelling = spelling.left(-1)
		Sfx.play("select", 0.9, -4.0)
		_refresh_kana()
		return true
	# Alles andere übernimmt erst die offene Silbe (Fertig, Leerzeichen, Ziffern, Zeichen)
	if not spelling.is_empty():
		_commit_letters()
	if what == "-":
		_type("ー")
		return true
	return false


## Kana gerade an (Hiragana oder Katakana)?
func kana_on() -> bool:
	return japanese and kana_mode < 2


## Hiragana aus Kana.feed in der gewählten Art.
func _kana(text: String) -> String:
	return Kana.katakana(text) if kana_mode == 1 else text


## Umschalter und offene Silbe neu (nur japanisch).
func _refresh_kana() -> void:
	if not japanese:
		return
	mode_key.text = KANA_MODES[kana_mode]
	spell.text = spelling
	_mark_case()
	_show_text()


## Setzt ein Zeichen der Auswahl ins Feld (Nummer über alle Seiten) und leert die Silbe; der Fokus geht aus der Reihe der
## Zeichen zurück zu den Buchstaben.
func _choose(index: int) -> void:
	if index < 0 or index >= candidates.length():
		Sfx.play("hurt", 1.3)
		return
	var chosen := candidates[index]
	spelling = ""
	candidates = ""
	page = 0
	_type(chosen)
	_refresh()
	var owner := _root.get_viewport().gui_get_focus_owner() if _root.is_inside_tree() else null
	if owner != null and owner.has_meta("place") and (owner.get_meta("place") as Vector3i).x == 0 \
			and _letters_last != null and is_instance_valid(_letters_last):
		_letters_last.grab_focus()


## Die offene Silbe als Buchstaben ins Feld (Fertig, Umschalten, ohne passendes Zeichen); auf Japanisch als Kana, soweit
## sie eine ergibt (n → ん).
func _commit_letters() -> void:
	var letters := spelling
	if japanese:
		letters = _kana(Kana.feed(letters, true)[0])
	spelling = ""
	candidates = ""
	page = 0
	var limit := field.max_length if field.max_length > 0 else FREE_MAX
	_set_text((field.text + letters).left(limit))
	_refresh()
	_refresh_kana()


## Zeichen zu einer Silbe ohne Töne (ü als v, lue und nue gehen auch): die Silbe selbst, dann Zeichen längerer Silben, die
## so anfangen, häufige zuerst; die längeren nur bis CANDIDATES_MAX.
static func lookup(text: String) -> String:
	if text.is_empty():
		return ""
	if _rank.is_empty():
		var order := PinyinData.ORDER
		for k in order.length():
			_rank[order[k]] = k
	var exact: String = PinyinData.SYLLABLES.get(text.replace("ue", "ve") if text in ["lue", "nue"] else text, "")
	var seen := {}
	for character in exact:
		seen[character] = true
	var more: Array = []
	for syllable: String in PinyinData.SYLLABLES:
		if syllable.length() > text.length() and syllable.begins_with(text):
			for character in (PinyinData.SYLLABLES[syllable] as String):
				if not seen.has(character):
					seen[character] = true
					more.append(character)
	more.sort_custom(func(a: String, b: String) -> bool: return _rank[a] < _rank[b])
	# Die Silbe selbst ganz (yi hat über 100), gekappt werden nur die längeren
	return exact + "".join(PackedStringArray(more)).left(maxi(0, CANDIDATES_MAX - exact.length()))


## Reihe der Zeichen, Silbe hinter dem Text und Umschalter neu (nur chinesisch).
func _refresh() -> void:
	if not chinese:
		return
	var pages := ceili(float(candidates.length()) / CANDIDATES)
	for entry in rows[0]:
		var what: String = entry[3]
		var key := entry[0] as Button
		if what.begins_with("cand"):
			var index := page * CANDIDATES + int(what.substr(4))
			key.text = candidates[index] if index < candidates.length() else ""
		else:
			key.text = "<" if what == "prev" else ">"
			var open := page > 0 if what == "prev" else page < pages - 1
			if open:
				key.remove_theme_color_override("font_color")
			else:
				key.add_theme_color_override("font_color", UiTheme.MUTED)
	mode_key.text = "拼音" if pinyin_on else "ABC"
	spell.text = spelling
	_mark_case()
	_show_text()


## Eine Tottaste: merkt den Akzent für den nächsten Buchstaben. Zweimal ´ gibt je Sprache ¨ oder `, noch einmal (oder
## dieselbe Taste noch einmal) hebt ihn auf, eine andere Tottaste nimmt ihren.
func _dead(what: String) -> void:
	var double: String = DOUBLE_ACUTE.get(Lang.current, "")
	if accent.is_empty():
		accent = what
	elif what == "´" and accent == "´" and not double.is_empty():
		accent = double
	elif what == accent or (what == "´" and accent == double):
		accent = ""
	else:
		accent = what
	Sfx.play("select", 1.1, -4.0)
	_mark_case()


## Hebt einen gemerkten Akzent auf (B, Löschen); false, wenn keiner da war.
func _drop_accent() -> bool:
	if accent.is_empty():
		return false
	accent = ""
	Sfx.play("select", 0.9, -4.0)
	_mark_case()
	return true


## B: ein Zeichen löschen (oder erst den gemerkten Akzent, die offene Silbe), bei leerem Feld zu (zurück ins Feld).
func _back() -> void:
	if _drop_accent():
		return
	if not spelling.is_empty():
		_press("delete")
		return
	if field.text.is_empty():
		Sfx.play("select", 0.85)
		close(false)
	else:
		_delete()


func _type(piece: String) -> void:
	var limit := field.max_length if field.max_length > 0 else FREE_MAX
	if field.text.length() >= limit:
		Sfx.play("hurt", 1.3)
		return
	_set_text(field.text + piece)
	Sfx.play("select", 1.3, -4.0)


func _delete() -> void:
	if field.text.is_empty():
		Sfx.play("hurt", 1.3)
		return
	_set_text(field.text.left(-1))
	Sfx.play("select", 0.9, -4.0)


## Neuer Text im Feld; meldet ihn wie beim Tippen (text_changed, etwa für CompaniesPanel._check_name).
func _set_text(text: String) -> void:
	field.text = text
	field.caret_column = field.text.length()
	field.text_changed.emit(field.text)
	_auto_case()
	_show_text()


## Groß am Anfang und nach einem Leerzeichen, auch nach ¿ oder ¡ am Wortanfang, sonst klein (Codes immer groß, Pinyin
## immer klein).
func _auto_case() -> void:
	var text := field.text
	if text.ends_with("¿") or text.ends_with("¡"):
		text = text.left(-1)
	upper = (caps or text.is_empty() or text.ends_with(" ")) and not (chinese and pinyin_on) and not kana_on()
	_mark_case()


## Buchstaben zeigen, wie sie kommen (mit gemerktem Akzent schon in seiner Form); Groß/klein leuchtet, solange sie groß
## kommen, eine Tottaste, solange ihr Akzent gemerkt ist (zweimal ´ zeigt dort ¨ oder `). Das ß bleibt (to_upper lässt es).
func _mark_case() -> void:
	var forms: Dictionary = ACCENTS.get(accent, {})
	var source := "´" if accent == "¨" or accent == "`" else accent
	for entries in rows:
		for entry in entries:
			var what: String = entry[3]
			if what.length() != 1:
				continue
			var key := entry[0] as Button
			if ACCENTS.has(what):
				key.text = accent if what == source else what
				if what == source:
					key.add_theme_color_override("font_color", UiTheme.GOLD)
				else:
					key.remove_theme_color_override("font_color")
				continue
			var shown: String = forms.get(what, what)
			key.text = shown.to_upper() if upper else shown
	if shift_key == null:
		return
	if (chinese and pinyin_on) or kana_on():
		shift_key.add_theme_color_override("font_color", UiTheme.MUTED)
	elif upper:
		shift_key.add_theme_color_override("font_color", UiTheme.GOLD)
	else:
		shift_key.remove_theme_color_override("font_color")


func _show_text() -> void:
	preview.text = field.text
	var limit := field.max_length if field.max_length > 0 else FREE_MAX
	counter.text = "%d/%d" % [field.text.length(), limit]
	counter.add_theme_color_override("font_color", UiTheme.RED if field.text.length() >= limit else UiTheme.MUTED)
	_blink = 0.0
	caret.visible = true


## Unten die Knöpfe, solange das Gamepad die Eingabe ist; mit Maus oder Finger (Tasten antippen geht auch) keine. Bricht
## vor einem Teil um, nie nach dem Punkt (UiTheme.join_parts).
func _label() -> void:
	if not InputPrompts.pad:
		hint.text = ""
		return
	var text := Lang.t("A tippt · B löscht, leer zurück · X Leerzeichen · Y groß/klein · %s fertig") \
		% Controls.button_name(JOY_BUTTON_START)
	if chinese:
		text = Lang.t("A tippt · B löscht · X erstes Zeichen · Y Pinyin/ABC · %s/%s blättern · %s fertig") \
			% [Controls.button_name(JOY_BUTTON_LEFT_SHOULDER), Controls.button_name(JOY_BUTTON_RIGHT_SHOULDER),
				Controls.button_name(JOY_BUTTON_START)]
	if japanese:
		text = Lang.t("A tippt · B löscht, leer zurück · X Leerzeichen · Y かな/カナ/ABC · %s fertig") \
			% Controls.button_name(JOY_BUTTON_START)
	hint.text = UiTheme.join_parts(text, hint.custom_minimum_size.x)


## Zu: Fertig gibt next den Fokus (wenn es geht), sonst bekommt ihn das Feld.
func close(done: bool) -> void:
	if is_queued_for_deletion():
		return
	if current == self:
		current = null
	visible = false
	set_process(false)
	var target: Control = field
	if done and next != null and is_instance_valid(next) and next.is_visible_in_tree() \
			and next.focus_mode != Control.FOCUS_NONE and not (next is BaseButton and (next as BaseButton).disabled):
		target = next
	queue_free()
	if is_instance_valid(target) and target.is_visible_in_tree():
		target.grab_focus()
	closed.emit(done)


func _process(delta: float) -> void:
	# Feld weg (Tafel gewechselt, Runde vorbei): Tastatur auch
	if not is_instance_valid(field) or not field.is_visible_in_tree():
		close(false)
		return
	# Der Fokus bleibt in der Tastatur, auch nach einem Klick daneben oder wenn dahinter jemand den Fokus setzt
	var owner := _root.get_viewport().gui_get_focus_owner()
	if (owner == null or not _root.is_ancestor_of(owner)) and _last != null:
		_last.grab_focus()
	# Schreibmarke blinkt (zweimal je Sekunde neu gezeichnet, auch im Leerlauf des Titelbilds)
	_blink += delta
	var shown := fmod(_blink, 1.0) < 0.6
	if caret.visible != shown:
		caret.visible = shown


## Hängt am Feld (watch): A mit Gamepad öffnet die Tastatur statt des Schreibens im Feld; solange das Gamepad die Eingabe
## ist, fragt das Feld keine Tastatur des Geräts an (iPhone, iPad: Sie stünde sonst unter der eigenen).
class Watcher extends Node:
	const NAME := "PadKeyboardWatcher"
	var field: LineEdit
	var next: Control
	var caps := false

	func _ready() -> void:
		field = get_parent() as LineEdit
		field.gui_input.connect(_on_input)
		InputPrompts.watch(_sync)
		_sync()

	func _on_input(event: InputEvent) -> void:
		if InputPrompts.pad and field.editable and event.is_action_pressed("ui_accept") and not PadKeyboard.is_open():
			field.accept_event()
			PadKeyboard.open(field)

	func _sync() -> void:
		field.virtual_keyboard_enabled = not InputPrompts.pad
