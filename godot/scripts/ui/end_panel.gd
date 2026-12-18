class_name EndPanel
extends Control
## Ende der Runde: Feierabend geschafft oder wegrationalisiert, mit Zeit, Stufe, erledigten Finance
## Bros, Tokens, Schaden je Waffe und neuen Bestleistungen. Breit in zwei Spalten (links die Waffen,
## rechts Bestleistung, Token-Cache, Erfolge und Bestenliste), damit es auch mit sechs Waffen und im
## Koop auf 320 Pixel Höhe passt. Über den Knöpfen das Urteil über die Runde (VerdictRow, nach jeder Runde, freiwillig,
## zuerst im Fokus) und nach frühen Toden das Angebot, auf Effort niedrig zu gehen (EffortOffer); beides geht erst beim
## Verlassen des Fensters in die Rundenstatistik (_send_verdict). Beim Öffnen blendet EndReveal die Zahlen und Freischaltungen
## nacheinander ein (seit 0.33): Zahlen zählen hoch, Neue Bestleistung, Erfolge, Freischaltungen und Rahmen springen mit
## Schein, Funken und Ton herein, ein Druck springt zum Endstand; die Labels tragen ihre Endtexte von Anfang an.

signal retry_requested
signal title_requested

## Schutzzeit nach dem Öffnen; davor wirkt die Runde schon 0,9 bis 1,4 s nach (bis 0.17.5 900 ms, zusammen bis 2,3 s
## vom Ende bis zum ersten wirksamen Druck)
const GUARD_MS := 450
## Breite der Liste in der Tafel (600 minus 2 × 10 Rand) und der rechten Spalte (Spalten 1,1 : 1, 14 Abstand)
const LIST_WIDTH := 580.0
const SIDE_WIDTH := (LIST_WIDTH - 14.0) / 2.1
const SMALL_LINE_SPACING := 2
## Wenigstens so hoch bleiben die Spalten, wenn sie rollen müssen (zwei Zeilen)
const COLUMNS_MIN := 46.0
## Der rechte Stick rollt die Spalten, wenn sie rollen müssen (Pixel je Sekunde bei vollem Ausschlag, tote Zone): Der Fokus
## liegt auf den Knöpfen darunter, in den Spalten gibt es nichts zu fokussieren (Full Controller Support, Steam Deck)
const STICK_SPEED := 420.0
const STICK_DEAD := 0.25
## Geschütztes Leerzeichen: hält beim Umbruch zusammen, was zusammengehört („100 Feierabend“, „9:00 AM“)
const NBSP := "\u00a0"
## Ziffernleerzeichen: so breit wie eine Ziffer, unteilbar; füllt beim Hochzählen die Stellen auf, die noch fehlen. Für Punkt und
## Komma dazwischen das schmale geschützte Leerzeichen (in der chinesischen Schrift ist das geschützte Leerzeichen so breit wie
## eine Ziffer, das schmale nur wie der Punkt)
const FIGURE := "\u2007"
const NARROW := "\u202f"
## Alle vier Zahlen der Zeile unter dem Titel fertig (_numbers_line)
const FULL := [1.0, 1.0, 1.0, 1.0]

var title: Label
var subtitle: Label
var numbers: Label
var weapon_rows: VBoxContainer
## Um die Spalten (Waffen | Bestleistung, Token-Cache, Erfolge, Bestenliste): rollt nur, wenn das Fenster sonst nicht in
## die Höhe passt (_fit), damit Urteil, Angebot und Knöpfe immer zu sehen sind
var columns_scroll: ScrollContainer
var records: Label
var cache_line: Label
var cache_parts: Label
var achievements_line: Label
var unlocks_line: Label
## Neue Rahmen in der Figurenwahl (Achievements.run_frames) in der Farbe des höchsten
var frames_line: Label
var goal_line: Label
## Tipp nach einer Pechsträhne, eigene Zeile unter dem nächsten Ziel
var tip_line: Label
## Nach frühen Toden in Folge: Effort niedrig anbieten (unter dem Tipp)
var offer: EffortOffer
## Urteil über die Runde (über den Knöpfen)
var verdict: VerdictRow
## Wofür das Urteil gilt: Kennung der Runde und Teil („tag“ bis zum Feierabend, „ueberstunden“), leer ohne Urteil
var verdict_key := ""
var verdict_part := "tag"
## Schon gesendete Urteile (Runde/Teil): je Runde und Teil höchstens einmal
var verdict_sent := {}
## Enter oder A auf der Urteilszeile ohne gewählten Knopf: übersprungen, der Fokus ist bei Nochmal
var verdict_skipped := false
## Für welche Runde das Angebot schon im Fenster stand (open kommt für dieselbe Runde auch zweimal)
var offer_run := ""
## Im Browser: Rückruf für pagehide und visibilitychange (Seite zu oder im Hintergrund)
var _page_hidden: JavaScriptObject
var retry: Button
var opened_at := 0
var result: Dictionary
## Einblendung der Zahlen und Freischaltungen nach dem Öffnen
var reveal: EndReveal
## Wo die Teile der Zeilen (Neue Erfolge, Freigeschaltet, Neuer Rahmen) im Text stehen, je Zeile (_spans_of)
var _spans := {}
## Die Zeile „Neue Bestleistung“ (Tagesbestes, Rekord der Überstunden) zeigt etwas Neues: Sie springt dann herein
var _record_new := false
## Was der Token-Cache zeigt (zählt hoch) und die Schadenszeilen der Waffen: Label, Schaden, kompakt (Koop)
var _cache_earned := 0
var _damage_rows: Array = []
## Verbucht (commit): für welche Runde und was dabei herauskam
var committed_run := ""
var committed := {}
## Für welche Runde der Feierabend mit dem Stand von 17 Uhr verbucht ist: nur dann kommt am Ende der Überstunden dazu,
## was seit 17 Uhr geschah (commit_overtime), sonst zählte es doppelt
var closing_run := ""
var board: Leaderboard
var board_status: Label
## Was zuletzt an die Bestenliste ging (_board_start): Kennung (Runde, dazu „/ue“ für die Überstunden) und Ergebnis. Der
## Eintrag geht schon beim Verbuchen los (commit, commit_overtime), nicht erst mit dem Fenster: Dazwischen steht der
## Rückblick, bis „Weiter“ gedrückt wird (Codex-Review zu #75); wer dort schließt, verlöre sonst den Eintrag, und über
## einen Monatswechsel landete derselbe Feierabend in zwei Monatslisten. open schickt ihn dann nicht noch einmal.
var _board_key := ""
var _board_result: Dictionary = {}
## Nummer der zuletzt gestellten Anfrage (Leaderboard.submit, 0: keine): Platz, „später“ und Fehler zählen nur für sie
## (_current), auch im Tagesauftrag, wo Feierabend und Überstunden dieselbe Runde und Liste haben
var _board_request := 0
var name_row: HBoxContainer
var name_edit: LineEdit
## Die Runde (setzt das Hud): für Überstunden
var game: Game
## Nach einem Feierabend: Überstunden machen (der Hinweis steht im Tooltip, das Fenster ist schon voll; online steht
## unter der Bestenliste, wer noch fehlt). Der Tooltip sagt auch, was in Überstunden zählt (_apply_modes).
var overtime_button: Button
## Rest unter einem Pixel beim Rollen mit dem Stick
var _stick_rest := 0.0
## Verbucht (commit_overtime): für welche Runde und was die Überstunden brachten
var overtime_run := ""
var overtime_booked := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.7))
	var list := UiTheme.center_panel(self, 600.0)
	title = UiTheme.title("")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	subtitle = UiTheme.label("", 13, UiTheme.MUTED)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(subtitle)
	numbers = UiTheme.label("", 13, UiTheme.INK)
	numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	numbers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(numbers)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns_scroll = ScrollContainer.new()
	columns_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns_scroll.follow_focus = true
	list.add_child(columns_scroll)
	columns_scroll.add_child(columns)
	weapon_rows = VBoxContainer.new()
	weapon_rows.add_theme_constant_override("separation", 1)
	weapon_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_rows.size_flags_stretch_ratio = 1.1
	columns.add_child(weapon_rows)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_child(side)
	records = UiTheme.label("", 13, UiTheme.GOLD)
	records.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	records.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(records)
	cache_line = UiTheme.label("", 13, UiTheme.GOLD, true)
	cache_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cache_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(cache_line)
	cache_parts = UiTheme.label("", 13, UiTheme.MUTED)
	cache_parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cache_parts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(cache_parts)
	# Nicht fett: die Farbe reicht als Hervorhebung, fett bleibt nur der Token-Cache
	achievements_line = UiTheme.label("", 13, UiTheme.CYAN)
	achievements_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	achievements_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(achievements_line)
	unlocks_line = UiTheme.label("", 13, UiTheme.GREEN)
	unlocks_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlocks_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(unlocks_line)
	frames_line = UiTheme.label("", 13, UiTheme.GREEN)
	frames_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frames_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(frames_line)
	board = Leaderboard.new()
	board.listed.connect(_listed)
	board.failed.connect(_failed)
	board.delayed.connect(_delayed)
	add_child(board)
	board_status = UiTheme.label("", 13, UiTheme.MUTED)
	board_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(board_status)
	name_row = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	side.add_child(name_row)
	name_edit = UiTheme.line_edit()
	KeyboardLift.watch(name_edit)
	name_edit.max_length = Leaderboard.NAME_LENGTH
	name_edit.placeholder_text = Lang.t("Spitzname für die Bestenliste")
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(_text: String) -> void: _enter())
	name_row.add_child(name_edit)
	var enter := UiTheme.button(Lang.t("Eintragen"))
	enter.pressed.connect(_enter)
	name_row.add_child(enter)
	# Mit Gamepad die Bildschirmtastatur (auch unter Steam, wenn die Bestenliste scheiterte und das Feld erscheint)
	PadKeyboard.watch(name_edit, enter)
	# Nächstes Ziel und Tipp über die ganze Breite unter den Spalten: die Tafel bleibt ausgeglichen
	goal_line = UiTheme.label("", 13, UiTheme.INK)
	goal_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(goal_line)
	tip_line = UiTheme.label("", 13, UiTheme.MUTED)
	tip_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(tip_line)
	offer = EffortOffer.new()
	offer.guard = _settled
	offer.answered.connect(_offer_answered)
	list.add_child(offer)
	verdict = VerdictRow.new()
	verdict.guard = _settled
	verdict.picked.connect(_verdict_picked)
	verdict.skipped.connect(_verdict_skipped)
	list.add_child(verdict)
	# Mit Faltzone (iPhone Duo) eine Lücke über der Falte
	var buttons := FoldRow.new()
	buttons.add_theme_constant_override("separation", 8)
	list.add_child(buttons)
	retry = _pressable(UiTheme.button(Lang.t("Nochmal")))
	retry.pressed.connect(func() -> void:
		if _counts(retry):
			_leave_offer()
			_send_verdict()
			retry_requested.emit())
	buttons.add_child(retry)
	overtime_button = _pressable(UiTheme.button(Lang.t("Überstunden machen")))
	overtime_button.pressed.connect(_start_overtime)
	overtime_button.visible = false
	buttons.add_child(overtime_button)
	var back := _pressable(UiTheme.button(Lang.t("Zum Titel")))
	back.pressed.connect(func() -> void:
		if _counts(back):
			_leave_offer()
			_send_verdict()
			title_requested.emit())
	buttons.add_child(back)
	# Zuletzt: Schein und Funken der Einblendung liegen über allem anderen im Fenster
	reveal = EndReveal.new(self)
	reveal.guard = _guarded
	reveal.finished.connect(_revealed)
	add_child(reveal)
	visible = false


func _process(delta: float) -> void:
	if not visible or columns_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return
	var push := 0.0
	for device in Input.get_connected_joypads():
		var value := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		if absf(value) > absf(push):
			push = value
	scroll_by_stick(push, delta)


## Rollt die Spalten um den Ausschlag push des rechten Sticks (−1 hoch bis 1 runter) über delta Sekunden.
func scroll_by_stick(push: float, delta: float) -> void:
	if absf(push) < STICK_DEAD:
		_stick_rest = 0.0
		return
	_stick_rest += push * STICK_SPEED * delta
	var whole := int(_stick_rest)
	_stick_rest -= whole
	columns_scroll.scroll_vertical += whole


## Ist die Schutzzeit nach dem Öffnen um? Erst dann zählt ein Druck (das Überspringen der Einblendung wie ein Knopf).
func _guarded() -> bool:
	return Time.get_ticks_msec() - opened_at >= GUARD_MS


## Zählt ein Druck auf einen Knopf des Fensters? Erst nach der Schutzzeit und nicht während der Einblendung: Dort springt der
## erste Druck zum Endstand und geht an keinen Knopf. Das gilt für den Augenblick, in dem man hinsieht; ein Klick, der in der
## Schutzzeit begann und erst später losgelassen wird, soll nicht Nochmal drücken (dafür _pressable und _counts).
func _settled() -> bool:
	return _guarded() and not (reveal != null and reveal.playing)


## Knopf, der sich merkt, ob sein Druck schon zählte, als er begann (button_down): Wer in der Schutzzeit drückt und gedrückt
## hält, bis die Einblendung vorbei ist, drückt beim Loslassen nichts (Befund von Codex; _settled allein sah nur den Augenblick
## des Loslassens, und die Einblendung dauert höchstens vier Sekunden).
func _pressable(button: Button) -> Button:
	button.button_down.connect(func() -> void: button.set_meta("early", not _settled()))
	return button


## Zählt das Loslassen auf diesem Knopf (pressed)? Jetzt nach der Schutzzeit und der Einblendung, und auch der Druck selbst
## begann so. Ein Signal ohne Druck davor (von Hand ausgelöst) kennt nur den ersten Teil.
func _counts(button: Button) -> bool:
	return _settled() and not bool(button.get_meta("early", false))


## Die Einblendung ist zu Ende. Nach einem Druck, der sie übersprungen hat, beginnt die Schutzzeit neu: Auf Touchgeräten folgt dem
## Tippen noch eine Maustaste, die es nachahmt, und wer mehrmals drückt, soll nicht gleich Nochmal treffen.
func _revealed(skipped: bool) -> void:
	if skipped:
		opened_at = Time.get_ticks_msec()


func open(result_: Dictionary) -> void:
	# Eine laufende Einblendung (andere Runde, Ende der Überstunden) ist vorbei, bevor Texte und Zeilen neu gesetzt werden
	reveal.clear()
	_damage_rows.clear()
	_spans.clear()
	_record_new = false
	result = result_
	var won: bool = result["won"]
	var coop: bool = result.get("coop", false)
	var team: Array = result.get("team", [])
	title.text = Lang.t("Feierabend!") if won else Lang.t("Wegrationalisiert!")
	title.add_theme_color_override("font_color", UiTheme.GOLD if won else UiTheme.RED)
	var who: String = result.get("hero_name", "Marius")
	if coop:
		who = _names(team)
		subtitle.text = Lang.t("%s haben den Arbeitstag überlebt. Die Finance Bros gehen nach Hause.") % who if won else \
			Lang.t("Die Finance Bros haben %s um %s Uhr eingespart.") % [who, _glue(Fmt.clock(result["time"]))]
	else:
		subtitle.text = Lang.t("%s hat den Arbeitstag überlebt. Die Finance Bros gehen nach Hause.") % who if won else \
			Lang.t("Die Finance Bros haben %s um %s Uhr eingespart.") % [who, _glue(Fmt.clock(result["time"]))]
	if not won and result.has("duty"):
		# Ab Ebene 2: bis zum Pflichttermin um 17 Uhr, sonst stand er noch (oder wurde um Mitternacht vertagt); fiel er im
		# selben Augenblick wie die letzte Figur, ist die Runde trotzdem verloren
		var duty: Dictionary = result["duty"]
		var line := Lang.t("Der Pflichttermin stand noch.")
		if float(result["time"]) < Game.RUN_LENGTH:
			line = Lang.t("Noch %s bis zum Pflichttermin.") % Fmt.office_left(result["time"])
		elif float(duty.get("down", -1.0)) >= 0.0:
			line = Lang.t("Der Pflichttermin fiel, aber niemand stand mehr.")
		elif bool(duty.get("limit", false)):
			line = Lang.t("Mitternacht. Der Pflichttermin wird vertagt.")
		subtitle.text += " " + _glue(line)
	elif not won:
		# Knapp daneben spornt an: wie lange es noch bis Feierabend gewesen wäre
		var left := Fmt.office_left(result["time"])
		subtitle.text += " " + _glue(Lang.t("Nur noch %s bis Feierabend!") % left if float(result["time"]) >= 787.5 else \
			Lang.t("Noch %s bis Feierabend.") % left)
	var effort := Efforts.get_effort(Efforts.clean(result.get("effort", Efforts.DEFAULT)))
	numbers.text = _numbers_line(FULL)
	for child in weapon_rows.get_children():
		weapon_rows.remove_child(child)
		child.queue_free()
	if coop:
		# Je Figur ein Block mit den drei stärksten Waffen, zwei Blöcke nebeneinander
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 6)
		weapon_rows.add_child(grid)
		for k in team.size():
			var block := VBoxContainer.new()
			block.add_theme_constant_override("separation", 1)
			block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			block.add_child(UiTheme.label(str(team[k]["hero_name"]), 13, Player.COLORS[k % Player.COLORS.size()], true))
			_weapon_rows(block, team[k]["weapons"].slice(0, 3), true)
			grid.add_child(block)
	else:
		_weapon_rows(weapon_rows, result["weapons"], false)
	var names := {"time": "Zeit", "level": "Stufe", "kills": "Finance Bros", "tokens": "Tokens"}
	var improved: Array = result.get("records", [])
	var best_before: Dictionary = result.get("best_before", {})
	var listed := Lang.list_separator().join(improved.map(func(key: String) -> String: return _glue(Lang.t(names[key]))))
	if "time" in improved and float(best_before.get("time", 0.0)) > 0.0 and not won:
		listed += " " + _glue(Lang.t("(vorher %s Uhr)") % Fmt.clock(float(best_before["time"])))
	records.text = Lang.t("Neue Bestleistung: %s") % listed if not improved.is_empty() else ""
	_record_new = not improved.is_empty()
	# Sonst, wie weit es hier schon einmal ging (knapp daneben); ab Ebene 2 zuerst der früheste Feierabend (Records)
	if improved.is_empty() and not won and bool(best_before.get("closed", false)):
		records.text = Lang.t("Bester Feierabend hier: %s Uhr") % _glue(Fmt.clock(float(best_before["time"])))
	elif improved.is_empty() and not won and float(best_before.get("time", 0.0)) > float(result["time"]):
		records.text = Lang.t("Bestzeit hier: %s Uhr") % _glue(Fmt.clock(float(best_before["time"])))
	records.visible = records.text != ""
	# Verbucht ist die Runde schon am Ende (Game._finish), hier nur noch anzeigen
	var booked := commit(result)
	var earned: int = booked["earned"]
	cache_line.text = Lang.t("+%s Token-Cache fürs Upskilling") % Fmt.integer(earned)
	cache_line.visible = earned > 0
	_cache_earned = earned
	cache_parts.text = _cache_parts(result.get("cache_parts", {}), earned, int(result.get("cache", earned)),
		int(booked.get("full", earned)))
	cache_parts.visible = earned > 0 and cache_parts.text != ""
	_show_achievements(booked["fresh"])
	_show_unlocks(booked["opened"])
	_show_frames(booked.get("frames", []))
	# Was als Nächstes kommt und wie weit es ist (Zielgerade spornt an)
	var goal := Unlocks.next_goal()
	goal_line.text = ""
	if not goal.is_empty():
		goal_line.text = Lang.t("Als Nächstes: %s · %s") % [goal["name"], goal["text"]]
		if str(goal["progress"]) != "":
			# Klammer an das letzte Wort gebunden und unteilbar; „/“ mit geschützten Leerzeichen (sonst bricht EN nach „AM/“)
			goal_line.text += NBSP + "(%s)" % _glue(str(goal["progress"])).replace("/", NBSP + "/" + NBSP)
	goal_line.visible = goal_line.text != ""
	# Nach drei Niederlagen am Stück ein Tipp, wie es leichter geht (wer selbst wählt, bleibt eher dabei); Effort
	# niedrig bietet nach frühen Toden das Angebot an (EffortOffer, in commit gezählt)
	tip_line.text = _tip() if int(booked["streak"]) >= 3 else ""
	tip_line.visible = tip_line.text != ""
	_show_offer(booked, effort["id"])
	# Bestenliste: ging beim Verbuchen schon los (Zeile und Antwort stehen dann schon da), sonst jetzt
	if _board_key == "" or _board_key != _board_key_of(result):
		_board_start(result)
	_apply_modes(booked)
	_reset_verdict()
	_fit()
	visible = true
	opened_at = Time.get_ticks_msec()
	_watch_page()
	if is_inside_tree():
		focus_target().call_deferred("grab_focus")
	_plan_reveal()


## Bestenliste: mit gemerktem Spitznamen (unter Steam ohne) gleich eintragen, sonst im Fenster danach fragen; manche
## Runden nicht (board_refusal, steht dann im Fenster). Je Runde und Teil einmal (_board_key).
func _board_start(result_: Dictionary) -> void:
	_board_key = _board_key_of(result_)
	_board_result = result_
	_board_request = 0
	var refusal := board_refusal(result_)
	board_status.visible = Leaderboard.available() or refusal != ""
	name_row.visible = false
	board_status.add_theme_color_override("font_color", UiTheme.MUTED)
	if refusal != "":
		board_status.text = refusal
	elif Leaderboard.on_steam():
		board_status.text = Lang.t("Wird eingetragen …")
		_board_request = board.submit(result_, "")
	elif Leaderboard.available():
		var nickname := Leaderboard.nickname()
		if nickname != "":
			board_status.text = Lang.t("Wird eingetragen …")
			_board_request = board.submit(result_, nickname)
		else:
			board_status.text = Lang.t("Spitzname eingeben, dann steht die Runde in der Bestenliste:")
			name_row.visible = true


## Runde und Teil (Arbeitstag oder Überstunden) für _board_key; ohne Kennung der Runde leer (dann jedes Mal).
static func _board_key_of(result_: Dictionary) -> String:
	var run_id := str(result_.get("run_id", ""))
	if run_id == "":
		return ""
	return run_id + ("/ue" if result_.has("overtime") else "")


## Was beim Öffnen den Fokus bekommt: die Urteilszeile als Ganzes, ohne vorgewählten Knopf (Wunsch von chrizz: die
## Knöpfe zuerst im Fokus, aber wer Enter oder A durchdrückt, soll kein Urteil abgeben); ohne Urteil, nach einer Wahl oder
## übersprungen Nochmal.
func focus_target() -> Control:
	return verdict if verdict.visible and verdict.choice == "" and not verdict_skipped else retry


## Warum eine Runde nicht in die Bestenliste kommt (steht dann im Fenster), leer, wenn sie hinein darf: mit Testtasten
## gar nicht (es zählt nichts), Koop- und Online-Runden nicht (online auch allein in einem Raum: wie im Koop gibt es
## keine Bestleistung), Effort niedrig nicht (außer im Tagesauftrag mit seiner eigenen Liste), im Presse-Modus keine.
static func board_refusal(result_: Dictionary) -> String:
	if Presse.aktiv():
		return Lang.t("Presse-Version: keine Bestenliste.")
	if bool(result_.get("cheated", false)):
		return Lang.t("Mit Testtasten zählt die Runde nicht.")
	if bool(result_.get("coop", false)):
		return Lang.t("Koop-Runden kommen nicht in die Bestenliste.")
	if bool(result_.get("online", false)):
		return Lang.t("Online-Runden kommen nicht in die Bestenliste.")
	if Efforts.clean(result_.get("effort", Efforts.DEFAULT)) == "niedrig" and not result_.has("daily"):
		return Lang.t("Effort niedrig kommt nicht in die Bestenliste.")
	if not (result_.get("modifiers", []) as Array).is_empty():
		return Lang.t("Runden mit Modifier kommen nicht in die Bestenliste.")
	return ""


## Tipp nach einer Pechsträhne: die Weiterbildung, wenn etwas bezahlbar ist (Fähigkeit oder Waffe). Bis zum Angebot
## nach frühen Toden (EffortOffer) stand sonst „Auf Effort niedrig geht es leichter.“ da; das kommt jetzt nur noch als
## Angebot, mit eigenen Regeln, damit es nicht nach jeder Niederlage dasteht.
func _tip() -> String:
	var cheapest := Profile.cheapest()
	if cheapest > 0 and cheapest <= Profile.spendable() and Profile.training_on():
		return Lang.t("Tipp: Im Upskilling kannst du dir gerade etwas leisten.")
	return ""


## Zeile unter dem Titel: Ort (mit Effort), bis wann, Stufe, Erledigte und Tokens, im Tagesauftrag mit dem Datum davor.
## shares sagt, wie weit Zeit, Stufe, Erledigte und Tokens beim Hochzählen sind (0 bis 1; FULL ist der Endstand); darunter
## füllt _slot jede Zahl auf die Breite des Endstands auf, damit die Zeile dabei nicht wackelt.
func _numbers_line(shares: Array) -> String:
	var effort := Efforts.get_effort(Efforts.clean(result.get("effort", Efforts.DEFAULT)))
	var place := Maps.label(Maps.get_map(str(result.get("map", "buero"))))
	if effort["id"] != Efforts.DEFAULT:
		place += " · " + Lang.t("Effort %s") % Lang.t(effort["name"])
	var seconds := float(result["time"])
	var level := int(result["level"])
	var kills := float(result["kills"])
	var tokens := float(result["tokens"])
	var values := [
		_slot(Fmt.clock(seconds * float(shares[0])), Fmt.clock(seconds), float(shares[0])),
		_slot(str(1 + roundi((level - 1) * float(shares[1]))), str(level), float(shares[1])),
		_slot(Fmt.integer(kills * float(shares[2])), Fmt.integer(kills), float(shares[2])),
		_slot(Fmt.tokens(tokens * float(shares[3])), Fmt.tokens(tokens), float(shares[3]))]
	var line := _glue_parts(place + " · " + Lang.t("Bis %s Uhr · Stufe %d · %s Finance Bros erledigt · %s Tokens").replace("%d", "%s") % values)
	var day: Dictionary = result.get("daily", {})
	if not day.is_empty():
		line = _glue(Lang.t("Tagesauftrag %s") % Daily.date_label(str(day.get("key", "")))) + NBSP + "· " + line
	return line


## Zahl beim Hochzählen: unter dem Endstand links mit Ziffernleerzeichen (für Ziffern) und geschützten Leerzeichen (für Punkt,
## Komma, Einheit) auf die Länge des Endstands aufgefüllt; so bleiben Breite und Umbruch, wie sie am Ende sind.
static func _slot(text: String, final_text: String, share: float) -> String:
	if share >= 1.0 or text.length() >= final_text.length():
		return text
	var gap := NARROW if Lang.cjk() else NBSP
	var pad := ""
	for k in final_text.length() - text.length():
		pad += FIGURE if final_text[k].is_valid_int() else gap
	return pad + text


## Nur die Auffüllung von _slot, für den Anfang des Textes: Eine Zahl mit Vorzeichen („+1.234“) rückt so mit dem Rest der Zeile
## ans Ende, statt dass eine Lücke zwischen Plus und Ziffern klafft.
static func _lead(text: String, final_text: String, share: float) -> String:
	return _slot(text, final_text, share).substr(0, maxi(0, final_text.length() - text.length()) if share < 1.0 else 0)


## Schaden einer Waffe beim Hochzählen (share 0 bis 1), sonst wie in _weapon_rows.
func _damage_text(damage: float, compact: bool, share: float) -> String:
	var number := _slot(Fmt.integer(damage * share), Fmt.integer(damage), share)
	return number if compact else Lang.t("%s Schaden") % number


## Was nach dem Öffnen eingeblendet wird (EndReveal): Erst zählen die Zahlen hoch (Zeile unter dem Titel, Schaden der Waffen,
## Token-Cache), dann springen nacheinander herein, was neu ist: Bestleistung, Erfolge, Freischaltungen, Rahmen. Außerhalb des
## Baums (Tests ohne Bildschirm) und bei verborgenem Fenster bleibt es beim Endstand, den die Labels ohnehin tragen.
func _plan_reveal() -> void:
	reveal.count(numbers, func(local: float) -> String:
		return _numbers_line([EndReveal.share(local, 0), EndReveal.share(local, 1), EndReveal.share(local, 2),
			EndReveal.share(local, 3)]),
		EndReveal.START, 3.0 * EndReveal.COUNT_STAGGER + EndReveal.COUNT_TIME, EndReveal.TICK)
	for k in _damage_rows.size():
		var row: Array = _damage_rows[k]
		reveal.count(row[0], func(local: float) -> String:
			return _damage_text(float(row[1]), bool(row[2]), EndReveal.eased(local / EndReveal.COUNT_TIME)),
			EndReveal.WEAPON_AT + k * EndReveal.WEAPON_STAGGER, EndReveal.COUNT_TIME)
	if cache_line.visible and _cache_earned > 0:
		reveal.count(cache_line, func(local: float) -> String:
			var share := EndReveal.eased(local / EndReveal.CACHE_TIME)
			return _lead(Fmt.integer(_cache_earned * share), Fmt.integer(_cache_earned), share) \
				+ Lang.t("+%s Token-Cache fürs Upskilling") % Fmt.integer(_cache_earned * share),
			EndReveal.CACHE_AT, EndReveal.CACHE_TIME, EndReveal.TICK)
	if records.visible and _record_new:
		var whole: Array[Vector2i] = [Vector2i(0, records.text.length())]
		reveal.pop(records, whole, UiTheme.GOLD, "levelup")
	if achievements_line.visible:
		reveal.pop(achievements_line, _spans_for("achievements"), UiTheme.CYAN, "chest", 1.25, -6.0)
	if unlocks_line.visible:
		reveal.pop(unlocks_line, _spans_for("unlocks"), UiTheme.GREEN, "pickup", 1.0, 0.0, 0.07)
	if frames_line.visible:
		reveal.pop(frames_line, _spans_for("frames"), frames_line.get_theme_color("font_color"), "pickup", 1.5)
	reveal.play()


func _spans_for(key: String) -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	spans.assign(_spans.get(key, []))
	return spans


## Wo die Teile einer Aufzählung im Text stehen (Zeichen von … bis …, ohne Trenner): hinter dem „%s“ der Vorlage, durch
## Lang.list_separator() getrennt; tail hängt ohne Trenner an („ und 3 weitere“). Für EndReveal.pop.
static func _spans_of(template: String, parts: Array, tail: String = "") -> Array[Vector2i]:
	var spans: Array[Vector2i] = []
	var at := template.find("%s")
	if at < 0:
		return spans
	for k in parts.size():
		if k > 0:
			at += Lang.list_separator().length()
		spans.append(Vector2i(at, at + str(parts[k]).length()))
		at += str(parts[k]).length()
	if tail != "":
		spans.append(Vector2i(at, at + tail.length()))
	return spans


## Neue Erfolge (höchstens zwei mit Namen, dann „und n weitere“); ohne neue keine Zeile.
func _show_achievements(fresh: Array) -> void:
	var titles := PackedStringArray(fresh.slice(0, 2).map(func(id: String) -> String: return _glue(Lang.t(Achievements.get_entry(id)["name"]))))
	var more := Lang.t(" und %d weitere") % (fresh.size() - 2) if fresh.size() > 2 else ""
	var template := Lang.t("Neue Erfolge: %s")
	achievements_line.text = template % (Lang.list_separator().join(titles) + more)
	achievements_line.visible = not fresh.is_empty()
	_spans["achievements"] = _spans_of(template, Array(titles), more)


## Neue Rahmen: „Neuer Rahmen: Marius (hoch)“, mehrere mit Komma, in der Farbe des höchsten; ohne keine Zeile.
func _show_frames(frames: Array) -> void:
	var names := PackedStringArray()
	var top := ""
	for frame: Dictionary in frames:
		var effort := str(frame["effort"])
		names.append(_glue("%s (%s)" % [Characters.get_hero(str(frame["hero"]))["name"], Lang.t(Efforts.get_effort(effort)["name"])]))
		if top == "" or Efforts.index_of(effort) > Efforts.index_of(top):
			top = effort
	var template := Lang.t("Neuer Rahmen: %s")
	frames_line.text = template % Lang.list_separator().join(names)
	_spans["frames"] = _spans_of(template, Array(names))
	frames_line.add_theme_color_override("font_color", Efforts.color(top) if top != "" else UiTheme.GREEN)
	frames_line.visible = not frames.is_empty()


## Was neu offen ist (Namen aus Unlocks.open_names); ohne nichts keine Zeile.
func _show_unlocks(opened: Array) -> void:
	var names := PackedStringArray(opened.map(func(name: String) -> String: return _glue(name)))
	var template := Lang.t("Freigeschaltet: %s")
	unlocks_line.text = template % Lang.list_separator().join(names)
	unlocks_line.visible = not opened.is_empty()
	_spans["unlocks"] = _spans_of(template, Array(names))


## Effort niedrig anbieten, wenn commit es für diese Runde fällig fand (EffortOffer.after_run); für dieselbe Runde nur
## einmal gezählt, auch wenn das Fenster zweimal aufgeht.
func _show_offer(booked: Dictionary, effort_id: String) -> void:
	var run_id := str(result.get("run_id", ""))
	if not bool(booked.get("offer", false)) or result.has("overtime"):
		if run_id != offer_run:
			offer.close()
		return
	if run_id != offer_run or run_id == "":
		offer_run = run_id
		offer.open(effort_id)


## Angebot beantwortet: Der Fokus geht zum Urteil, wenn es noch keins gibt, sonst zu Nochmal.
func _offer_answered(_accepted: bool) -> void:
	_fit()
	if is_inside_tree():
		focus_target().grab_focus()


## Urteil für das Ergebnis im Fenster: nach jeder Runde, wenn die Rundenstatistik an ist (sonst ginge es nirgends hin)
## und ohne Testtasten (die Runde zählt dann nicht und geht nicht raus); am Ende der Überstunden für die Überstunden
## (eigenes Urteil, Teil „ueberstunden“). Für dieselbe Runde und denselben Teil bleibt die Wahl stehen.
func _reset_verdict() -> void:
	var run_id := str(result.get("run_id", ""))
	verdict_part = "ueberstunden" if result.has("overtime") else "tag"
	verdict.visible = run_id != "" and RunLog.enabled() and not bool(result.get("cheated", false))
	var key := run_id + "/" + verdict_part
	# Am Touch gespielt: kein Hinweis auf Pfeile (gewählt wird dort mit dem Finger)
	verdict.touch = game != null and game.hud != null and game.hud.touched
	if key != verdict_key:
		verdict_key = key
		verdict_skipped = false
		verdict.reset(verdict_part == "ueberstunden")


## Urteil gewählt: weiter zu Nochmal (die Wahl lässt sich bis zum Verlassen des Fensters ändern).
func _verdict_picked(_value: String) -> void:
	if is_inside_tree():
		retry.grab_focus()


## Enter oder A auf der Urteilszeile, ohne einen Knopf gewählt zu haben: kein Urteil, weiter zu Nochmal (der nächste
## Druck startet dann die nächste Runde, wie vor dem Urteil).
func _verdict_skipped() -> void:
	verdict_skipped = true
	if is_inside_tree():
		retry.grab_focus()


## Urteil und Angebot in die Rundenstatistik (RunLog.judge), wenn das Fenster verlassen wird: Nochmal, Zum Titel,
## Überstunden (das Fenster geht zu), Fenster oder Seite zu. Je Runde und Teil höchstens einmal und nur, wenn es etwas zu
## sagen gibt (ein Urteil, oder das Angebot stand da). closing: Die Seite geht zu oder in den Hintergrund.
func _send_verdict(closing: bool = false) -> void:
	if verdict_key == "" or verdict_sent.has(verdict_key):
		return
	var value: Variant = verdict.choice if verdict.visible and verdict.choice != "" else null
	var tip: Variant = offer.tip_value() if verdict_part == "tag" and offer_run == str(result.get("run_id", "")) else null
	if value == null and tip == null:
		return
	verdict_sent[verdict_key] = true
	RunLog.judge(result, verdict_part, value, tip, closing)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_VISIBILITY_CHANGED:
			# Zu (Überstunden beginnen, das nächste Ergebnis kommt): verlassen
			if not visible:
				_send_verdict()
		NOTIFICATION_EXIT_TREE:
			# Die Runde geht (Nochmal, Titelbild, online auch vom Server aus)
			_send_verdict()
			_unwatch_page()
		NOTIFICATION_WM_CLOSE_REQUEST:
			# Fenster zu (Desktop): so gut es geht
			if visible:
				_send_verdict(true)
		NOTIFICATION_APPLICATION_PAUSED:
			# App im Hintergrund (Handy): wie die Seite im Browser (_on_page_hidden)
			if visible and background_ready():
				_send_verdict(true)


## Im Browser: Geht die Seite zu (pagehide), gehen Urteil und Angebot mit navigator.sendBeacon raus (RunLog.judge);
## geht sie nur in den Hintergrund (visibilitychange, am Handy auch beim Sperren), erst wenn ein Urteil gewählt ist und
## kein Angebot mehr offen ist: Was jemand nach der Rückkehr noch wählt oder annimmt, ginge sonst verloren (gesendet wird
## je Runde und Teil nur einmal). Ändert jemand danach noch das Urteil, bleibt das erste.
func _watch_page() -> void:
	if not OS.has_feature("web") or _page_hidden != null:
		return
	_page_hidden = JavaScriptBridge.create_callback(_on_page_hidden)
	# Ohne Typ: Methoden und Felder von JavaScript kennt GDScript erst zur Laufzeit
	var window: Variant = JavaScriptBridge.get_interface("window")
	var document: Variant = JavaScriptBridge.get_interface("document")
	window.addEventListener("pagehide", _page_hidden)
	document.addEventListener("visibilitychange", _page_hidden)


func _unwatch_page() -> void:
	if _page_hidden == null:
		return
	var window: Variant = JavaScriptBridge.get_interface("window")
	var document: Variant = JavaScriptBridge.get_interface("document")
	window.removeEventListener("pagehide", _page_hidden)
	document.removeEventListener("visibilitychange", _page_hidden)
	_page_hidden = null


func _on_page_hidden(args: Array) -> void:
	if not visible:
		return
	var event: Variant = args[0] if not args.is_empty() else null
	if event != null and str(event.type) == "pagehide":
		_send_verdict(true)
	elif str(JavaScriptBridge.eval("document.visibilityState", true)) == "hidden" and background_ready():
		_send_verdict(true)


## Darf das Urteil schon raus, wenn die Seite nur in den Hintergrund geht? Erst mit gewähltem Urteil und ohne offenes
## Angebot (_watch_page).
func background_ready() -> bool:
	return verdict.choice != "" and not (offer.visible and offer.state == "gezeigt")


## Woraus sich der Token-Cache zusammensetzt: eingesammelt, Arbeitszeit, Feierabend, dann die Faktoren
## (Skonto, Effort, Spesenkonto: was Profile beim Gutschreiben dazurechnet). Leer ohne Angaben. full ist der Betrag mit
## Spesenkonto vor der Obergrenze des Servers (Profile.RUN_MAX); liegt earned darunter, steht die Grenze dabei, und das
## Spesenkonto kommt aus full, nicht aus dem gekappten Betrag (Review PR #71).
func _cache_parts(parts: Dictionary, earned: int, cache: int, full: int = -1) -> String:
	if parts.is_empty():
		return ""
	# Jeder Posten unteilbar (Zahl und Wort bleiben zusammen), umbrochen wird nur zwischen den Posten
	var sums := PackedStringArray([_glue(Lang.t("%s eingesammelt") % Fmt.integer(roundf(float(parts.get("collected", 0.0)))))])
	if float(parts.get("minutes", 0.0)) > 0.0:
		sums.append(_glue(Lang.t("%s Arbeitszeit") % Fmt.integer(float(parts["minutes"]))))
	if float(parts.get("closing", 0.0)) > 0.0:
		sums.append(_glue(Lang.t("%s Feierabend") % Fmt.integer(float(parts["closing"]))))
	if float(parts.get("offshore", 0.0)) >= 0.5:
		sums.append(_glue(Lang.t("%s Offshore-Zinsen") % Fmt.integer(roundf(float(parts["offshore"])))))
	var text := (" +" + NBSP).join(sums)
	var factors := PackedStringArray()
	if float(parts.get("skonto", 0.0)) > 0.0:
		factors.append(_glue(Lang.t("Skonto %s") % Fmt.percent(float(parts["skonto"]))))
	if float(parts.get("modifier", 0.0)) > 0.0:
		factors.append(_glue(Lang.t("Modifier %s") % Fmt.percent(float(parts["modifier"]))))
	if not is_equal_approx(float(parts.get("effort", 1.0)), 1.0):
		factors.append(_glue(Lang.t("Effort ×%s") % Fmt.num(float(parts["effort"]), 2)))
	if full < 0:
		full = earned
	if full > cache and cache > 0:
		factors.append(_glue(Lang.t("Spesenkonto %s") % Fmt.percent(float(full) / float(cache) - 1.0)))
	if earned < full:
		factors.append(_glue(Lang.t("höchstens %s je Runde") % Fmt.integer(Profile.RUN_MAX)))
	if not factors.is_empty():
		text += NBSP + "· " + (NBSP + "· ").join(factors)
	return text


## Nummer der eigenen Figur im Team: online result.me (das Spiel setzt es, hier trotzdem in den Grenzen des Teams gehalten, wie
## RunLog._me), sonst die erste.
static func _own(result_: Dictionary) -> int:
	var team: Array = result_.get("team", [])
	return clampi(int(result_.get("me", 0)), 0, maxi(0, team.size() - 1))


## Was die Runde bringt, gleich am Ende verbucht, auch wenn das Fenster erst nach dem Nachwirken kommt oder
## gar nicht, weil jemand vorher schließt: Token-Cache aufs Konto (mit Spesenkonto), Erfolge, was damit neu
## offen ist, Pechsträhne (Einstellung „pech“), im Koop und online Runde und Feierabend der Karte (Records.tally; die
## Bestleistung allein trägt Game._finish ein, Game.books_records). Mit Testtasten bucht sie nichts davon und zeigt
## nichts Neues. Jede Runde nur einmal; liefert, was angezeigt wird.
func commit(result_: Dictionary) -> Dictionary:
	var run_id := str(result_.get("run_id", ""))
	if run_id != "" and run_id == committed_run:
		return committed
	var team: Array = result_.get("team", [])
	var online: bool = result_.get("online", false)
	var cheated: bool = result_.get("cheated", false)
	var before := Achievements.unlocked.duplicate()
	# Mit Weiterbildung gespielt, so wie in der Runde (Schalter in der Weiterbildung); online zählt die eigene Figur
	var me := _own(result_)
	var members: Array = [team[me]] if online and me < team.size() else team
	var trained := members.any(func(member: Dictionary) -> bool: return bool(member.get("trained", false)))
	var earned := 0
	var full := 0
	if Profile.main != null and result_.has("cache") and not cheated:
		earned = Profile.main.credit(run_id, int(result_["cache"]))
		# Vor der Obergrenze (Profile.RUN_MAX): für das Spesenkonto in der Aufschlüsselung
		full = maxi(earned, Profile.with_expenses(int(result_["cache"]))) if earned > 0 else 0
	# Erfolge: allein und im Koop an einem Gerät zählen alle Figuren, online die eigene. Neu ist auch,
	# was das Gutschreiben eben freigeschaltet hat (Token-Cache insgesamt). Im Tagesauftrag keine aus der Runde und keine
	# Statistik (Daily); Erfolge des Kontos hängen am Konto, sie kommen mit dem Token-Cache auch dort (Profile.changed)
	var day: Dictionary = result_.get("daily", {})
	var mine: Array = [me] if online else range(maxi(1, team.size()))
	if day.is_empty():
		Achievements.record_run(result_, mine, {"online": online, "trained": trained, "track": Sfx.music_track(), "cache": earned})
		Achievements.check_meta()
	# Dazu, was schon während der Runde freigeschaltet wurde
	var fresh: Array = Achievements.run_fresh.duplicate()
	for id in Achievements.unlocked:
		if not before.has(id) and not id in fresh:
			fresh.append(id)
	# Was damit neu offen ist (Figuren, Karten, Efforts), auch durch Erfolge während der Runde
	var opened: Array = []
	if not Unlocks.at_run_start.is_empty():
		opened = Unlocks.open_names().filter(func(name: String) -> bool: return not name in Unlocks.at_run_start)
	# Mit Testtasten zählt die Runde nicht, das Fenster nennt dann auch nichts Neues: Was check_live vor der ersten
	# Testtaste freigeschaltet hat (Erfolge, Bedingungen der Beschaffung), bleibt zwar (zurücknehmen lässt es sich
	# nicht, Steam hat es schon), stünde aber sonst neben „Mit Testtasten zählt die Runde nicht.“
	# Neue Rahmen nur aus dieser Runde (record_run setzt sie; im Tagesauftrag wird nichts gebucht)
	var frames: Array = Achievements.run_frames.duplicate() if day.is_empty() else []
	if cheated:
		fresh = []
		opened = []
		frames = []
	var streak := 0 if bool(result_.get("won", false)) else int(Settings.read("pech", 0)) + 1
	if day.is_empty() and not cheated:
		Settings.write("pech", streak)
	else:
		streak = 0
	# Koop an einem Gerät und online (auch allein in einem Raum) zählen für „× Feierabend“ wie für die Freischaltungen,
	# nicht für die Bestleistung
	if day.is_empty() and not cheated and (online or bool(result_.get("coop", false))):
		Records.tally(str(result_.get("map", "buero")), bool(result_.get("won", false)))
	committed_run = run_id
	# Ein Ergebnis mit Überstunden ist nicht der Stand von 17 Uhr (kommt nur, wenn der Feierabend hier nicht verbucht war)
	closing_run = run_id if not result_.has("overtime") else ""
	# Frühe Tode in Folge: Effort niedrig anbieten (zählt nicht im Tagesauftrag, online und mit Testtasten)
	committed = {"earned": earned, "full": full, "fresh": fresh, "opened": opened, "frames": frames, "streak": streak,
		"offer": EffortOffer.after_run(result_)}
	if not day.is_empty() and not cheated:
		committed["daily_best"] = Daily.remember(str(day.get("key", "")), result_)
	# Rundenstatistik für die Abstimmung (abschaltbar in der Bestenliste), gleich mit dem Stand von 17 Uhr; Überstunden
	# kommen als Nachtrag (commit_overtime)
	RunLog.submit(result_, committed)
	_board_start(result_)
	return committed


## Alle Leerzeichen geschützt: wird nicht umbrochen
static func _glue(text: String) -> String:
	return text.replace(" ", NBSP)


## Aufzählung mit „ · “: umbrochen wird nur zwischen den Teilen, der Punkt bleibt am Zeilenende
static func _glue_parts(text: String) -> String:
	var parts := text.split(" · ")
	for k in parts.size():
		parts[k] = _glue(parts[k])
	return (NBSP + "· ").join(parts)


## Passt das Fenster nicht in die Höhe (Browser mit Bestenliste, Spitzname, Erfolgen, Bestleistung, dazu Urteil und
## Angebot), kommen die Nebenzeilen in die kleine Schrift, und reicht das nicht, fallen Tipp, Ziel und Aufschlüsselung in
## dieser Reihenfolge weg; dann kommt das Angebot von Effort niedrig in die kleine Schrift (nach frühen Toden wichtiger als
## das nächste Ziel), und zuletzt rollen die Spalten (Waffen und rechte Spalte, columns_scroll), damit Urteil, Angebot und
## Knöpfe zu sehen bleiben. Gerechnet, nicht gemessen (Labels mit Umbruch kennen ihre Höhe erst nach dem Layout).
func _fit() -> void:
	# Läuft die Einblendung, rechnet es mit den Endtexten (die Zeile unter dem Titel ist beim Zählen kürzer)
	if reveal != null and reveal.playing:
		reveal.measured(_fit_final)
	else:
		_fit_final()


func _fit_final() -> void:
	# Ohne Bildschirm (Tests bauen das Fenster außerhalb des Baums) gibt es nichts einzupassen
	if not is_inside_tree():
		return
	var minor: Array[Label] = [cache_parts, goal_line, tip_line]
	for line: Label in minor + [offer.text]:
		_small_text(line, false)
	columns_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columns_scroll.custom_minimum_size.y = 0.0
	var room := get_viewport_rect().size.y - 8.0
	if _height() <= room:
		return
	for line in minor:
		_small_text(line, true)
	for line: Label in [tip_line, goal_line, cache_parts]:
		if _height() <= room:
			return
		line.visible = false
	if _height() <= room:
		return
	_small_text(offer.text, true)
	var over := _height() - room
	if over > 0.0:
		columns_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		columns_scroll.custom_minimum_size.y = maxf(COLUMNS_MIN, _columns_height() - over)
		columns_scroll.scroll_vertical = 0


static func _small_text(label: Label, small: bool) -> void:
	if small:
		label.add_theme_font_override("font", Art.small())
		label.add_theme_font_size_override("font_size", Art.small_size())
		label.add_theme_constant_override("line_spacing", SMALL_LINE_SPACING)
	else:
		label.remove_theme_font_override("font")
		label.remove_theme_font_size_override("font_size")
		label.remove_theme_constant_override("line_spacing")


func _height() -> float:
	var gap := 6.0
	# Rand der Tafel und die Spalten samt Abstand zur nächsten Zeile
	var height := 20.0 + _columns_height() + gap
	for line: Label in [title, subtitle, numbers, goal_line, tip_line]:
		if line.visible:
			height += _text_height(line, LIST_WIDTH) + gap
	if offer.visible:
		height += _text_height(offer.text, LIST_WIDTH) + gap
		if offer.row.visible:
			height += offer.row.get_combined_minimum_size().y + offer.get_theme_constant("separation")
	if verdict.visible:
		height += verdict.get_combined_minimum_size().y + gap
	return height + retry.get_combined_minimum_size().y


## Höhe der Spalten ohne Rollen: die höhere von Waffen und rechter Spalte.
func _columns_height() -> float:
	var gap := 6.0
	var side_height := 0.0
	for line: Label in [records, cache_line, cache_parts, achievements_line, unlocks_line, frames_line, board_status]:
		if line.visible:
			side_height += _text_height(line, SIDE_WIDTH) + gap
	if name_row.visible:
		side_height += name_row.get_combined_minimum_size().y + gap
	return maxf(weapon_rows.get_combined_minimum_size().y, side_height - gap)


## Höhe eines umbrechenden Labels bei dieser Breite: Zeilen wie beim Label (AUTOWRAP_WORD_SMART), je Zeile die Höhe der
## Schrift samt Zeilenabstand. Bis zum Urteil am Ende rechnete das mit get_multiline_string_size, das je Zeile nur die
## Schriftgröße liefert (16 statt 22 Pixel): Das Fenster war höher als gerechnet, mit Urteil und Angebot ragte es am
## Handy quer (844 × 390) über den Rand.
func _text_height(label: Label, width: float) -> float:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.width = width
	paragraph.add_string(label.text, font, font_size)
	var count := maxi(1, paragraph.get_line_count())
	return count * font.get_height(font_size) + (count - 1) * label.get_theme_constant("line_spacing")


## „Marius und Frank“, „Marius, Frank und Chris“
static func _names(team: Array) -> String:
	var names := PackedStringArray()
	for member in team:
		names.append(str(member["hero_name"]))
	if names.size() < 2:
		return "".join(names)
	return Lang.list_separator().join(names.slice(0, names.size() - 1)) + Lang.t(" und ") + names[names.size() - 1]


## Eine Zeile je Waffe: Bild, Name, Stufe und Schaden; compact (Koop) nur Bild, Name und Schaden.
func _weapon_rows(parent: Container, weapons: Array, compact: bool) -> void:
	for weapon in weapons:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.add_child(UiTheme.icon_rect(str(weapon["icon"]), 16))
		var name := UiTheme.label(str(weapon["name"]), 13, UiTheme.INK)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name.clip_text = true
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name)
		if not compact:
			var state := Lang.t("Fusion") if weapon.get("fusion", false) else (Lang.t("entwickelt") if weapon["evolved"] else Lang.t("Stufe %d") % weapon["level"])
			var level := UiTheme.label(state, 13, UiTheme.MUTED)
			# Feste Spalte: „Stufe 8“, „Level 8“ und „Fusion“ beginnen untereinander
			level.custom_minimum_size = Vector2(44, 0)
			row.add_child(level)
		var dealt := UiTheme.label(Fmt.integer(weapon["damage"]) if compact else Lang.t("%s Schaden") % Fmt.integer(weapon["damage"]), 13, UiTheme.INK)
		dealt.custom_minimum_size = Vector2(0 if compact else 100, 0)
		dealt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(dealt)
		parent.add_child(row)
		_damage_rows.append([dealt, float(weapon["damage"]), compact])


func _enter() -> void:
	# Darf die Runde (noch) hinein? Testtasten zählen auch erst in den Überstunden gedrückt
	var refusal := board_refusal(result)
	if refusal != "":
		name_row.visible = false
		board_status.add_theme_color_override("font_color", UiTheme.MUTED)
		board_status.text = refusal
		_fit()
		return
	var nickname := Leaderboard.clean_name(name_edit.text)
	if nickname == "":
		name_edit.grab_focus()
		return
	Settings.write("spitzname", nickname)
	name_row.visible = false
	board_status.text = Lang.t("Wird eingetragen …")
	_board_result = result
	_board_request = board.submit(result, nickname)
	_fit()


## Antwort der Bestenliste, gedeutet nach der Liste der Anfrage (kind), nicht nach dem Ergebnis, das gerade im Fenster
## steht: Die Antwort auf den Eintrag um 17 Uhr kann erst nach dem Ende der Überstunden kommen (langsames Netz, Steam).
## „Mitarbeiter des Monats“ gibt es für einen Platz unter den ersten zehn der normalen Liste der Karte, auch für den
## Eintrag nach Überstunden, der dort mit den Werten von 17 Uhr steht (map_place; so zählt er auch, wenn der Spitzname
## erst danach kam). Die eigenen Listen der Überstunden und des Tagesauftrags zählen dafür nicht.
func _listed(_entries: Array, place: int, total: int, kind: String, map_place: int, request: int) -> void:
	var normal := place if kind == "karte" else map_place
	if normal >= 1 and normal <= 10:
		Achievements.unlock("LEADERBOARD_TOP10")
	# Verspätete Antwort auf eine frühere Anfrage oder für eine andere Liste (unter Steam der stille Feierabend nach
	# Überstunden): nur der Erfolg
	if not _current(kind, request):
		return
	var model := Maps.place(Maps.get_map(str(_board_result.get("map", "buero"))))
	name_row.visible = false
	# Ohne Platz (Steam meldet Rang 0, wenn der Wert den eigenen Bestwert nicht schlägt; der Server 0, wenn der Eintrag
	# nicht in der Liste steht): kein „Platz 0 von N“
	if place <= 0:
		board_status.add_theme_color_override("font_color", UiTheme.MUTED)
		board_status.text = Lang.t("Kein neuer Platz in der Liste (%d Einträge)") % total
		_fit()
		return
	board_status.add_theme_color_override("font_color", UiTheme.GOLD)
	match kind:
		"tag":
			board_status.text = Lang.t("Platz %d von %d im Tagesauftrag") % [place, total]
		"ueberstunden":
			board_status.text = Lang.t("Platz %d von %d bei den Überstunden (%s)") % [place, total, model]
		_:
			board_status.text = Lang.t("Platz %d von %d in der Bestenliste (%s)") % [place, total, model]
	_fit()


## Gilt eine Antwort der zuletzt gestellten Anfrage und deren Liste? Unter Steam teilt der stille Feierabend nach
## Überstunden die Nummer der Überstunden, aber nicht ihre Liste.
func _current(kind: String, request: int) -> bool:
	return request != 0 and request == _board_request and kind == Leaderboard.kind_for(_board_result)


## Unter Steam wartet der Eintrag auf Platz (Steams Grenze): nicht minutenlang „Wird eingetragen …“, sondern dass er
## später kommt; er geht im Hintergrund weiter hoch, Platz oder Fehler erscheinen danach noch. Nur für die Liste des
## Ergebnisses im Fenster (wie _listed).
func _delayed(kind: String, request: int) -> void:
	if not _current(kind, request):
		return
	board_status.add_theme_color_override("font_color", UiTheme.MUTED)
	board_status.text = Lang.t("Wird später eingetragen.")
	_fit()


## Fehler nur für die Anfrage, die zuletzt ging: Scheitert der Eintrag um 17 Uhr erst nach dem Ende der Überstunden,
## überschriebe er sonst deren Zeile und böte den Spitznamen wieder an (Codex-Review zu #75; mit erst dort gedrückten
## Testtasten sogar vorbei an der Ablehnung).
func _failed(reason: String, kind: String, request: int) -> void:
	if not _current(kind, request):
		return
	board_status.add_theme_color_override("font_color", UiTheme.RED)
	board_status.text = reason
	name_row.visible = true
	name_edit.text = Leaderboard.nickname()
	_fit()


# ---------------------------------------------------------------------------
# Überstunden und Tagesauftrag

## Text des Knopfs für Überstunden (deutsch, für Lang.t): in der Singularität der Endlosmodus „Nach der Singularität“.
static func overtime_label(round_game: Game) -> String:
	if round_game != null and bool(round_game.map.get("endless", false)):
		return "Nach der Singularität"
	return "Überstunden machen"


## Nach einem Feierabend der Knopf für Überstunden; am Ende der Überstunden deren Ergebnis (_open_overtime); im
## Tagesauftrag das eigene Beste des Tages statt der Bestleistung.
func _apply_modes(booked: Dictionary) -> void:
	var offer := bool(result.get("overtime_offer", false)) and game != null
	overtime_button.visible = offer
	overtime_button.disabled = false
	# In der Singularität heißen die Überstunden „Nach der Singularität“ (Endlosmodus, Maps „endless“)
	overtime_button.text = Lang.t(overtime_label(game))
	var day: Dictionary = result.get("daily", {})
	# Was in Überstunden zählt: Erfolge und Freischaltungen der Runde nicht mehr, die Statistik schon (und was an ihr
	# hängt, auch Vibes); im Tagesauftrag gibt es weder Erfolge noch Statistik, da zählt nur die Zeit (mit Testtasten
	# zählt gar nichts, das steht schon unter der Bestenliste)
	overtime_button.tooltip_text = Lang.t("Noch fit? In Überstunden läuft die Uhr weiter und es wird immer härter. Gewertet wird, wie lange du bleibst.") \
		if not day.is_empty() or bool(result.get("cheated", false)) else Lang.t("Noch fit? In Überstunden läuft die Uhr weiter und es wird immer härter. Gewertet wird, wie lange du bleibst. Erfolge und Freischaltungen der Runde bleiben beim Stand von 17 Uhr, die Statistik zählt weiter.")
	if not day.is_empty():
		_daily_record(bool(booked.get("daily_best", false)))
		# Im Tagesauftrag gibt es keine Erfolge, das nächste Ziel gehört zum normalen Spiel
		goal_line.visible = false
		tip_line.visible = false
	if result.has("overtime"):
		_open_overtime()


## Im Tagesauftrag: neues Bestes des Tages oder das bisherige.
func _daily_record(fresh: bool) -> void:
	var best := Daily.best(str(result.get("daily", {}).get("key", "")))
	records.text = ""
	if fresh:
		records.text = Lang.t("Neues Tagesbestes!")
	elif not best.is_empty():
		records.text = Lang.t("Dein Bestes heute: bis %s Uhr") % Fmt.clock(float(best.get("zeit", 0.0)))
	records.visible = records.text != ""
	_record_new = fresh


## Ende der Überstunden: wie lange, was sie gebracht haben, Rekord, neue Erfolge aus Statistik und Konto und was die
## freischalten (Vibes wie Drum & Bass mit „Leerverkauf“; beim nächsten Rundenstart ist es schon offen,
## Unlocks.at_run_start, stünde also sonst nirgends). Erfolge und Freischaltungen der Runde gab es um 17 Uhr, das sagt
## die Zeile unter den Spalten (nicht im Tagesauftrag, dort zählt beides nicht).
func _open_overtime() -> void:
	var booked := commit_overtime(result)
	var seconds := float(result.get("overtime", 0.0))
	var coop: bool = result.get("coop", false)
	var who := _names(result.get("team", [])) if coop else str(result.get("hero_name", "Marius"))
	# Online für sich Feierabend gemacht (die anderen bleiben noch): nur die eigene Figur
	var team: Array = result.get("team", [])
	var me := _own(result)
	if bool(result.get("clocked_out", false)) and me < team.size():
		coop = false
		who = str(team[me]["hero_name"])
	title.text = Lang.t("Endlich Feierabend!")
	title.add_theme_color_override("font_color", UiTheme.GOLD)
	subtitle.text = (Lang.t("%s haben %s Überstunden gemacht.") if coop else Lang.t("%s hat %s Überstunden gemacht.")) % [
		who, _glue(Fmt.overtime(seconds))]
	if not result.get("daily", {}).is_empty():
		_daily_record(bool(booked.get("record", false)))
	elif bool(booked.get("record", false)):
		records.text = Lang.t("Neuer Rekord: %s Überstunden") % _glue(Fmt.overtime(seconds))
		_record_new = true
	elif float(booked.get("before", 0.0)) > 0.0:
		records.text = Lang.t("Längste Überstunden hier: %s") % _glue(Fmt.overtime(float(booked["before"])))
		_record_new = false
	else:
		records.text = ""
		_record_new = false
	records.visible = records.text != ""
	var earned := int(booked.get("earned", 0))
	cache_line.text = Lang.t("+%s Token-Cache fürs Upskilling") % Fmt.integer(earned)
	cache_line.visible = earned > 0
	_cache_earned = earned
	var parts: Dictionary = result.get("overtime_parts", {})
	# Gekappt werden Überstunden nur auf die Hälfte des Arbeitstags (unter RUN_MAX): keine Grenze je Runde ausweisen
	var full := int(booked.get("full", earned))
	var line := _cache_parts({"collected": parts.get("collected", 0.0), "minutes": parts.get("minutes", 0.0),
		"offshore": parts.get("offshore", 0.0), "skonto": parts.get("skonto", 0.0), "modifier": parts.get("modifier", 0.0),
		"effort": parts.get("effort", 1.0)}, full,
		int(result.get("overtime_cache", earned)), full)
	cache_parts.text = Lang.t("Überstunden zum halben Satz:\n%s") % line if line != "" else ""
	if int(result.get("overtime_cache", 0)) >= int(result.get("overtime_cap", 1 << 30)) or earned < full:
		cache_parts.text += NBSP + "· " + _glue(Lang.t("höchstens die Hälfte des Arbeitstags"))
	cache_parts.visible = earned > 0 and cache_parts.text != ""
	_show_achievements(booked.get("fresh", []))
	_show_unlocks(booked.get("opened", []))
	# Neue Rahmen gab es um 17 Uhr (Überstunden zählen dafür nicht)
	frames_line.visible = false
	# Statt des nächsten Ziels die Regel (über die ganze Breite, fällt bei wenig Platz erst nach dem Tipp weg); nicht im
	# Tagesauftrag und nicht mit Testtasten, da zählt beides nicht
	goal_line.text = Lang.t("Erfolge und Freischaltungen der Runde: Stand 17 Uhr · Statistik zählt weiter") \
		if result.get("daily", {}).is_empty() and not bool(result.get("cheated", false)) else ""
	goal_line.visible = goal_line.text != ""
	tip_line.visible = false
	offer.close()
	overtime_button.visible = false


## Was die Überstunden bringen, gleich an ihrem Ende verbucht (wie commit, jede Runde nur einmal): Token-Cache zum
## halben Satz unter eigener Kennung (Game.overtime_id), was seit 17 Uhr zur Statistik über alle Runden dazukam samt
## der Erfolge daraus (Achievements.record_overtime; nur, wenn der Feierabend hier mit dem Stand von 17 Uhr verbucht
## ist, nicht im Tagesauftrag und nicht mit Testtasten), die längsten Überstunden je Karte (wie jede Bestleistung nur
## allein an einem Gerät, Game.books_records; im Tagesauftrag dessen Bestes), die Überstunden als Nachtrag zum
## Datensatz der Rundenstatistik (RunLog.amend; der Datensatz ging um 17 Uhr los). Mit Testtasten, auch erst in den
## Überstunden gedrückt, bucht es nichts. Liefert earned, record, before, fresh (neue Erfolge, auch die des Kontos,
## die das Gutschreiben freischaltet) und opened (was diese Erfolge freischalten, etwa Vibes).
func commit_overtime(result_: Dictionary) -> Dictionary:
	var run_id := str(result_.get("run_id", ""))
	if run_id != "" and run_id == overtime_run:
		return overtime_booked
	var cheated: bool = result_.get("cheated", false)
	var unlocked_before := Achievements.unlocked.duplicate()
	var open_before := Unlocks.open_names()
	var earned := 0
	var full := 0
	if Profile.main != null and result_.has("overtime_cache") and not cheated:
		# Höchstens die Hälfte des Arbeitstags: online von dem, was er wirklich bekam, nicht vom Betrag davor (Review PR #71).
		# Nur, wenn der Tag gekappt war (Profile.RUN_MAX); sonst hält das schon Game.overtime_cap, und eine zweite Rundung
		# kostete am Limit einen Token
		var capped := Profile.with_expenses(int(result_.get("cache", 0))) > Profile.RUN_MAX
		var most := roundi(Profile.RUN_MAX * Game.OVERTIME_SHARE) if capped else Profile.RUN_MAX
		earned = Profile.main.credit(Game.overtime_id(run_id), int(result_["overtime_cache"]), most)
		full = maxi(earned, Profile.with_expenses(int(result_["overtime_cache"]))) if earned > 0 else 0
	if run_id != "" and run_id == closing_run:
		Achievements.record_overtime(result_)
	var fresh: Array = []
	for id in Achievements.unlocked:
		if not unlocked_before.has(id):
			fresh.append(id)
	var opened: Array = Unlocks.open_names().filter(func(name: String) -> bool: return not name in open_before)
	var map_id := str(result_.get("map", "buero"))
	var before := float(Records.load_best(map_id)["overtime"])
	var record := false
	var day: Dictionary = result_.get("daily", {})
	if not cheated and not day.is_empty():
		record = Daily.remember(str(day.get("key", "")), result_)
	elif Game.books_records(result_):
		record = Records.submit_overtime(map_id, float(result_.get("overtime", 0.0)))
	overtime_run = run_id
	overtime_booked = {"earned": earned, "full": full, "record": record, "before": before, "fresh": fresh, "opened": opened}
	RunLog.amend(result_, earned)
	# Bestenliste gleich, wie in commit (nach Überstunden auch der Feierabend um 17 Uhr noch einmal, Leaderboard.submit)
	_board_start(result_)
	return overtime_booked


## „Überstunden machen“: allein und an einem Gerät geht es gleich weiter, online erst, wenn alle wollen.
func _start_overtime() -> void:
	if not _counts(overtime_button) or game == null:
		return
	Sfx.play("select")
	if game.replica:
		overtime_button.disabled = true
		_vote_status(Lang.t("Warte auf die anderen …"), UiTheme.CYAN)
	game.start_overtime()


## Weg vom Fenster ohne Überstunden (Nochmal, Zum Titel): online ist das ein Nein.
func _leave_offer() -> void:
	if not overtime_button.visible:
		return
	overtime_button.visible = false
	if game != null:
		game.decline_overtime()


## Online: Nicht alle wollten Überstunden (oder die Zeit war um), die Runde ist zu Ende.
func overtime_declined() -> void:
	overtime_button.visible = false
	_vote_status(Lang.t("Keine Überstunden: Nicht alle wollten bleiben."), UiTheme.MUTED)


## Online: wie viele schon „Überstunden machen“ gedrückt haben.
func overtime_waiting(yes: int, of: int) -> void:
	if overtime_button.visible:
		_vote_status(Lang.t("Überstunden: %d von %d wollen bleiben …") % [yes, of], UiTheme.CYAN)


## Online: Die Verbindung ist weg. Überstunden gibt es dann keine mehr (wer gerade abstimmte, wartet nicht länger);
## das Fenster bleibt mit Nochmal und Zum Titel.
func connection_lost(text: String) -> void:
	overtime_button.visible = false
	_vote_status(text, UiTheme.RED)


## Online steht der Stand der Abstimmung dort, wo sonst die Bestenliste steht (Online-Runden kommen da nicht hinein).
func _vote_status(text: String, color: Color) -> void:
	board_status.visible = true
	board_status.add_theme_color_override("font_color", color)
	board_status.text = text
	_fit()
