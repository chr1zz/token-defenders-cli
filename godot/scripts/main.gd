extends Node
## Einstieg: richtet Eingabe, Bildschirm und Ton ein und wechselt zwischen Titelbild und Spiel.

var sfx: Sfx
## Charakter-Code, Token-Cache und Weiterbildung
var profile: Profile
var title: TitleScreen
var game: Game
var hero_ids: Array = ["marius"]
var map_id := "buero"
## Verbindung zum Koop-Server; bleibt über Titelbild und Runden hinweg bestehen
var koop: KoopClient
## Online-Koop über Steam (nur wenn Steam läuft): Lobby, Einladungen, Gastgeber spielt den Server
var steam_coop: SteamCoop
var toast: AchievementToast
## Erfolge während einer Runde an diesem Gerät etwa jede Sekunde prüfen
const LIVE_CHECK := 1.0
var live_timer := 0.0
## Leerlauf (Titelbild, Pause, Aufstieg, Koffer, Rundenende): Desktop und Steam Deck zeichnen dann nur, wenn sich etwas
## ändert (OS.low_processor_usage_mode), und der Bildschirm darf ausgehen; in der laufenden Runde wieder voll. Nicht im
## Fotorundgang (der liest das Bild aus), nicht online als Gast (dort treibt der Server) und nicht, solange das
## Steam-Overlay offen ist (overlay). docs/leistung-review.md A1
var idle := false
var photo_tour := false
## Steam-Overlay offen (SteamBridge.overlay_changed): Steam zeichnet Overlay und Bildschirmtastatur in die Bilder des
## Spiels. Im Leerlauf kamen keine neuen, das Overlay stand oder ruckelte (Ablehnung durch Valve am 02.12.2026: „The
## virtual keyboard freezes the game/makes the game really slow.“); solange es offen ist, zeichnet das Spiel voll.
var overlay := false
## Zuschaumodus: Das Spielermodell (HumanPilot, Autopilot v3) spielt selbst, etwa um zu sehen, ob es
## menschlich wirkt. Im Browser über ?zuschauen=profi, sonst über -- --zuschauen=profi (Spielertyp oder
## Fertigkeit von 0 bis 1, ohne Wert gelegenheit); nach jeder Runde gleich die nächste. Nichts davon zählt:
## keine Erfolge, keine Bestleistung, keine Rundenstatistik, kein Token-Cache.
var watch := ""


func _ready() -> void:
	# Vor allem anderen: Steam starten und den Branch fragen (Presse-Modus: eigener Spielstand, also bevor einer gelesen wird)
	Presse.erkennen()
	# Steam startet das Spiel neu (auch auf dem Presse-Branch): beenden, ohne einen Spielstand anzufassen
	if SteamBridge.restarting:
		set_process(false)
		set_process_unhandled_input(false)
		return
	# Spielstände aus der Zeit, als das Spiel noch Token Survivors hieß
	Settings.migrate()
	# Spielstände als Firmen (seit 0.28): der bisherige wird Firma 1
	Companies.ensure()
	Lang.setup()
	if Lang.cjk():
		Art.load_cjk(self)
	InputSetup.setup()
	ScreenFit.attach(get_window())
	# Faltzone und Kamera (iPhone Duo über das iOS-Plugin), vor allem, was sich danach ausrichtet
	add_child(ScreenRegions.new())
	get_window().size_changed.connect(_on_resized)
	get_window().title = "Token Defenders"
	sfx = Sfx.new()
	add_child(sfx)
	Achievements.load_cached()
	toast = AchievementToast.new()
	add_child(toast)
	Achievements.announce = toast.add
	var bridge := SteamBridge.new()
	add_child(bridge)
	if SteamBridge.running and str(Settings.read("sprache", "")) == "":
		Lang.set_language(Lang.from_steam(str(SteamBridge.steam.call("getCurrentGameLanguage"))), false)
	bridge.overlay_changed.connect(_on_overlay)
	add_child(InputPrompts.new())
	_restore_fullscreen()
	profile = Profile.new()
	add_child(profile)
	add_child(RunLog.new())
	profile.changed.connect(func() -> void: Achievements.check_meta())
	# Was nicht an einer Runde hängt (übernommene Stände, Weiterbildung), gleich beim Start, nicht erst nach der
	# nächsten Runde oder dem Abgleich mit dem Server
	Achievements.check_meta()
	# Alte Stände für die Freischaltungen übernehmen (auch das gespeicherte Stück der Vibes), bevor das Titelbild, N
	# oder B etwas ändern können
	Unlocks.migrate()
	koop = KoopClient.new()
	add_child(koop)
	koop.started.connect(start_online)
	koop.closed.connect(_on_koop_closed)
	# Online-Koop über Steam nur, solange er offen ist (TitleScreen.ONLINE_OPEN); Koop an einem Gerät und Remote Play
	# Together brauchen ihn nicht
	if SteamBridge.running and TitleScreen.ONLINE_OPEN:
		steam_coop = SteamCoop.new()
		add_child(steam_coop)
		steam_coop.setup(koop, SteamBridge.steam)
		steam_coop.joining.connect(_on_steam_joining)
	watch = _watch_persona()
	show_title()
	# Fotorundgang (Simulator iPhone Duo im iOS-Workflow): statt zu spielen
	photo_tour = OS.get_environment(PhotoTour.ENV) != ""
	if photo_tour:
		_photo_tour.call_deferred()
	# Gestartet über eine Einladung: gleich der Lobby beitreten
	if steam_coop != null:
		var lobby := SteamCoop.lobby_from_args(OS.get_cmdline_args())
		if lobby != 0:
			steam_coop.join.call_deferred(lobby)


## Titelbild; mit lobby gleich in der Lobby des Online-Koops (nach einer Runde).
## Andere Sprache im Titelbild: im Web die Schrift dazu holen (Japanisch braucht die eigene Fassung, die erst jetzt gefragt
## ist; zurück aus Japanisch fehlt die Ersatzschrift für Firmennamen in Kana und Kanji), dann den Titel neu. Der Titel
## wird gleich neu gebaut, die Anfrage hängt deshalb hier.
func _on_language_changed() -> void:
	Art.load_cjk(self)
	show_title()


func show_title(lobby: bool = false) -> void:
	_clear()
	title = TitleScreen.new()
	title.koop = koop
	title.steam_coop = steam_coop
	title.play_requested.connect(start_game)
	title.daily_requested.connect(start_daily)
	title.language_changed.connect(_on_language_changed)
	add_child(title)
	if lobby:
		title.open_lobby()
	SteamBridge.presence("#Status_Lobby" if lobby else "#Status_Menu")
	Sfx.start_music()


## Online-Runde: das Abbild der Runde, die der Koop-Server rechnet.
func start_online(info: Dictionary) -> void:
	_clear()
	if watch == "":
		Efforts.settle()
	game = Game.new(int(info["seed"]), true, info["heroes"], str(info["map"]), Efforts.clean(info.get("effort", Efforts.DEFAULT)))
	Achievements.start_run()
	Unlocks.at_run_start = Unlocks.open_names()
	game.skills = info.get("skills", [])
	game.replica = true
	# Das Abbild rechnet keine Treffer; gemessen hat der Koop-Server, sein Ergebnis kommt mit „ende“
	game.measuring = false
	game.net = koop
	game.me = int(info["you"])
	game.restart_requested.connect(show_title.bind(true))
	game.secret_down.connect(_on_secret_down)
	game.yacht_down.connect(_on_yacht_down)
	game.title_requested.connect(func() -> void:
		koop.leave()
		if steam_coop != null:
			steam_coop.leave()
		show_title())
	add_child(game)
	koop.game = game
	SteamBridge.presence("#Status_Coop", {"karte": str(info["map"])})


## Einladung über Steam angenommen: auch aus einer laufenden Runde zurück ins Titelbild, dort verbinden.
func _on_steam_joining() -> void:
	if title == null:
		show_title()
	title.show_steam_joining()


## Verbindung weg. In der Runde: Meldung, nach drei Sekunden zum Titelbild. Mitten in den Überstunden: bis zum letzten
## Spielstand verbuchen (Game.overtime_cut_off), das Fenster am Ende bleibt. Schon am Ende (auch beim Warten auf die
## Abstimmung über Überstunden): nur die Meldung im Fenster, Überstunden gibt es keine mehr.
func _on_koop_closed() -> void:
	if game == null or not game.replica:
		return
	var host_gone := steam_coop != null and steam_coop.active() and not steam_coop.is_host()
	var text := Lang.t("Verbindung zum Gastgeber verloren.") if host_gone else Lang.t("Verbindung zum Koop-Server verloren.")
	if steam_coop != null:
		steam_coop.leave()
	if game.state != Game.State.OVER and game.in_overtime():
		game.overtime_cut_off()
	if game.state == Game.State.OVER:
		if game.hud != null:
			game.hud.end_panel.connection_lost(text)
		return
	game.announce(text)
	# Nur diese Runde geht nach drei Sekunden zum Titelbild; hat jemand inzwischen eine neue Online-Runde begonnen, bleibt sie
	# (Befund von Codex; verglichen wird die Kennung der Instanz, weil ein neues Spiel an der Stelle des alten stehen kann)
	var lost := game.get_instance_id()
	get_tree().create_timer(3.0).timeout.connect(func() -> void:
		if game != null and game.replica and game.get_instance_id() == lost:
			show_title())


## Eine Runde mit einer Figur oder, im Koop, mehreren; ohne Angaben dieselben wie zuletzt.
func start_game(ids: Array = [], map: String = "") -> void:
	if not ids.is_empty():
		hero_ids = ids
	if map != "":
		map_id = map
	_clear()
	SteamBridge.presence("#Status_Local" if hero_ids.size() > 1 else "#Status_Solo", {"karte": map_id})
	# Vorauswahl festschreiben (neue Spieler am Touch: niedrig), bevor die Runde zählt (Efforts.settle)
	if watch == "":
		Efforts.settle()
	game = Game.new(-1, true, hero_ids, map_id, Efforts.chosen())
	# Gemessen wird nur für die Rundenstatistik, also nur wenn sie an ist (im Zuschaumodus zählt nichts)
	game.measuring = RunLog.enabled() and watch == ""
	if watch != "":
		_watch(game)
	Achievements.start_run()
	Unlocks.at_run_start = Unlocks.open_names()
	live_timer = 0.0
	# An einem Gerät gilt die eigene Weiterbildung für alle Figuren (ausgeschaltet: keine), mit den beschafften Waffen
	for k in hero_ids.size():
		game.skills.append(Profile.active_skills())
	# Alles offen (Testphase, Unlocks.all_open): alle Waffen im Aufstieg
	game.set_arsenal("alle" if Unlocks.all_open() else "beschafft")
	# Allein die Startwaffe vom Charakterbildschirm; im Koop an einem Gerät und beim Zuschauen die eigene
	if hero_ids.size() == 1 and watch == "":
		game.start_weapons = [Loadout.weapon(str(hero_ids[0]))]
		# Der Kollege vom Charakterbildschirm (seit 0.32, Interns), wenn einer gewählt ist
		if Interns.chosen() != "":
			game.start_interns = [Interns.chosen()]
	# Modifier nur auf Orten, die auf max geschafft sind (Modifiers); beim Zuschauen keine
	var modifiers := Modifiers.active_for(map_id) if watch == "" else []
	if not modifiers.is_empty():
		game.modifiers = modifiers
		game.use_map(Modifiers.apply(game.map, modifiers))
	# Turbo ist eine Einstellung des Kontos (auch ohne Upskilling, im Koop an einem Gerät für alle), frei nach dem ersten
	# Feierabend der Firma (Unlocks.turbo_open); vorher steht der Knopf grau da. Beim Zuschauen spielt der Autopilot, da
	# gibt es den Knopf nicht
	game.turbo_offered = watch == ""
	game.turbo_ready = Unlocks.turbo_open() and watch == ""
	game.restart_requested.connect(start_game.bind(hero_ids, map_id))
	game.title_requested.connect(show_title)
	game.secret_down.connect(_on_secret_down)
	# Solange Die Grafikkarte nicht beschafft ist, steckt sie beim ersten Sieg über den CEO in einem Backofen
	game.gpu_pending = watch == "" and not Unlocks.secret_weapon_found()
	game.gpu_found.connect(_on_gpu_found)
	# Ebenso das Offshore-Konto beim ersten Sieg über den Yacht-Investor (Schließfach-Koffer); gefunden steht es im Pool
	# der Gegenstände, aber nur in echten Runden (beschaffte Waffen, nicht beim Zuschauen; der Tagesauftrag läuft mit „alle“)
	game.yacht_down.connect(_on_yacht_down)
	game.offshore_found.connect(_on_offshore_found)
	game.offshore_pending = watch == "" and not Items.SECRET_PASSIVES[0] in Achievements.lists.get("beschaffung", [])
	game.offshore_open = watch == "" and Unlocks.offshore_found() and game.arsenal != "start"
	add_child(game)
	if watch != "":
		game.announce(Lang.t("Zuschauen: Autopilot v3 (%s)") % watch)


## Tagesauftrag: die feste Runde des Tages (Daily), ohne Weiterbildung; Nochmal spielt denselben Auftrag noch einmal.
func start_daily(day: Dictionary) -> void:
	_clear()
	Efforts.settle()
	SteamBridge.presence("#Status_Solo", {"karte": str(day["map"])})
	game = Daily.make_game(day)
	game.measuring = RunLog.enabled()
	# Der Tagesauftrag ist ohne Upskilling, der Turbo ist aber kein Vorteil (Skills.SPECIALS); vor dem ersten Feierabend
	# grau
	game.turbo_offered = true
	game.turbo_ready = Unlocks.turbo_open()
	Achievements.start_run()
	Unlocks.at_run_start = Unlocks.open_names()
	live_timer = 0.0
	game.restart_requested.connect(start_daily.bind(day))
	game.title_requested.connect(show_title)
	add_child(game)


## Zuschaumodus: alle Figuren mit dem Spielermodell, nach dem Ende drei Sekunden warten, dann die nächste
## Runde. Mit Autopilot verbucht das Spiel am Ende nichts (Game._finish).
func _watch(round_game: Game) -> void:
	var persona: Variant = float(watch) if watch.is_valid_float() else watch
	round_game.autopilot = HumanPilot.new(round_game, 0, persona)
	for k in range(1, hero_ids.size()):
		round_game.bots[k] = HumanPilot.new(round_game, k, persona)
	round_game.ended.connect(func(_result: Dictionary) -> void:
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if game == round_game and game.state == Game.State.OVER:
				start_game()))


## Spielertyp für den Zuschaumodus aus der Adresse (?zuschauen=…) oder der Befehlszeile, sonst leer.
static func _watch_persona() -> String:
	var value := "-"
	if OS.has_feature("web"):
		value = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('zuschauen') ?? '-'", true))
	else:
		for arg in OS.get_cmdline_user_args():
			if arg == "--zuschauen" or arg.begins_with("--zuschauen="):
				value = arg.get_slice("=", 1) if arg.contains("=") else ""
	if value == "-":
		return ""
	return value if value in HumanPilot.PERSONAS or value.is_valid_float() else "gelegenheit"


func _clear() -> void:
	if title != null:
		title.queue_free()
		title = null
	if game != null:
		# Lag der Backofen des CEO (oder der Schließfach-Koffer des Yacht-Investors) noch, gilt der Fund trotzdem
		# (Game.settle_gpu)
		game.settle_gpu()
		game.queue_free()
		game = null
	# Nachzügler vom Server (wer in Überstunden schon Feierabend gemacht hat, ist noch im Raum) treffen keine alte Runde
	if koop != null:
		koop.game = null


## Der geheime Boss fiel (Game.secret_down, CEO in Leather Jacket): Sein Erfolg kommt über ein Ereignis, weil nach 17 Uhr
## keine Erfolge der Runde mehr geprüft werden (wie „Mitarbeiter des Monats“); nicht mit Testtasten, nicht beim Zuschauen
## und nicht im Tagesauftrag. Online meldet ihn das Abbild, sobald er verblasst; dort (ohne Backofen) kommt mit dem ersten
## Sieg auch gleich Die Grafikkarte in die Beschaffung.
func _on_secret_down() -> void:
	if game == null or game.cheated or game.autopilot != null or not game.daily.is_empty():
		return
	if game.replica and Unlocks.find_secret_weapon():
		game.announce(Lang.t("Er lässt etwas fallen: Die Grafikkarte! Ab jetzt in der Beschaffung."), true)
	Achievements.unlock("CEO_LEDER")


## Der geheime Gast der Steueroase fiel (Game.yacht_down, Yacht-Investor): sein Erfolg über ein Ereignis wie beim CEO.
## Online kommt mit dem ersten Sieg auch gleich das Offshore-Konto in den Pool (dort gibt es keinen Schließfach-Koffer).
func _on_yacht_down() -> void:
	if game == null or game.cheated or game.autopilot != null or not game.daily.is_empty():
		return
	if game.replica and Unlocks.find_offshore():
		game.announce(Lang.t("Er lässt etwas fallen: das Offshore-Konto! Ab jetzt im Pool der Gegenstände."), true)
	Achievements.unlock("YACHT_GUEST")


## Der Schließfach-Koffer des Yacht-Investors ist offen (Game.offshore_found): Das Offshore-Konto liegt ab jetzt im Pool.
## Mit Show (VaultShow) sagt die es selbst, sonst eine Ansage.
func _on_offshore_found(shown: bool) -> void:
	if game == null or game.cheated or game.autopilot != null or not game.daily.is_empty():
		return
	if Unlocks.find_offshore() and not shown and game.state != Game.State.OVER and is_instance_valid(game.hud):
		game.announce(Lang.t("Er lässt etwas fallen: das Offshore-Konto! Ab jetzt im Pool der Gegenstände."), true)


## Der Backofen des CEO in Leather Jacket ist offen (Game.gpu_found): Die Grafikkarte liegt ab jetzt in der Beschaffung.
## Mit Show (OvenShow) sagt die es selbst, sonst (ein Bot hob ihn auf, die Runde endete vorher) eine Ansage.
func _on_gpu_found(shown: bool) -> void:
	if game == null or game.cheated or game.autopilot != null or not game.daily.is_empty():
		return
	if Unlocks.find_secret_weapon() and not shown and game.state != Game.State.OVER and is_instance_valid(game.hud):
		game.announce(Lang.t("Er lässt etwas fallen: Die Grafikkarte! Ab jetzt in der Beschaffung."), true)


## Erfolge, die schon während der Runde feststehen, gleich freischalten (Achievements.check_live).
## Online rechnet der Server, dort zählt erst das Rundenende.
func _process(delta: float) -> void:
	_update_idle()
	# Im Zuschaumodus spielt der Autopilot, da gibt es keine Erfolge; im Tagesauftrag auch nicht, in Überstunden keine
	# der Runde (die Statistik bucht EndPanel.commit_overtime an ihrem Ende)
	if game == null or game.replica or game.state != Game.State.RUNNING or game.autopilot != null or not game.live_achievements():
		return
	live_timer += delta
	if live_timer >= LIVE_CHECK:
		live_timer = 0.0
		Achievements.check_live(game.summary(), range(game.players.size()))


func _update_idle() -> void:
	var now := not photo_tour and not overlay and (title != null or (game != null and not game.replica and game.state != Game.State.RUNNING))
	if now == idle:
		return
	idle = now
	OS.low_processor_usage_mode = now
	# Im Leerlauf rund 60 Durchläufe je Sekunde statt Godots 145 (6,9 ms Schlaf); gemessen im Titelbild 8 statt 47
	# gezeichnete Bilder je Sekunde
	OS.low_processor_usage_mode_sleep_usec = 16667 if now else 6900
	DisplayServer.screen_set_keep_on(not now)


## Fotorundgang (PhotoTour), gestartet über die Umgebungsvariable TOKENDEFENDERS_FOTO, etwa im Simulator iPhone Duo
## (.github/workflows/ios-simulator.yml). Jede Station bleibt PHOTO_HOLD Sekunden stehen; ihr Name steht so lange in
## user://fotos/szene.txt, damit der Workflow von außen ein Bildschirmfoto des Geräts machen kann. Mit dem Wert
## „warten“ (auch „warten:<Vorsilbe>“ für die Namen, etwa „warten:innen_“) bleibt sie stehen, bis der Workflow ihren Namen
## nach user://fotos/weiter.txt schreibt (höchstens PHOTO_WAIT Sekunden): Bildschirmfotos im Simulator dauern mehrere
## Sekunden, sonst wäre die Station schon weiter. Dazu legt der Rundgang
## je Station ein Bild des Spiels ab und schreibt in bericht.txt Fenster, Stufe, Ränder und die reservierten Bereiche
## (Faltzone, Kamera) samt dem Text des Plugins TdScreen; am Ende steht dort FERTIG.
const PHOTO_HOLD := 6.0
const PHOTO_WAIT := 60.0
const PHOTO_FOLDER := "user://fotos"
## Mit dem Workflow abgestimmt (TOKENDEFENDERS_FOTO=warten)
var photo_wait := false


func _photo_tour() -> void:
	DirAccess.make_dir_recursive_absolute(PHOTO_FOLDER)
	var tour := PhotoTour.new(self, _tour_photo)
	var mode := OS.get_environment(PhotoTour.ENV)
	photo_wait = mode.begins_with("warten")
	var prefix := mode.get_slice(":", 1) if mode.contains(":") else ""
	if mode.get_slice_count(":") > 2 and Maps.get_map(mode.get_slice(":", 2))["id"] == mode.get_slice(":", 2):
		tour.map = mode.get_slice(":", 2)
	# Das Plugin fragt viermal je Sekunde nach: erst danach stehen die Bereiche fest
	await get_tree().create_timer(2.0).timeout
	_tour_note("Start %s, Daten in %s" % [prefix, ProjectSettings.globalize_path(PHOTO_FOLDER)])
	await tour.title_scenes(prefix)
	await tour.round_scenes(prefix)
	_tour_note("FERTIG " + prefix)


func _tour_photo(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var window := get_window()
	get_viewport().get_texture().get_image().save_png(PHOTO_FOLDER.path_join(name + ".png"))
	var scene := FileAccess.open(PHOTO_FOLDER.path_join("szene.txt"), FileAccess.WRITE)
	scene.store_string(name)
	scene.close()
	_tour_note("%s: Fenster %s, Stufe %s, Spielpixel %s, Ränder %s, Bildschirm %sx, Faltzonen %s, Kameras %s, Plugin „%s“" % [
		name, window.size, window.content_scale_factor, get_viewport().get_visible_rect().size,
		ScreenFit.safe_margins(window), DisplayServer.screen_get_scale(), ScreenRegions.folds, ScreenRegions.cameras,
		OS.get_environment(ScreenRegions.ENV)])
	if not photo_wait:
		await get_tree().create_timer(PHOTO_HOLD).timeout
		return
	var go_on := PHOTO_FOLDER.path_join("weiter.txt")
	var waited := 0.0
	while waited < PHOTO_WAIT:
		if FileAccess.file_exists(go_on) and FileAccess.get_file_as_string(go_on).strip_edges() == name:
			return
		await get_tree().create_timer(0.25).timeout
		waited += 0.25


func _tour_note(line: String) -> void:
	print("RUNDGANG ", line)
	var path := PHOTO_FOLDER.path_join("bericht.txt")
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(line)
	file.close()


## Steam-Overlay geöffnet: kein Leerlauf, solange es offen ist (overlay, gleich umgeschaltet, nicht erst im nächsten
## Durchlauf); eine Runde ohne Online-Koop hält an; online läuft sie für die anderen weiter, das Menü geht auf, und solange
## steuert der Autopilot die eigene Figur.
func _on_overlay(active: bool) -> void:
	overlay = active
	_update_idle()
	if not active or game == null or game.state != Game.State.RUNNING:
		return
	if not game.replica or (game.hud != null and not game.hud.pause_panel.visible):
		game.toggle_pause()


## Handy hochkant im Browser: Die Seite zeigt den Hinweis zu drehen; eine Runde ohne Online-Koop hält an, online geht
## das Menü auf (wie beim Steam-Overlay).
func _on_resized() -> void:
	if game == null or game.state != Game.State.RUNNING or not ScreenFit.portrait_touch(get_window()):
		return
	if not game.replica or (game.hud != null and not game.hud.pause_panel.visible):
		game.toggle_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fullscreen") and not OS.has_feature("mobile"):
		set_fullscreen(not is_fullscreen())
		get_viewport().set_input_as_handled()


static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


## Vollbild an oder aus; auf dem Desktop gemerkt fürs nächste Mal. Im Browser fragt Godot die Seite nach Vollbild (geht
## nur gleich nach einem Tippen oder Klick, also von einem Knopf aus); auf Android sperrt das Spiel dann aufs Querformat.
static func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	if not OS.has_feature("web"):
		Settings.write("vollbild", on)
	elif on:
		JavaScriptBridge.eval("setTimeout(() => { try { screen.orientation.lock('landscape').catch(() => {}); } catch (e) {} }, 400)", true)


## Kann diese Fassung ins Vollbild? Auf dem iPhone erlaubt Safari Seiten kein Vollbild: Dort zeigt der Knopf, wie man
## das Spiel auf den Home-Bildschirm legt (dann startet es ohne Leisten, siehe apple-mobile-web-app-capable im Export).
static func fullscreen_possible() -> bool:
	return OS.has_feature("pc") or (OS.has_feature("web") and not OS.has_feature("web_ios"))


## Desktop: wie zuletzt; auf dem Steam Deck immer Vollbild.
func _restore_fullscreen() -> void:
	if not OS.has_feature("pc"):
		return
	if SteamBridge.on_deck() or bool(Settings.read("vollbild", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
