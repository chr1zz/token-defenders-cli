class_name TitleScreen
extends CanvasLayer
## Titelbild: Name, die IT zwischen anrückenden Finance Bros, kurze Geschichte und zwei Reihen Knöpfe: Spielen
## (erst die Figurenwahl, dann die Kartenwahl), Tagesauftrag, Koop (solange er offen ist; zu zweit an einem Gerät: zwei
## Figuren nacheinander wählen; online: Raum eröffnen oder mit Code beitreten, dann die Lobby, in der der Gastgeber Karte
## und Start bestimmt), Upskilling (Fähigkeiten und Beschaffung der Waffen), Erfolge, darunter Bestenliste (je Karte),
## Enzyklopädie, Einstellungen und auf dem Desktop Beenden. Die Einstellungen sind ein Untermenü mit Steuerung, Sprache,
## Vibes (die Playlist: alle Stücke zum Anklicken, gesperrte mit Schloss und Bedingung, Musik-Player und Lautstärke),
## Vollbild und Lizenzen. Dazu die eigene Bestleistung auf der zuletzt gewählten Karte und die Version.

signal play_requested(hero_ids: Array, map_id: String)
signal language_changed
## Tagesauftrag starten (Daily.for_day)
signal daily_requested(day: Dictionary)

const STORY := "Das Controlling will das KI-Budget streichen. Die IT um Marius sammelt die letzten AI-Tokens ein, bevor die Finance Bros sie wegsparen. Halte durch bis Feierabend um 17 Uhr!"
const CONTROLS := "Laufen: %s, %s oder auf dem Handy tippen und ziehen.\nKoop an einem Gerät: Spieler 1 mit %s oder dem ersten Gamepad, Spieler 2 mit %s oder dem zweiten, Spieler 3 und 4 mit dem dritten und vierten.\nAngreifen: geht von selbst.\nTokens einsammeln füllt das Kontextfenster: Stufe rauf, Upgrade wählen (1 bis 4, %s würfelt neu).\nHedgefonds-Manager lassen Aktenkoffer fallen: Upgrades, mit dem passenden Gegenstand auch Entwicklungen.\nSnackautomaten, Kisten und Sektkühler kaputt hauen: Pizza, Magnet oder Not-Aus.\nKarte: %s (am Handy die Minimap antippen). Die Runde hält an.\nMusik: %s nächstes Stück, %s voriges, %s aus und an.\nVollbild: F11 oder Alt+Enter.\nPause: %s (online ohne Pause, %s gedrückt: Ping)."
## Dasselbe fürs Gamepad und das Steam Deck (InputPrompts)
const CONTROLS_PAD := "Laufen: linker Stick oder Steuerkreuz.\nKoop an einem Gerät: jede Figur mit eigenem Gamepad, in der Reihenfolge, in der sie angeschlossen sind.\nAngreifen: geht von selbst.\nTokens einsammeln füllt das Kontextfenster: Stufe rauf, Upgrade mit dem Steuerkreuz wählen, A nimmt es, %s würfelt neu.\nHedgefonds-Manager lassen Aktenkoffer fallen: Upgrades, mit dem passenden Gegenstand auch Entwicklungen.\nSnackautomaten, Kisten und Sektkühler kaputt hauen: Pizza, Magnet oder Not-Aus.\nKarte: %s. Die Runde hält an.\nMusik: %s nächstes Stück, %s voriges%s.\nMenüs: A bestätigt, B geht zurück.\nPause: Menütaste (online ohne Pause, %s gedrückt: Ping)."
const BOARD_ROWS := 10
## Koop-Knopf im Hauptmenü neben dem Tagesauftrag. Vom 22.10.2026 (nach 0.18.0) bis 0.36.2 war Koop ganz aus, auch an einem
## Gerät; bis zum 29.11.2026 stand der Knopf gesperrt da, danach fehlte er (Wunsch von chrizz: „der start bildschirm ist zu
## voll crowded geworden“). Seit 0.36.3 wieder an (chrizz, 02.12.2026: Shopseite, Screenshots und Trailer zeigen Koop an
## einem Gerät, dazu Remote Play Together); online bleibt aus, siehe ONLINE_OPEN.
const COOP_OPEN := true
## Online-Koop (Browser über coop.test.wtf, Steam mit Freunden). Aus, solange der Koop-Server die alte Fassung hat: Die Tafel
## zeigt dann nur Koop an einem Gerät und „Online-Koop folgt später.“
const ONLINE_OPEN := false
## Höhe der Fußzeile im Menü (Version links, Schrift rechts): Das Menü steht mittig darüber, sonst lief die Bestleistung
## bei 640 × 360 in die Versionszeile (Fund im echten Build 0.27.5, englisch)
const FOOTER := 18.0
const FOOTER_COLOR := Color("#6c7896")
## Abstand der Kärtchen im Kartenbaum (Platz für die Linien zwischen den Ebenen)
const TREE_GAP := Vector2(18, 10)
## Postkarten im Baum, von groß nach klein (16:9; halbe und volle bleiben pixelgenau)
## Postkarten unter dieser Höhe: Tafel neben den Baum statt darunter
const MIN_STACKED_PICTURE := 30.0
## Breite der Tafel neben dem Baum
const SIDE_DETAIL := 176.0
## Abstand der Kärtchen nebeneinander, wenn die Tafel daneben steht (6: Postkarten bei 640 × 360 104 Pixel breit, die
## längsten Unterschriften haben dann Luft; die Linien laufen nur zwischen den Reihen)
const SIDE_GAP := 6.0
## Postkarten neben der Tafel nie schmaler: längste Unterschrift (Konzernzentrale, Open-Plan Office: 102) plus Luft
const SIDE_MIN_PICTURE := 104.0
## Abstand der beiden Spalten der Tafel unter dem Baum
const DETAIL_COLUMN_GAP := 12
## Zeilen für die Beschreibung unter den Karten im Upskilling, auch wenn sie kürzer ist: Turbo braucht zwei, so springt
## die Tafel beim Weiterschalten nicht
const SMALL_LINE_SPACING := DetailFit.SMALL_LINE_SPACING
const DETAIL_SEPARATION := 2
## Breite des Players und des Hinweises darunter in den Vibes
const VIBES_HINT_WIDTH := 220.0
## Abstand der Knöpfe im Hauptmenü nebeneinander
const MENU_GAP := 4
## Breite der Tafel Einstellungen (die Knöpfe füllen sie)
const SETTINGS_WIDTH := 300.0
## Lizenzen mit dem Gamepad: Zeilen je Druck auf dem Steuerkreuz, Pixel je Sekunde mit dem rechten Stick (wie die
## Enzyklopädie), tote Zone
const LICENSE_LINES := 3
const LICENSE_STICK_SPEED := 420.0
const LICENSE_STICK_DEAD := 0.25

var root: Control
var menu: VBoxContainer
## Die beiden Knopfreihen im Hauptmenü (_even_columns)
var menu_rows: Array[FoldRow] = []
## Koop-Knopf im Hauptmenü, solange Koop offen ist (COOP_OPEN; Tests stellen es vor _build_menu um)
var coop_open := COOP_OPEN
## Online-Teile der Koop-Tafel (ONLINE_OPEN; Tests stellen es vor _build_coop um)
var online_open := ONLINE_OPEN
## Einstellungen (Wunsch von chrizz, 29.11.2026, Entscheidung „Einstellungen bündeln“): Untermenü mit Steuerung, Sprache,
## Vibes, Vollbild (Desktop und Browser) und Lizenzen. Der Knopf im Hauptmenü, die Tafel, ihr erster Knopf und der Knopf,
## über den man zuletzt in eine Tafel ging (dorthin kommt der Fokus beim Zurückkommen, sonst auf den ersten)
var settings_button: Button
var settings_panel: PanelContainer
var settings_first: Button
var settings_from: Button
var heroes_panel: VBoxContainer
var heroes_title: Label
var coop_panel: PanelContainer
var coop_first: Button
var coop_code: LineEdit
var coop_status: Label
var lobby_panel: PanelContainer
var lobby_share: Label
var lobby_invite: Button
var lobby_title: Label
var lobby_members: VBoxContainer
var lobby_map: Label
var lobby_hint: Label
var lobby_map_button: Button
var lobby_start: Button
var lobby_hero_button: Button
## Verbindung zum Koop-Server (gehört main und bleibt über Titel und Runde hinweg bestehen)
var koop: KoopClient
## Online-Koop über Steam (Steam-Fassung), sonst null
var steam_coop: SteamCoop
## Was als Nächstes passieren soll, sobald der Koop-Server die Anmeldung bestätigt hat
var after_welcome: Callable
## Wofür Figur und Karte gewählt werden: allein, zu zweit an einem Gerät oder online in der Lobby
var pick_mode := "solo"
var maps_panel: VBoxContainer
var board_panel: PanelContainer
var help: PanelContainer
## Lizenzen: eigene Angabe, Schrift, Godot und dessen Bestandteile (Licenses), Text erst beim Öffnen; unten mit Gamepad,
## wie man scrollt (_licenses_input), und die Richtung des linken Sticks beim letzten Ausschlag
var licenses_panel: PanelContainer
var licenses_hint: Label
var _licenses_stick := 0
var _licenses_rest := 0.0
## iPhone: wie man das Spiel ohne Leisten startet (Safari kennt dort kein Vollbild für Seiten)
var home_panel: PanelContainer
## Texte, die je nach Gerät (Tastatur oder Gamepad) anders lauten
var help_text: Label
## „Tasten belegen“ unter der Steuerung (ControlsPanel)
var help_controls: Button
var controls_panel: ControlsPanel
var vibes_hint: Label
var coop_hint: Label
var language_panel: PanelContainer
## Einmalige Frage nach der Rundenstatistik in der Steam-Fassung (RunLog.needs_consent, Einwilligung nach § 25 TDDDG)
var consent_panel: PanelContainer
var consent_yes: Button
var consent_no: Button
var language_buttons := {}
var licenses_text: RichTextLabel
## Vibes: alle Stücke als Knöpfe, daneben der Musik-Player mit Lautstärke; oben wie viele offen sind, unten die
## Tasten oder, bei einem gesperrten Stück, was man dafür tun muss (Unlocks.vibe_hint)
var vibes_panel: PanelContainer
var vibes_tracks := {}
var vibes_button: Button
var recap_button: Button
## Zähler für den Hinweis auf gesperrte Vibes am Knopf (nur der letzte stellt ihn zurück)
var vibes_blocked := 0
var vibes_count: Label
## Die Tasten des Players als Text (_refresh_prompts) und das gesperrte Stück, dessen Bedingung gerade dasteht
var vibes_keys := ""
var vibes_locked := ""
## Gesperrte Stücke kaufen (Skills.VIBES, seit 0.18.4): der Knopf unter dem Hinweis gilt für vibes_locked; der erste
## Druck fragt nach (vibes_armed), der zweite kauft. Im Browser kommt der Kauf erst mit der Antwort des Servers an,
## bis dahin wartet das Stück in vibes_bought und läuft, sobald es offen ist.
var vibes_buy: Button
var vibes_armed := false
var vibes_bought := ""
## Erfolge: alle als Bildchen, oben der Stand, unten die Beschreibung des gewählten
var achievements_panel: PanelContainer
var achievement_cells: Array[Button] = []
var achievements_count: Label
var achievements_detail: Label
## Weiterbildung: Karten der Fähigkeiten, Kontostand, Beschreibung, Charakter-Code
var skills_panel: PanelContainer
var skill_cards: Array[Button] = []
## Zweiter Teil der Weiterbildung (seit 0.17): die Beschaffung mit einer Karte je Waffe; zwei Reiter oben schalten
## zwischen „faehigkeiten“ und „beschaffung“ um (skills_part, bleibt bis zum Neustart gemerkt)
var skills_grid: GridContainer
var weapons_grid: GridContainer
var weapon_cards: Array[Button] = []
var skills_tab: Button
var weapons_tab: Button
var skills_part := "faehigkeiten"
var skills_balance: Label
var skills_detail: Label
## Höhe des Texts unter den Karten je Teil („faehigkeiten“, „beschaffung“): der höchste Text dort (_fit_skills)
var skills_reserve := {}
## Ob der Platz dafür gekürzt werden musste, weil die Tafel sonst aus dem Fenster ragte (DetailFit.cap)
var skills_cut := {}
var skills_code: Label
## Auswählen statt kaufen (Wunsch von chrizz, 30.11.2026: „press on die auswahl felder skillt sofort ohne bestätigung. mach
## eine beschreibung dazu und einen bestätigungs button“): Klick, Tippen, Enter oder A wählen eine Karte aus (hervorgehoben,
## unten ihre Beschreibung), gekauft wird erst mit „Kaufen (Preis)“. Die ausgewählte Karte, der Knopf, daneben der Grund,
## wenn es nicht geht, und ob die Karte zuletzt mit Maus oder Finger gedrückt wurde (sonst springt der Fokus auf Kaufen)
var skills_chosen: Button
var buy_button: Button
var buy_note: Label
var skills_pointer := false
var chosen_style: StyleBoxFlat
var code_edit: LineEdit
var play_button: Button
## Weiterbildung leuchtet grün, wenn eine Stufe bezahlbar ist; Erfolge zeigen den Stand
var skills_button: Button
var achievements_button: Button
## Fußzeile mit Version und Schriftnachweis, nur im Menü sichtbar
var version_label: Label
## Testphase: „Alles entsperren“ oben links (Unlocks.test_button(), nicht in der Steam-Fassung), null, wenn es den Knopf nicht gibt
var unlock_all_button: Button
## Presse-Modus (Presse): Hinweis oben links im Hauptmenü, sonst null
var press_note: Label
var credit_label: Label
var cards: Array[HeroCard] = []
## Figurenwahl: Spalten der Zellen und Breite der Tafel (wie die Waffenwahl, CharacterPanel.WIDTH)
const HERO_COLUMNS := 12
const HERO_WIDTH := 540.0
## Abstand zwischen den Werten der Figur und ihrem Feierabend
const FRAME_GAP := 8
## Figurenwahl (seit 09.12.2026 eine Tafel wie die Waffenwahl): oben die Überschrift, darunter alle Figuren als kleine
## Zellen in HERO_COLUMNS Spalten (spielbare, Zufall, dann die geplanten; scrollt nur, wenn die Höhe nicht reicht), darunter
## die Figur im Fokus, unten rechts Weiter und Zurück
var hero_scroll: ScrollContainer
var hero_grid: GridContainer
var hero_detail: PanelContainer
var hero_lines: VBoxContainer
var hero_next: Button
var hero_back: Button
var hero_shown: HeroCard
## Ausgewählte Figur (goldener Rahmen): Weiter nimmt sie
var hero_selected: HeroCard
var detail_head: HBoxContainer
var detail_name: Label
var detail_role: Label
## Gruppe der Figur im Fokus (echte IT oder Schatten-IT)
var detail_group: Label
var detail_weapon: HBoxContainer
var detail_weapon_icon: TextureRect
var detail_weapon_name: Label
## Leben, Tempo und Vorteile (geplant: der Hinweis, dass sie noch kommt)
var detail_stats: Label
## Höchster Effort mit Feierabend in der Farbe des Rahmens (Achievements.frame_effort)
var detail_frame: Label
var detail_text: Label
var map_cards: Array[MapCard] = []
## Kartenbaum in der Kartenwahl, Größe eines Kärtchens darin, Postkarte groß in der Tafel
var map_tree: Control
var tree_card := Vector2(68, 40)
var map_bar: HBoxContainer
var map_heading: HBoxContainer
var map_body: BoxContainer
var map_detail: PanelContainer
## Spalten der Tafel: nebeneinander unter dem Baum, untereinander daneben
var map_split: BoxContainer
var map_right: VBoxContainer
## Model, das die Tafel gerade zeigt
var map_shown: MapCard
var map_head: HFlowContainer
var map_role: Label
## Tafel neben dem Baum: kleine Schrift
var detail_small := false
## Platz für den Text der Tafel (ohne Rand), solange sie neben dem Baum steht und so hoch ist wie er; unter dem Baum -1
## (dort ist sie so hoch wie der höchste Text, _tallest_detail). Was in den kleinsten Fenstern mehr braucht, kürzt
## _trim_map_lines.
var map_room := -1.0
## Abstand der Kärtchen im Baum (TREE_GAP, neben der Tafel enger)
var tree_gap := TREE_GAP
var map_text: Label
var map_perks: Label
var map_finale: Label
var map_record: Label
var map_effort: Label
## Effort-Knöpfe in der Kartenwahl: Kennung → Knopf
var effort_buttons := {}
## Modifier (Modifiers, seit 0.29): Knopf in der Leiste der Kartenwahl, öffnet das Untermenü mit allen
var modifier_button: Button
var modifiers_panel: ModifiersPanel
## Schalter in der Weiterbildung: mit oder ohne gekaufte Fähigkeiten spielen
var training_toggle: Button
## Upskilling gebaut (beim ersten Öffnen, _build_skills_content)
var skills_built := false
## Kauf im Upskilling, auf den der Server noch antwortet (nur im Browser; offline und im Testkonto gilt er gleich): Kennung der
## Fähigkeit oder Waffe, ihre Stufe davor und die Firma (Settings.slot), für die er läuft. Ton und grüne Meldung kommen erst mit
## der Antwort (_on_skills_account), und bis dahin kauft keine Karte (_buying).
var skills_buying := ""
var skills_before := 0
var skills_slot := 0
## Wie viele Figuren gewählt werden (allein 1, Koop an einem Gerät 2) und welche schon feststehen
var team_size := 1
var chosen_heroes: Array = []
## Figuren im Titelbild: [Bild, Textur, Zeile im Gegnerbild oder -1 für Spielfiguren]
var lineup: Array = []
## Zuletzt gezeigter Schritt der Figuren im Menü (nur bei Wechsel neu setzen)
var lineup_step := -1
var board: Leaderboard
var board_grid: GridContainer
var board_status: Label
## Nummer der zuletzt gestellten Anfrage an die Bestenliste: ältere Antworten zählen nicht
var _board_request := 0
## Rundenstatistik an oder aus (in der Bestenliste)
var stats_button: Button
var board_map := 0
var board_map_label: Label
var name_edit: LineEdit
var board_back: Button
var time := 0.0
## Tagesauftrag: Bedingungen von heute, Tagesliste, Start (DailyPanel)
var daily_panel: DailyPanel
## Welche Liste die Bestenliste zeigt: "" (Feierabend je Karte), "ueberstunden" (je Karte) oder "tag" (Tagesauftrag)
var board_mode := ""
var board_mode_button: Button
## Firmen (Spielstände, seit 0.28): Tafel mit Namensabfrage und der Knopf neben dem Untertitel mit dem Namen der aktiven
## Firma
var companies_panel: CompaniesPanel
var company_button: Button
## Bestleistung unter den Knöpfen (je Firma, nach einem Wechsel neu)
var record_label: Label
## Token-Cache oben rechts im Hauptmenü (seit 0.31), alle 15 Sekunden mit Glitzern
var token_counter: TokenCounter
## „Turbo frei!“ über dem Menü, einmal je Firma (TurboFreePanel.due)
var turbo_free_panel: TurboFreePanel
## Charakterbildschirm (seit 0.28): Startwaffe und Kollege zwischen Figuren- und Kartenwahl (allein)
var character_panel: CharacterPanel


func _ready() -> void:
	# Teppich und Abdunklung über das ganze Fenster, auch unter Notch und Home-Leiste; nur die Inhalte
	# rücken auf Handys auf den sicheren Bereich ein
	var floor := TextureRect.new()
	floor.texture = Art.CARPET
	floor.stretch_mode = TextureRect.STRETCH_TILE
	floor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floor)
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.04, 0.08, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ScreenFit.keep_safe(root)
	root.theme = UiTheme.make()
	add_child(root)
	board = Leaderboard.new()
	board.listed.connect(_show_board)
	board.failed.connect(func(reason: String, _kind: String, request: int) -> void:
		if request == _board_request:
			board_status.text = reason)
	add_child(board)
	_build_menu()
	_build_coop()
	_build_lobby()
	_build_heroes()
	_build_maps()
	_build_board()
	_build_help()
	_build_skills()
	_build_achievements()
	_build_vibes()
	_build_licenses()
	_build_home_hint()
	_build_language()
	_build_modes()
	_build_encyclopedia()
	_build_controls()
	_build_consent()
	_build_companies()
	_build_character()
	_build_modifiers()
	_refresh_prompts()
	InputPrompts.watch(_refresh_prompts)
	# Fußzeile nur im Menü; die Figurenwahl braucht in drei Reihen die ganze Höhe
	version_label = UiTheme.label(Changelog.detail(), 13, FOOTER_COLOR)
	version_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version_label.offset_left = 6.0
	version_label.offset_top = -FOOTER
	root.add_child(version_label)
	credit_label = UiTheme.label(Lang.t("Schrift: Fusion Pixel (OFL)") if Lang.cjk()
		else Lang.t("Schrift: Pixel Operator (CC0)"), 13, FOOTER_COLOR)
	credit_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	credit_label.offset_left = -240.0
	credit_label.offset_right = -6.0
	credit_label.offset_top = -FOOTER
	credit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(credit_label)
	if Unlocks.test_button():
		_build_unlock_all()
	if Presse.aktiv():
		_build_press_note()
	_build_token_counter()
	_build_turbo_free()
	if koop != null:
		koop.welcomed.connect(func() -> void:
			_coop_message("")
			if after_welcome.is_valid():
				var action := after_welcome
				after_welcome = Callable()
				action.call())
		koop.room_changed.connect(func(room: Dictionary) -> void:
			if room.has("code") and str(room.get("state", "")) == "lobby":
				_fill_lobby(room)
				if not heroes_panel.visible and not maps_panel.visible:
					_show(lobby_panel))
		koop.failed.connect(_show_coop_error)
	if steam_coop != null:
		steam_coop.failed.connect(_show_coop_error)
	# Die Rundenstatistik fragt seit 0.17.16 nicht mehr (RunLog.switch_on_unasked), die Steam-Fassung seit 0.27.3 aber einmal,
	# bevor sie etwas misst oder sendet
	if RunLog.needs_consent() and not RunLog.asked():
		_show(consent_panel)
	else:
		_show_start()


## Ließ sich ein Spielstand der Sitzung beim Laden nicht lesen (Settings.locked), speichert sie ihn nie: Dann steht der
## Hinweis vorn in der Versionszeile (oft ist nur eine Datei gesperrt, etwa bestleistung.cfg: Er warnt darum vor einem
## unvollständig gespeicherten Spielstand, nicht vor einer ganz ungespeicherten Sitzung; Codex PR #71), die die ganze Breite bekommt; was nicht mehr passt, kürzt sie hinten (die Version).
func _footer_hint() -> void:
	var locked := Settings.locked()
	var hint := Lang.t("Spielstand teils nicht lesbar: wird nicht vollständig gespeichert. Bitte das Spiel neu starten.")
	version_label.text = (hint + " · " if locked else "") + Changelog.detail()
	version_label.add_theme_color_override("font_color", UiTheme.RED if locked else FOOTER_COLOR)
	version_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if locked else TextServer.OVERRUN_NO_TRIMMING
	version_label.anchor_right = 1.0 if locked else 0.0
	version_label.offset_right = -6.0 if locked else version_label.offset_left
	credit_label.visible = credit_label.visible and not locked


## Nach der Einwilligung (oder ohne sie): beim ersten Start mit Firmen zuerst der Name der Firma, sonst das Menü.
func _show_start() -> void:
	if Companies.needs_name():
		_show(companies_panel)
		companies_panel.open_name("erste", Companies.active())
	else:
		_show(menu)


## Erfolge: alle 100 als Bildchen in einem Raster, gesperrte dunkel, versteckte als Fragezeichen;
## unten Name, Text und Stand des gewählten.
func _build_achievements() -> void:
	achievements_panel = PanelContainer.new()
	_centered(achievements_panel)


## Inhalt der Erfolge erst beim ersten Öffnen (_show): 100 Felder mit Bild und Fragezeichen, rund ein Drittel der
## Zeit fürs Titelbild, das nach jeder Runde neu entsteht.
func _build_achievements_content() -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	achievements_panel.add_child(list)
	var head := HBoxContainer.new()
	list.add_child(head)
	head.add_child(UiTheme.label(Lang.t("Erfolge"), 26, UiTheme.GOLD, true, 6))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	achievements_count = UiTheme.label("", 13, UiTheme.GOLD, true)
	head.add_child(UiTheme.on_title_line(achievements_count))
	var grid := GridContainer.new()
	grid.columns = 17
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	list.add_child(grid)
	for entry in Achievements.shown():
		var cell := UiTheme.button("")
		cell.custom_minimum_size = Vector2(24, 24)
		var picture := TextureRect.new()
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# 16 × 16 in der 24er-Zelle: Bildzeichen 1:1, größere Bilder als Ausschnitt mit 16, 32 oder 64 Pixeln (genau 1,
		# 1/2, 1/4), sonst wurden Pixel ungleich breit
		picture.offset_left = 4.0
		picture.offset_top = 4.0
		picture.offset_right = -4.0
		picture.offset_bottom = -4.0
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.texture = Achievements.cell_texture(entry)
		cell.add_child(picture)
		var mark := UiTheme.label("?", 13, UiTheme.MUTED, true)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cell.add_child(mark)
		cell.set_meta("id", entry["id"])
		cell.set_meta("picture", picture)
		cell.set_meta("mark", mark)
		cell.focus_entered.connect(_describe_achievement.bind(entry["id"]))
		cell.mouse_entered.connect(_describe_achievement.bind(entry["id"]))
		grid.add_child(cell)
		achievement_cells.append(cell)
	achievements_detail = UiTheme.label("", 13, UiTheme.INK)
	# Bricht um und hat feste Höhe: den Platz gibt der höchste Text (_fit_achievements), damit die Tafel nicht springt,
	# wenn die Maus von Erfolg zu Erfolg wandert
	DetailFit.make_fixed(achievements_detail)
	list.add_child(achievements_detail)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(func() -> void: _show(menu))
	list.add_child(back)
	if root != null:
		root.resized.connect(func() -> void:
			if achievements_panel.visible:
				_fit_achievements())
	_fit_achievements()


func _build_licenses() -> void:
	licenses_panel = PanelContainer.new()
	_centered(licenses_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	licenses_panel.add_child(list)
	list.add_child(UiTheme.label(Lang.t("Lizenzen"), 26, UiTheme.GOLD, true, 6))
	licenses_text = RichTextLabel.new()
	# 12 volle Zeilen zu 16 Pixeln plus 2 × 6 Innenabstand (UiTheme: RichTextLabel)
	licenses_text.custom_minimum_size = Vector2(580, 204)
	licenses_text.scroll_active = true
	licenses_text.selection_enabled = false
	licenses_text.focus_mode = Control.FOCUS_ALL
	licenses_text.add_theme_color_override("default_color", UiTheme.INK)
	licenses_text.add_theme_font_size_override("normal_font_size", Art.text_size())
	licenses_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	licenses_text.gui_input.connect(_licenses_input)
	# Ein Ausschlag, der beim Verlassen des Texts noch galt, zählt beim Zurückkommen nicht mehr als gehalten
	licenses_text.focus_entered.connect(func() -> void: _licenses_stick = 0)
	list.add_child(licenses_text)
	# Unten Zurück, daneben mit Gamepad, wie man scrollt (die Tafel wird dadurch nicht höher)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	list.add_child(bottom)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_back_to_settings)
	bottom.add_child(back)
	licenses_hint = UiTheme.label("", 13, UiTheme.MUTED)
	licenses_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(licenses_hint)


## Lizenzen mit dem Gamepad lesen (Prüfung „alles mit Controller“, 02.12.2026): RichTextLabel scrollt nur mit Tasten,
## Steuerkreuz und Stick sprangen gleich auf Zurück, der lange Text ließ sich nicht lesen. Jetzt scrollen hoch und runter
## LICENSE_LINES Zeilen je Druck (am Ende geht runter weiter auf Zurück), LB und RB eine Seite (keine Musik), der rechte
## Stick fließend wie in der Enzyklopädie (_process).
func _licenses_input(event: InputEvent) -> void:
	var bar := licenses_text.get_v_scroll_bar()
	var lines := 0
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		if motion.axis != JOY_AXIS_LEFT_Y:
			return
		# Nur der Ausschlag zählt, nicht jedes Zittern danach
		var direction := 0 if absf(motion.axis_value) < 0.5 else (1 if motion.axis_value > 0.0 else -1)
		var fresh := direction != 0 and direction != _licenses_stick
		_licenses_stick = direction
		if direction == 0:
			return
		if not fresh:
			licenses_text.accept_event()
			return
		lines = direction * LICENSE_LINES
	elif event is InputEventJoypadButton and event.pressed:
		var button := (event as InputEventJoypadButton).button_index
		if button == JOY_BUTTON_LEFT_SHOULDER or button == JOY_BUTTON_RIGHT_SHOULDER:
			bar.value += bar.page * (1.0 if button == JOY_BUTTON_RIGHT_SHOULDER else -1.0)
			licenses_text.accept_event()
			return
		if event.is_action_pressed("ui_up"):
			lines = -LICENSE_LINES
		elif event.is_action_pressed("ui_down"):
			lines = LICENSE_LINES
		else:
			return
	else:
		return
	if lines > 0 and bar.value >= bar.max_value - bar.page - 1.0:
		return
	bar.value += lines * Art.font().get_height(Art.text_size())
	licenses_text.accept_event()


## iPhone: Safari erlaubt Seiten kein Vollbild. Auf dem Home-Bildschirm startet das Spiel ohne Leisten
## (apple-mobile-web-app-capable im Export).
func _build_home_hint() -> void:
	home_panel = PanelContainer.new()
	home_panel.custom_minimum_size = Vector2(420, 0)
	_centered(home_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	home_panel.add_child(list)
	list.add_child(UiTheme.label(Lang.t("Vollbild auf dem iPhone"), 26, UiTheme.GOLD, true, 6))
	var text := UiTheme.label(Lang.t("Safari erlaubt Webseiten auf dem iPhone kein Vollbild. So geht es trotzdem: In Safari auf Teilen tippen, dann auf\n„Zum Home-Bildschirm“. Von dort startet Token Defenders ohne Leisten. Dort einmal das Passwort eingeben; deinen Fortschritt holst du mit deinem Charakter-Code."), 13, UiTheme.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(400, 0)
	list.add_child(text)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(_back_to_settings)
	list.add_child(back)


## Texte mit Tasten oder Knöpfen, je nachdem, womit zuletzt gespielt wurde (InputPrompts), mit der eigenen Belegung
## (Controls); neu nach jeder Änderung in „Tasten belegen“.
func _refresh_prompts() -> void:
	var music := PackedStringArray()
	if InputPrompts.pad:
		# Musik aus und an hat am Gamepad keine Voreinstellung (0.32): nur nennen, wenn jemand einen Knopf gewählt hat
		var mute := Lang.t(", %s aus und an") % Controls.pad_text("music_mute") if Controls.has_pad("music_mute") else ""
		help_text.text = Lang.t(CONTROLS_PAD) % [Controls.pad_text("reroll"), Controls.pad_text("map"),
			Controls.pad_text("music_next"), Controls.pad_text("music_prev"), mute, Controls.pad_text("net_stats")]
		vibes_keys = _vibes_keys_text(true)
		coop_hint.text = Lang.t("Jede Figur mit eigenem Gamepad, in der Reihenfolge, in der sie angeschlossen sind. Spieler 1 und 2 gehen auch mit der Tastatur.")
		licenses_hint.text = Lang.t("Steuerkreuz und rechter Stick scrollen, %s %s eine Seite") % [Controls.button_name(JOY_BUTTON_LEFT_SHOULDER),
			Controls.button_name(JOY_BUTTON_RIGHT_SHOULDER)]
	else:
		licenses_hint.text = ""
		for action in ["music_next", "music_prev", "music_mute"]:
			music.append(Controls.keys_text(action))
		var first := Controls.move_keys(0)
		var second := Controls.move_keys(1)
		help_text.text = Lang.t(CONTROLS) % ([first, second, first, second, Controls.keys_text("reroll"),
			Controls.keys_text("map")] + Array(music) + [Controls.keys_text("pause"), Controls.keys_text("net_stats")])
		vibes_keys = _vibes_keys_text(false)
		coop_hint.text = Lang.t("Spieler 1: %s oder erstes Gamepad\nSpieler 2: %s oder zweites Gamepad\nSpieler 3 und 4: drittes und viertes Gamepad") % [first, second]
	if vibes_locked == "":
		vibes_hint.text = vibes_keys


## Sprachauswahl: jede Sprache mit ihrem eigenen Namen, die aktuelle in Gold. Die Überschrift steht in
## beiden Sprachen, damit man sie auch findet, wenn man die eingestellte nicht lesen kann.
func _build_language() -> void:
	language_panel = PanelContainer.new()
	language_panel.custom_minimum_size = Vector2(360, 0)
	_centered(language_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	language_panel.add_child(list)
	var title := UiTheme.label("Sprache · Language · Idioma · 语言", 26, UiTheme.GOLD, true, 6)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	list.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	for entry in Lang.LANGUAGES:
		var code: String = entry[0]
		var button := UiTheme.button(entry[1])
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if code == Lang.code():
			button.add_theme_color_override("font_color", UiTheme.GOLD)
		button.pressed.connect(func() -> void:
			Sfx.play("select")
			if code == Lang.code():
				_back_to_settings()
				return
			Lang.set_language(code)
			language_changed.emit())
		grid.add_child(button)
		language_buttons[code] = button
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(_back_to_settings)
	list.add_child(back)


## Erst beim ersten Öffnen: die Texte sind lang (Godot bringt rund 80 000 Zeichen Lizenzen mit).
func _fill_licenses() -> void:
	if licenses_text.get_parsed_text() != "":
		return
	for section in Licenses.sections():
		licenses_text.push_font(Art.bold())
		licenses_text.push_color(UiTheme.GOLD)
		licenses_text.add_text(section[0])
		licenses_text.pop()
		licenses_text.pop()
		licenses_text.newline()
		licenses_text.add_text(section[1])
		licenses_text.newline()
		licenses_text.newline()


func _build_vibes() -> void:
	vibes_panel = PanelContainer.new()
	_centered(vibes_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	vibes_panel.add_child(list)
	var head := HBoxContainer.new()
	list.add_child(head)
	head.add_child(UiTheme.label(Lang.t("Vibes"), 26, UiTheme.GOLD, true, 6))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	vibes_count = UiTheme.label("", 13, UiTheme.MUTED)
	head.add_child(UiTheme.on_title_line(vibes_count))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	list.add_child(columns)
	var grid := GridContainer.new()
	# Zwei Spalten, so breit wie früher drei Spalten. Seit der Singularität (13 Stücke) sind es sieben Reihen: Die Knöpfe
	# haben dafür die enge Schrift der Karten (17 statt 22 Pixel Zeilenhöhe), sonst ragte die Tafel in 640 × 360 über den
	# Rand (bis 09.12.2026, tools/textcheck.gd mit --raender=1)
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	columns.add_child(grid)
	for name in MusicIndex.TRACKS:
		var button := UiTheme.button(Sfx.track_title(name))
		button.custom_minimum_size = Vector2(158, 26)
		button.add_theme_font_override("font", OptionCard.font("regular"))
		button.add_theme_font_size_override("font_size", OptionCard.font_size("regular"))
		# Gesperrte bleiben im Fokus erreichbar (Gamepad): Drücken oder Darüberfahren zeigt die Bedingung
		button.pressed.connect(_pick_vibe.bind(name))
		button.focus_entered.connect(_describe_vibe.bind(name))
		button.mouse_entered.connect(_describe_vibe.bind(name, true))
		# „Neu!“ oben rechts wie auf den Karten der Figuren
		var badge := UiTheme.label(Lang.t("Neu!"), 13, UiTheme.GOLD, true, 4)
		badge.anchor_left = 1.0
		badge.anchor_right = 1.0
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.offset_right = -3.0
		badge.offset_top = -5.0
		badge.visible = false
		button.add_child(badge)
		button.set_meta("badge", badge)
		grid.add_child(button)
		vibes_tracks[name] = button
	# Rechts der Player und darunter der Hinweis (Tasten oder Bedingung): füllt die Lücke neben den Stücken
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	columns.add_child(side)
	var player := VibesBox.new()
	player.custom_minimum_size = Vector2(VIBES_HINT_WIDTH, 0)
	player.focused.connect(_vibes_keys_hint)
	side.add_child(player)
	vibes_hint = UiTheme.label("", 13, UiTheme.MUTED)
	# Bricht um und hat feste Höhe: den Platz gibt der höchste Text (_fit_vibes), damit die Tafel nicht springt, wenn die
	# Maus von Stück zu Stück wandert
	DetailFit.make_fixed(vibes_hint)
	vibes_hint.custom_minimum_size = Vector2(VIBES_HINT_WIDTH, 0)
	side.add_child(vibes_hint)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	list.add_child(bottom)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_back_to_settings)
	back.focus_entered.connect(_vibes_keys_hint)
	bottom.add_child(back)
	# Nur bei einem gesperrten Stück zu sehen, rechts neben Zurück unter dem Hinweis (dort kostet er keine Höhe: Die Tafel
	# muss mit der längsten Bedingung in 320 Pixel passen); der Fokus darauf lässt die Bedingung stehen
	vibes_buy = UiTheme.button("")
	vibes_buy.custom_minimum_size = Vector2(220, 26)
	vibes_buy.visible = false
	vibes_buy.pressed.connect(_buy_vibe)
	bottom.add_child(vibes_buy)
	if Sfx.main != null:
		Sfx.main.track_changed.connect(_fill_vibes)
		Sfx.main.skip_blocked.connect(_on_skip_blocked)
	if Profile.main != null:
		Profile.main.changed.connect(_on_vibes_account)
		Profile.main.failed.connect(_on_vibes_failed)
	if root != null:
		root.resized.connect(func() -> void:
			if vibes_panel.visible:
				_fit_vibes())
	_fill_vibes()
	_fit_vibes()


## Stand der Vibes: das laufende Stück in Gold (auch auf dem Knopf im Menü), gesperrte grau mit Schloss, ein ✓ (Lang.check_mark) hinter
## Stücken, mit denen schon eine Runde zu Ende ging (für Vibe Check), „Neu!“ auf frisch freigeschalteten, oben wie viele
## offen sind. Beim Öffnen neu, weil der Stand vom Server später kommen kann.
func _fill_vibes() -> void:
	var played: Array = Achievements.lists.get("vibes", [])
	var open := 0
	for name in vibes_tracks:
		var button: Button = vibes_tracks[name]
		var unlocked := Unlocks.vibe_open(name)
		if unlocked:
			open += 1
		button.icon = null if unlocked else Art.icon("schloss")
		button.text = Sfx.track_title(name) + (" " + Lang.check_mark() if name in played else "")
		if name == Sfx.music_track():
			button.add_theme_color_override("font_color", UiTheme.GOLD)
		elif not unlocked:
			button.add_theme_color_override("font_color", UiTheme.MUTED)
		else:
			button.remove_theme_color_override("font_color")
		(button.get_meta("badge") as Label).visible = Unlocks.vibe_new(name)
	vibes_count.text = Lang.t("%d von %d offen") % [open, vibes_tracks.size()]
	vibes_button.text = Sfx.music_label()


## Stück gewählt: offen spielt es gleich, gesperrt geht der Fokus auf den Kaufknopf (ohne ihn der Fehlerton und die
## Bedingung).
func _pick_vibe(track: String) -> void:
	if not Unlocks.vibe_open(track):
		_describe_vibe(track)
		if vibes_buy.visible:
			if vibes_buy.is_visible_in_tree():
				vibes_buy.grab_focus()
		else:
			Sfx.play("hurt", 1.3)
		return
	if Unlocks.VIBES.has(track):
		Unlocks.mark_seen("vibe:" + track)
	Sfx.set_music_track(track)


## Unten die Bedingung des gesperrten Stücks im Fokus samt Stand und der Kaufknopf, bei offenen die Tasten. Ein offenes
## gilt damit als angesehen: „Neu!“ verschwindet. Mit der Maus über einem offenen Stück bleibt ein Kaufangebot stehen:
## Der Weg zum Knopf führt oft über andere Stücke.
func _describe_vibe(track: String, by_mouse := false) -> void:
	if not Unlocks.vibe_open(track):
		if track != vibes_locked:
			vibes_armed = false
		vibes_locked = track
		vibes_hint.text = Unlocks.vibe_hint(track)
		vibes_hint.add_theme_color_override("font_color", UiTheme.INK)
		_offer_vibe()
		return
	if by_mouse and vibes_buy.visible:
		return
	if Unlocks.VIBES.has(track):
		Unlocks.mark_seen("vibe:" + track)
		((vibes_tracks[track] as Button).get_meta("badge") as Label).visible = false
	_vibes_keys_hint()
	# Das ✓ erklärt: Mit diesem Stück ging schon eine Runde zu Ende, Stand von Vibe Check
	var played: Array = Achievements.lists.get("vibes", [])
	if track in played:
		vibes_hint.text += "\n" + Lang.t("✓ Runde damit beendet (Vibe Check %d/%d)") % [played.size(),
			int(Achievements.get_entry("VIBES_ALL")["check"][2])]


## Unten wieder die Tasten (Fokus auf dem Player, auf Zurück oder einem offenen Stück): Die Bedingung eines gesperrten
## Stücks bleibt sonst stehen, wenn der Fokus weiterwandert.
func _vibes_keys_hint() -> void:
	vibes_locked = ""
	vibes_armed = false
	vibes_buy.visible = false
	vibes_hint.text = vibes_keys
	vibes_hint.add_theme_color_override("font_color", UiTheme.MUTED)


## „Im Spiel: N nächstes Stück, …“ mit den Knöpfen des Gamepads oder den Tasten (der Hinweis, solange kein gesperrtes Stück im
## Fokus ist)
func _vibes_keys_text(pad: bool) -> String:
	if pad and not Controls.has_pad("music_mute"):
		return Lang.t("Im Spiel: %s nächstes Stück, %s voriges.") % [Controls.pad_text("music_next"), Controls.pad_text("music_prev")]
	var music := PackedStringArray()
	for action in ["music_next", "music_prev", "music_mute"]:
		music.append(Controls.pad_text(action) if pad else Controls.keys_text(action))
	return Lang.t("Im Spiel: %s nächstes Stück, %s voriges, %s Musik aus und an.") % Array(music)


## Alles, was unter den Stücken stehen kann: die Tasten (mit Gamepad und ohne, auch mit dem Hinweis auf Vibe Check), je
## gesperrtem Stück die Bedingung (mit dem, was zum Kauf fehlt), die Frage vor dem Kauf und die Antworten darauf. Ein
## Text vom Server (_on_vibes_failed) ist nicht dabei: Der endet mit „…“, wenn er nicht passt.
func _vibes_texts() -> Array:
	var total := int(Achievements.get_entry("VIBES_ALL")["check"][2])
	var checked := "\n" + Lang.t("✓ Runde damit beendet (Vibe Check %d/%d)") % [total, total]
	var enough := Lang.t("Dafür reicht der Token-Cache noch nicht.")
	var texts: Array = [enough, Lang.t("Wird gekauft …")]
	for pad in [true, false]:
		texts.append_array([_vibes_keys_text(pad), _vibes_keys_text(pad) + checked])
	for track in MusicIndex.TRACKS:
		if Unlocks.vibe_open(track):
			continue
		var hint := Unlocks.vibe_hint(track)
		texts.append(hint)
		var id := Skills.vibe_key(track)
		var cost := Skills.price(id, Profile.level(id))
		if cost > 0:
			# Mit dem größten Betrag: so viel fehlt, wenn gar nichts da ist
			var missing := Lang.t("Dafür fehlen noch %s Token-Cache.") % Fmt.integer(cost)
			texts.append_array([hint + "\n" + missing, enough + "\n" + missing,
				Lang.t("%s für %s Token-Cache freischalten? Zum Bestätigen noch einmal drücken.") % [Sfx.track_title(track), Fmt.integer(cost)],
				Lang.t("%s gehört jetzt dir und läuft.") % Sfx.track_title(track)])
	return texts


## Der Hinweis unter dem Player ist so hoch wie der höchste Text, der dort stehen kann, damit die Tafel nicht springt, wenn
## die Maus von Stück zu Stück wandert (sonst wuchs das Label mit dem Text, und alles in der Mitte rückte mit). Passt die
## Tafel damit nicht ins Fenster, in der kleinen Schrift (DetailFit). Neu bei jedem Öffnen: Bedingungen und Preise ändern
## die Texte.
func _fit_vibes() -> void:
	if vibes_hint == null or not is_inside_tree():
		return
	DetailFit.fit(vibes_hint, _vibes_texts(), VIBES_HINT_WIDTH, vibes_panel, _fit_limit())


## Kaufknopf für das gesperrte Stück im Fokus (vibes_locked): golden, wenn der Token-Cache reicht, sonst grau und unter
## der Bedingung, wie viel fehlt; nach dem ersten Druck die Frage. Während ein Kauf zum Server unterwegs ist, kein Knopf.
func _offer_vibe() -> void:
	var id := Skills.vibe_key(vibes_locked)
	var cost := Skills.price(id, Profile.level(id))
	vibes_buy.visible = cost > 0 and vibes_bought != vibes_locked
	if vibes_bought == vibes_locked:
		vibes_hint.text = Lang.t("Wird gekauft …")
		return
	if cost <= 0:
		return
	var enough := Profile.balance() >= cost
	vibes_buy.add_theme_color_override("font_color", UiTheme.GOLD if enough else UiTheme.MUTED)
	if vibes_armed:
		vibes_buy.text = Lang.t("Ja, kaufen")
		vibes_hint.text = Lang.t("%s für %s Token-Cache freischalten? Zum Bestätigen noch einmal drücken.") \
			% [Sfx.track_title(vibes_locked), Fmt.integer(cost)]
		return
	vibes_buy.text = Lang.t("Für %s Token-Cache kaufen") % Fmt.integer(cost)
	if not enough:
		vibes_hint.text += "\n" + Lang.t("Dafür fehlen noch %s Token-Cache.") % Fmt.integer(cost - Profile.balance())


## Kaufknopf gedrückt: erst nachfragen, dann kaufen (Profile.buy). Offline ist das Stück gleich offen und läuft, im
## Browser, sobald der Server den Kauf bestätigt (_on_vibes_account).
func _buy_vibe() -> void:
	var track := vibes_locked
	var id := Skills.vibe_key(track)
	var cost := Skills.price(id, Profile.level(id))
	if track == "" or cost <= 0 or Unlocks.vibe_open(track):
		return
	if Profile.balance() < cost:
		Sfx.play("hurt", 1.4, -6.0)
		vibes_hint.text = Lang.t("Dafür reicht der Token-Cache noch nicht.") + "\n" \
			+ Lang.t("Dafür fehlen noch %s Token-Cache.") % Fmt.integer(cost - Profile.balance())
		vibes_hint.add_theme_color_override("font_color", UiTheme.RED)
		return
	if not vibes_armed:
		vibes_armed = true
		Sfx.play("select")
		_offer_vibe()
		return
	vibes_armed = false
	if Profile.main == null or not Profile.main.buy(id):
		Sfx.play("hurt", 1.4, -6.0)
		vibes_hint.text = Lang.t("Dafür reicht der Token-Cache noch nicht.")
		vibes_hint.add_theme_color_override("font_color", UiTheme.RED)
		return
	Sfx.play("levelup", 1.2)
	vibes_bought = track
	# Der Knopf verschwindet, der Fokus geht zurück aufs Stück
	var button: Button = vibes_tracks[track]
	if button.is_visible_in_tree():
		button.grab_focus()
	else:
		_describe_vibe(track)
	_on_vibes_account()


## Der Stand des Kontos hat sich geändert (Kauf bestätigt, Token-Cache vom Server): ein gekauftes Stück läuft, sobald
## es offen ist; sonst Knöpfe und Angebot neu.
func _on_vibes_account() -> void:
	if vibes_bought != "" and Unlocks.vibe_open(vibes_bought):
		var track := vibes_bought
		vibes_bought = ""
		Unlocks.mark_seen("vibe:" + track)
		Sfx.set_music_track(track)
		_fill_vibes()
		if vibes_panel.visible and (vibes_locked == "" or vibes_locked == track):
			vibes_locked = ""
			vibes_buy.visible = false
			vibes_hint.text = Lang.t("%s gehört jetzt dir und läuft.") % Sfx.track_title(track)
			vibes_hint.add_theme_color_override("font_color", UiTheme.GREEN)
		return
	if vibes_panel.visible:
		_fill_vibes()
		if vibes_locked != "":
			_describe_vibe(vibes_locked)


## Kauf abgelehnt oder Server nicht erreichbar: den Grund zeigen, das Stück bleibt zu.
func _on_vibes_failed(text: String) -> void:
	if vibes_bought == "":
		return
	vibes_bought = ""
	if vibes_panel.visible:
		_fill_vibes()
		vibes_hint.text = text
		vibes_hint.add_theme_color_override("font_color", UiTheme.RED)


## N, B oder Schultertaste, aber erst ein Stück ist offen: Der Knopf Vibes in den Einstellungen sagt zwei Sekunden lang, wo
## es mehr gibt (wie der Player in den Vibes und der Mini-Player in der Runde); im Hauptmenü, wo er bis zum 29.11.2026 stand,
## steht es so lange in der Zeile der Bestleistung.
func _on_skip_blocked() -> void:
	vibes_blocked += 1
	var mine := vibes_blocked
	vibes_button.text = Lang.t("Mehr Vibes mit Erfolgen")
	vibes_button.add_theme_color_override("font_color", UiTheme.MUTED)
	record_label.text = Lang.t("Mehr Vibes mit Erfolgen")
	get_tree().create_timer(VibesBox.BLOCKED_TIME).timeout.connect(func() -> void:
		if mine == vibes_blocked:
			vibes_button.text = Sfx.music_label()
			record_label.text = _record_text()
			_mark_vibes())


## Freigeschaltete hell, gesperrte dunkel, versteckte und gesperrte als Fragezeichen.
func _fill_achievements() -> void:
	# Der Stand der Firma; was über alle Firmen verdient ist (wie bei Steam), steht dahinter, wenn es mehr ist
	if Achievements.global_count() > Achievements.count():
		achievements_count.text = Lang.t("%d von %d · insgesamt %d") % [Achievements.count(), Achievements.shown().size(),
			Achievements.global_count()]
	else:
		achievements_count.text = Lang.t("%d von %d") % [Achievements.count(), Achievements.shown().size()]
	for cell in achievement_cells:
		var entry := Achievements.get_entry(cell.get_meta("id"))
		var done := Achievements.is_unlocked(entry["id"])
		var secret: bool = entry.get("hidden", false) and not done
		var picture: TextureRect = cell.get_meta("picture")
		picture.visible = not secret
		picture.modulate = Color.WHITE if done else Color(0.2, 0.22, 0.3)
		(cell.get_meta("mark") as Label).visible = secret


func _describe_achievement(id: String) -> void:
	var done := Achievements.is_unlocked(id)
	var secret: bool = Achievements.get_entry(id).get("hidden", false) and not done
	achievements_detail.text = _achievement_text(id)
	achievements_detail.add_theme_color_override("font_color", UiTheme.MUTED if secret else UiTheme.GOLD if done else UiTheme.INK)


## Der Text zu einem Erfolg (ändert nichts, damit _fit_achievements alle durchrechnen kann): Name, Beschreibung und
## Stand, was er freischaltet; bei einem versteckten nur das.
func _achievement_text(id: String) -> String:
	var entry := Achievements.get_entry(id)
	var done := Achievements.is_unlocked(id)
	if entry.get("hidden", false) and not done:
		return Lang.t("Versteckter Erfolg")
	var text := Lang.t(entry["name"]) + Lang.name_separator() + Lang.t(entry["text"])
	var progress := Achievements.progress(entry)
	if not done and not progress.is_empty():
		text += " (%s/%s)" % [Fmt.integer(progress[0]), Fmt.integer(progress[1])]
	# Was der Erfolg freischaltet (Figur oder Karte), damit man weiß, wofür es sich lohnt
	var opens := Unlocks.opened_by(id)
	if not opens.is_empty():
		text += " " + Lang.t("Schaltet frei: %s") % Lang.list_separator().join(PackedStringArray(opens))
	return text


## Der Text unter den Erfolgen ist so hoch wie der höchste, der dort stehen kann (auch der vom Öffnen), damit die Tafel nicht
## springt, wenn die Maus von Erfolg zu Erfolg wandert (sonst wuchs das Label mit dem Text, und alles in der Mitte rückte
## mit). Passt die Tafel damit nicht ins Fenster, in der kleinen Schrift (DetailFit). Neu bei jedem Öffnen: der Stand
## ändert die Texte (Fortschritt, was freigeschaltet ist).
func _fit_achievements() -> void:
	if achievements_detail == null or not is_inside_tree():
		return
	var texts: Array = [Lang.t("Erfolge gibt es für Figuren, Orte, Bosse, Waffen, Koop und mehr.")]
	for entry in Achievements.shown():
		texts.append(_achievement_text(entry["id"]))
	var width := (achievements_detail.get_parent() as Control).get_combined_minimum_size().x
	DetailFit.fit(achievements_detail, texts, width, achievements_panel, _fit_limit())


## Zwei Reihen Knöpfe: links und rechts bleibt man in der Reihe (am Ende geht es vorn weiter), hoch
## und runter wechselt man die Reihe. Sonst springt der Fokus zwischen den versetzten Reihen hin und her.
func _link_rows(top: Array, bottom: Array) -> void:
	for row in [top, bottom]:
		for k in row.size():
			var button: Control = row[k]
			button.focus_neighbor_right = button.get_path_to(row[(k + 1) % row.size()])
			button.focus_neighbor_left = button.get_path_to(row[(k - 1 + row.size()) % row.size()])
	for k in top.size():
		var button: Control = top[k]
		button.focus_neighbor_bottom = button.get_path_to(bottom[mini(k, bottom.size() - 1)])
		button.focus_neighbor_top = button.get_path_to(button)
	for k in bottom.size():
		var button: Control = bottom[k]
		button.focus_neighbor_top = button.get_path_to(top[mini(k, top.size() - 1)])
		button.focus_neighbor_bottom = button.get_path_to(button)


## Weiterbildung: Fähigkeiten für alle Figuren mit Token-Cache kaufen, im zweiten Teil (Beschaffung) Waffen; unten
## der Charakter-Code, mit dem man seinen Stand auf einem anderen Gerät lädt.
func _build_skills() -> void:
	skills_panel = PanelContainer.new()
	_centered(skills_panel)


## Inhalt des Upskillings erst beim ersten Öffnen (_show), wie bei den Erfolgen.
func _build_skills_content() -> void:
	skills_built = true
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	skills_panel.add_child(list)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	list.add_child(head)
	head.add_child(UiTheme.label(Lang.t("Upskilling"), 26, UiTheme.GOLD, true, 6))
	# Zwei Teile zum Umschalten, nebeneinander in der Kopfzeile (zwei Raster untereinander passen nicht in 320 Pixel)
	skills_tab = _part_tab(Lang.t("Fähigkeiten"), "faehigkeiten")
	head.add_child(skills_tab)
	weapons_tab = _part_tab(Lang.t("Beschaffung"), "beschaffung")
	head.add_child(weapons_tab)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 6)
	money.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skills_balance = UiTheme.label("", 13, UiTheme.GOLD, true)
	money.add_child(skills_balance)
	var coin := UiTheme.icon_rect("cache", 16)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money.add_child(coin)
	head.add_child(UiTheme.on_title_line(money))
	skills_grid = _card_grid()
	list.add_child(skills_grid)
	# Die Fähigkeiten, dahinter der Turbo (nicht zu kaufen: mit Schloss bis zum ersten Feierabend, danach frei)
	for skill in Skills.LIST + Skills.SPECIALS:
		var card := _skill_card(skill)
		skills_grid.add_child(card)
		skill_cards.append(card)
	# Beschaffung: erst die offenen Waffen, dann die anderen in der Reihenfolge, in der sie meist frei werden
	weapons_grid = _card_grid()
	weapons_grid.visible = false
	list.add_child(weapons_grid)
	for weapon in Skills.OPEN_WEAPONS + Skills.WEAPONS.map(func(entry: Dictionary) -> String: return entry["weapon"]):
		var card := _weapon_card(weapon)
		weapons_grid.add_child(card)
		weapon_cards.append(card)
	_squeeze_weapons()
	# Hoch aus der ersten Reihe geht es zum eigenen Reiter (sonst landet man je nach Spalte auf dem anderen)
	for k in mini(4, skill_cards.size()):
		skill_cards[k].focus_neighbor_top = skill_cards[k].get_path_to(skills_tab)
	for k in mini(weapons_grid.columns, weapon_cards.size()):
		weapon_cards[k].focus_neighbor_top = weapon_cards[k].get_path_to(weapons_tab)
	skills_detail = UiTheme.label("", 13, UiTheme.MUTED)
	# Bricht um und hat feste Höhe: Waffen haben lange Texte und Bedingungen (die Breite gibt das Raster vor). Den Platz
	# gibt der höchste Text (_fit_skills), damit die Tafel nicht springt, wenn die Maus von Karte zu Karte wandert
	DetailFit.make_fixed(skills_detail)
	list.add_child(skills_detail)
	# Darunter eine Zeile: links Kaufen für die ausgewählte Karte (gleich unter ihrer Beschreibung), daneben der Grund, wenn es
	# nicht geht; rechts der Schalter, mit oder ohne die gekauften Fähigkeiten spielen (für den Erfolg Autodidakt, als
	# Herausforderung). So wird die Tafel nicht höher (in 320 Pixeln ist kein Platz für eine eigene Zeile), und Kaufen steht
	# auch dort ganz im Bild, wo die Tafel (616 breit) an den Rändern übersteht.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	list.add_child(actions)
	buy_button = UiTheme.button(Lang.t("Kaufen"))
	# So breit wie mit dem höchsten Preis: Der Knopf springt nicht, wenn man eine andere Karte wählt
	buy_button.custom_minimum_size.x = _buy_width()
	buy_button.pressed.connect(_buy_chosen)
	buy_button.focus_entered.connect(_describe_chosen)
	actions.add_child(buy_button)
	# Füllt den Platz bis zum Schalter, auch ohne Auswahl (dann leer): Der Schalter bleibt rechts stehen
	buy_note = UiTheme.label("", 13, UiTheme.MUTED)
	buy_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy_note.clip_text = true
	buy_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	actions.add_child(buy_note)
	training_toggle = UiTheme.button("")
	training_toggle.pressed.connect(_toggle_training)
	training_toggle.focus_entered.connect(func() -> void: _skills_message(_training_text(), UiTheme.MUTED))
	actions.add_child(training_toggle)
	_label_training()
	chosen_style = UiTheme.box(Color("#2c3558"), UiTheme.CYAN, 2, 6)
	_mark_buy()
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	list.add_child(bottom)
	skills_code = UiTheme.label("", 13, UiTheme.CYAN, true)
	skills_code.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(skills_code)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(gap)
	code_edit = UiTheme.line_edit()
	KeyboardLift.watch(code_edit)
	code_edit.placeholder_text = Lang.t("Anderer Code")
	code_edit.max_length = 12
	code_edit.custom_minimum_size = Vector2(100, 0)
	code_edit.text_submitted.connect(func(_text: String) -> void: _load_code())
	bottom.add_child(code_edit)
	var load_button := UiTheme.button(Lang.t("Laden"))
	load_button.pressed.connect(_load_code)
	bottom.add_child(load_button)
	# Mit Gamepad die Bildschirmtastatur (nur Großbuchstaben, wie die Codes), danach auf Laden
	PadKeyboard.watch(code_edit, load_button, true)
	# Charakter-Codes gibt es nur im Browser; auf dem Desktop bleibt der Stand auf dem Gerät (unter
	# Steam in der Steam Cloud)
	code_edit.visible = Profile.online()
	load_button.visible = Profile.online()
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(func() -> void: _show(menu))
	bottom.add_child(back)
	if Profile.main != null:
		Profile.main.changed.connect(_on_skills_account)
		Profile.main.failed.connect(_on_profile_failed)
	if root != null:
		root.resized.connect(_fit_skills)
	_fill_skills()


## So viele Reihen Waffenkarten (36 Pixel hoch, 4 Abstand) passen in 640 × 360; darüber flacher (_squeeze_weapons)
const WEAPON_ROWS := 5
const SQUEEZED_HEIGHT := 32
## Mehr als sechs Reihen zu vier (seit Yusuf, Jannik und Malte, 25 Karten): fünf Spalten zu je NARROW_WIDTH Pixeln, so breit
## wie vier normale mit ihren Abständen (lange Namen enden dann mit „…“, ganz stehen sie in der Zeile darunter)
const NARROW_COLUMNS := 5
const NARROW_WIDTH := 116


## Raster mit vier Spalten für die Karten der Fähigkeiten und der Waffen.
func _card_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	return grid


## Die Beschaffung bleibt so hoch wie mit fünf Reihen Karten (in 640 × 360 ist kein Platz für mehr): Mit Bens Saugroboter
## (05.12.2026) kam die 21. Karte und damit eine sechste Reihe; die Karten werden dann flacher (SQUEEZED_HEIGHT) und
## rücken enger zusammen. Für eine siebte Reihe reicht das nicht mehr: dann eine Spalte mehr (NARROW_COLUMNS, schmalere
## Karten), und erst wenn auch das über fünf Reihen geht, wieder flacher.
func _squeeze_weapons() -> void:
	var rows := ceili(weapon_cards.size() / float(weapons_grid.columns))
	if rows > WEAPON_ROWS + 1:
		weapons_grid.columns = NARROW_COLUMNS
		for card: Button in weapon_cards:
			card.custom_minimum_size.x = NARROW_WIDTH
		rows = ceili(weapon_cards.size() / float(weapons_grid.columns))
	if rows <= WEAPON_ROWS:
		return
	# Sechs Reihen mit 1 Pixel Abstand sind 197 statt 196. Die beiden Zeilen (Name, Stand und Preis) rücken so weit
	# zusammen, dass sie mit Rand in die Karte passen (28 Pixel, test_card_texts_inside), aus ihren echten Höhen gerechnet.
	# Damit Unterlängen des Namens den Stand nicht berühren, stehen die Zeilen 12 Pixel auseinander: Im Lateinischen
	# (17 + 17) rückt dafür der Name in seinem Feld einen Pixel nach oben (16 hoch, Abstand −5), im Chinesischen und
	# Japanischen (16 + 16) reicht −4. Bis 09.12.2026 fest −6: Im Lateinischen lagen Unterlängen auf dem Stand, im
	# Chinesischen und Japanischen ganze Zeichen übereinander (tools/textcheck.gd).
	weapons_grid.add_theme_constant_override("v_separation", 1)
	var tight: Font = null
	for card: Button in weapon_cards:
		card.custom_minimum_size.y = SQUEEZED_HEIGHT
		var name_label: Label = card.get_meta("name")
		var face := name_label.get_theme_font("font")
		# Nur im Lateinischen: Bei CJK ist face die gemeinsame Variation aus Art, deren base_font im Web erst nach dem
		# Nachladen der japanischen Schrift wechselt; eine Kopie bliebe bei der Ersatzschrift. Dort reicht −4 ohnehin.
		if face is FontVariation and not Lang.cjk():
			if tight == null:
				tight = face.duplicate()
				(tight as FontVariation).spacing_top -= 1
			name_label.add_theme_font_override("font", tight)
		# Bis zum Nachladen steht sie auf Pixel Operator ohne Ersatzschrift mit niedrigeren Zeilen (13 statt 16 Pixel, also
		# Abstand 0 statt −4). Kommt die Schrift, rechnet _squeeze_lines neu (aufgeschoben, damit die Labels ihre neue Höhe
		# schon kennen); sonst stießen Name und Stand an den Rahmen, bis der Titel neu gebaut wird (Review zu #52).
		elif face is FontVariation and not face.changed.is_connected(_squeeze_lines):
			face.changed.connect(_squeeze_lines, CONNECT_DEFERRED)
	_squeeze_lines()


## Abstand der Zeilen in den flachen Karten der Beschaffung aus den echten Höhen von Name und Stand (_squeeze_weapons).
func _squeeze_lines() -> void:
	for card: Button in weapon_cards:
		var column: VBoxContainer = (card.get_meta("name") as Label).get_parent()
		var lines := 0.0
		for line: Control in column.get_children():
			lines += line.get_combined_minimum_size().y
		column.add_theme_constant_override("separation", mini(0, int(SQUEEZED_HEIGHT - 4.0 - lines)))


## Reiter für einen Teil der Weiterbildung; umgeschaltet wird mit Klick, Tippen, Enter oder A (nicht schon beim
## Anwählen, sonst springt das Raster, wenn man nur nach oben will).
func _part_tab(text: String, part: String) -> Button:
	var tab := UiTheme.button(text)
	tab.custom_minimum_size = Vector2(0, 22)
	tab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tab.pressed.connect(func() -> void:
		Sfx.play("select")
		_show_part(part))
	return tab


## Einen Teil der Weiterbildung zeigen: Fähigkeiten oder Beschaffung (Waffen), darunter eine Zeile, worum es geht.
func _show_part(part: String) -> void:
	_clear_choice()
	skills_part = part
	skills_grid.visible = part != "beschaffung"
	weapons_grid.visible = part == "beschaffung"
	# Jeder Teil hat die Höhe seines höchsten Texts (_fit_skills)
	skills_detail.custom_minimum_size.y = float(skills_reserve.get(part, 0.0))
	skills_detail.set_meta("gekuerzt", skills_cut.get(part, false))
	_mark_tabs()
	_skills_message(_part_text(part), UiTheme.MUTED)


## Worum es in dem Teil geht (steht beim Öffnen und Umschalten unter den Karten)
func _part_text(part: String) -> String:
	if part == "beschaffung":
		return Lang.t("Neue Waffen für alle Figuren: Bedingung schaffen, dann beschaffen. Danach bietet der Aufstieg sie an.")
	return Lang.t("Gilt für alle Figuren. Token-Cache gibt es in jeder Runde.")


## Der gewählte Teil in Gold; die Beschaffung grün, solange man dort eine Waffe kaufen kann.
func _mark_tabs() -> void:
	var weapons := skills_part == "beschaffung"
	skills_tab.add_theme_color_override("font_color", UiTheme.INK if weapons else UiTheme.GOLD)
	var buyable := Skills.WEAPONS.any(func(entry: Dictionary) -> bool:
		var cost := Skills.price(entry["id"], Profile.level(entry["id"]))
		return cost > 0 and cost <= Profile.balance() and Unlocks.weapon_ready(entry["weapon"]))
	weapons_tab.add_theme_color_override("font_color", UiTheme.GOLD if weapons else (UiTheme.GREEN if buyable else UiTheme.INK))


## Karte einer Waffe in der Beschaffung: Bildzeichen (gesperrt dunkel mit Schloss), Name, Stand (Startset,
## beschafft, Neu!, verfügbar, gesperrt) und Preis.
func _weapon_card(weapon: String) -> Button:
	var card := UiTheme.button("")
	card.custom_minimum_size = Vector2(146, 36)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 5.0
	row.offset_right = -5.0
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(16, 16)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var icon := UiTheme.icon_rect(weapon, 16)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.add_child(icon)
	var lock := UiTheme.icon_rect("schloss", 16)
	lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.add_child(lock)
	var column := _card_column()
	row.add_child(column)
	var name := _card_label(Lang.t(Items.WEAPONS[weapon]["name"]), UiTheme.INK, true)
	column.add_child(name)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	# Der Stand nimmt den Platz bis zum Preis und endet mit „…“, wenn er nicht passt; der Preis steht immer ganz da
	var status := _card_label("", UiTheme.MUTED, true)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(status)
	var price := _card_label("", UiTheme.GOLD, false)
	line.add_child(price)
	card.set_meta("weapon", weapon)
	card.set_meta("icon", icon)
	card.set_meta("lock", lock)
	card.set_meta("name", name)
	card.set_meta("status", status)
	card.set_meta("price", price)
	_watch_card(card)
	card.focus_entered.connect(_describe_weapon.bind(weapon))
	card.mouse_entered.connect(_describe_weapon.bind(weapon))
	return card


## Stand jeder Waffe in der Beschaffung: von Anfang an im Pool, beschafft, Bedingung erfüllt (Neu!, solange nicht
## angesehen) oder gesperrt; der Preis in Gold, wenn der Token-Cache reicht.
func _fill_weapons() -> void:
	for card in weapon_cards:
		var weapon: String = card.get_meta("weapon")
		var key := Skills.weapon_key(weapon)
		var cost := Skills.price(key, Profile.level(key))
		var ready := Unlocks.weapon_ready(weapon)
		var status: Label = card.get_meta("status")
		var price: Label = card.get_meta("price")
		(card.get_meta("icon") as Control).modulate = Color.WHITE if ready else Color(0.2, 0.22, 0.3)
		(card.get_meta("lock") as Control).visible = not ready
		(card.get_meta("name") as Label).add_theme_color_override("font_color", UiTheme.INK if ready else UiTheme.MUTED)
		# Geheime Waffe (Die Grafikkarte): bis zum ersten Sieg über den CEO in Leather Jacket nur „???“
		var hidden := weapon in Items.SECRET and not ready
		(card.get_meta("name") as Label).text = "???" if hidden else Lang.t(Items.WEAPONS[weapon]["name"])
		(card.get_meta("icon") as Control).visible = not hidden
		var status_color := UiTheme.MUTED
		var price_color := UiTheme.GREEN
		# Im Pool: ein grüner Haken statt „im Pool“ (seit 30.11.2026; spanisch passten „Kit inicial“ und „en el pool“ nicht
		# zusammen in die Karte, der Stand endete mit „…“). Was er heißt, sagt die Beschreibung darunter.
		if weapon in Skills.OPEN_WEAPONS:
			status.text = Lang.t("Startset")
			price.text = Lang.check_mark()
		elif Profile.has_weapon(weapon):
			status.text = Lang.t("beschafft")
			price.text = Lang.check_mark()
		elif ready:
			var fresh := Unlocks.is_new("waffe:" + weapon)
			status.text = Lang.t("Neu!") if fresh else Lang.t("verfügbar")
			status_color = UiTheme.GOLD if fresh else UiTheme.CYAN
			price.text = Fmt.integer(cost)
			price_color = UiTheme.GOLD if cost <= Profile.balance() else UiTheme.MUTED
		else:
			status.text = Lang.t("gesperrt")
			price.text = "???" if hidden else Fmt.integer(cost)
			price_color = UiTheme.MUTED
		status.add_theme_color_override("font_color", status_color)
		price.add_theme_color_override("font_color", price_color)


## Unten die Einzelheiten zur Waffe im Fokus: was sie tut und wie man sie bekommt (Bedingung samt Stand, Preis).
func _describe_weapon(weapon: String) -> void:
	if Unlocks.weapon_ready(weapon) and not weapon in Skills.OPEN_WEAPONS and not Profile.has_weapon(weapon):
		# Angesehen: „Neu!“ verschwindet beim nächsten Öffnen
		Unlocks.mark_seen("waffe:" + weapon)
	_skills_message(_weapon_text(weapon), UiTheme.INK)


## Der Text dazu (ändert nichts, damit _fit_skills alle Waffen durchrechnen kann)
func _weapon_text(weapon: String) -> String:
	var info: Dictionary = Items.WEAPONS[weapon]
	if weapon in Items.SECRET and not Unlocks.weapon_ready(weapon):
		return "???" + Lang.name_separator() + Lang.t("Eine geheime Waffe. Wer den geheimen Boss besiegt, findet sie vielleicht.")
	var what := Lang.t(info["name"]) + Lang.name_separator() + Lang.t(info["text"])
	var key := Skills.weapon_key(weapon)
	var cost := Skills.price(key, Profile.level(key))
	if weapon in Skills.OPEN_WEAPONS:
		return what + " " + Lang.t("Von Anfang an im Pool.")
	if Profile.has_weapon(weapon):
		return what + " " + Lang.t("Beschafft: im Pool aller Figuren.")
	if Unlocks.weapon_ready(weapon):
		return what + " " + Lang.t("Zu beschaffen für %s Token-Cache.") % Fmt.integer(cost)
	return Unlocks.weapon_hint(weapon) + " " + Lang.t("Preis danach: %s Token-Cache.") % Fmt.integer(cost)


## Name der Waffe in den Meldungen (die geheime bleibt „???“, bis man sie gefunden hat)
func _weapon_name(weapon: String) -> String:
	return Lang.t(Items.WEAPONS[weapon]["name"]) if Unlocks.weapon_ready(weapon) or not weapon in Items.SECRET else "???"


## Antwort auf den Kauf einer Waffe
func _bought_weapon_text(weapon: String) -> String:
	var text := Lang.t("%s beschafft: ab jetzt im Pool aller Figuren.") if Profile.training_on() \
		else Lang.t("%s beschafft: im Pool, sobald Upskilling wieder an ist.")
	return text % _weapon_name(weapon)


## Waffe beschaffen: nur mit erfüllter Bedingung und genug Token-Cache; danach bietet der Aufstieg sie jeder Figur an.
func _buy_weapon(weapon: String) -> void:
	if Profile.has_weapon(weapon):
		_skills_message(Lang.t("%s ist schon im Pool.") % _weapon_name(weapon), UiTheme.MUTED)
		return
	if not Unlocks.weapon_ready(weapon):
		Sfx.play("hurt", 1.3)
		_describe_weapon(weapon)
		return
	_buy_card(Skills.weapon_key(weapon))


## Der gemeinsame Rest beim Kaufen einer Fähigkeit oder Waffe (Kennung wie bei Profile.buy): buchen und melden. Offline und
## im Testkonto steht die neue Stufe gleich da. Im Browser liefert Profile.buy sofort true, aber erst der Server rechnet den
## Kauf: Bis er antwortet, steht „Wird gekauft …“ da, Ton und grüne Meldung kommen mit seiner Antwort (_on_skills_account), und
## es kauft keine Karte dazwischen (zwei schnelle Klicks reihten sonst zwei Käufe ein; Befund von Codex).
func _buy_card(id: String) -> void:
	if _buying():
		_skills_message(Lang.t("Wird gekauft …"), UiTheme.MUTED)
		return
	var before := Profile.level(id)
	if Profile.main == null or not Profile.main.buy(id):
		Sfx.play("hurt", 1.4, -6.0)
		_skills_message(Lang.t("Dafür reicht der Token-Cache noch nicht."), UiTheme.RED)
		return
	if Profile.level(id) > before:
		Sfx.play("levelup", 1.2)
		# Erst die Karten neu, dann die Meldung: _fit_skills gibt der Karte den Fokus zurück, und sie setzt dabei ihren eigenen
		# Text (_describe_skill), der die Meldung sonst überschriebe
		_fill_skills()
		_skills_message(_bought_text(id), UiTheme.GREEN)
		return
	# Gleich gescheitert (Server nicht erreichbar): Profile hat die Absage schon rot gemeldet und nichts wartet mehr, also
	# bleibt ihre Meldung stehen statt „Wird gekauft …“ (Befund von Codex)
	if not Profile.main.buying():
		return
	skills_buying = id
	skills_before = before
	skills_slot = Settings.slot()
	_skills_message(Lang.t("Wird gekauft …"), UiTheme.MUTED)
	_mark_buy()


## Wie _buying, aber ohne den Kauf zu beenden: Für die Anzeige (Kaufen, Beschreibung). Sie läuft auch in _fill_skills, vor
## _on_skills_account; räumte sie den Kauf dort schon ab, käme dessen Bestätigung nie an.
func _waiting() -> bool:
	return skills_buying != "" and Profile.main != null and Profile.main.buying() and Settings.slot() == skills_slot


## Wartet das Upskilling noch auf die Antwort des Servers zu einem Kauf? Läuft beim Konto keiner mehr (Netz weg) oder ist
## inzwischen eine andere Firma aktiv, ist der Kauf vorbei, auch ohne dass eine Antwort kam.
func _buying() -> bool:
	if skills_buying != "" and (Profile.main == null or not Profile.main.buying() or Settings.slot() != skills_slot):
		skills_buying = ""
	return skills_buying != ""


## Der Stand des Kontos hat sich geändert (Kauf bestätigt, Token-Cache vom Server): Karten neu. Ist der Kauf, der noch
## aussteht, beim Server durch (keine Kaufanfrage mehr offen, dieselbe Firma) und die Stufe gestiegen, kommen jetzt Ton und
## Meldung. Eine höhere Stufe allein zählt nicht: Nach einem Wechsel der Firma oder mit einer älteren Ladeantwort, während
## der Kauf noch aufgereiht ist, gab es sonst Ton und Kaufmeldung ohne bestätigten Kauf (Befund von Codex).
func _on_skills_account() -> void:
	_fill_skills()
	if skills_buying == "":
		return
	var id := skills_buying
	if _buying():
		# Etwas anderes hat sich geändert (etwa der Token-Cache einer Runde): Der Kauf wartet weiter, und die Karte hat beim
		# Neufüllen ihren Text über die Meldung gesetzt
		_skills_message(Lang.t("Wird gekauft …"), UiTheme.MUTED)
	elif Profile.level(id) > skills_before and Settings.slot() == skills_slot:
		Sfx.play("levelup", 1.2)
		_skills_message(_bought_text(id), UiTheme.GREEN)


func _toggle_training() -> void:
	Settings.write("weiterbildung", not Profile.training_on())
	Sfx.play("select")
	_label_training()


## Was der Schalter für die Runde bewirkt (steht unter den Karten, wenn er im Fokus ist)
func _training_text() -> String:
	return Lang.t("Aus: ohne Gekauftes, auch ohne Waffen (Turbo bleibt). Für den Erfolg Autodidakt und als Herausforderung.")


func _label_training() -> void:
	training_toggle.text = Lang.t("In der Runde: mit Upskilling") if Profile.training_on() else Lang.t("In der Runde: ohne Upskilling")
	training_toggle.add_theme_color_override("font_color", UiTheme.GREEN if Profile.training_on() else UiTheme.GOLD)


## Karte einer Fähigkeit: Bildzeichen, Name, Kästchen für die Stufen, Preis der nächsten Stufe. Sonderfähigkeiten (der
## Turbo, seit 0.33 nicht mehr zu kaufen) statt Kästchen und Preis wie die Waffen der Beschaffung ein Schloss überm Bild
## und ihren Stand (gesperrt, frei; _fill_special).
func _skill_card(skill: Dictionary) -> Button:
	var card := UiTheme.button("")
	card.custom_minimum_size = Vector2(146, 36)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 5.0
	row.offset_right = -5.0
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var picture := Control.new()
	picture.custom_minimum_size = Vector2(16, 16)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	var icon := UiTheme.icon_rect(str(skill["icon"]), 16)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.add_child(icon)
	var column := _card_column()
	row.add_child(column)
	var name := _card_label(Lang.t(skill["name"]), UiTheme.INK, true)
	column.add_child(name)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(7 * int(skill["max"]), 8)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(_draw_pips.bind(pips, skill))
	line.add_child(pips)
	if Skills.is_special(skill["id"]):
		pips.visible = false
		var lock := UiTheme.icon_rect("schloss", 16)
		lock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		picture.add_child(lock)
		var status := _card_label("", UiTheme.MUTED, true)
		status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(status)
		card.set_meta("icon", icon)
		card.set_meta("lock", lock)
		card.set_meta("status", status)
	else:
		var fill := Control.new()
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(fill)
	var price := _card_label("", UiTheme.GOLD, false)
	line.add_child(price)
	card.set_meta("id", skill["id"])
	card.set_meta("name", name)
	card.set_meta("pips", pips)
	card.set_meta("price", price)
	_watch_card(card)
	card.focus_entered.connect(_describe_skill.bind(skill["id"]))
	card.mouse_entered.connect(_describe_skill.bind(skill["id"]))
	return card


## Spalte mit Name und Stand in einer Karte des Upskillings: zwei Zeilen in der engen Schrift der Aufstiegskarten
## (OptionCard.font, 17 statt 22 Pixel je Zeile), mittig in der 36 hohen Karte. Bis zum 30.11.2026 standen sie in der
## gewöhnlichen Schrift (zusammen 42 Pixel): Preis, Kästchen und Stand saßen auf dem unteren Rand und wurden abgeschnitten
## (Rückmeldung von chrizz zu den Fotos: „zahlen verzogen“).
func _card_column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", -2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return column


## Text in einer Karte des Upskillings in der engen Schrift; trim: endet mit „…“, wenn er nicht passt (116 Pixel Platz,
## „Galleta de la suerte“ hat 123; der ganze Name steht in der Beschreibung darunter).
func _card_label(text: String, color: Color, trim: bool) -> Label:
	var label := UiTheme.label(text, 13, color)
	label.add_theme_font_override("font", OptionCard.font("regular"))
	label.add_theme_font_size_override("font_size", OptionCard.font_size("regular"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if trim:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


func _draw_pips(pips: Control, skill: Dictionary) -> void:
	var have := Profile.level(skill["id"])
	for k in int(skill["max"]):
		pips.draw_rect(Rect2(k * 7, 1, 5, 5), UiTheme.GOLD if k < have else Color("#3a4260"))


## Kontostand, Code, Preise und Stufen neu zeigen (auch wenn der Server antwortet).
func _fill_skills() -> void:
	if not skills_built:
		return
	skills_balance.text = (Lang.t("%s Token-Cache (Testkonto)") if Unlocks.all_open() and not Presse.aktiv()
		else Lang.t("%s Token-Cache")) \
		% Fmt.integer(Profile.balance())
	if Profile.online():
		skills_code.text = Lang.t("Charakter-Code: %s") % (Profile.pretty() if Profile.code != "" else Lang.t("noch keiner"))
	else:
		# Den Spielstand des Presse-Modus nimmt Steam Cloud nicht mit
		skills_code.text = Lang.t("Stand in der Steam Cloud") if SteamBridge.running and not Presse.aktiv() \
			else Lang.t("Stand auf diesem Gerät")
	for card in skill_cards:
		var id: String = card.get_meta("id")
		if card.has_meta("lock"):
			_fill_special(card)
			continue
		var cost := Skills.price(id, Profile.level(id))
		var price: Label = card.get_meta("price")
		price.text = Fmt.integer(cost) if cost > 0 else Lang.t("voll")
		var color := UiTheme.GREEN if cost == 0 else (UiTheme.GOLD if cost <= Profile.balance() else UiTheme.MUTED)
		price.add_theme_color_override("font_color", color)
		(card.get_meta("pips") as Control).queue_redraw()
	_fill_weapons()
	_mark_tabs()
	_fit_skills()
	_mark_buy()


## Der Turbo auf seiner Karte (nicht zu kaufen, kein Preis): vor dem ersten Feierabend dunkel mit Schloss und
## „gesperrt“, danach „frei“ in Grün (Unlocks.turbo_open; auch, wer ihn bis 0.32 gekauft hat, und mit „Alles
## entsperren“).
func _fill_special(card: Button) -> void:
	var open := Unlocks.turbo_open()
	(card.get_meta("icon") as Control).modulate = Color.WHITE if open else Color(0.2, 0.22, 0.3)
	(card.get_meta("lock") as Control).visible = not open
	(card.get_meta("name") as Label).add_theme_color_override("font_color", UiTheme.INK if open else UiTheme.MUTED)
	var status: Label = card.get_meta("status")
	status.text = Lang.t("frei") if open else Lang.t("gesperrt")
	status.add_theme_color_override("font_color", UiTheme.GREEN if open else UiTheme.MUTED)
	(card.get_meta("price") as Label).text = ""


func _describe_skill(id: String) -> void:
	_skills_message(_skill_text(id), UiTheme.INK)


## Der Text dazu (ändert nichts, damit _fit_skills alle Fähigkeiten durchrechnen kann): bei einer Fähigkeit Name und was
## jede Stufe bringt, Stufe jetzt und höchste, Preis der nächsten; beim Turbo, was er tut und ob er frei ist oder ab wann.
func _skill_text(id: String) -> String:
	var skill := Skills.get_skill(id)
	var have := Profile.level(id)
	var cost := Skills.price(id, have)
	if Skills.is_special(id):
		var what := Lang.t(skill["name"]) + Lang.name_separator() + Lang.t(skill["text"])
		if Unlocks.turbo_open():
			return what + " " + Lang.t("Frei; auch mit %s oder aus der Pause.") % Controls.prompt("turbo")
		return what + " " + Lang.t("Frei nach dem ersten Feierabend.")
	var parts := PackedStringArray([Lang.t(skill["name"]) + Lang.name_separator() + Lang.t(skill["text"]),
		Lang.t("Stufe %d von %d") % [have, int(skill["max"])]])
	parts.append(Lang.t("nächste Stufe: %s Token-Cache") % Fmt.integer(cost) if cost > 0 else Lang.t("ganz ausgebaut"))
	return " · ".join(parts)


## „… ist schon ganz ausgebaut.“ (nichts mehr zu kaufen)
func _done_skill_text(id: String) -> String:
	return Lang.t("%s ist schon ganz ausgebaut.") % Lang.t(Skills.get_skill(id)["name"])


## Antwort auf den Kauf einer Fähigkeit
func _bought_skill_text(id: String) -> String:
	return Lang.t("%s: eine Stufe weiter!") % Lang.t(Skills.get_skill(id)["name"])


## Antwort auf den Kauf einer Fähigkeit oder Waffe nach ihrer Kennung (Skills.weapon_key bei Waffen)
func _bought_text(id: String) -> String:
	var weapon := Skills.weapon_of(id)
	return _bought_weapon_text(weapon) if weapon != "" else _bought_skill_text(id)


func _buy_skill(id: String) -> void:
	# Der Turbo ist nicht zu kaufen (seit 0.33): gesperrt klingt es wie bei einer gesperrten Waffe, der Text sagt ab wann
	if Skills.is_special(id):
		if not Unlocks.turbo_open():
			Sfx.play("hurt", 1.3)
		_describe_skill(id)
		return
	if Skills.price(id, Profile.level(id)) <= 0:
		_skills_message(_done_skill_text(id), UiTheme.MUTED)
		return
	_buy_card(id)


## Eine Karte des Upskillings hört auf Drücken (wählt sie aus) und merkt sich, ob mit Maus oder Finger gedrückt wurde: Das
## Signal gui_input kommt vor dem Drücken an.
func _watch_card(card: Button) -> void:
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton or event is InputEventScreenTouch:
			skills_pointer = true
		elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction:
			skills_pointer = false)
	card.pressed.connect(func() -> void: _select_card(card))
	# Verlässt die Maus eine Karte, steht wieder die ausgewählte da (auf dem Weg zu Kaufen über andere Karten hinweg)
	card.mouse_exited.connect(_describe_chosen)


## Karte auswählen (Klick, Tippen, Enter oder A): hervorgehoben mit türkisem Rahmen, unten ihre Beschreibung und „Kaufen
## (Preis)“. Mit Tastatur oder Gamepad springt der Fokus gleich auf Kaufen, ein zweites Enter oder A kauft (Esc oder B
## führt zurück zur Karte); mit Maus oder Finger bleibt er, gekauft wird mit dem Knopf. Kauft nie selbst.
func _select_card(card: Button) -> void:
	if skills_chosen != null and is_instance_valid(skills_chosen):
		_paint_chosen(skills_chosen, false)
	skills_chosen = card
	_paint_chosen(card, true)
	Sfx.play("select")
	_describe_chosen()
	_mark_buy()
	buy_button.focus_neighbor_top = buy_button.get_path_to(card)
	if not skills_pointer and buy_button.is_visible_in_tree():
		buy_button.grab_focus()


## Keine Karte ausgewählt (beim Öffnen und Umschalten der Teile): Kaufen verschwindet.
func _clear_choice() -> void:
	if skills_chosen != null and is_instance_valid(skills_chosen):
		_paint_chosen(skills_chosen, false)
	skills_chosen = null
	_mark_buy()


func _paint_chosen(card: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		if on:
			card.add_theme_stylebox_override(state, chosen_style)
		else:
			card.remove_theme_stylebox_override(state)


## Kennung der ausgewählten Karte wie bei Profile.buy (Skills.weapon_key bei Waffen), leer ohne Auswahl.
func _chosen_id() -> String:
	if skills_chosen == null or not is_instance_valid(skills_chosen):
		return ""
	if skills_chosen.has_meta("weapon"):
		return Skills.weapon_key(str(skills_chosen.get_meta("weapon")))
	return str(skills_chosen.get_meta("id"))


## Beschreibung der ausgewählten Karte; ohne Auswahl und während ein Kauf auf den Server wartet bleibt stehen, was dasteht.
func _describe_chosen() -> void:
	if skills_chosen == null or not is_instance_valid(skills_chosen) or _waiting():
		return
	if skills_chosen.has_meta("weapon"):
		_describe_weapon(str(skills_chosen.get_meta("weapon")))
	else:
		_describe_skill(str(skills_chosen.get_meta("id")))


## Warum Kaufen für die ausgewählte Karte nicht geht, leer, wenn es geht: Kauf wartet auf den Server, schon im Pool oder
## Startset, Waffe noch nicht freigespielt, Turbo (frei, nicht zu kaufen), ganz ausgebaut, zu wenig Token-Cache.
func _buy_reason() -> String:
	if skills_chosen == null or not is_instance_valid(skills_chosen):
		return ""
	if _waiting():
		return Lang.t("Wird gekauft …")
	var id := _chosen_id()
	if skills_chosen.has_meta("weapon"):
		var weapon := str(skills_chosen.get_meta("weapon"))
		if weapon in Skills.OPEN_WEAPONS or Profile.has_weapon(weapon):
			return Lang.t("Schon im Pool.")
		if not Unlocks.weapon_ready(weapon):
			return Lang.t("Erst die Bedingung schaffen.")
	elif Skills.is_special(id):
		return Lang.t("Frei, nichts zu kaufen.") if Unlocks.turbo_open() else Lang.t("Frei nach dem ersten Feierabend.")
	var cost := Skills.price(id, Profile.level(id))
	if cost <= 0:
		return Lang.t("Schon ganz ausgebaut.")
	if cost > Profile.balance():
		return Lang.t("Dafür fehlen noch %s Token-Cache.") % Fmt.integer(cost - Profile.balance())
	return ""


## Kaufen für die ausgewählte Karte: mit Preis, aus mit dem Grund daneben, wenn es nicht geht; ohne Auswahl nicht zu sehen.
func _mark_buy() -> void:
	if buy_button == null:
		return
	var id := _chosen_id()
	buy_button.visible = id != ""
	if id == "":
		buy_note.text = ""
		return
	var cost := Skills.price(id, Profile.level(id))
	buy_button.text = Lang.t("Kaufen (%s)") % Fmt.integer(cost) if cost > 0 else Lang.t("Kaufen")
	var reason := _buy_reason()
	buy_button.disabled = reason != ""
	buy_note.text = reason


## Kaufen gedrückt: die ausgewählte Karte kaufen (_buy_skill, _buy_weapon; im Browser mit Warten auf den Server). Sie bleibt
## ausgewählt, ein weiterer Druck kauft die nächste Stufe.
func _buy_chosen() -> void:
	var id := _chosen_id()
	if id == "" or _buy_reason() != "":
		return
	if skills_chosen.has_meta("weapon"):
		_buy_weapon(str(skills_chosen.get_meta("weapon")))
	else:
		_buy_skill(id)
	_mark_buy()


## Breite von Kaufen mit dem höchsten Preis im Katalog (Fähigkeiten auf jeder Stufe, Waffen), Rand 6 je Seite (UiTheme)
func _buy_width() -> float:
	var highest := 0
	for skill in Skills.LIST:
		for level in int(skill["max"]):
			highest = maxi(highest, Skills.price(skill["id"], level))
	for entry in Skills.WEAPONS:
		highest = maxi(highest, Skills.price(entry["id"], 0))
	var text := Lang.t("Kaufen (%s)") % Fmt.integer(highest)
	return ceilf(Art.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x) + 12.0


func _load_code() -> void:
	if Profile.main != null and Profile.main.use_code(code_edit.text):
		_skills_message(Lang.t("Lade den Stand …"), UiTheme.MUTED)
		code_edit.text = ""


func _on_profile_failed(text: String) -> void:
	# Hat der Server den Kauf abgelehnt (oder kam er gar nicht an), ist er vorbei; ein anderer Fehler lässt ihn laufen
	_buying()
	if skills_panel != null and skills_panel.visible:
		_skills_message(text, UiTheme.RED)
	_mark_buy()


func _skills_message(text: String, color: Color) -> void:
	skills_detail.text = text
	skills_detail.add_theme_color_override("font_color", color)


## Alles, was unter den Karten der Fähigkeiten stehen kann: jede Karte im Fokus, was der Teil sagt, was der Schalter tut
## und die Antworten auf einen Kauf oder eine Eingabe.
func _skill_texts() -> Array:
	var texts: Array = [_part_text("faehigkeiten"), _training_text(), Lang.t("Dafür reicht der Token-Cache noch nicht."),
		Lang.t("Lade den Stand …"), Lang.t("Wird gekauft …")]
	for card in skill_cards:
		var id: String = card.get_meta("id")
		texts.append(_skill_text(id))
		if not Skills.is_special(id):
			texts.append_array([_done_skill_text(id), _bought_skill_text(id)])
	return texts


## Dasselbe für die Waffen der Beschaffung
func _weapon_texts() -> Array:
	var texts: Array = [_part_text("beschaffung"), _training_text(), Lang.t("Dafür reicht der Token-Cache noch nicht."),
		Lang.t("Lade den Stand …"), Lang.t("Wird gekauft …")]
	for card in weapon_cards:
		var weapon: String = card.get_meta("weapon")
		texts.append_array([_weapon_text(weapon), Lang.t("%s ist schon im Pool.") % _weapon_name(weapon),
			Lang.t("%s beschafft: ab jetzt im Pool aller Figuren.") % _weapon_name(weapon),
			Lang.t("%s beschafft: im Pool, sobald Upskilling wieder an ist.") % _weapon_name(weapon)])
	return texts


## Höhe, die eine Tafel mit Erklärungstext höchstens haben darf: die des Fensters (DetailFit.fit)
func _fit_limit() -> float:
	return root.size.y if root != null and root.size.y > 0.0 else get_viewport().get_visible_rect().size.y


## Der Text unter den Karten ist so hoch wie der höchste, der in dem Teil stehen kann, damit die Tafel nicht springt, wenn die
## Maus von Karte zu Karte wandert (sonst wuchs das Label mit dem Text, und alles in der Mitte rückte mit). Passt die
## Tafel der Fähigkeiten damit nicht ins Fenster, steht er in beiden Teilen in der kleinen Schrift (DetailFit). Neu bei
## jedem Öffnen und nach jedem Kauf: Preise, Stufen und Bedingungen ändern die Texte.
func _fit_skills() -> void:
	if not skills_built or not is_inside_tree():
		return
	# Beim Durchrechnen blendet _gauge_skills die Raster abwechselnd aus, und ein ausgeblendetes Control verliert den Fokus: Wer
	# mit Tastatur oder Gamepad kauft, stünde danach ohne Fokus da. Wer ihn hatte, bekommt ihn am Ende zurück (Befund von Codex).
	var focused := get_viewport().gui_get_focus_owner()
	var width := skills_panel.get_combined_minimum_size().x - skills_panel.get_theme_stylebox("panel").get_minimum_size().x
	var limit := _fit_limit()
	var texts := {"faehigkeiten": _skill_texts(), "beschaffung": _weapon_texts()}
	var small := false
	for attempt in 2:
		small = attempt == 1
		DetailFit.style(skills_detail, small)
		var fits := true
		# Beide Teile müssen ins Fenster passen (die Beschaffung hat weniger Reihen, aber längere Texte)
		for part in texts:
			skills_reserve[part] = DetailFit.tallest(texts[part], width, small)
			_gauge_skills(part)
			fits = fits and skills_panel.get_combined_minimum_size().y <= limit
		if small or not DetailFit.can_shrink() or fits:
			break
	# Passt es auch klein nicht, bekommt der Text weniger Platz und endet mit „…“, statt über den Fensterrand zu wachsen
	for part in texts:
		_gauge_skills(part)
		DetailFit.cap(skills_detail, skills_panel, limit)
		skills_reserve[part] = skills_detail.custom_minimum_size.y
		skills_cut[part] = skills_detail.get_meta("gekuerzt", false)
	skills_grid.visible = skills_part != "beschaffung"
	weapons_grid.visible = skills_part == "beschaffung"
	skills_detail.custom_minimum_size.y = float(skills_reserve[skills_part])
	skills_detail.set_meta("gekuerzt", skills_cut[skills_part])
	if focused != null and is_instance_valid(focused) and focused.is_visible_in_tree() \
			and get_viewport().gui_get_focus_owner() == null:
		focused.grab_focus()


## Tafel mit einem der beiden Teile aufgebaut (sichtbares Raster, Platz für den Text), um ihre Höhe zu messen
func _gauge_skills(part: String) -> void:
	skills_grid.visible = part != "beschaffung"
	weapons_grid.visible = part == "beschaffung"
	skills_detail.custom_minimum_size.y = float(skills_reserve[part])


func _centered(content: Control) -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.add_child(content)


func _build_menu() -> void:
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 5)
	_centered(menu)
	(menu.get_parent() as Control).offset_bottom = -FOOTER
	root.resized.connect(_fit_menu)
	_fit_menu.call_deferred()
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 8)
	heading.add_child(_sparkle())
	heading.add_child(UiTheme.label("TOKEN DEFENDERS", 39, UiTheme.GOLD, true, 8))
	heading.add_child(_sparkle())
	menu.add_child(heading)
	# Untertitel, daneben die aktive Firma (Spielstand, seit 0.28) als schlichter Knopf ohne Polster, so hoch wie der
	# Untertitel; er öffnet die Firmen-Tafel. Oben rechts in der Ecke überdeckte er den Schriftzug, und eine eigene Zeile
	# kostete auf 16:9 die großen Figuren (_fit_menu: das Menü passt dort mit ihnen nur knapp)
	var tagline := HBoxContainer.new()
	tagline.alignment = BoxContainer.ALIGNMENT_CENTER
	tagline.add_theme_constant_override("separation", 8)
	menu.add_child(tagline)
	var subtitle := UiTheme.label(Lang.t("Die IT gegen die Finance Bros"), 13, UiTheme.CYAN, true, 4)
	tagline.add_child(subtitle)
	tagline.add_child(UiTheme.label("·", 13, UiTheme.MUTED, true))
	company_button = UiTheme.button("")
	company_button.flat = true
	company_button.custom_minimum_size = Vector2.ZERO
	var bare := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled"]:
		company_button.add_theme_stylebox_override(state, bare)
	company_button.add_theme_color_override("font_color", UiTheme.GOLD)
	company_button.add_theme_color_override("font_hover_color", UiTheme.INK)
	company_button.add_theme_color_override("font_focus_color", UiTheme.GOLD)
	company_button.add_theme_color_override("font_pressed_color", UiTheme.INK)
	company_button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(companies_panel)
		companies_panel.open())
	tagline.add_child(company_button)
	var stage := HBoxContainer.new()
	stage.alignment = BoxContainer.ALIGNMENT_CENTER
	stage.add_theme_constant_override("separation", 2)
	menu.add_child(stage)
	for spec in [[Art.ENEMIES, 1, false], [Art.FRANK, -1, true], [Art.ANOUK, -1, true], [Art.MARIUS, -1, false],
			[Art.CHRIS, -1, false], [Art.NIKLAS, -1, false], [Art.ENEMIES, 4, true]]:
		var texture: Texture2D = spec[0]
		var height := 32 if texture == Art.ENEMIES else texture.get_height()
		var figure := TextureRect.new()
		figure.custom_minimum_size = Vector2(72, height * 3)
		figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		figure.stretch_mode = TextureRect.STRETCH_SCALE
		figure.size_flags_vertical = Control.SIZE_SHRINK_END
		figure.flip_h = spec[2]
		figure.texture = Art.frame(texture, 0, maxi(0, spec[1]))
		stage.add_child(figure)
		lineup.append([figure, texture, spec[1]])
	var story := UiTheme.label(Lang.t(STORY), 13, UiTheme.INK)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 600 Pixel: deutsch endet Zeile 1 mit „AI-Tokens“ statt am Bindestrich, englisch wie bisher zwei Zeilen
	story.custom_minimum_size = Vector2(600, 0)
	menu.add_child(story)
	# Zwei ruhige Reihen (Wunsch von chrizz, 29.11.2026: „der start bildschirm ist zu voll crowded geworden“; bis dahin
	# sieben und sechs Knöpfe): oben Spielen, Tagesauftrag, Koop (nur, solange er offen ist), Upskilling und Erfolge,
	# unten Bestenliste, Enzyklopädie, Einstellungen und auf dem Desktop Beenden. Steuerung, Sprache, Vibes, Vollbild und
	# Lizenzen stehen im Untermenü Einstellungen (_build_settings). Mit Faltzone (iPhone Duo halb geöffnet) lassen beide
	# Reihen eine Lücke über der Falte. Untereinander so weit wie nebeneinander (eigener Block, unabhängig von den Abständen,
	# die _fit_menu im Menü enger stellt)
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", MENU_GAP)
	menu.add_child(block)
	var buttons := FoldRow.new()
	buttons.add_theme_constant_override("separation", MENU_GAP)
	block.add_child(buttons)
	var more := FoldRow.new()
	more.add_theme_constant_override("separation", MENU_GAP)
	block.add_child(more)
	menu_rows = [buttons, more]
	play_button = UiTheme.button(Lang.t("Spielen"))
	play_button.pressed.connect(func() -> void:
		Sfx.play("select")
		_start_picking(1))
	buttons.add_child(play_button)
	buttons.add_child(_daily_button())
	# Koop vorerst zu (COOP_OPEN): dann gar kein Knopf, sobald er wieder offen ist, steht er neben dem Tagesauftrag
	if coop_open:
		var coop_button := UiTheme.button(Lang.t("Koop"))
		coop_button.pressed.connect(func() -> void:
			Sfx.play("select")
			_show(coop_panel))
		buttons.add_child(coop_button)
	skills_button = UiTheme.button(Lang.t("Upskilling"))
	skills_button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(skills_panel))
	buttons.add_child(skills_button)
	achievements_button = UiTheme.button(Lang.t("Erfolge"))
	achievements_button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(achievements_panel))
	buttons.add_child(achievements_button)
	var board_button := UiTheme.button(Lang.t("Bestenliste"))
	board_button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(board_panel))
	more.add_child(board_button)
	more.add_child(_encyclopedia_button())
	settings_button = UiTheme.button(Lang.t("Einstellungen"))
	settings_button.pressed.connect(func() -> void:
		Sfx.play("select")
		settings_from = null
		_show(settings_panel))
	more.add_child(settings_button)
	# Beenden nur auf dem Desktop (Apple will keinen Knopf zum Beenden)
	if OS.has_feature("pc"):
		var quit := UiTheme.button(Lang.t("Beenden"))
		quit.pressed.connect(func() -> void: get_tree().quit())
		more.add_child(quit)
	_link_rows(buttons.get_children().filter(func(button: Control) -> bool: return button is Button),
		more.get_children().filter(func(button: Control) -> bool: return button is Button))
	# Aus der ersten Reihe nach oben: die Firma; von dort nach unten auf Spielen
	for button: Control in buttons.get_children():
		if button is Button:
			button.focus_neighbor_top = button.get_path_to(company_button)
	company_button.focus_neighbor_top = company_button.get_path_to(company_button)
	company_button.focus_neighbor_bottom = company_button.get_path_to(play_button)
	_even_columns()
	_build_settings()
	record_label = UiTheme.label(_record_text(), 13, UiTheme.MUTED)
	record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(record_label)


## Menü in die Höhe über der Fußzeile einpassen (alle 16:9-Bildschirme haben 640 × 360 Spielpixel): erst engere
## Abstände, dann die Figurenreihe doppelt statt dreifach groß (ganze Faktoren, damit die Pixel scharf bleiben). Fund im
## Build 0.27.5: Die Bestleistung lief in die Versionszeile, spanisch ragte das Menü über den Bildschirm. Im kleinsten Bild
## (600 × 320) reicht es erst mit einem Pixel Abstand (bis zum 29.11.2026 lief die Bestleistung dort 2 Pixel in die Fußzeile).
func _fit_menu() -> void:
	var room := root.size.y - FOOTER
	for step in [[3, 5], [3, 2], [2, 2], [2, 1]]:
		var factor: int = step[0]
		for item in lineup:
			var texture: Texture2D = item[1]
			var height := 32 if texture == Art.ENEMIES else texture.get_height()
			(item[0] as TextureRect).custom_minimum_size = Vector2(24 * factor, height * factor)
		menu.add_theme_constant_override("separation", step[1])
		if menu.get_combined_minimum_size().y <= room:
			return


## Beide Reihen im Hauptmenü mit gleich breiten Spalten: jeder Knopf so breit wie der breiteste an seiner Stelle in der
## anderen Reihe. So stehen die Reihen ruhig untereinander statt versetzt; neu, wenn sich ein Text ändert („Erfolge 12/100“).
func _even_columns() -> void:
	var widths: Array[float] = []
	for row in menu_rows:
		var k := 0
		for child in row.get_children():
			if child is Button and (child as Button).visible:
				var natural := (child as Button).get_minimum_size().x
				if k < widths.size():
					widths[k] = maxf(widths[k], natural)
				else:
					widths.append(natural)
				k += 1
	for row in menu_rows:
		var k := 0
		for child in row.get_children():
			if child is Button and (child as Button).visible:
				(child as Button).custom_minimum_size.x = widths[k]
				k += 1


## Untermenü Einstellungen (Wunsch von chrizz, 29.11.2026, siehe _build_menu): Steuerung, Sprache, Vibes (mit dem laufenden
## Stück wie vorher im Hauptmenü, golden bei einem neuen, kurz „Mehr Vibes mit Erfolgen“), Vollbild auf dem Desktop und im
## Browser (auch F11 oder Alt+Enter; auf dem iPhone der Weg über den Home-Bildschirm), Lizenzen, darunter Zurück. Esc und B
## gehen zurück ins Hauptmenü, aus den Tafeln dahinter hierher (Fokus auf den Knopf, über den man hineinging).
func _build_settings() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.custom_minimum_size = Vector2(SETTINGS_WIDTH, 0)
	_centered(settings_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	settings_panel.add_child(list)
	list.add_child(UiTheme.heading(Lang.t("Einstellungen")))
	settings_first = _setting_button(list, Lang.t("Steuerung"), func() -> void: _show(help))
	_setting_button(list, Lang.t("Sprache"), func() -> void:
		# Die Namen „简体中文“, „日本語“ und „语言“ brauchen Fusion Pixel (im Web erst jetzt geholt)
		Art.load_cjk(self)
		_show(language_panel))
	vibes_button = _setting_button(list, Sfx.music_label(), func() -> void: _show(vibes_panel))
	# Vollbild und Rückblick am Rundenende (an oder aus, RecapShow, schaltet gleich hier um) in einer Reihe, sonst passen
	# die Einstellungen nicht in 600 × 320
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 6)
	list.add_child(toggles)
	if OS.has_feature("pc") or OS.has_feature("web"):
		_setting_button(toggles, Lang.t("Vollbild"), func() -> void:
			var main_script: GDScript = load("res://scripts/main.gd")
			if main_script.fullscreen_possible():
				main_script.set_fullscreen(not main_script.is_fullscreen())
			else:
				_show(home_panel))
	recap_button = UiTheme.button(RecapShow.toggle_label())
	recap_button.pressed.connect(func() -> void:
		Sfx.play("select")
		RecapShow.set_wanted(not RecapShow.wanted())
		recap_button.text = RecapShow.toggle_label())
	toggles.add_child(recap_button)
	for button in toggles.get_children():
		(button as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setting_button(list, Lang.t("Lizenzen"), func() -> void: _show(licenses_panel))
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(_back_from_settings)
	list.add_child(back)


## Knopf im Untermenü Einstellungen: merkt sich beim Drücken als Ziel fürs Zurückkommen (settings_from), dann action.
func _setting_button(list: Container, text: String, action: Callable) -> Button:
	var button := UiTheme.button(text)
	button.pressed.connect(func() -> void:
		Sfx.play("select")
		settings_from = button
		action.call())
	list.add_child(button)
	return button


## Zurück aus den Einstellungen ins Hauptmenü, Fokus auf Einstellungen (nach dem Fokus auf Spielen, den _show setzt).
func _back_from_settings() -> void:
	settings_from = null
	_show(menu)
	settings_button.call_deferred("grab_focus")


## Zurück aus einer Tafel der Einstellungen (Steuerung, Sprache, Vibes, Lizenzen, Vollbild auf dem iPhone) ins Untermenü.
func _back_to_settings() -> void:
	_show(settings_panel)


## Koop: zu zweit an einem Gerät; online folgt.
func _build_coop() -> void:
	coop_panel = PanelContainer.new()
	coop_panel.custom_minimum_size = Vector2(420, 0)
	_centered(coop_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	coop_panel.add_child(list)
	list.add_child(UiTheme.heading(Lang.t("Koop")))
	var text := UiTheme.label(Lang.t("Gemeinsam bis Feierabend: Tokens zählen für alle, jede Figur wählt ihre eigenen Upgrades. Wer umfällt, steht wieder auf, wenn ein Kollege kurz danebensteht."), 13, UiTheme.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(text)
	# An einem Gerät zu zweit bis zu viert (so geht unter Steam auch Remote Play Together)
	list.add_child(UiTheme.label(Lang.t("An einem Gerät:"), 13, UiTheme.INK, true))
	var local_row := HBoxContainer.new()
	local_row.add_theme_constant_override("separation", 6)
	list.add_child(local_row)
	for size in [2, 3, 4]:
		var local := UiTheme.button(Lang.t(["Zu zweit", "Zu dritt", "Zu viert"][size - 2]))
		local.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		local.pressed.connect(func() -> void:
			Sfx.play("select")
			_start_picking(size))
		local_row.add_child(local)
		if size == 2:
			coop_first = local
	coop_hint = UiTheme.label("", 13, UiTheme.INK)
	coop_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(coop_hint)
	# Online: im Browser über coop.test.wtf mit Raumcode, unter Steam mit Freunden (Gastgeber spielt den
	# Server), sonst gar nicht
	var steam_host := UiTheme.button(Lang.t("Online mit Steam-Freunden"))
	steam_host.pressed.connect(func() -> void:
		Sfx.play("select")
		_online_steam())
	list.add_child(steam_host)
	var steam_hint := UiTheme.label(Lang.t("Du bist Gastgeber und lädst Freunde über Steam ein. Einladungen von Freunden nimmst du im Steam-Overlay oder in der Freundesliste an."), 13, UiTheme.MUTED)
	steam_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(steam_hint)
	var host := UiTheme.button(Lang.t("Online: Raum eröffnen"))
	host.pressed.connect(func() -> void:
		Sfx.play("select")
		_online(func() -> void: koop.create_room()))
	list.add_child(host)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 6)
	list.add_child(join_row)
	var no_online := UiTheme.label(Lang.t("Online-Koop gibt es im Browser und in der Steam-Fassung.") if online_open
		else Lang.t("Online-Koop folgt später."), 13, UiTheme.MUTED)
	no_online.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(no_online)
	# Online aus (ONLINE_OPEN): weder Steam noch Raumcode, nur der Hinweis
	var on_steam := online_open and steam_coop != null
	var in_browser := online_open and OS.has_feature("web")
	steam_host.visible = on_steam
	steam_hint.visible = on_steam
	host.visible = in_browser and not on_steam
	join_row.visible = in_browser and not on_steam
	no_online.visible = not in_browser and not on_steam
	coop_code = UiTheme.line_edit()
	KeyboardLift.watch(coop_code)
	coop_code.placeholder_text = Lang.t("Code")
	coop_code.max_length = 4
	coop_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coop_code.text_submitted.connect(func(_text: String) -> void: _join())
	join_row.add_child(coop_code)
	var join := UiTheme.button(Lang.t("Online: beitreten"))
	join.pressed.connect(_join)
	join_row.add_child(join)
	PadKeyboard.watch(coop_code, join, true)
	coop_status = UiTheme.label("", 13, UiTheme.MUTED)
	coop_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(coop_status)
	coop_status.visible = false
	var back := UiTheme.button(Lang.t("Zurück"))
	back.pressed.connect(_back_from_coop)
	list.add_child(back)


func _join() -> void:
	var code := coop_code.text.strip_edges().to_upper()
	if code.length() != 4:
		coop_code.grab_focus()
		return
	Sfx.play("select")
	_online(func() -> void: koop.join_room(code))


## Erst verbinden, wenn nötig, dann die Aktion; Fehler erscheinen unter den Knöpfen.
func _online(action: Callable) -> void:
	if koop == null:
		return
	if koop.connected():
		action.call()
		return
	after_welcome = action
	_coop_message(Lang.t("Verbinde …"))
	var name := Leaderboard.nickname()
	koop.start(name)


## Steam: selbst Gastgeber werden (Server im eigenen Spiel, Lobby für Freunde), dann den Raum anlegen.
func _online_steam() -> void:
	after_welcome = func() -> void: koop.create_room()
	_coop_message(Lang.t("Lobby wird eröffnet …"))
	steam_coop.host_game()


## Von main: Einladung über Steam angenommen, jetzt wird verbunden.
func show_steam_joining() -> void:
	_show(coop_panel)
	_coop_message(Lang.t("Verbinde mit dem Gastgeber …"))


func _show_coop_error(text: String) -> void:
	_coop_message(text, UiTheme.RED)
	lobby_hint.text = text
	# Ist die Lobby weg, zurück ins Koop-Menü, wo die Meldung steht
	if lobby_panel.visible and (koop == null or not koop.connected()):
		_show(coop_panel)


func _leave_online() -> void:
	koop.leave()
	if steam_coop != null:
		steam_coop.leave()


## Zurück aus dem Koop-Menü ins Hauptmenü. Ein Verbindungsaufbau, der noch läuft (Ticket, Anmeldung, bei Steam Lobby und
## Beitritt), wird abgebrochen, und was nach der Anmeldung folgen sollte, entfällt: Sonst käme der Spieler doch noch in eine
## Lobby, die er nicht mehr wollte (Befund von Codex).
func _back_from_coop() -> void:
	after_welcome = Callable()
	if koop != null:
		_leave_online()
	_show(menu)


## Geschlossene Testphase (Wunsch von chrizz): Knopf oben links im Hauptmenü, schaltet alles frei samt Testkonto
## und wieder zurück (Unlocks.all_open). Die Tafeln holen ihren Stand beim Öffnen frisch, das Menü sofort.
func _build_unlock_all() -> void:
	# Oben links in der Ecke, als richtiger Knopf (Wunsch von chrizz: dort findet man ihn)
	unlock_all_button = UiTheme.button("")
	unlock_all_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	unlock_all_button.offset_left = 4.0
	unlock_all_button.offset_top = 4.0
	unlock_all_button.pressed.connect(func() -> void:
		Sfx.play("select")
		Unlocks.set_all_open(not Unlocks.all_open())
		_mark_unlock_all()
		_mark_menu())
	root.add_child(unlock_all_button)
	_mark_unlock_all()


func _mark_unlock_all() -> void:
	var on := Unlocks.all_open()
	unlock_all_button.text = Lang.t("Wieder sperren") if on else Lang.t("Alles entsperren")
	unlock_all_button.tooltip_text = Lang.t("Nur für die Testphase: Figuren, Orte, Efforts, Waffen und Vibes offen, dazu ein Testkonto mit 10.000 Token-Cache fürs Upskilling; noch einmal drücken stellt den normalen Fortschritt wieder her. Erfolge bleiben echt.")
	if on:
		unlock_all_button.add_theme_color_override("font_color", UiTheme.GOLD)
	else:
		unlock_all_button.remove_theme_color_override("font_color")


## Presse-Modus (Steam-Branch press, Presse): dezenter Hinweis oben links, wo sonst der Testknopf sitzt, bis vor den
## Token-Zähler, notfalls in zwei Zeilen.
func _build_press_note() -> void:
	press_note = UiTheme.label(Lang.t("Presse-Version: alles freigeschaltet, keine Bestenliste und Erfolge"), 13, UiTheme.MUTED)
	press_note.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	press_note.offset_left = 6.0
	press_note.offset_top = 0.0
	press_note.offset_right = -144.0
	press_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	press_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(press_note)


## Meldung unter den Koop-Knöpfen; leer nimmt sie keinen Platz (ein leeres Label ist sonst eine Zeile hoch).
func _coop_message(text: String, color: Color = UiTheme.MUTED) -> void:
	coop_status.add_theme_color_override("font_color", color)
	coop_status.text = text
	coop_status.visible = text != ""


func _build_lobby() -> void:
	lobby_panel = PanelContainer.new()
	lobby_panel.custom_minimum_size = Vector2(380, 0)
	_centered(lobby_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	lobby_panel.add_child(list)
	lobby_title = UiTheme.heading("")
	list.add_child(lobby_title)
	lobby_share = UiTheme.label(Lang.t("Gib den Code an die anderen weiter. Bis zu vier spielen mit."), 13, UiTheme.MUTED)
	lobby_share.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(lobby_share)
	lobby_members = VBoxContainer.new()
	lobby_members.add_theme_constant_override("separation", 2)
	list.add_child(lobby_members)
	lobby_map = UiTheme.label("", 13, UiTheme.INK)
	list.add_child(lobby_map)
	lobby_hint = UiTheme.label("", 13, UiTheme.MUTED)
	lobby_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(lobby_hint)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 6)
	list.add_child(buttons)
	lobby_hero_button = UiTheme.button(Lang.t("Figur wählen"))
	lobby_hero_button.pressed.connect(func() -> void:
		Sfx.play("select")
		pick_mode = "online"
		team_size = 1
		chosen_heroes.clear()
		_show(heroes_panel))
	buttons.add_child(lobby_hero_button)
	lobby_map_button = UiTheme.button(Lang.t("Ort wählen"))
	lobby_map_button.pressed.connect(func() -> void:
		Sfx.play("select")
		pick_mode = "online"
		_show(maps_panel))
	buttons.add_child(lobby_map_button)
	lobby_start = UiTheme.button(Lang.t("Los geht's"))
	lobby_start.pressed.connect(func() -> void:
		Sfx.play("select")
		koop.start_game())
	buttons.add_child(lobby_start)
	lobby_invite = UiTheme.button(Lang.t("Freunde einladen"))
	lobby_invite.pressed.connect(func() -> void:
		Sfx.play("select")
		steam_coop.invite())
	list.add_child(lobby_invite)
	var leave := UiTheme.button(Lang.t("Verlassen"))
	leave.pressed.connect(func() -> void:
		_leave_online()
		_show(coop_panel))
	list.add_child(leave)


## Lobby nach dem Stand vom Server neu füllen.
func _fill_lobby(room: Dictionary) -> void:
	lobby_title.text = Lang.t("Raum %s") % str(room.get("code", ""))
	for child in lobby_members.get_children():
		lobby_members.remove_child(child)
		child.queue_free()
	var members: Array = room.get("members", [])
	var host_name := ""
	for k in members.size():
		var member: Dictionary = members[k]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var marker := ColorRect.new()
		marker.color = Player.COLORS[k % Player.COLORS.size()]
		marker.custom_minimum_size = Vector2(8, 8)
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(marker)
		var name := UiTheme.label(str(member.get("name", "")), 13, UiTheme.INK, true)
		name.custom_minimum_size = Vector2(130, 0)
		row.add_child(name)
		row.add_child(UiTheme.label(str(Characters.get_hero(str(member.get("hero", "marius")))["name"]), 13, UiTheme.GOLD))
		if int(member.get("id", -1)) == int(room.get("host", -2)):
			row.add_child(UiTheme.label(Lang.t("Gastgeber"), 13, UiTheme.MUTED))
			host_name = str(member.get("name", ""))
		lobby_members.add_child(row)
	lobby_map.text = Lang.t("Ort: %s · Effort %s") % [Maps.label(Maps.get_map(str(room.get("map", "buero")))),
		Lang.t(Efforts.get_effort(Efforts.clean(room.get("effort", Efforts.DEFAULT)))["name"])]
	var hosting := koop.is_host()
	lobby_map_button.visible = hosting
	lobby_start.visible = hosting
	var steam_host := steam_coop != null and steam_coop.is_host()
	lobby_invite.visible = steam_host and steam_coop.lobby != 0
	if steam_coop != null and steam_coop.active():
		lobby_share.text = Lang.t("Lade Freunde über Steam ein. Bis zu vier spielen mit.") if steam_host else Lang.t("Bis zu vier spielen mit.")
	else:
		lobby_share.text = Lang.t("Gib den Code an die anderen weiter. Bis zu vier spielen mit.")
	lobby_hint.text = "" if hosting else Lang.t("Warte auf %s …") % host_name
	# Wer in Überstunden schon Feierabend gemacht hat, wartet hier, bis die anderen fertig sind
	var running := str(room.get("state", "lobby")) != "lobby"
	lobby_start.disabled = running
	if running:
		lobby_hint.text = Lang.t("Die anderen spielen noch …")


## Von main: gleich in der Lobby öffnen (nach einer Online-Runde).
func open_lobby() -> void:
	if koop != null and koop.connected() and koop.room.has("code"):
		_fill_lobby(koop.room)
		_show(lobby_panel)


func _build_heroes() -> void:
	heroes_panel = VBoxContainer.new()
	_centered(heroes_panel)
	hero_detail = PanelContainer.new()
	hero_detail.custom_minimum_size = Vector2(HERO_WIDTH, 0)
	# Etwas weniger Rand als andere Tafeln, damit alle Reihen auch bei 320 Pixeln Höhe ohne Scrollen passen
	hero_detail.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.EDGE, 2, 8))
	heroes_panel.add_child(hero_detail)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	hero_detail.add_child(lines)
	hero_lines = lines
	heroes_title = UiTheme.title(Lang.t("Wer rettet die Tokens?"))
	heroes_title.clip_text = true
	heroes_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(heroes_title)
	# Alle Figuren in einem Raster: die spielbaren, Zufall, dahinter die geplanten (gesperrt); was nicht in die Höhe passt,
	# scrollt (Rad, Ziehen mit Maus oder Finger, Fokus mit Tasten und Gamepad zieht mit, _layout_heroes rechnet die Höhe)
	hero_scroll = ScrollContainer.new()
	hero_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hero_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hero_scroll.follow_focus = false
	hero_scroll.scroll_deadzone = int(HeroCard.DRAG_SLOP)
	hero_scroll.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lines.add_child(hero_scroll)
	var grid := GridContainer.new()
	grid.columns = HERO_COLUMNS
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 2)
	hero_scroll.add_child(grid)
	hero_grid = grid
	var number := 1
	var members: Array = Characters.playable()
	members.append({"id": "zufall", "name": Lang.t("Zufall")})
	members.append_array(Characters.planned())
	for hero in members:
		var card := HeroCard.new()
		card.setup(number, hero)
		if not card.is_random():
			card.set_locked(not Unlocks.hero_open(hero["id"]))
			card.set_new(Unlocks.is_new("hero:" + str(hero["id"])))
			card.set_frame(Achievements.frame_effort(str(hero["id"])))
		card.picked.connect(_choose_hero.bind(card))
		card.focused.connect(_describe.bind(card))
		grid.add_child(card)
		cards.append(card)
		number += 1
	# Darunter die Figur im Fokus, jede Zeile mit festem Platz (nichts springt, wenn die Maus über die Zellen fährt):
	# Name, Rolle und Gruppe; Leben, Tempo, Vorteile; Text (gesperrt: wie man sie freischaltet)
	detail_head = HBoxContainer.new()
	detail_head.add_theme_constant_override("separation", 6)
	lines.add_child(detail_head)
	detail_name = UiTheme.label("", 13, UiTheme.GOLD, true)
	detail_head.add_child(detail_name)
	detail_role = UiTheme.label("", 13, UiTheme.MUTED)
	detail_role.clip_text = true
	detail_role.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_head.add_child(detail_role)
	detail_group = UiTheme.label("", 13, UiTheme.CYAN)
	detail_head.add_child(detail_group)
	# Werte links, rechts daneben wie weit sie es schon geschafft hat (stand bis 14.12.2026 neben der Startwaffe und kürzte
	# deren Namen, „Startwaffe: Daily Stand-up“ in Spanisch und Portugiesisch; _layout_heroes gibt ihm eine feste Breite)
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", FRAME_GAP)
	lines.add_child(stats_row)
	detail_stats = UiTheme.label("", 13, UiTheme.GREEN)
	DetailFit.make_fixed(detail_stats)
	detail_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(detail_stats)
	detail_frame = UiTheme.label("", 13, UiTheme.MUTED)
	detail_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	detail_frame.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stats_row.add_child(detail_frame)
	detail_text = UiTheme.label("", 13, UiTheme.MUTED)
	DetailFit.make_fixed(detail_text)
	lines.add_child(detail_text)
	# Unten links die Startwaffe, rechts Weiter und Zurück wie in der Waffenwahl (CharacterPanel)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	lines.add_child(bottom)
	detail_weapon = HBoxContainer.new()
	detail_weapon.add_theme_constant_override("separation", 4)
	detail_weapon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_weapon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(detail_weapon)
	detail_weapon_icon = UiTheme.icon_rect("ping", 16)
	detail_weapon_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	detail_weapon.add_child(detail_weapon_icon)
	detail_weapon_name = UiTheme.label("", 13, UiTheme.INK)
	detail_weapon_name.clip_text = true
	detail_weapon_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail_weapon_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_weapon.add_child(detail_weapon_name)
	hero_next = UiTheme.button(Lang.t("Weiter"))
	hero_next.custom_minimum_size.x = 96
	hero_next.pressed.connect(func() -> void:
		if hero_selected != null:
			_pick_card(hero_selected))
	bottom.add_child(hero_next)
	hero_back = UiTheme.button(Lang.t("Zurück"))
	hero_back.custom_minimum_size.x = 96
	hero_back.pressed.connect(func() -> void: _show(lobby_panel if pick_mode == "online" else menu))
	bottom.add_child(hero_back)
	# Auf den Knöpfen zeigt die Tafel wieder die ausgewählte Figur
	for button: Button in [hero_next, hero_back]:
		button.focus_entered.connect(func() -> void: _show_hero(hero_selected))
	# Hoch und runter von Reihe zu Reihe auch in Reihen, die gerade nicht zu sehen sind: Godot sucht Nachbarn nur im
	# sichtbaren Teil der Liste (Prüfung „alles mit Controller“, 02.12.2026). Aus der vorletzten Reihe geht es dort, wo darunter
	# keine Zelle mehr ist, auf die letzte, aus der letzten Reihe auf Weiter; die Liste zieht mit (_follow_card).
	var last_row := cards.size() - 1 - (cards.size() - 1) % grid.columns
	for k in cards.size():
		if k >= grid.columns:
			cards[k].focus_neighbor_top = cards[k].get_path_to(cards[k - grid.columns])
		if k + grid.columns < cards.size():
			cards[k].focus_neighbor_bottom = cards[k].get_path_to(cards[k + grid.columns])
		elif k < last_row:
			cards[k].focus_neighbor_bottom = cards[k].get_path_to(cards[cards.size() - 1])
		else:
			cards[k].focus_neighbor_bottom = cards[k].get_path_to(hero_next)
	_choose_hero(cards[0], false, true)
	_describe(cards[0])
	root.resized.connect(_layout_heroes)
	_layout_heroes()


## Höhe der Tafel: Platz der wechselnden Zeilen für den höchsten Text aller Figuren (DetailFit), alle Reihen der Zellen,
## wenn es passt; sonst erst der Text in der kleinen Schrift, dann weniger Reihen zu sehen (die Liste scrollt).
func _layout_heroes() -> void:
	if hero_scroll == null:
		return
	var view := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640, 360)
	var limit := root.size.y if root.size.x > 0.0 else view.y
	var width := _hero_width()
	var stats: Array = []
	var texts: Array = []
	for card in cards:
		var each := _hero_texts(card)
		stats.append(each.get("stats", ""))
		texts.append(each["text"])
	# Der Feierabend bekommt die Breite seines längsten Texts in dieser Sprache, die Werte den Rest
	var frames: Array = [Lang.t("Noch kein Feierabend")]
	for effort in Efforts.LIST:
		frames.append(Lang.t("Feierabend bis: %s") % Lang.t(effort["name"]))
	var frame_width := 0.0
	for text in frames:
		frame_width = maxf(frame_width, Art.font().get_string_size(str(text), HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x)
	detail_frame.custom_minimum_size.x = ceilf(frame_width)
	detail_stats.custom_minimum_size.y = DetailFit.tallest(stats, width - ceilf(frame_width) - FRAME_GAP)
	detail_head.custom_minimum_size.y = DetailFit.height("", width)
	var total := ceili(cards.size() / float(HERO_COLUMNS))
	var rows := total
	while true:
		_hero_rows(rows, total)
		DetailFit.fit(detail_text, texts, width, hero_detail, limit)
		if not detail_text.get_meta("gekuerzt", false) or rows <= 2:
			break
		rows -= 1


## So viele Reihen Zellen zu sehen; weniger als alle: mit Leiste zum Scrollen
func _hero_rows(rows: int, total: int) -> void:
	var gap := float(hero_grid.get_theme_constant("v_separation"))
	var row := HeroCard.CELL.y + gap
	var scrolling := rows < total
	hero_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS if scrolling else ScrollContainer.SCROLL_MODE_DISABLED
	var extra := 0.0
	if scrolling:
		extra = hero_scroll.get_v_scroll_bar().get_combined_minimum_size().x + float(hero_scroll.get_theme_constant("scrollbar_v_separation"))
	var columns := float(HERO_COLUMNS)
	var grid_width := columns * HeroCard.CELL.x + (columns - 1.0) * float(hero_grid.get_theme_constant("h_separation"))
	hero_scroll.custom_minimum_size = Vector2(grid_width + extra, rows * row - gap)


## Breite der Zeilen in der Tafel
func _hero_width() -> float:
	return hero_detail.custom_minimum_size.x - hero_detail.get_theme_stylebox("panel").get_minimum_size().x


## Mit Tasten oder Gamepad zieht die Liste mit, mit Maus und Finger nicht (sonst springt sie beim Darüberfahren).
func _follow_card(card: HeroCard) -> void:
	if hero_scroll != null and not card.pointer_focus:
		hero_scroll.ensure_control_visible(card)


## Figur auswählen (Klick, Tippen, A auf der Zelle): goldener Rahmen, Weiter nimmt sie; der Fokus springt auf Weiter wie
## in der Waffenwahl. Gesperrte und geplante lassen sich nicht auswählen. quiet: ohne Ton (beim Öffnen).
func _choose_hero(card: HeroCard, to_next := true, quiet := false) -> void:
	if card.locked:
		Sfx.play("hurt", 1.3)
		_describe(card)
		return
	if not quiet:
		Sfx.play("select", 1.1)
	if hero_selected != null and is_instance_valid(hero_selected):
		hero_selected.set_chosen(false)
	hero_selected = card
	card.set_chosen(true)
	for button: Button in [hero_next, hero_back]:
		button.focus_neighbor_top = button.get_path_to(card)
	_show_hero(card)
	if to_next and hero_next.is_inside_tree():
		hero_next.grab_focus()


## Figurenwahl beginnen: allein eine Figur, im Koop eine je Spieler nacheinander.
## Unter welchem Namen die Figur eines Spielers gemerkt wird: figur, figur2, figur3, figur4.
static func _hero_setting(player: int) -> String:
	return "figur" if player == 0 else "figur%d" % (player + 1)


func _start_picking(size: int) -> void:
	pick_mode = "solo" if size == 1 else "lokal"
	team_size = size
	chosen_heroes.clear()
	_show(heroes_panel)


## Überschrift der Figurenwahl: im Koop mit der Nummer des Spielers in seiner Farbe.
func _title_for_pick() -> void:
	if team_size == 1:
		heroes_title.text = Lang.t("Wer rettet die Tokens?")
		heroes_title.add_theme_color_override("font_color", UiTheme.GOLD)
	else:
		var number := chosen_heroes.size()
		heroes_title.text = Lang.t("Spieler %d: Wer rettet die Tokens?") % (number + 1)
		heroes_title.add_theme_color_override("font_color", Player.COLORS[number % Player.COLORS.size()])


## Hauptmenü: Weiterbildung grün, wenn die billigste nächste Stufe oder Waffe bezahlbar ist; Erfolge mit Stand (die Spalten
## danach neu gleich breit); Einstellungen und Vibes darin in Gold, wenn ein Stück neu offen ist.
func _mark_menu() -> void:
	var cheapest := Profile.cheapest()
	var affordable := cheapest > 0 and cheapest <= Profile.spendable()
	if affordable:
		skills_button.add_theme_color_override("font_color", UiTheme.GREEN)
	else:
		skills_button.remove_theme_color_override("font_color")
	achievements_button.text = Lang.t("Erfolge %d/%d") % [Achievements.count(), Achievements.shown().size()]
	_even_columns()
	token_counter.refresh()
	_mark_vibes()


## Ein neues Stück in den Vibes: der Knopf Vibes und, damit man es vom Hauptmenü aus findet, Einstellungen in Gold, bis es
## angesehen ist.
func _mark_vibes() -> void:
	for button: Button in [vibes_button, settings_button]:
		if Unlocks.vibes_new():
			button.add_theme_color_override("font_color", UiTheme.GOLD)
		else:
			button.remove_theme_color_override("font_color")


func _describe(card: HeroCard) -> void:
	_follow_card(card)
	# Angesehen: „Neu!“ verschwindet beim nächsten Öffnen der Auswahl
	if not card.is_random() and not card.locked:
		Unlocks.mark_seen("hero:" + str(card.hero["id"]))
	hero_shown = card
	_show_hero(card)
	# Mit dem Finger wählt schon das erste Antippen aus (zeigen und auswählen in einem), dann Weiter
	if card.pointer_focus and HeroCard.touch_used and not card.locked and card != hero_selected:
		_choose_hero(card, false)


## Was die Tafel zu einer Figur zeigt, je Zeile (fehlt die Zeile, bleibt sie leer): „role“, „group“, „weapon“ (Startwaffe),
## „stats“ (Leben, Tempo, Vorteile), „frame“ (Feierabend); „text“ gibt es immer. Ändert nichts, damit _layout_heroes alle
## Figuren durchrechnen kann.
func _hero_texts(card: HeroCard) -> Dictionary:
	var hero := card.hero
	if card.is_random():
		return {"text": Lang.t("Würfelt eine der Figuren aus.")}
	var texts := {"role": Lang.t(hero["role"]), "group": Lang.t(Characters.GROUP_NAMES.get(hero["group"], ""))}
	if card.planned:
		# Geplant: Gruppe, Rolle und Text, statt Waffe und Werten der Hinweis, dass sie noch kommt
		texts["stats"] = Lang.t("In Arbeit: Diese Figur kommt in einem späteren Update.")
		texts["text"] = Lang.t(hero["text"])
	elif card.locked:
		texts["text"] = Unlocks.hero_hint(hero["id"])
	else:
		var reached := Achievements.frame_effort(str(hero["id"]))
		texts["weapon"] = Lang.t("Startwaffe: %s") % Lang.t(Items.WEAPONS[hero["weapon"]]["name"])
		var traits := PackedStringArray([Lang.t("Leben %d · Tempo %d %%") % [roundi(hero["hp"]), roundi(float(hero["move"]) * 100.0)]])
		for perk in hero["perks"]:
			traits.append(Lang.t(perk))
		texts["stats"] = " · ".join(traits)
		texts["frame"] = (Lang.t("Feierabend bis: %s") % Lang.t(Efforts.get_effort(reached)["name"])) if reached != "" \
			else Lang.t("Noch kein Feierabend")
		texts["text"] = Lang.t(hero["text"])
	return texts


## Füllt die Zeilen unter den Zellen mit Name, Rolle, Gruppe, Werten, Startwaffe und Text der Figur.
func _show_hero(card: HeroCard) -> void:
	if card == null or not is_instance_valid(card):
		return
	var hero := card.hero
	var texts := _hero_texts(card)
	detail_name.text = str(hero["name"])
	detail_name.add_theme_color_override("font_color", UiTheme.MUTED if card.locked else UiTheme.GOLD)
	detail_role.text = str(texts.get("role", ""))
	detail_group.text = str(texts.get("group", ""))
	detail_stats.text = str(texts.get("stats", ""))
	detail_weapon_icon.visible = texts.has("weapon")
	if texts.has("weapon"):
		detail_weapon_icon.texture = Art.icon(str(hero["weapon"]))
	detail_weapon_name.text = str(texts.get("weapon", ""))
	detail_frame.text = str(texts.get("frame", ""))
	if texts.has("frame"):
		var reached := Achievements.frame_effort(str(hero["id"]))
		detail_frame.add_theme_color_override("font_color", Efforts.color(reached) if reached != "" else UiTheme.MUTED)
	detail_text.text = str(texts["text"])


func _build_maps() -> void:
	maps_panel = VBoxContainer.new()
	maps_panel.add_theme_constant_override("separation", 6)
	_centered(maps_panel)
	var heading := HBoxContainer.new()
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 10)
	maps_panel.add_child(heading)
	heading.add_child(_sparkle())
	heading.add_child(UiTheme.label(Lang.t("Wo arbeitest du heute?"), 26, UiTheme.GOLD, true, 6))
	heading.add_child(_sparkle())
	map_heading = heading
	# Darunter Effort: wie viel Rechenleistung die Finance Bros heute haben (höhere Stufen erst freischalten), rechts
	# Zurück; so breit wie der Baum (_layout_tree)
	map_bar = HBoxContainer.new()
	map_bar.add_theme_constant_override("separation", 6)
	map_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	maps_panel.add_child(map_bar)
	var effort_label := UiTheme.label(Lang.t("Effort:"), 13, UiTheme.MUTED, true)
	effort_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	map_bar.add_child(effort_label)
	for effort in Efforts.LIST:
		var button := UiTheme.button(Lang.t(effort["name"]))
		button.custom_minimum_size = Vector2(0, 22)
		button.pressed.connect(_pick_effort.bind(effort["id"]))
		button.focus_entered.connect(_describe_effort.bind(effort["id"]))
		map_bar.add_child(button)
		effort_buttons[effort["id"]] = button
	# Daneben die Modifier als eigenes Untermenü (ModifiersPanel); Zustand je Ort im Fokus (_mark_modifiers), immer mit
	# Bild (Not-Aus oder Schloss), damit der Knopf beim Wandern über die Orte nicht breiter wird
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	map_bar.add_child(gap)
	modifier_button = UiTheme.button(Lang.t("Modifier"))
	modifier_button.custom_minimum_size = Vector2(0, 22)
	modifier_button.pressed.connect(_open_modifiers)
	modifier_button.focus_entered.connect(_describe_modifiers)
	map_bar.add_child(modifier_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_bar.add_child(spacer)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.custom_minimum_size = Vector2(0, 22)
	back.pressed.connect(func() -> void:
		if pick_mode == "online":
			_show(lobby_panel)
			return
		_back_from_maps())
	map_bar.add_child(back)
	# Mitte: der Kartenbaum mit Postkarten als Vorschau, darunter Model und Schauplatz (je Ebene eine Reihe, Linien von
	# den beiden Eltern zum Kind, gold, sobald das Elternteil geschafft ist). Wie groß die Postkarten sind, rechnet
	# _layout_tree aus dem Platz im Fenster.
	map_body = BoxContainer.new()
	map_body.vertical = true
	map_body.add_theme_constant_override("separation", 6)
	map_body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	maps_panel.add_child(map_body)
	map_tree = Control.new()
	map_tree.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_tree.draw.connect(_draw_tree)
	map_body.add_child(map_tree)
	for level in Maps.TREE.size():
		var ids: Array = Maps.TREE[level]
		for k in ids.size():
			var id: String = ids[k]
			var playable := not Maps.is_planned(id)
			var card := MapCard.new()
			card.setup(Maps.index_of(id) + 1 if playable else 0, Maps.any_map(id))
			if playable:
				card.set_locked(not Unlocks.map_open(id))
				card.set_new(Unlocks.is_new("map:" + id))
			card.picked.connect(_pick_map.bind(card))
			card.focused.connect(_describe_map.bind(card))
			map_tree.add_child(card)
			map_cards.append(card)
	# Darunter (oder daneben, wenn das Fenster niedrig ist) die Tafel mit den Einzelheiten des Models im Fokus, Kante
	# an Kante mit dem Baum. Darunter in zwei Spalten (links Model und Beschreibung, rechts Regel, Endboss, Bestleistung
	# und Effort), daneben untereinander
	map_detail = PanelContainer.new()
	map_detail.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.EDGE, 2, 6))
	map_body.add_child(map_detail)
	map_split = BoxContainer.new()
	map_detail.add_child(map_split)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", DETAIL_SEPARATION)
	map_split.add_child(left)
	map_right = VBoxContainer.new()
	map_right.add_theme_constant_override("separation", DETAIL_SEPARATION)
	map_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_split.add_child(map_right)
	map_head = HFlowContainer.new()
	map_head.add_theme_constant_override("h_separation", 6)
	map_head.add_theme_constant_override("v_separation", 0)
	left.add_child(map_head)
	# Wie der Schauplatz darüber (weiß): Untertitel des Kopfs, klar getrennt von der blassen Beschreibung
	map_role = UiTheme.label("", 13, UiTheme.INK)
	map_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(map_role)
	map_text = UiTheme.label("", 13, UiTheme.MUTED)
	map_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(map_text)
	map_perks = UiTheme.label("", 13, UiTheme.GREEN)
	map_perks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_right.add_child(map_perks)
	map_finale = UiTheme.label("", 13, UiTheme.RED)
	map_finale.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_right.add_child(map_finale)
	map_record = UiTheme.label("", 13, UiTheme.INK)
	map_record.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_right.add_child(map_record)
	map_effort = UiTheme.label("", 13, UiTheme.CYAN)
	map_effort.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Fußzeile: unten in der Tafel, der freie Platz steht zwischen Model und Effort statt unter allem
	map_effort.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_effort.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	map_right.add_child(map_effort)
	_layout_tree()
	# Nach der sicheren Fläche (sie ändert sich mit dem Fenster und dem sicheren Rand), nicht nach dem Fenster
	root.resized.connect(_layout_tree)
	_describe_map(map_cards[0])


## Kartenbaum ins Fenster legen. Ist es hoch genug, steht die Tafel unter dem Baum, genau so breit wie Baum und
## Effort-Leiste, in zwei Spalten und so hoch wie die längste Beschreibung (springt nicht beim Wandern); die
## Postkarten zeigen dann den Ausschnitt, der in der Höhe noch Platz hat. Ist es niedrig (etwa 1920 × 1080 mit Stufe 3,
## also 640 × 360), steht die Tafel rechts neben dem Baum und genauso hoch: in der normalen Schrift, sobald die längste
## Beschreibung hineinpasst (die Tafel wird dafür breiter, die Postkarten nie schmaler als SIDE_MIN_PICTURE), sonst in
## der kleinen. Postkarten immer in Originalpixeln, Ausschnitt aus der Mitte, gerade Maße.
func _layout_tree() -> void:
	if map_tree == null:
		return
	# Platz der sicheren Fläche (Handys: ohne Kamera-Aussparung und Home-Leiste), nicht des ganzen Fensters
	var room := (root.size if root.size.x > 0.0 else get_viewport().get_visible_rect().size) - Vector2(8, 16)
	var rows := Maps.TREE.size()
	var columns: int = (Maps.TREE[0] as Array).size()
	var spare := MapCard.card_size(Vector2.ZERO)
	var margins := map_detail.get_theme_stylebox("panel").get_minimum_size()
	var separation := float(maps_panel.get_theme_constant("separation"))
	var above := map_heading.get_combined_minimum_size().y + map_bar.get_combined_minimum_size().y + 2.0 * separation
	var body_gap := float(map_body.get_theme_constant("separation"))
	# Untereinander: so breit wie möglich, Höhe der Postkarte aus dem Rest
	tree_gap = TREE_GAP
	_detail_style(false)
	var picture := Vector2(_even(minf(Art.POSTCARD.x, floorf((room.x - (columns - 1) * tree_gap.x) / columns - spare.x))), 0)
	var full := columns * (picture.x + spare.x) + (columns - 1) * tree_gap.x
	var detail := _tallest_detail(full - margins.x, true) + margins.y
	var free := room.y - above - body_gap - detail - (rows - 1) * tree_gap.y
	picture.y = floorf(free / rows - spare.y)
	var stacked := picture.y >= MIN_STACKED_PICTURE
	var side_height := 0.0
	if not stacked:
		tree_gap = Vector2(SIDE_GAP, TREE_GAP.y)
		picture.y = _even(clampf(floorf((room.y - above - (rows - 1) * tree_gap.y) / rows - spare.y), 16.0, Art.POSTCARD.y))
		side_height = rows * (picture.y + spare.y) + (rows - 1) * tree_gap.y
		var panel := SIDE_DETAIL
		var regular := false
		while not regular:
			picture.x = _side_picture(room.x - panel - body_gap, columns, spare.x)
			if picture.x < SIDE_MIN_PICTURE:
				break
			full = columns * (picture.x + spare.x) + (columns - 1) * tree_gap.x
			regular = _tallest_detail(room.x - full - body_gap - margins.x, false) + margins.y <= side_height
			panel += 8.0
		if not regular:
			_detail_style(true)
			picture.x = _side_picture(room.x - SIDE_DETAIL - body_gap, columns, spare.x)
			full = columns * (picture.x + spare.x) + (columns - 1) * tree_gap.x
	picture.y = _even(clampf(picture.y, 16.0, Art.POSTCARD.y))
	tree_card = picture + spare
	for level in rows:
		var ids: Array = Maps.TREE[level]
		for k in ids.size():
			var card := map_cards[_card_of(ids[k])]
			card.set_picture_size(picture)
			card.position = _tree_spot(level, k)
	var tree_height := rows * tree_card.y + (rows - 1) * tree_gap.y
	map_tree.custom_minimum_size = Vector2(full, tree_height)
	map_body.vertical = stacked
	map_split.vertical = not stacked
	map_split.add_theme_constant_override("separation", DETAIL_COLUMN_GAP if stacked else DETAIL_SEPARATION)
	var detail_width := full if stacked else room.x - full - body_gap
	map_bar.custom_minimum_size.x = full if stacked else room.x
	_set_detail_width(detail_width - margins.x, stacked)
	map_room = -1.0 if stacked else tree_height - margins.y
	map_detail.custom_minimum_size = Vector2(detail_width,
		(_tallest_detail(detail_width - margins.x, true) + margins.y) if stacked else tree_height)
	if map_shown != null:
		_fill_map_lines(map_shown)
	map_tree.queue_redraw()


## Breite der Postkarten im Baum neben der Tafel, gerade (siehe _even)
func _side_picture(width: float, columns: int, spare_x: float) -> float:
	return _even(minf(Art.POSTCARD.x, floorf((width - (columns - 1) * tree_gap.x) / columns - spare_x)))


## Gerade Größe: Der Ausschnitt aus der Mitte der 128 × 72-Postkarte (STRETCH_KEEP_CENTERED) liegt dann auf ganzen Pixeln
static func _even(value: float) -> float:
	return floorf(value / 2.0) * 2.0


## Breite der Zeilen: in zwei Spalten je die Hälfte (abzüglich Abstand), sonst die ganze
func _set_detail_width(width: float, two_columns: bool) -> void:
	var column := floorf((width - DETAIL_COLUMN_GAP) / 2.0) if two_columns else width
	for line in _detail_lines():
		(line as Label).custom_minimum_size.x = column
	map_head.custom_minimum_size.x = column


func _detail_lines() -> Array:
	return [map_role, map_text, map_perks, map_finale, map_record, map_effort]


## Schrift der Tafel: normal oder klein (neben dem Baum)
func _detail_style(small: bool) -> void:
	detail_small = small
	for line in _detail_lines():
		if small:
			_small_text(line)
		else:
			(line as Label).remove_theme_font_override("font")
			(line as Label).remove_theme_font_size_override("font_size")
			(line as Label).remove_theme_constant_override("line_spacing")
	# Kopf im selben Zeilentakt wie der Rest der Tafel
	map_head.add_theme_constant_override("v_separation", SMALL_LINE_SPACING if small else 0)
	if map_shown != null:
		_fill_map_lines(map_shown)


## Kleine Schrift mit etwas Zeilenabstand (die 8-Pixel-Fassung hat keinen eingebaut)
static func _small_text(label: Label) -> void:
	label.add_theme_font_override("font", Art.small())
	label.add_theme_font_size_override("font_size", Art.small_size())
	label.add_theme_constant_override("line_spacing", SMALL_LINE_SPACING)


## Höhe der Tafel ohne Rand für das Model mit der längsten Beschreibung, bei dieser Breite, in zwei Spalten oder
## untereinander (gerechnet, nicht gemessen: Labels mit Umbruch kennen ihre Höhe erst nach dem nächsten Layout). Mit
## der längsten Effort-Zeile, damit die Tafel beim Wechsel des Efforts nicht wächst.
func _tallest_detail(width: float, two_columns: bool) -> float:
	var tallest := 0.0
	var column := floorf((width - DETAIL_COLUMN_GAP) / 2.0) if two_columns else width
	var effort_line := _tallest_effort_line(column)
	# Gemessen wird der ganze Text, nicht der gekürzte
	var room := map_room
	map_room = -1.0
	for card in map_cards:
		_fill_map_lines(card)
		map_effort.text = effort_line
		var left := _head_height(column) + _lines_height([map_role, map_text], column, true)
		var right := _lines_height([map_perks, map_finale, map_record, map_effort], column, false)
		tallest = maxf(tallest, maxf(left, right) if two_columns else left + DETAIL_SEPARATION + right)
	map_room = room
	if map_shown != null:
		_fill_map_lines(map_shown)
	return ceilf(tallest)


## Höhe einiger Zeilen der Tafel untereinander (ohne leere), mit DETAIL_SEPARATION dazwischen; after_head: es steht
## schon etwas darüber (der Kopf), also auch vor der ersten ein Abstand. Gerechnet wie das Label selbst (DetailFit): Zeilen
## mal Schrifthöhe, nicht die Höhe des Absatzes (die ist in Pixel Operator um ein Drittel niedriger, die Tafel wuchs dann
## beim Wandern).
func _lines_height(labels: Array, width: float, after_head: bool) -> float:
	var height := 0.0
	var first := not after_head
	for line in labels:
		var label := line as Label
		if not label.visible or label.text == "":
			continue
		height += (0.0 if first else float(DETAIL_SEPARATION)) + _text_height(label, label.text, width)
		first = false
	return height


## Höhe, die dieses Label für den Text bei dieser Breite braucht (in seiner Schrift)
func _text_height(label: Label, text: String, width: float) -> float:
	return DetailFit.height_in(text, label.get_theme_font("font"), label.get_theme_font_size("font_size"),
		label.get_theme_constant("line_spacing"), width)


## Die Zeile, die _describe_effort zeigen kann und die bei dieser Breite am höchsten ist (jeder Effort, offen oder gesperrt,
## mit „Ohne Upskilling.“)
func _tallest_effort_line(width: float) -> String:
	var lines: Array = []
	for effort in Efforts.LIST:
		lines.append(_effort_text(str(effort["id"]), true))
	# Dieselbe Zeile erklärt die Modifier: keiner an, alle an oder, je Ort, wie man sie freischaltet
	var all_ids: Array = Modifiers.LIST.map(func(entry: Dictionary) -> String: return entry["id"])
	lines.append(_modifiers_text([], "", true))
	lines.append(_modifiers_text(all_ids, "", true))
	for map in Maps.LIST:
		lines.append(_modifiers_text([], str(map["id"]), false))
	var tallest := ""
	var high := -1.0
	for line in lines:
		var height := _text_height(map_effort, str(line), width)
		if height > high:
			high = height
			tallest = line
	return tallest


## Kopfzeile der Tafel (Model, Schauplatz), bricht wie der HFlowContainer um
func _head_height(width: float) -> float:
	var lines := 1
	var used := 0.0
	var line_height := 0.0
	for child in map_head.get_children():
		var label := child as Label
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		line_height = maxf(line_height, font.get_height(font_size))
		var word := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if used > 0.0 and used + 6.0 + word > width:
			lines += 1
			used = 0.0
		used += (6.0 if used > 0.0 else 0.0) + word
	return lines * line_height + (lines - 1) * map_head.get_theme_constant("v_separation")


## Kein Wort allein in der letzten Zeile: Das letzte Leerzeichen wird geschützt (geschütztes Leerzeichen, hat Pixel
## Operator in allen drei Fassungen), solange die beiden letzten Wörter zusammen kurz sind.
static func _no_widow(text: String) -> String:
	var last := text.rfind(" ")
	if last <= 0 or text.length() - text.rfind(" ", last - 1) > 22:
		return text
	return text.substr(0, last) + char(0xA0) + text.substr(last + 1)


func _tree_width() -> float:
	var count: int = (Maps.TREE[0] as Array).size()
	return count * tree_card.x + (count - 1) * tree_gap.x


## Platz eines Kärtchens: Ebene 1 nebeneinander, darunter jedes mittig unter seinen beiden Eltern.
func _tree_spot(level: int, k: int) -> Vector2:
	var x := k * (tree_card.x + tree_gap.x) + level * (tree_card.x + tree_gap.x) * 0.5
	return Vector2(x, level * (tree_card.y + tree_gap.y)).round()


## Linien im Baum: vom Elternteil ein Stück nach unten, quer, dann hinunter zum Kind; gold, wenn das Elternteil
## geschafft ist (mindestens ein Feierabend).
func _draw_tree() -> void:
	for level in range(1, Maps.TREE.size()):
		var ids: Array = Maps.TREE[level]
		for k in ids.size():
			var child := _tree_spot(level, k) + Vector2(tree_card.x * 0.5, 0)
			for side in 2:
				var parent_id: String = Maps.TREE[level - 1][k + side]
				var parent := _tree_spot(level - 1, k + side) + Vector2(tree_card.x * 0.5, tree_card.y)
				var done := Unlocks.map_won(parent_id)
				var color := UiTheme.GOLD if done else UiTheme.EDGE
				var mid := parent.y + tree_gap.y * 0.5
				map_tree.draw_rect(Rect2(parent.x - 1, parent.y, 2, mid - parent.y), color)
				map_tree.draw_rect(Rect2(minf(parent.x, child.x) - 1, mid - 1, absf(child.x - parent.x) + 2, 2), color)
				map_tree.draw_rect(Rect2(child.x - 1, mid, 2, child.y - mid), color)


## Effort gewählt: merken, wenn er offen ist; sonst sagen, wie man ihn freischaltet.
func _pick_effort(id: String) -> void:
	if not Unlocks.effort_open(id):
		Sfx.play("hurt", 1.3)
		_describe_effort(id)
		return
	Settings.write("effort", id)
	Sfx.play("select")
	_mark_efforts()
	_describe_effort(id)


## Untermenü der Modifier für den Ort im Fokus.
func _open_modifiers() -> void:
	Sfx.play("select")
	var map_id := _shown_map_id()
	_show(modifiers_panel)
	modifiers_panel.open(map_id)


## Zurück in die Kartenwahl: derselbe Ort wie vorher, Fokus auf dem Knopf der Modifier.
func _back_from_modifiers() -> void:
	var shown := map_shown
	_show(maps_panel)
	# Nach dem Fokus, den _show auf die zuletzt gewählte Karte legt
	(func() -> void:
		if shown != null:
			_describe_map(shown)
		modifier_button.grab_focus()).call_deferred()


func _build_modifiers() -> void:
	modifiers_panel = ModifiersPanel.new()
	_centered(modifiers_panel)
	modifiers_panel.back_requested.connect(_back_from_modifiers)


func _describe_modifiers() -> void:
	var map_id := _shown_map_id()
	map_effort.text = _modifiers_text(Modifiers.chosen(), map_id, Modifiers.unlocked(map_id))
	_trim_map_lines()


## Erklärung der Modifier in der Zeile des Efforts: welche an sind und was sie bringen, oder (open falsch) wie man sie auf
## dem Ort freischaltet. Ändert nichts, damit _tallest_effort_line alle durchrechnen kann.
func _modifiers_text(ids: Array, map_id: String, open: bool) -> String:
	var line := ""
	if not open:
		line = Lang.t("Modifier: frei, wenn du %s auf max geschafft hast.") % Maps.place(Maps.get_map(map_id))
	elif ids.is_empty():
		line = Lang.t("Modifier: keiner an. Im Untermenü zuschalten, was die Runde schwerer macht und mehr Token-Cache bringt.")
	else:
		var names := PackedStringArray(ids.map(func(id: Variant) -> String: return Lang.t(Modifiers.get_modifier(str(id))["name"])))
		line = Lang.t("Modifier: %s, %s Token-Cache, nicht in der Bestenliste.") % [Lang.list_separator().join(names), Fmt.percent(Modifiers.bonus(ids))]
	return _no_widow(line)


## Knopf der Modifier: gold, wenn auf dem Ort im Fokus welche gelten, grau mit Schloss, solange er dort gesperrt ist.
func _mark_modifiers() -> void:
	var open := Modifiers.unlocked(_shown_map_id())
	modifier_button.icon = Modifiers.icon(Modifiers.LIST[0]["id"]) if open else Art.icon("schloss")
	if not open:
		modifier_button.add_theme_color_override("font_color", UiTheme.MUTED)
	elif not Modifiers.chosen().is_empty():
		modifier_button.add_theme_color_override("font_color", UiTheme.GOLD)
	else:
		modifier_button.remove_theme_color_override("font_color")


## Ort im Fokus der Kartenwahl, sonst der zuletzt gewählte.
func _shown_map_id() -> String:
	return str(map_shown.map["id"]) if map_shown != null else str(Maps.get_map(str(Settings.read("karte", "buero")))["id"])


## Antwort zum Charakter-Code bei offener Kartenwahl (geladen oder gescheitert): Effort neu markieren und, wenn eine
## Ortskarte den Fokus hat (dort steht der gewählte Effort), die Zeile dazu neu schreiben; ohne Wahl hängt der Effort am
## Stand (Efforts.preset), und die Runde startet mit Efforts.chosen().
func _on_effort_account() -> void:
	if maps_panel == null or not maps_panel.visible or effort_buttons.is_empty():
		return
	_mark_efforts()
	if map_shown != null and get_viewport().gui_get_focus_owner() is MapCard:
		_describe_effort(Efforts.chosen())


## Der gewählte Effort in Gold, gesperrte grau mit Schloss.
func _mark_efforts() -> void:
	var chosen := Efforts.chosen()
	for id in effort_buttons:
		var button: Button = effort_buttons[id]
		button.icon = null if Unlocks.effort_open(id) else Art.icon("schloss")
		if id == chosen:
			button.add_theme_color_override("font_color", UiTheme.GOLD)
		elif not Unlocks.effort_open(id):
			button.add_theme_color_override("font_color", UiTheme.MUTED)
		else:
			button.remove_theme_color_override("font_color")


## Zeile über den Effort in der Tafel der Kartenwahl, dazu der Hinweis, wenn ohne Weiterbildung gespielt wird.
func _describe_effort(id: String) -> void:
	map_effort.text = _effort_text(id, not Profile.training_on())
	_trim_map_lines()


## Der Text dazu (ändert nichts, damit _tallest_effort_line alle durchrechnen kann); note: mit „Ohne Upskilling.“ dahinter
func _effort_text(id: String, note: bool) -> String:
	var effort := Efforts.get_effort(id)
	var line := Unlocks.effort_hint(id) if not Unlocks.effort_open(id) else \
		Lang.t("Effort %s: %s") % [Lang.t(effort["name"]), Lang.t(effort["text"])]
	if note:
		line += " " + Lang.t("Ohne Upskilling.")
	return _no_widow(line.substr(0, 1).to_upper() + line.substr(1))


## Füllt die Tafel mit Model, Schauplatz, Beschreibung, Besonderheiten, Endboss und eigener Bestleistung.
## Platz des Kärtchens eines Models in map_cards.
func _card_of(id: String) -> int:
	for k in map_cards.size():
		if map_cards[k].map["id"] == id:
			return k
	return 0


## Einzelheiten des Models im Fokus; leere Zeilen (etwa die Bestleistung bei gesperrten) fallen weg, damit die Tafel
## auch in 640 × 360 Platz hat.
func _describe_map(card: MapCard) -> void:
	map_shown = card
	_mark_modifiers()
	if not card.locked:
		Unlocks.mark_seen("map:" + str(card.map["id"]))
	_fill_map_lines(card)


func _fill_map_lines(card: MapCard) -> void:
	_fill_map_text(card)
	for line in [map_text, map_perks, map_finale, map_record]:
		line.text = _no_widow(line.text)
	for line in [map_perks, map_finale, map_record]:
		line.visible = line.text != ""
	_trim_map_lines()


## Neben dem Baum ist die Tafel so hoch wie der Baum und wächst nie (map_room), sonst rückte beim Wandern alles in der
## Mitte mit. Braucht der Text der Karte im Fokus mehr Platz (nur in den kleinsten Fenstern, bei Karten mit langen
## Regeln), werden Zeilen von unten nach oben gekürzt und enden mit „…“: erst die Beschreibung, dann Kartenregel,
## Bestleistung, Endboss, zuletzt der Effort; jede behält mindestens eine Zeile.
func _trim_map_lines() -> void:
	var order: Array = [map_text, map_perks, map_record, map_finale, map_effort]
	for line in _detail_lines():
		(line as Label).text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		(line as Label).custom_minimum_size.y = 0.0
	if map_room < 0.0:
		return
	var width := map_text.custom_minimum_size.x
	var wanted := {}
	for line in order:
		var label := line as Label
		wanted[label] = DetailFit.line_count(label.text, label.get_theme_font("font"), label.get_theme_font_size("font_size"),
			width) if label.visible and label.text != "" else 0
	var counts := wanted.duplicate()
	var fixed := _head_height(width) + DETAIL_SEPARATION + _text_height(map_role, map_role.text, width)
	while true:
		var total := fixed
		for line in order:
			var label := line as Label
			if counts[label] > 0:
				total += DETAIL_SEPARATION + DetailFit.lines_height(counts[label], label.get_theme_font("font"),
					label.get_theme_font_size("font_size"), label.get_theme_constant("line_spacing"))
		var cut: Label = null
		for line in order:
			if total > map_room and counts[line] > 1 and cut == null:
				cut = line
		if cut == null:
			break
		counts[cut] -= 1
	for line in order:
		var label := line as Label
		if counts[label] < wanted[label]:
			DetailFit.make_fixed(label)
			label.custom_minimum_size.y = DetailFit.lines_height(counts[label], label.get_theme_font("font"),
				label.get_theme_font_size("font_size"), label.get_theme_constant("line_spacing"))


func _fill_map_text(card: MapCard) -> void:
	var map := card.map
	var id: String = map["id"]
	for child in map_head.get_children():
		map_head.remove_child(child)
		child.queue_free()
	map_head.add_child(UiTheme.label(Maps.place(map), 13, UiTheme.GOLD, true))
	map_role.text = Lang.t(map["role"])
	if detail_small:
		for child in map_head.get_children():
			_small_text(child)
	map_text.text = Lang.t(map["text"])
	_describe_effort(Efforts.chosen())
	if card.planned:
		# Noch nicht gebaut: Kartenregel, Endboss um 17 Uhr, wie viel zäher, und welche Eltern es freischalten
		var parents := PackedStringArray()
		for parent in Maps.tree_parents(id):
			var done := Unlocks.map_won(parent)
			parents.append(Lang.t("%s (geschafft)") % Maps.place(Maps.any_map(parent)) if done
				else Maps.place(Maps.any_map(parent)))
		var tough := "×%.1f" % Maps.LEVEL_HP[Maps.tree_level(id)]
		map_perks.text = Lang.t("Kartenregel: %s") % Lang.t(map["rule"])
		map_finale.text = Lang.t("Endboss um 17 Uhr: %s · Gegner mit %s Leben") % [Lang.t(map["boss"]),
			tough if Lang.point_numbers() else tough.replace(".", ",")]
		# Wie Unlocks.tree_ready: beide Eltern und die Mindestzahl Runden der Ebene (TREE_EARLIEST)
		var rounds := Unlocks.runs_needed(id)
		if map.get("teaser", "") == "glitch":
			map_record.text = Lang.t("In Arbeit, Rendering … 4 %%. Freischalten: Feierabend in %s und %s, ab Runde %d.") % [
				parents[0], parents[1], rounds]
		else:
			map_record.text = Lang.t("In Arbeit. Freischalten: Feierabend in %s und %s, ab Runde %d.") % [parents[0],
				parents[1], rounds]
		return
	# finale_info: auch der Probelauf, solange der Endboss einer Karte noch gebaut wird (Handelssaal, Teil 1)
	var finale: Dictionary = Bosses.finale_info(Maps.finale(id))
	var boss_name := Lang.t(EnemyTypes.TYPES[int(finale["kind"])]["name"])
	if Maps.has_duty(id):
		# Ab Ebene 2: Pflichttermin um 17 Uhr, die Gegner zäher (wie bei den geplanten)
		var tough := "×%.1f" % Maps.LEVEL_HP[Maps.tree_level(id)]
		map_finale.text = Lang.t("Endboss um 17 Uhr: %s · Gegner mit %s Leben") % [boss_name,
			tough if Lang.point_numbers() else tough.replace(".", ",")]
	else:
		map_finale.text = Lang.t("Endboss um 16 Uhr: %s") % boss_name
	if card.locked:
		map_perks.text = Unlocks.map_hint(id)
		map_record.text = ""
		return
	var perks: Array = map["perks"]
	# Mit „ · “ wie die Werte der Figuren (Lang.item_separator): Jeder Vorteil beginnt groß („Gegner +50 % Leben · Mehr
	# Hedgefonds-Manager“), hinter einem Komma stand das falsch, und manche haben selbst ein Komma oder 、.
	map_perks.text = Lang.t("Keine Besonderheiten") if perks.is_empty() else \
		Lang.item_separator().join(PackedStringArray(perks.map(func(p: String) -> String: return Lang.t(p))))
	map_record.text = Records.detail_line(id)


func _build_board() -> void:
	board_panel = PanelContainer.new()
	board_panel.custom_minimum_size = Vector2(460, 0)
	_centered(board_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	board_panel.add_child(list)
	# Überschrift links, rechts daneben der Umschalter der Liste (_build_modes): eine Zeile weniger, damit zehn Plätze
	# mit Pixel Operator (16er-Zeilen) in 360 Pixel Höhe passen
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	list.add_child(head)
	var title := UiTheme.heading(Lang.t("Bestenliste"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	# Je Karte eine eigene Liste, umschalten mit den Knöpfen oder links und rechts
	var switch := HBoxContainer.new()
	switch.alignment = BoxContainer.ALIGNMENT_CENTER
	switch.add_theme_constant_override("separation", 8)
	list.add_child(switch)
	var previous := UiTheme.button("‹")
	previous.custom_minimum_size = Vector2(28, 0)
	previous.pressed.connect(_switch_board.bind(-1))
	switch.add_child(previous)
	board_map_label = UiTheme.label("", 13, UiTheme.GOLD, true)
	board_map_label.custom_minimum_size = Vector2(260, 0)
	board_map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	switch.add_child(board_map_label)
	var following := UiTheme.button("›")
	following.custom_minimum_size = Vector2(28, 0)
	following.pressed.connect(_switch_board.bind(1))
	switch.add_child(following)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	# Unter Steam steht der Steam-Name in der Liste, ein Spitzname braucht es nicht
	name_row.visible = not Leaderboard.on_steam()
	list.add_child(name_row)
	name_row.add_child(UiTheme.label(Lang.t("Spitzname:"), 13, UiTheme.MUTED))
	name_edit = UiTheme.line_edit()
	KeyboardLift.watch(name_edit)
	name_edit.max_length = Leaderboard.NAME_LENGTH
	name_edit.placeholder_text = Lang.t("Dein Name in der Liste")
	name_edit.text = Leaderboard.nickname()
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(_text: String) -> void: _save_name())
	name_row.add_child(name_edit)
	var save := UiTheme.button(Lang.t("Speichern"))
	save.pressed.connect(_save_name)
	name_row.add_child(save)
	PadKeyboard.watch(name_edit, save)
	board_grid = GridContainer.new()
	board_grid.columns = 6
	board_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	board_grid.add_theme_constant_override("h_separation", 10)
	board_grid.add_theme_constant_override("v_separation", 0)
	list.add_child(board_grid)
	board_status = UiTheme.label("", 13, UiTheme.MUTED)
	board_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(board_status)
	# Unten der Schalter für die Rundenstatistik (RunLog) neben Zurück, damit die Liste mit zehn Plätzen
	# weiter auf 360 Pixel Höhe passt
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	list.add_child(bottom)
	stats_button = UiTheme.button("")
	stats_button.tooltip_text = Lang.t("Anonyme Rundenstatistik (ohne Namen, ohne IP-Adresse) hilft beim Abstimmen.")
	stats_button.pressed.connect(func() -> void:
		RunLog.set_enabled(not RunLog.enabled())
		Sfx.play("select")
		_label_stats())
	bottom.add_child(stats_button)
	# Im Presse-Modus gibt es keine Rundenstatistik (RunLog.enabled)
	stats_button.visible = not Presse.aktiv()
	_label_stats()
	board_back = UiTheme.button(Lang.t("Zurück"))
	board_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_back.pressed.connect(func() -> void: _show(menu))
	bottom.add_child(board_back)


func _label_stats() -> void:
	stats_button.text = Lang.t("Anonyme Statistik: an") if RunLog.enabled() else Lang.t("Anonyme Statistik: aus")


## Steam-Fassung (seit 0.27.3, wie bis 0.17.15 überall): einmal fragen, bevor die Rundenstatistik etwas misst, speichert
## oder sendet: was sie schickt, wofür, was nicht, wo man es ändert und wo die Datenschutzerklärung steht. Nichts ist
## vorausgewählt (ein reflexhaftes Enter oder A wählt nichts): Den Fokus hat erst die Tafel selbst, mit Pfeilen oder
## Stick kommt man auf die Knöpfe. Beide Antworten führen ins Menü. Escape oder B schließt die Tafel ohne Antwort: Dann
## bleibt alles aus, und sie fragt beim nächsten Start wieder.
func _build_consent() -> void:
	consent_panel = PanelContainer.new()
	consent_panel.focus_mode = Control.FOCUS_ALL
	consent_panel.custom_minimum_size = Vector2(440, 0)
	_centered(consent_panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	consent_panel.add_child(list)
	var title := UiTheme.label(Lang.t("Hilfst du beim Abstimmen?"), 26, UiTheme.GOLD, true, 6)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(title)
	var text := UiTheme.label(Lang.t("Am Ende jeder Runde kann das Spiel anonym schicken, wie sie lief: Figur, Ort, Effort, Stufe und Leben je Minute, Ausrüstung, wie gelaufen, ausgewichen und gesammelt wurde und woran die Runde scheiterte. Damit stimmen wir die Schwierigkeit ab und bringen einem Test-Bot bei, wie Menschen spielen. Dafür legt das Spiel eine zufällige Kennung an. Keine Namen, kein Steam-Konto, keine IP-Adresse. Jederzeit änderbar unter Bestenliste."), 13, UiTheme.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(420, 0)
	list.add_child(text)
	var privacy := UiTheme.label(Lang.t("Datenschutz: %s") % RunLog.PRIVACY_URL, 13, UiTheme.MUTED)
	privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(privacy)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	list.add_child(buttons)
	consent_yes = UiTheme.button(Lang.t("Ja, gern"))
	consent_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	consent_yes.pressed.connect(func() -> void: _answer_consent(true))
	buttons.add_child(consent_yes)
	consent_no = UiTheme.button(Lang.t("Nein, danke"))
	consent_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	consent_no.pressed.connect(func() -> void: _answer_consent(false))
	buttons.add_child(consent_no)
	# Von der Tafel aus: links und oben Ja, rechts und unten Nein
	for side in [SIDE_LEFT, SIDE_TOP]:
		consent_panel.set_focus_neighbor(side, consent_panel.get_path_to(consent_yes))
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		consent_panel.set_focus_neighbor(side, consent_panel.get_path_to(consent_no))


func _answer_consent(value: bool) -> void:
	RunLog.set_enabled(value)
	Sfx.play("select")
	_label_stats()
	_show_start()


## „Turbo frei!“ als letztes über allem (auch über Token-Cache und „Alles entsperren“); danach wieder Spielen im Fokus.
func _build_turbo_free() -> void:
	turbo_free_panel = TurboFreePanel.new()
	root.add_child(turbo_free_panel)
	turbo_free_panel.closed.connect(func() -> void:
		if menu.visible:
			play_button.grab_focus())


## Firmen-Tafel; den Knopf mit dem Namen der aktiven Firma legt _build_menu neben den Untertitel.
func _build_companies() -> void:
	companies_panel = CompaniesPanel.new()
	_centered(companies_panel)
	companies_panel.back_requested.connect(func() -> void: _show(menu))
	companies_panel.changed.connect(_company_changed)
	_mark_company()


## Oben rechts, in der Ecke gegenüber von „Alles entsperren“: neben dem Schriftzug ist dort Platz für die Zahl (test_title_menu).
func _build_token_counter() -> void:
	token_counter = TokenCounter.new()
	token_counter.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	token_counter.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	token_counter.offset_left = -136.0
	token_counter.offset_right = -4.0
	token_counter.offset_top = 4.0
	root.add_child(token_counter)
	# Gekauft, Runde verbucht, Code geladen: gleich der neue Stand
	if Profile.main != null:
		Profile.main.changed.connect(token_counter.refresh)
		# Code geladen oder Wechsel gescheitert: Die Vorauswahl des Efforts kann sich ändern (Efforts.preset), die
		# Kartenwahl zeigt sie gleich
		Profile.main.changed.connect(_on_effort_account)
		Profile.main.failed.connect(_on_effort_account.unbind(1))


func _mark_company() -> void:
	var title := Companies.name_of()
	company_button.text = Lang.t("Firma: %s") % (title if title != "" else Lang.t("ohne Namen"))


## Andere Firma (gewechselt, gegründet, gelöscht) oder neuer Name: Knopf und alles, was im Menü vom Stand abhängt.
func _company_changed() -> void:
	# Das laufende Stück hat die Firma vielleicht noch nicht freigespielt: dann das erste (immer offen)
	if not Unlocks.vibe_open(Sfx.music_track()):
		Sfx.set_music_track(MusicIndex.TRACKS.keys()[0])
	_mark_company()
	_mark_menu()
	vibes_button.text = Sfx.music_label()
	record_label.text = _record_text()


## Bestleistung unter den Knöpfen: auf der zuletzt gewählten Karte (je Firma)
func _record_text() -> String:
	return Records.menu_line(Maps.get_map(str(Settings.read("karte", "buero"))))


func _build_character() -> void:
	character_panel = CharacterPanel.new()
	_centered(character_panel)
	character_panel.continue_requested.connect(func() -> void: _show(maps_panel))
	character_panel.back_requested.connect(_back_from_character)


func _back_from_character() -> void:
	chosen_heroes.pop_back()
	_show(heroes_panel)


## Zurück von der Kartenwahl: allein zum Charakterbildschirm, im Koop zur Figurenwahl des letzten Spielers.
func _back_from_maps() -> void:
	if team_size == 1 and chosen_heroes.size() == 1:
		_show(character_panel)
		character_panel.open(str(chosen_heroes[0]))
		return
	chosen_heroes.pop_back()
	_show(heroes_panel)


func _build_help() -> void:
	help = PanelContainer.new()
	# Seit der Schrift von 0.17.12 war die Tafel mit 441 Pixeln höher als das Bild (360), die Knöpfe unten lagen außerhalb;
	# mit der Zeile zur Karte (0.32) wären es 488. Deshalb 560 statt 440 breit, mit der engen Schrift der Tastentafel (Zeilen
	# 18 statt 22 hoch) und die Knöpfe oben neben der Überschrift (wie in „Tasten belegen“).
	help.custom_minimum_size = Vector2(560, 0)
	_centered(help)
	var help_list := VBoxContainer.new()
	help_list.add_theme_constant_override("separation", 6)
	help.add_child(help_list)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	help_list.add_child(head)
	var heading := UiTheme.heading(Lang.t("Steuerung"))
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	help_controls = UiTheme.button(Lang.t("Tasten belegen"))
	help_controls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	help_controls.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(controls_panel)
		controls_panel.open())
	head.add_child(help_controls)
	var back := UiTheme.button(Lang.t("Zurück"))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_back_to_settings)
	head.add_child(back)
	help_text = UiTheme.label("", 13, UiTheme.INK)
	var tight := ControlsPanel.tight_font()
	if tight != null:
		help_text.add_theme_font_override("font", tight)
	help_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Etwas Luft zwischen den Punkten, damit Folgezeilen nicht wie neue Punkte aussehen
	help_text.add_theme_constant_override("paragraph_spacing", 3)
	help_list.add_child(help_text)


func _sparkle() -> TextureRect:
	var texture := AtlasTexture.new()
	texture.atlas = Art.ITEMS
	texture.region = Art.item_rect("token_l0")
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = Vector2(32, 32)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return rect


## Zeigt eine der Ansichten (Menü, Figurenwahl, Kartenwahl, Bestenliste, Steuerung) und setzt den
## Fokus.
func _show(view: Control) -> void:
	if view == achievements_panel and achievement_cells.is_empty():
		_build_achievements_content()
	if view == skills_panel and not skills_built:
		_build_skills_content()
	for each in [menu, coop_panel, lobby_panel, heroes_panel, maps_panel, board_panel, help, skills_panel, achievements_panel,
			vibes_panel, licenses_panel, language_panel, daily_panel, home_panel, encyclopedia_panel,
			controls_panel, consent_panel, companies_panel, character_panel, modifiers_panel, settings_panel]:
		each.visible = each == view
	# „Turbo frei!“ liegt über dem Menü und geht mit ihm
	if turbo_free_panel != null and view != menu:
		turbo_free_panel.close()
	version_label.visible = view == menu
	credit_label.visible = view == menu
	_footer_hint()
	token_counter.visible = view == menu
	if unlock_all_button != null:
		unlock_all_button.visible = view == menu
	if press_note != null:
		press_note.visible = view == menu
	match view:
		menu:
			_mark_menu()
			play_button.call_deferred("grab_focus")
			# Der Turbo ist frei (erster Feierabend): einmal je Firma das Fenster mit dem PC, der verrückt spielt
			if turbo_free_panel != null and not turbo_free_panel.visible and TurboFreePanel.due():
				turbo_free_panel.open()
		consent_panel:
			consent_panel.call_deferred("grab_focus")
		settings_panel:
			_mark_vibes()
			(settings_from if settings_from != null else settings_first).call_deferred("grab_focus")
		daily_panel:
			daily_panel.open()
		heroes_panel:
			_title_for_pick()
			for card in cards:
				if not card.is_random():
					card.set_locked(not Unlocks.hero_open(card.hero["id"]))
					card.set_new(Unlocks.is_new("hero:" + str(card.hero["id"])))
			_layout_heroes()
			var last := str(Characters.get_hero(str(Settings.read(_hero_setting(chosen_heroes.size()), ["marius", "frank", "chris", "anouk"][mini(chosen_heroes.size(), 3)])))["id"])
			var index := 0
			for k in cards.size():
				if cards[k].hero["id"] == last and not cards[k].locked:
					index = k
			# Ausgewählt ist die zuletzt gespielte Figur, der Fokus steht auf Weiter (wie in der Waffenwahl)
			_choose_hero(cards[index], false, true)
			_follow_card(cards[index])
			hero_next.call_deferred("grab_focus")
		coop_panel:
			coop_first.call_deferred("grab_focus")
		vibes_panel:
			_fit_vibes()
			_fill_vibes()
			_vibes_keys_hint()
			(vibes_tracks[Sfx.music_track()] as Button).call_deferred("grab_focus")
		language_panel:
			(language_buttons[Lang.code()] as Button).call_deferred("grab_focus")
		licenses_panel:
			_fill_licenses()
			licenses_text.scroll_to_line(0)
			licenses_text.call_deferred("grab_focus")
		achievements_panel:
			_fill_achievements()
			_fit_achievements()
			achievements_detail.text = Lang.t("Erfolge gibt es für Figuren, Orte, Bosse, Waffen, Koop und mehr.")
			achievement_cells[0].call_deferred("grab_focus")
		skills_panel:
			if Profile.main != null:
				Profile.main.refresh()
			_fill_skills()
			_show_part(skills_part)
			(weapon_cards[0] if skills_part == "beschaffung" else skill_cards[0]).call_deferred("grab_focus")
		lobby_panel:
			(lobby_start if lobby_start.visible else lobby_hero_button).call_deferred("grab_focus")
		maps_panel:
			for card in map_cards:
				if not card.planned:
					card.set_locked(not Unlocks.map_open(card.map["id"]))
					card.set_new(Unlocks.is_new("map:" + str(card.map["id"])))
			map_tree.queue_redraw()
			_mark_efforts()
			# Online wählt der Gastgeber nur Ort und Effort (Koop-Server), Modifier gibt es dort nicht
			modifier_button.visible = pick_mode != "online"
			_mark_modifiers()
			var index := _card_of(Maps.get_map(str(Settings.read("karte", "buero")))["id"])
			if map_cards[index].locked:
				index = 0
			map_cards[index].call_deferred("grab_focus")
		board_panel:
			board_map = Maps.index_of(str(Settings.read("karte", "buero")))
			_load_board()
			if name_edit.text == "" and not Leaderboard.on_steam():
				name_edit.call_deferred("grab_focus")
			else:
				board_back.call_deferred("grab_focus")
		help:
			_refresh_prompts()
			help_controls.call_deferred("grab_focus")


## Figur gewählt (beim Würfel eine zufällige); im Koop ist dann der nächste Spieler dran, zuletzt
## geht es zur Kartenwahl.
func _pick_card(card: HeroCard) -> void:
	var id: String = card.hero["id"]
	if card.locked:
		Sfx.play("hurt", 1.3)
		_describe(card)
		return
	if card.is_random():
		var open := Characters.playable().filter(func(hero: Dictionary) -> bool: return Unlocks.hero_open(hero["id"]))
		id = open[randi() % open.size()]["id"]
	else:
		Settings.write(_hero_setting(chosen_heroes.size()), id)
	Sfx.play("select")
	if pick_mode == "online":
		koop.choose_hero(id)
		_show(lobby_panel)
		return
	chosen_heroes.append(id)
	if chosen_heroes.size() < team_size:
		_show(heroes_panel)
	elif team_size == 1:
		# Allein: erst der Charakterbildschirm (Startwaffe), dann die Karte
		_show(character_panel)
		character_panel.open(id)
	else:
		_show(maps_panel)


func _pick_map(card: MapCard) -> void:
	if card.locked:
		Sfx.play("hurt", 1.3)
		_describe_map(card)
		return
	Settings.write("karte", card.map["id"])
	Sfx.play("select")
	if pick_mode == "online":
		koop.choose_map(card.map["id"], Efforts.chosen())
		_show(lobby_panel)
		return
	play_requested.emit(chosen_heroes.duplicate(), card.map["id"])


func _switch_board(step: int) -> void:
	board_map = posmod(board_map + step, Maps.LIST.size())
	Sfx.play("select", 0.9)
	_load_board()


func _load_board() -> void:
	if board_mode != "":
		_load_board_mode()
		return
	var map: Dictionary = Maps.LIST[board_map]
	board_map_label.text = Maps.label(map)
	board_status.text = Lang.t("Lädt …")
	_fill_board([])
	_board_request = board.fetch(map["id"])


func _save_name() -> void:
	var clean := Leaderboard.clean_name(name_edit.text)
	name_edit.text = clean
	Settings.write("spitzname", clean)
	board_status.text = Lang.t("Spitzname gespeichert.") if clean != "" else Lang.t("Spitzname gelöscht.")
	Sfx.play("select")


func _show_board(entries: Array, _place: int, total: int, _kind: String, _map_place: int, request: int) -> void:
	# Nur die zuletzt geladene Liste (beim schnellen Umschalten von Ort oder Liste antworten ältere später)
	if request != _board_request:
		return
	_fill_board(entries)
	if entries.is_empty():
		board_status.text = Lang.t("Noch keine Einträge. Spiel eine Runde!")
	else:
		board_status.text = Lang.t("1 Runde eingetragen") if total == 1 else Lang.t("%d Runden eingetragen") % total


func _fill_board(entries: Array) -> void:
	for child in board_grid.get_children():
		board_grid.remove_child(child)
		child.queue_free()
	for header in ["#", "Name", "Figur", "Bis", "Stufe", "Erledigt"]:
		board_grid.add_child(UiTheme.label(Lang.t(header), 13, UiTheme.MUTED, true))
	var mine := (str(SteamBridge.steam.call("getPersonaName")) if Leaderboard.on_steam() else Leaderboard.nickname()).to_lower()
	for k in mini(entries.size(), BOARD_ROWS):
		var entry: Dictionary = entries[k]
		var own: bool = mine != "" and str(entry.get("name", "")).to_lower() == mine
		var color := UiTheme.GOLD if own else UiTheme.INK
		board_grid.add_child(UiTheme.label(str(k + 1), 13, color))
		board_grid.add_child(UiTheme.label(str(entry.get("name", "")), 13, color))
		board_grid.add_child(UiTheme.label(str(Characters.get_hero(str(entry.get("figur", "")))["name"]), 13, color))
		var won: bool = entry.get("feierabend", false)
		board_grid.add_child(UiTheme.label(Fmt.clock(float(entry.get("zeit", 0))), 13, UiTheme.GREEN if won else color))
		board_grid.add_child(UiTheme.label(str(int(entry.get("stufe", 0))), 13, color))
		board_grid.add_child(UiTheme.label(Fmt.integer(float(entry.get("erledigt", 0))), 13, color))
	# Zahlen rechtsbündig unter ihrer Überschrift (#, Stufe, Erledigt)
	for i in board_grid.get_child_count():
		if i % 6 in [0, 4, 5]:
			(board_grid.get_child(i) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _process(delta: float) -> void:
	time += delta
	# Nur, was zu sehen ist, und die Figuren im Menü nur, wenn ihr Schritt wechselt (achtmal je Sekunde)
	var step := int(time * 8.0) & 3
	if menu.visible and step != lineup_step:
		lineup_step = step
		for entry in lineup:
			var figure: TextureRect = entry[0]
			var texture: AtlasTexture = figure.texture
			var source: Texture2D = entry[1]
			if int(entry[2]) < 0:
				texture.region = Rect2((2 + step) * 24, 0, 24, source.get_height())
			else:
				texture.region = Rect2(step * 24, int(entry[2]) * 32, 24, 32)
	if heroes_panel.visible:
		for card in cards:
			card.animate(time)
	if maps_panel.visible:
		for card in map_cards:
			if card.teaser != "":
				card.animate(time)
	if licenses_panel.visible:
		_scroll_licenses(delta)


## Der rechte Stick (jedes Gamepad) scrollt die Lizenzen fließend, wie in der Enzyklopädie.
func _scroll_licenses(delta: float) -> void:
	var push := 0.0
	for device in Input.get_connected_joypads():
		var value := Input.get_joy_axis(device, JOY_AXIS_RIGHT_Y)
		if absf(value) > absf(push):
			push = value
	if absf(push) < LICENSE_STICK_DEAD:
		_licenses_rest = 0.0
		return
	_licenses_rest += push * LICENSE_STICK_SPEED * delta
	var whole := int(_licenses_rest)
	_licenses_rest -= whole
	licenses_text.get_v_scroll_bar().value += whole


func _unhandled_input(event: InputEvent) -> void:
	if menu.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if pick_mode == "online" and (heroes_panel.visible or maps_panel.visible):
			_show(lobby_panel)
		elif lobby_panel.visible:
			_leave_online()
			_show(coop_panel)
		elif coop_panel.visible:
			_back_from_coop()
		elif modifiers_panel.visible:
			_back_from_modifiers()
		elif maps_panel.visible:
			_back_from_maps()
		elif character_panel.visible:
			_back_from_character()
		elif companies_panel.visible and companies_panel.name_view.visible and companies_panel.mode != "erste":
			companies_panel.show_list()
		elif skills_panel.visible and buy_button != null and buy_button.has_focus() and skills_chosen != null:
			# Von Kaufen zurück zur ausgewählten Karte (zwei Schritte mit Tastatur und Gamepad)
			skills_chosen.grab_focus()
		elif settings_panel.visible:
			_back_from_settings()
		elif help.visible or language_panel.visible or vibes_panel.visible or licenses_panel.visible or home_panel.visible:
			_back_to_settings()
		else:
			_show(menu)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if heroes_panel.visible and key >= KEY_0 and key <= KEY_9:
			# 1 bis 9 für die ersten Karten, 0 für die zehnte
			var index := 9 if key == KEY_0 else key - KEY_1
			if index < cards.size():
				get_viewport().set_input_as_handled()
				_pick_card(cards[index])
		elif maps_panel.visible and key >= KEY_0 and key <= KEY_9:
			# Wie bei den Figuren: 0 für die zehnte Karte (die Singularität)
			var index := 9 if key == KEY_0 else key - KEY_1
			if index < Maps.LIST.size():
				get_viewport().set_input_as_handled()
				_pick_map(map_cards[_card_of(Maps.LIST[index]["id"])])


## Links und rechts blättern in der Bestenliste durch die Karten, bevor die Knöpfe den Fokus
## weiterreichen; im Namensfeld bleiben die Pfeile beim Text, auf der Bildschirmtastatur (PadKeyboard) wählen sie Tasten.
func _input(event: InputEvent) -> void:
	if not board_panel.visible or name_edit.has_focus() or PadKeyboard.is_open():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		_switch_board(-1 if event.is_action_pressed("ui_left") else 1)


# ---------------------------------------------------------------------------
# Tagesauftrag und die Listen für Überstunden und Tagesauftrag in der Bestenliste

## Knopf im Menü gleich neben Spielen.
func _daily_button() -> Button:
	var button := UiTheme.button(Lang.t("Tagesauftrag"))
	button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(daily_panel))
	return button


## Ansicht des Tagesauftrags und unter der Überschrift der Bestenliste der Umschalter zwischen den Listen.
func _build_modes() -> void:
	daily_panel = DailyPanel.new()
	_centered(daily_panel)
	daily_panel.start_requested.connect(func(day: Dictionary) -> void: daily_requested.emit(day))
	daily_panel.back_requested.connect(func() -> void: _show(menu))
	board_mode_button = UiTheme.button("")
	board_mode_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	board_mode_button.pressed.connect(func() -> void:
		var modes := ["", "ueberstunden", "tag"]
		board_mode = modes[(modes.find(board_mode) + 1) % modes.size()]
		_label_board_mode()
		board_map_label.get_parent().visible = board_mode != "tag"
		Sfx.play("select", 0.9)
		_load_board())
	var head: HBoxContainer = board_panel.get_child(0).get_child(0)
	head.add_child(board_mode_button)
	_label_board_mode()


func _label_board_mode() -> void:
	match board_mode:
		"ueberstunden":
			board_mode_button.text = Lang.t("Liste: Überstunden")
		"tag":
			board_mode_button.text = Lang.t("Liste: Tagesauftrag %s") % Daily.date_label(Daily.today_key())
		_:
			board_mode_button.text = Lang.t("Liste: Feierabend")


## Bestenliste der Überstunden (je Model, mit den Pfeilen umschalten; „Bis“ ist die Uhrzeit am Ende) oder des
## Tagesauftrags von heute.
func _load_board_mode() -> void:
	board_status.text = Lang.t("Lädt …")
	_fill_board([])
	if board_mode == "tag":
		_board_request = board.fetch_daily(Daily.today())
		return
	var map: Dictionary = Maps.LIST[board_map]
	board_map_label.text = Maps.label(map)
	_board_request = board.fetch_overtime(map["id"])


# ---------------------------------------------------------------------------
# Enzyklopädie: alles aus dem Spiel zum Nachschlagen (EncyclopediaPanel, dieselben Daten wie die Infoseite)

var encyclopedia_panel: EncyclopediaPanel


## Knopf im Menü gleich neben der Bestenliste.
func _encyclopedia_button() -> Button:
	var button := UiTheme.button(Lang.t("Enzyklopädie"))
	button.pressed.connect(func() -> void:
		Sfx.play("select")
		_show(encyclopedia_panel)
		encyclopedia_panel.open())
	return button


## Tasten belegen (aus der Steuerung); Zurück führt dorthin, Änderungen schreiben die Hinweise neu.
func _build_controls() -> void:
	controls_panel = ControlsPanel.new()
	root.add_child(controls_panel)
	controls_panel.back_requested.connect(func() -> void: _show(help))
	controls_panel.changed.connect(_refresh_prompts)


## Über das ganze Fenster (auf Handys im sicheren Bereich wie alles hier); Zurück führt ins Menü.
func _build_encyclopedia() -> void:
	encyclopedia_panel = EncyclopediaPanel.new()
	root.add_child(encyclopedia_panel)
	encyclopedia_panel.back_requested.connect(func() -> void: _show(menu))
