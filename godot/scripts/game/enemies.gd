class_name Enemies
extends Node2D
## Alle Gegner als Felder statt einzelner Knoten: Lage, Leben, Tempo, Treffer. Bewegt jeden zur nächsten
## Figur, je Sorte auf eigene Art (EnemyTypes.Style: im Rudel, im Zickzack, auf Abstand, von der Seite, in
## Sätzen, auf dem Bürostuhl in Schüben; Fähigkeiten wie Sprung, Ansturm und Würfe entscheidet Tactics), schiebt sie
## auseinander, führt ein Raster um die Mitte der Figuren für schnelle Abfragen und zeigt sie über einen Vorrat an
## Sprite2D (y-sortiert zusammen mit den Figuren). Lage ist die Körpermitte.
##
## Mauern (Walls): Hinter Wänden ersetzt die Richtung aus dem Flow-Field die Richtung zur Figur (die Laufstile biegen davon
## ab, Fähigkeiten beginnen erst wieder mit freier Bahn), mit freier Bahn bleibt alles wie bisher. Gegen Durchrutschen (dünne
## Wand, starker Rückstoß, ein Ansturm) läuft der Weg eines Schritts nahe an Wänden in Teilschritten zu höchstens SUB_STEP
## Pixeln (_avoid_obstacles). Wer springt, kommt nur über Möbel und Stellwände, Krypto-Schwärme fliegen über Wände. Kein Gegner
## entsteht in einer Wand (spawn, Neuaufstellen: Walls.free_spot).

const CAP := 420
## Bilder je Zeile in enemies.png: vier Laufbilder, Ausholen, Ausführen (Sprung, Ansturm)
const COLUMNS := 6
const POSE_WINDUP := 4
const POSE_DASH := 5
## Getönte Blöcke in enemies.png rechts neben dem ungetönten, je COLUMNS Bilder breit (tools/sprites.py ENEMY_TINTS):
## 1 aufblitzen, 2 abgesichert (gold), 3 und 4 Stimmung Tempo pumpt (grün) und fällt ab (rot), 5 und 6 Abgang weiß
## und blasser, 7 bis 9 rotes Glühen beim Ausholen. Gegner aus diesem Atlas wählen die Tönung über das Einzelbild statt
## über modulate: Eine Tönung je Knoten bricht im Renderer die Bündelung der Bilder (im Spätspiel auf max über 140
## Zeichenaufrufe mehr je Bild), ein anderes Einzelbild nicht. Für das Metaverse dazu 10 grobe Silhouette im Render-Nebel
## (TINT_LOD), 11 rot-cyane Doppelkontur im Hype (TINT_RGB), 12 Drahtgitter der anderen Ebene im Reality Shift (TINT_WIRE).
## Für die Singularität 13 und 14 halluziniert (TINT_DREAM: blass, halb durchsichtig, gestrichelter Umriss, die Striche
## im zweiten Block weitergerückt; _sync wechselt DREAM_SWAPS-mal je Sekunde).
const TINTS := 15
const TINT_LOD := 10
const TINT_RGB := 11
const TINT_WIRE := 12
const TINT_DREAM := 13
## Halluzinierte Gegner: so oft je Sekunde rücken die Striche ihres Umrisses weiter (höchstens 3 Wechsel, kein Blinken)
const DREAM_SWAPS := 3.0
## Erinnerungen der Singularität (Endbosse vergangener Ebenen, Spawner._memory): eigene Bilder blass und durchscheinend
## über modulate (jeder Boss hat seine eigene Textur und damit ohnehin seinen eigenen Zeichenaufruf)
const MEMORY_TINT := Color(0.72, 0.8, 1.0, 0.62)
## T-Pose (Metaverse, GlitchRule): Zeile im Gegner-Atlas mit je einer T-Pose dieser Sorten (Spalte = Platz in der Liste)
const TPOSE_ROW := 28
const TPOSE_KINDS := [EnemyTypes.JUNIOR, EnemyTypes.BRO, EnemyTypes.KRYPTO, EnemyTypes.BERATER, EnemyTypes.BANKER, EnemyTypes.PE]
## Höchstens so viele Pop-ins (Krümel beim Verlassen des Nebels) je Bild
const POPS := 6
## Block je Bildwunsch (look: 0 normal, 1 Treffer, 2 Abgang, 3 abgesichert, 4 und 5 Stimmung, 6 Ausholen); Abgang
## und Ausholen wählen ihre Stufe selbst
const TINT_OF: Array[int] = [0, 1, 1, 2, 3, 4, 8]
const TINT_FADE := 5
const TINT_GLOW := 7
## Trefferquellen (je Figur sechs Waffenplätze, dazu Sonderfälle), je Quelle eine Sperrzeit pro Gegner
const SOURCES := 64
## Raster um die Mitte der Figuren: 64 × 48 Zellen zu 16 Pixeln, je Zelle eine verkettete Liste
const CELL := 16.0
const GRID_W := 64
const GRID_H := 48
const FREE := 0
const ALIVE := 1
const DYING := 2
const DIE_TIME := 0.25
const TOUCH_INTERVAL := 1.0
const KNOCK_DECAY := 9.0
## Größter Körperradius, für die Rasterabfrage. Größere Körper (nur der Hochfrequenzhändler, Hft) stehen als Riesen in
## giants: query_circle und query_rect prüfen sie nach dem Raster einzeln, wenn ihre Zelle außerhalb des Suchfensters
## lag (sonst fand das Raster sie schon). So bleibt die Schleife über die Zellen für alle anderen so schmal wie vorher.
const MAX_RADIUS := 24.0
## Größter Körper, den ein Private-Equity-Partner absichert (back_around; alle Finance Bros haben höchstens 8)
const BACKED_RADIUS := 12.0
## Weiter weg als das wird ein Gegner vor den Figuren neu aufgestellt
const FAR := 620.0
## Snackautomaten noch weiter weg verschwinden
const PROP_FAR := 1100.0
## Takt, in dem ein Strohmann flimmert (Hz; zwei Wechsel je Takt, also höchstens 3 Hz)
const STRAW_PULSE := 0.9
## Gebremst (gelbes Feld der Risikomatrix, slowed): so schnell läuft ein Gegner noch; wer sich nicht wegschubsen lässt
## (resist), wird auch kaum gebremst
const SLOW_PACE := 0.5
## Milder gebremst (Löschübung, soaked): halb so stark wie SLOW_PACE; gilt nur, wenn er nicht zugleich voll gebremst ist
const SOAK_PACE := 0.75
## Phishing-Mail (Domir): so viele Köder je Schritt, so viele Sprünge des Wurms (Zero Day) merkt es sich höchstens; wer
## nie gelockt wird (Elite, Bosse, Formationen, Geräte) und wer nie kompromittiert wird (Bosse, Geräte, Snackautomaten)
const LURES := 16
const WORMS := 32
const LURE_SKIP := EnemyTypes.F_ELITE | EnemyTypes.F_BOSS | EnemyTypes.F_RING | EnemyTypes.F_GADGET
const PHISH_SKIP := EnemyTypes.F_BOSS | EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Daily Stand-up (Ilse): so viele Sog-Felder je Schritt. Wer in einem steht, behält nur PULL_HOLD seines eigenen Tempos
## und wird zur Mitte gezogen, beides mal (1 − resist): Wer sich nicht wegschubsen lässt (Elite), wird auch kaum gezogen.
## Nah an der Mitte zieht es mit mindestens PULL_MIN des vollen Sogs (sonst blieben sie am Rand hängen). Nie gezogen: Bosse,
## Gelenkte, Formationen, Geräte, Automaten; wer gerade springt oder stürmt, auch nicht. PULL_HOLD gemessen (05.12.2026):
## 0,4 ließ die Horde fast stehen, Ilse kam weit öfter bis Feierabend als die anderen; 0,55 liegt im Mittel.
## PULLS: Platz für vier Ilses mit je Standup.MAX_FIELDS Kreisen (Game.MAX_PLAYERS × 6, test_ilse prüft das)
const PULLS := 24
const PULL_HOLD := 0.55
const PULL_MIN := 0.3
const PULL_SKIP := EnemyTypes.F_BOSS | EnemyTypes.F_STEERED | EnemyTypes.F_RING | EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Stechuhr (Yusuf): Eingefrorene (frozen) laufen nur mit FREEZE_RESIST × resist ihres Tempos weiter (gewöhnliche Gegner
## stehen, Investmentbanker und Private-Equity-Partner kriechen, Elite und Bosse halb so schnell; Rückstoß wirkt voll). Elite,
## Bosse und Gelenkte frieren nur FREEZE_BOSS der Zeit ein und danach FREEZE_LOCK Sekunden gar nicht (keine Dauersperre).
## Nie eingefroren: Geräte und Automaten (FREEZE_SKIP).
const FREEZE_RESIST := 0.5
const FREEZE_BOSS := 0.25
const FREEZE_LOCK := 3.0
## Nach dem Auftauen friert er so lange nicht wieder ein (Sekunden, mit Spielraum für die Rundung der Uhr): Das freie
## Zeitfenster gehört dem Gegner, nicht der Waffe, sonst hielten zwei versetzt stempelnde Stechuhren im Koop ihn für immer
## fest (Review PR #63). Stechuhr.FREE ist dasselbe.
const FREEZE_THAW := 0.25
## Feueralarm (Greta): Nach einer Flucht vor dem Alarm flieht ein Gegner so lange nicht wieder (Sekunden), gleich wie viele
## Gretas alarmieren: Das fluchtfreie Fenster gehört dem Gegner wie bei der Stechuhr (FREEZE_THAW), sonst hielten kurze
## Abklingzeiten oder zwei versetzt alarmierende Gretas im Koop die Horde für immer auf der Flucht (Entscheidung chrizz,
## 13.12.2026: begrenzen). Feueralarm.FREE ist dasselbe.
const FLEE_REST := 2.0
const FREEZE_SLACK := 0.01
const FREEZE_HARD := EnemyTypes.F_ELITE | EnemyTypes.F_BOSS | EnemyTypes.F_STEERED
const FREEZE_SKIP := EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Abwerben (Jannik): Abgeworbene (turned) kämpfen für das Team. Nie abgeworben: Elite, Bosse, Gelenkte, Formationen,
## Schwärme, Geräte, Automaten, Halluzinierte und Strohmänner (TURN_SKIP); nur gewöhnliche Finance Bros wechseln.
const TURN_SKIP := EnemyTypes.F_ELITE | EnemyTypes.F_BOSS | EnemyTypes.F_STEERED | EnemyTypes.F_RING | EnemyTypes.F_SWARM \
	| EnemyTypes.F_GADGET | EnemyTypes.F_PROP | EnemyTypes.F_DREAM | EnemyTypes.F_HOLLOW
## Marktindex (Handelssaal, MarketRule): wen er nicht schneller, langsamer oder zäher macht
const MARKET_SKIP := EnemyTypes.F_BOSS | EnemyTypes.F_STEERED | EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Handelsstopp des Hochfrequenzhändlers (Hft, Phase 3): wer nicht an den Rand zurücktritt (Bosse, Gelenkte, Schwärme,
## Geräte, Automaten); berühren darf in der Zeit nur er selbst
const HALT_SKIP := EnemyTypes.F_BOSS | EnemyTypes.F_STEERED | EnemyTypes.F_SWARM | EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Mauern: höchstens so weit (Pixel) je Teilschritt nahe an Wänden, höchstens so viele Teilschritte. Versetzt wird nie mitten
## im Schritt (Bosse springen vor update, Neuaufstellen setzt last_x mit), der Weg seit last_x ist also immer gelaufen.
const SUB_STEP := 6.0
const SUB_MAX := 64

var game: Game
var state := PackedByteArray()
var kind := PackedInt32Array()
var flags := PackedInt32Array()
var row := PackedInt32Array()
var px := PackedFloat32Array()
var py := PackedFloat32Array()
var kx := PackedFloat32Array()
var ky := PackedFloat32Array()
var dx := PackedFloat32Array()
var dy := PackedFloat32Array()
var hp := PackedFloat32Array()
var hp_max := PackedFloat32Array()
var speed := PackedFloat32Array()
var power := PackedFloat32Array()
var radius := PackedFloat32Array()
var resist := PackedFloat32Array()
var xp := PackedFloat32Array()
var touch := PackedFloat32Array()
var flash := PackedFloat32Array()
var phase := PackedFloat32Array()
var life := PackedFloat32Array()
## Gewünschte Bewegung der Bosse (EnemyTypes.F_STEERED), gesetzt von Bosses
var steer_x := PackedFloat32Array()
var steer_y := PackedFloat32Array()
## Höhe über dem Boden (Sprung, Fallschirm), nur fürs Bild; in der Luft keine Berührung
var lift := PackedFloat32Array()
var immune := PackedFloat32Array()
var look := PackedByteArray()
## 1: Bild aus enemies.png, getönt über das Einzelbild (TINTS); eigene Bilder (Bosse, Automat) über modulate
var tinted := PackedByteArray()
## Zuletzt gesetztes Einzelbild × 2 + Spiegelung (-1: neu setzen); _sync setzt beides nur, wenn es sich ändert
var shown := PackedInt32Array()
## Zählt je Platz die Gegner, die ihn belegt haben: So merkt eine Waffe, die sich Plätze merkt (die
## Abschreibung), wenn dort inzwischen ein anderer steht
var serial := PackedInt32Array()
## Verhalten (Tactics): Art (EnemyTypes.Style), Zustand (Tactics.CHASE, WINDUP, …), Restzeit des Zustands
## (beim Jagen: Abschnitt im Zickzack, Seitenwechsel auf Abstand, Pause bis zum nächsten Ausweichsprung
## des Hedgefonds-Managers), Pause bis zur nächsten Fähigkeit (beim Fast-Track-Trainee: bis der Anschub endet),
## Richtung der Fähigkeit oder des Zickzacks (beim Fast-Track-Trainee sein Schwung in Pixeln je Sekunde), Seite
## (Zickzack, Abstand, Flanke; beim Hedgefonds-Manager: wie oft er schon weggesprungen ist), eigener Takt (Rudel,
## Volatilität), Stimmung fürs Bild (1 Tempo pumpt, 2 fällt ab)
var style := PackedByteArray()
var act := PackedByteArray()
var act_time := PackedFloat32Array()
var cool := PackedFloat32Array()
var ax := PackedFloat32Array()
var ay := PackedFloat32Array()
var turn := PackedByteArray()
var wob := PackedFloat32Array()
var mood := PackedByteArray()
## Eigene Bewegung im letzten Schritt ohne Rückstoß (Pixel je Sekunde), für die Vorausschau der Bots
var mx := PackedFloat32Array()
var my := PackedFloat32Array()
## Lage vor diesem Schritt (nur mit Mauern gesetzt): von dort läuft der Weg in Teilschritten (_avoid_obstacles)
var last_x := PackedFloat32Array()
var last_y := PackedFloat32Array()
## Bis wann ihn ein Private-Equity-Partner absichert (Spielzeit): weniger Schaden, goldener Schimmer
var backed := PackedFloat32Array()
## Gebremst bis (Spielzeit; gelbe Felder der Risikomatrix, SLOW_PACE). Ohne die Waffe nie gesetzt
var slowed := PackedFloat32Array()
## Milder gebremst bis (Spielzeit; Löschübung der Sprinkleranlage, SOAK_PACE). Ohne die Waffe nie gesetzt
var soaked := PackedFloat32Array()
## Phishing-Mail (Domir): kompromittiert bis (Spielzeit; Haken über dem Kopf, Hazards), mehr Schaden aus allen Quellen
## (hit, phish_bonus). Ohne die Waffe nie gesetzt. phish_hops: wie viele Sprünge des Wurms die Markierung schon hinter sich
## hat (Zero Day)
var phished := PackedFloat32Array()
var phish_hops := PackedByteArray()
## Bonus auf Kompromittierte (Anteil; die Waffe setzt ihn, der höchste zählt) und für welche Waffe der Mehrschaden zählt
var phish_bonus := 0.0
var phish_source := -1
## Stechuhr (Yusuf): eingefroren bis (Spielzeit), bis wann ein Boss oder Elite nicht wieder einfriert, je Gegner der Bonus
## der Stechuhr, die ihn einfror (Anteil, Kernarbeitszeit) und ihre Quelle (für sie zählt der Mehrschaden; Review PR #68:
## vorher ein Wert für alle, im Koop bekam eine Stechuhr den Mehrschaden der anderen), bis wann irgendwer eingefroren ist
## (Hazards zeichnet die Stechuhr über dem Kopf nur dann). Ohne die Waffe nie gesetzt
var frozen := PackedFloat32Array()
var freeze_lock := PackedFloat32Array()
var freeze_gain := PackedFloat32Array()
var freeze_by := PackedInt32Array()
var freeze_live := 0.0
## Feueralarm (Greta): bis wann er nicht wieder vor dem Alarm flieht (Uhr der Gegner: Ende der Flucht plus FLEE_REST,
## can_flee, flee). Ohne die Waffe nie gesetzt
var flee_lock := PackedFloat32Array()
## Uhr der Gegner: Summe der dt von update. Steht beim Paketverlust (Metaverse, Game.step mit dt 0) still wie die Flucht
## selbst (Tactics), während game.time weiterläuft (Review PR #68)
var foe_clock := 0.0
## Abwerben (Jannik): abgeworben bis (Spielzeit, INF mit der Übernahme), bis wann irgendwer abgeworben ist (nur dann prüfen
## Abfragen, Treffer und Hazards das Feld). Abgeworbene laufen nach steer_x/steer_y (setzt die Waffe), berühren keine Figur,
## nehmen keine Treffer der Waffen und stehen in keiner Abfrage (query_circle, query_rect, nearest, random_visible): Für
## alle Waffen, Bots und Bosse sind sie keine Gegner mehr. Ohne die Waffe nie gesetzt
var turned := PackedFloat32Array()
var turn_live := 0.0
## Abwerben: Nummer der Anwerbung je Gegner (fortlaufend über die Runde, 0: nie), damit eine Waffe ihre eigene von einer
## späteren desselben Gegners unterscheidet (ein Mitspieler wirbt ihn nach dem Ablauf erneut an)
var turn_mark := PackedInt32Array()
var turn_count := 0
## Bis wann irgendwer kompromittiert ist (Hazards zeichnet die Haken nur dann, das Abbild setzt es aus dem Spielstand)
var phish_live := 0.0
## Köder der Umschläge (Lage, Radius), von der Waffe je Schritt gesetzt, in update gelesen und geleert
var lure_x := PackedFloat32Array()
var lure_y := PackedFloat32Array()
var lure_r := PackedFloat32Array()
var lure_count := 0
## Sog-Felder des Daily Stand-ups (Lage, Radius, Sog in Pixeln je Sekunde am Rand), wie die Köder je Schritt gesetzt, in
## update gelesen und geleert
var pull_x := PackedFloat32Array()
var pull_y := PackedFloat32Array()
var pull_r := PackedFloat32Array()
var pull_v := PackedFloat32Array()
var pull_count := 0
## Zero Day: Sprünge des Wurms höchstens (0: kein Wurm), gefallene Kompromittierte (Lage, Sprung der Nachfolger), die
## die Waffe im nächsten Schritt weitergibt
var worm_hops := 0
var worm_x := PackedFloat32Array()
var worm_y := PackedFloat32Array()
var worm_gen := PackedByteArray()
var worm_count := 0
## Abschreibungs-Schild eines Steuerberaters (Steueroase, Offshore): so viele Treffer schluckt er noch ohne Schaden
var guard := PackedByteArray()
## Metaverse: im Hype eines Influencers bis (Spielzeit; MetaFoes, schneller und Doppelkontur); zuletzt im Render-Nebel
## gezeichnet (Pop-in beim Verlassen, nur fürs Bild)
var hyped := PackedFloat32Array()
var fogged := PackedByteArray()
## Singularität: Erinnerung (Endboss einer früheren Ebene als blasse Trainingsdaten, Spawner._memory): 1, sonst 0
var memory := PackedByteArray()
## Endboss des Orts (Pflichttermin um 17 Uhr, auf Ebene 1 der eigene um 16 Uhr; crown): 1 mit Schatten, schweren
## Schritten und Abgang (BossShow), in großem Bild, wenn die Sorte „finale“ trägt (look_of); Altlasten und Zwischenbosse 0
var crowned := PackedByteArray()
## Plätze, die je gekrönt wurden (crown), damit BossShow nicht je Bild alle Gegner durchsucht (Befund von Codex); ein
## Platz kann inzwischen wieder frei oder neu belegt sein, crowned sagt, ob er es noch ist
var kings := PackedInt32Array()
## Endbosse des Orts auf dem iPhone kleiner (Wunsch chrizz, 04.12.2026: dort zoomt die Welt eine Stufe näher heran,
## ScreenFit.world_zoom, und die großen Endbosse füllten über die halbe Bildhöhe). Setzt Game je Bild; crown nimmt Bild
## und Körper damit mal. Überall sonst (Desktop, iPad, Browser, Bots, Tests, Koop-Server, Abbild) 1
var finale_shrink := 1.0
## Faktor auf dem iPhone (finale_shrink)
const IPHONE_FINALE := 0.75
## Bild verschoben (Weltriss, GlitchRule): Gegner, deren sprite.offset noch zurück muss
var _torn := false
## Abbild im Browser (Online-Koop): wohin ein Gegner gleitet, in welchem Spielstand er zuletzt stand
## und ob sein Balken golden ist (geschützt)
var target_x := PackedFloat32Array()
var target_y := PackedFloat32Array()
var seen := PackedInt32Array()
var shield := PackedByteArray()
var sprites: Array[Sprite2D] = []
## Riesen (Körper größer als MAX_RADIUS, Hft): Plätze, beim Erscheinen eingetragen; ein Platz, der inzwischen einem
## kleineren gehört, zählt nicht (query_circle prüft den Radius)
var giants := PackedInt32Array()
## Handelsstopp (Hft, Phase 3): Mitte und Radius, hinter dem die Horde steht (0: kein Handelsstopp), je Schritt von Hft
var halt_x := 0.0
var halt_y := 0.0
var halt_r := 0.0
var free_slots := PackedInt32Array()
var high := 0
var alive_count := 0
var prop_count := 0
var boss_slot := -1

var grid_x0 := 0.0
var grid_y0 := 0.0
## Größe des Rasters in Zellen: GRID_W × GRID_H um die Bildmitte, im Metaverse eine ganze Periode (use_grid)
var grid_w := GRID_W
var grid_h := GRID_H
var cell_head := PackedInt32Array()
var next := PackedInt32Array()
var home := PackedInt32Array()
var found := PackedInt32Array()
var heads := PackedInt32Array()
## Lebende, die beim Bau des Rasters außerhalb lagen (Plätze, die ersten outside_count gelten; query_circle_wide)
var outside := PackedInt32Array()
var outside_count := 0


func setup(game_: Game) -> void:
	game = game_
	y_sort_enabled = true
	state.resize(CAP)
	kind.resize(CAP)
	flags.resize(CAP)
	row.resize(CAP)
	look.resize(CAP)
	tinted.resize(CAP)
	shown.resize(CAP)
	serial.resize(CAP)
	style.resize(CAP)
	act.resize(CAP)
	turn.resize(CAP)
	mood.resize(CAP)
	guard.resize(CAP)
	fogged.resize(CAP)
	crowned.resize(CAP)
	memory.resize(CAP)
	hyped = _floats()
	act_time = _floats()
	cool = _floats()
	ax = _floats()
	ay = _floats()
	wob = _floats()
	mx = _floats()
	my = _floats()
	last_x = _floats()
	last_y = _floats()
	backed = _floats()
	slowed = _floats()
	soaked = _floats()
	phished = _floats()
	frozen = _floats()
	freeze_lock = _floats()
	freeze_gain = _floats()
	freeze_by.resize(CAP)
	flee_lock = _floats()
	turned = _floats()
	turn_mark.resize(CAP)
	phish_hops.resize(CAP)
	lure_x.resize(LURES)
	lure_y.resize(LURES)
	lure_r.resize(LURES)
	pull_x.resize(PULLS)
	pull_y.resize(PULLS)
	pull_r.resize(PULLS)
	pull_v.resize(PULLS)
	worm_x.resize(WORMS)
	worm_y.resize(WORMS)
	worm_gen.resize(WORMS)
	px = _floats()
	py = _floats()
	kx = _floats()
	ky = _floats()
	dx = _floats()
	dy = _floats()
	hp = _floats()
	hp_max = _floats()
	speed = _floats()
	power = _floats()
	radius = _floats()
	resist = _floats()
	xp = _floats()
	touch = _floats()
	flash = _floats()
	phase = _floats()
	life = _floats()
	steer_x = _floats()
	steer_y = _floats()
	lift = _floats()
	target_x = _floats()
	target_y = _floats()
	seen.resize(CAP)
	shield.resize(CAP)
	immune.resize(CAP * SOURCES)
	sprites.resize(CAP)
	free_slots.resize(CAP)
	for i in CAP:
		free_slots[i] = CAP - 1 - i
	cell_head.resize(grid_w * grid_h)
	cell_head.fill(-1)
	next.resize(CAP)
	next.fill(-1)
	home.resize(CAP)
	home.fill(-1)
	heads.resize(5)


## Metaverse (WrapRule.setup): Raster über den ganzen Ausschnitt um die Bildmitte, damit alles im Bild sich schiebt und
## getroffen werden kann, auch wenn die Kamera am Rand der Zelle weit neben der Figur steht.
func use_grid(w: int, h: int) -> void:
	grid_w = w
	grid_h = h
	cell_head.resize(grid_w * grid_h)
	cell_head.fill(-1)


static func _floats() -> PackedFloat32Array:
	var array := PackedFloat32Array()
	array.resize(CAP)
	return array


## Stellt einen Gegner der Sorte type_id auf; liefert den Platz oder -1, wenn alles voll ist.
func spawn(type_id: int, x: float, y: float, hp_scale: float = 1.0, extra_flags: int = 0) -> int:
	if free_slots.is_empty():
		return -1
	# Kartenregeln (ab Ebene 2) dürfen die Stelle verschieben, etwa aus dem Wasser: hier, wo jeder Gegner entsteht
	# (Nachschub, Rudel, Kreise, Schwärme, Zwillinge, Gerufene der Bosse); ohne Regeln (Ebene 1) bleibt sie
	if not game.map_rules.is_empty():
		var at := game.map_spawn(Vector2(x, y))
		x = at.x
		y = at.y
	# Mauern: nie in einer Wand oder einem Möbel des Grundrisses (ohne Zufall, nächste freie Zelle)
	if game.walls != null and game.walls.active():
		var free := game.walls.free_spot(Vector2(x, y))
		x = free.x
		y = free.y
	var i := free_slots[free_slots.size() - 1]
	free_slots.resize(free_slots.size() - 1)
	var type: Dictionary = EnemyTypes.TYPES[type_id]
	state[i] = ALIVE
	serial[i] += 1
	kind[i] = type_id
	flags[i] = int(type.get("flags", 0)) | extra_flags
	# Auf manchen Karten in anderer Kleidung (EnemyTypes.OUTFITS, nur Optik)
	row[i] = EnemyTypes.row_on(type_id, str(game.map.get("id", "")))
	px[i] = x
	py[i] = y
	last_x[i] = x
	last_y[i] = y
	kx[i] = 0.0
	ky[i] = 0.0
	dx[i] = 0.0
	dy[i] = 0.0
	hp[i] = float(type["hp"]) * hp_scale * game.toughness
	# Handelssaal: Im Bärenmarkt kommen Gegner zäher (MarketRule.toughness), Bosse und Geräte nicht
	if game.market != null and not (flags[i] & MARKET_SKIP):
		hp[i] *= game.market.toughness()
	hp_max[i] = hp[i]
	speed[i] = float(type["speed"]) * game.rng.randf_range(0.92, 1.08)
	power[i] = float(type["power"]) * game.spawner.power_scale()
	radius[i] = float(type["radius"])
	if radius[i] > MAX_RADIUS:
		# Ein Riese: bis zum nächsten Raster in keiner Zelle (home sagt den Abfragen, dass das Raster ihn nicht findet)
		home[i] = -1
		if not giants.has(i):
			giants.append(i)
	resist[i] = float(type["resist"])
	xp[i] = float(type["xp"])
	touch[i] = 0.0
	flash[i] = 0.0
	phase[i] = game.rng.randf() * 4.0
	life[i] = 0.0
	steer_x[i] = 0.0
	steer_y[i] = 0.0
	lift[i] = 0.0
	look[i] = 255
	style[i] = int(type.get("style", EnemyTypes.Style.PLAIN))
	act[i] = Tactics.CHASE
	act_time[i] = 0.0
	ax[i] = 0.0
	ay[i] = 0.0
	turn[i] = game.rng.randi() & 1
	if style[i] == EnemyTypes.Style.SHORT:
		turn[i] = 0
	wob[i] = game.rng.randf() * TAU
	mood[i] = 0
	mx[i] = 0.0
	my[i] = 0.0
	backed[i] = 0.0
	slowed[i] = 0.0
	soaked[i] = 0.0
	phished[i] = 0.0
	frozen[i] = 0.0
	freeze_lock[i] = 0.0
	freeze_gain[i] = 0.0
	flee_lock[i] = 0.0
	turned[i] = 0.0
	turn_mark[i] = 0
	phish_hops[i] = 0
	guard[i] = 0
	hyped[i] = 0.0
	fogged[i] = 1
	crowned[i] = 0
	memory[i] = 0
	cool[i] = game.tactics.first_cool(i)
	var base := i * SOURCES
	for s in SOURCES:
		immune[base + s] = 0.0
	if i >= high:
		high = i + 1
	if flags[i] & EnemyTypes.F_PROP:
		prop_count += 1
	else:
		alive_count += 1
	if flags[i] & EnemyTypes.F_BOSS:
		boss_slot = i
	_dress(i, type)
	if flags[i] & EnemyTypes.F_STEERED:
		game.bosses.register(i)
	return i


func _dress(i: int, type: Dictionary) -> void:
	var sprite := sprites[i]
	if sprite == null:
		sprite = Sprite2D.new()
		add_child(sprite)
		sprites[i] = sprite
	# Umriss des wirtschaftlich Berechtigten (Holding._draw_owner) gehört nicht zum nächsten Gegner auf diesem Platz
	if sprite.material != null:
		sprite.material = null
	tinted[i] = 0
	match str(type.get("texture", "enemies")):
		"cfo":
			sprite.texture = Art.CFO
			sprite.vframes = 1
			sprite.hframes = 4
		"snack":
			sprite.texture = Art.prop_texture(str(game.map.get("prop", "snack")))
			sprite.vframes = 1
			sprite.hframes = 2
		"rig":
			sprite.texture = Art.RIG
			sprite.vframes = 1
			sprite.hframes = 2
		"locust":
			sprite.texture = Art.LOCUST
			sprite.vframes = 1
			sprite.hframes = 4
		"outsourcer":
			sprite.texture = Art.OUTSOURCER
			sprite.vframes = 1
			sprite.hframes = 4
		"liquidator":
			sprite.texture = Art.LIQUIDATOR
			sprite.vframes = 1
			sprite.hframes = 4
		# Große Bilder der Endbosse als Pflichttermin („finale“, tools/endbosse.py): gleicher Aufbau wie die alten
		"locust_gross":
			sprite.texture = Art.LOCUST_BIG
			sprite.vframes = 1
			sprite.hframes = 4
		"outsourcer_gross":
			sprite.texture = Art.OUTSOURCER_BIG
			sprite.vframes = 1
			sprite.hframes = 4
		"liquidator_gross":
			sprite.texture = Art.LIQUIDATOR_BIG
			sprite.vframes = 1
			sprite.hframes = 4
		"board_gross":
			sprite.texture = Art.BOARD_BIG
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"hyperscaler_gross":
			sprite.texture = Art.HYPERSCALER_BIG
			sprite.vframes = 2
			sprite.hframes = COLUMNS
		"whale_gross":
			sprite.texture = Art.WHALE_BIG
			sprite.vframes = 1
			sprite.hframes = COLUMNS
		"holding_gross":
			sprite.texture = Art.HOLDING_BIG
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"avatar_ceo_gross":
			sprite.texture = Art.AVATAR_CEO_BIG
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"board":
			# Drei Köpfe untereinander, je Zeile wie im Gegner-Atlas vier Laufbilder und zwei Posen
			sprite.texture = Art.BOARD
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"hyperscaler":
			# Primärinstanz und Replikate untereinander, je Zeile vier Laufbilder und zwei Posen
			sprite.texture = Art.HYPERSCALER
			sprite.vframes = 2
			sprite.hframes = COLUMNS
		"whale":
			sprite.texture = Art.WHALE
			sprite.vframes = 1
			sprite.hframes = COLUMNS
		"ceo_leder":
			# Mit Lederjacke (Zeile 0) und ohne (Zeile 1, CeoLeder setzt row)
			sprite.texture = Art.CEO_LEDER
			sprite.vframes = 2
			sprite.hframes = COLUMNS
		"jetski":
			sprite.texture = Art.JETSKI
			sprite.vframes = 1
			sprite.hframes = COLUMNS
		"avatar_ceo":
			# Der echte mit Beinen (Zeile 0), Klon ohne (1), Absturz zwischen den Phasen (2, AvatarCeo setzt row)
			sprite.texture = Art.AVATAR_CEO
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"hft":
			# Monitore: Kurse in zwei Fassungen (Zeilen 0 und 1), Handelsstopp (2), Bärenmarkt (3); Hft setzt row
			sprite.texture = Art.HFT
			sprite.vframes = 4
			sprite.hframes = COLUMNS
		"frontier":
			# Ringe ruhig (Zeile 0), Singularität (1), „Denkt nach …“ (2)
			sprite.texture = Art.FRONTIER
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		"hausmeister":
			sprite.texture = Art.HAUSMEISTER
			sprite.vframes = 1
			sprite.hframes = COLUMNS
		"holding":
			# Tresor (Zeile 0), Briefkastenfirma (1), Briefkasten (2)
			sprite.texture = Art.HOLDING
			sprite.vframes = 3
			sprite.hframes = COLUMNS
		_:
			sprite.texture = Art.ENEMIES
			sprite.vframes = Art.ENEMIES.get_height() >> 5
			sprite.hframes = COLUMNS * TINTS
			tinted[i] = 1
	var size: float = type.get("scale", 1.0)
	sprite.scale = Vector2(size, size)
	# Körpermitte (Zeile 18 des Bildes) im Ursprung; der Snackautomat steht etwas höher
	sprite.offset = Vector2(0, -6) if flags[i] & EnemyTypes.F_PROP else Vector2(0, float(type.get("offset", -2.0)))
	# Eigene Bilder (CFO, Heuschrecke, Automat, Endbosse) haben nur eine Zeile, der Aufsichtsrat drei
	sprite.frame = row[i] * COLUMNS * (TINTS if tinted[i] == 1 else 1)
	sprite.flip_h = false
	# Das Frontier-Modell schwebt über allem, was am Boden steht (sein Schatten liegt weit unter der Körpermitte)
	sprite.z_index = 1 if str(type.get("texture", "")) == "frontier" else 0
	sprite.position = Vector2(px[i], py[i])
	sprite.modulate = Color.WHITE
	sprite.visible = true
	shown[i] = -1


## Wie eine Sorte aussieht: als Endboss des Orts (big) mit den Werten aus „finale“ (texture, scale, radius, offset) über
## die der Sorte gelegt, sonst die Sorte selbst. Ohne „finale“ (etwa der Hochfrequenzhändler) immer die Sorte.
static func look_of(type_id: int, big: bool) -> Dictionary:
	var type: Dictionary = EnemyTypes.TYPES[type_id]
	if not big or not type.has("finale"):
		return type
	var merged := type.duplicate()
	merged.merge(type["finale"], true)
	return merged


## Macht einen Körper zum Endboss des Orts (Bosses.crown): großes Bild, Maßstab und Körper aus „finale“ (mal
## finale_shrink), ab MAX_RADIUS ein Riese wie in spawn(). Liefert, ob sich Bild oder Körper änderten (nur einmal je
## Körper; ohne „finale“ nur, wenn finale_shrink kleiner macht).
func crown(i: int) -> bool:
	if crowned[i] == 1:
		return false
	crowned[i] = 1
	if not kings.has(i):
		kings.append(i)
	var shrink := finale_shrink
	if not EnemyTypes.TYPES[kind[i]].has("finale"):
		# Ohne großes Bild (Hochfrequenzhändler) nur kleiner, wenn finale_shrink gilt
		if shrink >= 1.0 or sprites[i] == null:
			return false
		sprites[i].scale *= shrink
		radius[i] *= shrink
		return true
	var look := look_of(kind[i], true)
	_dress(i, look)
	if shrink < 1.0 and sprites[i] != null:
		sprites[i].scale *= shrink
	radius[i] = float(look["radius"]) * shrink
	if radius[i] > MAX_RADIUS:
		home[i] = -1
		if not giants.has(i):
			giants.append(i)
	return true


## Höhe über dem Boden, an der Balken, Sprechblasen und Pfeile über dem Kopf stehen: wie bisher 22 Pixel mal Maßstab bei
## Bildern mit 32 Pixeln Höhe, bei größeren (finale, Hft) die halbe Mehrhöhe dazu.
func head(i: int) -> float:
	var sprite := sprites[i]
	if sprite == null or sprite.texture == null:
		return 22.0
	var frame_h := sprite.texture.get_height() / float(maxi(sprite.vframes, 1))
	return (22.0 + maxf(frame_h - 32.0, 0.0) * 0.5) * sprite.scale.y


func update(dt: float) -> void:
	foe_clock += dt
	var center := game.focus
	# Keine Ränder (Metaverse): Abstand zur Figur auf dem kürzesten Weg durch den Torus, also auch durchs Portal; nicht in
	# Rack 42 (der Raum ist breiter als die halbe Periode, Codex-Review PR #79)
	var in_room := game.in_rack()
	var torus := game.wrap != null and not in_room
	var tw := WrapRule.PERIOD.x
	var th := WrapRule.PERIOD.y
	# Ziele: alle Figuren, die noch stehen (liegen alle, die Mitte)
	var aims := PackedVector2Array()
	for figure in game.players:
		if not figure.downed:
			aims.append(figure.position)
	if aims.is_empty():
		aims.append(center)
	var aim_count := aims.size()
	var tx := aims[0].x
	var ty := aims[0].y
	# Rack 42: Saboteure laufen zum Server statt zur Figur (Rack42.target, Vector2.INF außerhalb der Verteidigung)
	var server := game.rack.target() if game.rack != null else Vector2.INF
	var sabotage := server != Vector2.INF
	# Ohne Ränder (Metaverse, WrapRule) ist nichts weit draußen: niemand wird neu aufgestellt; in Rack 42 auch nicht (der
	# Raum ist breiter als FAR, sonst kämen Saboteure statt aus dem Schacht vom Bildrand, Codex-Review PR #79)
	var far2 := FAR * FAR if game.wrap == null and not game.in_rack() else INF
	var prop_far2 := PROP_FAR * PROP_FAR
	var decay := exp(-KNOCK_DECAY * dt)
	var tactics := game.tactics
	tactics.begin()
	var now := game.time
	var rng := game.rng
	# Abwerben: Abgelaufene Anwerbungen enden hier beim Gegner, nicht erst bei der Waffe (die steht still, solange Jannik am
	# Boden liegt); ohne die Waffe nie
	var turning := turn_live > 0.0
	# Laufrichtung der Figuren: Private-Equity-Partner gehen außen herum nach hinten
	var motion := game.focus_motion
	var moving := motion.length() > 20.0
	# Steueroase: Im Wasser laufen Gegner halb so schnell (TideRule; der Jetski nicht, wer in der Luft ist auch nicht).
	# Auf allen anderen Karten null, dann kostet es nichts
	var tide: TideRule = game.tide if game.tide != null and game.rules_live() else null
	var edge := tide.line() if tide != null else 0.0
	var octagon := tide != null and tide.octagon
	# Handelssaal: Der Marktindex macht gewöhnliche Gegner schneller oder langsamer, Daytrader stärker (MarketRule); auf
	# allen anderen Karten bleibt alles bei 1
	var market: MarketRule = game.market if game.market != null and game.rules_live() else null
	var market_pace := market.pace() if market != null else 1.0
	var trader_pace := market.trader_pace() if market != null else 1.0
	var mdx := motion.x / motion.length() if moving else 0.0
	var mdy := motion.y / motion.length() if moving else 0.0
	# Mauern: Weg aus dem Flow-Field (Walls); die Richtungen merkt sich flow_code je Zelle, lokal und allein (sonst kopierte
	# Godot das Feld beim ersten Schreiben). Ohne Mauern kostet das nichts.
	var walls := game.walls
	var walled := walls != null and walls.active()
	var guided := walled and walls.flow_on
	var fcode := PackedByteArray()
	var fx0 := 0.0
	var fy0 := 0.0
	if guided:
		fcode = walls.flow_code
		walls.flow_code = PackedByteArray()
		fx0 = walls.flow_x0 * Walls.CELL
		fy0 = walls.flow_y0 * Walls.CELL - Walls.FEET
	for i in high:
		var s := state[i]
		if s == FREE:
			continue
		if s == DYING:
			life[i] -= dt
			if life[i] <= 0.0:
				_release(i)
			continue
		var f := flags[i]
		var x := px[i]
		var y := py[i]
		if walled:
			last_x[i] = x
			last_y[i] = y
		var ox := tx - x
		var oy := ty - y
		if torus:
			ox -= tw * floorf(ox / tw + 0.5)
			oy -= th * floorf(oy / th + 0.5)
		var d2 := ox * ox + oy * oy
		# Die nächste Figur jagen
		for a in range(1, aim_count):
			var ax := aims[a].x - x
			var ay := aims[a].y - y
			if torus:
				ax -= tw * floorf(ax / tw + 0.5)
				ay -= th * floorf(ay / th + 0.5)
			var a2 := ax * ax + ay * ay
			if a2 < d2:
				ox = ax
				oy = ay
				d2 = a2
		if sabotage and kind[i] == EnemyTypes.SABOTEUR:
			ox = server.x - x
			oy = server.y - y
			d2 = ox * ox + oy * oy
		if f & EnemyTypes.F_PROP:
			flash[i] -= dt
			var cx := center.x - x
			var cy := center.y - y
			# Im Torus ist kein Automat weit weg (höchstens 923 px), aber im Ausschnitt um die Bildmitte bis über 1.100 px
			# von der Mitte der Figuren, auch sichtbare: dort nie entfernen
			# In Rack 42 bleiben die Automaten draußen stehen, bis es wieder hinausgeht (Codex-Review PR #79)
			if cx * cx + cy * cy > prop_far2 and not torus and not in_room:
				remove(i)
			continue
		var vx := 0.0
		var vy := 0.0
		var a := Tactics.CHASE
		if f & EnemyTypes.F_SWARM:
			vx = dx[i] * speed[i]
			vy = dy[i] * speed[i]
			life[i] -= dt
			if life[i] <= 0.0:
				remove(i)
				continue
		elif f & EnemyTypes.F_STEERED:
			vx = steer_x[i]
			vy = steer_y[i]
			if absf(vx) > 0.5:
				dx[i] = vx
		elif turned[i] > now:
			# Abgeworben (Abwerben, Jannik): läuft, wohin die Waffe ihn schickt, jagt keine Figur und wird nie neu aufgestellt.
			# Die Richtung gilt einen Schritt (die Waffe setzt sie nach diesem neu): Liegt Jannik am Boden oder steht seine
			# Waffe still, bleiben die Abgeworbenen stehen, statt geradeaus davonzulaufen
			vx = steer_x[i]
			vy = steer_y[i]
			steer_x[i] = 0.0
			steer_y[i] = 0.0
			mx[i] = vx
			my[i] = vy
			if absf(vx) > 0.5:
				dx[i] = vx
		else:
			if turning and turned[i] > 0.0:
				turn_back(i)
			var cx := center.x - x
			var cy := center.y - y
			if cx * cx + cy * cy > far2 and not (f & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE)):
				var spot := game.spawner.spawn_point(true)
				if walled:
					spot = walls.free_spot(spot)
					last_x[i] = spot.x
					last_y[i] = spot.y
				px[i] = spot.x
				py[i] = spot.y
				kx[i] = 0.0
				ky[i] = 0.0
				if act[i] != Tactics.CHASE:
					tactics.reset(i)
				# Der Fast-Track-Trainee kommt ohne den alten Schwung an, der Algo-Bot wählt seine Linie neu
				if style[i] == EnemyTypes.Style.GLIDE or style[i] == EnemyTypes.Style.GRID:
					ax[i] = 0.0
					ay[i] = 0.0
				continue
			var d := sqrt(d2)
			# Hinter einer Wand: Richtung aus dem Flow-Field statt zur Figur (geradeaus, solange die Bahn frei ist)
			var routed := false
			if guided and not (f & EnemyTypes.F_FLOAT):
				var gx := floori((x - fx0) / Walls.CELL)
				var gy := floori((y - fy0) / Walls.CELL)
				if gx >= 0 and gy >= 0 and gx < Walls.FIELD_W and gy < Walls.FIELD_H:
					var c := gy * Walls.FIELD_W + gx
					var code := fcode[c]
					if code == 0:
						code = walls.descend(c)
						fcode[c] = code
					if code >= 2:
						var way: Vector2 = Walls.DIRS[code - 2]
						ox = way.x * d
						oy = way.y * d
						routed = true
			a = act[i]
			if a != Tactics.CHASE:
				# Mitten in einer Fähigkeit (ausholen, springen, stürmen, verschnaufen, erschrocken)
				var v := tactics.step(i, ox, oy, d, dt)
				vx = v.x
				vy = v.y
				a = act[i]
			elif d > 0.5:
				var ux := ox / d
				var uy := oy / d
				var sp := speed[i]
				var st := style[i] if not (f & EnemyTypes.F_RING) else EnemyTypes.Style.PLAIN
				if st == EnemyTypes.Style.PACK:
					# Rudel: alle wanken im selben Takt zur Seite
					var sway := sin(now * Tactics.PACK_PULSE + wob[i]) * Tactics.PACK_SWAY
					var norm := sp / sqrt(1.0 + sway * sway)
					vx = (ux - uy * sway) * norm
					vy = (uy + ux * sway) * norm
				elif st == EnemyTypes.Style.ZIGZAG:
					# Haken abwechselnd zu beiden Seiten; bis zum nächsten bleibt die Richtung, auch über das Ziel
					# hinaus. Das Tempo pumpt und fällt ab.
					var leg := act_time[i] - dt
					if leg <= 0.0:
						turn[i] = 1 - turn[i]
						var angle := rng.randf_range(Tactics.ZIG_ANGLE.x, Tactics.ZIG_ANGLE.y) * (1.0 if turn[i] == 1 else -1.0)
						var c := cos(angle)
						var sn := sin(angle)
						ax[i] = ux * c - uy * sn
						ay[i] = ux * sn + uy * c
						leg = rng.randf_range(Tactics.ZIG_LEG.x, Tactics.ZIG_LEG.y)
					act_time[i] = leg
					var pump := 1.0 + Tactics.ZIG_PUMP * sin(now * Tactics.ZIG_PULSE + wob[i])
					mood[i] = 1 if pump > 1.35 else (2 if pump < 0.65 else 0)
					vx = ax[i] * sp * pump
					vy = ay[i] * sp * pump
				elif st == EnemyTypes.Style.KEEP:
					# Abstand halten: zu weit heran, zu nah zurück, dazwischen seitwärts
					if d > Tactics.KEEP_FAR:
						vx = ux * sp
						vy = uy * sp
					elif d < Tactics.KEEP_NEAR:
						vx = -ux * sp * 0.8
						vy = -uy * sp * 0.8
					else:
						var leg := act_time[i] - dt
						if leg <= 0.0:
							turn[i] = 1 - turn[i]
							leg = rng.randf_range(1.2, 2.6)
						act_time[i] = leg
						var side := 0.5 if turn[i] == 1 else -0.5
						vx = -uy * side * sp
						vy = ux * side * sp
				elif st == EnemyTypes.Style.SHORT:
					# Kommt die Figur zu nahe, springt er weg („Short!“), mit eigener kurzer Pause
					vx = ux * sp
					vy = uy * sp
					var hop := act_time[i] - dt
					act_time[i] = hop
					# Eingefroren (Stechuhr) springt er nicht weg und verbraucht keinen seiner Sprünge
					if hop <= 0.0 and turn[i] < Tactics.SHORT_TIMES and d - radius[i] - Player.RADIUS < Tactics.SHORT_GAP \
							and frozen[i] <= now:
						turn[i] += 1
						tactics.short(i, ux, uy)
				elif st == EnemyTypes.Style.FLANK and d > Tactics.FLANK_NEAR:
					# Im Bogen von der Seite heran, je weiter weg, desto schräger. Läuft die Figur, geht es außen
					# herum nach hinten: auf der Seite, auf der er schon steht; wer schon hinter ihr ist, kommt gerade.
					var side := 1.0 if turn[i] == 1 else -1.0
					var bend := Tactics.FLANK_ANGLE * minf(1.0, (d - Tactics.FLANK_NEAR) / 80.0)
					if moving:
						var ahead := -(mdx * ux + mdy * uy)
						var lx := -ux - mdx * ahead
						var ly := -uy - mdy * ahead
						side = 1.0 if ux * ly - uy * lx >= 0.0 else -1.0
						bend *= 0.5 + 0.5 * ahead
					var c := cos(bend * side)
					var sn := sin(bend * side)
					vx = (ux * c - uy * sn) * sp
					vy = (ux * sn + uy * c) * sp
				elif st == EnemyTypes.Style.GLIDE:
					# Anschub auf dem Bürostuhl: Der Schwung (ax, ay) wächst auf die Figur zu, etwas voraus, wohin die Figuren
					# laufen; über sein Tempo hinaus nie. Ist er schnell und die Figur weicht aus, zieht er einen Bogen.
					var lead := minf(Tactics.GLIDE_LEAD, d / sp)
					var gx := ox + motion.x * lead
					var gy := oy + motion.y * lead
					var g := sqrt(gx * gx + gy * gy)
					if g > 0.5:
						var push := Tactics.GLIDE_ACCEL * sp * dt / g
						ax[i] += gx * push
						ay[i] += gy * push
					var pace := ax[i] * ax[i] + ay[i] * ay[i]
					if pace > sp * sp:
						var cut := sp / sqrt(pace)
						ax[i] *= cut
						ay[i] *= cut
					vx = ax[i]
					vy = ay[i]
				elif st == EnemyTypes.Style.GRID:
					# Algo-Bot (Handelssaal): nur auf Rasterlinien, Abbiegen an Kreuzungen
					var way := MarketFoes.grid_step(self, i, ox, oy, sp, dt)
					vx = way.x
					vy = way.y
				elif st != EnemyTypes.Style.HOP:
					# Der Heuschrecken-Analyst steht zwischen zwei Sätzen, alle anderen kommen geradewegs
					vx = ux * sp
					vy = uy * sp
				# Bosse und Elite (CFO, Hedgefonds-Manager) gehen um Hindernisse herum, statt daran hängen zu bleiben;
				# die Horde läuft weiter geradewegs (für Hunderte je Bild zu teuer, und sie kommt ohnehin von überall)
				if f & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE) and vx * vx + vy * vy > 1.0:
					var pace := sqrt(vx * vx + vy * vy)
					var way := game.obstacles.detour(Vector2(x, y), Vector2(x + ox, y + oy), Vector2(vx, vy) / pace,
						radius[i] * 0.8)
					vx = way.x * pace
					vy = way.y * pace
				cool[i] -= dt
				# Fähigkeiten erst wieder mit freier Bahn (kein Sprung gegen die Wand)
				# Eingefroren (Stechuhr) beginnt keiner eine Fähigkeit; ohne die Waffe nie
				if cool[i] <= 0.0 and not routed and halt_r <= 0.0 and frozen[i] <= now:
					tactics.consider(i, ox, oy, d)
			# Phishing-Mail (Domir): Wer nahe an einem Umschlag ist und noch nicht geklickt hat, läuft hin (keine Elite,
			# keine Bosse, keine Formationen). Nach allem anderen: Zufall und Fähigkeiten laufen wie ohne Köder
			if lure_count > 0 and act[i] == Tactics.CHASE and not (f & LURE_SKIP) and phished[i] <= now:
				for n in lure_count:
					var lx := lure_x[n] - x
					var ly := lure_y[n] - y
					var l2 := lx * lx + ly * ly
					var lr := lure_r[n]
					# Durch Wände lockt kein Umschlag (Mauern: nur mit freier Bahn)
					if l2 < lr * lr and (not walled or walls.clear(Vector2(x, y), Vector2(lure_x[n], lure_y[n]), Walls.WALK)):
						var pace := speed[i] / sqrt(l2) if l2 > 1.0 else 0.0
						vx = lx * pace
						vy = ly * pace
						break
			# Handelsstopp (Hft): Die Horde tritt hinter den Rand der Arena zurück und wartet dort; Fähigkeiten ruhen
			var halted := false
			if halt_r > 0.0 and not (f & HALT_SKIP):
				var hx := x - halt_x
				var hy := y - halt_y
				var h2 := hx * hx + hy * hy
				if act[i] != Tactics.CHASE:
					tactics.reset(i)
					a = Tactics.CHASE
				if h2 < halt_r * halt_r:
					var away := speed[i] * Hft.HORDE_PACE / sqrt(h2) if h2 > 1.0 else 0.0
					vx = hx * away
					vy = hy * away
					halted = true
				elif h2 < (halt_r + Hft.HORDE_BAND) * (halt_r + Hft.HORDE_BAND):
					vx = 0.0
					vy = 0.0
					halted = true
			# Daily Stand-up (Ilse): Im Kreis bleibt er fast stehen und wird zur Mitte gezogen (Elite kaum, mal 1 − resist).
			# Durch Wände zieht kein Feld (Mauern: nur mit freier Bahn). Wer beim Handelsstopp (Hft, Frontier) zurücktritt
			# oder im Band wartet, wird nicht gezogen: der Rückzug geht vor, sonst holte ein Kreis die Horde in die Arena
			if pull_count > 0 and not halted and a != Tactics.DASH and not (f & PULL_SKIP) and lift[i] <= 0.0:
				for n in pull_count:
					var qx := pull_x[n] - x
					var qy := pull_y[n] - y
					var q2 := qx * qx + qy * qy
					var qr := pull_r[n]
					if q2 < qr * qr and (not walled or walls.clear(Vector2(x, y), Vector2(pull_x[n], pull_y[n]), Walls.WALK)):
						var give := 1.0 - resist[i]
						var hold := 1.0 - (1.0 - PULL_HOLD) * give
						vx *= hold
						vy *= hold
						var q := sqrt(q2)
						if q > 1.0:
							var draw := pull_v[n] * give * clampf(q / qr, PULL_MIN, 1.0) / q
							vx += qx * draw
							vy += qy * draw
						break
			mx[i] = vx
			my[i] = vy
			if vx * vx + vy * vy > 1.0:
				dx[i] = vx
			elif absf(ox) > 0.5:
				dx[i] = ox
		# Metaverse: Im Hype eines Influencers läuft er schneller (MetaFoes); sonst nie gesetzt
		if hyped[i] > now:
			vx *= MetaFoes.HYPE
			vy *= MetaFoes.HYPE
		# Marktindex (Handelssaal): Bullenmarkt schneller, Bärenmarkt langsamer; Bosse, Gelenkte und Geräte nicht
		if market != null and not (f & MARKET_SKIP):
			var pace := trader_pace if kind[i] == EnemyTypes.DAYTRADER else market_pace
			vx *= pace
			vy *= pace
		# Risikomatrix: Im gelben Feld läuft er langsamer, aus eigener Kraft (Rückstoß wirkt voll); ohne die Waffe nie
		if slowed[i] > now:
			var brake := SLOW_PACE + (1.0 - SLOW_PACE) * resist[i]
			vx *= brake
			vy *= brake
		elif soaked[i] > now:
			var soak := SOAK_PACE + (1.0 - SOAK_PACE) * resist[i]
			vx *= soak
			vy *= soak
		# Stechuhr (Yusuf): eingefroren steht er (Laufbild steht mit), wer sich nicht wegschubsen lässt, kriecht; ohne die
		# Waffe nie
		var still := 1.0
		if frozen[i] > now:
			still = FREEZE_RESIST * resist[i]
			vx *= still
			vy *= still
		if a == Tactics.DASH and style[i] != EnemyTypes.Style.GLIDE:
			# Wer springt oder stürmt, lässt sich nicht zurückstoßen (wer auf dem Bürostuhl rutscht, schon)
			kx[i] = 0.0
			ky[i] = 0.0
		else:
			vx += kx[i]
			vy += ky[i]
			kx[i] *= decay
			ky[i] *= decay
		if tide != null and lift[i] <= 0.0 and kind[i] != EnemyTypes.JETSKI and TideRule.wet(x, y, edge, octagon):
			vx *= TideRule.DRAG
			vy *= TideRule.DRAG
		px[i] = x + vx * dt
		py[i] = y + vy * dt
		touch[i] -= dt
		flash[i] -= dt
		phase[i] += dt * speed[i] * 0.2 * still
	if guided:
		walls.flow_code = fcode
	# Alle Anwerbungen abgelaufen und abgewickelt: wieder ganz ohne Prüfung
	if turning and turn_live <= now:
		turn_live = 0.0
	# Köder und Sog-Felder gelten einen Schritt: Die Waffen setzen sie nach diesem wieder (Game.step)
	lure_count = 0
	pull_count = 0
	var middle := game.view_center()
	_build_grid(middle.x, middle.y)
	_separate()
	_avoid_obstacles()
	tactics.finish(dt)
	for figure in game.players:
		if not figure.downed:
			_touch_player(figure)
	_sync()


## Keine Ränder (WrapRule.apply): jeden Gegner in sein Abbild nächst der Mitte (cx, cy) einer Welt aus w × h.
func wrap(cx: float, cy: float, w: float, h: float) -> void:
	# Fast alle liegen schon im Fenster um die Mitte: vier Vergleiche statt zweimal floorf (docs/leistung-review.md C2)
	var hw := w * 0.5
	var hh := h * 0.5
	for i in high:
		if state[i] == FREE:
			continue
		var rx := px[i] - cx
		var ry := py[i] - cy
		if rx >= -hw and rx < hw and ry >= -hh and ry < hh:
			continue
		var sx := -w * floorf((px[i] - cx) / w + 0.5)
		var sy := -h * floorf((py[i] - cy) / h + 0.5)
		if sx != 0.0 or sy != 0.0:
			px[i] += sx
			py[i] += sy
			target_x[i] += sx
			target_y[i] += sy


func _build_grid(cx: float, cy: float) -> void:
	var gw := grid_w
	var gh := grid_h
	grid_x0 = floorf(cx / CELL) * CELL - gw * CELL * 0.5
	grid_y0 = floorf(cy / CELL) * CELL - gh * CELL * 0.5
	cell_head.fill(-1)
	outside_count = 0
	for i in high:
		home[i] = -1
		if state[i] != ALIVE:
			continue
		var gx := floori((px[i] - grid_x0) / CELL)
		var gy := floori((py[i] - grid_y0) / CELL)
		if gx < 0 or gy < 0 or gx >= gw or gy >= gh:
			if outside_count == outside.size():
				outside.resize(outside_count + 64)
			outside[outside_count] = i
			outside_count += 1
			continue
		var c := gy * gw + gx
		home[i] = c
		next[i] = cell_head[c]
		cell_head[c] = i


## Schiebt sich überlappende Gegner auseinander, schwere schieben leichte. Jedes Paar nur einmal:
## mit den Späteren in der eigenen Zelle, der Zelle rechts und den drei Zellen darunter. Große
## Gegner (Hedgefonds-Manager, CFO) reichen weiter und schieben zusätzlich über eine Abfrage.
func _separate() -> void:
	var gw := grid_w
	var cells := gw * grid_h
	for i in high:
		var c := home[i]
		if c < 0 or flags[i] & EnemyTypes.F_PROP:
			continue
		var gx := c % gw
		heads[0] = next[i]
		heads[1] = cell_head[c + 1] if gx + 1 < gw else -1
		var below := c + gw
		if below < cells:
			heads[2] = cell_head[below - 1] if gx > 0 else -1
			heads[3] = cell_head[below]
			heads[4] = cell_head[below + 1] if gx + 1 < gw else -1
		else:
			heads[2] = -1
			heads[3] = -1
			heads[4] = -1
		var xi := px[i]
		var yi := py[i]
		var ri := radius[i]
		var mi := ri * ri
		for h in 5:
			var j := heads[h]
			while j >= 0:
				if not (flags[j] & EnemyTypes.F_PROP):
					var ox := px[j] - xi
					var oy := py[j] - yi
					var reach := (ri + radius[j]) * 0.85
					var d2 := ox * ox + oy * oy
					if d2 < reach * reach:
						var d := sqrt(d2)
						if d < 0.01:
							ox = 0.3 + 0.1 * float((i * 7 + j) % 5)
							oy = 0.2 - 0.1 * float((i + j * 3) % 5)
							d = sqrt(ox * ox + oy * oy)
						var mj := radius[j] * radius[j]
						var overlap := (reach - d) / d * 0.5 / (mi + mj)
						xi -= ox * overlap * mj
						yi -= oy * overlap * mj
						px[j] += ox * overlap * mi
						py[j] += oy * overlap * mi
				j = next[j]
		px[i] = xi
		py[i] = yi
		if ri > 9.0:
			_shove(i)


## Schiebt alle aus den Hindernissen der Karte (Obstacles), mit 80 % ihres Radius, damit sie sich
## etwas an die Schränke drängen. Wer in der Luft ist (Sprung, Fallschirm), fliegt über Möbel (und Stellwände), nicht über
## Wände; Krypto-Schwärme fliegen über Wände. Heiße Schleife: das Raster der Hindernisse in lokalen Variablen, alles ohne
## Aufrufe. Mit Mauern läuft der Weg eines Schritts (seit last_x, last_y), der weiter als SUB_STEP ist, in Teilschritten,
## je Teilschritt aus den Wänden hinaus: So rutscht niemand durch eine dünne Wand, auch mit starkem Rückstoß nicht.
func _avoid_obstacles() -> void:
	var obstacles := game.obstacles
	if not obstacles.active():
		return
	var first := obstacles.cell_first
	var link_rect := obstacles.link_rect
	var link_next := obstacles.link_next
	var rx0 := obstacles.rx0
	var ry0 := obstacles.ry0
	var rx1 := obstacles.rx1
	var ry1 := obstacles.ry1
	var kinds := obstacles.rkind
	var x0 := obstacles.grid_x0
	var y0 := obstacles.grid_y0
	var cell := Obstacles.CELL
	var width := Obstacles.GRID_W
	var height := Obstacles.GRID_H
	var walls := game.walls
	var walled := walls != null and walls.active()
	var sub2 := SUB_STEP * SUB_STEP
	for i in high:
		if state[i] != ALIVE or flags[i] & (EnemyTypes.F_PROP | EnemyTypes.F_FLOAT):
			continue
		# Welche Rechtecke halten ihn auf: 0 alle, 1 nur Wände, über die niemand springt (in der Luft), 2 nur Möbel (Schwarm)
		var only := 0
		if lift[i] > 8.0:
			if not walled:
				continue
			only = 1
		elif walled and flags[i] & EnemyTypes.F_SWARM:
			only = 2
		var x := px[i]
		var y := py[i]
		var r := radius[i] * 0.8
		if walled and only != 2:
			var mx := x - last_x[i]
			var my := y - last_y[i]
			var m2 := mx * mx + my * my
			if m2 > sub2:
				var parts := mini(ceili(sqrt(m2) / SUB_STEP), SUB_MAX)
				var sx := mx / parts
				var sy := my / parts
				x = last_x[i]
				y = last_y[i]
				for part in parts:
					x += sx
					y += sy
					var sgx := floori((x - x0) / cell)
					var sgy := floori((y - y0) / cell)
					if sgx < 0 or sgy < 0 or sgx >= width or sgy >= height:
						continue
					var sl := first[sgy * width + sgx]
					while sl >= 0:
						var k := link_rect[sl]
						var kd := kinds[k]
						if kd != Walls.KIND_FURNITURE and (only == 0 or int(Walls.KIND_BITS[kd]) & Walls.JUMP):
							var nx := clampf(x, rx0[k], rx1[k])
							var ny := clampf(y, ry0[k], ry1[k])
							var ox := x - nx
							var oy := y - ny
							var d2 := ox * ox + oy * oy
							if d2 < r * r:
								if d2 > 0.0001:
									var d := sqrt(d2)
									x = nx + ox / d * r
									y = ny + oy / d * r
								else:
									var least := minf(minf(x - rx0[k], rx1[k] - x), minf(y - ry0[k], ry1[k] - y))
									if least == x - rx0[k]:
										x = rx0[k] - r
									elif least == rx1[k] - x:
										x = rx1[k] + r
									elif least == y - ry0[k]:
										y = ry0[k] - r
									else:
										y = ry1[k] + r
						sl = link_next[sl]
		var gx := floori((x - x0) / cell)
		var gy := floori((y - y0) / cell)
		if gx < 0 or gy < 0 or gx >= width or gy >= height:
			# Außerhalb des Rasters (weit weg vom Bild): steht er in einer Wand, zur nächsten freien Zelle
			if walled and only != 2 and walls.solid(Vector2(x, y)):
				var free := walls.free_spot(Vector2(x, y))
				px[i] = free.x
				py[i] = free.y
			continue
		var l := first[gy * width + gx]
		if l < 0:
			px[i] = x
			py[i] = y
			continue
		while l >= 0:
			var k := link_rect[l]
			if only != 0:
				var kd := kinds[k]
				if (only == 1 and not (int(Walls.KIND_BITS[kd]) & Walls.JUMP)) or (only == 2 and kd != Walls.KIND_FURNITURE):
					l = link_next[l]
					continue
			var nx := clampf(x, rx0[k], rx1[k])
			var ny := clampf(y, ry0[k], ry1[k])
			var ox := x - nx
			var oy := y - ny
			var d2 := ox * ox + oy * oy
			if d2 < r * r:
				if d2 > 0.0001:
					var d := sqrt(d2)
					x = nx + ox / d * r
					y = ny + oy / d * r
				else:
					var left := x - rx0[k]
					var right := rx1[k] - x
					var up := y - ry0[k]
					var down := ry1[k] - y
					var least := minf(minf(left, right), minf(up, down))
					if least == left:
						x = rx0[k] - r
					elif least == right:
						x = rx1[k] + r
					elif least == up:
						y = ry0[k] - r
					else:
						y = ry1[k] + r
			l = link_next[l]
		px[i] = x
		py[i] = y


## Großer Gegner schiebt alle in seiner Reichweite beiseite, er selbst bleibt.
func _shove(i: int) -> void:
	var x := px[i]
	var y := py[i]
	var hits := query_circle(x, y, radius[i] * 0.85, false)
	for j in hits:
		if j == i:
			continue
		var ox := px[j] - x
		var oy := py[j] - y
		var reach := (radius[i] + radius[j]) * 0.85
		var d := sqrt(ox * ox + oy * oy)
		if d < 0.01 or d >= reach:
			continue
		var push := (reach - d) / d * 0.5
		px[j] += ox * push
		py[j] += oy * push


## Berührt er gerade niemanden (Figuren wie Abgeworbene)? Wer springt (lift über 8), der Jetski außerhalb des Rammens
## (Offshore) und im Handelsstopp (Hft) oder Ring der Singularität (Frontier) alle außer dem Boss selbst.
func touch_harmless(i: int) -> bool:
	return lift[i] > 8.0 or kind[i] == EnemyTypes.JETSKI \
		or halt_r > 0.0 and kind[i] != EnemyTypes.HFT and kind[i] != EnemyTypes.FRONTIER


func _touch_player(figure: Player) -> void:
	var hits := query_circle(figure.position.x, figure.position.y, Player.RADIUS, false)
	# Wie viele die Figur zugleich berühren (Rundenstatistik: Gedränge), erst beim ersten Treffer gezählt
	var crowd := 0
	var layer := game.bosses.shift_layer()
	for i in hits:
		# Metaverse, Reality Shift: Gegner der anderen Ebene sind harmlos (AvatarCeo)
		if layer >= 0 and phased(i, layer):
			continue
		# Singularität: Halluzinierte gehen durch die Figur hindurch (TemperatureRule)
		if flags[i] & EnemyTypes.F_DREAM:
			continue
		# Steueroase: Ein Strohmann platzt bei Berührung (kein Schaden); der Jetski trifft nur beim Rammen (Offshore)
		if flags[i] & EnemyTypes.F_HOLLOW:
			game.effects.text(px[i] - 10.0, py[i] - 26.0, Lang.t("Puff!"), Color("#e8e0c8"))
			Sfx.play("puff")
			kill(i)
			continue
		if touch[i] > 0.0 or flags[i] & EnemyTypes.F_GADGET or touch_harmless(i):
			continue
		touch[i] = TOUCH_INTERVAL
		if crowd == 0 and game.recording():
			for j in hits:
				crowd += 1 if lift[j] <= 8.0 else 0
		# Ein Investmentbanker im Ansturm trifft mit eigenem Faktor (zum Abstimmen)
		var charging := act[i] == Tactics.DASH and style[i] == EnemyTypes.Style.CHARGE
		game.hurt_player(power[i] * (Tactics.CHARGE_POWER if charging else 1.0), figure, Game.Hurt.TOUCH, i, crowd)


## Bilder setzen: Laufbild oder Pose (Ausholen und die Pause zwischen zwei Sätzen, Sprung, Ansturm und Satz; wer
## verschnauft, steht), Farbe: blitzt bei Treffern, glüht beim Ausholen, golden abgesichert, grün oder rot, wenn
## das Tempo pumpt oder abfällt.
func _sync() -> void:
	# Ohne Bildschirm (Koop-Server, Bots, Tests) sieht niemand die Bilder
	if not game.with_hud and not game.replica:
		return
	var now := game.time
	var glow := 1.25 + 0.35 * sin(now * 18.0)
	# Metaverse (GlitchRule): Render-Nebel am Bildrand (grobe Silhouetten, Pop-in beim Verlassen), Reality Shift (andere
	# Ebene als Drahtgitter), T-Pose, Weltriss; sonst null und nichts davon
	var glitch := game.glitch
	var fog_inner := Rect2()
	var tpose := -1
	var tear_y := 0.0
	var tear_h := 0.0
	var tear_dx := 0.0
	var pops := 0
	if glitch != null:
		fog_inner = glitch.fog_inner()
		tpose = glitch.tpose_slot()
		tear_y = glitch.tear_y
		tear_h = glitch.tear_height
		tear_dx = glitch.tear_shift
	var layer := game.bosses.shift_layer()
	var torn := tear_dx != 0.0
	for i in high:
		var s := state[i]
		if s == FREE:
			continue
		var sprite := sprites[i]
		sprite.position = Vector2(px[i], py[i] - lift[i])
		if torn or _torn:
			sprite.offset.x = tear_dx if torn and py[i] >= tear_y and py[i] < tear_y + tear_h else 0.0
		var f := flags[i]
		var a := act[i]
		var wanted := 0
		if s == DYING:
			wanted = 2
		elif flash[i] > 0.0:
			wanted = 1
		elif a == Tactics.WINDUP or a == Tactics.CAST:
			wanted = 6
		elif backed[i] > now:
			wanted = 3
		elif mood[i] != 0:
			wanted = 3 + mood[i]
		var own := tinted[i] == 1
		var fade := clampf(life[i] / DIE_TIME, 0.0, 1.0) if s == DYING else 1.0
		if f & EnemyTypes.F_PROP:
			var broken := 0 if s == ALIVE else 1
			if shown[i] != broken:
				shown[i] = broken
				sprite.frame = broken
		else:
			var column := int(phase[i]) & 3
			if a == Tactics.WINDUP or a == Tactics.CAST or (a == Tactics.CHASE and style[i] == EnemyTypes.Style.HOP and not (f & EnemyTypes.F_STEERED)):
				column = POSE_WINDUP
			elif a == Tactics.DASH:
				column = POSE_DASH
			elif a == Tactics.RECOVER:
				# Der Fast-Track-Trainee bremst mit den Füßen (sein Bild in der Spalte Ausholen), alle anderen stehen
				column = POSE_WINDUP if style[i] == EnemyTypes.Style.GLIDE else 0
			# Einzelbild (mit Tönung) und Spiegelung ändern sich selten, das Setzen kostet je Gegner und Bild
			var tint := TINT_OF[wanted]
			# Der Strohmann flimmert langsam (weit unter 3 Hz) zwischen durchscheinend und blass
			if wanted == 0 and f & EnemyTypes.F_HOLLOW and sin(now * TAU * STRAW_PULSE + wob[i]) > 0.0:
				tint = TINT_FADE
			if wanted == 2:
				tint = 1 if fade >= 0.7 else (TINT_FADE if fade >= 0.35 else TINT_FADE + 1)
			elif wanted == 6:
				tint = TINT_GLOW + clampi(roundi((glow - 0.95) / 0.3), 0, 2)
			var shown_row := row[i]
			if glitch != null and own and s == ALIVE:
				# Metaverse: im Nebel grob (Pop-in mit Krümeln beim Verlassen), andere Ebene als Drahtgitter, im Hype die
				# Doppelkontur, ein Finance Bro in T-Pose; Aufblitzen und Ausholen bleiben zu sehen
				var inside := fog_inner.has_point(Vector2(px[i], py[i]))
				if inside and fogged[i] == 1:
					fogged[i] = 0
					if pops < POPS and fog_inner.grow(16.0).has_point(sprite.position):
						pops += 1
						game.effects.spark(px[i], py[i] - 6.0)
				elif not inside:
					fogged[i] = 1
				if layer >= 0 and phased(i, layer):
					tint = TINT_WIRE
				elif wanted != 1 and wanted != 6:
					if not inside:
						tint = TINT_LOD
					elif hyped[i] > now:
						tint = TINT_RGB
				if i == tpose and tint != TINT_LOD:
					var at := TPOSE_KINDS.find(kind[i])
					if at >= 0:
						shown_row = TPOSE_ROW
						column = at
						tint = 0
			# Singularität: Halluzinierte mit gestricheltem Umriss (auch im Render-Nebel), die Striche rücken langsam weiter;
			# Aufblitzen bleibt zu sehen
			if f & EnemyTypes.F_DREAM and own and s == ALIVE and wanted != 1:
				shown_row = row[i]
				tint = TINT_DREAM + (int(now * DREAM_SWAPS + wob[i]) & 1)
			var frame := (shown_row * TINTS + tint) * COLUMNS + column if own else row[i] * COLUMNS + column
			var pose := frame * 2 + (1 if dx[i] < 0.0 else 0)
			if shown[i] != pose:
				shown[i] = pose
				sprite.frame = frame
				sprite.flip_h = pose & 1 == 1
		# Eigene Bilder (Bosse, Automat) tönt modulate
		if own:
			look[i] = wanted
			continue
		if s == DYING:
			sprite.modulate = Color(1, 1, 1, fade) if f & EnemyTypes.F_PROP else Color(2.4, 2.4, 2.4, fade)
		elif wanted == 6:
			sprite.modulate = Color(glow, 1.0, 0.85)
		elif wanted != look[i]:
			match wanted:
				1:
					sprite.modulate = Color(2.2, 2.2, 2.2)
				3:
					sprite.modulate = Color(1.2, 1.08, 0.7)
				4:
					sprite.modulate = Color(0.82, 1.28, 0.82)
				5:
					sprite.modulate = Color(1.3, 0.78, 0.78)
				_:
					sprite.modulate = MEMORY_TINT if memory[i] == 1 else Color.WHITE
		look[i] = wanted
	_torn = torn


## Lebende Gegner, deren Körper den Kreis berührt. Liefert eine Liste, die bis zur nächsten
## Abfrage gilt.
func query_circle(cx: float, cy: float, r: float, include_props: bool = true) -> PackedInt32Array:
	found.clear()
	# Abgeworbene (Abwerben) sind keine Gegner: nur prüfen, solange es welche gibt
	var now := game.time
	var loyal := turn_live > now
	var reach := r + MAX_RADIUS
	var gw := grid_w
	var gx0 := maxi(0, floori((cx - reach - grid_x0) / CELL))
	var gx1 := mini(gw - 1, floori((cx + reach - grid_x0) / CELL))
	var gy0 := maxi(0, floori((cy - reach - grid_y0) / CELL))
	var gy1 := mini(grid_h - 1, floori((cy + reach - grid_y0) / CELL))
	for gy in range(gy0, gy1 + 1):
		var row_start := gy * gw
		for gx in range(gx0, gx1 + 1):
			var i := cell_head[row_start + gx]
			while i >= 0:
				if state[i] == ALIVE and (include_props or not (flags[i] & EnemyTypes.F_PROP)):
					var ox := px[i] - cx
					var oy := py[i] - cy
					var rr := r + radius[i]
					if ox * ox + oy * oy <= rr * rr and not (loyal and turned[i] > now):
						found.append(i)
				i = next[i]
	if not giants.is_empty():
		_giants_circle(cx, cy, r, include_props, gx0, gx1, gy0, gy1)
	return found


## Wie query_circle, aber auch über das Raster hinaus (GRID_W × GRID_H Zellen um die Bildmitte, also 1024 × 768 Pixel): Ein
## breites Fenster auf Stufe 1 (ScreenFit, etwa 1152 × 600) zeigt mehr. Reicht der Kreis über das Raster, kommen die dazu,
## die beim Bau außerhalb lagen (outside; Riesen findet query_circle schon). Für Geschosse, die bis an die Kante des Bilds
## fliegen (Stressball über Weapon.swept_hits, Review PR #68).
func query_circle_wide(cx: float, cy: float, r: float, include_props: bool = true) -> PackedInt32Array:
	query_circle(cx, cy, r, include_props)
	var reach := r + MAX_RADIUS
	if cx - reach >= grid_x0 and cy - reach >= grid_y0 and cx + reach < grid_x0 + grid_w * CELL \
			and cy + reach < grid_y0 + grid_h * CELL:
		return found
	var now := game.time
	var loyal := turn_live > now
	for n in outside_count:
		var i := outside[n]
		if state[i] != ALIVE or radius[i] > MAX_RADIUS or not (include_props or not (flags[i] & EnemyTypes.F_PROP)):
			continue
		var ox := px[i] - cx
		var oy := py[i] - cy
		var rr := r + radius[i]
		if ox * ox + oy * oy <= rr * rr and not (loyal and turned[i] > now):
			found.append(i)
	return found


## Wie query_rect, aber auch über das Raster hinaus (wie query_circle_wide): Toner-Spur, deren ältere Stücke weit hinter
## Malte liegen können (Review PR #68).
func query_rect_wide(rect: Rect2) -> PackedInt32Array:
	query_rect(rect)
	if rect.position.x - MAX_RADIUS >= grid_x0 and rect.position.y - MAX_RADIUS >= grid_y0 \
			and rect.end.x + MAX_RADIUS < grid_x0 + grid_w * CELL and rect.end.y + MAX_RADIUS < grid_y0 + grid_h * CELL:
		return found
	var now := game.time
	var loyal := turn_live > now
	for n in outside_count:
		var i := outside[n]
		if state[i] != ALIVE or radius[i] > MAX_RADIUS:
			continue
		var nx := clampf(px[i], rect.position.x, rect.end.x) - px[i]
		var ny := clampf(py[i], rect.position.y, rect.end.y) - py[i]
		if nx * nx + ny * ny <= radius[i] * radius[i] and not (loyal and turned[i] > now):
			found.append(i)
	return found


## Riesen, die das Raster nicht fand (ihre Zelle lag außerhalb von gx0 bis gx1, gy0 bis gy1, oder sie sind in keiner),
## deren Körper den Kreis berührt.
func _giants_circle(cx: float, cy: float, r: float, include_props: bool, gx0: int, gx1: int, gy0: int, gy1: int) -> void:
	for g in giants:
		if state[g] != ALIVE or radius[g] <= MAX_RADIUS or not (include_props or not (flags[g] & EnemyTypes.F_PROP)):
			continue
		if _scanned(g, gx0, gx1, gy0, gy1):
			continue
		var ox := px[g] - cx
		var oy := py[g] - cy
		var rr := r + radius[g]
		if ox * ox + oy * oy <= rr * rr:
			found.append(g)


## Lag der Platz g beim Bau des Rasters in einer Zelle des Fensters (dann fand ihn die Abfrage dort schon)?
func _scanned(g: int, gx0: int, gx1: int, gy0: int, gy1: int) -> bool:
	var c := home[g]
	if c < 0:
		return false
	var gx := c % grid_w
	var gy := c / grid_w
	return gx >= gx0 and gx <= gx1 and gy >= gy0 and gy <= gy1


## Ein Private-Equity-Partner sichert ab (Tactics.finish): Lebende Gegner, deren Körper den Kreis berührt und die
## selbst weder Partner noch Elite, Boss oder Snackautomat sind, nehmen bis until weniger Schaden. Wie query_circle,
## nur ohne Liste und nur über die Zellen, die den Kreis berühren (heiße Schleife im Spätspiel). Abgesichert werden
## Körper bis BACKED_RADIUS (größer sind nur Elite und Bosse).
func back_around(cx: float, cy: float, r: float, until: float) -> void:
	var reach := r + BACKED_RADIUS
	var skip := EnemyTypes.F_PROP | EnemyTypes.F_ELITE | EnemyTypes.F_BOSS
	var gw := grid_w
	var gy0 := maxi(0, floori((cy - reach - grid_y0) / CELL))
	var gy1 := mini(grid_h - 1, floori((cy + reach - grid_y0) / CELL))
	for gy in range(gy0, gy1 + 1):
		# Je Zeile nur so breit, wie der Kreis in ihr reicht
		var top := grid_y0 + gy * CELL
		var dy := maxf(0.0, maxf(top - cy, cy - top - CELL))
		var half := sqrt(maxf(0.0, reach * reach - dy * dy))
		var gx0 := maxi(0, floori((cx - half - grid_x0) / CELL))
		var gx1 := mini(gw - 1, floori((cx + half - grid_x0) / CELL))
		var row_start := gy * gw
		for gx in range(gx0, gx1 + 1):
			var j := cell_head[row_start + gx]
			while j >= 0:
				if state[j] == ALIVE and style[j] != EnemyTypes.Style.FLANK and not (flags[j] & skip):
					var ox := px[j] - cx
					var oy := py[j] - cy
					var rr := r + radius[j]
					if ox * ox + oy * oy <= rr * rr:
						backed[j] = until
				j = next[j]


## Lebende Gegner, deren Körper das Rechteck berührt.
func query_rect(rect: Rect2) -> PackedInt32Array:
	found.clear()
	var now := game.time
	var loyal := turn_live > now
	var gw := grid_w
	var gx0 := maxi(0, floori((rect.position.x - MAX_RADIUS - grid_x0) / CELL))
	var gx1 := mini(gw - 1, floori((rect.end.x + MAX_RADIUS - grid_x0) / CELL))
	var gy0 := maxi(0, floori((rect.position.y - MAX_RADIUS - grid_y0) / CELL))
	var gy1 := mini(grid_h - 1, floori((rect.end.y + MAX_RADIUS - grid_y0) / CELL))
	for gy in range(gy0, gy1 + 1):
		var row_start := gy * gw
		for gx in range(gx0, gx1 + 1):
			var i := cell_head[row_start + gx]
			while i >= 0:
				if state[i] == ALIVE:
					var nx := clampf(px[i], rect.position.x, rect.end.x) - px[i]
					var ny := clampf(py[i], rect.position.y, rect.end.y) - py[i]
					if nx * nx + ny * ny <= radius[i] * radius[i] and not (loyal and turned[i] > now):
						found.append(i)
				i = next[i]
	# Riesen außerhalb des Fensters (wie query_circle)
	for g in giants:
		if state[g] != ALIVE or radius[g] <= MAX_RADIUS or _scanned(g, gx0, gx1, gy0, gy1):
			continue
		var nx := clampf(px[g], rect.position.x, rect.end.x) - px[g]
		var ny := clampf(py[g], rect.position.y, rect.end.y) - py[g]
		if nx * nx + ny * ny <= radius[g] * radius[g]:
			found.append(g)
	return found


## Nächster lebender Gegner (ohne Snackautomaten) im Umkreis, sonst -1; skip: diese nicht (Ping, seit 0.33.1: jedes
## Paket einer Salve an einen anderen).
func nearest(cx: float, cy: float, max_distance: float, skip := PackedInt32Array()) -> int:
	var best := -1
	var best_d2 := max_distance * max_distance
	var now := game.time
	var loyal := turn_live > now
	for i in high:
		if state[i] != ALIVE or flags[i] & EnemyTypes.F_PROP or (not skip.is_empty() and skip.has(i)):
			continue
		if loyal and turned[i] > now:
			continue
		var ox := px[i] - cx
		var oy := py[i] - cy
		var d2 := ox * ox + oy * oy
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best


## Bis zu count zufällige lebende Gegner im sichtbaren Ausschnitt (ohne Snackautomaten).
func random_visible(count: int, view: Rect2) -> PackedInt32Array:
	var pool := PackedInt32Array()
	var now := game.time
	var loyal := turn_live > now
	for i in high:
		if state[i] == ALIVE and not (flags[i] & EnemyTypes.F_PROP) and view.has_point(Vector2(px[i], py[i])) \
				and not (loyal and turned[i] > now):
			pool.append(i)
	var picked := PackedInt32Array()
	while picked.size() < count and not pool.is_empty():
		var k := game.rng.randi_range(0, pool.size() - 1)
		picked.append(pool[k])
		pool.remove_at(k)
	return picked


## Ein Treffer: Schaden, Aufblitzen, Rückstoß weg von (from_x, from_y). Dieselbe Quelle trifft
## denselben Gegner erst nach lock Sekunden wieder. Liefert, ob der Treffer zählte.
func hit(i: int, amount: float, source: int, from_x: float, from_y: float, knock: float, lock: float) -> bool:
	# Im Abbild trifft nur der Server; Abgeworbene (Abwerben) gehören zum Team
	if state[i] != ALIVE or game.replica or (turn_live > game.time and turned[i] > game.time):
		return false
	var key := i * SOURCES + source
	if immune[key] > game.time:
		return false
	# Metaverse, Reality Shift: Gegner der anderen Ebene sind nicht zu treffen (Geschosse fliegen durch)
	var layer := game.bosses.shift_layer()
	if layer >= 0 and phased(i, layer):
		return false
	# Ohne Sperrzeit nichts setzen: Als 32-Bit-Wert läge game.time + 0 oft knapp über game.time und sperrte den nächsten
	# Treffer derselben Quelle im selben Schritt (zwei Alarmringe, Selbstprüfung PR #68)
	if lock > 0.0:
		immune[key] = game.time + lock
	# Singularität: Ein Halluzinierter platzt beim ersten Treffer, ohne Beute und ohne als erledigt zu zählen
	if flags[i] & EnemyTypes.F_DREAM:
		vanish(i)
		return true
	# Steueroase: Ein Strohmann hat keinen Körper (schluckt den Treffer), ein Abschreibungs-Schild hält noch guard Treffer
	if flags[i] & EnemyTypes.F_HOLLOW:
		flash[i] = 0.1
		return true
	if guard[i] > 0:
		guard[i] -= 1
		flash[i] = 0.1
		return true
	if flags[i] & EnemyTypes.F_STEERED:
		var factor := game.bosses.damage_factor(i)
		if factor <= 0.0:
			# Phasenwechsel eines Bosses mit Phasen (BossPhases): getroffen, aber ohne Schaden und ohne Zahl
			flash[i] = 0.1
			return true
		amount *= factor
	if backed[i] > game.time:
		amount *= Tactics.BACKING_DAMAGE
	# Kompromittiert (Phishing-Mail): mehr Schaden aus jeder Quelle; der Mehrschaden zählt für die Phishing-Mail
	var extra := 0.0
	if phished[i] > game.time:
		extra = amount * phish_bonus
		amount += extra
	# Eingefroren mit Kernarbeitszeit (Stechuhr): mehr Schaden aus jeder Quelle; der Mehrschaden zählt für die Stechuhr
	var cold := 0.0
	if freeze_gain[i] > 0.0 and frozen[i] > game.time:
		cold = amount * freeze_gain[i]
		amount += cold
	hp[i] -= amount
	flash[i] = 0.1
	game.on_hit(i, amount, source)
	if extra > 0.0 and phish_source >= 0 and phish_source != source:
		game.damage_by[source] -= extra
		game.damage_by[phish_source] += extra
	if cold > 0.0 and freeze_by[i] != source:
		game.damage_by[source] -= cold
		game.damage_by[freeze_by[i]] += cold
	if knock > 0.0 and resist[i] < 1.0:
		var ox := px[i] - from_x
		var oy := py[i] - from_y
		var d := sqrt(ox * ox + oy * oy)
		if d > 0.01:
			var push := knock * (1.0 - resist[i])
			kx[i] += ox / d * push
			ky[i] += oy / d * push
	# Ein Kopf des Aufsichtsrats fällt nicht allein, er ist nur abgewählt (Bosses.spare)
	if hp[i] <= 0.0 and not (flags[i] & EnemyTypes.F_STEERED and game.bosses.spare(i)):
		kill(i)
	return true


## Erledigt: kurz weiß aufblitzen und verblassen; Game verteilt Tokens und Beute.
func kill(i: int) -> void:
	if state[i] != ALIVE:
		return
	# Singularität: Halluzinierte platzen auch beim direkten Töten (Not-Aus) ohne Beute und ohne Erledigten (Codex)
	if flags[i] & EnemyTypes.F_DREAM:
		vanish(i)
		return
	state[i] = DYING
	life[i] = DIE_TIME
	if flags[i] & EnemyTypes.F_PROP:
		prop_count -= 1
	else:
		alive_count -= 1
	if i == boss_slot:
		boss_slot = -1
	if style[i] == EnemyTypes.Style.PACK:
		game.tactics.panic(px[i], py[i])
	# Zero Day: Ein Kompromittierter fällt, die Markierung springt weiter (die Waffe gibt sie im nächsten Schritt weiter)
	if worm_hops > 0 and phished[i] > game.time and phish_hops[i] < worm_hops and worm_count < WORMS:
		worm_x[worm_count] = px[i]
		worm_y[worm_count] = py[i]
		worm_gen[worm_count] = phish_hops[i] + 1
		worm_count += 1
	game.on_kill(i)


## Singularität: Ein halluzinierter Gegner platzt („Puff!“ wie der Strohmann), ohne Beute und ohne als erledigt zu zählen.
func vanish(i: int) -> void:
	if state[i] != ALIVE:
		return
	game.effects.poof(px[i], py[i])
	game.effects.text(px[i] - 10.0, py[i] - 26.0, Lang.t("Puff!"), Color("#e8c8ff"))
	Sfx.play("puff", 1.2)
	if game.temperature != null:
		game.temperature.popped += 1
	remove(i)


## Ohne Beute vom Feld nehmen (Schwarm zieht weiter, Automat zu weit weg, Feierabend). Ein freier Platz bleibt, wie er
## ist: Ein zweites Entfernen hängte ihn noch einmal in free_slots ein, und zwei spätere spawn bekämen denselben Platz
## (Befund von Codex).
func remove(i: int) -> void:
	if state[i] == FREE:
		return
	if state[i] == ALIVE:
		if flags[i] & EnemyTypes.F_PROP:
			prop_count -= 1
		else:
			alive_count -= 1
		if i == boss_slot:
			boss_slot = -1
	_release(i)


func _release(i: int) -> void:
	state[i] = FREE
	sprites[i].visible = false
	if not game.replica:
		free_slots.append(i)
	while high > 0 and state[high - 1] == FREE:
		high -= 1


# ---------------------------------------------------------------------------
# Abbild im Browser (Online-Koop)

## Einen Gegner aus dem Spielstand des Servers übernehmen; bits: 1 verblasst, 2 blitzt, 4 schaut
## nach links, 16 geschützt. share ist das Leben (0 bis 1), size die Größe, falls sie sich ändert,
## code das Verhalten (act_code), dazu 128 Endboss des Orts (crown).
## extra (Singularität, KoopProtocol.REVISION 22): 1 halluziniert, 2 Erinnerung, Bit 2 bis 5 der Stil (der Agent kopiert
## Fähigkeiten, ModelFoes; das Zeichen über seinem Kopf hängt daran); seit REVISION 26 64 eingefroren (Stechuhr), 128
## abgeworben (Abwerben); seit REVISION 29 bei allen außer dem Agenten 4 Schwarm, 8 Kreis (F_SWARM, F_RING).
func replicate(i: int, type_id: int, x: float, y: float, bits: int, lift_: float, share: float, size: float, mark: int,
		code: int = 0, extra: int = 0) -> void:
	# Neu angelegt wird auch ein Platz, der noch verblasst, wenn dieselbe Sorte lebendig ankommt: Der Server vergibt den
	# Platz nach seinem eigenen Sterben wieder, der Spielstand dazu kommt aber vor dem Ende des Verblassens hier an;
	# sonst bliebe der Neue im Sterbezustand und flackerte nur (Befund von Codex)
	if state[i] == FREE or kind[i] != type_id or (state[i] == DYING and (bits & 1) == 0):
		var type: Dictionary = EnemyTypes.TYPES[type_id]
		state[i] = ALIVE
		serial[i] += 1
		kind[i] = type_id
		flags[i] = int(type.get("flags", 0))
		row[i] = EnemyTypes.row_on(type_id, str(game.map.get("id", "")))
		radius[i] = float(type["radius"])
		# Rückstoßfestigkeit wie in spawn(): Eingefrorene kriechen im Laufbild mit FREEZE_RESIST mal resist (Review PR #63)
		resist[i] = float(type["resist"])
		if radius[i] > MAX_RADIUS:
			# Riese wie in spawn(), damit Treffer und Zielsuche hier dieselben sind wie beim Server (Befund von Codex)
			home[i] = -1
			if not giants.has(i):
				giants.append(i)
		style[i] = int(type.get("style", EnemyTypes.Style.PLAIN))
		px[i] = x
		py[i] = y
		phase[i] = 0.0
		hp_max[i] = 1.0
		look[i] = 255
		crowned[i] = 0
		memory[i] = 0
		_dress(i, type)
		if flags[i] & EnemyTypes.F_BOSS:
			boss_slot = i
		if i >= high:
			high = i + 1
	target_x[i] = x
	target_y[i] = y
	seen[i] = mark
	if bits & 1 and state[i] == ALIVE:
		state[i] = DYING
		life[i] = DIE_TIME
		game.effects.poof(px[i], py[i])
	if bits & 2:
		flash[i] = 0.1
	dx[i] = -1.0 if bits & 4 else 1.0
	shield[i] = 1 if bits & 16 else 0
	hyped[i] = game.time + 0.3 if bits & 128 else 0.0
	lift[i] = lift_
	hp[i] = share
	# Endboss des Orts (Bit 128 im Verhalten, KoopProtocol.REVISION 21): großes Bild und Körper wie beim Server
	if code & 128 and crowned[i] == 0:
		crown(i)
	if size > 0.0:
		sprites[i].scale = Vector2(size, size)
	act[i] = code & 7
	if extra & 1:
		flags[i] |= EnemyTypes.F_DREAM
	else:
		flags[i] &= ~EnemyTypes.F_DREAM
	if (extra & 2 != 0) != (memory[i] == 1):
		memory[i] = 1 if extra & 2 else 0
		look[i] = 255
	if type_id == EnemyTypes.AGENT:
		style[i] = (extra >> 2) & 15
	else:
		# Schwarm und Kreis (seit KoopProtocol.REVISION 29 Bit 4 und 8; keine Sorte hat sie von sich aus): Abwerben wählt
		# im Abbild dieselben Ziele wie der Server (can_turn, Review PR #68)
		flags[i] &= ~(EnemyTypes.F_SWARM | EnemyTypes.F_RING)
		if extra & 4:
			flags[i] |= EnemyTypes.F_SWARM
		if extra & 8:
			flags[i] |= EnemyTypes.F_RING
	# Eingefroren (Stechuhr) und abgeworben (Abwerben), seit KoopProtocol.REVISION 26 im Zusatzbyte (Bit 64 und 128)
	# Bis zum nächsten Spielstand, der den Gegner neu setzt oder entfernt (replica_prune räumt freeze_live und turn_live
	# auf): Bleibt einer länger aus, läuft game.time beim Gast weiter, und ein Abgeworbener wäre sonst nach 0,3 s wieder
	# Gegner für Abfragen und can_turn (Review PR #68)
	frozen[i] = INF if extra & 64 else 0.0
	if extra & 64:
		freeze_live = INF
	turned[i] = INF if extra & 128 else 0.0
	if extra & 128:
		turn_live = INF
	backed[i] = game.time + 0.3 if code & 8 else 0.0
	mood[i] = (code >> 4) & 3
	phished[i] = game.time + 0.3 if code & 64 else 0.0
	if code & 64:
		phish_live = maxf(phish_live, phished[i])


## Verhalten für den Spielstand in einem Byte: Zustand (Tactics, 3 Bit), 8 abgesichert, 16 und 32 Stimmung, 64
## kompromittiert (Phishing-Mail, seit KoopProtocol.REVISION 14).
## Metaverse, Reality Shift (AvatarCeo, Phase 3): Gehört dieser Gegner gerade zur anderen Ebene (durchsichtig, harmlos,
## nicht zu treffen)? Gewöhnliche Gegner gehören nach ihrem Platz (gerade, ungerade) zu einer der beiden Ebenen; Bosse,
## Elite, Gelenkte, Geräte und Kisten sind auf beiden. layer ist die Ebene, die gerade gilt (Bosses.shift_layer).
func phased(i: int, layer: int) -> bool:
	if flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_STEERED | EnemyTypes.F_PROP | EnemyTypes.F_GADGET):
		return false
	return (i & 1) != layer


func act_code(i: int) -> int:
	return act[i] | (8 if backed[i] > game.time else 0) | (mood[i] << 4) | (64 if phished[i] > game.time else 0)


## Kann er kompromittiert werden (Phishing-Mail)? Lebt und ist weder Boss noch Gerät noch Snackautomat.
func can_phish(i: int) -> bool:
	return state[i] == ALIVE and not (flags[i] & PHISH_SKIP)


## Phishing-Mail: kompromittiert bis until (verlängert nur), hops Sprünge des Wurms (Zero Day; der kleinere zählt). Liefert,
## ob er vorher nicht kompromittiert war (ein neuer Klick).
func phish(i: int, until: float, hops: int) -> bool:
	if not can_phish(i):
		return false
	var fresh := phished[i] <= game.time
	if fresh or hops < phish_hops[i]:
		phish_hops[i] = hops
	if until > phished[i]:
		phished[i] = until
		phish_live = maxf(phish_live, until)
	return fresh


## Kann er eingefroren werden (Stechuhr)? Lebt, ist kein Gerät und kein Automat, ist nicht eingefroren und seit mindestens
## FREEZE_THAW wieder aufgetaut, und bei Elite, Bossen und Gelenkten ist die Sperre nach dem letzten Einfrieren vorbei.
func can_freeze(i: int) -> bool:
	var now := game.time
	return state[i] == ALIVE and not (flags[i] & FREEZE_SKIP) and not (flags[i] & FREEZE_HARD and freeze_lock[i] > now) \
		and (frozen[i] <= 0.0 or now + FREEZE_SLACK >= frozen[i] + FREEZE_THAW)


## Stechuhr: eingefroren für seconds; Elite, Bosse und Gelenkte nur FREEZE_BOSS davon und danach FREEZE_LOCK Sekunden lang
## nicht wieder. Ein Eingefrorener wird nie verlängert, und nach dem Auftauen bleibt er FREEZE_THAW frei, gleich wie viele
## Stechuhren stempeln (Review PR #63). gain: Mehrschaden auf ihn, solange er eingefroren ist, gutgeschrieben für source
## (Kernarbeitszeit). Liefert, ob er eingefroren wurde.
func freeze(i: int, seconds: float, source: int = 0, gain: float = 0.0) -> bool:
	if not can_freeze(i):
		return false
	var now := game.time
	if flags[i] & FREEZE_HARD:
		seconds *= FREEZE_BOSS
		freeze_lock[i] = now + seconds + FREEZE_LOCK
	frozen[i] = now + seconds
	freeze_gain[i] = gain
	freeze_by[i] = source
	freeze_live = maxf(freeze_live, frozen[i])
	return true


## Darf ihn der Feueralarm wieder in die Flucht schlagen? Erst FLEE_REST nach dem Ende der letzten Flucht vor einem Alarm
## (mit Spielraum für die Rundung der Uhr), gleich von welcher Greta.
func can_flee(i: int) -> bool:
	return foe_clock + FREEZE_SLACK >= flee_lock[i]


## Feueralarm: Er flieht seconds lang vor dem Alarm (Taktik und Richtung setzt die Waffe) und danach FLEE_REST nicht wieder.
## Liefert false, wenn sein fluchtfreies Fenster noch läuft (dann wird nichts verlängert).
func flee(i: int, seconds: float) -> bool:
	if not can_flee(i):
		return false
	# Nach der Uhr der Gegner: Steht die Flucht beim Paketverlust still, verschiebt sich das Ruhefenster mit
	flee_lock[i] = foe_clock + seconds + FLEE_REST
	return true


## Kann er abgeworben werden (Abwerben)? Lebt, ist ein gewöhnlicher Finance Bro (TURN_SKIP), steht am Boden und ist nicht
## schon abgeworben.
func can_turn(i: int) -> bool:
	return state[i] == ALIVE and not (flags[i] & TURN_SKIP) and lift[i] <= 0.0 and turned[i] <= game.time


## Abwerben: kämpft bis until für das Team (INF: bis zu seinem Ende). Was er gerade vorhatte (Sprung, Ausholen), ist vorbei.
func recruit(i: int, until: float) -> bool:
	if not can_turn(i):
		return false
	turned[i] = until
	# Aus dem gespeicherten Wert (32 Bit): Rundet er auf, liefe turn_live sonst vor turned[i] ab, und der Gegner käme nie
	# zurück (turn_back nur, solange turn_live gilt; Review PR #63)
	turn_live = maxf(turn_live, turned[i])
	turn_count += 1
	turn_mark[i] = turn_count
	# Setzt auch die Restzeit einer Flucht (Feueralarm) oder eines Hakens zurück
	game.tactics.reset(i)
	# Schild eines Steuerberaters (Steueroase): Die Verbindung löst Offshore._update_links, sobald guard 0 ist; ein
	# Abgeworbener nimmt ohnehin keinen Waffenschaden (Review PR #68)
	guard[i] = 0
	steer_x[i] = 0.0
	steer_y[i] = 0.0
	kx[i] = 0.0
	ky[i] = 0.0
	frozen[i] = 0.0
	touch[i] = TOUCH_INTERVAL
	return true


## Abwerben: Seine Zeit ist abgelaufen: wieder Gegner, mit höchstens vollem Leben, ein grauer Ruf. Aus update (vor den
## Waffen und auch, solange Janniks Waffe still steht, Review PR #63), sonst aus Abwerben._keep_allies.
func turn_back(i: int) -> void:
	turned[i] = 0.0
	hp[i] = minf(hp[i], hp_max[i])
	steer_x[i] = 0.0
	steer_y[i] = 0.0
	game.effects.text(px[i] - 16.0, py[i] - 28.0, Lang.t(Abwerben.BACK_LINE), Color(0.9, 0.9, 0.9))


## Ist er gerade abgeworben?
func is_turned(i: int) -> bool:
	return turn_live > game.time and turned[i] > game.time


## Ein Köder für den nächsten Schritt (Phishing-Mail): Wer im Umkreis r ist und noch nicht geklickt hat, läuft hin.
func add_lure(x: float, y: float, r: float) -> void:
	if lure_count < LURES:
		lure_x[lure_count] = x
		lure_y[lure_count] = y
		lure_r[lure_count] = r
		lure_count += 1


## Ein Sog-Feld für den nächsten Schritt (Daily Stand-up): Wer im Umkreis r steht, bleibt fast stehen und wird mit bis zu
## v Pixeln je Sekunde zur Mitte gezogen (siehe PULL_HOLD, PULL_SKIP).
func add_pull(x: float, y: float, r: float, v: float) -> void:
	if pull_count < PULLS:
		pull_x[pull_count] = x
		pull_y[pull_count] = y
		pull_r[pull_count] = r
		pull_v[pull_count] = v
		pull_count += 1


## Läuft er geradewegs auf die nächste Figur zu? Sonst sagen mx/my, wohin er gerade läuft (Sprung, Ansturm,
## Zickzack, Abstand, Flanke, Schreck, Schwung auf dem Bürostuhl), für die Vorausschau der Bots. Schwärme und Bosse
## haben eigene Felder.
func chases(i: int) -> bool:
	if act[i] != Tactics.CHASE or flags[i] & (EnemyTypes.F_SWARM | EnemyTypes.F_STEERED):
		return false
	if flags[i] & EnemyTypes.F_RING:
		return true
	var st := style[i]
	return st != EnemyTypes.Style.ZIGZAG and st != EnemyTypes.Style.KEEP and st != EnemyTypes.Style.FLANK \
		and st != EnemyTypes.Style.GLIDE and st != EnemyTypes.Style.GRID


## Was im letzten Spielstand fehlte, ist weg (erledigt, zu weit weg oder vom Server entfernt).
func replica_prune(mark: int) -> void:
	var held_frozen := false
	var held_turned := false
	for i in high:
		if state[i] != ALIVE:
			continue
		if seen[i] != mark:
			_release(i)
			continue
		held_frozen = held_frozen or frozen[i] > game.time
		held_turned = held_turned or turned[i] > game.time
	# Eingefroren und abgeworben gelten beim Gast bis zum nächsten Spielstand (replicate); ohne solche Gegner fragt keiner mehr
	if not held_frozen:
		freeze_live = 0.0
	if not held_turned:
		turn_live = 0.0
	if boss_slot >= 0 and state[boss_slot] == FREE:
		boss_slot = -1


## Jedes Bild im Abbild: zu den Zielpunkten gleiten, Laufbilder, Verblassen, Bilder setzen.
func replica_frame(dt: float) -> void:
	var blend := 1.0 - exp(-14.0 * dt)
	var now := game.time
	var frozen_now := freeze_live > now
	for i in high:
		var s := state[i]
		if s == FREE:
			continue
		if s == DYING:
			life[i] -= dt
			if life[i] <= 0.0:
				_release(i)
				continue
		var ox := target_x[i] - px[i]
		var oy := target_y[i] - py[i]
		if ox * ox + oy * oy > 6400.0:
			px[i] = target_x[i]
			py[i] = target_y[i]
		else:
			px[i] += ox * blend
			py[i] += oy * blend
		# Eingefroren (Stechuhr, Bit 64 im Spielstand): das Laufbild steht wie beim Server (dort mal dem Tempo)
		phase[i] += dt * 7.0 * (FREEZE_RESIST * resist[i] if frozen_now and frozen[i] > now else 1.0)
		flash[i] -= dt
	while high > 0 and state[high - 1] == FREE:
		high -= 1
	# Raster für die Waffen, die im Abbild fürs Auge mitlaufen: Geschosse verbrauchen sich an Gegnern, Ketten finden
	# ihre Ziele. Bis 0.17.5 fehlte es, im Browser flogen Geschosse durch alle hindurch und Ketten blieben aus.
	var middle := game.view_center()
	_build_grid(middle.x, middle.y)
	_sync()


func is_alive(i: int) -> bool:
	return i >= 0 and i < CAP and state[i] == ALIVE
