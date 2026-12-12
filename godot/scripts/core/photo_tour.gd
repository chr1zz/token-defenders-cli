class_name PhotoTour
extends RefCounted
## Rundgang durch die Oberfläche für Bildschirmfotos (kein Spiel, nichts zählt): Titelbild (bei frischem Stand vorher
## der Name der Firma), Figuren- und Ortswahl, Upskilling, Enzyklopädie, Firmen, Charakterbildschirm, dann eine
## vorgespulte Runde mit Hud, Aufstieg, Koffer-Show, Koffer, Pause und Endfenster.
## An jeder Station ruft er shoot mit ihrem Namen und wartet, bis es fertig ist. Die Runde hat Testtasten gedrückt
## (Game.cheated), damit zählt nichts: keine Erfolge, keine Bestleistung, keine Rundenstatistik, kein Token-Cache.
## Genutzt von tools/duofoto.gd (am Desktop, mehrere Fenstergrößen) und, gestartet über die Umgebungsvariable ENV, im
## Spiel selbst (Main._photo_tour: der Lauf im Simulator iPhone Duo, .github/workflows/ios-simulator.yml).

const ENV := "TOKENDEFENDERS_FOTO"

var main: Node
var tree: SceneTree
var shoot: Callable
## Ort der Runde (ENV „warten:prefix:handelssaal“ oder „:prefix:handelssaal“). Außer dem Großraumbüro spult die Runde bis
## nach 17 Uhr vor, damit Pflichttermin und Endboss auf die Fotos kommen (Probe neuer Karten am Gerät).
var map := "buero"


func _init(main_: Node, shoot_: Callable) -> void:
	main = main_
	# Über die Hauptschleife: In SceneTree._initialize (tools/duofoto.gd) kennt main seinen Baum noch nicht
	tree = Engine.get_main_loop() as SceneTree
	shoot = shoot_


func frames(count: int) -> void:
	for k in count:
		await tree.process_frame


func title_scenes(tag: String) -> void:
	main.show_title()
	await frames(3)
	var title: TitleScreen = main.title
	# Frischer Stand (Simulator): Erst fragt das Spiel nach dem Namen der Firma (seit 0.28)
	if title.companies_panel.visible:
		title.companies_panel.name_edit.text = "Token & Partner"
		title.companies_panel._check_name()
		await frames(3)
		await shoot.call(tag + "00_firmenname")
		title.companies_panel._confirm()
		await frames(3)
	await shoot.call(tag + "01_menue")
	title._start_picking(1)
	await frames(3)
	await shoot.call(tag + "02_figuren")
	title.chosen_heroes.append("marius")
	title._show(title.maps_panel)
	await frames(3)
	await shoot.call(tag + "03_orte")
	title._show(title.skills_panel)
	await frames(3)
	await shoot.call(tag + "04_upskilling")
	title._show(title.encyclopedia_panel)
	title.encyclopedia_panel.open()
	await frames(3)
	await shoot.call(tag + "05_enzyklopaedie")
	title._show(title.companies_panel)
	title.companies_panel.open()
	await frames(3)
	await shoot.call(tag + "06_firmen")
	title.chosen_heroes.clear()
	title.chosen_heroes.append("marius")
	title._show(title.character_panel)
	title.character_panel.open("marius")
	await frames(3)
	await shoot.call(tag + "07_charakter")


## Runde im Großraumbüro, mit allen Waffen auf höchster Stufe bis 420 s vorgespult, der CFO kommt dazu.
func start_round() -> Game:
	main.start_game(["marius"], map)
	var game: Game = main.game
	# Fotos ohne Auftritt des Endbosses (BossShow), sonst ist das Bild abgedunkelt
	game.show.intros = false
	game.cheated = true
	game.measuring = false
	game.debug_god = true
	await frames(2)
	game._debug_key(KEY_F9)
	# Andere Orte: bis kurz nach dem Endboss des Orts (Ebene 1 um 16 Uhr, sonst der Pflichttermin um 17 Uhr)
	var until := 420.0
	if map != "buero":
		until = 905.0
		for ev in game.spawner.events:
			if ev[1] == "duty" or (ev[1] == "finale" and not game.duty):
				until = float(ev[0]) + 5.0
				break
	while game.time < until:
		game.step(1.0 / 30.0)
	# Was beim Vorspulen aufging (Aufstieg, Koffer), zu; ohne Fokus (Xvfb) hält die Runde sonst an
	game.pending_levels = 0
	game.hud.hide_panels()
	game.state = Game.State.RUNNING
	if map == "buero":
		game.spawner._event([game.time, "cfo", 1, ""])
	await frames(20)
	return game


func round_scenes(tag: String) -> void:
	var game := await start_round()
	await shoot.call(tag + "10_hud")
	if map != "buero":
		# Ein paar Sekunden echter Lauf mit dem Endboss im Bild
		for k in 90:
			game.step(1.0 / 30.0)
		game.pending_levels = 0
		game.hud.hide_panels()
		game.state = Game.State.RUNNING
		await frames(10)
		await shoot.call(tag + "10b_endboss")
	game.state = Game.State.LEVEL_UP
	game._offer()
	await frames(6)
	await shoot.call(tag + "11_aufstieg")
	game.hud.hide_panels()
	game.state = Game.State.RUNNING
	game.open_chest(3, 0.0, 0.0)
	await frames(75)
	await shoot.call(tag + "12_koffer_show")
	game.hud.chest_show.advance(30.0)
	await frames(10)
	await shoot.call(tag + "13_koffer")
	game.close_chest()
	game.toggle_pause()
	await frames(4)
	await shoot.call(tag + "14_pause")
	game.toggle_pause()
	game._finish(true)
	await frames(90)
	# Der Rückblick (RecapShow) kommt vor dem Endfenster: abschließen, dann aufs Endfenster warten
	if game.hud.recap_show.playing:
		game.hud.recap_show.finish()
		await frames(3)
	# Das Foto zeigt den Endstand, nicht die Einblendung (EndReveal)
	game.hud.end_panel.reveal.skip()
	await frames(3)
	await shoot.call(tag + "15_ende")
