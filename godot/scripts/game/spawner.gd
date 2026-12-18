class_name Spawner
extends RefCounted
## Wellen nach Spielminute wie in Vampire Survivors: welche Finance Bros kommen, wie viele
## mindestens auf dem Feld sind und wie oft nachkommen. Dazu feste Ereignisse (Schwärme, Kreise,
## Hedgefonds-Manager, Bosse) samt denen der Karte, Snackautomaten oder was die Karte sonst zum
## Kaputthauen hat, und Sprüche; Bosse im Bild reden regelmäßig.
##
## Ab Ebene 2 des Kartenbaums (Game.duty): Um 16 Uhr kommen statt des Endbosses die Altlasten (die Endbosse beider
## Eltern zusammen, je LEGACY_SHARE), um 17 Uhr der Endboss des Models als Pflichttermin (Ereignis „duty“). Dann läuft
## der Nachschub halb weiter (DUTY_SUPPLY), der Überstunden-Zuschlag (overtime_*) wächst ab 17 Uhr, und nach seinem Fall
## (Feierabendrunde) kommt nichts mehr. Die Ebenenfaktoren (Game.tier) wirken auf Leben, Schaden und Zahl der Gegner.
##
## Fast-Track-Trainees (seit 0.33, Wunsch von chrizz: „gegen schluss alles schwerer“) kommen zusätzlich zum Nachschub, nicht
## statt anderer Sorten: ab 13:16 eine eigene Mindestzahl, die bis 17 Uhr wächst (trainee_minimum). Mindestzahl und
## Obergrenze der anderen zählen ohne sie, die Wellen bleiben, wie sie waren.

const MAX_ALIVE := 300
## Je Minute: Sorten mit Gewicht, Mindestzahl (steigt innerhalb der Minute gleichmäßig zur nächsten),
## Abstand der Nachschübe in Sekunden, Nachschub
const WAVES := [
	{"types": [[EnemyTypes.JUNIOR, 1.0]], "min": 6, "every": 1.8, "batch": 1},
	{"types": [[EnemyTypes.JUNIOR, 3.0], [EnemyTypes.BRO, 2.0]], "min": 16, "every": 1.5, "batch": 2},
	{"types": [[EnemyTypes.BRO, 3.0], [EnemyTypes.JUNIOR, 1.0]], "min": 28, "every": 1.3, "batch": 3},
	{"types": [[EnemyTypes.BRO, 3.0], [EnemyTypes.BERATER, 1.0]], "min": 36, "every": 1.1, "batch": 3},
	{"types": [[EnemyTypes.BERATER, 2.0], [EnemyTypes.BRO, 2.0], [EnemyTypes.BANKER, 1.0]], "min": 46, "every": 1.0, "batch": 4},
	{"types": [[EnemyTypes.BRO, 2.0], [EnemyTypes.BANKER, 1.0], [EnemyTypes.KRYPTO, 1.0]], "min": 54, "every": 0.9, "batch": 4},
	{"types": [[EnemyTypes.BANKER, 2.0], [EnemyTypes.BERATER, 2.0]], "min": 65, "every": 0.9, "batch": 5},
	{"types": [[EnemyTypes.BERATER, 2.0], [EnemyTypes.BANKER, 2.0], [EnemyTypes.BRO, 2.0]], "min": 80, "every": 0.8, "batch": 5},
	{"types": [[EnemyTypes.BANKER, 2.0], [EnemyTypes.PE, 1.0]], "min": 105, "every": 0.8, "batch": 6},
	{"types": [[EnemyTypes.PE, 1.0], [EnemyTypes.BANKER, 2.0], [EnemyTypes.BERATER, 2.0]], "min": 115, "every": 0.7, "batch": 6},
	{"types": [[EnemyTypes.PE, 2.0], [EnemyTypes.BANKER, 2.0]], "min": 90, "every": 0.8, "batch": 5},
	{"types": [[EnemyTypes.PE, 2.0], [EnemyTypes.BERATER, 2.0], [EnemyTypes.BANKER, 1.0]], "min": 160, "every": 0.6, "batch": 8},
	{"types": [[EnemyTypes.PE, 3.0], [EnemyTypes.BANKER, 2.0]], "min": 185, "every": 0.55, "batch": 9},
	{"types": [[EnemyTypes.PE, 3.0], [EnemyTypes.BERATER, 2.0], [EnemyTypes.KRYPTO, 1.0]], "min": 210, "every": 0.5, "batch": 10},
	{"types": [[EnemyTypes.PE, 3.0], [EnemyTypes.BANKER, 3.0]], "min": 240, "every": 0.45, "batch": 12},
]
## Zeitpunkt in Sekunden, Art, Zahl, Ansage; „finale“ ist der Endboss des Models (Maps.LIST „finale“, Ansage aus
## Bosses.FINALES)
const EVENTS := [
	[90.0, "swarm", 20, "Krypto-Hype!"],
	[100.0, "elite", 1, ""],
	[180.0, "elite", 1, "Ein Hedgefonds-Manager!"],
	[240.0, "ring", 18, "Beraterkreis!"],
	[281.0, "twins", 1, "Die Synergie-Zwillinge! Trenn sie!"],
	[300.0, "elite", 1, ""],
	[330.0, "swarm", 30, "Krypto-Hype!"],
	[390.0, "elite", 1, ""],
	[420.0, "ring", 22, "Beraterkreis!"],
	[450.0, "eater", 1, "Der Heuschrecken-Partner frisst eure Tokens!"],
	[480.0, "elite", 2, "Hedgefonds im Doppelpack!"],
	[540.0, "swarm", 40, "Bull Run!"],
	[555.0, "elite", 1, ""],
	[600.0, "boss", 1, "Der CFO setzt den Rotstift an!"],
	[660.0, "elite", 1, ""],
	[690.0, "ring", 30, "Beraterkreis!"],
	[703.0, "parachute", 1, "Ein CEO mit goldenem Fallschirm!"],
	[720.0, "elite", 2, ""],
	[750.0, "swarm", 50, "Krypto-Hype!"],
	[788.0, "finale", 1, ""],
	[810.0, "ring", 36, "Private Equity umzingelt dich!"],
	[840.0, "elite", 2, "Gleich Feierabend!"],
	[870.0, "swarm", 60, "Letzter Hype!"],
]
const PROPS := 4
## Nach Rack 42: so viele Sekunden mindestens zwischen zwei Ereignissen, die drinnen warteten (Spawner._catch_up)
const CATCH_UP := 6.0
## Fast-Track-Trainees: ab dieser Spielsekunde (13:16, Minute 8) so viele mindestens auf dem Feld, bis 17 Uhr gleichmäßig
## von x auf y (mal crowd; im Pflichttermin halb so viele, in der Atempause nach einem Boss kein Auffüllen); je Nachschub
## höchstens TRAINEE_BATCH neue. Eigene Obergrenze: die der anderen plus TRAINEE_ROOM, nie näher als TRAINEE_SPARE an
## Enemies.CAP (Platz für Bosse, Kreise und Schwärme).
const TRAINEE_FROM := 480.0
const TRAINEE_MIN := Vector2(4.0, 45.0)
const TRAINEE_BATCH := 6
const TRAINEE_ROOM := 90
const TRAINEE_SPARE := 40
## Schübe um den Praktikanten (ring_burst, InternRing): so viel vom Nachschub dieser Minute kommt in den Sekunden zwischen
## zwei Schüben noch einmal dazu, mindestens und höchstens so viele Gegner je Schub. Ein Viertel obendrauf ist „ein paar mehr
## Gegner“ (Wunsch von chrizz, 29.11.2026): Auf mittel sind es in den ersten Spielminuten zwei bis vier je Schub, ab der
## vierten sechs bis sieben, um die Mitte des Tages acht bis dreizehn und gegen Ende die Obergrenze RING_MAX.
const RING_SHARE := 0.25
const RING_MIN := 2
const RING_MAX := 24
## Pflichttermin (ab Ebene 2): so viel Nachschub läuft weiter, solange der Endboss steht; Leben des Endbosses (mal
## boss_scale); Altlasten um 16 Uhr mit diesem Anteil am Leben, das sie auf dieser Karte hätten
const DUTY_SUPPLY := 0.5
const DUTY_HP := 1.0
const LEGACY_SHARE := 0.6
## Ebene 3: die Endbosse der Eltern (Ebene 2) als Zwischenbosse in je einer Phase (Maps.legacy_phase), mit diesem Anteil
const LEGACY_SHARE_3 := 0.12
## Erinnerungen der Singularität (Ebene 4, Maps „memories“: je Ebene der Topf der Endbosse): um 14 Uhr zwei der Ebene 1,
## um 15 Uhr einer der Ebene 2, um 16 Uhr einer der Ebene 3 (Ereignis „memory“ mit der Ebene als Zahl; um 16 Uhr statt der
## Altlasten über „finale“). Halbes Leben der Altlasten (MEMORY_SHARE je Ebene, mal boss_scale), alte Größe (nicht
## gekrönt), blass (Enemies.memory). Ebene 2 in der Phase der Altlasten auf Ebene 3 (Maps.LEGACY_PHASE, die Holding als
## Briefkastenfirma, Maps.LEGACY_BODY), Ebene 3 in der ersten Phase. Gewürfelt aus dem Rundenseed (_memory_rng).
const MEMORY_SHARE := [0.3, 0.06, 0.06]
const MEMORY_COUNT := [2, 1, 1]
const MEMORY_TIMES := [562.5, 675.0]
## Ansage um 16:40 statt „Gleich Feierabend!“, wenn um 17 Uhr der Pflichttermin kommt
const DUTY_SOON := "Gleich der Pflichttermin!"
## Wie OVERTIME_BOSSES: Kommt dieses Ereignis bei vollem Feld, machen ferne Finance Bros Platz (_make_room)
const ROOM_KINDS := ["duty", "ceo_leder", "yacht", "hausmeister", "endlos"]

var game: Game
var timer := 0.5
## Ereignisse dieser Runde: EVENTS und die der Karte, nach Zeit sortiert
var events: Array = []
var event_index := 0
var prop_timer := 2.0
var talk_timer := 4.0
var boss_timer := 3.0
## Rack 42: Ereignisse, die warteten, solange die Figuren drin waren, kommen nach der Rückkehr eins je CATCH_UP Sekunden,
## bis aufgeholt ist (Codex volle Runde 16.12.2026: vorher alle im selben Schritt). catching_up gilt ab der Rückkehr, bis
## kein Ereignis mehr überfällig ist; catch_next ist der frühste Zeitpunkt für das nächste. Ohne Rack 42 nie gesetzt.
var catching_up := false
var catch_next := 0.0
## Atempause nach einem besiegten Boss: bis dahin kommt nur halb so viel Nachschub, und das Feld wird nicht
## aufgefüllt (wie die Ruhephasen nach einem Höhepunkt bei Left 4 Dead)
var calm_until := 0.0
## Junior-Analysten kommen in losen Rudeln: so viele kommen noch an dieselbe Stelle, mit gemeinsamem Takt
var pack_left := 0
## Läuft gerade das Ereignis mit dem eigenen Endboss des Models (nicht Altlast, nicht Zwischenboss)? Dann krönt
## _spawn_finale ihn (Bosses.crown: großes Bild, Auftritt)
var _own_finale := false
var pack_spot := Vector2.ZERO
var pack_beat := 0.0
## Erinnerungen: eigener Zufall aus dem Rundenseed, damit der Rundenzufall unberührt bleibt (nur mit „memories“)
var _memory_rng: RandomNumberGenerator
## Welche Endbosse als Erinnerung kamen (Schlüssel wie Bosses.FINALES; Tests, balance.gd)
var memories: Array = []
## Welche Endbosse der Endlosmodus nach der Singularität schon gezogen hat (ENDLESS, Tests, balance.gd)
var endless: Array = []


func _init(game_: Game) -> void:
	game = game_
	events = EVENTS.duplicate()
	events.append_array(game.map.get("events", []))
	if game.map.has("memories"):
		_memory_rng = RandomNumberGenerator.new()
		_memory_rng.seed = hash([game.seed_value, "erinnerung"])
		for k in MEMORY_TIMES.size():
			events.append([MEMORY_TIMES[k], "memory", k + 1, ""])
	if game.duty:
		# Um 17 Uhr der Pflichttermin; vorher kündigt das Ereignis um 16:40 ihn an statt des Feierabends (eigener Eintrag,
		# EVENTS bleibt unberührt)
		events.append([Game.RUN_LENGTH, "duty", 1, ""])
		for k in events.size():
			if str(events[k][3]) == "Gleich Feierabend!":
				events[k] = [events[k][0], events[k][1], events[k][2], DUTY_SOON]
	events.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])


func minute() -> int:
	return mini(int(game.time / 60.0), WAVES.size() - 1)


## Wie viele Finance Bros gerade mindestens auf dem Feld sein sollen; im Koop mehr.
func minimum() -> int:
	var now: int = WAVES[minute()]["min"]
	if minute() + 1 < WAVES.size():
		var later: int = WAVES[minute() + 1]["min"]
		if later >= now:
			now = roundi(lerpf(now, later, fmod(game.time, 60.0) / 60.0))
	return roundi(now * crowd())


## Seit 0.8 kommen 20 % mehr Finance Bros als früher; im Koop je weitere Figur 60 % mehr; mal dem Effort und der Ebene.
func crowd() -> float:
	return 1.2 * (1.0 + 0.6 * (game.players.size() - 1)) * float(game.effort["crowd"]) * float(game.tier["crowd"]) \
		* overtime_crowd()


## Gegner werden mit der Zeit zäher, gegen Ende immer schneller: nach 5 Minuten 1,9-fach, nach
## 10 Minuten 4-fach, kurz vor Feierabend 6,9-fach (seit 0.15: am Anfang etwas weniger, am Ende mehr; 0.13
## und 0.14: 2, knapp 4 und 6,4; 0.8 bis 0.12: 2, 3,7 und 5,9; davor 1,6, 2,6 und 3,7). Die Weiterbildung
## gleicht das aus. Im Koop je weitere Figur 90 % mehr: jede Figur wählt bei jedem
## Aufstieg ein eigenes Upgrade, zu zweit ist das Team fast doppelt so stark. Mal dem Effort und der Ebene.
func hp_scale() -> float:
	var minutes := day_minutes()
	return (1.0 + 0.06 * minutes + 0.024 * minutes * minutes) * (1.0 + 0.9 * (game.players.size() - 1)) * float(game.effort["hp"]) \
		* float(game.tier["hp"]) * overtime_hp()


## Leben von CFO und Heuschrecke: im Koop je weitere Figur doppelt so viel; mal dem Effort und der Ebene.
func boss_scale() -> float:
	return float(game.players.size()) * float(game.effort["hp"]) * float(game.tier["hp"]) * overtime_boss()


## Minibosse (Hedgefonds-Manager, Synergie-Zwillinge, Heuschrecken-Partner, CFO, CEO mit Fallschirm) wachsen zusätzlich
## mit dem Tag, sonst sind sie gegen Abend nur noch Kofferlieferanten (chrizz 03.12.2026: „mini bosse sollte ein wenig
## mitskalieren“): morgens ×1, um 17 Uhr ×1,5 (chrizz: „1,5x“; Messung in docs/balancing.md, Abschnitt Minibosse).
const MINI_GROWTH := 0.5 / 15.0


func mini_scale() -> float:
	return 1.0 + MINI_GROWTH * day_minutes()


## Und sie schlagen härter zu, gegen Ende immer mehr: nach 5 Minuten 21 % mehr Schaden bei Berührung, nach
## 10 Minuten 55 %, kurz vor Feierabend 91 % (bis 0.14 je Minute 4 %); mal dem Effort und der Ebene.
func power_scale() -> float:
	var minutes := day_minutes()
	return (1.0 + 0.03 * minutes + 0.0025 * minutes * minutes) * float(game.effort["power"]) * float(game.tier["power"]) \
		* overtime_power()


## Atempause für so viele Sekunden (eine laufende wird nicht verkürzt).
func calm(seconds: float) -> void:
	calm_until = maxf(calm_until, game.time + seconds)


func update(dt: float) -> void:
	# Feierabendrunde nach dem Pflichttermin: kein Nachschub, keine Ereignisse, keine Automaten
	if game.duty_down_at >= 0.0 and game.overtime_from < 0.0:
		return
	# Rack 42: drinnen kommt nur, was die Schächte bringen (Rack42._burst); Ereignisse warten bis zur Rückkehr und kommen
	# dann nacheinander (catching_up). Sprechblasen gibt es weiter, sie bringen nichts Neues (die Sprüche der Saboteure)
	if game.in_rack():
		# catch_next bleibt: Wer kurz hinein- und wieder hinausgeht, holt das nächste Ereignis nicht früher (Codex 16.12.2026)
		catching_up = true
		_chatter(dt)
		return
	var wave: Dictionary = WAVES[minute()]
	timer -= dt
	if timer <= 0.0:
		timer = float(wave["every"])
		# Fast-Track-Trainees kommen zusätzlich: Mindestzahl und Obergrenze der anderen zählen ohne sie (vor 13:16 gibt es
		# keine, dann zählt das nichts und zieht keinen Zufall)
		var trainees := _alive(EnemyTypes.TRAINEE) if game.time >= TRAINEE_FROM else 0
		var others := game.enemies.alive_count - trainees
		var wanted := maxi(roundi(int(wave["batch"]) * crowd()), minimum() - others)
		if game.time < calm_until:
			wanted = roundi(int(wave["batch"]) * crowd() * 0.5)
		elif game.duty and game.time >= Game.RUN_LENGTH and game.overtime_from < 0.0:
			# Pflichttermin: halber Nachschub, solange der Endboss steht
			wanted = maxi(roundi(int(wave["batch"]) * crowd() * DUTY_SUPPLY), roundi(minimum() * DUTY_SUPPLY) - others)
		var limit := mini(MAX_ALIVE + 50 * (game.players.size() - 1), 380)
		# Gesamtgrenze mit den Trainees, auch für die anderen: Sonst füllten sie nach vielen Trainees (Koop, lange
		# Überstunden) bis limit auf und nähmen Bossen, Kreisen und Schwärmen den Platz (ohne Trainees greift limit zuerst)
		var cap := mini(limit + TRAINEE_ROOM, Enemies.CAP - TRAINEE_SPARE)
		for k in mini(wanted, 40):
			if game.enemies.alive_count - trainees >= limit or game.enemies.alive_count >= cap:
				break
			_spawn_one(_pick(wave["types"]))
		if game.time >= TRAINEE_FROM and game.time >= calm_until:
			_add_trainees(trainees, cap)
	if game.overtime_from >= 0.0:
		_overtime()
	else:
		# Auch am Tag: Kommt jetzt ein Boss und ist das Feld voll (im Koop zu dritt oder viert), erst Platz machen
		_make_room()
	if catching_up:
		_catch_up()
	else:
		while event_index < events.size() and game.time >= float(events[event_index][0]):
			_event(events[event_index])
			event_index += 1
	prop_timer -= dt
	if prop_timer <= 0.0:
		prop_timer = 5.0
		# Rigs der Miner (Mining-Halle) sind auch Kisten zum Zerschlagen, zählen aber nicht mit
		if game.enemies.prop_count - game.bosses.mine.rig_count() < int(game.map.get("props", PROPS)):
			# Nicht mitten in einen Serverschrank stellen
			for attempt in 4:
				var spot := spawn_point(false)
				if not game.obstacles.blocked(spot.x, spot.y, 14.0):
					game.enemies.spawn(EnemyTypes.SNACK, spot.x, spot.y)
					break
	_chatter(dt)
	boss_timer -= dt
	if boss_timer <= 0.0:
		boss_timer = game.rng.randf_range(3.5, 6.5)
		_boss_talk()


## Sprechblasen der Gegner im Bild nach dem Gesprächstimer (draußen wie vorher; in Rack 42 die im Raum).
func _chatter(dt: float) -> void:
	talk_timer -= dt
	if talk_timer <= 0.0:
		talk_timer = game.rng.randf_range(2.5, 5.5)
		_talk()


## Nach Rack 42 (catching_up): höchstens ein überfälliges Ereignis je CATCH_UP Sekunden, in der Reihenfolge der Uhr, bis keins
## mehr überfällig ist; dann wie sonst. So verschiebt sich auch das Finale höchstens um die Zahl der wartenden mal CATCH_UP.
func _catch_up() -> void:
	if event_index >= events.size() or game.time < float(events[event_index][0]):
		catching_up = false
		return
	if game.time < catch_next:
		return
	_event(events[event_index])
	event_index += 1
	catch_next = game.time + CATCH_UP


## Ein Finance Bro aus dem Nachschub: Junior-Analysten im Rudel (zwei bis vier an derselben Stelle, die im
## selben Takt wanken), Private-Equity-Partner von hinten oder von der Seite, alle anderen irgendwo am Rand.
func _spawn_one(type: int) -> void:
	type = _mixed(type)
	# Singularität: ab Temperatur 1,0 gelegentlich eine andere Sorte, halluziniert nach dem Anteil (TemperatureRule)
	if game.temperature != null:
		type = game.temperature.swap_kind(type)
	var spot: Vector2
	if type == EnemyTypes.JUNIOR:
		# Liegt die Stelle inzwischen im Bild (die Figuren liefen darauf zu), kommt ein neues Rudel vom Rand:
		# sonst tauchten die übrigen mitten im Bild auf, womöglich direkt an einer Figur
		# Im Metaverse auch, wenn die Figuren der unsichtbaren Stelle zu nahe kamen (WrapRule.spawn_ok)
		var seen := not game.wrap.spawn_ok(pack_spot) if game.wrap != null else game.view_rect().grow(16.0).has_point(pack_spot)
		if pack_left <= 0 or seen:
			pack_left = game.rng.randi_range(2, 4)
			pack_spot = spawn_point(false)
			pack_beat = game.rng.randf() * TAU
		pack_left -= 1
		spot = _beside(pack_spot, Vector2(game.rng.randf_range(-16.0, 16.0), game.rng.randf_range(-16.0, 16.0)))
	elif type == EnemyTypes.PE:
		spot = spawn_behind()
	else:
		spot = spawn_point(false)
	var slot := game.enemies.spawn(type, spot.x, spot.y, hp_scale())
	if slot >= 0 and type == EnemyTypes.JUNIOR:
		game.enemies.wob[slot] = pack_beat
	if game.temperature != null:
		game.temperature.dream(slot)


## Die Karte mischt ab einer Uhrzeit eigene Sorten unter den Nachschub (Mining-Halle: NFT-Bros ab 12:30): [ab Spielsekunde,
## Sorte, Anteil]; auf Ebene 1 gibt es keine, dort zieht das keinen Zufall.
func _mixed(type: int) -> int:
	for entry in game.map.get("mix", []):
		if game.time >= float(entry[0]) and game.rng.randf() < float(entry[2]):
			type = int(entry[1])
	return type


## Wie viele Gegner ein Schub um den Praktikanten bringt (InternRing): RING_SHARE des Nachschubs dieser Minute (Gegner je
## Sekunde aus Welle, Effort, Ebene und Spielerzahl, crowd) in den seconds zwischen zwei Schüben; in der Atempause nach einem
## Boss und beim Pflichttermin nur so viel, wie dann überhaupt nachkommt.
func ring_burst_size(seconds: float) -> int:
	var wave: Dictionary = WAVES[minute()]
	var rate := float(wave["batch"]) * crowd() / float(wave["every"])
	var share := 1.0
	if game.time < calm_until:
		share = 0.5
	elif game.duty and game.time >= Game.RUN_LENGTH and game.overtime_from < 0.0:
		share = DUTY_SUPPLY
	return clampi(roundi(RING_SHARE * rate * seconds * share), RING_MIN, RING_MAX)


## Ein Schub Gegner um den Praktikanten (InternRing, solange die Zeit im Kreis läuft): ring_burst_size Stück aus den Sorten
## der Minute (Wellen, mit der Beimischung der Karte), mit dem Leben dieser Minute (hp_scale), alle aus einer Richtung, in
## einem Bogen von BURST_ARC, BURST_GAP Pixel hinter der Kante des Kreises (radius): Sie laufen von außen auf den Kreis zu.
## Steht um den Kreis der Praktikantenraum (Mauern, Walls.room_around), kommt der Schub draußen vor einer seiner vier Türen
## an (die in Richtung des Wurfs), BURST_GAP Pixel vor der Wand und bis ROOM_SPREAD seitlich der Mitte, und folgt dem
## Flow-Field durch die Tür herein: der kleine Tower-Defense-Moment aus dem Konzept (docs/konzept-mauern.md).
## Junior-Analysten wanken im selben Takt wie ein Rudel. Nie über die Gesamtgrenze (wie der Nachschub, Platz für Bosse);
## in der Feierabendrunde nach dem Pflichttermin kommt nichts mehr. Liefert, wie viele kamen.
func ring_burst(spot: Vector2, radius: float, seconds: float) -> int:
	if game.duty_down_at >= 0.0 and game.overtime_from < 0.0:
		return 0
	var wave: Dictionary = WAVES[minute()]
	var e := game.enemies
	var heading := game.rng.randf() * TAU
	var beat := game.rng.randf() * TAU
	var room: Walls.Building = game.walls.room_around(spot) if game.walls != null and game.walls.active() else null
	var door := Vector2.ZERO
	var across := Vector2.ZERO
	if room != null:
		# Die Tür in der Mitte der Seite, die in Richtung des Wurfs liegt (Körpermitten: Füße FEET darunter)
		heading = roundf(heading / (PI * 0.5)) * PI * 0.5
		var out := Vector2.from_angle(heading)
		var half := room.bounds.size * 0.5
		door = room.bounds.get_center() - Vector2(0.0, Walls.FEET) + out * (absf(out.x) * half.x + absf(out.y) * half.y)
		across = Vector2(-out.y, out.x)
	var made := 0
	for k in ring_burst_size(seconds):
		if e.alive_count >= Enemies.CAP - TRAINEE_SPARE:
			break
		var type := _mixed(_pick(wave["types"]))
		var at: Vector2
		if room != null:
			at = door + Vector2.from_angle(heading) * game.rng.randf_range(InternRing.BURST_GAP.x, InternRing.BURST_GAP.y) \
				+ across * game.rng.randf_range(-InternRing.ROOM_SPREAD, InternRing.ROOM_SPREAD)
		else:
			var angle := heading + game.rng.randf_range(-InternRing.BURST_ARC, InternRing.BURST_ARC)
			at = spot + Vector2.from_angle(angle) * (radius + game.rng.randf_range(InternRing.BURST_GAP.x, InternRing.BURST_GAP.y))
		# Kartenregeln (Game.map_spawn) wendet Enemies.spawn selbst an, wie bei jedem Gegner
		var slot := e.spawn(type, at.x, at.y, hp_scale())
		if slot < 0:
			break
		if type == EnemyTypes.JUNIOR:
			e.wob[slot] = beat
		made += 1
	if made > 0:
		Sfx.play("charge", 0.8, -3.0)
	return made


## Wie viele Fast-Track-Trainees gerade mindestens auf dem Feld sein sollen: vor 13:16 keiner, dann gleichmäßig mehr bis
## 17 Uhr (TRAINEE_MIN), mal crowd wie der Nachschub (Koop, Effort, Ebene, in Überstunden mehr); im Pflichttermin halb so
## viele.
func trainee_minimum() -> int:
	if game.time < TRAINEE_FROM:
		return 0
	var share := clampf((game.time - TRAINEE_FROM) / (Game.RUN_LENGTH - TRAINEE_FROM), 0.0, 1.0)
	var count := lerpf(TRAINEE_MIN.x, TRAINEE_MIN.y, share) * crowd()
	if game.duty and game.time >= Game.RUN_LENGTH and game.overtime_from < 0.0:
		count *= DUTY_SUPPLY
	return roundi(count)


## Fast-Track-Trainees zusätzlich zum Nachschub bis zur Mindestzahl auffüllen (alive: so viele leben schon), je Nachschub
## höchstens TRAINEE_BATCH, irgendwo am Rand, nie über die Gesamtgrenze cap; ohne Beimischung der Karte, er ist ja keiner
## aus den Wellen.
func _add_trainees(alive: int, cap: int) -> void:
	var e := game.enemies
	for k in mini(trainee_minimum() - alive, TRAINEE_BATCH):
		if e.alive_count >= cap:
			break
		var spot := spawn_point(false)
		e.spawn(EnemyTypes.TRAINEE, spot.x, spot.y, hp_scale())


## Punkt knapp außerhalb des Bildes hinter oder neben den Figuren (gegen ihre Laufrichtung); stehen sie,
## irgendwo am Rand.
func spawn_behind() -> Vector2:
	if game.focus_motion.length() <= 10.0:
		return spawn_point(false)
	var half := game.view_size * 0.5 + Vector2(36, 36)
	var dir := (-game.focus_motion.normalized()).rotated(game.rng.randf_range(-1.3, 1.3))
	var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	return _outside(game.view_center() + dir * reach)


## Keine Ränder (Metaverse, WrapRule.outside): nach dem Einwickeln nie im Bild und nicht dicht an einer Figur (die Kamera
## steht am Rand der Zelle neben der Figur, und knapp hinter dem Portal ist es nah); sonst unverändert.
func _outside(p: Vector2) -> Vector2:
	return game.wrap.outside(p) if game.wrap != null else p


## Ein Gegner einer Gruppe um spot (außerhalb des Bildes) um offset versetzt; im Metaverse auf spot selbst, wenn der
## Versatz ihn ins Bild oder dicht an eine Figur brächte (die Gruppe bleibt beisammen), und ist auch spot nicht mehr
## gut, auf den Ersatzpunkt von WrapRule.outside.
func _beside(spot: Vector2, offset: Vector2) -> Vector2:
	var p := spot + offset
	if game.wrap == null or game.wrap.spawn_ok(p):
		return p
	return spot if game.wrap.spawn_ok(spot) else game.wrap.outside(p)


## Sorte nach Gewicht; die Karte kann einzelne Sorten häufiger machen.
func _pick(types: Array) -> int:
	var weights: Dictionary = game.map.get("weights", {})
	var total := 0.0
	for entry in types:
		total += float(entry[1]) * float(weights.get(entry[0], 1.0))
	var roll := game.rng.randf() * total
	for entry in types:
		roll -= float(entry[1]) * float(weights.get(entry[0], 1.0))
		if roll <= 0.0:
			return int(entry[0])
	return int(types[types.size() - 1][0])


## Punkt knapp außerhalb des Bildes; mit ahead vor den Figuren in Laufrichtung.
func spawn_point(ahead: bool) -> Vector2:
	# Um das Bild herum (im Metaverse steht es am Rand der Zelle nicht mittig über den Figuren)
	var p := game.view_center()
	var half := game.view_size * 0.5 + Vector2(36, 36)
	var offset: Vector2
	if ahead and game.focus_motion.length() > 10.0:
		var dir := game.focus_motion.normalized()
		var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		offset = dir * reach + dir.orthogonal() * game.rng.randf_range(-0.6, 0.6) * half.length()
	else:
		var perimeter := 4.0 * (half.x + half.y)
		var u := game.rng.randf() * perimeter
		if u < 2.0 * half.x:
			offset = Vector2(-half.x + u, -half.y)
		elif u < 4.0 * half.x:
			offset = Vector2(-half.x + u - 2.0 * half.x, half.y)
		elif u < 4.0 * half.x + 2.0 * half.y:
			offset = Vector2(-half.x, -half.y + u - 4.0 * half.x)
		else:
			offset = Vector2(half.x, -half.y + u - 4.0 * half.x - 2.0 * half.y)
	# Liegt der Punkt noch im Bild, bis an den Rand hinausschieben
	var fit := minf(half.x / maxf(absf(offset.x), 0.001), half.y / maxf(absf(offset.y), 0.001))
	if fit > 1.0:
		offset *= fit
	# Kartenregeln (ab Ebene 2) dürfen die Stelle verschieben, etwa aus dem Wasser
	if not game.map_rules.is_empty():
		return game.map_spawn(_outside(p + offset))
	return p + offset


func _event(event: Array) -> void:
	var kind: String = event[1]
	var count: int = event[2]
	var title: String = event[3]
	var p := game.view_center()
	if kind == "swarm" or kind == "ring" or kind == "avatar":
		count = roundi(count * crowd())
	match kind:
		"swarm":
			var angle := game.rng.randf() * TAU
			var dir := Vector2.from_angle(angle)
			var reach := game.view_size.length() * 0.5 + 40.0
			var start := _outside(p - dir * reach)
			for k in count:
				var spot := _beside(start, dir.orthogonal() * game.rng.randf_range(-90.0, 90.0) - dir * game.rng.randf_range(0.0, 80.0))
				var slot := game.enemies.spawn(EnemyTypes.KRYPTO, spot.x, spot.y, hp_scale(), EnemyTypes.F_SWARM)
				# Kein Platz mehr: Den Rest der Schleife spart man sich (count wächst in Überstunden mit crowd, jeder
				# Versuch würfelt eine Stelle und rechnet hp_scale; Befund von Codex)
				if slot < 0:
					break
				game.enemies.dx[slot] = dir.x
				game.enemies.dy[slot] = dir.y
				game.enemies.speed[slot] *= 1.25
				game.enemies.life[slot] = (reach * 2.0 + 120.0) / game.enemies.speed[slot]
		"ring":
			# Im Kreis laufen alle geradewegs heran (ohne Abstand, Flanke und Würfe), damit er sich schließt
			var type := EnemyTypes.PE if game.time >= 800.0 else EnemyTypes.BERATER
			var radius := game.view_size.y * 0.5 + 30.0
			for k in count:
				# Um die Figuren; im Metaverse kommt, wer im Bild entstünde, von weiter draußen
				var spot := _outside(game.focus + Vector2.from_angle(TAU * k / count) * radius)
				if game.enemies.spawn(type, spot.x, spot.y, hp_scale(), EnemyTypes.F_RING) < 0:
					break
		"elite":
			for k in count:
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.HEDGE, spot.x, spot.y, hp_scale() * mini_scale())
		"boss":
			var spot := spawn_point(false)
			game.enemies.spawn(EnemyTypes.CFO, spot.x, spot.y, boss_scale() * mini_scale())
			Sfx.play("boss")
		"twins":
			# Von zwei Seiten; beide laufen auf die Figur zu, der blaue schneller als der rote
			var reach := game.view_size.x * 0.5 + 40.0
			var left := _outside(Vector2(p.x - reach, p.y))
			var right := _outside(Vector2(p.x + reach, p.y))
			var a := game.enemies.spawn(EnemyTypes.TWIN_BLUE, left.x, left.y, hp_scale() * mini_scale())
			var b := game.enemies.spawn(EnemyTypes.TWIN_RED, right.x, right.y, hp_scale() * mini_scale())
			if a >= 0 and b >= 0:
				game.bosses.pair(a, b)
		"eater":
			var spot := spawn_point(false)
			game.enemies.spawn(EnemyTypes.GIER, spot.x, spot.y, hp_scale() * mini_scale())
		"parachute":
			var spot := spawn_point(false)
			game.enemies.spawn(EnemyTypes.CEO, spot.x, spot.y, hp_scale() * mini_scale())
		"orchestrator":
			# Cloud-Campus: Leben wie die Bosse (Ebene, Effort, Spielerzahl), nicht nach der Tageszeit
			for k in count:
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.ORCHESTRATOR, spot.x, spot.y, boss_scale())
			Sfx.play("delegate")
		"saas":
			for k in count:
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.SAAS, spot.x, spot.y, hp_scale())
		"miner":
			# Mining-Halle: Miner bauen Rigs (Mining); Leben wie der Nachschub
			for k in count:
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.MINER, spot.x, spot.y, hp_scale())
		"nft":
			# Mining-Halle: die ersten NFT-Bros um 12:30 als kleine Gruppe, danach mischt „mix“ sie unter den Nachschub
			var spot := spawn_point(false)
			for k in count:
				var at := _beside(spot, Vector2(game.rng.randf_range(-20.0, 20.0), game.rng.randf_range(-20.0, 20.0)))
				game.enemies.spawn(EnemyTypes.NFT_BRO, at.x, at.y, hp_scale())
		"steuerberater":
			# Steueroase: Steuerberater mit Abschreibungs-Schilden (Offshore), höchstens ADVISER_MAX zugleich; Leben wie der
			# Nachschub
			for k in mini(count, Offshore.ADVISER_MAX - _alive(EnemyTypes.ADVISER)):
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.ADVISER, spot.x, spot.y, hp_scale())
		"strohmann":
			# Steueroase: Strohmänner ohne Körper, höchstens STRAW_MAX zugleich, an einer Stelle beisammen
			var spot := spawn_point(false)
			for k in mini(count, Offshore.STRAW_MAX - _alive(EnemyTypes.STROHMANN)):
				var at := _beside(spot, Vector2(game.rng.randf_range(-24.0, 24.0), game.rng.randf_range(-24.0, 24.0)))
				game.enemies.spawn(EnemyTypes.STROHMANN, at.x, at.y, hp_scale())
		"avatar":
			# Metaverse: eine lose Wolke Avatare von einer Stelle am Rand; sie schweben durch Hindernisse
			var spot := spawn_point(false)
			for k in count:
				var at := _beside(spot, Vector2(game.rng.randf_range(-40.0, 40.0), game.rng.randf_range(-40.0, 40.0)))
				if game.enemies.spawn(EnemyTypes.AVATAR, at.x, at.y, hp_scale()) < 0:
					break
		"influencer":
			# Metaverse: Influencer mit Hype (MetaFoes), höchstens INFLUENCER_MAX zugleich; Leben wie der Nachschub
			for k in mini(count, MetaFoes.INFLUENCER_MAX - _alive(EnemyTypes.INFLUENCER)):
				var spot := spawn_point(false)
				game.enemies.spawn(EnemyTypes.INFLUENCER, spot.x, spot.y, hp_scale())
		"daytrader":
			# Handelssaal: eine Gruppe Daytrader von einer Stelle am Rand (MarketFoes); Leben wie der Nachschub
			var spot := spawn_point(false)
			for k in count:
				var at := _beside(spot, Vector2(game.rng.randf_range(-36.0, 36.0), game.rng.randf_range(-36.0, 36.0)))
				if game.enemies.spawn(EnemyTypes.DAYTRADER, at.x, at.y, hp_scale()) < 0:
					break
		"algo":
			# Handelssaal: Algo-Bots hintereinander auf einer Linie, die Reihe quer zur Figur (MarketFoes.TRAIN_GAP);
			# Leben wie der Nachschub
			var spot := spawn_point(false)
			var off := game.nearest_player(spot).position - spot
			var back := Vector2(-signf(off.x), 0.0) if absf(off.x) >= absf(off.y) else Vector2(0.0, -signf(off.y))
			for k in count:
				var at := _beside(spot, back * MarketFoes.TRAIN_GAP * k)
				if game.enemies.spawn(EnemyTypes.ALGO_BOT, at.x, at.y, hp_scale()) < 0:
					break
		"agent":
			# Singularität: Agenten einzeln am Rand (ModelFoes: kopieren die Fähigkeit des nächsten Gegners); Leben wie der
			# Nachschub
			for k in count:
				var spot := spawn_point(false)
				if game.enemies.spawn(EnemyTypes.AGENT, spot.x, spot.y, hp_scale()) < 0:
					break
		"locust", "outsourcer", "liquidator", "board":
			_spawn_finale(kind, boss_scale())
		"memory":
			_memory(count)
		"finale":
			# Ab Ebene 2 um 16 Uhr die Altlasten (der Endboss des Models kommt um 17 Uhr, „duty“); in Überstunden dort der
			# Endboss selbst
			if game.duty and game.overtime_from < 0.0:
				if game.map.has("memories"):
					_memory(3)
				else:
					_legacy()
				return
			# Der Endboss des Models: im Großraumbüro die Heuschrecke, sonst der eigene (Bosses)
			var finale: String = game.map.get("finale", "locust")
			_own_finale = true
			_event([event[0], finale, count, str(Bosses.finale_info(finale).get("come", "")) if title == "" else title])
			_own_finale = false
			return
		"duty":
			_duty()
		"keynote":
			# Mining-Halle, Überstunden: Ansage vor dem geheimen Boss (CeoLeder)
			game.bosses.ceo.tease()
		"ceo_leder":
			game.bosses.ceo.arrive(boss_scale())
		"yacht_tease":
			# Steueroase, Überstunden: Schiffshorn vor dem geheimen Gast (Yacht)
			game.bosses.yacht.tease()
		"yacht":
			game.bosses.yacht.arrive(boss_scale())
		"hausmeister_tease":
			# Singularität, Überstunden: Brummen eines Staubsaugers vor dem geheimen Gast (Janitor)
			game.bosses.janitor.tease()
		"hausmeister":
			game.bosses.janitor.arrive(boss_scale())
		"endlos":
			# Nach der Singularität: ein Endboss aus allen Orten in voller Größe (ENDLESS)
			var key := str(ENDLESS[clampi(count, 0, ENDLESS.size() - 1)])
			_own_finale = true
			var slots := _spawn_finale(key, boss_scale())
			_own_finale = false
			if not slots.is_empty():
				var info := Bosses.finale_info(key)
				game.announce_fmt("Nach der Singularität: %s kehrt zurück!", [EnemyTypes.TYPES[int(info["kind"])]["name"]], true)
		_:
			# Endbosse ohne eigenen Zweig (Rohbauten, später die der Ebene 2), auch über die Testtaste F7
			if not Bosses.finale_info(kind).is_empty():
				_spawn_finale(kind, boss_scale())
	if title != "":
		game.announce(Lang.t(title), true)


## Bringt einen Endboss (Schlüssel wie Maps „finale“) mit diesem Leben (boss_scale mal Anteil) knapp außerhalb des
## Bildes; der Aufsichtsrat tritt mit drei Köpfen zusammen. Liefert die Plätze (leer, wenn das Feld voll ist; dann auch
## kein Ton).
func _spawn_finale(key: String, scale: float, kind := -1) -> PackedInt32Array:
	var info := Bosses.finale_info(key)
	var slots := PackedInt32Array()
	if info.is_empty():
		return slots
	var spot := spawn_point(false)
	if key == "board":
		slots = game.bosses.convene(spot.x, spot.y, scale)
	else:
		# kind: ein anderer Körper als der Endboss selbst (Altlasten der Ebene 3, Maps.LEGACY_BODY)
		var slot := game.enemies.spawn(int(info["kind"]) if kind < 0 else kind, spot.x, spot.y, scale)
		if slot >= 0:
			slots.append(slot)
	if not slots.is_empty():
		Sfx.play("boss")
	# Der eigene Endboss des Models über das Ereignis „finale“ (Ebene 1 um 16 Uhr, ab Ebene 2 in Überstunden): Endboss
	# des Orts wie der Pflichttermin (der kommt über join_duty)
	if _own_finale:
		for slot in slots:
			game.bosses.crown(slot)
	return slots


## Wie viele Gegner dieser Sorte gerade leben (für Sorten mit Obergrenze, nur bei ihren Ereignissen gezählt).
func _alive(kind: int) -> int:
	var e := game.enemies
	var count := 0
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.kind[i] == kind:
			count += 1
	return count


## Altlasten um 16 Uhr (Ebene 2): die Endbosse beider Eltern zusammen, je mit LEGACY_SHARE des Lebens; auf Ebene 3 die
## Endbosse der Ebene 2 als Zwischenbosse in je einer Phase (Maps.legacy_phase, BossPhases.pin) mit LEGACY_SHARE_3.
## Angesagt wird, wer wirklich kam (bei vollem Feld bleibt einer aus, wie auf Ebene 1 der Endboss um 16 Uhr).
func _legacy() -> void:
	var names: Array = []
	var come := ""
	var map_id := str(game.map.get("id", ""))
	var fixed := Maps.legacy_phase(map_id)
	var share := LEGACY_SHARE_3 if fixed >= 0 else LEGACY_SHARE
	for key in Maps.legacy(map_id):
		# Ebene 3: Wessen zweite Phase ein eigener Körper ist, der kommt als dieser (Holding: die Briefkastenfirma)
		var body := Maps.legacy_body(map_id, str(key))
		var slots := _spawn_finale(str(key), boss_scale() * share, body)
		if slots.is_empty():
			continue
		if fixed >= 0 and body < 0:
			for slot in slots:
				game.bosses.phases.pin(slot, fixed)
		game.bosses.add_legacy(slots)
		var info := Bosses.finale_info(str(key))
		names.append(str(EnemyTypes.TYPES[int(info["kind"]) if body < 0 else body]["name"]))
		come = str(info["come"]) if body < 0 else ""
	if names.size() == 2:
		game.announce_fmt("Altlasten: %s und %s!", names)
	elif names.size() == 1 and come == "":
		game.announce_fmt("Altlast: %s!", names, true)
	elif names.size() == 1:
		game.announce(Lang.t(come), true)


## Erinnerungen der Singularität (MEMORY_SHARE): Endbosse der Ebene level (1 bis 3) aus dem Topf der Karte.
func _memory(level: int) -> void:
	var pots: Array = game.map.get("memories", [])
	if level < 1 or level > pots.size():
		return
	var pot: Array = (pots[level - 1] as Array).duplicate()
	var names: Array = []
	for n in mini(int(MEMORY_COUNT[level - 1]), pot.size()):
		var key := str(pot.pop_at(_memory_rng.randi_range(0, pot.size() - 1)))
		var body := int(Maps.LEGACY_BODY.get(key, -1)) if level == 2 else -1
		var slots := _spawn_finale(key, boss_scale() * float(MEMORY_SHARE[level - 1]), body)
		if slots.is_empty():
			continue
		for slot in slots:
			game.enemies.memory[slot] = 1
			game.enemies.look[slot] = 255
			if body < 0 and level >= 2:
				game.bosses.phases.pin(slot, Maps.LEGACY_PHASE if level == 2 else 0)
		game.bosses.add_legacy(slots)
		memories.append(key)
		var info := Bosses.finale_info(key)
		names.append(str(EnemyTypes.TYPES[int(info["kind"]) if body < 0 else body]["name"]))
	if names.size() == 2:
		game.announce_fmt("Erinnerungen: %s und %s!", names, true)
	elif names.size() == 1:
		game.announce_fmt("Erinnerung: %s!", names, true)


## Pflichttermin um 17 Uhr: der Endboss des Models; Feierabend erst, wenn er fällt (Game). Ist das Feld voll (und
## _make_room fand keinen Platz), eine halbe Sekunde später still noch einmal. Ein Model mit Pflichttermin braucht einen
## bekannten Endboss (test_duty prüft das); ohne wird es gar nicht erst wieder versucht.
func _duty() -> void:
	var key := str(game.map.get("finale", ""))
	var info := Bosses.finale_info(key)
	if info.is_empty():
		push_error("Pflichttermin ohne bekannten Endboss: " + key)
		return
	var slots := _spawn_finale(key, boss_scale() * DUTY_HP)
	if slots.is_empty():
		_insert_event([game.time + 0.5, "duty", 1, ""])
		return
	for slot in slots:
		game.bosses.join_duty(slot)
	game.announce(Lang.t(str(info["come"])), true)
	game.announce_fmt("Pflichttermin! Feierabend erst, wenn %s fällt.", [EnemyTypes.TYPES[int(info["kind"])]["name"]])


## Der Pflichttermin ging vom Feld, ohne zu fallen (Game._check_duty: Flucht, Abgang): eine halbe Sekunde später kommt
## er wieder, mit Ansage wie um 17 Uhr.
func recall_duty() -> void:
	game.bosses.reset_duty()
	_insert_event([game.time + 0.5, "duty", 1, ""])


## Ein Ereignis einreihen, nach der Zeit sortiert hinter allem, was schon fällig war: aus einem laufenden Ereignis heraus
## (events[event_index] läuft gerade, seine Zeit ist um) wie von außen (events[event_index] ist das nächste).
func _insert_event(event: Array) -> void:
	var at := mini(event_index, events.size())
	while at < events.size() and float(events[at][0]) <= float(event[0]):
		at += 1
	events.insert(at, event)


func _talk() -> void:
	var visible := game.enemies.random_visible(1, game.view_rect())
	if visible.is_empty():
		return
	var slot := visible[0]
	var type := game.enemies.kind[slot]
	var lines: Array = EnemyTypes.LINES["all"]
	var local: Array = game.map.get("lines", [])
	if EnemyTypes.LINES.has(type) and (type == EnemyTypes.CFO or game.rng.randf() < 0.6):
		lines = EnemyTypes.LINES[type]
	elif not local.is_empty() and game.rng.randf() < 0.4:
		lines = local
	game.effects.say(slot, Lang.t(lines[game.rng.randi_range(0, lines.size() - 1)]))


## Unterbosse, Hedgefonds-Manager und Bosse im Bild sagen regelmäßig einen ihrer Sprüche.
func _boss_talk() -> void:
	var e := game.enemies
	var view := game.view_rect()
	var speakers := PackedInt32Array()
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.flags[i] & (EnemyTypes.F_ELITE | EnemyTypes.F_BOSS) \
				and EnemyTypes.LINES.has(e.kind[i]) and view.has_point(Vector2(e.px[i], e.py[i])):
			speakers.append(i)
	if speakers.is_empty():
		return
	var slot := speakers[game.rng.randi_range(0, speakers.size() - 1)]
	var lines: Array = EnemyTypes.LINES[e.kind[slot]]
	game.effects.say(slot, Lang.t(lines[game.rng.randi_range(0, lines.size() - 1)]))


# ---------------------------------------------------------------------------
# Überstunden: nach 900 s (17 Uhr) wird es gleichmäßig immer härter, ohne Obergrenze

## Je Minute nach 17 Uhr: so viel mehr Leben, Schaden und Gegner (Mindestzahl, Nachschub, Schwärme und Kreise; die
## Gesamtzahl begrenzt weiter MAX_ALIVE bzw. Enemies.CAP), jede Minute derselbe Anteil obendrauf (Zinseszins: 15 %
## je Minute verdoppelt das Leben etwa alle fünf Minuten, 12 % den Schaden etwa alle sechs). Gleichmäßig und ohne
## Obergrenze, die Kurven bis 900 s bleiben um 17 Uhr stehen (day_minutes). Gemessen mit dem Autopiloten und voller
## Weiterbildung: linear (15 % des Stands von 17 Uhr je Minute) stand er nach drei Stunden noch ohne Kratzer da, mit
## Zinseszins auf das Leben allein nach 66 Minuten; die (Sonder-)Abschreibung nimmt einen Anteil vom vollen Leben,
## da hilft mehr Leben wenig, das Ende bringt der Schaden.
const OVERTIME_HP := 0.15
const OVERTIME_POWER := 0.12
const OVERTIME_CROWD := 0.04
## Bosse kommen in Überstunden doppelt so zäh wieder wie am Tag und wachsen dann mit
const OVERTIME_BOSS := 2.0
## Atempause nach dem Feierabend, bevor die Überstunden richtig losgehen
const OVERTIME_CALM := 8.0
## Eine Bürostunde in Spielsekunden (112,5 s): Zu jeder vollen Stunde nach 17 Uhr kommt ein Boss wieder, der Reihe
## nach, der Endboss des Models eingeschlossen (Art des Ereignisses, Ansage)
const OVERTIME_HOUR := 3600.0 / Fmt.OFFICE_PACE
const OVERTIME_BOSSES := [["boss", "Der CFO macht auch Überstunden!"], ["twins", "Die Synergie-Zwillinge haben Spätschicht!"],
	["eater", "Der Heuschrecken-Partner frisst die Überstunden!"], ["parachute", "Der CEO schaut noch mal rein!"], ["finale", ""]]
## Dazwischen in jeder Bürostunde: Versatz in Spielsekunden, Art, Zahl, Ansage (wie EVENTS)
const OVERTIME_EVENTS := [[28.0, "elite", 2, ""], [56.0, "swarm", 60, "After-Work-Hype!"], [84.0, "ring", 36, ""]]
## So viele freie Plätze (Enemies.CAP) braucht ein Boss zur vollen Stunde, auch der Aufsichtsrat mit seinen Köpfen
const OVERTIME_ROOM := 6
## „Nach der Singularität“ (Maps „endless“, Endlosmodus der letzten Karte): statt der Reihe OVERTIME_BOSSES kommt zu jeder
## vollen Bürostunde ein Endboss aus allen Orten, gekrönt in voller Größe wie der Endboss des Orts, mit dem Leben der
## Überstunden (boss_scale). Gezogen aus dem Rundenseed (_endless_rng) ohne Wiederholung, bis alle zehn einmal da waren,
## dann neu gemischt. Ereignis „endlos“ mit der Stelle in ENDLESS als Zahl.
const ENDLESS := ["locust", "outsourcer", "liquidator", "board", "hyperscaler", "wal", "holding", "avatar_ceo", "hft",
	"frontier"]

## Nächste Bürostunde nach 17 Uhr, deren Ereignisse noch nicht in events stehen
var overtime_hour := 0
## Endlosmodus: eigener Zufall aus dem Rundenseed (der Rundenzufall bleibt unberührt) und die noch nicht gezogenen Endbosse
var _endless_rng: RandomNumberGenerator
var _endless_bag: Array = []


## Minuten nach 17 Uhr (0 bis Feierabend); mit Pflichttermin wächst der Zuschlag so schon, solange der Endboss steht, und
## danach in Überstunden weiter.
func overtime_minutes() -> float:
	return maxf(0.0, game.time - Game.RUN_LENGTH) / 60.0


## Spielminuten für die Kurven des Arbeitstags (hp_scale, power_scale): nach 17 Uhr bleibt es bei 15, die Steigerung
## danach machen die Faktoren overtime_*.
func day_minutes() -> float:
	return minf(game.time, Game.RUN_LENGTH) / 60.0


## Leben der Gegner nach 17 Uhr: jede Minute 15 % mehr (vorher 1).
func overtime_hp() -> float:
	return pow(1.0 + OVERTIME_HP, overtime_minutes())


## Schaden bei Berührung nach 17 Uhr: jede Minute 12 % mehr (vorher 1).
func overtime_power() -> float:
	return pow(1.0 + OVERTIME_POWER, overtime_minutes())


## Gegnerzahl nach 17 Uhr: jede Minute 4 % mehr (vorher 1).
func overtime_crowd() -> float:
	return pow(1.0 + OVERTIME_CROWD, overtime_minutes())


## Leben der Bosse (boss_scale): in Überstunden doppelt und mit overtime_hp, vorher 1.
func overtime_boss() -> float:
	return 1.0 if game.overtime_from < 0.0 else OVERTIME_BOSS * overtime_hp()


## Überstunden beginnen (Game.start_overtime): erst eine kurze Atempause; die Ereignisse plant _overtime.
func start_overtime() -> void:
	calm(OVERTIME_CALM)


## In Überstunden, jeden Schritt: die Ereignisse eine Bürostunde im Voraus planen und den eigenen Rekord ansagen. Die
## Stunden zählen ab dem Feierabend (Game.overtime_from: Ebene 1 um 17 Uhr, mit Pflichttermin nach dem Endboss), sonst
## käme nach einem späten Feierabend alles Verpasste auf einmal.
func _overtime() -> void:
	while game.time + OVERTIME_HOUR >= game.overtime_from + overtime_hour * OVERTIME_HOUR:
		_plan_overtime()
	_make_room()
	if game.overtime_best > 0.0 and game.overtime_seconds() > game.overtime_best:
		game.overtime_best = 0.0
		game.announce(Lang.t("Neuer Überstunden-Rekord!"))
		Sfx.play("levelup", 1.4)


## Kommt jetzt ein Boss und ist das Feld voll (Enemies.CAP, etwa wenn die Horde über einem zusammenschlägt), gehen
## die am weitesten entfernten Finance Bros nach Hause; sonst bliebe der Boss einfach aus. Am Tag und in Überstunden.
## Geschaut wird auf alle jetzt fälligen Ereignisse, nicht nur auf das nächste: update arbeitet sie in einem Zug ab, und
## fällt ein Boss auf dieselbe Zeit wie etwa ein Miner, steht der nicht immer vorn (Befund von Codex).
func _make_room() -> void:
	var boss_due := false
	var due := event_index
	# Nach Rack 42 kommt höchstens das nächste (_catch_up), und erst nach catch_next
	var last := mini(event_index + 1, events.size()) if catching_up else events.size()
	if catching_up and game.time < catch_next:
		last = event_index
	while due < last and game.time >= float(events[due][0]):
		var kind := str(events[due][1])
		if OVERTIME_BOSSES.any(func(boss: Array) -> bool: return boss[0] == kind) or kind in ROOM_KINDS:
			boss_due = true
			break
		due += 1
	if not boss_due:
		return
	var e := game.enemies
	var missing := OVERTIME_ROOM - e.free_slots.size()
	if missing <= 0:
		return
	var far: Array = []
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and not (e.flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_PROP)):
			far.append([Vector2(e.px[i], e.py[i]).distance_squared_to(game.focus), i])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for k in mini(missing, far.size()):
		e.remove(int(far[k][1]))


## Endlosmodus: der nächste Endboss aus ENDLESS (Schlüssel wie Maps „finale“), aus dem Rundenseed gemischt; erst wenn
## alle einmal kamen, wird neu gemischt (und nie zweimal derselbe hintereinander).
func endless_next() -> String:
	if _endless_rng == null:
		_endless_rng = RandomNumberGenerator.new()
		_endless_rng.seed = hash([game.seed_value, "endlos"])
	if _endless_bag.is_empty():
		var last := str(endless.back()) if not endless.is_empty() else ""
		_endless_bag = ENDLESS.duplicate()
		for k in range(_endless_bag.size() - 1, 0, -1):
			var j := _endless_rng.randi_range(0, k)
			var swap: Variant = _endless_bag[k]
			_endless_bag[k] = _endless_bag[j]
			_endless_bag[j] = swap
		if _endless_bag.back() == last and _endless_bag.size() > 1:
			_endless_bag.push_front(_endless_bag.pop_back())
	var key := str(_endless_bag.pop_back())
	endless.append(key)
	return key


## Ereignisse einer Bürostunde anhängen (nach der Zeit sortiert, alle später als das zuletzt abgearbeitete): zur vollen
## Stunde ab 18 Uhr ein Boss, dazwischen Hedgefonds-Manager, ein Schwarm und ein Kreis.
func _plan_overtime() -> void:
	var start := game.overtime_from + overtime_hour * OVERTIME_HOUR
	var hour: Array = []
	if overtime_hour > 0 and game.map.get("endless", false):
		hour.append([start, "endlos", ENDLESS.find(endless_next()), ""])
	elif overtime_hour > 0:
		var boss: Array = OVERTIME_BOSSES[(overtime_hour - 1) % OVERTIME_BOSSES.size()]
		hour.append([start, boss[0], 1, boss[1]])
	for entry in OVERTIME_EVENTS:
		hour.append([start + float(entry[0]), entry[1], entry[2], entry[3]])
	# Ereignisse der Karte je Bürostunde (Cloud-Campus: Orchestrator und SaaS-Vertriebler); auf Ebene 1 keine
	for entry in game.map.get("overtime_events", []):
		hour.append([start + float(entry[0]), entry[1], entry[2], entry[3]])
	# Geheimer Boss der Karte (Mining-Halle: der CEO in Leather Jacket), einmal je Runde in der ersten Bürostunde nach dem
	# Feierabend, mit Ansage vorher (CeoLeder.AT, WARN)
	if overtime_hour == 0 and str(game.map.get("secret", "")) == "ceo_leder":
		hour.append([start + CeoLeder.AT - CeoLeder.WARN, "keynote", 1, ""])
		hour.append([start + CeoLeder.AT, "ceo_leder", 1, ""])
	# Steueroase: der Yacht-Investor, ebenso einmal je Runde (Yacht.AT, WARN)
	if overtime_hour == 0 and str(game.map.get("secret", "")) == "yacht":
		hour.append([start + Yacht.AT - Yacht.WARN, "yacht_tease", 1, ""])
		hour.append([start + Yacht.AT, "yacht", 1, ""])
	# Singularität: der Hausmeister, ebenso einmal je Runde (Janitor.AT, WARN: Brummen eines Staubsaugers)
	if overtime_hour == 0 and str(game.map.get("secret", "")) == "hausmeister":
		hour.append([start + Janitor.AT - Janitor.WARN, "hausmeister_tease", 1, ""])
		hour.append([start + Janitor.AT, "hausmeister", 1, ""])
	# Stabil nach der Zeit (auf Ebene 1 ist die Reihenfolge schon so)
	var sorted: Array = []
	for event in hour:
		var at := sorted.size()
		while at > 0 and float(sorted[at - 1][0]) > float(event[0]):
			at -= 1
		sorted.insert(at, event)
	events.append_array(sorted)
	overtime_hour += 1
