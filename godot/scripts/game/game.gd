class_name Game
extends Node2D
## Eine Runde Token Defenders: eine bis vier Figuren, Gegner, Waffen, Tokens und Stufen, von 9 bis
## 17 Uhr. step(dt) rechnet einen Schritt; main ruft es jedes Bild auf, Tests auch direkt und ohne
## Oberfläche. Das Hud zeigt nur an und meldet Entscheidungen über choose, reroll, close_chest,
## toggle_pause und die Signale zurück.
##
## Im Koop teilen sich alle Figuren das Kontextfenster: Tokens zählen für alle, bei jedem
## Stufenaufstieg wählt eine Figur nach der anderen ihr Upgrade. Die Kamera folgt der Mitte aller
## Figuren, ein Gummiband hält sie im Bild. Wer umfällt, liegt am Boden; steht ein Kollege
## RESCUE_TIME Sekunden daneben, steht die Figur mit halbem Leben wieder auf. Vorbei ist die Runde,
## wenn alle am Boden liegen.
##
## Online rechnet der Koop-Server die Runde (recorder schreibt mit, was die Browser zeigen sollen);
## im Browser läuft sie als Abbild (replica): Spielstände vom Server füllen Gegner, Tokens und Figuren,
## nur die eigene Figur läuft sofort, Waffen und Effekte laufen nur fürs Auge mit (KoopClient). Online hält
## die Runde für Aufstiege nicht an (nonstop): Jede Figur wählt für sich, solange steuert sie ein Autopilot.
##
## Ab Ebene 2 des Kartenbaums (duty, Maps.has_duty) ist um 17 Uhr nicht Feierabend, sondern der Pflichttermin: Um 16 Uhr
## kommen die Endbosse beider Eltern als Altlasten, um 17 Uhr der Endboss des Models (Spawner, Ereignis „duty“), der
## Nachschub läuft halb weiter, und der Überstunden-Zuschlag wächst. Fällt er, folgt die Feierabendrunde (_begin_lap: die
## Horde ist weg, Tokens und Koffer fliegen zur Figur), dann Feierabend (won_at). Um Mitternacht (DUTY_LIMIT) wird er
## vertagt, die Runde ist verloren. Dazu die Ebenenfaktoren (tier) und die Kartenregeln (map_rules, MapRule). Geplante
## Models gibt es nur als Rohbau in Tests und Probeläufen (Maps.draft, use_map vor build).

signal ended(result: Dictionary)
signal restart_requested
signal title_requested
## Für den Koop-Server ohne Hud: eine Figur soll wählen, eine Figur hat einen Koffer geöffnet (jackpot: Stufe des
## Koffer-Jackpots, 0 bis 2, siehe drop_chest)
signal level_offered(who: Player, offer: Array, rerolls: int)
signal chest_opened(who: Player, rewards: Array, jackpot: int)
## Online (nonstop): Das Angebot mit der Nummer id ist erledigt, gewählt hat der Spieler oder (auto) der Autopilot;
## option ist leer, wenn das Angebot überholt war (ein Koffer hat inzwischen ausgebaut, es kommt ein neues)
signal offer_closed(who: Player, id: int, option: Dictionary, auto: bool)
## Der geheime Boss (CEO in Leather Jacket, Überstunden der Mining-Halle) fiel; am Gerät aus Game.on_kill, im Abbild,
## sobald er verblasst. main.gd schaltet damit seinen Erfolg frei (Prüfung „event“), weil nach 17 Uhr keine Erfolge der
## Runde mehr geprüft werden
signal secret_down
## Die geheime Waffe ist gefunden: Der Backofen des CEO in Leather Jacket wurde geöffnet (shown: mit OvenShow) oder die
## Runde endete, während er noch lag (settle_gpu, shown false). main.gd legt Die Grafikkarte damit in die Beschaffung.
signal gpu_found(shown: bool)
## Der geheime Gast der Überstunden in der Steueroase fiel (Yacht-Investor, Yacht.on_down; im Abbild, sobald er verblasst):
## main.gd schaltet damit seinen Erfolg frei
signal yacht_down
## Das Offshore-Konto ist gefunden: Der Schließfach-Koffer des Yacht-Investors wurde geöffnet (shown: mit VaultShow) oder
## die Runde endete, während er noch lag (settle_offshore). main.gd legt es damit in den Pool der Gegenstände.
signal offshore_found(shown: bool)
## Das Frontier-Modell, Endboss der Singularität, ist gefallen (_check_duty, sobald der Pflichttermin als gefallen gilt;
## im Abbild genauso). Danach Feierabendrunde wie immer, am Ende statt gleich des Endfensters erst der Abspann
## (credits_owed, credits_due, CreditsShow).
signal frontier_down

enum State { RUNNING, LEVEL_UP, CHEST, PAUSED, OVER }
## Woher ein Treffer kommt (hurt_player), für die Rundenstatistik (ReactionLog): Berührung eines Gegners, Wurf (Folie,
## Kurszettel), Landung der Heuschrecke, Verlagerung des Outsourcers, Restposten-Kiste des Liquidators, sonst;
## dazu der Kapitalabruf des Private-Equity-Partners (roter Ring, seit 0.17.3), Einschlag und Fläche der Bosse mit Phasen
## (BossPhases, ab Ebene 2), auf dem Cloud-Campus das Abo des SaaS-Vertrieblers (Subscriptions), die Egress-Gebühren und
## der Region-Ausfall des Hyperscalers, in der Mining-Halle die Hitze (HeatRule), Kurs-Sprint, Rug Pull und Airdrop des
## Krypto-Wals (Whale) und die Würfe des CEO in Leather Jacket (CeoLeder: Grafikkarten und Chips), in der Steueroase
## das tiefe Wasser bei Flut (TideRule) und der Jetski-Investor beim Rammen (Offshore); schon reserviert für Teil 2 die
## Geldwäsche der Holding und die Champagnerkorken des Yacht-Investors; im Metaverse die Folien der Keynote des Avatar-CEO
## und die Kopie der stärksten Waffe in seinem Pivot to AI (AvatarCeo); im Handelssaal die echten Bahnen des Spoofings und
## die Orderlinien im Handelsstopp des Hochfrequenzhändlers (Hft). Nur hinten anhängen (ReactionLog ordnet nach der
## Nummer zu)
enum Hurt { OTHER, TOUCH, SHOT, WAVE, HOP, CRATE, CALL, STRIKE, FIELD, SUBSCRIPTION, EGRESS, OUTAGE, HEAT, COURSE, RUGPULL,
	AIRDROP, GPU, FLOOD, JETSKI, LAUNDER, CORK, KEYNOTE, PIVOT, SPOOF, ORDER, PATTERN }
## Würfe und Geschosse der Gegner (Folien, Kurszettel, Kontoauszüge im Fächer, Restposten-Kiste, Airdrop, Grafikkarten und
## Chips, Champagnerkorken): Eine Figur mit „aware“ (Domir, „Erkennt Angriffe“) nimmt davon so viel weniger
const THROWN := [Hurt.SHOT, Hurt.CRATE, Hurt.AIRDROP, Hurt.GPU, Hurt.CORK, Hurt.PIVOT]

## 15 Minuten bis Feierabend
const RUN_LENGTH := 900.0
## Rückblick am Ende (RecapShow) erst ab einer Minute Spielzeit
const RECAP_MIN := 60.0
## 16 Uhr: die letzte Bürostunde (sieben von acht Stunden), die Uhr steht dann rot (Hud.clock_tone, seit 0.33)
const LAST_HOUR := RUN_LENGTH * 7.0 / 8.0
## Pflichttermin (ab Ebene 2): sieben Bürostunden nach 17 Uhr ist Mitternacht, dann wird er vertagt und die Runde ist
## verloren (Netz gegen festgefahrene Bosse und endlose Räume)
const DUTY_LIMIT := 787.5
## Feierabendrunde nach dem Fall des Pflichttermins: so lange mindestens, höchstens so lange, solange noch etwas zur
## Figur fliegt
const DUTY_LAP := 4.0
const DUTY_LAP_MAX := 8.0
## So viele ganze Sekunden nach 17 Uhr kann eine Runde mit Pflichttermin höchstens dauern (Mitternacht samt
## Feierabendrunde, aufgerundet); dieselbe Zahl steht als PFLICHT in deploy/bestenliste.php und deploy/runden.php
const DUTY_SPAN := 800
const MAX_STEP := 1.0 / 30.0
## Atempause in Sekunden nach einem besiegten Boss (Spawner.calm)
const CALM := 25.0
## Reihenfolge der Extras, die das Spiel ohne Fenster nimmt (_pick_extra)
const EXTRA_TURN := ["ueberstunden", "teamevent", "cache"]
## Quelle für Treffer ohne Waffe (Not-Aus, Wiedereinstellung)
const SPECIAL_SOURCE := Enemies.SOURCES - 1
const PIZZA_HEAL := 30.0
const MAX_PLAYERS := 4
## Koop: so lange muss ein Kollege neben einer Figur am Boden stehen, und so nah
const RESCUE_TIME := 3.0
const RESCUE_RADIUS := 26.0
## Gummiband: so viel Abstand halten die Figuren zum Bildrand
const LEASH_MARGIN := Vector2(18.0, 26.0)

var rng := RandomNumberGenerator.new()
## Eigener Zufall fürs Kamerawackeln: Es hängt am gezeichneten Bild und fehlt ohne Bildschirm, aus rng gezogen verschöbe es
## den Spielzufall je nach Bildrate (Befund von Codex)
var _shake_rng := RandomNumberGenerator.new()
var state := State.RUNNING
var time := 0.0
var kills := 0
var tokens := 0.0
## Token-Cache dieser Runde, für alle zusammen; was am Ende aufs Konto geht, sagt earned_cache()
var token_cache := 0.0
## Weiterbildung je Figur (Kennung → Stufe aus Skills), vor build() zu setzen; fehlt eine, hat sie keine
var skills: Array = []
## Welche Waffen der Aufstieg neu anbietet (Skills.ARSENALS, set_arsenal): „alle“ (so bleiben Tests, Bots und
## Messreihen wie vor 0.17), „start“ nur die offenen von Anfang an, „beschafft“ dazu die gekauften jeder Figur aus
## skills. Echte Runden setzen „beschafft“ (main.gd, Koop-Server). Die Startwaffe hat jede Figur ohnehin.
var arsenal := "alle"
## Startwaffe je Figur vom Charakterbildschirm (Loadout, seit 0.28), vor build() zu setzen; fehlt eine oder ist sie leer,
## startet die Figur mit ihrer eigenen. Die eigene auf der Stufe der Figur (weapon_level), jede andere auf Stufe 1;
## die eigene bleibt im Pool (Inventory.in_pool) und zählt für die Hausmarke.
var start_weapons: Array = []
## Praktikanten (Interns, seit 0.32): mitgebracht aus dem Platz „Kollege“, vor build() zu setzen (main.gd, nur Einzelrunden)
var start_interns: Array = []
## Messreihen (tools/bots.gd --praktikant=suche), vor build() zu setzen: Dann darf auch für Bots ein Praktikant draußen sitzen,
## und der Autopilot geht hin und hält im Kreis durch (AutoPilot.TREK, RING_*). Sonst sitzt für sie keiner, und Messreihen und
## tools/regression.json bleiben vergleichbar (InternSpot.allowed).
var interns_for_bots := false
## Der Praktikant, der auf diesem Ort weit draußen sitzt ("" wenn keiner), seine Stelle (Weltpixel, Vector2.INF ohne) und
## das Gerücht dazu („Gerücht: Weit draußen im Nordosten …“, "" ohne). revealed: einmal auf Internship.REVEAL heran, dann
## zeigen Karte und Minimap das „?“. Setzt InternSpot in build(), im Online-Koop rechnet das Abbild dasselbe wie der Server.
var intern_id := ""
var intern_spot := Vector2.INF
var intern_rumor := ""
var intern_revealed := false
## Dabei in dieser Runde (mitgebracht und gefunden), ihre Auren wirken (InternAura); brought: davon mitgebracht
var interns_with: Array = []
var interns_brought: Array = []
## Gefunden in dieser Runde (Kennung, "" ohne) und wann (Spielzeit), für Rundenstatistik und Zusammenfassung
var intern_found := ""
var intern_found_at := -1.0
var internship: Internship
## Der Merge-Request weit draußen (Fusions-Fund, MergeSpot, MergeFund; docs/konzept-fusions-fund.md): seine Stelle (Weltpixel,
## Vector2.INF: keiner liegt, auch nicht mehr, wenn ihn jemand eingesammelt hat), das Gerücht dazu („Gerücht: Weit draußen im
## Südwesten hängt …“, "" ohne) und ob das „?“ schon gezeigt wird (einmal auf MergeFund.REVEAL heran). Setzt MergeSpot in build(),
## im Online-Koop rechnet das Abbild dasselbe wie der Server.
var merge_spot := Vector2.INF
var merge_rumor := ""
var merge_revealed := false
## Messreihen (tools/bots.gd --fusionsfund), vor build() zu setzen: Dann liegt auch für Bots einer draußen, und der Autopilot geht
## hin (AutoPilot._fetch). Sonst nicht (MergeSpot.allowed), und Messreihen und tools/regression.json bleiben vergleichbar.
var merges_for_bots := false
var merge_fund: MergeFund
## Rack 42 (docs/konzept-rack-42.md, RackSpot, Rack42): die Tür draußen (Weltpixel, Vector2.INF: keine, auch nicht mehr, wenn
## sie für diese Runde zu ist), das Gerücht dazu und ob das „?“ schon gezeigt wird. Setzt RackSpot in build(), im Online-Koop
## rechnet das Abbild dieselbe Stelle wie der Server.
var rack_spot := Vector2.INF
var rack_rumor := ""
var rack_revealed := false
## Messreihen (tools/bots.gd --rack), vor build() zu setzen: Dann steht auch für Bots eine Tür, und der Autopilot geht hinein
## (AutoPilot._rack). Sonst nicht (RackSpot.allowed), Messreihen und tools/regression.json bleiben vergleichbar.
var racks_for_bots := false
var rack: Rack42
## Laufbahn (tools/laufbahn.gd), vor build() zu setzen: Dann lassen geheime Gäste auch für Bots ihren Fund fallen (Backofen mit der
## Grafikkarte, Schließfach-Koffer mit dem Offshore-Konto; oven_due, vault_due), sofern gpu_pending/offshore_pending gesetzt sind.
## Sonst nicht, und Tests, Messreihen und tools/regression.json bleiben, wie sie waren.
var finds_for_bots := false
## Erkundete Fläche (seit 0.32, Explored): was schon im Bild war, für die Kartenansicht (MapView, open_map). Je Bild aus
## _update_view alle EXPLORE_EVERY Sekunden nachgetragen, auch beim Abbild im Browser (dort läuft kein step)
var explored: Explored
var explore_left := 0.0
const EXPLORE_EVERY := 0.25
## Modifier der Runde (Modifiers, seit 0.29), vor build() zu setzen; die Karte hat main.gd schon angepasst
## (Modifiers.apply). Hier nur für Token-Cache (cache_parts), Zusammenfassung und Rundenstatistik.
var modifiers: Array = []
## Zähler dieser Runde für die Erfolge (Achievements); pizzas_auto: Pizzen ohne eigene Wahl (Extra ohne Fenster,
## Koffer voller Extras), twins_split: der erste Zwilling fiel weit weg vom anderen
var counters := {"pizzas": 0, "chests": 0, "props": 0, "magnets": 0, "notaus": 0, "rescues": 0, "pizzas_auto": 0,
	"twins_split": 0}
## Testtasten benutzt (nur in Debug-Fassungen): dann zählt nichts, auch nicht, wenn sie erst in den Überstunden kamen
## (keine Erfolge, keine Statistik, kein Token-Cache, keine Bestleistung, keine Bestenliste, kein Tagesbestes, keine
## Rundenstatistik; EndPanel.commit, commit_overtime, Achievements, RunLog)
var cheated := false
var level := 1
var xp := 0.0
var xp_next := Progression.needed(1)
var pending_levels := 0
var won := false
var damage_by := PackedFloat32Array()
var choices: Array[Dictionary] = []
## Nummer der Figur, die gerade ihr Upgrade wählt, sonst -1
var chooser := -1
## Autopilot für die erste Figur (Tests, Probeläufe) und für weitere: Nummer → AutoPilot
var autopilot: AutoPilot
var bots := {}
## Laufrichtungen von außen (Koop übers Netz): Nummer → Vector2
var inputs := {}
var view_size := Vector2(640, 360)
## Vergrößerung der Welt gegenüber der Oberfläche (ScreenFit.world_zoom, nur iPhone über 1); view_size ist der
## sichtbare Ausschnitt der Welt, auf dem Bildschirm also view_size * world_zoom groß
var world_zoom := 1.0
## Sicht, in der Gegner Fähigkeiten beginnen (Tactics: man soll die Ankündigung sehen); leer heißt view_size. Der
## Koop-Server rechnet mit der kleinsten Sicht seiner Mitspieler (iPad, 4:3), die Clients sehen weniger als er.
var seen_size := Vector2.ZERO
var shake := 0.0
## Trefferpause: Nach einem Boss oder Hedgefonds-Manager steht das Spiel einen Wimpernschlag still
## (nur mit Bildschirm; Tests und Server rechnen durch)
var hitstop := 0.0
## Bisherige Bestzeit auf dieser Karte (allein, mit Bildschirm): Wer sie überholt, hört es gleich
var best_time := 0.0
## Für die Rundenstatistik (RunLog): je volle Minute Stufe und wenigstes Leben der ersten Figur in Prozent,
## das wenigste Leben der laufenden Minute und wann die erste Entwicklung kam (−1: keine)
var trail: Array = []
## Verhalten je Figur (BehaviorLog), für Rundenstatistik und Spielermodell
var behaviors: Array[BehaviorLog] = []
## Woran jede Figur scheitert, wie sie Angekündigtem ausweicht und wie sie sammelt (ReactionLog), ebenso
var reactions: Array[ReactionLog] = []
## Messen für Rundenstatistik und Spielermodell (BehaviorLog, ReactionLog, die Zähler in Pickups): an einem Gerät nur, wenn
## die Statistik an ist (main.gd setzt RunLog.enabled()); Tests, Bots und der Koop-Server messen immer. Der Server schickt
## das Ergebnis am Ende nur an die Browser seiner Mitspieler, und die senden es nur weiter, wenn die Statistik dort an ist. In Überstunden
## zählen nur noch die Treffer (woran sie scheitern), Bewegung und Ausweichen nicht (_measure). Ab dem Turbo nichts mehr
## (recording), was bis dahin gemessen war, bleibt im Ergebnis.
var measuring := true
var trail_low := 1.0
var first_evolution := -1.0
## Für den Rückblick am Ende (RecapShow): härtester Einzeltreffer einer Waffe (Schaden, Trefferquelle, −1: keiner) und
## die Erledigten zu jeder vollen Minute (je Eintrag in trail einer)
var best_hit := 0.0
var best_hit_source := -1
## Name und Bild der Waffe beim Rekord (entwickelt sie sich danach, gehört der Treffer trotzdem der alten Form)
var best_hit_name := ""
var best_hit_icon := ""
var kill_marks := PackedInt32Array()
## Ende der Runde mit Bildschirm: so lange wirkt sie noch nach, bevor das Fenster kommt
var end_delay := 0.0
var end_result := {}
var with_hud := true
var seed_value := -1
## Gewählte Figuren (Kennungen aus Characters.LIST) und Karte (Maps.LIST)
var hero_ids := PackedStringArray()
var map: Dictionary
## Leben der Gegner auf dieser Karte (Faktor)
var toughness := 1.0
## Leben der Gegner auf Karten mit Mauern (use_map): Mauern machen es schwerer, weil Geschosse an Wänden enden; laut
## Messung mit dem Spielermodell sank die Siegquote auf mittel von 43 auf 28 %. Halb ausgeglichen (chrizz, 30.11.2026),
## Messungen in docs/balancing.md. Messreihen setzen andere Werte über tools/bots.gd --mauerleben.
const WALLS_TOUGHNESS := 0.9
static var walls_toughness := WALLS_TOUGHNESS
## Ebene im Kartenbaum und ihre Faktoren auf Leben, Schaden und Zahl der Gegner (Maps.tier), zusätzlich zum Effort
var tier := {"level": 0, "hp": 1.0, "power": 1.0, "crowd": 1.0}
## Ab Ebene 2: um 17 Uhr der Pflichttermin statt Feierabend (Maps.has_duty)
var duty := false
## Wann der Pflichttermin fiel (Spielsekunden, −1: steht noch oder kam nicht), ob die Feierabendrunde läuft und wann
## Feierabend war (Ebene 1: RUN_LENGTH; mit Pflichttermin fest DUTY_LAP nach seinem Fall, damit der Rang in der
## Bestenliste nicht davon abhängt, wie lange noch Beute flog; −1 ohne)
var duty_down_at := -1.0
var duty_lap := false
var won_at := -1.0
## Kartenregeln der Runde (MapRule, aus Maps „rules“; nicht zu verwechseln mit der Besonderheit im Tagesauftrag, rule)
var map_rules: Array[MapRule] = []
## Ebbe und Flut der Steueroase (TideRule, eine der map_rules), für die Gegner im Wasser (Enemies.update); sonst null
var tide: TideRule
## Keine Ränder im Metaverse (WrapRule, eine der map_rules): Kamera in der Zelle der Mitte (view_center), Portal am Rand,
## hält nach jedem Bewegen der Figuren alles im Abbild nächst der Bildmitte (step); sonst null
var wrap: WrapRule
## Render-Nebel und Grafikfehler im Metaverse (GlitchRule, eine der map_rules): Nebelband am Bildrand (seen_rect),
## Paketverlust (lag_left); sonst null
var glitch: GlitchRule
## Marktindex im Handelssaal (MarketRule, eine der map_rules): Tempo und Leben der Gegner (Enemies), Wert der Tokens
## (on_kill), Anzeige im Hud; sonst null
var market: MarketRule
## Temperatur der Singularität (TemperatureRule, eine der map_rules): Halluzinationen (Spawner, on_kill, Inventory),
## Sortenwechsel, Anzeige im Hud; sonst null
var temperature: TemperatureRule
## Paketverlust (GlitchRule): so lange stehen die gewöhnlichen Gegner, ihre Würfe und Vorwarnungen still (step), die Figuren
## laufen weiter
var lag_left := 0.0
## Zeichnet die Kartenregeln am Boden (nur mit Regeln und Bildschirm)
var rule_layer: Node2D
## Effort der Runde (Efforts.LIST): Leben, Schaden und Zahl der Gegner, Token-Cache
var effort: Dictionary = Efforts.get_effort(Efforts.DEFAULT)
## Kennung der Runde für die Bestenliste, damit ein zweites Eintragen nichts verdoppelt
var run_id := "%08x%08x" % [randi(), randi()]
## Erledigte Unterbosse und Bosse je Sorte, und wann der erste jeder Sorte fiel (Spielsekunden, für die Erfolge)
var downed := {}
var downed_at := {}
var debug_boss := 0
var debug_god := false
const DEBUG_BOSSES := ["boss", "twins", "eater", "parachute", "locust", "outsourcer", "liquidator", "board", "probe",
	"orchestrator", "saas", "hyperscaler", "miner", "wal", "ceo_leder", "steuerberater", "strohmann", "holding", "yacht",
	"avatar", "influencer", "avatar_ceo", "hft", "frontier", "hausmeister"]
## Das Frontier-Modell fiel als Pflichttermin (frontier_down): Am Ende kommt der Abspann (credits_due)
var credits_owed := false
## Mitte aller Figuren (Kamera, Gegnerraster, Spawns; im Metaverse liegt die Bildmitte in der Zelle, view_center) und wie
## schnell sie sich bewegt
var focus := Vector2.ZERO
var focus_motion := Vector2.ZERO
## Auf dem Koop-Server: was die Browser zeigen und hören sollen
var recorder: KoopRecorder
## Im Browser beim Online-Koop: Abbild der Runde auf dem Server, die eigene Figur hat die Nummer me
var replica := false
var net: KoopClient
var me := 0

var players: Array[Player] = []
## Die erste Figur mit ihrer Figur und Ausrüstung; allein die einzige
var player: Player
var hero: Dictionary
var inventory: Inventory
var enemies: Enemies
var projectiles: Projectiles
var pickups: Pickups
var effects: Effects
var floor_view: FloorView
var obstacles: Obstacles
## Mauern und Gebäude (Walls, Konzept docs/konzept-mauern.md): Grundrisse aus dem Seed, Flow-Field der Gegner
var walls: Walls
## „Raum gebucht“ (Mauern, Stufe 2): wer zu lange in einem buchbaren Raum steht, bekommt ein Meeting
var booking: RoomBooking
var spawner: Spawner
var bosses: Bosses
## Auftritt, Präsenz und Abgang der Endbosse des Orts (nur fürs Auge)
var show: BossShow
## Schwenk der Kamera weg von der Mitte der Figuren (Auftritt eines Endbosses, BossShow), sonst null
var view_pan := Vector2.ZERO
## Fähigkeiten der normalen Finance Bros und was sie ankündigen und werfen
var tactics: Tactics
var hazards: Hazards
var camera: Camera2D
var hud: Hud
var under: Node2D
var world: Node2D
var over: Node2D


## seed_ < 0 würfelt; ohne Hud für Tests und Probeläufe. heroes ist eine Kennung oder, im Koop, eine
## Liste von bis zu vier Kennungen.
func _init(seed_: int = -1, hud_: bool = true, heroes: Variant = "marius", map_id: String = "buero",
		effort_id: String = Efforts.DEFAULT) -> void:
	seed_value = seed_
	with_hud = hud_
	if heroes is String:
		hero_ids = PackedStringArray([heroes])
	else:
		hero_ids = PackedStringArray(heroes).slice(0, MAX_PLAYERS)
	# Geplante Figuren sind noch nicht spielbar: an ihrer Stelle die erste Figur (wie Characters.get_hero)
	for k in hero_ids.size():
		if Characters.is_planned(hero_ids[k]):
			hero_ids[k] = str(Characters.get_hero(hero_ids[k])["id"])
	hero = Characters.get_hero(hero_ids[0])
	use_map(Maps.get_map(map_id))
	effort = Efforts.get_effort(effort_id)


func _ready() -> void:
	build()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


## Ein Gamepad ist weg (Akku leer, Kabel, Bluetooth): wie beim Wechsel in eine andere App anhalten, sonst läuft die Figur
## mit der letzten Richtung weiter oder steht still im Getümmel. Wieder verbunden geht es mit der Menütaste weiter.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		_pause_while_away()


## Karte der Runde, vor build(): Leben der Gegner, Ebene und Pflichttermin. Geplante Models kennt Maps.get_map nicht;
## Tests und Probeläufe kommen nur so an einen Rohbau (Maps.draft).
func use_map(map_: Dictionary) -> void:
	map = map_
	toughness = float(map.get("hp", 1.0))
	if map.has("walls"):
		toughness *= walls_toughness
	tier = Maps.tier(str(map.get("id", "")))
	duty = Maps.has_duty(str(map.get("id", "")))


## Waffen-Pool der Runde: „beschafft“ (echte Runden: offene und gekaufte Waffen, jede Figur ihre eigenen), „start“
## (nur die offenen, für alle gleich, etwa im Tagesauftrag ohne Weiterbildung), „alle“. Vor dem ersten Aufstieg
## aufrufen; Unbekanntes gilt als „beschafft“.
func set_arsenal(kind: String) -> void:
	arsenal = kind if kind in Skills.ARSENALS else "beschafft"


## Womit die Figur an Platz k anfängt: die Startwaffe vom Charakterbildschirm (start_weapons), sonst ihre eigene.
func start_weapon(k: int) -> String:
	var chosen := str(start_weapons[k]) if k < start_weapons.size() else ""
	return chosen if Items.WEAPONS.has(chosen) else str(Characters.get_hero(hero_ids[k])["weapon"])


## Baut die Runde auf. Läuft beim Eintritt in den Baum von selbst; Tests rufen es direkt auf, ohne
## den Knoten in den Baum zu hängen.
func build() -> void:
	if player != null:
		return
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	damage_by.resize(Enemies.SOURCES)
	floor_view = FloorView.new()
	floor_view.z_index = -20
	floor_view.setup(map)
	add_child(floor_view)
	under = Node2D.new()
	under.z_index = -5
	add_child(under)
	pickups = Pickups.new()
	pickups.setup(self)
	under.add_child(pickups)
	world = Node2D.new()
	world.y_sort_enabled = true
	add_child(world)
	obstacles = Obstacles.new()
	obstacles.setup(self, map)
	# Mauern unter der Welt (über dem Boden, unter Tokens, Bahnen und Kartenregeln), ihre Rechtecke in den Hindernissen
	walls = Walls.new()
	walls.z_as_relative = false
	walls.z_index = -8
	walls.setup(self, map)
	add_child(walls)
	obstacles.use_walls(walls)
	booking = RoomBooking.new()
	booking.setup(self)
	add_child(booking)
	for k in hero_ids.size():
		var figure := Player.new()
		figure.setup(self, hero_ids[k], k)
		# Sonderfähigkeiten (Turbo) wirken nicht als Fähigkeit: zählen nicht als Upskilling („trained“, Autodidakt)
		figure.skills = Skills.clean(skills[k], false) if k < skills.size() else {}
		# Im Koop nebeneinander
		figure.position = Vector2((k - (hero_ids.size() - 1) * 0.5) * 28.0, 0.0)
		world.add_child(figure)
		players.append(figure)
	player = players[0]
	tactics = Tactics.new(self)
	enemies = Enemies.new()
	enemies.setup(self)
	world.add_child(enemies)
	over = Node2D.new()
	over.z_index = 5
	add_child(over)
	projectiles = Projectiles.new()
	projectiles.setup(self)
	over.add_child(projectiles)
	bosses = Bosses.new()
	bosses.setup(self)
	over.add_child(bosses)
	hazards = Hazards.new()
	hazards.setup(self)
	over.add_child(hazards)
	effects = Effects.new()
	effects.setup(self)
	effects.z_index = 2
	over.add_child(effects)
	camera = Camera2D.new()
	add_child(camera)
	show = BossShow.new()
	show.setup(self)
	add_child(show)
	spawner = Spawner.new(self)
	for id in map.get("rules", []):
		var made := MapRule.make(str(id), self)
		if made != null:
			map_rules.append(made)
	if not map_rules.is_empty() and (with_hud or replica):
		rule_layer = Node2D.new()
		rule_layer.z_as_relative = false
		rule_layer.z_index = -7
		add_child(rule_layer)
		rule_layer.draw.connect(_draw_rules)
	# Die Kartenansicht zeigt, was schon im Bild war; im Metaverse die ganze Zelle (die Felder liegen modulo der Periode)
	explored = Explored.new(WrapRule.PERIOD, WrapRule.ORIGIN) if wrap != null else Explored.new()
	# Praktikanten (seit 0.32, Interns): Die mitgebrachten laufen mit, ihre Auren zählen ab dem ersten recompute; wer weit
	# draußen wartet (InternSpot), dem halten die Hindernisse den Platz frei
	interns_with = []
	if players.size() == 1:
		for id in start_interns:
			if not Interns.get_intern(str(id)).is_empty() and not str(id) in interns_with:
				interns_with.append(str(id))
	interns_brought = interns_with.duplicate()
	InternSpot.place(self)
	if intern_spot != Vector2.INF:
		obstacles.keep_free(intern_spot, InternSpot.CLEAR)
	internship = Internship.new()
	add_child(internship)
	internship.setup(self)
	# Der Merge-Request (Fusions-Fund): nach dem Praktikanten (seine Richtung zählt, die Mauern stehen schon), Möbel bleiben weg
	MergeSpot.place(self)
	if merge_spot != Vector2.INF:
		obstacles.keep_free(merge_spot, MergeSpot.CLEAR)
	merge_fund = MergeFund.new()
	add_child(merge_fund)
	merge_fund.setup(self)
	# Rack 42: nach dem Merge-Request (beide Richtungen zählen), vor der Tür bleibt es frei
	RackSpot.place(self)
	if rack_spot != Vector2.INF:
		obstacles.keep_free(rack_spot, RackSpot.CLEAR)
	rack = Rack42.new()
	add_child(rack)
	rack.setup(self)
	for figure in players:
		figure.inventory = Inventory.new(self, figure)
		var first := figure.inventory.add_weapon(start_weapon(figure.index))
		while first.id == str(figure.hero["weapon"]) and first.level < int(figure.hero.get("weapon_level", 1)):
			first.level_up()
		figure.inventory.recompute()
		figure.hp = figure.max_hp
		figure.revivals = int(figure.hero.get("revivals", 0)) + int(Skills.bonus(figure.skills, "revivals"))
		figure.rerolls = 2 + int(Skills.bonus(figure.skills, "rerolls"))
	inventory = player.inventory
	for figure in players:
		behaviors.append(BehaviorLog.new())
		reactions.append(ReactionLog.new())
		owed.append([])
		offers.append([])
	offer_ids.resize(players.size())
	offer_since.resize(players.size())
	focus = _center()
	obstacles.follow(view_center())
	# Im Tagesauftrag zählt keine Bestleistung, also auch keine Ansage mitten in der Runde; online auch nicht (auch
	# allein in einem Raum)
	if with_hud and players.size() == 1 and autopilot == null and daily.is_empty() and not replica:
		best_time = float(Records.load_best(map["id"])["time"])
	if with_hud:
		if map.get("dark", false):
			var darkness := Darkness.new()
			darkness.game = self
			darkness.blackout = bool(map.get("blackout", false))
			add_child(darkness)
		var pointer := ChestPointer.new()
		pointer.game = self
		add_child(pointer)
		hud = Hud.new()
		hud.setup(self)
		add_child(hud)
		# Das Gerücht zum Praktikanten weit draußen (InternSpot); kommt eine andere Ansage zuerst, reiht es sich ein
		if intern_rumor != "":
			hud.announce(intern_rumor)
		# Danach das Gerücht zum Merge-Request: Es reiht sich hinter der Ansage zum Praktikanten ein, statt sie zu überdecken
		if merge_rumor != "":
			hud.announce(merge_rumor)
		if rack_rumor != "":
			hud.announce(rack_rumor)
		camera.make_current()
		Sfx.start_music()
	_update_view(0.0)


## Nach einem Stillstand (Pause, Aufstieg, Koffer, Rundenstart) nimmt das Spiel so viele Bilder lang nie mehr Spielzeit,
## als echt vergangen ist (frame_delta): Godots Glättung der Bildzeit schätzt im Leerlauf (main.gd drosselt dort,
## docs/leistung-review.md A1) einen langsameren Bildtakt und lieferte danach einige Bilder lang zu große Schritte, auf
## Bildschirmen mit mehr als 60 Hz bis doppelt so groß: Das Spiel lief 10 bis 15 Bilder lang schneller (Fund von chrizz
## im Browser, 24.11.2026; unter Xvfb gemessen erstes Bild 19 statt 11 ms).
const RESUME_GUARD := 60
## Wann das letzte Bild kam (Time.get_ticks_usec), wie viele Bilder nach einem Stillstand noch begrenzt werden und wie
## viel echte Zeit dabei noch nicht verspielt ist (so stimmt die Summe auch, wenn die Uhr im Browser grob tickt)
var _frame_usec := 0
var _guard_left := 0
var _guard_budget := 0.0
var _was_running := false


func _process(delta: float) -> void:
	if not with_hud:
		return
	delta = frame_delta(delta, Time.get_ticks_usec())
	world_zoom = ScreenFit.world_zoom(get_window())
	camera.zoom = Vector2(world_zoom, world_zoom)
	view_size = get_viewport_rect().size / world_zoom
	# iPhone: Endbosse des Orts kleiner (Enemies.finale_shrink); online zeigt das Abbild die Größe vom Server
	enemies.finale_shrink = Enemies.IPHONE_FINALE if world_zoom > 1.0 and not replica else 1.0
	if replica:
		if net != null:
			net.frame(self, minf(delta, MAX_STEP))
	elif state == State.RUNNING:
		# Auftritt eines Endbosses: Das Spiel steht (keine Spielzeit, kein Schaden, BossShow)
		if show.holding():
			pass
		# Die Trefferpause gehört zum Spiel und läuft mit Turbo ebenso schneller ab
		elif hitstop > 0.0:
			hitstop -= delta * pace
		else:
			# Abgang eines Endbosses: kurz Zeitlupe (BossShow.pace)
			_advance(delta * show.pace())
	elif state == State.OVER and end_delay > 0.0:
		# Nachwirken: Rauch und Zahlen laufen weiter (mit Turbo so schnell wie davor), dann erst das Fenster
		effects.update(minf(delta, MAX_STEP) * pace)
		end_delay -= delta
		if end_delay <= 0.0:
			# Nach dem Sieg über das Frontier-Modell erst der Abspann (danach der Rückblick, Hud)
			if credits_due():
				hud.show_credits(end_result)
			elif recap_due():
				hud.show_recap(end_result)
			else:
				hud.show_end(end_result)
	# Auftritt, Schatten, Schritte, Abgang der Endbosse (echte Zeit)
	if replica or state == State.RUNNING:
		show.frame(minf(delta, MAX_STEP * 3.0))
	_update_view(delta)
	# Im Stillstand (Pause, Aufstieg, Koffer, Rundenende) ändert sich am Boden und im HUD nichts: nicht jedes Bild neu
	# zeichnen, damit der Leerlauf greift (docs/leistung-review.md A2); online treibt der Server weiter
	if not replica and state != State.RUNNING and not (state == State.OVER and end_delay > 0.0):
		return
	if rule_layer != null:
		rule_layer.queue_redraw()
	hud.refresh()


## Bildzeit fürs Spiel: Godots delta, nach einem Stillstand RESUME_GUARD Bilder lang höchstens so viel, wie an echter Zeit
## seit dem Stillstand noch übrig ist. now_usec wie Time.get_ticks_usec.
func frame_delta(delta: float, now_usec: int) -> float:
	var real := float(now_usec - _frame_usec) / 1000000.0 if _frame_usec > 0 else delta
	_frame_usec = now_usec
	var running := state == State.RUNNING
	if running and not _was_running:
		_guard_left = RESUME_GUARD
		_guard_budget = 0.0
	_was_running = running
	if not running or _guard_left <= 0:
		return delta
	_guard_left -= 1
	_guard_budget += maxf(real, 0.0)
	var step := minf(delta, _guard_budget)
	_guard_budget -= step
	return step


func _unhandled_input(event: InputEvent) -> void:
	if map_open() and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")
			or (InputMap.has_action("map") and event.is_action_pressed("map"))):
		# Karte offen: Esc, P, B, die Menütaste und die Taste für die Karte schließen sie, die Runde läuft weiter (nicht
		# erst ins Pausenmenü); auch online, wo die Runde unter der Karte ohnehin lief
		close_map()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and (state == State.RUNNING or state == State.PAUSED):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif state == State.RUNNING and InputMap.has_action("map") and event.is_action_pressed("map"):
		# Kartenansicht (Controls, voreingestellt M und die Ansichtstaste); die Minimap öffnet sie auch (Antippen)
		open_map()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif state == State.RUNNING and InputMap.has_action("turbo") and event.is_action_pressed("turbo") \
			and (turbo_possible() or turbo_locked()):
		# Turbo (Controls, voreingestellt T und RS): nur die Warnung, starten erst dort; gesperrt nur der Hinweis
		ask_turbo()
		if is_inside_tree():
			get_viewport().set_input_as_handled()
	elif (state == State.PAUSED or (replica and hud != null and hud.pause_panel.visible)) \
			and event is InputEventJoypadButton and event.is_action_pressed("ui_cancel"):
		# Am Gamepad geht B aus der Pause zurück ins Spiel (Esc steckt schon in „pause“)
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif OS.is_debug_build() and state == State.RUNNING and event is InputEventKey and event.pressed and not event.echo:
		_debug_key(event.physical_keycode)


## Nur im Debug-Build, zum Ausprobieren: F3 unverwundbar, F4 wählt den nächsten Boss (CFO, Zwillinge,
## Heuschrecken-Partner, CEO, Heuschrecke), F7 ruft ihn, F5 Upgrade, F6 eine Minute weiter, F8 ein
## Aktenkoffer, F9 alle Waffen der ersten Figur auf höchste Stufe samt Partnern, F10 aus.
func _debug_key(key: int) -> void:
	# Nur die Testtasten zählen als geschummelt, nicht jedes Laufen mit WASD im Editor
	if not key in [KEY_F3, KEY_F4, KEY_F5, KEY_F6, KEY_F7, KEY_F8, KEY_F9, KEY_F10]:
		return
	cheated = true
	# Es zählt nichts mehr, also auch keine Ansage einer neuen Bestzeit oder eines Überstunden-Rekords
	best_time = 0.0
	overtime_best = 0.0
	match key:
		KEY_F5:
			inventory.apply(inventory.choices(1)[0])
		KEY_F6:
			time += 60.0
		KEY_F3:
			debug_god = not debug_god
			announce("Unverwundbar" if debug_god else "Verwundbar")
		KEY_F4:
			debug_boss = (debug_boss + 1) % DEBUG_BOSSES.size()
			announce(DEBUG_BOSSES[debug_boss])
		KEY_F7:
			spawner._event([time, DEBUG_BOSSES[debug_boss], 1, ""])
		KEY_F8:
			drop_chest(player.position.x + 30.0, player.position.y, player.luck)
		KEY_F9:
			for id in ["firewall", "disketten", "kaffeetasse", "bluescreen", "zwangsupdate"]:
				if inventory.weapon(id) == null and inventory.weapons.size() < Items.WEAPON_SLOTS:
					inventory.add_weapon(id)
			for weapon in inventory.weapons:
				if weapon is Fusion:
					continue
				while weapon.level < weapon.max_level():
					weapon.level_up()
				var partner: String = Items.WEAPONS[weapon.id]["partner"]
				if not inventory.passives.has(partner) and inventory.passives.size() < Items.PASSIVE_SLOTS:
					inventory.passives[partner] = 1
			inventory.recompute()
		KEY_F10:
			for figure in players:
				figure.hp = 0.0
				figure.revivals = 0


func _notification(what: int) -> void:
	# Die Hindernisse hängen nicht im Baum (nur ihre Ebene in der Welt): mit der Runde freigeben, sonst blieben sie je
	# Runde zurück (Test der CLI unter macOS 18.12.2026: „1 resources still in use at exit“ nach td-cli --verify)
	if what == NOTIFICATION_PREDELETE:
		if obstacles != null and is_instance_valid(obstacles) and not obstacles.is_inside_tree():
			obstacles.free()
		return
	# Auf dem Handy auch, wenn die App in den Hintergrund geht. Online läuft die Runde weiter, da hält nichts an: Das
	# Menü geht auf und der Autopilot steuert die eigene Figur, bis man zurück ist (sonst liefe sie mit der letzten
	# Richtung weiter); gleich melden, ein Browser im Hintergrund rechnet keine Bilder mehr.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_pause_while_away()


## Anhalten, weil niemand mehr steuern kann (App im Hintergrund, Gamepad weg): an einem Gerät die Pause, online das Menü.
func _pause_while_away() -> void:
	if state != State.RUNNING or not with_hud:
		return
	if not replica:
		toggle_pause()
	elif hud != null and not hud.pause_panel.visible:
		toggle_pause()
		if net != null:
			net.sync_menu()


func step(dt: float) -> void:
	time += dt
	var before := focus
	focus = _center()
	obstacles.follow(view_center())
	for figure in players:
		figure.update(dt, _move_input(figure.index))
	_leash()
	focus = _center()
	focus_motion = (focus - before) / maxf(dt, 0.0001)
	# Keine Ränder (Metaverse): alles ins Abbild nächst der neuen Bildmitte, bevor jemand Abstände rechnet (nicht in Rack 42,
	# der Raum liegt außerhalb der Welt)
	if wrap != null and not in_rack():
		obstacles.follow(view_center())
		wrap.apply(view_center())
	# Praktikanten (seit 0.32): finden, mitlaufen, Auren (das Bremsen vor enemies.update)
	if internship != null:
		internship.update(dt)
	# Der Merge-Request weit draußen: einsammeln, gemerkte Funde einlösen
	if merge_fund != null:
		merge_fund.update(dt)
	# Rack 42: Tür, Verteidigung des Servers (vor dem Spawner: drinnen kommt nur, was die Schächte bringen)
	if rack != null:
		rack.update(dt)
	# Kartenregeln einmal je Schritt nachsehen: ohne Regeln (Ebene 1) und in der Feierabendrunde ruhen sie
	var ruled := rules_live()
	spawner.update(dt)
	# Mauern: Weg der Gegner (Flow-Field), bevor Bosse und Gegner laufen; wer zu lange in einem Raum steht, bekommt ein
	# Meeting (RoomBooking)
	walls.update_flow(dt)
	booking.update(dt)
	if ruled:
		for map_rule in map_rules:
			map_rule.update(dt)
	# Paketverlust (Metaverse, GlitchRule): Gegner, ihre Würfe und Vorwarnungen stehen still, die Figuren laufen weiter
	# (nicht in Rack 42: dort zählt GlitchRule nicht herunter, die Verteidigung stünde sonst still)
	var foe_dt := dt if lag_left <= 0.0 or in_rack() else 0.0
	bosses.update(foe_dt)
	enemies.update(foe_dt)
	hazards.update(foe_dt)
	for figure in players:
		if figure.downed:
			continue
		for weapon in figure.inventory.weapons:
			# Endbosse: Investitionsstopp legt eine Waffe still, im stromlosen Bereich läuft sie mit halbem Takt; dazu die
			# Kartenregeln (wie weapon_pace)
			var beat := bosses.weapon_pace(figure, weapon)
			if ruled and beat > 0.0:
				beat *= map_pace(figure, weapon)
			# Rechenzeit aus Rack 42
			if figure.rack_pace and overtime_from < 0.0:
				beat *= Rack42.PACE
			if beat > 0.0:
				weapon.update(dt * beat)
	projectiles.update(dt)
	pickups.update(dt)
	effects.update(dt)
	_check_downs(dt)
	# Ab Ebene 2: Fiel der Pflichttermin (erst jetzt, nach allen Treffern und Abgängen des Schritts), kommt die
	# Feierabendrunde; nicht, wenn im selben Augenblick alle am Boden liegen (dann ist die Runde verloren, _finish)
	if duty and duty_down_at < 0.0 and overtime_from < 0.0:
		_check_duty()
	if duty_down_at >= 0.0 and not duty_lap and not _all_down():
		_begin_lap()
	# In Überstunden nicht mehr: Der Datensatz der Rundenstatistik endet am Feierabend, Bewegung und Ausweichen danach
	# liest niemand. Woran die Überstunden scheitern, zählen die Treffer weiter (hurt_player, _check_downs). Mit Turbo
	# gar nichts mehr (recording).
	if recording() and overtime_from < 0.0 and not in_rack():
		_measure(dt)
	track_trail()
	# Mitten in der Runde die eigene Bestzeit knacken (nur wer noch keinen Feierabend auf der Karte hat)
	if best_time > 0.0 and best_time < RUN_LENGTH and time >= best_time:
		best_time = 0.0
		announce(Lang.t("Neue Bestzeit!"))
		Sfx.play("levelup", 1.4)
	if state != State.RUNNING:
		return
	# Feierabend um 17 Uhr; ab Ebene 2 erst nach dem Pflichttermin, um Mitternacht vertagt (verloren)
	var verdict := _day_end() if overtime_from < 0.0 else 0
	if _all_down():
		_finish(false)
	elif verdict != 0:
		if verdict < 0:
			announce(Lang.t("Mitternacht. Der Pflichttermin wird vertagt."), true)
		_finish(verdict > 0)
	elif nonstop:
		_run_offers()
	elif pending_levels > 0:
		_open_level_up()


## Ist der Arbeitstag vorbei? 1: Feierabend (Ebene 1 um 17 Uhr; mit Pflichttermin nach der Feierabendrunde, sobald
## nichts mehr fliegt, höchstens nach DUTY_LAP_MAX), −1: Mitternacht und der Pflichttermin steht noch, sonst 0.
func _day_end() -> int:
	if not duty:
		return 1 if time >= RUN_LENGTH else 0
	if duty_lap and time >= duty_down_at + DUTY_LAP and (not pickups.pulling() or time >= duty_down_at + DUTY_LAP_MAX):
		return 1
	if duty_down_at < 0.0 and time >= RUN_LENGTH + DUTY_LIMIT:
		return -1
	return 0


## Wie schnell eine Waffe gerade läuft: Endbosse (Investitionsstopp, stromlos, Bosses.weapon_pace), dazu die
## Kartenregeln. step rechnet dasselbe, mit einmal je Schritt nachgesehenen Regeln.
func weapon_pace(figure: Player, weapon: Weapon) -> float:
	var beat := bosses.weapon_pace(figure, weapon)
	if beat > 0.0 and rules_live():
		beat *= map_pace(figure, weapon)
	if figure.rack_pace and overtime_from < 0.0:
		beat *= Rack42.PACE
	return beat


## Ab Ebene 2, je Schritt nach allen Treffern: Steht vom Pflichttermin nichts mehr und kommt kein angemeldeter Nachfolger
## (Bosses.hold_duty), ist er gefallen, wenn ein Körper wirklich fiel (on_kill zählt mit). Gingen alle ohne Fall vom Feld
## (Flucht, Abgang, Enemies.remove), kommt er wieder (Spawner.recall_duty): Feierabend gibt es nur für einen Sieg.
func _check_duty() -> void:
	if not bosses.duty_began() or bosses.duty_standing() or bosses.duty_pending > 0:
		return
	if bosses.duty_fallen > 0:
		duty_down_at = time
		show.depart(bosses.duty_fell_at)
		if str(map.get("finale", "")) == "frontier":
			credits_owed = true
			frontier_down.emit()
	else:
		spawner.recall_duty()


## Messen für die Rundenstatistik, je Schritt nach allem anderen: Bewegung und angekündigte Gefahren je Figur, dazu
## welche Aktenkoffer schon zu sehen sind. Was der Autopilot für einen Menschen läuft (online beim Wählen, im Menü),
## ist nicht sein Verhalten. Die Bewegung (BehaviorLog) nur bis 17 Uhr: An ihr wird das Spielermodell am Arbeitstag
## geeicht; den Kampf gegen den Pflichttermin (ab Ebene 2) zählen Treffer und Ausweichen (ReactionLog) weiter.
func _measure(dt: float) -> void:
	var day := not (duty and time >= RUN_LENGTH)
	for k in mini(players.size(), behaviors.size()):
		var own := not (nonstop and steered(k))
		if day:
			if own:
				behaviors[k].step(self, players[k], dt)
			else:
				behaviors[k].skip()
		reactions[k].step(self, players[k], dt, own and not players[k].downed)
	pickups.watch_chests(view_rect(), time)


func _move_input(k: int) -> Vector2:
	var bot := _bot(k)
	if bot != null:
		return bot.steer()
	if nonstop and steered(k):
		return _stand_in(k).steer()
	if inputs.has(k):
		return inputs[k]
	if not with_hud:
		# Ohne Bildschirm (Tests, Server) steht, wer keinen Autopiloten und keine Eingabe hat
		return Vector2.ZERO
	if replica or players.size() == 1:
		return device_input()
	if k == 0 and hud != null and hud.touch_vector != Vector2.ZERO:
		return hud.touch_vector
	return Input.get_vector("p%d_left" % (k + 1), "p%d_right" % (k + 1), "p%d_up" % (k + 1), "p%d_down" % (k + 1))


## Laufrichtung von Tastatur, Gamepad oder Daumenstick, wenn eine Figur allein an diesem Gerät läuft.
func device_input() -> Vector2:
	if hud != null and hud.touch_vector != Vector2.ZERO:
		return hud.touch_vector
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _bot(k: int) -> AutoPilot:
	if k == 0 and autopilot != null:
		return autopilot
	return bots.get(k)


## Mitte aller Figuren, auch derer am Boden: Wer liegt, hält die Kamera fest, damit die anderen ihn
## nicht aus dem Bild verlieren.
func _center() -> Vector2:
	var sum := Vector2.ZERO
	for figure in players:
		sum += figure.position
	return sum / float(players.size())


## Gummiband: Keine Figur kommt weiter von der Mitte weg, als das Bild reicht.
func _leash() -> void:
	if players.size() < 2:
		return
	var center := _center()
	var half := view_size * 0.5 - LEASH_MARGIN
	for figure in players:
		var held := Vector2(clampf(figure.position.x, center.x - half.x, center.x + half.x),
			clampf(figure.position.y, center.y - half.y, center.y + half.y))
		if held != figure.position:
			figure.position = obstacles.push_out(held.x, held.y, Player.RADIUS)


## Die nächste Figur, die noch steht; liegen alle, die erste.
func nearest_player(at: Vector2) -> Player:
	var best: Player = null
	var best_d2 := INF
	for figure in players:
		if figure.downed:
			continue
		var d2 := figure.position.distance_squared_to(at)
		if d2 < best_d2:
			best_d2 = d2
			best = figure
	return best if best != null else player


func _all_down() -> bool:
	for figure in players:
		if not figure.downed:
			return false
	return true


## Wer kein Leben mehr hat, steht von selbst wieder auf (Dana) oder geht zu Boden. Kollegen holen
## Liegende zurück, indem sie lange genug danebenstehen.
func _check_downs(dt: float) -> void:
	for figure in players:
		if figure.downed:
			_rescue(figure, dt)
		elif figure.hp <= 0.0:
			if figure.revivals > 0:
				_revive(figure)
			else:
				figure.downed = true
				figure.hp = 0.0
				figure.rescue = 0.0
				if recording() and figure.index < reactions.size():
					reactions[figure.index].went_down()
				if players.size() > 1 and not _all_down():
					announce_fmt("%s wurde freigestellt! Kurz danebenstellen hilft.", [figure.label()])
					Sfx.play("lose")


## Helfen kann nur, wer noch Leben hat: Wer im selben Schritt tödlich getroffen wurde, aber erst später in der Liste
## zu Boden geht, zählt nicht mehr (sonst hinge der Ausgang an der Reihenfolge der Figuren; Befund von Codex).
func _rescue(figure: Player, dt: float) -> void:
	var helped := false
	for other in players:
		if other != figure and not other.downed and other.hp > 0.0 \
				and other.position.distance_to(figure.position) <= RESCUE_RADIUS:
			helped = true
			break
	if not helped:
		figure.rescue = maxf(0.0, figure.rescue - dt * 0.5)
		return
	figure.rescue += dt
	if figure.rescue >= RESCUE_TIME:
		figure.downed = false
		figure.rescue = 0.0
		figure.hp = figure.max_hp * 0.5
		figure.safe_time = 2.0
		figure.heal_time = 0.6
		counters["rescues"] += 1
		Sfx.play("levelup")
		announce_fmt("Der Betriebsrat legt Widerspruch ein! %s ist wieder da.", [figure.label()])


func _update_view(delta: float) -> void:
	var offset := Vector2.ZERO
	if shake > 0.0:
		# Stärker, je größer der Anlass (Boss, Not-Aus), und klingt mit der Zeit aus
		offset = Vector2(_shake_rng.randf_range(-1.0, 1.0), _shake_rng.randf_range(-1.0, 1.0)) * (1.5 + 8.0 * minf(shake, 0.5))
		shake -= delta
	var center := view_center()
	camera.position = center + offset
	floor_view.update_view(center, view_size)
	obstacles.update_view(center, view_size, delta)
	walls.update_view(center, view_size)
	explore_left -= delta
	if explore_left <= 0.0:
		explore_left = EXPLORE_EVERY
		if not in_rack():
			explored.mark(view_rect())


## Mitte des Bildes: die Mitte der Figuren, im Metaverse in der Zelle gehalten (WrapRule.camera_center: das Bild reicht
## nicht über den Rand, man sieht das Portal und springt hindurch).
func view_center() -> Vector2:
	if wrap == null or in_rack():
		return focus + view_pan
	return wrap.camera_center(focus + view_pan, view_size)


## Sichtbarer Ausschnitt der Welt.
func view_rect() -> Rect2:
	return Rect2(view_center() - view_size * 0.5, view_size)


## Ausschnitt, den alle Spieler sicher sehen (seen_size, sonst view_rect); im Metaverse ohne das Nebelband am Rand
## (GlitchRule.FOG): Fähigkeiten beginnen erst, wenn der Gegner scharf zu sehen ist.
func seen_rect() -> Rect2:
	var size := seen_size if seen_size.x > 0.0 else view_size
	var rect := Rect2(view_center() - size * 0.5, size)
	if glitch != null:
		rect = rect.grow(-GlitchRule.FOG)
	return rect


func add_weapon_node(weapon: Weapon) -> void:
	if weapon.ground:
		under.add_child(weapon)
	else:
		over.add_child(weapon)
		over.move_child(effects, -1)


# ---------------------------------------------------------------------------
# Rückmeldungen der Gegner

func on_hit(slot: int, amount: float, source: int) -> void:
	damage_by[source] += amount
	# Rückblick: nur Waffen (Blöcke der Figuren, Inventory.source_for; nicht die Abwärme der Praktikanten, nicht die
	# Sonderquelle), Name und Bild gleich mit, nur bei einem neuen Rekord
	if amount > best_hit and source < MAX_PLAYERS * Inventory.BLOCK:
		var striker := _weapon_of(source)
		if striker != null:
			best_hit = amount
			best_hit_source = source
			best_hit_name = striker.display_name()
			best_hit_icon = striker.icon_name()
	effects.number(enemies.px[slot], enemies.py[slot] - 12.0, amount)
	Sfx.play("hit", rng.randf_range(0.9, 1.15))


## Waffe (auch Teil einer Fusion) zu einer Trefferquelle, null, wenn keine.
func _weapon_of(source: int) -> Weapon:
	for figure in players:
		for weapon in figure.inventory.all_weapons():
			if weapon.source == source:
				return weapon
	return null


func on_kill(slot: int) -> void:
	var x := enemies.px[slot]
	var y := enemies.py[slot]
	var flags := enemies.flags[slot]
	effects.poof(x, y)
	if flags & EnemyTypes.F_PROP:
		counters["props"] += 1
		# Mining-Halle: Ein Rig wird verkauft (Tokens), sonst Pizza, Magnet oder Not-Aus wie aus dem Automaten
		if enemies.kind[slot] == EnemyTypes.RIG:
			bosses.mine.on_rig_down(slot)
		else:
			_snack_loot(x, y)
		Sfx.play("kill", 0.7)
		return
	# Gerät eines Bosses (Anker des Vendor Lock-in): kein Erledigter, keine Beute, nur der Boss erfährt davon
	if flags & EnemyTypes.F_GADGET:
		bosses.on_down(slot)
		Sfx.play("kill", 0.8)
		return
	# Klon des Avatar-CEO (Metaverse): kein Erledigter, keine Beute, nur Konfetti (AvatarCeo.on_down)
	if enemies.kind[slot] == EnemyTypes.AVATAR_CLONE:
		bosses.on_down(slot)
		return
	kills += 1
	if flags & (EnemyTypes.F_ELITE | EnemyTypes.F_BOSS):
		# Die Schachteln der Holding zählen als „Die Holding“, wenn die letzte fällt (downed_as)
		var kind_name := str(EnemyTypes.TYPES[enemies.kind[slot]].get("downed_as", EnemyTypes.TYPES[enemies.kind[slot]]["name"]))
		downed[kind_name] = int(downed.get(kind_name, 0)) + 1
		if not downed_at.has(kind_name):
			downed_at[kind_name] = time
		if enemies.kind[slot] == EnemyTypes.TWIN_BLUE or enemies.kind[slot] == EnemyTypes.TWIN_RED:
			_twin_down(slot)
		# Ab Ebene 2: Ein Körper des Pflichttermins fiel wirklich (ob er damit erledigt ist, prüft _check_duty am Ende des
		# Schritts, hier laufen noch die Waffen)
		if duty and flags & EnemyTypes.F_BOSS and bosses.is_duty(slot):
			bosses.duty_fallen += 1
			bosses.duty_fell_at = Vector2(x, y)
		elif enemies.crowned[slot] == 1 and not _crowned_left(slot):
			# Endboss des Orts ohne Pflichttermin (Ebene 1 um 16 Uhr): der letzte Körper fiel (den Pflichttermin meldet
			# _check_duty, dort kommen Nachfolger noch)
			show.depart(Vector2(x, y))
	# Gelenkte Gegner mit eigenem Zustand (Orchestrator und Subagents, Hyperscaler und Replikate) erfahren von ihrem Fall,
	# bevor die Beute fällt; die übrigen (Zwillinge, CEO, Endbosse der Ebene 1) haben dort nichts zu tun
	if flags & EnemyTypes.F_STEERED:
		bosses.on_down(slot)
	Sfx.play("kill", rng.randf_range(0.9, 1.25))
	if recording():
		# Was ein Boss gefressen hat, kommt mit seinen Tokens zurück (Rundenstatistik: nicht noch einmal gefallen)
		pickups.returned(enemies.xp[slot] - float(EnemyTypes.TYPES[enemies.kind[slot]]["xp"]))
	# Der NFT-Bro (Mining-Halle) lässt ein NFT mit doppeltem Wert fallen, die Hälfte davon platzt (Rug Pull)
	if enemies.kind[slot] == EnemyTypes.NFT_BRO:
		bosses.mine.drop_nft(x, y, enemies.xp[slot] * 2.0)
	elif market != null and rules_live():
		# Handelssaal: Im Bullenmarkt sind Tokens mehr wert (MarketRule)
		pickups.spawn_token(x, y, enemies.xp[slot] * market.token_factor())
	else:
		pickups.spawn_token(x, y, enemies.xp[slot])
	# Singularität: daneben gelegentlich ein halluzinierter Token, der beim Einsammeln zerfällt (TemperatureRule)
	if temperature != null and temperature.fake_token():
		var r := temperature.rng
		pickups.spawn(Pickups.FAKE, x + r.randf_range(-12.0, 12.0), y + r.randf_range(-12.0, 12.0), enemies.xp[slot])
	_drop_cache(enemies.kind[slot], flags, x, y)
	# Wer einen Boss besiegt, bekommt eine Atempause
	if enemies.kind[slot] in [EnemyTypes.TWIN_BLUE, EnemyTypes.TWIN_RED, EnemyTypes.GIER, EnemyTypes.CEO, EnemyTypes.CFO, EnemyTypes.LOCUST] \
			or flags & EnemyTypes.F_BOSS:
		spawner.calm(CALM)
	var luck := nearest_player(Vector2(x, y)).luck
	match enemies.kind[slot]:
		EnemyTypes.CEO:
			# Die Abfindung: ein Haufen Gold-Tokens und ein dicker Koffer
			for k in 12:
				pickups.spawn_token(x + rng.randf_range(-34.0, 34.0), y + rng.randf_range(-34.0, 34.0), 15.0)
			pickups.spawn(Pickups.CHEST, x + 10.0, y, 3.0 if rng.randf() < 0.25 * luck else 2.0)
			announce(Lang.t("Abfindung gesichert!"))
			hitstop = 0.1
			return
		EnemyTypes.CEO_LEDER:
			# Der geheime Boss: immer der dicke Koffer, dazu viele Tokens. Beim ersten Sieg steckt der Koffer in einem
			# Backofen, darin auch Die Grafikkarte (OvenShow)
			for k in CeoLeder.REWARD_TOKENS:
				pickups.spawn_token(x + rng.randf_range(-48.0, 48.0), y + rng.randf_range(-40.0, 40.0), CeoLeder.REWARD_VALUE)
			var oven := oven_due()
			pickups.spawn(Pickups.OVEN if oven else Pickups.CHEST, x + 12.0, y, 5.0)
			announce(Lang.t(Bosses.down_text(enemies.kind[slot])))
			if oven:
				gpu_dropped = true
				announce(Lang.t("Er hinterlässt einen Backofen. Da riecht doch was …"))
			shake = 0.5
			hitstop = 0.15
			return
		EnemyTypes.YACHT_INVESTOR:
			# Der geheime Gast der Steueroase: wie der CEO in Leather Jacket; beim ersten Sieg statt des Koffers der
			# Schließfach-Koffer mit dem Offshore-Konto (VaultShow)
			for k in Yacht.REWARD_TOKENS:
				pickups.spawn_token(x + rng.randf_range(-48.0, 48.0), y + rng.randf_range(-40.0, 40.0), Yacht.REWARD_VALUE)
			var vault := vault_due()
			pickups.spawn(Pickups.VAULT if vault else Pickups.CHEST, x + 12.0, y, 5.0)
			announce(Lang.t(Bosses.down_text(enemies.kind[slot])))
			if vault:
				offshore_dropped = true
				announce(Lang.t("Er lässt einen Koffer mit Schlüssel liegen. Ein Bankschließfach?"))
			shake = 0.5
			hitstop = 0.15
			return
		EnemyTypes.FRONTIER:
			# Der letzte Endboss: mehr Tokens als bei allen anderen, immer der dicke Koffer
			for k in Frontier.REWARD_TOKENS:
				pickups.spawn_token(x + rng.randf_range(-60.0, 60.0), y + rng.randf_range(-50.0, 50.0), Frontier.REWARD_VALUE)
			pickups.spawn(Pickups.CHEST, x + 12.0, y, 5.0)
			announce(Lang.t(Bosses.down_text(enemies.kind[slot])))
			shake = 0.5
			hitstop = 0.15
			return
		EnemyTypes.HAUSMEISTER:
			# Der geheime Gast der Singularität: wie der Yacht-Investor, dazu platzt sein Beutel (was er eingesaugt hat)
			for k in Janitor.REWARD_TOKENS:
				pickups.spawn_token(x + rng.randf_range(-48.0, 48.0), y + rng.randf_range(-40.0, 40.0), Janitor.REWARD_VALUE)
			var back := bosses.janitor.empty_bag()
			if back > 0.0:
				var parts := ceili(back / Janitor.REWARD_VALUE)
				for k in parts:
					pickups.spawn_token(x + rng.randf_range(-56.0, 56.0), y + rng.randf_range(-48.0, 48.0), back / parts)
				if recording():
					pickups.returned(back)
			pickups.spawn(Pickups.CHEST, x + 12.0, y, 5.0)
			announce(Lang.t(Bosses.down_text(enemies.kind[slot])))
			if back > 0.0:
				announce(Lang.t("Sein Beutel platzt: Alles Eingesaugte kommt zurück!"))
			shake = 0.5
			hitstop = 0.15
			return
		EnemyTypes.GIER:
			announce(Lang.t("Der Heuschrecken-Partner spuckt alles aus!"))
		EnemyTypes.LOCUST, EnemyTypes.OUTSOURCER, EnemyTypes.LIQUIDATOR, EnemyTypes.BOARD_CHAIR, EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT, \
				EnemyTypes.PROBE, EnemyTypes.HYPERSCALER, EnemyTypes.WHALE, EnemyTypes.HOLDING, EnemyTypes.OWNER, \
				EnemyTypes.AVATAR_CEO, EnemyTypes.HFT:
			# Endboss eines Models
			for k in 16:
				pickups.spawn_token(x + rng.randf_range(-40.0, 40.0), y + rng.randf_range(-40.0, 40.0), 20.0)
	if flags & EnemyTypes.F_BOSS:
		pickups.spawn(Pickups.CHEST, x + 12.0, y, 5.0 if rng.randf() < 0.25 * luck else 3.0)
		announce(Lang.t(Bosses.down_text(enemies.kind[slot])))
		shake = 0.4
		hitstop = 0.12
	elif flags & EnemyTypes.F_ELITE:
		# Ein gewöhnlicher Aktenkoffer: meist eine Sache, manchmal der Jackpot mit drei oder fünf (mit Glück öfter)
		drop_chest(x + 8.0, y, luck, LEGACY_THREE)
		hitstop = maxf(hitstop, 0.05)
	elif rng.randf() < 0.004 * luck:
		pickups.spawn(Pickups.PIZZA, x, y)


## Steht außer diesem noch ein Körper als Endboss des Orts (Enemies.crowned; die anderen Köpfe des Aufsichtsrats)?
func _crowned_left(slot: int) -> bool:
	for i in enemies.high:
		if i != slot and enemies.crowned[i] == 1 and enemies.state[i] == Enemies.ALIVE:
			return true
	return false


## Ein Synergie-Zwilling ist gefallen: Steht der andere da noch weiter weg als Bosses.LINK, waren sie getrennt
## (Erfolg „Entflechtung“). Beim zweiten lebt keiner mehr, dann zählt nichts.
func _twin_down(slot: int) -> void:
	var at := Vector2(enemies.px[slot], enemies.py[slot])
	for i in enemies.high:
		if i != slot and enemies.is_alive(i) and (enemies.kind[i] == EnemyTypes.TWIN_BLUE or enemies.kind[i] == EnemyTypes.TWIN_RED):
			if at.distance_to(Vector2(enemies.px[i], enemies.py[i])) > Bosses.LINK:
				counters["twins_split"] = 1
			return


## Token-Cache: Hedgefonds-Manager und Bosse immer (große Beträge in mehreren Stücken), sonst selten einer.
func _drop_cache(kind: int, flags: int, x: float, y: float) -> void:
	var value := 0
	match kind:
		EnemyTypes.TWIN_BLUE, EnemyTypes.TWIN_RED:
			value = 15
		EnemyTypes.GIER:
			value = 20
		EnemyTypes.CEO:
			value = 40
		EnemyTypes.LOCUST, EnemyTypes.OUTSOURCER, EnemyTypes.LIQUIDATOR, EnemyTypes.BOARD_CHAIR, EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT, \
				EnemyTypes.PROBE, EnemyTypes.HYPERSCALER, EnemyTypes.WHALE, EnemyTypes.HOLDING, EnemyTypes.OWNER, \
				EnemyTypes.AVATAR_CEO, EnemyTypes.HFT:
			value = 60
		EnemyTypes.ORCHESTRATOR:
			value = 15
		EnemyTypes.CEO_LEDER, EnemyTypes.YACHT_INVESTOR, EnemyTypes.HAUSMEISTER:
			value = 80
		EnemyTypes.FRONTIER:
			value = 90
		_:
			if flags & EnemyTypes.F_BOSS:
				value = 30
			elif flags & EnemyTypes.F_ELITE:
				value = 5
	if value == 0:
		if rng.randf() < 0.005:
			pickups.spawn(Pickups.CACHE, x, y, 1.0)
		return
	var coins := maxi(1, value / 5)
	for k in coins:
		pickups.spawn(Pickups.CACHE, x + rng.randf_range(-24.0, 24.0), y + rng.randf_range(-24.0, 24.0), float(value) / coins)


func add_cache(amount: float) -> void:
	token_cache += amount


## Was am Ende aufs Konto geht: der gesammelte Token-Cache plus 10 je durchgehaltener Minute des Arbeitstags (bis
## 17 Uhr: wer ab Ebene 2 den Pflichttermin stehen lässt, verdient damit nichts dazu) und 100 für den Feierabend, mit
## Skonto (Ricarda) für alle etwas mehr, aber nur einmal, und mal dem Effort; ohne Feierabend
## zählt vom Zuschlag eines höheren Efforts nur die Hälfte (sonst lohnte es, auf max absichtlich früh zu
## verlieren). Das Spesenkonto rechnet Profile dazu.
func earned_cache() -> int:
	var parts := cache_parts()
	return roundi((parts["collected"] + parts["minutes"] + parts["closing"] + parts["offshore"]) * (1.0 + parts["skonto"])
		* (1.0 + parts["modifier"]) * parts["effort"])


## Woraus sich earned_cache zusammensetzt, fürs Ende der Runde.
func cache_parts() -> Dictionary:
	var skonto := 0.0
	for figure in players:
		skonto = maxf(skonto, float(figure.hero.get("cache", 0.0)))
	var factor := float(effort["cache"])
	if not won and factor > 1.0:
		factor = 1.0 + (factor - 1.0) * 0.5
	var base := token_cache + 10.0 * floorf(minf(time, RUN_LENGTH) / 60.0) + (100.0 if won else 0.0)
	return {"collected": token_cache, "minutes": 10.0 * floorf(minf(time, RUN_LENGTH) / 60.0), "closing": 100.0 if won else 0.0,
		"offshore": offshore_interest(base, OFFSHORE_CAP), "skonto": skonto, "modifier": Modifiers.bonus(modifiers), "effort": factor}


## Zinsen des Offshore-Kontos (geheimer Gegenstand, Beute des Yacht-Investors): Zinseszins mit OFFSHORE_RATE je volle
## Minute, seit die erste Figur es hat, auf base (was sonst zusammenkam), höchstens cap. Nur Token-Cache, keine Stärke;
## nicht im Tagesauftrag (dort kommt es ohnehin nie in den Pool), 0 ohne Konto.
func offshore_interest(base: float, cap: float) -> float:
	if offshore_from < 0.0 or not daily.is_empty() or cap <= 0.0:
		return 0.0
	var held := floorf(maxf(0.0, time - offshore_from) / 60.0)
	return minf(cap, maxf(0.0, base) * (pow(1.0 + OFFSHORE_RATE, held) - 1.0))


func _snack_loot(x: float, y: float) -> void:
	if rng.randf() < 0.25:
		pickups.spawn(Pickups.CACHE, x + 8.0, y, 3.0)
	var roll := rng.randf() * 100.0
	if roll < 36.0:
		pickups.spawn(Pickups.PIZZA, x, y)
	elif roll < 62.0:
		pickups.spawn(Pickups.MAGNET, x, y)
	elif roll < 72.0:
		pickups.spawn(Pickups.NOTAUS, x, y)
	else:
		pickups.spawn_token(x, y, 25.0)


## Ein Treffer für die Figur who. cause, slot und crowd nur für die Rundenstatistik (ReactionLog): woher er kommt
## (Hurt), bei Berührung der Gegner und wie viele die Figur gerade berühren, bei Würfen das Geschoss.
func hurt_player(power: float, who: Player = null, cause: Hurt = Hurt.OTHER, slot: int = -1, crowd: int = 1) -> void:
	if who == null:
		who = player
	if state != State.RUNNING or debug_god or who.downed or who.safe_time > 0.0 or replica:
		return
	var amount := maxf(1.0, power - who.armor)
	# Domir erkennt Angriffe: weniger Schaden durch Würfe und Geschosse (Characters, „aware“)
	if cause in THROWN:
		amount *= 1.0 - float(who.hero.get("aware", 0.0))
	if nonstop and guarded(who.index):
		amount *= CHOOSING_DAMAGE
	if recording() and who.index < reactions.size():
		reactions[who.index].hurt(self, who, cause, slot, crowd, minf(amount, maxf(0.0, who.hp)))
	who.hp -= amount
	who.hurt_time = 0.15
	# Für die Erfolge „Weiße Weste“ und „Souverän“
	who.last_hit = time
	var left := maxf(0.0, who.hp) / maxf(1.0, who.max_hp)
	if left < who.lowest:
		who.lowest = left
		who.lowest_at = time
	shake = maxf(shake, 0.1)
	Sfx.play("hurt")
	# Stop-Loss (Ronja, Handelssaal): unter 30 % kurz unverwundbar
	if not interns_with.is_empty() and internship != null:
		internship.aura.stop_loss(who)


func heal(amount: float, show: bool, who: Player = null) -> void:
	if who == null:
		who = player
	if who.downed or replica:
		return
	var before := who.hp
	who.hp = minf(who.max_hp, who.hp + amount)
	if show and who.hp > before:
		who.heal_time = 0.3
		effects.text(who.position.x - 30.0, who.position.y - 20.0, "+%d" % roundi(who.hp - before), Color("#6fe08a"))


## Tokens zählen für alle; wie viel sie wert sind, hängt von der Figur ab, die sie einsammelt, und vom Effort
## (Faktor xp in Efforts, derzeit überall 1).
func add_xp(amount: float, who: Player = null) -> void:
	if who == null:
		who = player
	var gained := amount * who.growth * float(effort.get("xp", 1.0))
	xp += gained
	tokens += gained
	while xp >= xp_next:
		xp -= xp_next
		level += 1
		pending_levels += 1
		xp_next = Progression.needed(level)


## Not-Aus: alle Finance Bros im Bild sind sofort raus; Elite und Replikate des Hyperscalers (sonst wäre Auto-Scaling
## mit einem Druck erledigt) verlieren nur ein Viertel ihres Lebens, Bosse und ihre Geräte (Anker) nichts.
func emergency_stop() -> void:
	counters["notaus"] += 1
	var view := view_rect().grow(24.0)
	for i in enemies.high:
		if enemies.state[i] != Enemies.ALIVE:
			continue
		if enemies.flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_PROP | EnemyTypes.F_GADGET) or enemies.is_turned(i):
			continue
		if not view.has_point(Vector2(enemies.px[i], enemies.py[i])):
			continue
		if enemies.flags[i] & EnemyTypes.F_ELITE or enemies.kind[i] == EnemyTypes.REPLICA:
			enemies.hit(i, enemies.hp_max[i] * 0.25, SPECIAL_SOURCE, enemies.px[i], enemies.py[i], 0.0, 0.0)
		else:
			enemies.kill(i)
	# Folien und Kurszettel im Flug und Meetings im Bild sind auch weg
	hazards.clear_view(view)
	shake = 0.45
	Sfx.play("boom")
	flash(Color(1.0, 0.35, 0.25, 0.55))
	announce(Lang.t("Not-Aus!"))


## Wieder eingestellt (Dana): halbes Leben, alles in der Nähe fliegt weg und nimmt Schaden.
func _revive(figure: Player) -> void:
	figure.revivals -= 1
	figure.revived += 1
	figure.hp = figure.max_hp * 0.5
	figure.heal_time = 0.6
	var p := figure.position
	for slot in enemies.query_circle(p.x, p.y, 110.0, false):
		enemies.hit(slot, 40.0 * figure.might, SPECIAL_SOURCE, p.x, p.y, 260.0, 0.5)
	shake = 0.4
	Sfx.play("levelup")
	flash(Color(1.0, 0.9, 0.5, 0.6))
	announce(Lang.t("Wieder eingestellt!"))


## Ansage in der Mitte; auf dem Koop-Server für die Browser mitgeschrieben (deutscher Text, den der
## Browser selbst übersetzt).
## urgent: Ereignisse und Bosse, die sofort zu sehen sein sollen (überholen wartende Ansagen).
func announce(text: String, urgent: bool = false) -> void:
	if recorder != null:
		recorder.message({"t": "ansage", "text": text, "dringend": urgent})
	if hud != null:
		hud.announce(text, urgent)


## Ansage mit Platzhaltern: key ist der deutsche Text mit %s, übersetzt wird erst beim Anzeigen,
## Texte unter den Werten auch (etwa der Name eines Sets). urgent wie bei announce.
func announce_fmt(key: String, args: Array, urgent: bool = false) -> void:
	if recorder != null:
		recorder.message({"t": "ansage", "text": key, "args": args, "dringend": urgent})
	if hud != null:
		hud.announce(Lang.t(key) % Lang.each(args), urgent)


## Ansage für eine Figur (Nummer k), key mit Platzhaltern wie announce_fmt: am Gerät mit Hud immer (auch im Koop an einem
## Gerät), im Online-Koop nur auf dem Gerät dieser Figur (KoopClient, Feld „an“).
func announce_for(k: int, key: String, args: Array, urgent: bool = false) -> void:
	if recorder != null:
		recorder.message({"t": "ansage", "text": key, "args": args, "dringend": urgent, "an": k})
	if hud != null:
		hud.announce(Lang.t(key) % Lang.each(args) if not args.is_empty() else Lang.t(key), urgent)


## Abspann (CreditsShow) nach dem Sieg über das Frontier-Modell (credits_owed ab frontier_down): nur am Gerät mit Bild, nicht online (Abbild), nicht für
## Bots, nicht am Ende der Überstunden.
func credits_due() -> bool:
	return credits_owed and with_hud and hud != null and not replica and autopilot == null and won and overtime_from < 0.0


## Rückblick (RecapShow) zwischen Nachwirken und Endfenster: nur am Gerät mit Bild, nicht online (Abbild), nicht für Bots,
## nur am Ende des Arbeitstags (nicht der Überstunden) und erst ab RECAP_MIN Spielzeit, sonst gibt es nichts zu erzählen.
func recap_due() -> bool:
	return with_hud and hud != null and not replica and autopilot == null and overtime_from < 0.0 and time >= RECAP_MIN \
		and RecapShow.wanted()


## Darkness bei Bedarf (Stromausfall durch den Hausmeister, Janitor) auf Karten ohne eigene Dunkelheit: nur mit Bild,
## einmal je Runde, ohne Grundlicht (Darkness.outage).
func ensure_darkness() -> void:
	if not with_hud or not is_inside_tree():
		return
	for child in get_children():
		if child is Darkness:
			return
	var darkness := Darkness.new()
	darkness.game = self
	darkness.outage = true
	add_child(darkness)


func flash(color: Color) -> void:
	if recorder != null:
		recorder.message({"t": "blitz", "farbe": color.to_html()})
	if hud != null:
		hud.flash(color)


# ---------------------------------------------------------------------------
# Stufen, Koffer, Pause, Ende

func _choice_count(who: Player) -> int:
	var lucky := 4 if rng.randf() < (who.luck - 1.0) * 1.6 else 3
	return maxi(lucky, int(who.hero.get("offers", 3)))


func _open_level_up() -> void:
	state = State.LEVEL_UP
	chooser = 0
	Sfx.play("levelup")
	_offer()


## Bietet der Figur, die dran ist, ihre Upgrades an; Autopiloten wählen selbst. Ist alles ausgebaut und es
## gibt nur noch Extras, nimmt das Spiel eins ohne Fenster (am Ende einer starken Runde käme sonst alle paar
## Sekunden eins): Pizza, wenn es knapp ist, sonst reihum Überstunden, Teamevent, Spesenabrechnung.
func _offer() -> void:
	var who := players[chooser]
	choices = who.inventory.choices(_choice_count(who))
	var bot := _bot(chooser)
	if bot != null:
		# Das Spielermodell (HumanPilot) würfelt auch neu, wenn nichts passt
		if who.rerolls > 0 and bot.wants_reroll(choices):
			who.rerolls -= 1
			choices = who.inventory.choices(_choice_count(who))
		choose(bot.choose(choices))
	elif _only_extras(choices):
		var k := _pick_extra(who)
		# Ohne eigene Wahl: zählt nicht gegen den Erfolg „Diät“
		if choices[k]["id"] == "pizza":
			counters["pizzas_auto"] += 1
		effects.text(who.position.x - 30.0, who.position.y - 30.0, str(choices[k]["name"]), Color("#ffd35a"))
		choose(k)
	elif hud != null:
		_choice_shown(chooser)
		hud.show_level_up(level - pending_levels + 1, choices, who.rerolls, who if players.size() > 1 else null)
	else:
		_choice_shown(chooser)
		level_offered.emit(who, choices, who.rerolls)


## Ein Aufstieg ist zu sehen (Dauer der Wahl für BehaviorLog); ab dem Turbo nicht mehr gemessen (recording).
func _choice_shown(k: int) -> void:
	if k < behaviors.size() and recording():
		behaviors[k].choice_shown()


## Extra ohne Fenster: Pizza bei weniger als halbem Leben, sonst das nächste in der Reihe. options sind die Angebote
## (ohne: choices, die der Figur, die gerade dran ist).
func _pick_extra(who: Player, options: Array = []) -> int:
	if options.is_empty():
		options = choices
	if not who.downed and who.hp < who.max_hp * 0.5:
		for k in options.size():
			if options[k]["id"] == "pizza":
				return k
	for step in EXTRA_TURN.size():
		var wanted: String = EXTRA_TURN[(who.extra_turn + step) % EXTRA_TURN.size()]
		for k in options.size():
			if options[k]["id"] == wanted:
				who.extra_turn = (who.extra_turn + step + 1) % EXTRA_TURN.size()
				return k
	return 0


static func _only_extras(options: Array) -> bool:
	return options.all(func(option: Dictionary) -> bool: return option["type"] == "extra")


func choose(index: int) -> void:
	if replica:
		# Online wählt der Server; der Browser schickt nur die Wahl
		if net != null:
			net.send_choice(index)
		if hud != null:
			hud.hide_panels()
		return
	if state != State.LEVEL_UP or chooser < 0 or index < 0 or index >= choices.size():
		return
	if chooser < behaviors.size():
		behaviors[chooser].choice_made()
	players[chooser].inventory.apply(choices[index])
	Sfx.play("select")
	chooser += 1
	if chooser < players.size():
		_offer()
		return
	chooser = -1
	pending_levels -= 1
	if pending_levels > 0:
		_open_level_up()
	else:
		state = State.RUNNING
		if hud != null:
			hud.hide_panels()


func reroll() -> void:
	if replica:
		if net != null:
			net.send_reroll()
		return
	if state != State.LEVEL_UP or chooser < 0:
		return
	var who := players[chooser]
	if who.rerolls <= 0:
		return
	who.rerolls -= 1
	choices = who.inventory.choices(_choice_count(who))
	Sfx.play("select", 0.8)
	if hud != null:
		hud.show_level_up(level - pending_levels + 1, choices, who.rerolls, who if players.size() > 1 else null)
	else:
		level_offered.emit(who, choices, who.rerolls)


## Der Praktikant weit draußen ist gefunden (InternRing: die Zeit im Kreis ist um): Er läuft ab jetzt mit, seine Aura wirkt
## bis zum Rundenende. Gespeichert je Firma (Interns.find), wenn die Runde freischalten darf (wie oven_due) und dies der
## Rechner der Firma ist: Der Koop-Server (nonstop) rechnet für alle und speichert nichts, die Browser tun es selbst, wenn der
## Spielstand ihn meldet (Internship.replicate). Eine kurze Tafel, die Runde steht so lange (wie die Turbo-Warnung,
## close_intern); online gibt es sie nicht, dort sagt es die Ansage allen.
func find_intern() -> void:
	var id := intern_id
	if id == "":
		return
	intern_id = ""
	intern_spot = Vector2.INF
	intern_revealed = false
	intern_found = id
	intern_found_at = time
	internship.ring.reset()
	if not id in interns_with:
		interns_with.append(id)
	if not cheated and autopilot == null and daily.is_empty() and not replica and not nonstop:
		Interns.find(id)
	for figure in players:
		figure.inventory.recompute()
	internship.join(id)
	Sfx.play("reveal")
	if recorder != null:
		var entry := Interns.get_intern(id)
		announce_fmt("Praktikant dabei: %s (%s)!", [str(entry.get("name", id)), str(entry.get("aura_name", ""))], true)
	if hud != null and state == State.RUNNING:
		state = State.PAUSED
		hud.show_intern(id)


func close_intern() -> void:
	if state != State.PAUSED:
		return
	state = State.RUNNING
	hud.hide_panels()


## Ein Merge-Request hat zwei Waffen verschmolzen (MergeFund.redeem; Inventory.fuse hat es schon getan): Ansage, Goldblitz und
## Ton wie bei der Fusion aus dem Aktenkoffer. Allein und im Koop an einem Gerät (mit Hud, nicht für Bots) zeigt die Karte der
## Fusion wie im Aufstieg, was verschmolzen ist (ChestPanel, Hud.show_merge); die Runde steht so lange wie beim Aktenkoffer
## (State.CHEST, close_chest). Online gibt es keine Tafel (die Runde hält nie an), dort kommen die Ansage und mit der
## Ausrüstung die Fusion.
func merge_fused(figure: Player, fusion: Fusion) -> void:
	announce_fmt("Verschmolzen: %s!", [Items.FUSIONS[fusion.id]["name"]], true)
	flash(Color(1.0, 0.85, 0.35, 0.4))
	Sfx.play("levelup", 1.1)
	if hud != null and state == State.RUNNING and not nonstop and not replica and _bot(figure.index) == null:
		var option := figure.inventory.describe({"type": "fusion", "id": fusion.id, "level": 1})
		state = State.CHEST
		hud.show_merge(option, figure if players.size() > 1 else null)


## Fällt der CEO in Leather Jacket jetzt, lässt er den Backofen mit der Grafikkarte fallen? Nur solange sie nicht
## beschafft ist (gpu_pending) und nur, wenn sie diese Runde auch freischalten darf (wie main._on_secret_down: nicht mit
## Testtasten, nicht beim Zuschauen, nicht im Tagesauftrag, nicht im Abbild). Sonst der Koffer wie immer.
func oven_due() -> bool:
	return gpu_pending and not cheated and (autopilot == null or finds_for_bots) and daily.is_empty() and not replica


## Den Fund der Grafikkarte melden (einmal je Runde): beim Öffnen des Backofens, sonst am Ende der Runde, falls er noch
## lag (settle_gpu).
func _gpu_found(shown: bool) -> void:
	if not gpu_pending:
		return
	gpu_pending = false
	gpu_found.emit(shown)


## Die Runde endet (Feierabend, Überstunden vorbei, zurück ins Titelbild): Lag der Backofen noch, gilt der Fund trotzdem,
## ohne Show. Wer den CEO besiegt hat, soll die Waffe nicht verlieren, weil er nicht mehr zum Ofen kam.
func settle_gpu() -> void:
	if gpu_dropped:
		_gpu_found(false)
	if offshore_dropped:
		_offshore_found(false)


## Fällt der Yacht-Investor jetzt, lässt er den Schließfach-Koffer mit dem Offshore-Konto fallen? Wie oven_due: nur
## solange es nicht gefunden ist (offshore_pending), nicht mit Testtasten, nicht beim Zuschauen, nicht im Tagesauftrag,
## nicht im Abbild.
func vault_due() -> bool:
	return offshore_pending and not cheated and (autopilot == null or finds_for_bots) and daily.is_empty() and not replica


## Den Fund des Offshore-Kontos melden (einmal je Runde): beim Öffnen des Schließfach-Koffers, sonst am Ende der Runde.
func _offshore_found(shown: bool) -> void:
	if not offshore_pending:
		return
	offshore_pending = false
	offshore_found.emit(shown)


## Koffer-Jackpot (Wunsch von chrizz, 29.10.2026, Konzept in docs/ideen.md, „Koffer mit Auswahl?“): Ein gewöhnlicher
## Aktenkoffer (Elite wie Hedgefonds-Manager, Heuschrecken-Partner, Zwillinge, Orchestrator; Strandgut der Steueroase)
## hat meist eine Sache, manchmal drei (JACKPOT_3, Stufe 1: der Kofferöffner der Show mit lila Haaren, lila Licht),
## selten fünf (JACKPOT_5, Stufe 2: Gold-Lila); Glück hebt beide Chancen im selben Maß wie vorher die eine. Bis zum
## 29.10. hatte er eine Sache oder mit 12 % mal Glück drei: Im Mittel bringt er mit 1 + (2 · 0,08 + 4 · 0,02) · Glück
## genauso viel wie vorher 1 + 2 · 0,12 · Glück (bei Glück 1 je 1,24 Sachen; docs/balancing.md, „Koffer-Jackpot“), nur
## mit mehr Streuung. Die
## dicken Koffer von Bossen, CEO und geheimen Bossen bleiben, wie sie waren (drei bis fünf Sachen, Show in Gold): Der
## Jackpot ist das Glück im gewöhnlichen Koffer, so bleiben die lila Haare selten. Gewürfelt wird beim Fallen mit genau
## einem Zug aus rng wie vorher (gleiche Folge des Zufalls: Runden gehen erst an einem Koffer mit anderem Inhalt
## auseinander), das Glück der Figur, die am nächsten ist.
const JACKPOT_3 := 0.08
const JACKPOT_5 := 0.02
## Vor dem Jackpot: so oft (mal Glück) ließ Elite einen Koffer mit drei Sachen fallen
const LEGACY_THREE := 0.12
## Probe für Messungen (bots.gd --koffer=alt): Koffer fallen wie vor dem Jackpot, ohne Stufe; das Spiel setzt es nie
static var chest_legacy := false


## Ein gewöhnlicher Aktenkoffer fällt (siehe JACKPOT_3): würfelt, wie viele Sachen drin sind, und merkt die Stufe des
## Jackpots am Koffer (Pickups.jackpot). legacy_three: wie oft er vor dem Jackpot drei Sachen hatte (Elite LEGACY_THREE,
## Strandgut und Testtaste 0, ohne Wurf); zählt nur mit chest_legacy. Liefert den Platz in Pickups (−1: kein Platz).
func drop_chest(x: float, y: float, luck: float, legacy_three: float = 0.0) -> int:
	var count := 1
	var stage := 0
	if chest_legacy:
		if legacy_three > 0.0 and rng.randf() < legacy_three * luck:
			count = 3
	else:
		var roll := rng.randf()
		if roll < JACKPOT_5 * luck:
			count = 5
			stage = 2
		elif roll < (JACKPOT_5 + JACKPOT_3) * luck:
			count = 3
			stage = 1
	var slot := pickups.spawn(Pickups.CHEST, x, y, float(count))
	if slot >= 0:
		pickups.jackpot[slot] = stage
	return slot


## Stufe des Jackpots zum Zeigen (Show, Ton, Ansage), wenn ein Koffer mit dieser Stufe aufgeht: 0 gewöhnlich, 1 lila,
## 2 Gold-Lila. Der Backofen und der Schließfach-Koffer haben ihre eigene Show (immer 0).
static func jackpot_of(stage: int, oven: bool = false, vault: bool = false) -> int:
	return 0 if oven or vault else clampi(stage, 0, 2)


## Ansage und Ton des Jackpots ohne Show (Bots, Zuschauen, online auf dem Server: Töne gehen aufgezeichnet an alle)
const JACKPOT_SOUNDS := ["", "jackpot3", "jackpot5"]
const JACKPOT_TITLES := ["", "Jackpot!", "Mega-Jackpot!"]


## Aktenkoffer: Was drin ist, bekommt die Figur, die ihn aufgehoben hat. oven: der Backofen des CEO in Leather Jacket
## (derselbe Inhalt wie sein Koffer, zählt auch als Koffer; dazu der Fund der Grafikkarte, OvenShow statt ChestShow).
## vault: der Schließfach-Koffer des Yacht-Investors (ebenso, dazu das Offshore-Konto, VaultShow). stage: Stufe des
## Jackpots, die der Koffer beim Fallen bekam (drop_chest); count enthält ihn schon.
func open_chest(count: int, _x: float, _y: float, who: Player = null, oven: bool = false, vault: bool = false, stage: int = 0) -> void:
	if who == null:
		who = player
	var jackpot := jackpot_of(stage, oven, vault)
	# Glück: Chance auf einen Inhalt mehr (Naomi 15 %, Glückskeks ganz ausgebaut 22,5 %)
	var bonus := 1 if rng.randf() < (who.luck - 1.0) * 0.75 else 0
	var rewards := who.inventory.chest_rewards(count + bonus)
	counters["chests"] += 1
	add_cache(5.0 * count)
	Sfx.play("chest")
	# Entwicklungen und Fusionen sind die großen Momente: Goldblitz, danach eine Ansage
	for reward in rewards:
		if reward["type"] == "evolution" and first_evolution < 0.0:
			first_evolution = time
		if reward["type"] == "evolution":
			flash(Color(1.0, 0.85, 0.35, 0.4))
			announce_fmt("Entwickelt: %s!", [Items.EVOLUTIONS[reward["id"]]["name"]])
		elif reward["type"] == "fusion":
			flash(Color(1.0, 0.85, 0.35, 0.4))
			announce_fmt("Verschmolzen: %s!", [Items.FUSIONS[reward["id"]]["name"]])
	chest_opened.emit(who, rewards, jackpot)
	var show := _bot(who.index) == null and hud != null
	if oven:
		_gpu_found(show)
	if vault:
		_offshore_found(show)
	if not show:
		# Ohne Show (Zuschauen, online auf dem Server) wenigstens Ton und Ansage des Jackpots; online sagt es der Browser
		# des Spielers selbst an (KoopClient, „koffer“ mit Stufe), der Ton geht aufgezeichnet an alle
		if jackpot > 0:
			Sfx.play(JACKPOT_SOUNDS[jackpot])
			if hud != null:
				hud.announce(Lang.t(JACKPOT_TITLES[jackpot]) + " " + Lang.t("%d Sachen im Koffer") % rewards.size())
		return
	state = State.CHEST
	hud.show_chest(rewards, who if players.size() > 1 else null, roundi(5.0 * count), oven, vault, jackpot)


func close_chest() -> void:
	if state == State.CHEST:
		state = State.RUNNING
		hud.hide_panels()


func toggle_pause() -> void:
	if replica:
		# Online hält die Runde nicht an: Das Menü ist nur hier offen (Ausrüstung, Vibes, Ton, Raum verlassen), solange
		# steuert der Autopilot die eigene Figur (KoopClient meldet es dem Server und holt danach ein offenes Angebot
		# wieder hervor)
		if hud.pause_panel.visible:
			hud.hide_panels()
		else:
			hud.show_pause()
		return
	if state == State.RUNNING:
		state = State.PAUSED
		hud.show_pause()
	elif state == State.PAUSED:
		state = State.RUNNING
		hud.hide_panels()
		if turbo_active() and not turbo_told:
			_tell_turbo()


# ---------------------------------------------------------------------------
# Kartenansicht (seit 0.32, MapView)

## Steht die Kartenansicht gerade da?
func map_open() -> bool:
	return hud != null and hud.map_view != null and hud.map_view.visible


## Die Kartenansicht öffnen (Taste M, Ansichtstaste, Minimap antippen): Die Runde hält an wie bei der Turbo-Warnung
## (State.PAUSED); online (Abbild) läuft sie weiter, die Karte liegt dann nur darüber, wie dort das Pausenmenü. Nur aus der
## laufenden Runde und nie über einem Fenster (Aufstieg, Koffer, Pause, Turbo, Praktikant, Ende). Liefert, ob sie aufging.
func open_map() -> bool:
	if hud == null or state != State.RUNNING or hud.panel_open() or in_rack():
		return false
	if not replica:
		state = State.PAUSED
	hud.show_map()
	return true


## Zurück ins Spiel: Online lief es ohnehin. Nach dem Stillstand begrenzt frame_delta die ersten Bilder (RESUME_GUARD).
func close_map() -> void:
	if not map_open():
		return
	if not replica and state == State.PAUSED:
		state = State.RUNNING
	hud.hide_panels()


# ---------------------------------------------------------------------------
# Turbo (Skills.TURBO, frei nach dem ersten Feierabend: Unlocks.turbo_open)

## Turbo (Wunsch von chrizz, 21.10.2026: „das game auf 1.5x speed laufen lassen können mit einem button neben der
## minimap. für OP characters die alles killen auf dauer. aber der button ist einmalig auslösbar mit warnung. nicht mehr
## rückgängig zu machen wenn einmal aktiviert“; der Name ist eine „anspielung auf den turbo button alter x86 pcs“): Wie
## der Turbo-Knopf am Gehäuse alter PCs, nur ohne Zurück. Wer die Fähigkeit hat, lässt eine Runde ab einem Zeitpunkt
## seiner Wahl mit diesem Tempo laufen, bis sie endet, auch in den Überstunden. Zurück geht es nicht, die nächste Runde
## (ein neues Game) beginnt wieder normal. Schneller läuft nur das Spiel, also alles, was step rechnet (Uhr, Nachschub und Bosse,
## Gegner, Waffen, Tokens, Effekte, Trefferpause), nicht die Oberfläche (Fenster, Koffer-Show, Ansagen, Hud, Musik,
## Töne): _advance rechnet je Bild mehr Spielzeit. Engine.time_scale hätte jedes delta beschleunigt, auch Tweens,
## Timer und das Blinken im Hud. Gewertet wird weiter die Spielzeit (Erfolge, Bestleistung, Bestenliste, Bürozeit,
## Token-Cache je Minute): Alles bleibt vergleichbar, es wird nur schwerer. Online nie (dort rechnet der Server, das
## Abbild hat den Knopf nicht), im Zuschaumodus und für Bots auch nicht. Bis zum ersten Feierabend der Firma steht der
## Knopf in denselben Runden grau da („lass turbo ausgegraut neben der minimap solange nicht freigeschaltet“): Ein Druck
## hält nichts an und zeigt nur, wie man ihn freischaltet (turbo_locked, Hud.show_turbo_hint).
const TURBO_PACE := 1.5
## Tempo des Spiels: 1, mit Turbo TURBO_PACE (wirkt nur in _advance; step selbst kennt kein Tempo)
var pace := 1.0
## Darf diese Runde den Turbo? main.gd setzt es für echte Runden an einem Gerät (auch im Koop an einem Gerät und im
## Tagesauftrag), wenn er frei ist (Unlocks.turbo_open), nicht im Zuschaumodus und nie online.
var turbo_ready := false
## Steht der Knopf in dieser Runde auch ohne den Turbo da (dann grau)? main.gd setzt es für dieselben Runden wie
## turbo_ready, nur ohne zu fragen, ob er frei ist.
var turbo_offered := false
## Seit wann (Spielsekunden) der Turbo läuft, sonst −1 (Rundenstatistik „tempo“)
var turbo_from := -1.0
## Die Warnung kam aus dem Pausenmenü (dorthin geht es zurück), sonst vom Knopf neben der Minimap oder der Taste
var turbo_from_pause := false
## Spielzeit, die _advance mit Turbo noch schuldet (weniger als ein Schritt, ins nächste Bild mitgenommen)
var step_debt := 0.0
## Ansage zum Turbo schon gemacht (aus dem Pausenmenü erst beim Weiterspielen)
var turbo_told := false


## Ein Bild der laufenden Runde: so viel Spielzeit wie vergangen, höchstens MAX_STEP (stockt das Gerät länger, läuft das
## Spiel langsamer statt zu springen), mit Turbo pace mal so viel. Kein Schritt wird länger als MAX_STEP (so
## rechnen auch Koop-Server und Tests; größere ließen schnelle Geschosse durch Gegner fliegen). Passt die Zeit eines
## Bilds nicht in einen Schritt (mit 1,5 erst unter 45 Bildern je Sekunde), rechnet es einen vollen und nimmt den Rest
## ins nächste Bild mit (step_debt); erst wenn sich mehr als ein Schritt angesammelt hat, kommt ein zweiter. So bleiben
## es um 45 Schritte je Sekunde, so viele, wie 1,5-faches Tempo braucht, statt zwei je Bild, gerade auf Geräten, die
## ohnehin knapp sind; mehr als zwei sind es nie. Ohne Turbo genau ein Schritt wie früher. Öffnet ein Schritt ein
## Fenster, endet die Runde oder setzt er eine Trefferpause, kommt in diesem Bild keiner mehr und der Rest verfällt.
func _advance(delta: float) -> void:
	step_debt += minf(delta, MAX_STEP) * pace
	for k in 2:
		if step_debt <= MAX_STEP + 0.0001 and k > 0:
			return
		var span := MAX_STEP if step_debt > MAX_STEP + 0.0001 else step_debt
		step_debt -= span
		step(span)
		if state != State.RUNNING or hitstop > 0.0:
			step_debt = 0.0
			return


## Misst die Runde gerade für Rundenstatistik und Spielermodell (measuring)? Ab dem Turbo nicht mehr: Reaktionen eines
## Menschen in Spielsekunden gemessen wären von da an um TURBO_PACE verzerrt. Was bis dahin gemessen war, bleibt im
## Ergebnis (summary), die Rundenstatistik nennt den Zeitpunkt (RunLog „tempo“).
func recording() -> bool:
	return measuring and turbo_from < 0.0


## Läuft der Turbo?
func turbo_active() -> bool:
	return turbo_from >= 0.0


## Steht der Knopf in dieser Runde, gesperrt oder nicht? Nur an einem Gerät mit Bildschirm: nie online (Abbild), beim
## Zuschauen (Autopilot) oder ohne Bildschirm (Bots, Koop-Server).
func turbo_shown() -> bool:
	return (turbo_ready or turbo_offered) and not replica and autopilot == null and with_hud


## Steht der Knopf grau da (Turbo noch nicht frei)?
func turbo_locked() -> bool:
	return turbo_shown() and not turbo_ready


## Lässt sich der Turbo jetzt noch starten? In einer Runde, die es darf, solange sie läuft oder angehalten ist, einmal.
func turbo_possible() -> bool:
	return turbo_ready and turbo_from < 0.0 and turbo_shown() and (state == State.RUNNING or state == State.PAUSED)


## Knopf neben der Minimap, Taste oder Pausenmenü (dann steht die Runde schon, turbo_from_pause): Die Runde hält an, das
## Hud zeigt die Warnung. Gestartet wird erst dort (answer_turbo). Gesperrt hält nichts an: Das Hud sagt nur, wie man ihn
## freischaltet (neben der Minimap oder im Pausenmenü).
func ask_turbo() -> void:
	if hud == null:
		return
	if turbo_locked() and (state == State.RUNNING or state == State.PAUSED):
		hud.show_turbo_hint()
		return
	if not turbo_possible():
		return
	turbo_from_pause = state == State.PAUSED
	state = State.PAUSED
	hud.show_turbo()


## Antwort aus der Warnung: Mit yes läuft ab jetzt der Turbo. Danach zurück, woher sie kam: ins Spiel oder ins
## Pausenmenü.
func answer_turbo(yes: bool) -> void:
	if yes:
		start_turbo()
	if hud == null or state != State.PAUSED:
		return
	if turbo_from_pause:
		# Zurück ins Pausenmenü, nach Abbrechen mit dem Fokus auf „Turbo“
		hud.show_pause(not yes)
	else:
		state = State.RUNNING
		hud.hide_panels()


## Ab jetzt TURBO_PACE, bis die Runde endet; unumkehrbar, einmal je Runde. Liefert, ob es galt.
func start_turbo() -> bool:
	if not turbo_ready or turbo_from >= 0.0 or replica or state == State.OVER:
		return false
	pace = TURBO_PACE
	turbo_from = time
	Sfx.play("levelup", 1.5)
	# Aus dem Pausenmenü kommen Ansage und Goldblitz erst beim Weiterspielen (toggle_pause), hinter der Tafel liefen sie ab
	if state != State.PAUSED or not turbo_from_pause:
		_tell_turbo()
	return true


## Ansage und Goldblitz zum Turbo, einmal.
func _tell_turbo() -> void:
	turbo_told = true
	flash(Color(1.0, 0.85, 0.35, 0.3))
	announce(Lang.t("Turbo an: %s Tempo!") % Fmt.factor(TURBO_PACE))


# ---------------------------------------------------------------------------
# Online: Aufstiege ohne Anhalten (Koop-Server)

## Online (Koop-Server): Aufstiege halten die Runde nicht an. Jede Figur bekommt jede neue Stufe in ihre eigene
## Warteschlange (owed) und wählt für sich, während die Runde weiterläuft. Solange ihr Angebot offen ist und solange ihr
## Spieler im Menü ist (away), steuert sie ein Autopilot (stand_ins); nach choice_time Spielsekunden wählt er auch.
## Schonzeit: In den ersten CHOOSING_GUARD Sekunden eines Angebots nimmt die Figur nur CHOOSING_DAMAGE des Schadens
## (Lesen und Klicken dauert meist 2 bis 5 Sekunden, der Autopilot spielt nicht so umsichtig wie ein Mensch, und
## früher war Wählen gefahrlos, weil alles stand); danach voll, damit niemand das Fenster als Schutzraum offen hält.
## Im Menü gibt es keinen Schutz, das ließe sich jederzeit öffnen. An einem Gerät bleibt es beim Anhalten
## (State.LEVEL_UP), dort teilen sich alle einen Bildschirm.
var nonstop := false
## So lange darf eine Figur über ihr Angebot nachdenken (Spielsekunden, der Server setzt KoopServer.CHOICE_TIME)
var choice_time := 25.0
const CHOOSING_GUARD := 8.0
const CHOOSING_DAMAGE := 0.5
## Je Figur: Stufen, für die sie noch wählt (die erste gehört zum offenen Angebot), das offene Angebot (leer: keins),
## seine Nummer und seit wann es offen ist (Spielzeit)
var owed: Array = []
var offers: Array = []
var offer_ids := PackedInt32Array()
var offer_since := PackedFloat32Array()
var offer_serial := 0
## Figuren, deren Spieler gerade im Menü ist, und die Autopiloten, die für Wählende und Abwesende laufen
var away := {}
var stand_ins := {}


## Wählt Figur k gerade (offenes Angebot)?
func choosing(k: int) -> bool:
	return k >= 0 and k < offers.size() and not offers[k].is_empty()


## Steuert gerade der Autopilot für den Menschen an Figur k (beim Wählen oder im Menü)?
func steered(k: int) -> bool:
	return away.has(k) or choosing(k)


## Gilt für Figur k gerade die Schonzeit beim Wählen?
func guarded(k: int) -> bool:
	return choosing(k) and time - offer_since[k] < CHOOSING_GUARD


## Der Spieler von Figur k hat das Menü offen (oder wieder zu).
func set_away(k: int, on: bool) -> void:
	if on and k >= 0 and k < players.size():
		away[k] = true
	else:
		away.erase(k)


func _stand_in(k: int) -> AutoPilot:
	if not stand_ins.has(k):
		stand_ins[k] = AutoPilot.new(self, k)
	return stand_ins[k]


## Je Schritt: neue Stufen an alle verteilen, dann je Figur ihr Angebot. Wer gegangen ist (Autopilot in bots), wählt
## gleich; Menschen haben choice_time, dann wählt der Autopilot für sie.
func _run_offers() -> void:
	while pending_levels > 0:
		var reached := level - pending_levels + 1
		for k in players.size():
			owed[k].append(reached)
		pending_levels -= 1
		Sfx.play("levelup")
	for k in players.size():
		if choosing(k):
			var bot := _bot(k)
			if bot != null:
				_take(k, bot.choose(offers[k]), true)
			elif time - offer_since[k] >= choice_time:
				_take(k, _stand_in(k).choose(offers[k]), true)
		if not choosing(k) and not owed[k].is_empty():
			_offer_to(k)


## Öffnet Figur k ihr nächstes Angebot. Autopiloten wählen gleich (und würfeln neu wie in _offer), nur Extras nimmt
## das Spiel ohne Fenster; sonst geht es mit level_offered an den Spieler.
func _offer_to(k: int) -> void:
	var who := players[k]
	while not owed[k].is_empty() and not choosing(k):
		var offer := who.inventory.choices(_choice_count(who))
		var bot := _bot(k)
		if bot != null and who.rerolls > 0 and bot.wants_reroll(offer):
			who.rerolls -= 1
			offer = who.inventory.choices(_choice_count(who))
		offers[k] = offer
		offer_serial += 1
		offer_ids[k] = offer_serial
		offer_since[k] = time
		# Autopiloten und reine Extras: Der Spieler sieht davon kein Fenster, also auch keins, das zugeht
		if bot != null:
			_take(k, bot.choose(offer), true, false)
		elif _only_extras(offer):
			var pick := _pick_extra(who, offer)
			# Ohne eigene Wahl: zählt nicht gegen den Erfolg „Diät“
			if offer[pick]["id"] == "pizza":
				counters["pizzas_auto"] += 1
			effects.text(who.position.x - 30.0, who.position.y - 30.0, str(offer[pick]["name"]), Color("#ffd35a"))
			_take(k, pick, true, false)
		else:
			_choice_shown(k)
			level_offered.emit(who, offer, who.rerolls)


## Figur k nimmt Karte index aus ihrem offenen Angebot; auto: der Autopilot hat gewählt, shown: der Spieler hatte das
## Angebot bekommen (level_offered), dann meldet offer_closed, dass es erledigt ist. Hat ein Koffer inzwischen
## ausgebaut, was angeboten war (Inventory.refresh), bleibt die Stufe offen und es kommt ein neues Angebot.
func _take(k: int, index: int, auto: bool, shown: bool = true) -> void:
	var offer: Array = offers[k]
	var option: Dictionary = offer[clampi(index, 0, offer.size() - 1)]
	var who := players[k]
	offers[k] = []
	if not who.inventory.refresh(option):
		if shown:
			offer_closed.emit(who, offer_ids[k], {}, auto)
		return
	owed[k].pop_front()
	if k < behaviors.size() and not auto:
		behaviors[k].choice_made()
	who.inventory.apply(option)
	Sfx.play("select")
	if shown:
		offer_closed.emit(who, offer_ids[k], option, auto)


## Online: Der Spieler von Figur k nimmt Karte index aus seinem Angebot mit der Nummer id. Wahlen zu überholten
## Angeboten (Zeit um, neu gewürfelt) zählen nicht. true, wenn die Wahl galt; das nächste Angebot kommt im nächsten
## Schritt.
func choose_for(k: int, index: int, id: int) -> bool:
	if not choosing(k) or offer_ids[k] != id or index < 0 or index >= offers[k].size():
		return false
	_take(k, index, false)
	return true


## Online: neu würfeln für das offene Angebot mit der Nummer id; das neue Angebot bekommt eine neue Nummer, die Zeit
## läuft weiter.
func reroll_for(k: int, id: int) -> bool:
	if not choosing(k) or offer_ids[k] != id or players[k].rerolls <= 0:
		return false
	var who := players[k]
	who.rerolls -= 1
	offers[k] = who.inventory.choices(_choice_count(who))
	offer_serial += 1
	offer_ids[k] = offer_serial
	Sfx.play("select", 0.8)
	level_offered.emit(who, offers[k], who.rerolls)
	return true


## Stufe des offenen Angebots von Figur k (für die Anzeige), 0 ohne.
func offer_level(k: int) -> int:
	return int(owed[k][0]) if choosing(k) and not owed[k].is_empty() else 0


## Sekunden, bis der Autopilot für Figur k wählt.
func offer_left(k: int) -> float:
	return maxf(0.0, choice_time - (time - offer_since[k])) if choosing(k) else 0.0


func _finish(won_run: bool) -> void:
	# In Überstunden endet die Runde anders (gewertet wird die Zeit nach 17 Uhr); dorthin kommt sie nur, wenn alle am
	# Boden liegen
	if overtime_from >= 0.0:
		_finish_overtime("tod")
		return
	state = State.OVER
	won = won_run
	closed_month = Leaderboard.this_month()
	settle_gpu()
	# Feierabend: auf Ebene 1 um 17 Uhr, mit Pflichttermin eine feste Feierabendrunde nach seinem Fall (danach beginnen
	# Überstunden; dass die Runde länger lief, solange noch Beute flog, ändert den Rang nicht)
	if won_run:
		won_at = duty_down_at + DUTY_LAP if duty and duty_down_at >= 0.0 else RUN_LENGTH
	# Kisten, Flächen, Investitionsstopp und Licht der Endbosse ragen sonst ins Endbild und in die Überstunden
	bosses.clear()
	for map_rule in map_rules:
		map_rule.clear()
	if won:
		_clear_floor()
	var result := summary()
	if autopilot == null and with_hud:
		# Bestleistung nur allein an einem Gerät (books_records); das Ende zeigt die alten Werte dazu
		if books_records(result):
			result["best_before"] = Records.load_best(map["id"])
			result["records"] = Records.submit(result)
		Sfx.stop_music(true)
		Sfx.play("win" if won else "lose")
		# Gleich verbuchen (Token-Cache, Erfolge), damit nichts verloren geht, wer während des Nachwirkens schließt
		hud.end_panel.commit(result)
		# Erst kurz nachwirken lassen (Feierabend: Goldblitz und Ansage), dann das Fenster
		end_result = result
		end_delay = 1.4 if won else 0.9
		if won:
			flash(Color(1.0, 0.85, 0.35, 0.5))
			hud.announce(Lang.t("Feierabend!"), true)
			shake = maxf(shake, 0.3)
		else:
			flash(Color(0.9, 0.12, 0.12, 0.45))
	ended.emit(result)


## Feierabend: Die Finance Bros gehen nach Hause (ohne Beute), Würfe, Bahnen und Meetings sind weg.
func _clear_floor() -> void:
	for i in enemies.high:
		if enemies.state[i] == Enemies.ALIVE and not (enemies.flags[i] & EnemyTypes.F_PROP):
			effects.poof(enemies.px[i], enemies.py[i])
			enemies.remove(i)
	projectiles.clear()
	hazards.clear()


## Ab Ebene 2: Der Pflichttermin ist gefallen, die Feierabendrunde beginnt. Die Horde geht nach Hause, Bosse, Flächen und
## Kartenregeln sind erledigt (die Regeln ruhen, rules_live), und Koffer und Token-Cache von überall, Tokens im Bild und
## rund um die Stelle seines Falls fliegen zur Figur; den Koffer öffnet sie wie sonst (ChestShow). Nach DUTY_LAP ist
## Feierabend (_day_end, solange noch etwas fliegt, bis DUTY_LAP_MAX; gewertet wird immer DUTY_LAP, won_at); der Spawner
## bringt bis dahin nichts mehr.
func _begin_lap() -> void:
	duty_lap = true
	var spot := bosses.duty_fell_at
	_clear_floor()
	bosses.clear()
	for map_rule in map_rules:
		map_rule.clear()
	pickups.vacuum_all(spot)
	announce(Lang.t("Pflichttermin erledigt! Gleich Feierabend."), true)
	flash(Color(1.0, 0.85, 0.35, 0.4))
	Sfx.play("levelup")


## Wann Feierabend war: Ebene 1 um 17 Uhr, mit Pflichttermin DUTY_LAP nach seinem Fall (won_at; sonst 17 Uhr). Ab dann
## zählen die Überstunden (overtime_from).
func closing_time() -> float:
	return won_at if duty and won_at >= 0.0 else RUN_LENGTH


## Zählt diese Runde für die Bestleistung in Records (Game._finish, die längsten Überstunden EndPanel.commit_overtime)?
## Nur allein an einem Gerät: Koop-Runden und online (auch allein in einem Raum) zählen nur als Runde und Feierabend
## (Records.tally), der Tagesauftrag hat sein eigenes Bestes (Daily), mit Testtasten zählt gar nichts.
static func books_records(result_: Dictionary) -> bool:
	var day: Dictionary = result_.get("daily", {})
	return int(result_.get("players", 1)) == 1 and not bool(result_.get("coop", false)) \
		and not bool(result_.get("online", false)) and day.is_empty() and not bool(result_.get("cheated", false))


## Ergebnis der Runde; Waffen, Figur und Gegenstände der ersten Figur stehen auch oben, wie vor dem
## Koop, alle Figuren unter „team“.
func summary() -> Dictionary:
	var team: Array = []
	for figure in players:
		var weapons: Array = []
		for weapon in figure.inventory.weapons:
			weapons.append({"name": weapon.display_name(), "icon": weapon.icon_name(), "level": weapon.level,
				"evolved": weapon.evolved, "fusion": weapon is Fusion, "damage": weapon.total_damage()})
		weapons.sort_custom(func(a, b): return a["damage"] > b["damage"])
		# Für die Erfolge: was ausgebaut, entwickelt, verschmolzen ist, Sets, Plätze, Wiederaufstehen
		var complete: Array = []
		var evolutions: Array = []
		for weapon in figure.inventory.all_weapons():
			if weapon.complete():
				complete.append(weapon.id)
			if weapon.evolved:
				evolutions.append(Items.WEAPONS[weapon.id]["evolution"])
		var fusions: Array = figure.inventory.weapons.filter(func(w: Weapon) -> bool: return w is Fusion).map(func(w: Weapon) -> String: return w.id)
		team.append({"hero": figure.hero["id"], "hero_name": figure.label(), "weapons": weapons,
			"start_weapon": start_weapon(figure.index), "passives": figure.inventory.passives.duplicate(), "complete": complete,
			"evolutions": evolutions,
			"fusions": fusions, "sets": figure.inventory.complete_sets(),
			"slots_full": figure.inventory.weapons.size() >= Items.WEAPON_SLOTS and figure.inventory.passives.size() >= Items.PASSIVE_SLOTS,
			"revived": figure.revived, "skill_revive": figure.revived > int(figure.hero.get("revivals", 0)),
			"last_hit": figure.last_hit, "lowest": figure.lowest,
			"trained": not figure.skills.is_empty(), "skills_total": _skills_total(figure),
			# Erst am Ende: Die Zusammenfassung entsteht während der Runde jede Sekunde (Erfolge), das wäre zu teuer
			"behavior": behaviors[figure.index].metrics() if state == State.OVER and figure.index < behaviors.size() else {},
			"phases": behaviors[figure.index].phases() if state == State.OVER and measuring and figure.index < behaviors.size() else [],
			"reactions": _reactions(figure.index) if state == State.OVER and measuring and figure.index < reactions.size() else {}})
	var first: Dictionary = team[0]
	# Zeit: die Uhr jetzt; nach einem Feierabend mit Pflichttermin die Uhr des Feierabends (won_at, für Bestleistung und
	# Bestenliste, auch wenn die Feierabendrunde für fliegende Beute länger lief)
	var clock := won_at if won and duty and won_at >= 0.0 and overtime_from < 0.0 else time
	return _with_modes({"won": won, "time": clock, "level": level, "kills": kills, "tokens": tokens, "weapons": first["weapons"],
		"passives": first["passives"], "hero": first["hero"], "hero_name": first["hero_name"], "map": map["id"],
		"map_name": map["name"], "run_id": run_id, "team": team, "coop": players.size() > 1, "cache": earned_cache(),
		"cache_parts": cache_parts(),
		"counters": counters.duplicate(), "downed": downed.duplicate(), "downed_at": downed_at.duplicate(),
		"players": players.size(), "cheated": cheated, "effort": effort["id"], "trail": _trail(), "first_evolution": first_evolution, "input": _input_kind(),
		"turbo_from": turbo_from, "pace": pace, "modifiers": modifiers.duplicate(),
		"interns": {"dabei": interns_brought.duplicate(), "gefunden": intern_found, "zeit": int(intern_found_at)},
		"merge": _merge_summary(), "rack": rack.summary() if rack != null else {}})


## Der Merge-Request dieser Runde für die Zusammenfassung (Bots, Tests): ob er eingesammelt wurde, wann (Sekunden, −1 nie) und von
## welcher Figur, welche Fusion er als erste bewirkte (Kennung, "" bis dahin) und wann, und wie viele noch auf ein Paar warten.
func _merge_summary() -> Dictionary:
	if merge_fund == null:
		return {}
	return {"genommen": merge_fund.taken_at >= 0.0, "zeit": int(merge_fund.taken_at), "figur": merge_fund.taken_by,
		"fusion": merge_fund.fused_id, "fusion_zeit": int(merge_fund.fused_at), "stehen": merge_stored()}


## Wie viele Figuren haben einen Merge-Request gemerkt, der auf ein Paar wartet?
func merge_stored() -> int:
	var count := 0
	for figure in players:
		count += figure.merges
	return count


## Woran Figur k scheiterte, wie sie auswich und sammelte (ReactionLog), für die Zusammenfassung am Ende. Mit Turbo
## endete das Messen bei seinem Start (recording): Ein Sturz danach ist nicht gemessen, „tod“ fällt dann weg (sonst stünde
## dort im Koop ein früherer Sturz).
func _reactions(k: int) -> Dictionary:
	var out := reactions[k].metrics(pickups)
	if turbo_from >= 0.0:
		out.erase("tod")
	return out


## Verlauf je Minute fortschreiben: wenigstes Leben der ersten Figur in der laufenden Minute, zu jeder vollen Minute
## ein Eintrag mit Stufe und diesem Leben. Je Schritt (step); im Browser beim Online-Koop nach jedem Bild aus Uhr, Stufe
## und Leben des Spielstands (KoopClient.frame), damit ein Verbindungsabbruch in den Überstunden ihren Verlauf hat
## (overtime_cut_off).
func track_trail() -> void:
	trail_low = minf(trail_low, maxf(0.0, player.hp) / maxf(1.0, player.max_hp))
	if int(time / 60.0) > trail.size():
		trail.append([level, roundi(trail_low * 100.0)])
		trail_low = 1.0
		kill_marks.append(kills)


## Verlauf je Minute samt der angefangenen letzten Minute.
func _trail() -> Array:
	var out := trail.duplicate(true)
	if time > 60.0 * out.size() + 1.0:
		out.append([level, roundi(trail_low * 100.0)])
	return out


## Stufen der Fähigkeiten (für die Rundenstatistik wie vor 0.17, gekaufte Waffen zählen hier nicht mit; ob überhaupt
## etwas Gekauftes dabei war, sagt „trained“).
static func _skills_total(figure: Player) -> int:
	var total := 0
	for skill in Skills.LIST:
		total += int(figure.skills.get(skill["id"], 0))
	return total


## Womit gespielt wurde, für die Rundenstatistik: Daumenstick, Gamepad oder Tastatur.
func _input_kind() -> String:
	if hud != null and hud.touched:
		return "touch"
	return "gamepad" if InputPrompts.pad else "tastatur"


# ---------------------------------------------------------------------------
# Überstunden und Tagesauftrag

## Überstunden (Endlos nach Feierabend): Am Ende einer gewonnenen Runde bietet das Fenster an, weiterzumachen
## (online erst, wenn alle wollen, KoopServer). Die Uhr läuft über 17 Uhr hinaus, die Finance Bros werden gleichmäßig
## immer stärker (Spawner, erst nach 900 s), zu jeder vollen Bürostunde kommt ein Boss wieder. Gewertet wird, wie
## lange man durchhält (Liste „Überstunden“ je Karte). Mit Pflichttermin (ab Ebene 2) beginnen sie am Feierabend nach
## dem Endboss (closing_time) und zählen von dort; der Zuschlag auf die Stärke wächst schon seit 17 Uhr weiter. Der
## Feierabend ist da schon verbucht (Token-Cache, Erfolge, Bestleistung, Bestenliste mit den Werten von 17 Uhr). Am Ende bringen die Überstunden Token-Cache zum halben Satz,
## und was seit 17 Uhr geschah, zählt zur Statistik über alle Runden (Erledigte, Bosse, Koffer, Tokens, Bürozeit und
## die übrigen Zähler, nicht noch einmal Runde und Feierabend; Achievements.record_overtime), samt der Erfolge, die an
## diesen Summen oder am Konto hängen, und was diese freischalten (Vibes; Entscheidung von chrizz). Erfolge und
## Freischaltungen der Runde (Bosse, Entwicklungen, Sets, Stufe und Erledigte in einer Runde, die Listen, Beschaffung)
## und die Bestleistung bleiben beim Stand von 17 Uhr, damit sich nichts erfarmen lässt; das sagen Tooltip, Ansage und
## das Fenster am Ende. Im Tagesauftrag zählt davon nichts, nur die Zeit fürs Beste des Tages; mit Testtasten gar
## nichts. Die längsten Überstunden je Karte (Records) gibt es wie jede Bestleistung nur allein an einem Gerät
## (books_records), nicht im Koop und nicht online.
## Token-Cache je Überstunden-Minute: der halbe Satz der Arbeitszeit (cache_parts: 10 je Minute)
const OVERTIME_MINUTE := 5.0
## Offshore-Konto: Zins je volle Spielminute (Zinseszins) und höchstens so viel je Runde (Tag und Überstunden zusammen,
## vor Skonto und Effort); Befund und Rechnung in docs/balancing.md
const OFFSHORE_RATE := 0.015
const OFFSHORE_CAP := 150.0
## Eingesammelter Token-Cache zählt in Überstunden zur Hälfte
const OVERTIME_SHARE := 0.5

## Seit wann Überstunden laufen (Feierabend in Spielsekunden, Ebene 1 immer 17 Uhr), sonst −1
var overtime_from := -1.0
## Wie die Überstunden endeten, für die Rundenstatistik (RunLog.overtime_fields): „tod“ (alle am Boden), „feierabend“
## (aus der Pause; online macht jeder für sich Feierabend, das setzt KoopServer._clock_out ins Ergebnis) oder „abbruch“
## (online die Verbindung weg, overtime_cut_off); leer, solange sie laufen
var overtime_end := ""
## Stand um 17 Uhr: Zeit, Stufe, Erledigte, Tokens, Token-Cache, verbuchter Cache samt Teilen, Länge des Verlaufs,
## Zähler und erledigte Bosse (für die Statistik der Überstunden); online schickt der Koop-Server ihn mit
var closing := {}
## Monat (JJJJMM, UTC) am Ende des Arbeitstags (_finish): Mit Überstunden steht er in closing „month“, damit der Feierabend in
## der Monatsliste desselben Monats bleibt (Leaderboard.entry_for)
var closed_month := ""
## Längste Überstunden bisher auf dieser Karte (allein, mit Bildschirm): wer sie überholt, hört es gleich (Spawner)
var overtime_best := 0.0
## Tagesauftrag (Daily.for_day), sonst leer
var daily := {}
## Die Grafikkarte ist noch nicht beschafft (main.gd setzt es zu Beginn einer Runde am eigenen Gerät): Dann lässt der CEO
## in Leather Jacket beim Sieg den Backofen fallen statt des Koffers (oven_due), und gpu_found meldet den Fund einmal
var gpu_pending := false
## Der Backofen ist gefallen (danach gilt der Fund spätestens am Ende der Runde, settle_gpu)
var gpu_dropped := false
## Das Offshore-Konto ist noch nicht gefunden (main.gd setzt es zu Beginn einer Runde am eigenen Gerät): Dann lässt der
## Yacht-Investor beim Sieg den Schließfach-Koffer fallen (vault_due); der Koffer ist gefallen (settle_offshore)
var offshore_pending := false
var offshore_dropped := false
## Das Offshore-Konto steht im Pool der Gegenstände (main.gd: gefunden, echte Runde mit beschafften Waffen; nie im
## Tagesauftrag, in Tests, bei Bots oder online), und seit wann die erste Figur es hat (Spielsekunden, −1: niemand)
var offshore_open := false
var offshore_from := -1.0


## Laufen gerade Überstunden (auch im Browser beim Online-Koop, sobald der Server sie begonnen hat)?
func in_overtime() -> bool:
	return overtime_from >= 0.0


## Sekunden Überstunden (seit dem Feierabend, Ebene 1 seit 17 Uhr), 0 ohne.
func overtime_seconds() -> float:
	return maxf(0.0, time - overtime_from) if overtime_from >= 0.0 else 0.0


## Lassen sich nach diesem Ende Überstunden machen? Nach einem Feierabend, einmal je Runde, nur für Menschen: mit
## Bildschirm ohne Autopilot (also nicht im Zuschaumodus) oder auf dem Koop-Server.
func overtime_offered() -> bool:
	return state == State.OVER and won and overtime_from < 0.0 and autopilot == null and (with_hud or recorder != null)


## Überstunden beginnen (Knopf im Fenster am Ende; auf dem Koop-Server, wenn alle wollen): Die Runde läuft weiter,
## die Uhr über 17 Uhr hinaus. Im Browser beim Online-Koop schickt das nur den Wunsch an den Server.
func start_overtime() -> void:
	if replica:
		if net != null:
			net.send_overtime(true)
		return
	if state != State.OVER or not won or overtime_from >= 0.0:
		return
	closing = {"time": closing_time(), "level": level, "kills": kills, "tokens": tokens, "token_cache": token_cache,
		"cache": earned_cache(), "cache_parts": cache_parts(), "trail": trail.size(), "counters": counters.duplicate(),
		"downed": downed.duplicate(), "month": closed_month if closed_month != "" else Leaderboard.this_month()}
	overtime_from = closing_time()
	time = maxf(time, overtime_from)
	state = State.RUNNING
	end_delay = 0.0
	if with_hud and players.size() == 1 and daily.is_empty() and autopilot == null and not cheated:
		overtime_best = float(Records.load_best(map["id"])["overtime"])
	spawner.start_overtime()
	if hud != null:
		hud.hide_panels()
		Sfx.start_music()
	# Singularität: Endlosmodus „Nach der Singularität“ (Maps „endless“, Spawner.ENDLESS)
	if map.get("endless", false):
		announce(Lang.t("Nach der Singularität: Jede Stunde kehrt ein Endboss zurück."), true)
	else:
		announce(Lang.t("Überstunden! Die Uhr läuft weiter."), true)
	# Gleich danach, was jetzt noch zählt (im Tagesauftrag nur die Zeit, da gibt es weder Erfolge noch Statistik; mit
	# Testtasten zählt nichts)
	if daily.is_empty() and not cheated:
		announce(Lang.t("Erfolge und Freischaltungen der Runde: Stand 17 Uhr · Statistik zählt weiter"))
	flash(Color(0.35, 0.55, 1.0, 0.35))


## Im Browser beim Online-Koop: Der Server hat die Überstunden für alle begonnen; closing ist sein Stand am Feierabend
## (damit lässt sich verbuchen, falls die Verbindung mitten in den Überstunden abreißt, overtime_cut_off).
func overtime_started_online(closing_: Dictionary = {}) -> void:
	if not replica or overtime_from >= 0.0:
		return
	overtime_from = float(closing_.get("time", RUN_LENGTH))
	closing = closing_
	state = State.RUNNING
	if hud != null:
		hud.hide_panels()
		Sfx.start_music()


## Im Browser beim Online-Koop: nach dem Feierabend doch keine Überstunden (Nochmal, Zum Titel); der Server beendet
## die Runde dann für alle.
func decline_overtime() -> void:
	if replica and net != null and state == State.OVER and overtime_from < 0.0:
		net.send_overtime(false)


## Aus der Pause („Feierabend machen“): Überstunden beenden, die Zeit bis jetzt zählt. Online macht jeder für sich
## Feierabend: Der Server schickt das Ergebnis bis jetzt (ende), die Figur übernimmt der Autopilot (KoopServer).
func end_overtime() -> void:
	if replica:
		if overtime_from >= 0.0 and state == State.RUNNING and net != null:
			net.send_clock_out()
			if hud != null:
				hud.hide_panels()
		return
	if overtime_from >= 0.0 and (state == State.RUNNING or state == State.PAUSED):
		if hud != null:
			hud.hide_panels()
		_finish_overtime("feierabend")


## Ende der Überstunden: alle am Boden (how „tod“) oder Feierabend aus der Pause („feierabend“). Verbucht wird nur noch,
## was die Überstunden bringen (EndPanel.commit_overtime); der Feierabend um 17 Uhr steht schon.
func _finish_overtime(how: String) -> void:
	if state == State.OVER:
		return
	state = State.OVER
	overtime_end = how
	settle_gpu()
	var result := summary()
	if autopilot == null and with_hud:
		Sfx.stop_music(true)
		Sfx.play("win")
		hud.end_panel.commit_overtime(result)
		end_result = result
		end_delay = 1.2
		flash(Color(0.35, 0.55, 1.0, 0.45))
		hud.announce(Lang.t("Endlich Feierabend!"), true)
	ended.emit(result)


## Im Browser beim Online-Koop: Die Verbindung ist mitten in den Überstunden abgerissen. Ergebnis bis zum letzten
## Spielstand (wie beim Feierabend), damit der Token-Cache der Überstunden nicht verloren geht; das Fenster am Ende
## verbucht es. Liefert das Ergebnis, leer, wenn es nichts zu verbuchen gibt.
func overtime_cut_off() -> Dictionary:
	if not replica or overtime_from < 0.0 or state == State.OVER or closing.is_empty():
		return {}
	state = State.OVER
	overtime_end = "abbruch"
	var result := summary()
	result["online"] = true
	result["me"] = me
	result["input"] = _input_kind()
	if hud != null:
		Sfx.stop_music(true)
		hud.show_end(result)
	return result


## Token-Cache der Überstunden: je volle Minute nach 17 Uhr der halbe Satz der Arbeitszeit, Eingesammeltes seit
## 17 Uhr zur Hälfte, mal Skonto und Effort (wie earned_cache mit Feierabend); höchstens die Hälfte dessen, was der
## Arbeitstag gebracht hat, damit sich langes Bleiben nicht als Grind lohnt.
func overtime_cache() -> int:
	var parts := overtime_parts()
	var earned := roundi((parts["collected"] + parts["minutes"] + parts["offshore"]) * (1.0 + parts["skonto"])
		* (1.0 + parts["modifier"]) * parts["effort"])
	return mini(earned, overtime_cap())


## Obergrenze für den Token-Cache der Überstunden: die Hälfte des Token-Caches bis 17 Uhr (OVERTIME_SHARE).
func overtime_cap() -> int:
	return roundi(float(closing.get("cache", 0)) * OVERTIME_SHARE)


func overtime_parts() -> Dictionary:
	var parts := cache_parts()
	var collected := maxf(0.0, token_cache - float(closing.get("token_cache", token_cache))) * OVERTIME_SHARE
	var minutes := OVERTIME_MINUTE * floorf(overtime_seconds() / 60.0)
	# Das Offshore-Konto verzinst auch die Überstunden, aber nur bis zur Obergrenze der ganzen Runde
	var left := OFFSHORE_CAP - float((closing.get("cache_parts", {}) as Dictionary).get("offshore", 0.0))
	return {"collected": collected, "minutes": minutes, "offshore": offshore_interest(collected + minutes, left),
		"skonto": parts["skonto"], "modifier": parts["modifier"], "effort": parts["effort"]}


## Kennung, unter der der Token-Cache der Überstunden gutgeschrieben wird (Profile, deploy/charakter.php zählen jede
## Kennung einmal; 16 Hexziffern wie run_id).
static func overtime_id(run: String) -> String:
	return (run + "/ueberstunden").md5_text().substr(0, 16)


## Was Überstunden und Tagesauftrag zur Zusammenfassung beitragen: overtime_offer (Knopf im Fenster am Ende), in
## Überstunden overtime (Sekunden seit dem Feierabend), closing (Stand am Feierabend) und overtime_cache, an ihrem Ende
## overtime_end (wie sie endeten); cache und cache_parts bleiben dann die am Feierabend verbuchten. Im Tagesauftrag
## daily. Mit Pflichttermin (ab Ebene 2) duty: wann er fiel (−1: nicht) und ob die Runde um Mitternacht vertagt wurde.
func _with_modes(result: Dictionary) -> Dictionary:
	result["overtime_offer"] = overtime_offered()
	if duty:
		result["duty"] = {"down": duty_down_at, "limit": duty_down_at < 0.0 and time >= RUN_LENGTH + DUTY_LIMIT}
	if overtime_from >= 0.0:
		result["overtime"] = overtime_seconds()
		if overtime_end != "":
			result["overtime_end"] = overtime_end
		result["closing"] = closing.duplicate(true)
		result["overtime_cache"] = overtime_cache()
		result["overtime_cap"] = overtime_cap()
		result["overtime_parts"] = overtime_parts()
		result["cache"] = int(closing.get("cache", result["cache"]))
		result["cache_parts"] = closing.get("cache_parts", result["cache_parts"])
	if not daily.is_empty():
		result["daily"] = daily.duplicate()
	return result


## Gilt im Tagesauftrag diese Besonderheit (Daily.RULES)?
func rule(id: String) -> bool:
	return str(daily.get("rule", "")) == id


## Prüft main Erfolge schon während der Runde? Nicht in Überstunden (Erfolge der Runde: Stand 17 Uhr, die Statistik
## bucht EndPanel.commit_overtime am Ende) und nicht im Tagesauftrag.
func live_achievements() -> bool:
	return overtime_from < 0.0 and daily.is_empty()


# ---------------------------------------------------------------------------
# Kartenregeln (MapRule): ohne Regeln und in der Feierabendrunde gleich der neutrale Wert

## Laufen die Kartenregeln? Nur mit Regeln (ab Ebene 2) und nicht in der Feierabendrunde nach dem Pflichttermin: Dort
## ist der Sieg sicher, nichts soll mehr treffen oder bremsen. In Überstunden laufen sie wieder.
func rules_live() -> bool:
	return not map_rules.is_empty() and not (duty_lap and overtime_from < 0.0) and not in_rack()


## Sind die Figuren gerade in Rack 42 (abseits der Welt: keine Kartenregeln, kein Falten im Metaverse, kein Nachschub
## draußen)?
func in_rack() -> bool:
	return rack != null and rack.inside


## Rack 42 betreten oder verlassen: Die Horde geht wie in der Feierabendrunde, Geschosse, Würfe und gelenkte Gegner auch
## (Bosse lassen die Tür nicht auf, Rack42._blocked).
func clear_for_rack() -> void:
	_clear_floor()
	bosses.clear()


## Rack 42 betreten (Rack42._enter), einmal beim Übergang (Codex volle Runde 16.12.2026): Die Rundenstatistik setzt aus wie
## online beim Wählen (BehaviorLog.skip: Lagen vor und nach dem Raum folgen nicht aufeinander; laufende Reaktionsmessungen
## schließt ReactionLog.step mit live = false, beim Eintritt entfernte Angriffe zählen nicht als ausgewichen), und die
## Kartenregeln nehmen, was sie am Bildschirm zeigen, zurück (HeatRule: der Hitzerand; der Hitzestand bleibt). Drinnen
## misst step nicht weiter.
func rack_switched() -> void:
	if recording() and overtime_from < 0.0:
		for k in mini(players.size(), behaviors.size()):
			behaviors[k].skip()
		for k in mini(players.size(), reactions.size()):
			reactions[k].step(self, players[k], 0.0, false)
	for map_rule in map_rules:
		map_rule.rack_switched()


## Metaverse (WrapRule, Torus): das Abbild von p nächst at für Lagen, die sich Waffen merken (Weapon.near_view, Tonerspur,
## Abwerben). Rack 42 liegt außerhalb der Torus-Periode: Drinnen faltet nichts (draußen Gemerktes bleibt draußen), und was im
## Raum liegt, faltet draußen nicht vor die Figuren (Codex volle Runde 16.12.2026); das erst, wenn der Raum schon betreten
## war: Im Torus laufen die Weltkoordinaten weiter und könnten die Gegend um den Raum auch ohne ihn erreichen. Ohne Torus p selbst.
func fold(p: Vector2, at: Vector2) -> Vector2:
	if wrap == null or in_rack() or (rack != null and rack.started_at >= 0.0 and Rack42.holds(p)):
		return p
	return WrapRule.near(p, at)


## Tempo einer Figur an dieser Stelle (alle Regeln zusammen).
func map_drag(p: Vector2) -> float:
	if not rules_live():
		return 1.0
	var factor := 1.0
	for map_rule in map_rules:
		factor *= map_rule.drag(p)
	return factor


## Takt einer Waffe (alle Regeln zusammen).
func map_pace(figure: Player, weapon: Weapon) -> float:
	if not rules_live():
		return 1.0
	var factor := 1.0
	for map_rule in map_rules:
		factor *= map_rule.weapon_pace(figure, weapon)
	return factor


## Für den Autopiloten: Meidet eine Regel diese Stelle?
func map_blocks(p: Vector2) -> bool:
	if not rules_live():
		return false
	for map_rule in map_rules:
		if map_rule.blocks(p):
			return true
	return false


## Für das Spielermodell: Gefahr an dieser Stelle in at Sekunden (alle Regeln zusammen).
func map_danger(p: Vector2, at: float) -> float:
	if not rules_live():
		return 0.0
	var total := 0.0
	for map_rule in map_rules:
		total += map_rule.danger(p, at)
	return total


## Für den Autopiloten: wohin raus aus dem, was eine Regel meidet (Vector2.ZERO, wenn nichts drängt), etwa aus dem
## Streifen, den gleich die Flut erreicht.
func map_escape(p: Vector2) -> Vector2:
	if not rules_live():
		return Vector2.ZERO
	for map_rule in map_rules:
		var out := map_rule.escape(p)
		if out != Vector2.ZERO:
			return out
	return Vector2.ZERO


## Die Kartenregel mit dieser Kennung (MapRule.SCRIPTS, etwa „latenz“), null ohne; nicht zu verwechseln mit der
## Besonderheit des Tagesauftrags (rule).
func map_rule_of(id: String) -> MapRule:
	for map_rule in map_rules:
		if map_rule.id == id:
			return map_rule
	return null


## Wo ein Gegner entsteht (Enemies.spawn, Spawner.spawn_point; jede Regel darf die Stelle verschieben).
func map_spawn(p: Vector2) -> Vector2:
	if in_rack():
		return p
	for map_rule in map_rules:
		p = map_rule.spawn_point(p)
	return p


func _draw_rules() -> void:
	for map_rule in map_rules:
		map_rule.draw_ground(rule_layer)
