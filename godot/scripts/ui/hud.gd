class_name Hud
extends CanvasLayer
## Anzeige über dem Spiel: Tokens als Leiste oben mit der Stufe, die Uhrzeit im Büro, erledigte
## Finance Bros und gesammelte Tokens, Waffen und Gegenstände (im Koop je Figur ein Block in ihrer
## Farbe; im Investitionsstopp des Aufsichtsrats blinkt die betroffene Waffe rot und liegt dann still), das
## Leben des Bosses (beim Aufsichtsrat aller Köpfe zusammen), unter der Uhr das Model, Ansagen, und die Fenster
## für Stufe, Koffer, Pause und Ende. Unten links die Minimap mit seltenen Funden (Minimap), daneben in jeder Runde an
## einem Gerät der Turbo-Knopf wie vorn an alten PCs („TURBO“ mit Leuchte, TurboPanel.dress): frei (nach dem ersten
## Feierabend) öffnet er die Warnung (TurboPanel), danach brennt die Leuchte; vorher steht er grau da, und ein Druck
## zeigt darüber kurz, wie man ihn freischaltet (show_turbo_hint). Unten rechts ein kleiner Musik-Player (Stück, zurück
## und weiter, an den Knöpfen die Tasten), der kurz aufleuchtet, wenn ein neues Stück kommt.
## Auf Touchgeräten steuert ein Daumenstick die erste Figur (irgendwo hintippen und ziehen); dort sind die Knöpfe unten
## rechts größer. Ein aufgehobener Koffer öffnet sich erst in
## der Koffer-Show (ChestShow), danach zeigt das ChestPanel alles aufgedeckt. Online zeigt Tab (am Gamepad X)
## gehalten Ping und Verbindung (NetPanel).

const BAR_HEIGHT := 14.0
## Breite der Ansagen in der Mitte (fett 32): lange brechen um, die zweite Zeile wächst nach oben
const BANNER_WIDTH := 576.0
## Halbe Breite des Boss-Lebens unten in der Mitte: daneben passt rechts der Mini-Player
const BOSS_HALF := 108.0
const SLOT := 18.0
const SLOT_FILL := Color("#0b0a12c0")
const SLOT_EDGE := Color("#3b4a6b")
const LEVEL_FILL := Color("#0b0a12d8")
## Ziffern der Stufe in den Plätzen oben links, 3 × 5 Bildpunkte (pixelgenau in jeder Vergrößerung)
const DIGITS := {
	"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"],
	"4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "###", "..#", "###"],
	"6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
}
const BANNER_TIME := 2.6
## Unterkante der Ansage über der Bildmitte (die Figur steht in der Mitte)
const BANNER_BOTTOM := -38.0
## Höhe des Felds der Ansage (eine Zeile in der großen Schrift)
const BANNER_HEIGHT := 32.0
## Wie weit der Daumen den Stick auslenkt (Spielpixel; am Handy quer etwa 1 cm), Größe des Knaufs, Knöpfe unten
## rechts auf Touchgeräten
## Daumenstick und Touch-Knöpfe in pt (ScreenFit.touch_scale rechnet in Spielpixel um): Radius, Knopf, Knöpfe unten
## rechts. Unter STICK_DEAD des Radius steht die Figur, ab STICK_FULL läuft sie volles Tempo. Nachgezogen wird der Stick
## erst am Rand (STICK_RANGE): Dazwischen läuft sie schon voll, ohne dass er wandert. Bis 0.17.18 kam volles Tempo erst
## bei 75 %, wer etwas weiter drückte, zog den Stick mit, und der Daumen rutschte über den Bildschirm (Rückmeldung chrizz).
const STICK_RANGE := 44.0
const STICK_KNOB := 18.0
const TOUCH_BUTTON := 44.0
const STICK_DEAD := 0.1
const STICK_FULL := 0.45
## So lange leuchtet der Musik-Player nach einem Wechsel auf
const MUSIC_GLOW := 2.6
## Hinweis zum gesperrten Turbo: so lange zu sehen, die letzten TURBO_NOTE_FADE Sekunden blendet er aus; höchstens so
## breit, sonst bricht er um (bei 640 Pixeln bleibt rechts Platz bis zur Figur in der Mitte)
const TURBO_NOTE_TIME := 4.0
const TURBO_NOTE_FADE := 0.5
const TURBO_NOTE_WIDTH := 280.0

var game: Game
var root: Control
var bar: Control
var level_label: Label
var clock: Label
var clock_hint: Label
## Handelssaal: Marktindex unter dem Hinweis (Zahl, Pfeil, Wort; MarketRule), sonst unsichtbar
var market_label: Label
## Singularität: Temperatur unter der Marktzeile (Thermometer, Zahl, Wort; temperature_text)
var temperature_label: Label
## Platz links in der Temperaturzeile für das Thermometer
const TEMPERATURE_ICON := 17.0
var kills_label: Label
var tokens_label: Label
var cache_label: Label
var slots: Control
## Zeichen gemerkter Merge-Requests neben den Waffen (Kind von slots, _draw_merge_marks)
var merge_marks: Control
var boss: Control
var boss_label: Label
var banner: Label
var banner_time := 0.0
## Ansagen, die warten, bis die aktuelle ausläuft (statt sie zu überschreiben)
var banner_queue: Array[String] = []
## Die Leiste blitzt beim Aufstieg kurz auf
var bar_flash := 0.0
var bar_level := 1
var flash_rect: ColorRect
var flash_alpha := 0.0
## Zuletzt angezeigte Rohwerte: Texte erst formatieren, wenn sich die Zahl ändert (die Uhr nur jede Büro-Minute)
var raw_level := -1
var raw_minute := -1
var raw_kills := -1
var raw_tokens := -1.0
var raw_cache := -1
## Boss-Leben und -Titel nur zehnmal je Sekunde neu (beim Aufsichtsrat zählt das alle Gegner nach den Köpfen durch)
var boss_tick := 0.0
var stick: Control
var minimap: Minimap
## Turbo: Knopf rechts neben der Minimap (Game.turbo_shown), die Warnung, wie der Knopf gerade aussieht
## (TurboPanel.Look, −1: noch nie gesetzt) und der Hinweis über der Minimap, solange er gesperrt ist, mit Restzeit
var turbo_button: Button
var turbo_panel: TurboPanel
## Tafel „Praktikant gefunden!“ (seit 0.32, Game.find_intern)
var intern_panel: InternPanel
## Kartenknopf über der Pause (seit 0.33.1, Wunsch von chrizz: „kein map button auf ios ipad“), nur auf Touchgeräten
var map_button: Button
## Schadensanzeige links auf breiten Bildschirmen (seit 0.33.1, DamageMeter)
var damage_meter: DamageMeter
## Kartenansicht (seit 0.32, Game.open_map): die große Karte über dem Bild
var map_view: MapView
var turbo_marked := -1
var turbo_note: Label
var turbo_note_time := 0.0
## Stick in Spielpixeln für dieses Fenster (_fit_touch)
var stick_range := STICK_RANGE
var stick_knob := STICK_KNOB
var pause_button: Button
var music_box: HBoxContainer
## Notenzeichen vor dem Namen, beim Hinweis auf gesperrte Vibes ein Schloss
var music_note: TextureRect
var music_label: Label
## Voriges und nächstes Stück, mit der Taste dahinter (_mark_music_keys)
var music_prev: Button
var music_next: Button
## Musik aus und an (Wunsch von chrizz, 30.11.2026: „stumm knopf mit L ja“): dieselbe Aktion wie die Taste L
## (Sfx.toggle_music), die Note durchgestrichen, solange die Musik aus ist, dahinter die Taste wie bei den anderen
var music_mute: Button
## Stand des Boss-Lebens, mit dem der Platz für den Namen zuletzt gerechnet wurde
var music_boss := false
static var _muted_note: ImageTexture
## Größe der Knöpfe unten rechts in Spielpixeln (_fit_touch), für die Breite des Stücknamens
var buttons := 28.0
var music_glow := 0.0
var level_panel: LevelUpPanel
var chest_panel: ChestPanel
var chest_show: ChestShow
## Abspann nach dem Sieg über das Frontier-Modell (Singularität), vor dem Endfenster
var credits_show: CreditsShow
var recap_show: RecapShow
## Backofen-Show statt der Koffer-Show beim ersten Sieg über den CEO in Leather Jacket (Game.open_chest mit oven)
var oven_show: OvenShow
## Schließfach-Show statt der Koffer-Show beim ersten Sieg über den Yacht-Investor (Game.open_chest mit vault)
var vault_show: VaultShow
var pause_panel: PausePanel
var end_panel: EndPanel
## Online: Verbindung und Ping, solange Tab (am Gamepad X) gehalten wird
var net_panel: NetPanel
## Laufrichtung vom Daumenstick, sonst null
var touch_vector := Vector2.ZERO
var touch_index := -1
## Wurde in dieser Runde mit dem Daumenstick gespielt (für die Rundenstatistik)
var touched := false
var touch_start := Vector2.ZERO
var touch_now := Vector2.ZERO
var shown := {}
## Waagerechte Verschiebung je Teil des Hud aus der Kamera-Ecke (ScreenRegions), damit _fit_regions sie wieder abziehen kann
var region_shift := {}


func setup(game_: Game) -> void:
	game = game_
	layer = 10


func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ScreenFit.keep_safe(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	add_child(root)

	bar = Control.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = BAR_HEIGHT
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	root.add_child(bar)
	level_label = UiTheme.label("", 13, UiTheme.INK, true, 4)
	level_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	level_label.offset_left = -80.0
	level_label.offset_right = -4.0
	# Grundlinie 11: Großbuchstaben Zeile 2–10, je 2 Pixel Luft im 14er-Balken. Fusion Pixel (Chinesisch, Japanisch)
	# stünde so in Zeile 1–11, direkt unter der Kante (Dakuten von ベ angeschnitten): ein Pixel tiefer, Zeile 2–12
	level_label.offset_top = -1.0 if Lang.cjk() else -2.0
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(level_label)

	clock = UiTheme.label("", 26, UiTheme.INK, true, 6)
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock.offset_left = -90.0
	clock.offset_right = 90.0
	# 4 Pixel unter dem Balken, darunter der Hinweis
	clock.offset_top = BAR_HEIGHT - 2.0
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(clock)
	clock_hint = UiTheme.label(clock_text(game), 13, UiTheme.MUTED, false, 4)
	shown["hint"] = clock_hint.text
	clock_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock_hint.offset_top = BAR_HEIGHT + 30.0
	clock_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Halbdurchsichtige Platte so breit wie der Text (wie die Minimap): über Gegnerhaufen und Sprechblasen lesbar
	clock_hint.add_theme_stylebox_override("normal", UiTheme.box(Minimap.BACKGROUND, Minimap.BACKGROUND, 0, 0))
	root.add_child(clock_hint)
	market_label = UiTheme.label("", 13, UiTheme.INK, false, 4)
	market_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	market_label.offset_top = BAR_HEIGHT + 47.0
	market_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	market_label.add_theme_stylebox_override("normal", UiTheme.box(Minimap.BACKGROUND, Minimap.BACKGROUND, 0, 0))
	market_label.visible = false
	root.add_child(market_label)
	temperature_label = UiTheme.label("", 13, UiTheme.INK, false, 4)
	temperature_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	temperature_label.offset_top = BAR_HEIGHT + 64.0
	temperature_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var plate := UiTheme.box(Minimap.BACKGROUND, Minimap.BACKGROUND, 0, 0)
	plate.content_margin_left = TEMPERATURE_ICON
	temperature_label.add_theme_stylebox_override("normal", plate)
	temperature_label.visible = false
	var thermometer := TextureRect.new()
	thermometer.texture = Art.icon("thermometer")
	thermometer.position = Vector2(0, 0)
	thermometer.size = Vector2(16, 16)
	thermometer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	temperature_label.add_child(thermometer)
	root.add_child(temperature_label)
	# Marktindex und Temperatur gleich zeigen, nicht erst im ersten refresh: Die erste Ansage (Gerücht) kommt noch beim
	# Aufbau, und _banner_ceiling kennt nur sichtbare Zeilen (sonst lag sie in kleinen Fenstern über der Temperatur)
	_refresh_market()
	_fit_hint()

	kills_label = _counter("krawatte", BAR_HEIGHT + 4.0)
	tokens_label = _counter("token", BAR_HEIGHT + 22.0)
	cache_label = _counter("cache", BAR_HEIGHT + 40.0)

	slots = Control.new()
	slots.position = Vector2(4, BAR_HEIGHT + 4.0)
	slots.size = Vector2(SLOT * 6 + 10, SLOT * 2 + 4)
	slots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots.draw.connect(_draw_slots)
	root.add_child(slots)
	merge_marks = Control.new()
	merge_marks.size = Vector2(SLOT * 7 + 14.0, SLOT * 2 + 4.0)
	merge_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	merge_marks.visible = false
	merge_marks.draw.connect(_draw_merge_marks)
	slots.add_child(merge_marks)
	damage_meter = DamageMeter.new(game)
	damage_meter.below = slots
	root.add_child(damage_meter)

	boss = Control.new()
	boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boss.offset_left = -BOSS_HALF
	boss.offset_right = BOSS_HALF
	boss.offset_top = -20.0
	boss.offset_bottom = -10.0
	boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss.draw.connect(_draw_boss)
	root.add_child(boss)
	boss_label = UiTheme.label(Lang.t("Der CFO"), 13, UiTheme.RED, true, 4)
	boss_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boss_label.offset_left = -130.0
	boss_label.offset_right = 130.0
	boss_label.offset_top = -38.0
	boss_label.offset_bottom = -20.0
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(boss_label)

	banner = UiTheme.label("", 26, UiTheme.GOLD, true, 6)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.offset_left = -BANNER_WIDTH * 0.5
	banner.offset_right = BANNER_WIDTH * 0.5
	banner.offset_top = BANNER_BOTTOM - BANNER_HEIGHT
	banner.offset_bottom = BANNER_BOTTOM
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# In der kleinen Schrift unten im Feld, dicht über der Figur wie die große
	banner.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# Lange Ansagen brechen um, die zweite Zeile wächst nach oben (weg von der Figur in der Mitte)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	banner.visible = false
	root.add_child(banner)

	# Minimap unten links: seltene Funde (Koffer, Token-Cache, Magnet, Pizza, Not-Aus)
	minimap = Minimap.new(game)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	minimap.offset_left = 4.0
	minimap.offset_top = -4.0 - Minimap.SIZE.y
	minimap.offset_right = 4.0 + Minimap.SIZE.x
	minimap.offset_bottom = -4.0
	root.add_child(minimap)
	damage_meter.above = minimap
	# Turbo rechts daneben, unten bündig; so hoch wie die Knöpfe unten rechts, wenigstens so breit (_fit_touch). Ohne
	# Fokus wie Pause und Musik: Mit Tastatur und Gamepad geht es über die Taste (Controls) oder das Pausenmenü
	turbo_button = UiTheme.button("")
	turbo_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	turbo_button.offset_left = 8.0 + Minimap.SIZE.x
	turbo_button.offset_bottom = -4.0
	turbo_button.focus_mode = Control.FOCUS_NONE
	turbo_button.pressed.connect(func() -> void: game.ask_turbo())
	turbo_button.visible = false
	root.add_child(turbo_button)
	_mark_turbo()
	InputPrompts.watch(_mark_turbo)
	# Hinweis zum gesperrten Turbo über der Minimap, auf einer Platte wie der Hinweis unter der Uhr; wächst nach oben
	turbo_note = UiTheme.label("", 13, UiTheme.INK)
	turbo_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	turbo_note.offset_left = 4.0
	turbo_note.offset_bottom = -8.0 - Minimap.SIZE.y
	turbo_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	turbo_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turbo_note.add_theme_stylebox_override("normal", UiTheme.box(Minimap.BACKGROUND, Minimap.BACKGROUND, 0, 4))
	turbo_note.visible = false
	root.add_child(turbo_note)

	stick = Control.new()
	stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.draw.connect(_draw_stick)
	root.add_child(stick)

	pause_button = UiTheme.button("II")
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	pause_button.offset_right = -4.0
	pause_button.offset_bottom = -4.0
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.pressed.connect(func() -> void:
		if game.state == Game.State.RUNNING:
			game.toggle_pause())
	root.add_child(pause_button)
	# Karte (Game.open_map) über der Pause, gleich groß (_fit_touch); am Rechner gibt es dafür M und die Minimap
	map_button = UiTheme.button("")
	map_button.icon = Art.icon("globus")
	map_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_button.expand_icon = true
	map_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	map_button.offset_right = -4.0
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.tooltip_text = Lang.t("Karte")
	map_button.pressed.connect(func() -> void: game.open_map())
	map_button.visible = false
	root.add_child(map_button)

	music_box = HBoxContainer.new()
	music_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	music_box.offset_bottom = -4.0
	music_box.alignment = BoxContainer.ALIGNMENT_END
	# Wird der Text länger als der Platz (lange Namen, Hinweis auf gesperrte Vibes), wächst der Player nach links statt
	# über den Bildrand
	music_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	music_box.add_theme_constant_override("separation", 3)
	music_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(music_box)
	music_note = UiTheme.icon_rect("note", 16)
	music_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_box.add_child(music_note)
	music_label = UiTheme.label("", 13, UiTheme.INK, false, 4)
	music_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	music_label.clip_text = true
	music_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	music_box.add_child(music_label)
	for step in [-1, 1]:
		var skip := UiTheme.button("«" if step < 0 else "»")
		skip.focus_mode = Control.FOCUS_NONE
		skip.pressed.connect(func() -> void: Sfx.skip(step))
		music_box.add_child(skip)
		if step < 0:
			music_prev = skip
		else:
			music_next = skip
	music_mute = UiTheme.button("")
	music_mute.focus_mode = Control.FOCUS_NONE
	music_mute.tooltip_text = Lang.t("Musik aus und an")
	music_mute.pressed.connect(func() -> void: Sfx.toggle_music())
	music_box.add_child(music_mute)
	_mark_mute()
	if Sfx.main != null:
		Sfx.main.settings_changed.connect(_mark_mute)
	_mark_music_keys()
	InputPrompts.watch(_mark_music_keys)
	if Sfx.main != null:
		Sfx.main.track_changed.connect(_on_track_changed)
		Sfx.main.skip_blocked.connect(_on_skip_blocked)
	music_box.modulate.a = 0.6
	_fit_touch()
	root.resized.connect(_mark_music_keys)
	if is_inside_tree():
		get_tree().root.size_changed.connect(_fit_touch)
	ScreenRegions.watch(root, _fit_regions)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	root.add_child(flash_rect)

	level_panel = LevelUpPanel.new()
	level_panel.chosen.connect(game.choose)
	level_panel.reroll_requested.connect(game.reroll)
	root.add_child(level_panel)
	# Die Koffer-Show liegt über allem bis auf die Fenster ab dem Koffer: Am Ende geht das ChestPanel über
	# ihr auf, während sie dahinter ausblendet
	chest_show = ChestShow.new()
	root.add_child(chest_show)
	oven_show = OvenShow.new()
	root.add_child(oven_show)
	vault_show = VaultShow.new()
	root.add_child(vault_show)
	chest_panel = ChestPanel.new()
	chest_panel.closed.connect(game.close_chest)
	root.add_child(chest_panel)
	chest_show.panel = chest_panel
	oven_show.panel = chest_panel
	vault_show.panel = chest_panel
	pause_panel = PausePanel.new()
	pause_panel.resume_requested.connect(game.toggle_pause)
	pause_panel.quit_requested.connect(func() -> void: game.title_requested.emit())
	root.add_child(pause_panel)
	turbo_panel = TurboPanel.new()
	turbo_panel.answered.connect(game.answer_turbo)
	root.add_child(turbo_panel)
	intern_panel = InternPanel.new()
	intern_panel.closed.connect(game.close_intern)
	root.add_child(intern_panel)
	map_view = MapView.new()
	map_view.game = game
	map_view.closed.connect(game.close_map)
	root.add_child(map_view)
	end_panel = EndPanel.new()
	end_panel.retry_requested.connect(func() -> void: game.restart_requested.emit())
	end_panel.title_requested.connect(func() -> void: game.title_requested.emit())
	end_panel.game = game
	root.add_child(end_panel)
	# Der Abspann liegt über dem Endfenster; an seinem Ende (oder beim Überspringen) geht es auf
	credits_show = CreditsShow.new()
	# Nach dem Abspann noch der Rückblick, wenn er fällig ist (Frontier-Modell besiegt), sonst gleich das Endfenster
	credits_show.finished.connect(func() -> void:
		if game != null and game.recap_due():
			show_recap(credits_show.result)
		else:
			show_end(credits_show.result))
	root.add_child(credits_show)
	recap_show = RecapShow.new()
	recap_show.finished.connect(func() -> void: show_end(recap_show.result))
	root.add_child(recap_show)
	# Über allen Fenstern, damit man auch beim Wählen nachsehen kann
	if game.replica:
		net_panel = NetPanel.new()
		net_panel.game = game
		root.add_child(net_panel)


func _counter(icon: String, top: float) -> Label:
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.offset_left = -120.0
	row.offset_right = -4.0
	row.offset_top = top
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiTheme.label("", 13, UiTheme.INK, true, 4)
	row.add_child(label)
	var picture := TextureRect.new()
	if icon == "token":
		var texture := AtlasTexture.new()
		texture.atlas = Art.ITEMS
		texture.region = Art.item_rect("token_l0")
		picture.texture = texture
	else:
		picture.texture = Art.icon(icon)
	picture.custom_minimum_size = Vector2(16, 16)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(picture)
	root.add_child(row)
	return label


## Jedes Bild: Zahlen nur neu setzen, wenn sie sich geändert haben.
func refresh() -> void:
	var delta := get_process_delta_time()
	if game.level > bar_level:
		bar_flash = 0.4
	bar_level = game.level
	bar_flash = maxf(0.0, bar_flash - delta)
	bar.queue_redraw()
	if game.level != raw_level:
		raw_level = game.level
		_set_text(level_label, "level", Lang.t("Stufe %d") % game.level)
	var minute := int(game.time * Fmt.OFFICE_PACE) / 60
	if minute != raw_minute:
		raw_minute = minute
		_set_text(clock, "clock", Fmt.clock(game.time))
		_place_clock()
	_refresh_hint()
	if game.kills != raw_kills:
		raw_kills = game.kills
		_set_text(kills_label, "kills", Fmt.integer(game.kills))
	if game.tokens != raw_tokens:
		raw_tokens = game.tokens
		_set_text(tokens_label, "tokens", Fmt.tokens(game.tokens))
	var cache := roundi(game.token_cache)
	if cache != raw_cache:
		raw_cache = cache
		_set_text(cache_label, "cache", Fmt.integer(cache))
	var gear := ""
	for figure in game.players:
		gear += "%d|%s|" % [figure.inventory.weapons.size(), figure.inventory.passives]
		for weapon in figure.inventory.weapons:
			gear += "%s%d" % [weapon.icon_name(), weapon.level]
	if shown.get("gear", "") != gear:
		shown["gear"] = gear
		slots.size = Vector2(SLOT * 6 + 14, (SLOT * 2 + 6) * game.players.size())
		slots.queue_redraw()
	elif not game.bosses.freezes.is_empty() or shown.get("frozen", false):
		# Investitionsstopp: Platz blinkt und zählt herunter
		slots.queue_redraw()
	shown["frozen"] = not game.bosses.freezes.is_empty()
	# Gemerkte Merge-Requests: nur dieses kleine Control zeichnet jedes Bild neu (Puls), nicht die Plätze
	var waiting := game.merge_stored() > 0
	merge_marks.visible = waiting
	if waiting:
		merge_marks.queue_redraw()
	var bar_slot := game.bosses.bar_slot()
	var boss_alive := bar_slot >= 0
	boss.visible = boss_alive
	boss_label.visible = boss_alive
	if boss_alive != music_boss:
		_show_track_title()
	boss_tick -= delta
	if boss_alive and boss_tick <= 0.0:
		boss_tick = 0.1
		_set_text(boss_label, "boss", boss_title(game, bar_slot))
		boss.queue_redraw()
		# Der geheime Boss (Mining-Halle): Ab der ersten Begegnung zeigt ihn die Enzyklopädie
		if game.enemies.kind[bar_slot] == EnemyTypes.CEO_LEDER and not shown.get("ceo_leder", false):
			shown["ceo_leder"] = true
			Unlocks.mark_seen(Unlocks.SECRET_SEEN)
		# Ebenso der Yacht-Investor (Steueroase)
		if game.enemies.kind[bar_slot] == EnemyTypes.YACHT_INVESTOR and not shown.get("yacht", false):
			shown["yacht"] = true
			Unlocks.mark_seen(Unlocks.SECRET_YACHT)
		# Ebenso der Hausmeister (Singularität)
		if game.enemies.kind[bar_slot] == EnemyTypes.HAUSMEISTER and not shown.get("hausmeister", false):
			shown["hausmeister"] = true
			Unlocks.mark_seen(Unlocks.SECRET_HAUSMEISTER)
	elif boss_alive and game.enemies.kind[bar_slot] == EnemyTypes.WHALE:
		# Der Kurs des Krypto-Wals läuft je Bild weiter
		boss.queue_redraw()
	if banner_time > 0.0:
		# Unter einem Fenster (Aufstieg, Koffer) und während der Koffer-Show wartet die Ansage verborgen, damit man sie
		# danach noch sieht (banner_hidden)
		var covered := banner_hidden()
		if not covered:
			banner_time -= delta
		if banner_time <= 0.5 and not banner_queue.is_empty():
			_set_banner(banner_queue.pop_front())
			banner_time = BANNER_TIME * 0.8
		banner.visible = not covered
		banner.modulate.a = clampf(banner_time / 0.5, 0.0, 1.0)
	else:
		banner.visible = false
	if flash_alpha > 0.0:
		flash_alpha = maxf(0.0, flash_alpha - delta * 1.6)
		flash_rect.color.a = flash_alpha
	# Der Goldblitz einer Entwicklung beim Aufheben verriete den Koffer; die Show blitzt selbst. Ganz durchsichtig nicht
	# zeichnen: Eine Fläche über das ganze Bild kostet auch mit Deckkraft 0 Füllrate (schwache Handy-Grafik)
	flash_rect.visible = flash_alpha > 0.0 and not show_visible()
	# Unter dem Hinweis „Überspringen“ der Koffer-Show schiene der Mini-Player durch
	music_box.visible = not show_visible()
	pause_button.visible = game.state == Game.State.RUNNING
	map_button.visible = InputPrompts.touch() and game.state == Game.State.RUNNING
	# Turbo wie der Pausenknopf nur, solange die Runde läuft; gesperrt grau, läuft er, brennt die Leuchte
	turbo_button.visible = game.turbo_shown() and game.state == Game.State.RUNNING
	if TurboPanel.look_of(game) != turbo_marked:
		_mark_turbo()
	if turbo_note_time > 0.0:
		turbo_note_time = maxf(0.0, turbo_note_time - delta)
		turbo_note.modulate.a = clampf(turbo_note_time / TURBO_NOTE_FADE, 0.0, 1.0)
	turbo_note.visible = turbo_note_time > 0.0 and game.state == Game.State.RUNNING
	if music_glow > 0.0:
		music_glow = maxf(0.0, music_glow - delta)
		music_box.modulate.a = lerpf(0.6, 1.0, clampf(music_glow / 0.6, 0.0, 1.0))
		if music_glow <= 0.0:
			music_label.add_theme_color_override("font_color", UiTheme.INK)
			# Nach dem Hinweis auf gesperrte Vibes wieder Note und Stück
			music_note.texture = Art.icon("note")
			music_label.text = Sfx.track_title()
	if game.state != Game.State.RUNNING and touch_index >= 0:
		_release_stick()
	if net_panel != null:
		net_panel.refresh(delta)


## Neues Stück: Namen zeigen und kurz aufleuchten.
func _on_track_changed() -> void:
	_show_track_title()
	music_label.add_theme_color_override("font_color", UiTheme.GOLD)
	music_glow = MUSIC_GLOW
	music_box.modulate.a = 1.0


## Weiterschalten ging nicht, weil erst ein Stück offen ist (Unlocks.VIBES): so lange wie ein neues Stück leuchtet, ein
## Schloss statt der Note und dahinter, wo es mehr gibt. Steht ein Boss da, bleibt der Name des Stücks: Der längere
## Hinweis reichte sonst bei 640 Pixeln über den Balken des Bosses.
func _on_skip_blocked() -> void:
	music_note.texture = Art.icon("schloss")
	music_label.text = Sfx.track_title() if boss.visible else Lang.t("Mehr Vibes mit Erfolgen")
	music_label.add_theme_color_override("font_color", UiTheme.MUTED)
	music_glow = MUSIC_GLOW
	music_box.modulate.a = 1.0


## Platte unter dem Hinweis unter der Uhr: Textbreite und 4 Pixel je Seite, mittig, ganzzahlig.
func _fit_hint() -> void:
	var half := ceilf(Art.font().get_string_size(clock_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x * 0.5) + 4.0
	_center(clock_hint, half, slots.get_rect() if slots != null else Rect2())
	if market_label != null and market_label.visible:
		half = ceilf(Art.font().get_string_size(market_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x * 0.5) + 4.0
		_center(market_label, half, slots.get_rect() if slots != null else Rect2())
	if temperature_label != null and temperature_label.visible:
		half = ceilf((Art.font().get_string_size(temperature_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x
			+ TEMPERATURE_ICON) * 0.5) + 4.0
		_center(temperature_label, half, slots.get_rect() if slots != null else Rect2())


## Name des Stücks im Mini-Player: so breit wie nötig, höchstens bis 4 Pixel vor das Boss-Leben (Mitte ± BOSS_HALF),
## sonst mit „…“ gekürzt (schmale Flächen, große Touch-Knöpfe, Tasten an den Knöpfen).
func _show_track_title() -> void:
	music_label.text = Sfx.track_title()
	var width := ceilf(Art.font().get_string_size(music_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x)
	music_boss = boss != null and boss.visible
	var room := _title_room(music_boss)
	music_label.custom_minimum_size.x = minf(width, maxf(24.0, room))
	# Reicht es nicht einmal für einen Anfang mit „…“ (mit Boss-Leben im schmalen Bild), steht nur die Note da
	music_label.visible = room >= 24.0


## Platz für den Namen des Stücks: von der Bildmitte bis 4 Pixel davor (with_boss: bis 4 Pixel vor das Boss-Leben, Mitte
## ± BOSS_HALF), abzüglich Note, Abstände, Pausenknopf und der drei Knöpfe in ihrer echten Breite (mit Taste breiter). Seit
## dem Stumm-Knopf (30.11.2026) hat der Name nur, solange ein Boss dasteht, den engen Platz: Neben drei Knöpfen mit Taste
## bliebe ihm bei 640 Pixeln sonst nichts.
func _title_room(with_boss: bool) -> float:
	var room := floorf(root.size.x * 0.5) - (BOSS_HALF if with_boss else 0.0) - 40.0 - buttons
	for skip: Button in [music_prev, music_next, music_mute]:
		room -= ceilf(maxf(buttons, skip.get_combined_minimum_size().x))
	return room


## Tasten an den Knöpfen des Mini-Players (Wunsch von chrizz, 29.11.2026: „an die skip buttons muss auch der tastatur key
## hin für music“): mit Tastatur und Maus „« [B]“, „» [N]“ und am Stumm-Knopf „[L]“ (eigene Belegung, Controls), am Gamepad
## die Schultertasten (Stumm nur, wenn ein Knopf belegt ist), am Touchgerät nur die Zeichen wie beim Turbo-Knopf
## (Controls.button_hint). Die Knöpfe müssen auch neben dem Boss-Leben passen: sonst erst der Stumm-Knopf ohne Taste, dann
## alle (lange eigene Belegung wie „Feststelltaste“, Befund von Codex). Danach der Platz für den Namen neu; auch nach jeder
## Größenänderung.
func _mark_music_keys() -> void:
	for keys in [["music_prev", "music_next", "music_mute"], ["music_prev", "music_next"], []]:
		for entry: Array in [[music_prev, "«", "music_prev"], [music_next, "»", "music_next"], [music_mute, "", "music_mute"]]:
			var hint := Controls.button_hint(str(entry[2])) if entry[2] in keys else ""
			var symbol := str(entry[1])
			(entry[0] as Button).text = symbol + (" " if symbol != "" and hint != "" else "") + hint
		if _title_room(true) >= 0.0:
			break
	_show_track_title()


## Stumm-Knopf: die Note, durchgestrichen, solange die Musik aus ist (Lautstärke der Musik 0, Sfx.toggle_music).
func _mark_mute() -> void:
	var off := Sfx.main != null and Sfx.volume(Sfx.MUSIC_BUS) <= 0.0
	music_mute.icon = muted_note() if off else Art.icon("note")
	music_mute.set_meta("aus", off)


## Die Note durchgestrichen (Musik aus): das Bildzeichen mit einem roten Schrägstrich samt dunklem Rand, einmal gebaut.
static func muted_note() -> Texture2D:
	if _muted_note == null:
		var image := (Art.ICONS as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image = image.get_region(Rect2i(Art.cell_rect(AtlasIndex.ICONS["note"])))
		image.convert(Image.FORMAT_RGBA8)
		# Von oben rechts nach unten links: zwei Pixel rot, links und rechts davon dunkel (auf hellem wie dunklem Grund zu sehen)
		for k in 14:
			var y := 1 + k
			for step: Array in [[1, UiTheme.SHADOW], [0, UiTheme.RED], [-1, UiTheme.RED], [-2, UiTheme.SHADOW]]:
				var x := 14 - k + int(step[0])
				if x >= 0 and x < image.get_width():
					image.set_pixel(x, y, step[1])
		_muted_note = ImageTexture.create_from_image(image)
	return _muted_note


## Ansage setzen. Passt sie nicht in eine Zeile, wird sie so schmal, wie es bei gleich vielen Zeilen geht: ausgeglichene
## Zeilen statt eines einzelnen Worts in der letzten. Sie steht über der Figur und wächst nach oben, aber nie über die
## Zeilen unter der Uhr (Hinweis, Marktindex, Temperatur): Ist dort zu wenig Platz (kleine Fenster wie 600 × 320, lange
## Ansagen wie das Gerücht in zwei Zeilen), kommt sie in der kleineren Schrift und rückt zur Not nach unten (bis zum
## 09.12.2026 lag sie dann über dem Hinweis, gefunden mit tools/textcheck.gd). Ansagen sind selten, das Messen kostet nichts.
func _set_banner(text: String) -> void:
	banner.text = text
	var width := minf(BANNER_WIDTH, floorf(root.size.x) - 24.0)
	# Mit Faltzone in eine Hälfte (iPhone Duo halb geöffnet)
	var fold := ScreenRegions.fold_in(root)
	if fold.has_area():
		width = minf(width, floorf(ScreenRegions.side(Rect2(Vector2.ZERO, root.size), fold).size.x) - 8.0)
	var ceiling := _banner_ceiling()
	var bottom := floorf(root.size.y * 0.5) + BANNER_BOTTOM
	var fit := _banner_fit(text, width, Art.size(26))
	if bottom - maxf(BANNER_HEIGHT, float(fit[1])) < ceiling:
		var small := _banner_fit(text, width, Art.size(13))
		if float(small[1]) < float(fit[1]):
			fit = small
	# Immer die gemessene Größe setzen: Ohne Override erbte das Banner die Themegröße (16 statt 32, bei CJK 12 statt 24)
	banner.add_theme_font_size_override("font_size", int(fit[2]))
	# Unterkante zur Not tiefer; die Oberkante zieht mit (mehr Zeilen wachsen nach oben, GROW_DIRECTION_BEGIN)
	banner.offset_bottom = BANNER_BOTTOM + maxf(0.0, ceiling - (bottom - maxf(BANNER_HEIGHT, float(fit[1]))))
	banner.offset_top = banner.offset_bottom - BANNER_HEIGHT
	_center(banner, ceilf(float(fit[0]) * 0.5) + 2.0)


## Breite und Höhe der Ansage in einer Schriftgröße: [Breite, Höhe, Größe] mit ausgeglichenen Zeilen.
func _banner_fit(text: String, width: float, size: int) -> Array:
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(text, Art.bold(), size)
	paragraph.width = width
	var lines := paragraph.get_line_count()
	if lines > 1:
		var low := width * 0.4
		for _k in 7:
			paragraph.width = floorf((low + width) * 0.5)
			if paragraph.get_line_count() > lines:
				low = paragraph.width
			else:
				width = paragraph.width
	var height := lines * Art.bold().get_height(size) + (lines - 1) * banner.get_theme_constant("line_spacing")
	return [width, ceilf(height), size]


## Unterkante der Zeilen unter der Uhr (mit etwas Luft): Darüber darf die Ansage nicht reichen.
func _banner_ceiling() -> float:
	var ceiling := 0.0
	for line: Control in [clock, clock_hint, market_label, temperature_label]:
		if line != null and line.visible:
			ceiling = maxf(ceiling, line.get_rect().end.y + 2.0)
	return ceiling


func _set_text(label: Label, key: String, text: String) -> void:
	if shown.get(key, "") != text:
		shown[key] = text
		label.text = text


## Läuft gerade eine andere Ansage noch eine Weile, kommt diese danach (höchstens zwei warten); now zeigt
## sie sofort und verwirft Wartendes (Feierabend am Ende der Runde).
func announce(text: String, now: bool = false) -> void:
	if now:
		banner_queue.clear()
	elif banner_time > 1.0 and banner.text != text:
		if banner_queue.size() < 2 and not text in banner_queue:
			banner_queue.append(text)
		return
	_set_banner(text)
	banner_time = BANNER_TIME


func flash(color: Color) -> void:
	flash_rect.color = color
	flash_alpha = color.a


## who ist im Koop die Figur, die wählt; allein null. limit (online): Sekunden, bis der Autopilot wählt.
func show_level_up(level: int, options: Array[Dictionary], rerolls: int, who: Player = null, limit: float = 0.0) -> void:
	hide_panels()
	level_panel.open(level, options, rerolls, who, limit)
	_hide_banner()


## Ist die Ansage verborgen? Unter dem Aufstieg und dem Koffer (samt Show): Seit den Aufstiegskarten (0.35) schien sie
## sonst zwischen den Karten und durch die eben ausgeteilten Karten hindurch, beim Koffer neben der Tafel, und während der
## Show verriete „Entwickelt: …“ den Inhalt. Ihre Zeit steht so lange (refresh). Offline ruft das Spiel refresh im
## Stillstand nicht auf (Leerlauf): Darum verbergen show_level_up und show_chest sie gleich beim Öffnen, und das erste
## Bild der weiterlaufenden Runde zeigt sie wieder.
func banner_hidden() -> bool:
	return level_panel.visible or chest_panel.visible or show_visible()


## Gleich verbergen (ohne Ansage, etwa ein Hud in Tests ohne _ready, nichts)
func _hide_banner() -> void:
	if banner != null:
		banner.visible = false


## Erst die Koffer-Show (oven: die Backofen-Show), an ihrem Ende (oder beim Überspringen) das ChestPanel schon aufgedeckt.
## jackpot: Stufe des Koffer-Jackpots (Game.drop_chest), nur in der Koffer-Show (lila oder Gold-Lila).
func show_chest(rewards: Array[Dictionary], who: Player = null, cache: int = 0, oven: bool = false, vault: bool = false,
		jackpot: int = 0) -> void:
	hide_panels()
	var show: ChestShow = oven_show if oven and oven_show != null else chest_show
	if vault and vault_show != null:
		show = vault_show
	show.touch = touched
	show.jackpot = jackpot if show == chest_show else 0
	show.play(rewards, who, cache)
	_hide_banner()


## Läuft eine der Shows (Koffer oder Backofen) oder blendet sie gerade aus?
func show_visible() -> bool:
	return chest_show.visible or (oven_show != null and oven_show.visible) or (vault_show != null and vault_show.visible)


## turbo_focus: zurück aus der Warnung vor dem Turbo, der Fokus wieder auf dem Turbo-Knopf.
func show_pause(turbo_focus: bool = false) -> void:
	hide_panels()
	pause_panel.open(game, turbo_focus)


## Ein Praktikant ist gefunden (Game.find_intern): kurze Tafel, die Runde steht so lange.
func show_intern(id: String) -> void:
	hide_panels()
	intern_panel.open(id, Interns.really_found(id))


## Ein Merge-Request hat zwei Waffen verschmolzen (Game.merge_fused): die Karte der Fusion wie im Aufstieg, im Fenster des
## Aktenkoffers (ChestPanel, schon aufgedeckt), darüber ein kurzer Hinweis (kurz, damit er auf jedes Format passt; welche
## Waffen es waren, sagt der Text der Karte). who ist im Koop die Figur, sonst null. Die Runde steht derweil (State.CHEST),
## Weiter schließt (Game.close_chest).
func show_merge(option: Dictionary, who: Player = null) -> void:
	hide_panels()
	var note := Lang.t("Merge-Request genehmigt. Verschmolzen:") if who == null \
		else Lang.t("%s hat den Merge-Request genehmigt. Verschmolzen:") % who.label()
	var rewards: Array[Dictionary] = [option]
	chest_panel.open(rewards, who, 0, true, 0, note)
	_hide_banner()


## Die Kartenansicht (Game.open_map).
func show_map() -> void:
	hide_panels()
	map_view.open()


## Steht irgendein Fenster oder eine Show da (Aufstieg, Koffer, Pause, Turbo, Praktikant, Karte, Ende)? Online hält nichts
## die Runde an, auch dann soll die Karte nicht über einem Fenster aufgehen (Game.open_map).
func panel_open() -> bool:
	return level_panel.visible or chest_panel.visible or show_visible() or pause_panel.visible \
		or (turbo_panel != null and turbo_panel.visible) or (intern_panel != null and intern_panel.visible) \
		or (map_view != null and map_view.visible) or end_panel.visible


## Warnung vor dem Turbo (Game.ask_turbo); auch aus dem Pausenmenü, das dafür zugeht.
func show_turbo() -> void:
	hide_panels()
	turbo_panel.open()


## Gesperrter Turbo gedrückt (Game.ask_turbo): wie man ihn freischaltet, im Pausenmenü dort, sonst ein paar Sekunden über
## der Minimap (die Runde läuft weiter; ein neuer Druck zeigt ihn von vorn).
func show_turbo_hint() -> void:
	var text := TurboPanel.locked_hint()
	turbo_button.tooltip_text = text
	if pause_panel.visible:
		pause_panel.show_turbo_hint(text)
		return
	turbo_note.text = text
	_fit_turbo_note()
	turbo_note_time = TURBO_NOTE_TIME
	turbo_note.modulate.a = 1.0
	turbo_note.visible = game.state == Game.State.RUNNING
	Sfx.play("hurt", 1.3, -8.0)


## Platte des Hinweises: so breit wie der Text, höchstens TURBO_NOTE_WIDTH; bricht er um, so schmal, wie es bei gleich
## vielen Zeilen geht (ausgeglichene Zeilen wie bei den Ansagen), 4 Pixel Rand, unten bündig über der Minimap. Die Höhe
## steht ausdrücklich da: Ein umbrechendes Label rechnet seine Mindesthöhe mit der Breite, die es gerade hat.
func _fit_turbo_note() -> void:
	var paragraph := TextParagraph.new()
	paragraph.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(turbo_note.text, Art.font(), Art.text_size())
	var width := minf(ceilf(paragraph.get_size().x), TURBO_NOTE_WIDTH)
	paragraph.width = width
	var lines := paragraph.get_line_count()
	if lines > 1:
		var low := width * 0.4
		for _k in 7:
			paragraph.width = floorf((low + width) * 0.5)
			if paragraph.get_line_count() > lines:
				low = paragraph.width
			else:
				width = paragraph.width
	paragraph.width = width
	var height := ceilf(paragraph.get_size().y)
	turbo_note.custom_minimum_size = Vector2(width + 8.0, height + 8.0)
	turbo_note.offset_right = turbo_note.offset_left + width + 8.0
	turbo_note.offset_top = turbo_note.offset_bottom - height - 8.0


func show_end(result: Dictionary) -> void:
	hide_panels()
	end_panel.open(result)


## Erst der Abspann (CreditsShow, Game.credits_due), danach das Endfenster mit demselben Ergebnis.
func show_credits(result: Dictionary) -> void:
	hide_panels()
	_hide_banner()
	credits_show.touch = touched
	var team: Array = []
	for figure in game.players:
		team.append(str(figure.hero["id"]))
	credits_show.play(result, team)


## Erst der Rückblick (RecapShow, Game.recap_due), danach das Endfenster mit demselben Ergebnis.
func show_recap(result: Dictionary) -> void:
	hide_panels()
	_hide_banner()
	recap_show.touch = touched
	recap_show.play(result, RecapShow.facts_of(game, result))


func hide_panels() -> void:
	chest_show.stop()
	if credits_show != null:
		credits_show.stop()
	if recap_show != null:
		recap_show.stop()
	if oven_show != null:
		oven_show.stop()
	if vault_show != null:
		vault_show.stop()
	level_panel.visible = false
	chest_panel.visible = false
	pause_panel.visible = false
	if turbo_panel != null:
		turbo_panel.visible = false
		# Tipp und Taste vom Turbo und an den Musik-Knöpfen neu, falls in der Pause umbelegt wurde
		_mark_turbo()
		_mark_music_keys()
	if intern_panel != null:
		intern_panel.visible = false
	if map_view != null:
		map_view.visible = false
	end_panel.visible = false


func _draw_bar() -> void:
	var width := bar.size.x
	bar.draw_rect(Rect2(0, 0, width, BAR_HEIGHT), Color("#0b0a12"))
	var share := clampf(game.xp / game.xp_next, 0.0, 1.0)
	var filled := floorf((width - 4.0) * share)
	bar.draw_rect(Rect2(2, 2, filled, BAR_HEIGHT - 4.0), Color("#3f7fe0"))
	bar.draw_rect(Rect2(2, 2, filled, 3), Color("#5fd3ff"))
	if bar_flash > 0.0:
		bar.draw_rect(Rect2(2, 2, width - 4.0, BAR_HEIGHT - 4.0), Color(1.0, 1.0, 1.0, bar_flash * 1.5))
	UiTheme.outline(bar, Rect2(0, 0, width, BAR_HEIGHT), SLOT_EDGE)


## Waffen und Gegenstände; im Koop untereinander je Figur, links ein Streifen in ihrer Farbe. In Durchgängen je
## Textur gezeichnet (Felder und Rahmen, Bilder, Kästchen der Stufe, Ziffern, zuletzt der Investitionsstopp): Je
## Platz abwechselnd waren es im Spätspiel über 50 Zeichenaufrufe je Bild, so sind es fünf. Die Rahmen sind vier
## Rechtecke statt eines Linienzugs, der eigene Zeichenaufrufe braucht.
func _draw_slots() -> void:
	var coop := game.players.size() > 1
	var icons: Array = []
	var levels: Array = []
	var frozen: Array = []
	for figure in game.players:
		var top := figure.index * (SLOT * 2.0 + 6.0)
		var left := 4.0 if coop else 0.0
		if coop:
			slots.draw_rect(Rect2(0, top, 2, SLOT * 2.0 + 2.0), figure.color())
		var weapons := figure.inventory.weapons
		var passive_ids: Array = figure.inventory.passives.keys()
		for k in Items.WEAPON_SLOTS:
			var at := Vector2(left + k * (SLOT + 1.0), top)
			var evolved := k < weapons.size() and (weapons[k].evolved or weapons[k] is Fusion)
			slots.draw_rect(Rect2(at, Vector2(SLOT, SLOT)), SLOT_FILL)
			UiTheme.outline(slots, Rect2(at, Vector2(SLOT, SLOT)), UiTheme.GOLD if evolved else SLOT_EDGE)
			if k < weapons.size():
				icons.append([Art.icon(weapons[k].icon_name()), at + Vector2(1, 1)])
				if not evolved:
					levels.append([at, weapons[k].level, weapons[k].level >= weapons[k].max_level()])
			frozen.append([figure.index, k, at])
		for k in Items.PASSIVE_SLOTS:
			var at := Vector2(left + k * (SLOT + 1.0), top + SLOT + 2.0)
			slots.draw_rect(Rect2(at, Vector2(SLOT, SLOT)), SLOT_FILL)
			UiTheme.outline(slots, Rect2(at, Vector2(SLOT, SLOT)), SLOT_EDGE)
			if k < passive_ids.size():
				icons.append([Art.icon(passive_ids[k]), at + Vector2(1, 1)])
				var level := int(figure.inventory.passives[passive_ids[k]])
				levels.append([at, level, level >= int(Items.PASSIVES[passive_ids[k]]["max"])])
	for entry in icons:
		slots.draw_texture(entry[0], entry[1])
	for entry in levels:
		slots.draw_rect(_level_box(entry[0], entry[1]), LEVEL_FILL)
	for entry in levels:
		_draw_level(entry[0], entry[1], entry[2])
	if not game.bosses.freezes.is_empty():
		for entry in frozen:
			_draw_freeze(entry[0], entry[1], entry[2])


## Die kleinen Zeichen gemerkter Merge-Requests (MergeFund): je Figur, die einen hat, sein Bild in einem Platz rechts neben ihren
## Waffen, mit pulsierendem Rand in Fusionslila. Ein eigenes Control über den Plätzen (merge_marks, Kind von slots, gleiche
## Koordinaten): Der Puls zeichnet nur diese paar Rechtecke je Bild neu, nicht alle Plätze (im Spätspiel über 50 Zeichenaufrufe,
## auf einem Faden im Webexport). Es zeichnet nur, solange einer wartet (refresh: sichtbar).
func _draw_merge_marks() -> void:
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.006)
	var coop := game.players.size() > 1
	for figure in game.players:
		if figure.merges <= 0:
			continue
		var at := Vector2((4.0 if coop else 0.0) + Items.WEAPON_SLOTS * (SLOT + 1.0) + 2.0, figure.index * (SLOT * 2.0 + 6.0))
		merge_marks.draw_rect(Rect2(at, Vector2(SLOT, SLOT)), SLOT_FILL)
		UiTheme.outline(merge_marks, Rect2(at, Vector2(SLOT, SLOT)), Color(MergeFund.GLOW, 0.55 + 0.45 * pulse))
		merge_marks.draw_texture_rect_region(Art.ITEMS, Rect2(at + Vector2(1, 1), Vector2(16, 16)), Art.item_rect("merge"))


## Stufe klein unten rechts im Platz (Wunsch von chrizz, 0.17.3): auf dunklem Kästchen (_level_box, eigener
## Durchgang), ausgebaut golden. Entwickelte Waffen und Fusionen tragen schon den goldenen Rahmen und keine Zahl.
func _draw_level(at: Vector2, level: int, full: bool) -> void:
	var text := str(level)
	var box := _level_box(at, level)
	var digits := _digits()
	for n in text.length():
		var source := Rect2(int(text[n]) * 4, 5 if full else 0, 3, 5)
		slots.draw_texture_rect_region(digits, Rect2(box.position + Vector2(1.0 + 4.0 * n, 1.0), Vector2(3, 5)), source)


static func _level_box(at: Vector2, level: int) -> Rect2:
	var width := 4.0 * str(level).length() + 1.0
	return Rect2(at + Vector2(SLOT - 1.0 - width, SLOT - 8.0), Vector2(width, 7.0))


## Die Ziffern aus DIGITS als kleines Bild (einmal erzeugt): oben weiß, darunter golden, je 3 × 5 im Abstand von 4. Ein
## Bild je Ziffer statt eines Rechtecks je Bildpunkt (beim Investitionsstopp zeichnen die Plätze jedes Bild neu).
static var _digit_texture: ImageTexture


static func _digits() -> ImageTexture:
	if _digit_texture == null:
		var image := Image.create(40, 10, false, Image.FORMAT_RGBA8)
		for d in 10:
			var rows: Array = DIGITS[str(d)]
			for y in 5:
				var row: String = rows[y]
				for x in 3:
					if row[x] == "#":
						image.set_pixel(d * 4 + x, y, UiTheme.INK)
						image.set_pixel(d * 4 + x, y + 5, UiTheme.GOLD)
		_digit_texture = ImageTexture.create_from_image(image)
	return _digit_texture


## Investitionsstopp auf diesem Platz: angekündigt blinkt der Rahmen rot, still ist er rot verhängt mit Schloss,
## darunter läuft die Restzeit ab.
func _draw_freeze(index: int, k: int, at: Vector2) -> void:
	for entry in game.bosses.freezes:
		if int(entry[0]) != index or int(entry[2]) != k:
			continue
		var left := float(entry[4])
		if int(entry[3]) == 1:
			if int(left * 8.0) % 2 == 0:
				slots.draw_rect(Rect2(at - Vector2(1, 1), Vector2(SLOT + 2.0, SLOT + 2.0)), UiTheme.RED, false, 2.0)
		else:
			slots.draw_rect(Rect2(at, Vector2(SLOT, SLOT)), Color(0.75, 0.1, 0.1, 0.55))
			slots.draw_texture_rect(Art.icon("schloss"), Rect2(at + Vector2(3, 3), Vector2(12, 12)), false)
			var share := clampf(left / Bosses.FREEZE_TIME, 0.0, 1.0)
			slots.draw_rect(Rect2(at + Vector2(0, SLOT - 2.0), Vector2(SLOT * share, 2)), UiTheme.RED)


## Name über dem großen Balken: beim Aufsichtsrat mit den Köpfen, die sitzen, bei Bossen mit Phasen mit der Phase.
static func boss_title(game_: Game, slot: int) -> String:
	var kind := game_.enemies.kind[slot]
	var title := Lang.t(EnemyTypes.TYPES[kind]["name"])
	if kind in Bosses.BOARD:
		title = Lang.t("%s: %d von %d Köpfen") % [title, game_.bosses.board_seated(), Bosses.BOARD.size()]
	# Die Holding: in der Betriebsprüfung statt der Phase „Prüfung ×2“ (die Punkte zeigen die Phase), beim Fliehenden die
	# Sekunden, bis er aufgibt (kurz, damit es auch bei 640 × 360 neben die Knöpfe passt)
	if kind in Holding.BODIES:
		var holding := game_.bosses.holding
		var left := holding.give_up_in(slot)
		if left >= 0:
			return Lang.t("%s · %d s") % [title + (" · ×2" if holding.audited() else ""), left]
		if holding.audited():
			return Lang.t("%s · Prüfung ×2") % title
	# Metaverse: Die Keynote des Avatar-CEO stürzt zwischen den Phasen ab, kurz steht NaN statt der Phase
	if kind == EnemyTypes.AVATAR_CEO and game_.bosses.meta.crashing():
		return "%s · NaN" % title
	var phase := game_.bosses.phases.phase_of(slot)
	if phase.y > 0:
		title = Lang.t("%s · Phase %d/%d") % [title, phase.x + 1, phase.y]
	return title


## Der große Balken; bei Bossen mit Phasen goldene Striche an den Schwellen und Punkte für die Phasen darüber, im
## Phasenwechsel (nimmt keinen Schaden) in Gold.
func _draw_boss() -> void:
	var slot := game.bosses.bar_slot()
	if slot < 0:
		return
	var share := game.bosses.boss_share(slot)
	var width := boss.size.x
	var phases := game.bosses.phases
	var fill := Color("#e0403c")
	if game.enemies.kind[slot] == EnemyTypes.WHALE:
		# Krypto-Wal: im Pump stahlblau (halber Schaden), im Dump hellrot (doppelter Schaden), darüber sein Kurs
		var bodies := game.bosses.wal.bodies()
		var pump := not bodies.is_empty() and Whale.pumping(float(bodies[0][1]))
		fill = Color("#8fa6c4") if pump else Color("#ff4a3a")
		_draw_price(bodies, width)
	# Die Holding in der Betriebsprüfung: grün (doppelter Schaden)
	if game.enemies.kind[slot] in Holding.BODIES and game.bosses.holding.audited():
		fill = Color("#4fe08a") if int(game.time * 3.0) % 2 == 0 else Color("#7ff0a8")
	boss.draw_rect(Rect2(0, 0, width, 10), Color("#0b0a12"))
	boss.draw_rect(Rect2(2, 2, (width - 4.0) * share, 6), UiTheme.GOLD if phases.shifting(slot) else fill)
	for mark in phases.thresholds(slot):
		boss.draw_rect(Rect2(2.0 + (width - 4.0) * mark - 1.0, 1, 2, 8), UiTheme.GOLD)
	var phase := phases.phase_of(slot)
	for k in phase.y:
		var at := Vector2(width - 6.0 * (phase.y - k), -6.0)
		boss.draw_rect(Rect2(at, Vector2(4, 4)), UiTheme.GOLD if k <= phase.x else Color("#3a3446"))
	UiTheme.outline(boss, Rect2(0, 0, width, 10), Color("#ff9a8a"))


## Der Kurs des Krypto-Wals über dem großen Balken, wie ein Börsenchart: die letzten PRICE_SECONDS, steigend grün,
## fallend rot (er knickt eine Sekunde vor jedem Wechsel), vorn ein Pfeil; nach dem Halving zwei Linien, die zweite
## blasser.
const PRICE_SECONDS := 10.0
const PRICE_SAMPLES := 40
const PRICE_SIZE := Vector2(104, 24)
var _price_points := PackedVector2Array()
var _price_colors := PackedColorArray()


func _draw_price(bodies: Array, width: float) -> void:
	if bodies.is_empty():
		return
	var area := Rect2(Vector2(floorf((width - PRICE_SIZE.x) * 0.5), -PRICE_SIZE.y - 22.0), PRICE_SIZE)
	boss.draw_rect(area, Color(0.04, 0.035, 0.07, 0.82))
	UiTheme.outline(boss, area, Color("#3a3446"))
	var inner := area.grow(-3.0)
	boss.draw_line(Vector2(inner.position.x, inner.get_center().y), Vector2(inner.end.x, inner.get_center().y), Color(1, 1, 1, 0.08), 1.0)
	for k in mini(bodies.size(), 2):
		var cycle := float(bodies[k][1])
		var alpha := 1.0 if k == 0 else 0.55
		_price_points.clear()
		_price_colors.clear()
		var last := Vector2.ZERO
		for n in PRICE_SAMPLES + 1:
			var back := PRICE_SECONDS * (1.0 - float(n) / PRICE_SAMPLES)
			var point := Vector2(inner.position.x + inner.size.x * float(n) / PRICE_SAMPLES,
				inner.end.y - inner.size.y * Whale.price(cycle - back))
			if n > 0:
				_price_points.append(last)
				_price_points.append(point)
				var up := point.y <= last.y
				_price_colors.append(Color(0.35, 0.95, 0.45, alpha) if up else Color(1.0, 0.3, 0.25, alpha))
			last = point
		boss.draw_multiline_colors(_price_points, _price_colors, 1.0)
		var rising := Whale.price(cycle) >= Whale.price(cycle - 0.2)
		var tip := last + Vector2(3.0, 0.0)
		var head := PackedVector2Array([tip + Vector2(0, -3), tip + Vector2(3, 1), tip + Vector2(-3, 1)]) if rising \
			else PackedVector2Array([tip + Vector2(0, 3), tip + Vector2(3, -1), tip + Vector2(-3, -1)])
		boss.draw_colored_polygon(head, Color(0.35, 0.95, 0.45, alpha) if rising else Color(1.0, 0.3, 0.25, alpha))


# ---------------------------------------------------------------------------
# Daumenstick: irgendwo hintippen und ziehen

func _input(event: InputEvent) -> void:
	if game.state != Game.State.RUNNING:
		# Aufstieg, Koffer, Pause: Der Stick lässt los. Sonst liefe die Figur danach in die alte Richtung weiter, wenn
		# der Finger in der Zwischenzeit losgelassen hat (das Loslassen käme hier nie an)
		if touch_index >= 0:
			_release_stick()
		return
	if event is InputEventScreenTouch:
		# Auf den Knöpfen unten rechts (Pause, Musik) kein Daumenstick
		if event.pressed and touch_index < 0 and not _on_buttons(event.position) and not _in_fold(event.position):
			touched = true
			touch_index = event.index
			touch_start = event.position
			touch_now = event.position
			touch_vector = Vector2.ZERO
			stick.queue_redraw()
		elif not event.pressed and event.index == touch_index:
			_release_stick()
	elif event is InputEventScreenDrag and event.index == touch_index:
		touch_now = event.position
		var pull: Vector2 = touch_now - touch_start
		if pull.length() > stick_range:
			touch_start = touch_now - pull.normalized() * stick_range
			pull = touch_now - touch_start
		touch_vector = stick_response(pull, stick_range)
		stick.queue_redraw()


## Ausschlag des Sticks → Laufrichtung: in der Totzone nichts, ab STICK_FULL des Radius volles Tempo, dazwischen linear.
static func stick_response(pull: Vector2, reach: float) -> Vector2:
	var length := pull.length()
	var dead := reach * STICK_DEAD
	if length <= dead:
		return Vector2.ZERO
	return pull / length * clampf((length - dead) / (reach * STICK_FULL - dead), 0.0, 1.0)


## Mittig stehendes Teil (Uhr, Hinweis, Ansage, Boss) mit halber Breite half: ohne Faltzone genau mittig, sonst knapp
## daneben (ScreenRegions.dodge_x).
## Stieße es links der Falte an avoid (die Plätze oben links), kommt es rechts daneben.
func _center(control: Control, half: float, avoid := Rect2()) -> float:
	var x := root.size.x * 0.5 - half
	var fold := ScreenRegions.fold_in(root)
	var placed := ScreenRegions.dodge_x(x, half * 2.0, fold, root.size.x)
	if avoid.has_area() and placed < x and placed < avoid.end.x + ScreenRegions.GAP:
		placed = maxf(placed, fold.end.x + ScreenRegions.GAP)
	var shift := placed - x
	control.offset_left = -half + shift
	control.offset_right = half + shift
	return shift


## Uhr: ohne Faltzone in ihrem festen Feld (± 90), sonst so breit wie die Zeit, damit sie dicht neben der Falte steht.
func _place_clock() -> void:
	var half := 90.0
	if ScreenRegions.fold_in(root).has_area():
		half = ceilf(Art.bold().get_string_size(clock.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.size(26)).x * 0.5) + 4.0
	_center(clock, half)


## Faltzone und Kamera (ScreenRegions, iPhone Duo): Uhr, Hinweis, Ansage und Boss-Balken rücken neben die Falte, die Teile
## in den Ecken (Stufe, Zähler, Plätze, Minimap, Turbo, Knöpfe unten rechts) waagerecht aus der Kamera. Ohne reservierte
## Bereiche steht alles wie gebaut. Nach jeder Größenänderung und Änderung der Bereiche.
func _fit_regions() -> void:
	if clock == null or music_box == null:
		return
	_place_clock()
	_fit_hint()
	if banner.text != "":
		_set_banner(banner.text)
	var shift := _center(boss, BOSS_HALF)
	boss_label.offset_left = -130.0 + shift
	boss_label.offset_right = 130.0 + shift
	var cameras := ScreenRegions.cameras_in(root)
	for item: Control in [level_label, kills_label.get_parent(), tokens_label.get_parent(), cache_label.get_parent(), slots,
			minimap, turbo_button, turbo_note, pause_button, map_button, music_box]:
		var old: float = region_shift.get(item, 0.0)
		var rect := item.get_rect()
		rect.position.x -= old
		var moved := ScreenRegions.camera_shift(rect, cameras, root.size.x)
		if moved == old:
			continue
		region_shift[item] = moved
		item.offset_left += moved - old
		item.offset_right += moved - old


## Stick und Knöpfe für dieses Fenster in Spielpixeln (beim Aufbau und nach jeder Größenänderung). Auf Touchgeräten
## größer, damit der Daumen sie sicher trifft.
func _fit_touch() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	# Neue Größe (Auf- oder Zuklappen beim iPhone Duo, gedrehtes Gerät): Der Stick lässt los, seine Mitte läge jetzt woanders,
	# und ob der Finger noch liegt, meldet das Gerät nicht sicher
	if touch_index >= 0:
		_release_stick()
	# Hier stehen die Knöpfe wieder wie gebaut; _fit_regions rückt sie danach neu aus der Kamera
	for item: Control in region_shift:
		item.offset_left -= region_shift[item]
		item.offset_right -= region_shift[item]
	region_shift.clear()
	var scale := ScreenFit.touch_scale(window)
	stick_range = STICK_RANGE * scale
	stick_knob = STICK_KNOB * scale
	# 28 breit: Schrift 16 und Innenrand 6 + 6 (UiTheme). Hoch sind die Knöpfe seit der Schrift von 0.17.12 (Zeile 22) aber
	# 34: Mit 28 gerechnet ragten sie unten 2 Pixel aus dem Bild, ihr unterer Rahmen fehlte (Fund beim Foto der Musik-Tasten,
	# 29.11.2026). Nach oben gerechnet wird darum mit der echten Höhe (tall), am Touchgerät sind sie ohnehin größer.
	var button_size := TOUCH_BUTTON * scale if DisplayServer.is_touchscreen_available() else 28.0
	buttons = button_size
	var tall := maxf(button_size, pause_button.get_minimum_size().y)
	pause_button.offset_left = -4.0 - button_size
	pause_button.offset_top = -4.0 - tall
	map_button.offset_left = -4.0 - button_size
	map_button.offset_top = -8.0 - tall - button_size
	map_button.offset_bottom = -8.0 - tall
	map_button.custom_minimum_size = Vector2(button_size, button_size)
	# So hoch wie die anderen Knöpfe, „TURBO“ samt Leuchte macht ihn breiter
	turbo_button.custom_minimum_size = Vector2(button_size, button_size)
	turbo_button.offset_top = -4.0 - tall
	turbo_button.offset_right = turbo_button.offset_left + button_size
	music_box.offset_left = -202.0 - button_size * 3.0
	music_box.offset_top = -4.0 - tall
	music_box.offset_right = -8.0 - button_size
	for child in music_box.get_children():
		if child is Button:
			(child as Button).custom_minimum_size = Vector2(button_size, button_size)
	_mark_music_keys()
	_fit_regions()


func _on_buttons(point: Vector2) -> bool:
	if pause_button.get_global_rect().has_point(point) or (map_button.visible and map_button.get_global_rect().has_point(point)):
		return true
	# Die Minimap öffnet die Kartenansicht (Antippen), und online liegt deren Knopf über der laufenden Runde
	if minimap.get_global_rect().has_point(point) or (map_view.visible and map_view.back_button.get_global_rect().has_point(point)):
		return true
	# Nur der bereite Turbo-Knopf hält den Daumenstick fern. Läuft der Turbo, zeigt der Knopf es nur noch an; gesperrt
	# liegt er in der Daumenzone jeder Runde ohne die Fähigkeit: Dort startet der Stick trotzdem, ein Tippen ohne Ziehen
	# zeigt den Hinweis (der Knopf bekommt den Druck als Maus)
	if turbo_button.visible and turbo_marked == TurboPanel.Look.READY and turbo_button.get_global_rect().has_point(point):
		return true
	for child in music_box.get_children():
		if child is Button and child.get_global_rect().has_point(point):
			return true
	return false


## Farbe der Uhr: weiß, ab 16 Uhr rot (letzte Stunde, Wunsch von chrizz, 0.33), in den Überstunden gold, beim
## Pflichttermin nach 17 Uhr rot.
static func clock_tone(game_: Game) -> String:
	if game_.overtime_from >= 0.0:
		return "overtime"
	if game_.duty and game_.time >= Game.RUN_LENGTH and not game_.duty_lap:
		return "duty"
	if game_.time >= Game.LAST_HOUR and game_.time < Game.RUN_LENGTH:
		return "last"
	return "normal"


## Turbo-Knopf (TurboPanel.dress): gesperrt grau (der Tipp sagt, wie man ihn freischaltet), bereit (fragt erst) oder,
## wenn er läuft, mit brennender Leuchte und abgeschaltet; der Tipp sagt, was er tut. Solange er sich drücken lässt,
## steht die Taste dabei: am Gamepad der Knopf (dort gibt es keinen Zeiger, der ihn träfe), mit Tastatur und Maus seit
## 0.33 auch die Taste (Wunsch von chrizz: „turbo button mit T aktivierbar“, man sah es nur im Tipp), am Touchgerät
## nichts (TurboPanel.key_label; neu bei jedem Wechsel, InputPrompts.watch).
func _mark_turbo() -> void:
	var look := TurboPanel.look_of(game)
	turbo_marked = look
	var pace := Fmt.num(Game.TURBO_PACE)
	TurboPanel.dress(turbo_button, look, TurboPanel.key_label() if look != TurboPanel.Look.ON else "")
	if look == TurboPanel.Look.ON:
		turbo_button.tooltip_text = Lang.t("Turbo läuft: %s-mal so schnell bis zum Ende der Runde.") % pace
	elif look == TurboPanel.Look.READY:
		turbo_button.tooltip_text = Lang.t("Turbo: die Runde ab jetzt %s-mal so schnell (fragt vorher, %s).") \
			% [pace, Controls.prompt("turbo")]
	else:
		turbo_button.tooltip_text = TurboPanel.locked_hint()


## In der Faltzone (iPhone Duo halb geöffnet) startet kein Daumenstick: Der Finger landet dort eher aus Versehen.
func _in_fold(point: Vector2) -> bool:
	var fold := ScreenRegions.fold_in(root)
	return fold.has_area() and fold.has_point(point - root.get_global_rect().position)


func _release_stick() -> void:
	touch_index = -1
	touch_vector = Vector2.ZERO
	stick.queue_redraw()


func _draw_stick() -> void:
	if touch_index < 0:
		return
	# Berührungen kommen in Fensterkoordinaten, gezeichnet wird in der (auf Handys eingerückten) Fläche. Dunkle Fläche
	# und helle Ränder, damit er auf hellem wie dunklem Boden zu sehen ist
	var center := touch_start - stick.global_position
	stick.draw_circle(center, stick_range, Color(0.04, 0.04, 0.08, 0.22))
	stick.draw_arc(center, stick_range, 0.0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
	# Der Knopf bleibt unter dem Finger (volles Tempo kommt schon vor dem Rand)
	var knob := touch_now - stick.global_position
	stick.draw_circle(knob, stick_knob, Color(1, 1, 1, 0.55))
	stick.draw_arc(knob, stick_knob, 0.0, TAU, 24, Color(0.04, 0.04, 0.08, 0.6), 1.5)


# ---------------------------------------------------------------------------
# Unter der Uhr: Feierabend um 17 Uhr; in Überstunden die Uhr in Gold, darunter, wie lange schon; ab Ebene 2 der
# Pflichttermin, nach 17 Uhr mit roter Uhr, seit wann er läuft

## Was unter der Uhr steht: Ort und Feierabend um 17 Uhr, ab Ebene 2 der Pflichttermin (vor 17 Uhr die Uhrzeit, danach
## seit wann er läuft, nach seinem Fall „Gleich Feierabend!“), in Überstunden wie lange schon (seit dem Feierabend).
static func clock_text(game_: Game) -> String:
	var model := Maps.place(game_.map) + " · "
	if game_.overtime_from >= 0.0:
		return model + Lang.t("Überstunden: %s") % Fmt.overtime(game_.overtime_seconds())
	if game_.duty:
		if game_.duty_lap:
			return model + Lang.t("Gleich Feierabend!")
		if game_.time >= Game.RUN_LENGTH:
			return model + Lang.t("Pflichttermin seit %s") % Fmt.overtime(game_.time - Game.RUN_LENGTH)
		return model + Lang.t("Pflichttermin um 17:00")
	return model + Lang.t("Feierabend um 17:00")


## Handelssaal: Marktindex als Zahl mit Pfeil und Wort, nie nur Farbe („Index 63 ↑ Bullenmarkt“); in der Börsenglocke
## dahinter, wie lange sie noch umkehrt. Leer auf allen anderen Karten.
static func market_text(game_: Game) -> String:
	var market := game_.market
	if market == null:
		return ""
	var arrows := {1: "↑", -1: "↓", 0: "→"}
	var words := {1: "Bullenmarkt", -1: "Bärenmarkt", 0: "Seitwärts"}
	var text := Lang.t("Index %d %s %s") % [roundi(market.index), arrows[market.direction()], Lang.t(words[market.mood()])]
	var left := market.bell_left()
	if left > 0.0:
		text += " · " + Lang.t("Glocke: umgekehrt, %d s") % ceili(left)
	return text


## Singularität: Temperatur als Zahl mit Wort (neben dem Thermometer), etwa „Temperatur 1,4 · kreativ“.
static func temperature_text(game_: Game) -> String:
	var temperature := game_.temperature
	if temperature == null:
		return ""
	var word := Lang.t("präzise")
	match temperature.stage():
		1:
			word = Lang.t("kreativ")
		2:
			word = Lang.t("wild")
	return Lang.t("Temperatur %s · %s") % [Fmt.num(snappedf(temperature.value, 0.1), 1), word]


func _refresh_temperature() -> void:
	if game.temperature == null:
		return
	var text := temperature_text(game)
	temperature_label.visible = true
	# Ohne Marktzeile rückt sie an deren Platz
	temperature_label.offset_top = BAR_HEIGHT + (64.0 if game.market != null else 47.0)
	if shown.get("temperature", "") != text:
		_set_text(temperature_label, "temperature", text)
		var stage := game.temperature.stage()
		temperature_label.add_theme_color_override("font_color", UiTheme.INK if stage == 0 else (UiTheme.GOLD if stage == 1 else UiTheme.RED))
		_fit_hint()


func _refresh_market() -> void:
	_refresh_temperature()
	if game.market == null:
		return
	var text := market_text(game)
	market_label.visible = true
	if shown.get("market", "") != text:
		_set_text(market_label, "market", text)
		var tone := game.market.mood()
		market_label.add_theme_color_override("font_color", UiTheme.GREEN if tone > 0 else (UiTheme.RED if tone < 0 else UiTheme.INK))
		_fit_hint()


func _refresh_hint() -> void:
	_refresh_market()
	# Die Farbe vor allem anderen: Auch auf Ebene 1 wird die Uhr um 16 Uhr rot (Befund von Codex: vorher kam sie dort nie an)
	var tone := clock_tone(game)
	if shown.get("tone", "normal") != tone:
		shown["tone"] = tone
		var colors := {"normal": UiTheme.INK, "last": UiTheme.RED, "overtime": UiTheme.GOLD, "duty": UiTheme.RED}
		clock.add_theme_color_override("font_color", colors[tone])
	# Ebene 1 bis 17 Uhr steht dort immer dasselbe (seit _ready): nicht je Bild neu bauen
	if game.overtime_from < 0.0 and not game.duty:
		return
	var hint := clock_text(game)
	if shown.get("hint", "") != hint:
		_set_text(clock_hint, "hint", hint)
		_fit_hint()
