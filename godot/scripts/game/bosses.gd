class_name Bosses
extends Node2D
## Verhalten der Unterbosse und des Endbosses, mit Private-Equity-Humor. Sie bewegen sich nicht
## geradewegs auf die Figur zu, sondern über steer_x/steer_y in Enemies; was sie besonders macht,
## steht je Sorte hier: Der Heuschrecken-Partner frisst Tokens und wird dicker, die
## Synergie-Zwillinge heilen sich gegenseitig, solange sie beieinander sind, der Golden-Parachute-CEO
## flieht ab halbem Leben am Fallschirm, die Heuschrecke springt, frisst und spuckt Analysten.
## Zeichnet Band, Fallschirm, Landeplatz und die Lebensbalken über Unterbossen.
##
## Jedes Model hat seinen eigenen Endboss um 16 Uhr (Maps.LIST „finale“): im Großraumbüro die Heuschrecke, im
## Rechenzentrum der Outsourcer (verlagert sich angekündigt neben die Figur, ruft ein Offshore-Team, schaltet
## Bereiche stromlos: dort laufen die Waffen mit halbem Takt und Tokens kommen nur aus nächster Nähe), in der
## Geisterfabrik der Liquidator (wirft Restposten-Kisten, die platzen, macht das Licht ganz aus und danach kurz
## Flutlicht) und in der Konzernzentrale der Aufsichtsrat (drei Köpfe: Wer allein fällt, ist nur abgewählt und
## kommt nach der Nachwahl zurück; dazu legt der Investitionsstopp angekündigt eine Waffe still). Alles
## Gefährliche wird vorher gezeigt (Markierungen, Flächen, Ansage, Hud); Flächen, Licht und Investitionsstopp
## gehen online mit dem Spielstand mit (KoopSnapshot), die Bots sehen Markierungen und Flächen (blocks, threat).
##
## Ab Ebene 2 des Kartenbaums (Game.duty): Um 16 Uhr kommen die Endbosse beider Eltern als Altlasten (add_legacy), um
## 17 Uhr der Endboss des Models als Pflichttermin (join_duty, duty_standing): Feierabend ist erst, wenn er fällt. Bosse
## mit Phasen (EnemyTypes „plan“) führt phases (BossPhases): Zustandsmaschine, Angriffe als Bausteine, Einschläge
## (MARK_STRIKE) und Flächen (ZONE_FIELD); im Rohbau und in den Tests ist das der Probelauf (DRAFT_FINALES).
##
## Auf dem Cloud-Campus (Ebene 2) stehen die Gegner und der Endboss in eigenen Klassen, Bosses verteilt nur: agents
## (Agents: Orchestrator und Subagents), subs (Subscriptions: SaaS-Vertriebler und Abos) und hyper (Hyperscaler: Endboss
## um 17 Uhr mit Replikaten und Anker). In der Mining-Halle ebenso mine (Mining: Miner, ihre Rigs und die NFTs der
## NFT-Bros), wal (Whale: der Krypto-Wal, Endboss um 17 Uhr, nach dem Halving zwei Körper mit gemeinsamem Leben) und ceo
## (CeoLeder: der geheime Boss der Überstunden, CEO in Leather Jacket, mit seinen Käufern). In der Steueroase oase
## (Offshore: Steuerberater mit Abschreibungs-Schilden, Jetski-Investoren bei Flut; der Strohmann braucht keine Lenkung),
## holding (Holding: der Endboss um 17 Uhr in drei Schachteln mit Briefkästen, Geldwäsche und Betriebsprüfung) und yacht
## (Yacht: der geheime Gast der Überstunden, der Yacht-Investor mit Korken und Bodyguards). Im Metaverse verse (MetaFoes:
## Influencer mit Hype) und meta (AvatarCeo: der Endboss um 17 Uhr mit Keynote, Klonen, Reality Shift und Pivot to AI). Auf
## Ebene 1 haben sie nichts zu tun.

## Zwillinge gelten als verbunden bis zu diesem Abstand. Der blaue ist schnell, der rote langsam:
## Wer davonläuft, zieht sie auseinander, wer stehen bleibt, lässt sie zusammenkommen.
const LINK := 100.0
const LINKED_DAMAGE := 0.5
const LINKED_REGEN := 0.012
const FLEE_SPEED := 66.0
const FLEE_TIME := 18.0
const ESCAPE := 560.0
const EAT_REACH := 260.0
## Mehr frisst der Heuschrecken-Partner nicht; nach so vielen Sekunden zieht er weiter
const STOMACH := 120.0
const STAY := 75.0
const WALK_TIME := 3.0
const CROUCH_TIME := 0.7
const JUMP_TIME := 0.6
const JUMP_HEIGHT := 70.0
const SHOCKWAVE := 50.0
const SHOCK_DAMAGE := 22.0
const BROOD_EVERY := 9.0
const BROOD := 5

## Outsourcer: Standortverlagerung alle HOP_EVERY Sekunden auf die Stelle, wo die Figur gleich ist (bis HOP_SPREAD
## daneben); HOP_WARN vorher steht das Ziel am Boden, wer bei der Ankunft im Kreis steht, wird getroffen. Liegt dort
## ein Schrank, geht es irgendwohin zwischen HOP_NEAR und HOP_FAR um die Figur
const HOP_EVERY := 6.5
const HOP_WARN := 1.0
const HOP_SPREAD := 20.0
const HOP_NEAR := 70.0
const HOP_FAR := 115.0
const HOP_REACH := 30.0
const HOP_DAMAGE := 22.0
## Offshore-Team: so viele externe Unternehmensberater (halten Abstand, werfen Folien, setzen Meetings an), so oft
const OFFSHORE_EVERY := 11.0
const OFFSHORE := 4
const OFFSHORE_KIND := EnemyTypes.BERATER
## Stromausfall: Fläche um die Stelle, wo die Figur gleich ist, POWER_WARN Sekunden angekündigt, POWER_TIME lang
## stromlos; höchstens POWER_MAX gleichzeitig
const POWER_EVERY := 12.0
const POWER_WARN := 1.6
const POWER_TIME := 8.0
const POWER_RADIUS := 76.0
const POWER_MAX := 2
## Wer im stromlosen Bereich steht: Waffen laufen mit diesem Takt, Tokens kommen nur noch aus dieser Nähe
const POWER_PACE := 0.5
const POWER_MAGNET := 12.0
## Liquidator: Restposten-Kisten (Flug, dann Zünder bis CRATE_TIME), im Dunkeln öfter
const CRATE_EVERY := 4.2
const CRATE_EVERY_DARK := 2.6
const CRATES := 3
const CRATE_FLIGHT := 1.0
const CRATE_TIME := 1.6
const CRATE_RADIUS := 30.0
const CRATE_DAMAGE := 18.0
## Licht aus: alle DARK_EVERY Sekunden DARK_WARN Ansage (Flackern), DARK_TIME dunkel, FLOOD_TIME Flutlicht
const DARK_EVERY := 17.0
const DARK_WARN := 2.0
const DARK_TIME := 6.0
const FLOOD_TIME := 2.5
## Lichtphasen (dark_phase)
const LIGHT_NORMAL := 0
const LIGHT_WARN := 1
const LIGHT_DARK := 2
const LIGHT_FLOOD := 3
## Aufsichtsrat: drei Köpfe; wer allein fällt, kommt nach REELECT Sekunden mit diesem Anteil seines Lebens zurück
const BOARD := [EnemyTypes.BOARD_CHAIR, EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT]
const REELECT := 10.0
const REELECT_SHARE := 0.5
## Ist bei der Nachwahl kein Platz im Gegnerfeld frei, bleibt der Stuhl noch so lange und es wird erneut versucht
const REELECT_RETRY := 0.5
const SEAT_RADIUS := 14.0
## Die beiden Mitglieder kommen von der Seite, bis sie so nahe sind
const FLANK_GAP := 70.0
const FLANK_SIDE := 50.0
## Investitionsstopp: alle FREEZE_EVERY Sekunden, FREEZE_WARN angekündigt, dann FREEZE_TIME still
const FREEZE_EVERY := 15.0
const FREEZE_WARN := 2.5
const FREEZE_TIME := 5.0
## Einschlag der Bosse mit Phasen (BossPhases: strike, volley): so lange angekündigt (höchstens 2,5 s, das Alter geht
## im Spielstand als Byte in Hundertstelsekunden), so weit trifft er
const STRIKE_WARN := 1.0
const STRIKE_RADIUS := 32.0
## Arten der Markierungen (marks) und wie lange sie stehen: Landeplatz und Druckwelle der Heuschrecke,
## Restposten-Kiste und ihr Platzen, Ziel der Standortverlagerung, Einschlag eines Bosses mit Phasen (dazu als fünfter
## Wert sein Schaden), sein Aufblitzen und der Stecker des Vendor Lock-in (Hyperscaler). Höchstens 8 Arten (ReactionLog
## schlüsselt sie in 3 Bit), damit sind alle belegt
const MARK_LANDING := 0
const MARK_WAVE := 1
const MARK_CRATE := 2
const MARK_BURST := 3
const MARK_HOP := 4
const MARK_STRIKE := 5
const MARK_FLASH := 6
const MARK_LOCKIN := 7
## Der Landeplatz bleibt bis zur Landung der Heuschrecke (Ducken und Sprung, dazu etwas Luft für die Rundung der Schritte:
## Bei 30 Schritten je Sekunde landet sie bis zu 1,37 s nach dem Erscheinen; vorher stand er nur 1,2 s und verschwand etwa
## 0,1 s zu früh, Befund von Codex). Weit unter der Frist des ReactionLog (Landung plus GRACE) muss er bleiben, sonst
## zählte der aus ihm nach dem Ende der Beobachtung eine neue Gefahr.
const LAND_SLACK := 0.1
const MARK_LIFE := [CROUCH_TIME + JUMP_TIME + LAND_SLACK, 0.4, CRATE_TIME, 0.4, HOP_WARN, STRIKE_WARN, 0.35, Hyperscaler.LOCK_WARN]
## Arten der Flächen (zones): stromlos, leerer Stuhl im Aufsichtsrat bis zur Nachwahl, brennende Fläche eines Bosses mit
## Phasen (BossPhases: field)
const ZONE_POWER := 0
const ZONE_SEAT := 1
const ZONE_FIELD := 2
## So oft brennt eine Fläche (Schaden je Sekunde mal diesem Abstand)
const FIELD_TICK := 0.5
## Ansagen beim Auftritt und beim Abgang der Endbosse, dazu der Untertitel im Banner des Auftritts (BossShow)
const FINALES := {
	"locust": {"kind": EnemyTypes.LOCUST, "come": "Die Heuschrecke kommt!", "down": "Die Heuschrecke ist erledigt!", "sub": "Frisst erst die Rendite, dann die Firma."},
	"outsourcer": {"kind": EnemyTypes.OUTSOURCER, "come": "Der Outsourcer übernimmt!", "down": "Outsourcing abgesagt!", "sub": "Dein Job heißt ab heute Ticket."},
	"liquidator": {"kind": EnemyTypes.LIQUIDATOR, "come": "Der Liquidator wickelt ab!", "down": "Liquidator abgewickelt!", "sub": "Alles muss raus. Auch du."},
	"board": {"kind": EnemyTypes.BOARD_CHAIR, "come": "Der Aufsichtsrat tagt!", "down": "Aufsichtsrat abgewählt!", "sub": "Drei Köpfe, keine Meinung."},
	# Ab Ebene 2 um 17 Uhr als Pflichttermin
	"hyperscaler": {"kind": EnemyTypes.HYPERSCALER, "come": "Der Hyperscaler übernimmt: Lift and Shift!", "down": "Hyperscaler abgeschaltet!", "sub": "Deine Daten wohnen jetzt bei uns. Für immer."},
	"wal": {"kind": EnemyTypes.WHALE, "come": "Der Krypto-Wal taucht auf: HODL!", "down": "Der Krypto-Wal ist liquidiert!", "sub": "Ein Wal kauft nicht, er verschluckt."},
	"holding": {"kind": EnemyTypes.HOLDING, "come": "Die Holding tagt: Hütchenspiel mit dem Geldsack!", "down": "Die Holding ist aufgelöst!", "sub": "Gehört niemandem. Offiziell."},
	# Ab Ebene 3 um 17 Uhr
	"avatar_ceo": {"kind": EnemyTypes.AVATAR_CEO, "come": "Der Avatar-CEO betritt die Bühne: Willkommen im Metaverse!", "down": "Der Avatar-CEO hat sich ausgeloggt!", "sub": "Zu 100 % präsent, zu 0 % anwesend."},
	"hft": {"kind": EnemyTypes.HFT, "come": "Der Hochfrequenzhändler eröffnet den Handel!", "down": "Der Hochfrequenzhändler ist vom Handel ausgesetzt!", "sub": "Fertig, bevor du angefangen hast."},
	# Ebene 4 um 17 Uhr, der letzte Endboss: längerer Auftritt (intro, BossShow)
	"frontier": {"kind": EnemyTypes.FRONTIER, "come": "Das Frontier-Modell erwacht!", "down": "Feierabend. Für immer.", "sub": "Ich habe alles gelesen. Auch dich.", "intro": 3.6},
}
## Geheime Bosse (nicht in FINALES: Enzyklopädie und Erfolge kennen sie gesondert): der CEO in Leather Jacket in den
## Überstunden der Mining-Halle, der Yacht-Investor in denen der Steueroase (Maps „secret“)
const SECRETS := {
	"ceo_leder": {"kind": EnemyTypes.CEO_LEDER, "come": "Bühne frei: CEO in Leather Jacket!", "down": "Die Keynote ist vorbei!"},
	"yacht": {"kind": EnemyTypes.YACHT_INVESTOR, "come": "Der Yacht-Investor legt an!", "down": "Die Party ist vorbei!"},
	# Singularität: der Hausmeister (Janitor)
	"hausmeister": {"kind": EnemyTypes.HAUSMEISTER, "come": "Der Hausmeister kommt!", "down": "Der Hausmeister macht Feierabend!"},
}
## Endbosse der Rohbauten ab Ebene 2 (Maps.draft) und der Tests, getrennt von FINALES: Was über alle Endbosse der
## Models läuft (Enzyklopädie, Erfolge, Tests), kennt sie nicht
const DRAFT_FINALES := {
	"probe": {"kind": EnemyTypes.PROBE, "come": "Der Probelauf beginnt!", "down": "Probelauf bestanden!", "sub": "Nur ein Test. Angeblich."},
}
const LIGHTNING := [Vector2(2, -9), Vector2(-4, 1), Vector2(0, 1), Vector2(-2, 9), Vector2(4, -1), Vector2(0, -1)]

var game: Game
## Platz → Zustand der Sorte
var state := {}
## Markierungen fürs Bild und für die Bots: [x, y, Alter, Art] (MARK_…)
var marks: Array = []
## Flächen der Endbosse: [x, y, Radius, Alter, Vorwarnzeit, Dauer danach, Art (ZONE_…), Sorte des Kopfes beim leeren
## Stuhl, dessen größtes Leben, schon angekündigt]; bei ZONE_FIELD statt Sorte und Leben der Platz des Bosses und der
## Schaden je Sekunde, dazu die Zeit bis zum nächsten Brennen und die Nummer des Bosses (Enemies.serial)
var zones: Array = []
## Licht in der Geisterfabrik (Liquidator): Phase (LIGHT_…) und wie lange sie noch dauert
var dark_phase := LIGHT_NORMAL
var dark_left := 0.0
## Investitionsstopp: [Nummer der Figur, Waffe (im Abbild null), Platz der Waffe, Phase (1 angekündigt, 2 still),
## Restzeit]
var freezes: Array = []
## Gemeinsamer Takt des Aufsichtsrats (Investitionsstopp), solange ein Kopf sitzt; nach seinem Auftritt folgt
## der Hinweis, wie man ihn besiegt (board_hint)
var board_clock := 0.0
var board_hint := false
## Abbild im Browser (Online-Koop): verbundene Zwillinge und CEOs am Fallschirm, vom Server
var replica_beams: Array = []
var replica_chutes := PackedInt32Array()
## Zeichnet Flächen am Boden, unter Tokens und Figuren
var ground: Node2D
## Bosse mit Phasen (Zustandsmaschine, Angriffe, Spielstand)
var phases: BossPhases
## Cloud-Campus: Orchestrator und Subagents, SaaS-Vertriebler und Abos, der Hyperscaler
var agents: Agents
var subs: Subscriptions
var hyper: Hyperscaler
## Mining-Halle: Miner, ihre Rigs, NFTs; der Krypto-Wal; der CEO in Leather Jacket (Überstunden)
var mine: Mining
var wal: Whale
var ceo: CeoLeder
## Steueroase: Steuerberater und Jetski-Investoren; die Holding; der Yacht-Investor (Überstunden)
var oase: Offshore
var holding: Holding
var yacht: Yacht
## Singularität: der Hausmeister (geheimer Gast der Überstunden)
var janitor: Janitor
## Metaverse: Influencer mit Hype; der Avatar-CEO mit Klonen, Reality Shift und Pivot to AI
var verse: MetaFoes
var meta: AvatarCeo
## Handelssaal: der Hochfrequenzhändler mit Front-Running, Spoofing, Handelsstopp und Margin Call
var hft: Hft
## Singularität: das Frontier-Modell mit Pretraining, Fine-Tuning, Alignment und Singularität
var frontier: Frontier
## Pflichttermin (ab Ebene 2): Plätze und Nummern (Enemies.serial) des Endbosses um 17 Uhr, mehrere Körper erlaubt
var duty_slots := PackedInt32Array()
var duty_serials := PackedInt32Array()
## Altlasten um 16 Uhr (Ebene 2): die Endbosse der Eltern, für den großen Balken
var legacy_slots := PackedInt32Array()
var legacy_serials := PackedInt32Array()
## Pflichttermin: wie viele seiner Körper wirklich fielen (Game.on_kill; vom Feld genommen zählt nicht) und wo zuletzt,
## dazu wie viele Nachfolger ein Boss angemeldet hat, die erst noch kommen (hold_duty, join_duty)
var duty_fallen := 0
var duty_fell_at := Vector2.ZERO
var duty_pending := 0
## Gestrichelter Ring angekündigter Flächen, einmal angelegt und wiederverwendet
var _dashes := PackedVector2Array()
var _dash_colors := PackedColorArray()
## Abgelaufene Kisten und Einschläge eines Schritts (update), wiederverwendet statt je Schritt neu angelegt
var _bursts := PackedVector2Array()
var _strikes: Array = []


func setup(game_: Game) -> void:
	game = game_
	phases = BossPhases.new(self)
	agents = Agents.new(self)
	subs = Subscriptions.new(self)
	hyper = Hyperscaler.new(self)
	mine = Mining.new(self)
	wal = Whale.new(self)
	ceo = CeoLeder.new(self)
	oase = Offshore.new(self)
	holding = Holding.new(self)
	yacht = Yacht.new(self)
	janitor = Janitor.new(self)
	verse = MetaFoes.new(self)
	meta = AvatarCeo.new(self)
	hft = Hft.new(self)
	frontier = Frontier.new(self)
	ground = Node2D.new()
	ground.z_as_relative = false
	ground.z_index = -6
	add_child(ground)
	ground.draw.connect(_draw_ground)


func register(slot: int) -> void:
	var e := game.enemies
	var info := {"kind": e.kind[slot], "time": 0.0, "base": e.sprites[slot].scale.x, "radius": e.radius[slot]}
	match e.kind[slot]:
		EnemyTypes.GIER:
			info["stomach"] = 0.0
			info["target"] = -1
			info["look"] = 0.0
		EnemyTypes.TWIN_BLUE, EnemyTypes.TWIN_RED:
			info["partner"] = -1
			info["alone"] = false
			info["was_linked"] = false
			info["quiet"] = 0.0
		EnemyTypes.CEO:
			info["fleeing"] = false
			info["left"] = FLEE_TIME
			info["chatter"] = 2.0
		EnemyTypes.LOCUST:
			info["phase"] = "walk"
			info["left"] = WALK_TIME
			info["brood"] = BROOD_EVERY * 0.5
			info["from"] = Vector2.ZERO
			info["to"] = Vector2.ZERO
			info["low"] = false
		EnemyTypes.OUTSOURCER:
			info["hop"] = HOP_EVERY * 0.6
			info["warp"] = 0.0
			info["to"] = Vector2.ZERO
			info["offshore"] = OFFSHORE_EVERY * 0.5
			info["power"] = 4.0
		EnemyTypes.LIQUIDATOR:
			info["crate"] = 2.0
			info["dark"] = DARK_EVERY * 0.5
		EnemyTypes.BOARD_CHAIR, EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT:
			info["seat"] = BOARD.find(e.kind[slot])
			if not _board_sits():
				board_clock = FREEZE_EVERY * 0.5
		EnemyTypes.PROBE:
			pass
		EnemyTypes.ORCHESTRATOR, EnemyTypes.SUBAGENT:
			agents.register(slot, info)
		EnemyTypes.SAAS:
			subs.register(slot, info)
		EnemyTypes.HYPERSCALER, EnemyTypes.REPLICA, EnemyTypes.ANCHOR:
			hyper.register(slot, info)
		EnemyTypes.MINER:
			mine.register(slot, info)
		EnemyTypes.WHALE:
			wal.register(slot, info)
		EnemyTypes.CEO_LEDER, EnemyTypes.BUYER:
			ceo.register(slot, info)
		EnemyTypes.ADVISER, EnemyTypes.JETSKI:
			oase.register(slot, info)
		EnemyTypes.HOLDING, EnemyTypes.SHELL_CO, EnemyTypes.OWNER, EnemyTypes.MAILBOX:
			holding.register(slot, info)
		EnemyTypes.BODYGUARD, EnemyTypes.YACHT_INVESTOR:
			yacht.register(slot, info)
		EnemyTypes.INFLUENCER:
			verse.register(slot, info)
		EnemyTypes.AVATAR_CEO, EnemyTypes.AVATAR_CLONE:
			meta.register(slot, info)
		EnemyTypes.HFT:
			hft.register(slot, info)
		EnemyTypes.FRONTIER:
			frontier.register(slot, info)
		EnemyTypes.HAUSMEISTER:
			janitor.register(slot, info)
	if EnemyTypes.TYPES[e.kind[slot]].has("plan"):
		phases.start(slot, info)
	state[slot] = info


## Zwei Zwillinge gehören zusammen.
func pair(a: int, b: int) -> void:
	if state.has(a) and state.has(b):
		state[a]["partner"] = b
		state[b]["partner"] = a


## Wie viel Schaden ein gelenkter Boss nimmt (Enemies.hit, je Treffer: einmal nachschlagen): im Phasenwechsel eines
## Bosses mit Phasen gar keinen (der Treffer zählt, ohne Schaden), verbundene Zwillinge weniger.
func damage_factor(slot: int) -> float:
	var info: Dictionary = state.get(slot, BossPhases.NONE)
	if info.is_empty():
		return 1.0
	if info.has("plan") and BossPhases.damage_blocked(info["plan"]):
		return 0.0
	if info.has("partner") and linked(slot):
		return LINKED_DAMAGE
	if info.has("orch"):
		return agents.damage_factor(slot, info)
	if info.has("hyper"):
		return hyper.damage_factor(slot, info)
	if info.has("wal"):
		return wal.damage_factor(slot, info)
	if info.has("ceo"):
		return ceo.damage_factor(slot, info)
	if info.has("holding") or info.has("box"):
		return holding.damage_factor(slot, info)
	if info.has("hft"):
		return hft.damage_factor(slot, info)
	if info.has("frontier"):
		return frontier.damage_factor(slot, info)
	return 1.0


func linked(slot: int) -> bool:
	var info: Dictionary = state.get(slot, {})
	var partner: int = info.get("partner", -1)
	if partner < 0 or not game.enemies.is_alive(partner) or not game.enemies.is_alive(slot):
		return false
	var e := game.enemies
	return Vector2(e.px[slot], e.py[slot]).distance_to(Vector2(e.px[partner], e.py[partner])) <= LINK


func fleeing(slot: int) -> bool:
	return state.has(slot) and state[slot].get("fleeing", false)


func update(dt: float) -> void:
	var e := game.enemies
	var liquidator := false
	var board := false
	var outsourcer := false
	for slot in state.keys():
		# Tot, oder der Platz gehört inzwischen einem anderen: Wer gelenkte Gegner entfernt, trägt sie nicht überall aus,
		# und der Platz geht gleich an einen gewöhnlichen Gegner, auf dem sonst der alte Verhaltenscode liefe (Befund
		# von Codex)
		if not e.is_alive(slot) or int(state[slot]["kind"]) != e.kind[slot]:
			state.erase(slot)
			continue
		var info: Dictionary = state[slot]
		info["time"] += dt
		match info["kind"]:
			EnemyTypes.GIER:
				_eater(slot, info, dt)
			EnemyTypes.TWIN_BLUE, EnemyTypes.TWIN_RED:
				_twin(slot, info, dt)
			EnemyTypes.CEO:
				_ceo(slot, info, dt)
			EnemyTypes.LOCUST:
				_locust(slot, info, dt)
			EnemyTypes.OUTSOURCER:
				outsourcer = true
				_outsourcer(slot, info, dt)
			EnemyTypes.LIQUIDATOR:
				liquidator = true
				_liquidator(slot, info, dt)
			EnemyTypes.BOARD_CHAIR, EnemyTypes.BOARD_LEFT, EnemyTypes.BOARD_RIGHT:
				board = true
				_board_member(slot, info, dt)
			EnemyTypes.PROBE:
				_toward(slot, _chase(slot), e.speed[slot])
			EnemyTypes.ORCHESTRATOR:
				agents.step_orchestrator(slot, info, dt)
			EnemyTypes.SUBAGENT:
				agents.step_agent(slot, info, dt)
			EnemyTypes.SAAS:
				subs.step(slot, info, dt)
			EnemyTypes.HYPERSCALER:
				hyper.step_primary(slot, info, dt)
			EnemyTypes.REPLICA:
				hyper.step_replica(slot, info, dt)
			EnemyTypes.ANCHOR:
				hyper.step_anchor(slot, info, dt)
			EnemyTypes.MINER:
				mine.step_miner(slot, info, dt)
			EnemyTypes.WHALE:
				wal.step(slot, info, dt)
			EnemyTypes.CEO_LEDER:
				ceo.step_boss(slot, info, dt)
			EnemyTypes.BUYER:
				ceo.step_buyer(slot, info, dt)
			EnemyTypes.ADVISER:
				oase.step_adviser(slot, info, dt)
			EnemyTypes.JETSKI:
				oase.step_jetski(slot, info, dt)
			EnemyTypes.HOLDING:
				holding.step_safe(slot, info, dt)
			EnemyTypes.SHELL_CO:
				holding.step_shell(slot, info, dt)
			EnemyTypes.OWNER:
				holding.step_owner(slot, info, dt)
			EnemyTypes.MAILBOX:
				holding.pin_box(slot, info)
			EnemyTypes.BODYGUARD:
				yacht.step_guard(slot, info, dt)
			EnemyTypes.YACHT_INVESTOR:
				yacht.step_boss(slot, info, dt)
			EnemyTypes.INFLUENCER:
				verse.step_influencer(slot, info, dt)
			EnemyTypes.AVATAR_CEO:
				meta.step_boss(slot, info, dt)
			EnemyTypes.AVATAR_CLONE:
				meta.step_clone(slot, info, dt)
			EnemyTypes.HFT:
				hft.step_boss(slot, info, dt)
			EnemyTypes.FRONTIER:
				frontier.step_boss(slot, info, dt)
			EnemyTypes.HAUSMEISTER:
				janitor.step_boss(slot, info, dt)
		if info.has("plan") and e.is_alive(slot):
			phases.step(slot, info, dt)
	if board:
		_board_tick(dt)
	elif not freezes.is_empty():
		freezes.clear()
	# Ohne Outsourcer kommt der Strom gleich wieder
	if not outsourcer and not zones.is_empty():
		zones = zones.filter(func(zone: Array) -> bool: return int(zone[6]) != ZONE_POWER)
	# Licht aus auch, solange der Hausmeister eingesteckt hat (Janitor)
	_light(dt, liquidator or janitor.plugged)
	# Cloud-Campus: Abos kosten Leben, Schilde der Orchestratoren, der Hyperscaler (auf Ebene 1 leer)
	agents.update(dt)
	subs.update(dt)
	hyper.update(dt)
	mine.update(dt)
	wal.update(dt)
	ceo.update(dt)
	oase.update(dt)
	holding.update(dt)
	yacht.update(dt)
	meta.update(dt)
	hft.update(dt)
	frontier.update(dt)
	janitor.update(dt)
	# Abgelaufene Kisten platzen, Einschläge schlagen ein (erst nach der Schleife, beide legen neue Markierungen an)
	_bursts.clear()
	_strikes.clear()
	var k := 0
	while k < marks.size():
		marks[k][2] += dt
		var kind := int(marks[k][3])
		if marks[k][2] > float(MARK_LIFE[kind]):
			if kind == MARK_CRATE:
				_bursts.append(Vector2(marks[k][0], marks[k][1]))
			elif kind == MARK_STRIKE:
				_strikes.append(marks[k])
			marks.remove_at(k)
		else:
			k += 1
	for at in _bursts:
		_burst(at)
	if not _strikes.is_empty():
		for mark in _strikes:
			_strike(mark)
		_strikes.clear()
	_update_zones(dt)
	queue_redraw()
	ground.queue_redraw()


## Ein Spruch aus EnemyTypes.SAYINGS; verdrängt notfalls eine andere Sprechblase.
func _say(slot: int, key: String) -> void:
	var lines: Array = EnemyTypes.SAYINGS[key]
	game.effects.say(slot, Lang.t(lines[game.rng.randi_range(0, lines.size() - 1)]), true)


## Für Agents, Subscriptions und Hyperscaler: Spruch wie _say.
func say(slot: int, key: String) -> void:
	_say(slot, key)


## Angriffe des Hyperscalers aus seinem Plan (BossPhases ruft attack_<id>): Migrations-Sprint und Vendor Lock-in.
func attack_sprint(slot: int, info: Dictionary) -> void:
	hyper.sprint(slot, info)


func attack_lockin(slot: int, info: Dictionary) -> void:
	hyper.lockin(slot, info)


## Angriffe des Avatar-CEO (Metaverse): Keynote, Klone mischen, Pivot to AI, Avatare rufen.
func attack_keynote(slot: int, info: Dictionary) -> void:
	meta.keynote(slot, info)


func attack_clones(slot: int, info: Dictionary) -> void:
	meta.shuffle(slot, info)


func attack_pivot(slot: int, info: Dictionary) -> void:
	meta.pivot(slot, info)


func attack_avatars(slot: int, _info: Dictionary) -> void:
	meta.call_avatars(slot)


## Angriffe des Hochfrequenzhändlers (Handelssaal): Front-Running, Spoofing, Orderlinien im Handelsstopp.
func attack_front(slot: int, info: Dictionary) -> void:
	hft.front(slot, info)


func attack_spoof(slot: int, info: Dictionary) -> void:
	hft.spoof(slot, info)


func attack_orders(slot: int, info: Dictionary) -> void:
	hft.orders(slot, info)


## Angriffe des Frontier-Modells (Singularität): Vorhersage (Pretraining), Fine-Tuning.
func attack_predict(slot: int, info: Dictionary) -> void:
	frontier.attack_predict(slot, info)


func attack_tune(slot: int, info: Dictionary) -> void:
	frontier.attack_tune(slot, info)


## Reality Shift des Avatar-CEO: die Ebene, die gerade gilt (0 oder 1), −1 ohne (Enemies.phased).
func shift_layer() -> int:
	return meta.layer


## Angriffe des Krypto-Wals (Whale): Kurs-Sprint, Rug Pull, Airdrop.
func attack_kurs(slot: int, info: Dictionary) -> void:
	wal.sprint(slot, info)


func attack_rug(slot: int, info: Dictionary) -> void:
	wal.rug(slot, info)


func attack_airdrop(slot: int, info: Dictionary) -> void:
	wal.airdrop(slot, info)


## Angriffe des CEO in Leather Jacket (CeoLeder): Grafikkarte, Chips, Warteschlange.
func attack_gpu(slot: int, info: Dictionary) -> void:
	ceo.throw_card(slot, info)


func attack_chips(slot: int, info: Dictionary) -> void:
	ceo.throw_chips(slot, info)


func attack_queue(slot: int, info: Dictionary) -> void:
	ceo.call_queue(slot, info)


## Angriffe der Holding: Geldwäsche (erste Schachtel), Teleport, Kontoauszüge und Strohmänner (Briefkastenfirma).
func attack_launder(slot: int, info: Dictionary) -> void:
	holding.launder(slot, info)


func attack_teleport(slot: int, info: Dictionary) -> void:
	holding.teleport(slot, info)


func attack_statements(slot: int, info: Dictionary) -> void:
	holding.statements(slot, info)


func attack_straw(slot: int, info: Dictionary) -> void:
	holding.straw(slot, info)


## Angriffe des Yacht-Investors: Champagnerkorken, Korkenregen, Bodyguards.
func attack_corks(slot: int, info: Dictionary) -> void:
	yacht.throw_corks(slot, info)


func attack_cork_rain(slot: int, info: Dictionary) -> void:
	yacht.cork_rain(slot, info)


func attack_guards(slot: int, info: Dictionary) -> void:
	yacht.call_guards(slot, info)


## Wovon die Abschreibung ihren Anteil nimmt (Waffe „abschreibung“): das volle Leben, beim CEO in Leather Jacket und beim
## Yacht-Investor nur Whale.WRITE_OFF davon, beim Krypto-Wal Whale.WHALE_WRITE_OFF, bei der Holding Holding.WRITE_OFF (ihr
## Leben ist groß, damit der Kampf lange genug dauert; ein Anteil daran wäre sonst ein Vielfaches dessen, was dieselbe
## Abschreibung bei anderen Bossen bringt, und mehr Leben hülfe kaum).
func write_off_base(slot: int) -> float:
	var e := game.enemies
	var kind := e.kind[slot]
	# Briefkasten der Holding: der Anteil gilt der Schachtel, an die der Schaden geht (sein eigenes Leben ist nur Puffer)
	if kind == EnemyTypes.MAILBOX:
		var body := holding.current()
		return e.hp_max[body] * Holding.WRITE_OFF if body >= 0 else 0.0
	if kind == EnemyTypes.WHALE:
		return e.hp_max[slot] * Whale.WHALE_WRITE_OFF
	if kind in Holding.BODIES:
		return e.hp_max[slot] * Holding.WRITE_OFF
	if kind in [EnemyTypes.CEO_LEDER, EnemyTypes.YACHT_INVESTOR, EnemyTypes.HAUSMEISTER]:
		return e.hp_max[slot] * Whale.WRITE_OFF
	if kind == EnemyTypes.AVATAR_CEO:
		return e.hp_max[slot] * AvatarCeo.WRITE_OFF
	if kind == EnemyTypes.HFT:
		return e.hp_max[slot] * Hft.WRITE_OFF
	if kind == EnemyTypes.FRONTIER:
		return e.hp_max[slot] * Frontier.WRITE_OFF
	return e.hp_max[slot]


## Gemeinsames Leben (BossPhases mit „pool“, der Krypto-Wal nach dem Halving): Schwelle für die Summe, steht noch ein
## anderer Körper, ist einer schon in dieser Phase.
func pool_enter(slot: int, from: float) -> void:
	wal.pool_enter(slot, from)


func pool_has_peer(slot: int) -> bool:
	return wal.has_peer(slot)


func pool_peer_in(slot: int, k: int) -> bool:
	return wal.peer_in(slot, k)


## Für Agents, Subscriptions und Hyperscaler: dorthin lenken, um Hindernisse herum (wie _toward; Tempo 0 steht).
func walk(slot: int, target: Vector2, speed: float) -> void:
	_toward(slot, target, speed)


## Lage der nächsten Figur, die noch steht.
func _chase(slot: int) -> Vector2:
	var e := game.enemies
	return game.nearest_player(Vector2(e.px[slot], e.py[slot])).position


func _toward(slot: int, target: Vector2, speed: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var off := target - at
	var d := off.length()
	var v := Vector2.ZERO
	if d > 1.0 and e.flags[slot] & EnemyTypes.F_FLOAT:
		# Wer schwebt (Metaverse), fliegt geradewegs durch alles hindurch
		v = off / d * speed
	elif d > 1.0:
		var dir := off / d
		# Mauern: hinter einer Wand der Weg aus Walls (zu einer Figur das Flow-Field, sonst eine Suche ab dem Ziel)
		if game.walls.active() and not game.walls.clear(at, target, Walls.WALK):
			var way := Vector2.ZERO
			if game.nearest_player(target).position.distance_to(target) < 24.0:
				way = game.walls.flow_toward(at)
			if way == Vector2.ZERO:
				way = game.walls.route(at, target)
			if way != Vector2.ZERO:
				dir = way
		# Um Racks, Maschinen und Sofas herum statt dagegen (Obstacles.detour)
		v = game.obstacles.detour(at, target, dir, e.radius[slot] * 0.8) * speed
	e.steer_x[slot] = v.x
	e.steer_y[slot] = v.y


## Heuschrecken-Partner: läuft zum nächsten Token, frisst alles in Reichweite und wird dicker, bis
## er satt ist; nach einer Weile zieht er mit allem weiter, was er gefressen hat.
func _eater(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if float(info["time"]) > STAY:
		game.announce(Lang.t("Der Heuschrecken-Partner zieht weiter. Eure Tokens auch."))
		game.effects.poof(at.x, at.y)
		e.remove(slot)
		state.erase(slot)
		return
	var hungry := float(info["stomach"]) < STOMACH
	info["look"] -= dt
	if info["look"] <= 0.0:
		info["look"] = 0.25
		info["target"] = game.pickups.nearest_token(at.x, at.y, EAT_REACH) if hungry else -1
	var target: int = info["target"]
	if target >= 0 and game.pickups.alive[target] == 1:
		_toward(slot, Vector2(game.pickups.px[target], game.pickups.py[target]), e.speed[slot])
	else:
		_toward(slot, _chase(slot), e.speed[slot])
	if not hungry:
		return
	var eaten := game.pickups.eat(at.x, at.y, e.radius[slot] + 6.0)
	if eaten > 0.0:
		_grow(slot, info, eaten)
		if float(info["stomach"]) >= STOMACH:
			_say(slot, "eater_full")
		elif game.rng.randf() < 0.15:
			_say(slot, "eater_eat")


func _grow(slot: int, info: Dictionary, eaten: float) -> void:
	var e := game.enemies
	info["stomach"] = float(info.get("stomach", 0.0)) + eaten
	e.xp[slot] += eaten
	e.hp[slot] += eaten * 2.5
	e.hp_max[slot] += eaten * 2.5
	var grow := 1.0 + minf(float(info["stomach"]), STOMACH) / STOMACH * 0.6
	e.sprites[slot].scale = Vector2.ONE * float(info["base"]) * grow
	e.radius[slot] = float(info["radius"]) * grow


## Synergie-Zwillinge: laufen beide auf die Figur zu, verschieden schnell; verbunden heilen sie sich.
## Kommen sie zusammen, freut sich der blaue, werden sie getrennt, beschwert sich der rote.
func _twin(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var partner: int = info["partner"]
	if partner >= 0 and e.is_alive(partner):
		_toward(slot, _chase(slot), e.speed[slot])
		var now := linked(slot)
		if now:
			e.hp[slot] = minf(e.hp_max[slot], e.hp[slot] + e.hp_max[slot] * LINKED_REGEN * dt)
		info["quiet"] -= dt
		if now != info["was_linked"] and info["quiet"] <= 0.0 and e.kind[slot] == EnemyTypes.TWIN_BLUE:
			info["quiet"] = 4.0
			if now:
				_say(slot, "twins_linked")
			else:
				_say(partner, "twins_split")
		info["was_linked"] = now
	else:
		if not info["alone"]:
			info["alone"] = true
			e.speed[slot] *= 1.25
			_say(slot, "twin_alone")
		_toward(slot, _chase(slot), e.speed[slot])


## Golden-Parachute-CEO: ab halbem Leben am Fallschirm davon; zu weit weg oder zu spät: entkommen.
func _ceo(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if not info["fleeing"] and e.hp[slot] < e.hp_max[slot] * 0.5:
		info["fleeing"] = true
		game.announce(Lang.t("Er springt ab! Hinterher!"))
		_say(slot, "ceo_flee")
	if not info["fleeing"]:
		_toward(slot, _chase(slot), e.speed[slot])
		return
	info["chatter"] -= dt
	if info["chatter"] <= 0.0:
		info["chatter"] = 3.5
		_say(slot, "ceo_flying")
	var away := at - game.nearest_player(at).position
	var target := at + (away.normalized() if away.length() > 1.0 else Vector2.RIGHT) * 100.0
	_toward(slot, target, FLEE_SPEED)
	e.lift[slot] = 6.0 + sin(float(info["time"]) * 3.0) * 2.0
	info["left"] -= dt
	if info["left"] <= 0.0 or away.length() > ESCAPE:
		game.announce(Lang.t("Abgesprungen. Die Abfindung ist weg."))
		e.remove(slot)
		state.erase(slot)


## Die Heuschrecke: läuft, duckt sich, springt auf den Platz, wo die Figur gleich sein wird,
## Druckwelle bei der Landung; frisst Tokens und Snackautomaten, spuckt regelmäßig Analysten.
func _locust(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	info["brood"] -= dt
	if info["brood"] <= 0.0:
		info["brood"] = BROOD_EVERY
		for k in BROOD:
			var spot := at + Vector2.from_angle(TAU * k / BROOD) * 30.0
			game.enemies.spawn(EnemyTypes.MINI, spot.x, spot.y, game.spawner.hp_scale())
		if game.rng.randf() < 0.6:
			_say(slot, "locust_brood")
	if not info["low"] and e.hp[slot] < e.hp_max[slot] * 0.25:
		info["low"] = true
		_say(slot, "locust_low")
	info["left"] -= dt
	match info["phase"]:
		"walk":
			_toward(slot, _chase(slot), e.speed[slot])
			_feed(slot, info, at, e.radius[slot] + 8.0)
			if info["left"] <= 0.0:
				info["phase"] = "crouch"
				info["left"] = CROUCH_TIME
				info["from"] = at
				var prey := game.nearest_player(at)
				var aim := prey.position + prey.velocity * 0.5
				var leap := aim - at
				if leap.length() > 220.0:
					aim = at + leap.normalized() * 220.0
				# Mauern: nie in eine Wand springen (nächste freie Stelle)
				aim = game.walls.free_spot(aim)
				info["to"] = aim
				marks.append([aim.x, aim.y, 0.0, 0])
				if game.rng.randf() < 0.4:
					_say(slot, "locust_jump")
		"crouch":
			_toward(slot, at, 0.0)
			if info["left"] <= 0.0:
				info["phase"] = "jump"
				info["left"] = JUMP_TIME
				Sfx.play("whip", 0.6)
		"jump":
			var u := clampf(1.0 - info["left"] / JUMP_TIME, 0.0, 1.0)
			var from: Vector2 = info["from"]
			var to: Vector2 = info["to"]
			var next := from.lerp(to, u)
			e.steer_x[slot] = (next.x - at.x) / maxf(dt, 0.001)
			e.steer_y[slot] = (next.y - at.y) / maxf(dt, 0.001)
			e.lift[slot] = sin(u * PI) * JUMP_HEIGHT
			if info["left"] <= 0.0:
				_land(slot, info, to)
		"land":
			_toward(slot, at, 0.0)
			if info["left"] <= 0.0:
				info["phase"] = "walk"
				info["left"] = WALK_TIME


func _land(slot: int, info: Dictionary, to: Vector2) -> void:
	var e := game.enemies
	e.lift[slot] = 0.0
	e.px[slot] = to.x
	e.py[slot] = to.y
	info["phase"] = "land"
	info["left"] = 0.4
	marks.append([to.x, to.y, 0.0, 1])
	game.shake = maxf(game.shake, 0.3)
	Sfx.play("boom", 1.4, -6.0)
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(to) <= SHOCKWAVE:
			game.hurt_player(SHOCK_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.WAVE)
	_feed(slot, info, to, 40.0)
	if game.rng.randf() < 0.35:
		_say(slot, "locust_land")


## Frisst Tokens und Snackautomaten in Reichweite.
func _feed(slot: int, info: Dictionary, at: Vector2, reach: float) -> void:
	var e := game.enemies
	var eaten := game.pickups.eat(at.x, at.y, reach)
	if eaten > 0.0:
		e.xp[slot] += eaten
	for other in e.query_circle(at.x, at.y, reach):
		if e.flags[other] & EnemyTypes.F_PROP:
			game.effects.poof(e.px[other], e.py[other])
			e.remove(other)


# ---------------------------------------------------------------------------
# Endbosse der anderen Models

## Der Outsourcer: läuft heran, verlagert sich alle paar Sekunden dorthin, wo die Figur gleich ist (das Ziel steht
## vorher am Boden, er selbst bleibt so lange stehen), ruft ein Offshore-Team aus externen Beratern und schaltet
## Bereiche stromlos.
func _outsourcer(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if float(info["warp"]) > 0.0:
		info["warp"] -= dt
		_toward(slot, at, 0.0)
		if float(info["warp"]) <= 0.0:
			_hop(slot, info["to"])
	else:
		_toward(slot, _chase(slot), e.speed[slot])
		info["hop"] -= dt
		if float(info["hop"]) <= 0.0:
			info["hop"] = HOP_EVERY
			var to := _hop_target(at)
			if to != at:
				info["to"] = to
				info["warp"] = HOP_WARN
				marks.append([to.x, to.y, 0.0, MARK_HOP])
				if game.rng.randf() < 0.5:
					_say(slot, "outsourcer_hop")
	info["offshore"] -= dt
	if float(info["offshore"]) <= 0.0:
		info["offshore"] = OFFSHORE_EVERY
		for k in OFFSHORE:
			var spot := at + Vector2.from_angle(TAU * k / OFFSHORE) * 34.0
			e.spawn(OFFSHORE_KIND, spot.x, spot.y, game.spawner.hp_scale())
		Sfx.play("teleport", 1.4, -4.0)
		_say(slot, "outsourcer_offshore")
	info["power"] -= dt
	if float(info["power"]) <= 0.0:
		info["power"] = POWER_EVERY
		if zones.filter(func(zone: Array) -> bool: return int(zone[6]) == ZONE_POWER).size() < POWER_MAX:
			var prey := game.nearest_player(at)
			var middle := prey.position + prey.velocity * 0.5
			zones.append([middle.x, middle.y, POWER_RADIUS, 0.0, POWER_WARN, POWER_TIME, ZONE_POWER, 0, 0.0, false])
			if game.rng.randf() < 0.5:
				_say(slot, "outsourcer_power")


## Wohin die Verlagerung geht: dorthin, wo die nächste Figur bei der Ankunft sein wird (wie der Sprung der
## Heuschrecke); steht dort ein Schrank, irgendwo um die Figur herum; findet sich nichts, bleibt er.
func _hop_target(at: Vector2) -> Vector2:
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * HOP_WARN + Vector2.from_angle(game.rng.randf() * TAU) * game.rng.randf_range(0.0, HOP_SPREAD)
	if not game.obstacles.blocked(aim.x, aim.y, 18.0):
		return aim
	for attempt in 8:
		var spot := prey.position + Vector2.from_angle(game.rng.randf() * TAU) * game.rng.randf_range(HOP_NEAR, HOP_FAR)
		if not game.obstacles.blocked(spot.x, spot.y, 18.0):
			return spot
	return at


func _hop(slot: int, to: Vector2) -> void:
	var e := game.enemies
	game.effects.poof(e.px[slot], e.py[slot])
	e.px[slot] = to.x
	e.py[slot] = to.y
	e.kx[slot] = 0.0
	e.ky[slot] = 0.0
	game.effects.poof(to.x, to.y)
	Sfx.play("teleport")
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(to) <= HOP_REACH:
			game.hurt_player(HOP_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.HOP)


## Der Liquidator: läuft heran, wirft Restposten-Kisten auf die Stelle, wo die Figur gleich ist, und daneben (im
## Dunkeln öfter); macht regelmäßig das Licht aus (Ansage und Flackern vorher, danach kurz Flutlicht).
func _liquidator(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	_toward(slot, _chase(slot), e.speed[slot])
	info["crate"] -= dt
	if float(info["crate"]) <= 0.0:
		info["crate"] = CRATE_EVERY_DARK if dark_phase == LIGHT_DARK else CRATE_EVERY
		var prey := game.nearest_player(at)
		var aim := prey.position + prey.velocity * 0.8
		var side := (aim - at).orthogonal().normalized() if aim.distance_to(at) > 1.0 else Vector2.UP
		for k in CRATES:
			var spot := aim + side * 48.0 * (k - (CRATES - 1) * 0.5) + Vector2.from_angle(game.rng.randf() * TAU) * 8.0
			marks.append([spot.x, spot.y, 0.0, MARK_CRATE])
		Sfx.play("throw", 0.7)
		if game.rng.randf() < 0.35:
			_say(slot, "liquidator_crates")
	if dark_phase == LIGHT_NORMAL:
		info["dark"] -= dt
		# Nur, wo sonst die Notbeleuchtung brennt: Auf einer hellen Karte (Altlasten auf der Steueroase) gäbe es kein Bild
		# für das Dunkel, nur einen unsichtbaren Takt
		if float(info["dark"]) <= 0.0 and game.map.get("dark", false):
			info["dark"] = DARK_EVERY
			dark_phase = LIGHT_WARN
			dark_left = DARK_WARN
			game.announce(Lang.t("Gleich Licht aus!"), true)
			Sfx.play("lights", 1.2)
			_say(slot, "liquidator_dark")


## Eine Kiste platzt: Splitter treffen, wer im Kreis steht; drin waren noch ein paar Tokens.
func _burst(at: Vector2) -> void:
	marks.append([at.x, at.y, 0.0, MARK_BURST])
	game.effects.poof(at.x, at.y)
	game.shake = maxf(game.shake, 0.12)
	Sfx.play("boom", 1.9, -10.0)
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(at) <= CRATE_RADIUS:
			game.hurt_player(CRATE_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.CRATE)
	game.pickups.spawn_token(at.x, at.y, 3.0)


## Licht in der Geisterfabrik: Ansage, Dunkel, Flutlicht, wieder Notbeleuchtung; ohne Liquidator gleich wieder an.
func _light(dt: float, liquidator: bool) -> void:
	if dark_phase == LIGHT_NORMAL:
		return
	if not liquidator:
		dark_phase = LIGHT_NORMAL
		dark_left = 0.0
		return
	dark_left -= dt
	if dark_left > 0.0:
		return
	match dark_phase:
		LIGHT_WARN:
			dark_phase = LIGHT_DARK
			dark_left = DARK_TIME
			Sfx.play("lights", 0.8)
		LIGHT_DARK:
			dark_phase = LIGHT_FLOOD
			dark_left = FLOOD_TIME
			Sfx.play("lights", 1.5)
			game.announce(Lang.t("Licht an!"))
		_:
			dark_phase = LIGHT_NORMAL
			dark_left = 0.0


## Der Aufsichtsrat tritt zusammen: drei Köpfe nebeneinander, der Vorsitzende in der Mitte. Liefert ihre Plätze.
func convene(x: float, y: float, hp_scale: float) -> PackedInt32Array:
	var places := [Vector2.ZERO, Vector2(-32.0, -6.0), Vector2(32.0, -6.0)]
	var slots := PackedInt32Array()
	for k in BOARD.size():
		var slot := game.enemies.spawn(BOARD[k], x + places[k].x, y + places[k].y, hp_scale)
		if slot >= 0:
			slots.append(slot)
	board_hint = true
	return slots


## Sitzt noch ein Kopf des Aufsichtsrats?
func _board_sits() -> bool:
	for other in state:
		if state[other].has("seat") and game.enemies.is_alive(other):
			return true
	return false


## Ein Kopf des Aufsichtsrats: Der Vorsitzende kommt geradewegs, die beiden anderen von der Seite, bis sie nahe sind.
func _board_member(slot: int, info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var aim := _chase(slot)
	var seat: int = info["seat"]
	var off := aim - at
	if seat != 0 and off.length() > FLANK_GAP:
		aim += off.orthogonal().normalized() * FLANK_SIDE * (1.0 if seat == 1 else -1.0)
	_toward(slot, aim, e.speed[slot])


## Feierabend (Game._finish, ab Ebene 2 schon beim Fall des Pflichttermins): Markierungen, Flächen, Investitionsstopp,
## Licht und Zustände der Bosse weg, damit nichts ins Endbild oder in die Überstunden ragt (liegengebliebene
## Restposten-Kisten platzten sonst noch, und ein neuer Gegner auf dem Platz eines alten Bosses hätte dessen Zustand
## geerbt); Pflichttermin und Altlasten sind erledigt.
func clear() -> void:
	marks.clear()
	zones.clear()
	freezes.clear()
	state.clear()
	reset_duty()
	duty_pending = 0
	legacy_slots.clear()
	legacy_serials.clear()
	phases.clear()
	agents.clear()
	subs.clear()
	hyper.clear()
	mine.clear()
	wal.clear()
	ceo.clear()
	oase.clear()
	holding.clear()
	yacht.clear()
	verse.clear()
	meta.clear()
	hft.clear()
	frontier.clear()
	janitor.clear()
	dark_phase = LIGHT_NORMAL
	dark_left = 0.0
	board_clock = 0.0
	board_hint = false
	queue_redraw()
	if ground != null:
		ground.queue_redraw()


## Takt des Aufsichtsrats: Investitionsstopp ankündigen, dann die Waffe stilllegen, dann wieder frei.
func _board_tick(dt: float) -> void:
	if board_hint:
		# Nach der Ansage des Auftritts (die ist dringend und hätte den Hinweis verdrängt)
		board_hint = false
		game.announce(Lang.t("Alle drei Köpfe zusammen besiegen!"))
	board_clock -= dt
	if board_clock <= 0.0:
		board_clock = FREEZE_EVERY
		_freeze_weapon()
	var k := 0
	while k < freezes.size():
		var entry: Array = freezes[k]
		entry[4] = float(entry[4]) - dt
		if float(entry[4]) <= 0.0:
			if int(entry[3]) == 1:
				entry[3] = 2
				entry[4] = FREEZE_TIME
				Sfx.play("gavel", 0.8)
			else:
				freezes.remove_at(k)
				continue
		k += 1


## Investitionsstopp für die stärkste Waffe der Figur, die dem Aufsichtsrat am nächsten ist (das größte Budget
## trifft es zuerst): Ansage mit dem Namen, Platz blinkt im Hud, danach still.
func _freeze_weapon() -> void:
	var e := game.enemies
	var speaker := -1
	var middle := Vector2.ZERO
	for slot in state:
		if state[slot].has("seat") and e.is_alive(slot):
			speaker = slot
			middle = Vector2(e.px[slot], e.py[slot])
			break
	if speaker < 0:
		return
	var figure := game.nearest_player(middle)
	var weapons := figure.inventory.weapons
	var best := -1
	var free := 0
	for k in weapons.size():
		if freezes.any(func(entry: Array) -> bool: return entry[1] == weapons[k]):
			continue
		free += 1
		if best < 0 or weapons[k].total_damage() > weapons[best].total_damage():
			best = k
	# Nie die letzte Waffe, die noch läuft (früh in der Runde, Tagesauftrag „Nur eine Waffe“): dann kein Stopp
	if best < 0 or free < 2:
		return
	freezes.append([figure.index, weapons[best], best, 1, FREEZE_WARN])
	game.announce_fmt("Investitionsstopp: %s!", [weapon_key(weapons[best])])
	Sfx.play("gavel", 1.2)
	_say(speaker, "board_freeze")


## Deutscher Name einer Waffe (für Ansagen, die der Browser selbst übersetzt).
static func weapon_key(weapon: Weapon) -> String:
	if weapon is Fusion:
		return str(Items.FUSIONS[weapon.id]["name"])
	if weapon.evolved:
		return str(Items.EVOLUTIONS[weapon.display_id()]["name"])
	return str(Items.WEAPONS[weapon.id]["name"])


## Ein tödlicher Treffer (Enemies.hit): Sitzen beim Aufsichtsrat noch andere Köpfe, ist dieser nur abgewählt; er
## verlässt das Feld ohne Beute, sein Stuhl bleibt bis zur Nachwahl leer. Liefert true, wenn er nicht fällt. Fällt
## der letzte Kopf, ist der Aufsichtsrat besiegt (normaler Abschuss mit Belohnung), leere Stühle bleiben leer. Ein Boss
## mit Phasen fällt erst in der letzten, vorher bringt der Treffer die nächste (BossPhases.spare).
func spare(slot: int) -> bool:
	var info: Dictionary = state.get(slot, {})
	# Die Holding: die ersten beiden Schachteln platzen und machen der nächsten Platz
	if info.has("holding") and holding.spare(slot):
		return true
	if info.has("plan"):
		return phases.spare(slot, info)
	if not info.has("seat"):
		return false
	var e := game.enemies
	var others := -1
	for other in state:
		if other != slot and state[other].has("seat") and e.is_alive(other):
			others = other
			break
	if others < 0:
		zones = zones.filter(func(zone: Array) -> bool: return int(zone[6]) != ZONE_SEAT)
		freezes.clear()
		return false
	var at := Vector2(e.px[slot], e.py[slot])
	zones.append([at.x, at.y, SEAT_RADIUS, 0.0, 0.0, REELECT, ZONE_SEAT, int(e.kind[slot]), e.hp_max[slot], false])
	game.effects.poof(at.x, at.y)
	var lines: Array = EnemyTypes.SAYINGS["board_out"]
	game.effects.text(at.x - 24.0, at.y - 30.0, Lang.t(lines[game.rng.randi_range(0, lines.size() - 1)]), Color("#ffd35a"))
	Sfx.play("gavel", 1.5, -4.0)
	e.remove(slot)
	state.erase(slot)
	# Den großen Balken führt ein anderer Kopf weiter
	if e.boss_slot < 0:
		e.boss_slot = others
	return true


## Flächen altern; Stromausfall knackt beim Einschalten, leere Stühle werden nachbesetzt, solange der Aufsichtsrat tagt,
## Flächen der Bosse mit Phasen brennen nach der Vorwarnung und fallen mit ihrem Boss.
func _update_zones(dt: float) -> void:
	var k := 0
	while k < zones.size():
		var zone: Array = zones[k]
		zone[3] = float(zone[3]) + dt
		if int(zone[6]) == ZONE_POWER and not zone[9] and float(zone[3]) >= float(zone[4]):
			zone[9] = true
			Sfx.play("brownout")
		elif int(zone[6]) == ZONE_FIELD:
			var owner := int(zone[7])
			if not game.enemies.is_alive(owner) or game.enemies.serial[owner] != int(zone[11]):
				zones.remove_at(k)
				continue
			if float(zone[3]) >= float(zone[4]):
				_burn(zone, dt)
		if float(zone[3]) <= float(zone[4]) + float(zone[5]):
			k += 1
			continue
		if int(zone[6]) == ZONE_SEAT and _board_sits() and not _reelect(zone):
			# Das Gegnerfeld ist voll: der Stuhl bleibt und es wird in REELECT_RETRY noch einmal versucht (Befund von Codex)
			zone[3] = float(zone[4]) + float(zone[5]) - REELECT_RETRY
			k += 1
			continue
		zones.remove_at(k)


## Der abgewählte Kopf kommt zurück; liefert false, wenn dafür kein Platz im Gegnerfeld frei war.
func _reelect(zone: Array) -> bool:
	var e := game.enemies
	var slot := e.spawn(int(zone[7]), float(zone[0]), float(zone[1]), game.spawner.boss_scale())
	if slot < 0:
		return false
	e.hp[slot] = float(zone[8]) * REELECT_SHARE
	e.hp_max[slot] = float(zone[8])
	# Endboss des Orts (Ebene 1, Konzernzentrale): der Nachgewählte so groß wie die, die noch sitzen
	for other in e.high:
		if other != slot and e.state[other] == Enemies.ALIVE and e.kind[other] in BOARD and e.crowned[other] == 1:
			crown(slot)
			break
	game.effects.poof(float(zone[0]), float(zone[1]))
	Sfx.play("gavel", 0.9)
	game.announce(Lang.t("Kopf nachgewählt!"))
	_say(slot, "board_back")
	return true


## Wie schnell eine Waffe gerade läuft (Game.step): still im Investitionsstopp, halber Takt im stromlosen Bereich.
func weapon_pace(figure: Player, weapon: Weapon) -> float:
	if freezes.is_empty() and zones.is_empty():
		return 1.0
	for entry in freezes:
		if entry[1] == weapon and int(entry[3]) == 2:
			return 0.0
	return POWER_PACE if powerless(figure.position) else 1.0


## Liegt die Stelle in einem stromlosen Bereich (nach der Ankündigung)?
func powerless(p: Vector2) -> bool:
	for zone in zones:
		if int(zone[6]) == ZONE_POWER and float(zone[3]) >= float(zone[4]) \
				and p.distance_squared_to(Vector2(zone[0], zone[1])) < float(zone[2]) * float(zone[2]):
			return true
	return false


## Sammelradius einer Figur (Pickups): im stromlosen Bereich nur aus nächster Nähe.
func magnet(figure: Player) -> float:
	if zones.is_empty() or not powerless(figure.position):
		return figure.magnet
	return minf(figure.magnet, POWER_MAGNET)


## Für die Bots: Wie weit eine Markierung gefährlich ist (0: gar nicht) und wie sehr.
static func mark_reach(kind: int) -> float:
	match kind:
		MARK_LANDING:
			return SHOCKWAVE
		MARK_CRATE:
			return CRATE_RADIUS
		MARK_HOP:
			return HOP_REACH
		MARK_STRIKE:
			return STRIKE_RADIUS
		MARK_LOCKIN:
			return Hyperscaler.LOCK_REACH
	return 0.0


static func mark_threat(kind: int) -> float:
	match kind:
		MARK_LANDING:
			return 40.0
		MARK_CRATE:
			return 30.0
		MARK_HOP:
			return 30.0
		MARK_STRIKE:
			return 30.0
		MARK_LOCKIN:
			return 20.0
	return 0.0


## Für den Autopiloten: Liegt p in einer gefährlichen Markierung, einem stromlosen Bereich oder einer brennenden Fläche
## (auch angekündigt)?
func blocks(p: Vector2) -> bool:
	var reach := Player.RADIUS + 4.0
	for mark in marks:
		var danger := mark_reach(int(mark[3]))
		if danger > 0.0 and p.distance_to(Vector2(mark[0], mark[1])) < danger + reach:
			return true
	for zone in zones:
		var area := int(zone[6])
		if (area == ZONE_POWER or area == ZONE_FIELD) and p.distance_to(Vector2(zone[0], zone[1])) < float(zone[2]) + reach:
			return true
	# Cloud-Campus: aus dem Pitch eines SaaS-Vertrieblers, Gefahren des Hyperscalers; Mining-Halle: Kurslinien, Teppiche
	# und graue Kisten des Krypto-Wals, Würfe des CEO in Leather Jacket
	# Steueroase: Bahnen der Jetskis
	return subs.blocks(p) or hyper.blocks(p) or wal.blocks(p) or ceo.blocks(p) or oase.blocks(p) or holding.blocks(p) \
		or yacht.blocks(p) or meta.blocks(p) or hft.blocks(p) or frontier.blocks(p) or janitor.blocks(p)


## Spielstand (KoopSnapshot, nach den Kartenregeln): Orchestratoren und Subagents, Pitches und Abos, der Hyperscaler.
func encode_extra(b: StreamPeerBuffer, center: Vector2) -> void:
	agents.encode(b, center)
	subs.encode(b)
	hyper.encode(b, center)
	mine.encode(b, center)
	wal.encode(b, center)
	ceo.encode(b, center)
	oase.encode(b, center)
	holding.encode(b, center)
	yacht.encode(b, center)
	meta.encode(b, center)
	hft.encode(b, center)
	frontier.encode(b, center)
	janitor.encode(b, center)


func decode_extra(b: StreamPeerBuffer, center: Vector2) -> void:
	agents.decode(b, center)
	subs.decode(b)
	hyper.decode(b, center)
	mine.decode(b, center)
	wal.decode(b, center)
	ceo.decode(b, center)
	oase.decode(b, center)
	holding.decode(b, center)
	yacht.decode(b, center)
	meta.decode(b, center)
	hft.decode(b, center)
	frontier.decode(b, center)
	janitor.decode(b, center)


## Gibt es ab Ebene 2 gerade etwas, worauf die Bots achten (Cloud-Campus: Orchestratoren, Subagents, Vertriebler, der
## Hyperscaler; Mining-Halle: der Krypto-Wal, der CEO in Leather Jacket)? Auf Ebene 1 immer false, dann rechnen sie nichts
## davon.
func has_campus() -> bool:
	return agents.active() or subs.busy() or hyper.active() or wal.active() or ceo.active() or oase.active() \
		or holding.active() or yacht.active() or meta.active() or hft.active() or frontier.active() or janitor.active()


## Für das Spielermodell (HumanPilot._danger): Gefahr an p in at Sekunden vom Pitch der Vertriebler, vom Hyperscaler, vom
## Krypto-Wal und vom CEO in Leather Jacket.
func campus_danger(p: Vector2, at: float) -> float:
	return subs.danger(p, at) + hyper.danger(p, at) + wal.danger(p, at) + ceo.danger(p, at) + oase.danger(p, at) \
		+ holding.danger(p, at) + yacht.danger(p, at) + meta.danger(p, at) + hft.danger(p, at) \
		+ frontier.danger(p, at) + janitor.danger(p, at)


## Für die Bots: Beute, die kein Token ist, als [Stelle, Wert]: Subagents mit Ergebnis (Agents), goldene Kisten des
## Airdrops (Whale).
func loot_points() -> Array:
	var out: Array = agents.loot_points()
	if not wal.drops.is_empty():
		out.append_array(wal.loot_points())
	return out


## Für die Rundenstatistik (ReactionLog): angekündigte Gefahren des Krypto-Wals und des CEO in Leather Jacket (Whale.threats).
func threats() -> Array:
	var out := wal.threat_list()
	ceo.threats(out)
	oase.threats(out)
	holding.threats(out)
	yacht.threats(out)
	meta.threats(out)
	hft.threats(out)
	frontier.threats(out)
	return out


## Lichtpunkte in der dunklen Halle (Darkness._warnings): [Abstand², Stelle, Radius] vom Krypto-Wal und vom CEO.
func lights(out: Array, view: Rect2, center: Vector2) -> void:
	wal.lights(out, view, center)
	ceo.lights(out, view, center)
	hft.lights(out, view, center)
	frontier.lights(out, view, center)


## Ein gelenkter Gegner fiel (Game.on_kill, auch Geräte wie der Anker): Orchestrator und Subagents (Waisen, Kontext,
## Budget zurück) und der Hyperscaler erfahren davon. Die übrigen haben hier nichts zu tun.
func on_down(slot: int) -> void:
	var info: Dictionary = state.get(slot, BossPhases.NONE)
	if info.has("orch") or info.has("agent"):
		agents.on_down(slot, info)
	elif info.has("hyper"):
		hyper.on_down(slot, info)
	elif info.has("miner"):
		mine.on_down(slot, info)
	elif info.has("wal"):
		wal.on_down(slot, info)
	elif info.has("ceo"):
		ceo.on_down(slot, info)
	elif info.has("adviser") or info.has("jetski"):
		oase.on_down(slot, info)
	elif info.has("holding"):
		holding.on_down(slot, info)
	elif info.has("yacht"):
		yacht.on_down(slot, info)
	elif info.has("avatar_ceo") or info.has("clone"):
		meta.on_down(slot, info)
	elif info.has("hft"):
		hft.on_down(slot, info)
	elif info.has("frontier"):
		frontier.on_down(slot, info)
	elif info.has("janitor"):
		janitor.on_down(slot, info)


## Anteil am Leben für den großen Balken: beim Aufsichtsrat alle Köpfe zusammen (leere Stühle zählen leer), beim
## Krypto-Wal beide Hälften (Whale.share).
func boss_share(slot: int) -> float:
	var e := game.enemies
	# Krypto-Wal: beide Hälften zusammen (gemeinsames Leben)
	if e.kind[slot] == EnemyTypes.WHALE:
		return wal.share(slot)
	if not e.kind[slot] in BOARD:
		return clampf(e.hp[slot] / maxf(e.hp_max[slot], 0.001), 0.0, 1.0)
	var total := 0.0
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.kind[i] in BOARD:
			total += clampf(e.hp[i] / maxf(e.hp_max[i], 0.001), 0.0, 1.0)
	return total / BOARD.size()


## Wie viele Köpfe des Aufsichtsrats gerade sitzen (fürs Hud; im Abbild aus dem Spielstand).
func board_seated() -> int:
	var e := game.enemies
	var count := 0
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.kind[i] in BOARD:
			count += 1
	return count


## Ansage beim Abgang eines Endbosses (Game.on_kill), sonst die des CFO.
static func down_text(kind: int) -> String:
	for key in FINALES:
		var finale: Dictionary = FINALES[key]
		if int(finale["kind"]) == kind or (key == "board" and kind in BOARD) or (key == "holding" and kind in Holding.BODIES):
			return finale["down"]
	for key in DRAFT_FINALES:
		if int(DRAFT_FINALES[key]["kind"]) == kind:
			return DRAFT_FINALES[key]["down"]
	for key in SECRETS:
		if int(SECRETS[key]["kind"]) == kind:
			return SECRETS[key]["down"]
	return "Der CFO ist raus!"


## Sorte und Ansagen eines Endbosses nach seinem Schlüssel (Maps „finale“), auch der Rohbauten; leer, wenn unbekannt.
static func finale_info(key: String) -> Dictionary:
	return FINALES.get(key, DRAFT_FINALES.get(key, {}))


## Schlüssel des Endbosses (FINALES, DRAFT_FINALES), zu dem ein Körper gehört (alle Köpfe des Aufsichtsrats, alle
## Schachteln der Holding); leer bei anderen.
static func finale_key(kind: int) -> String:
	for key in FINALES:
		if int(FINALES[key]["kind"]) == kind or (key == "board" and kind in BOARD) or (key == "holding" and kind in Holding.BODIES):
			return key
	for key in DRAFT_FINALES:
		if int(DRAFT_FINALES[key]["kind"]) == kind:
			return key
	return ""


## Endboss des Orts (Pflichttermin um 17 Uhr über join_duty, auf Ebene 1 der eigene um 16 Uhr über Spawner): großes Bild
## und Körper aus EnemyTypes „finale“ (Enemies.crown; Basis für Wachsen und Pumpen im Zustand nachgezogen), beim ersten
## Körper der Runde der Auftritt (BossShow). Altlasten und Zwischenbosse kommen hier nie durch.
func crown(slot: int) -> void:
	var e := game.enemies
	if e.crowned[slot] == 1:
		return
	if e.crown(slot) and state.has(slot):
		var info: Dictionary = state[slot]
		info["base"] = e.sprites[slot].scale.x
		info["radius"] = e.radius[slot]
	game.show.arrive(slot)


# ---------------------------------------------------------------------------
# Pflichttermin und Altlasten (ab Ebene 2)

## Ein Körper des Pflichttermins um 17 Uhr (Spawner, Ereignis „duty“), auch ein Nachfolger, den ein Boss ruft (etwa
## die nächste Schachtel der Holding); ein angemeldeter (hold_duty) ist damit da.
func join_duty(slot: int) -> void:
	duty_slots.append(slot)
	duty_serials.append(game.enemies.serial[slot])
	if duty_pending > 0:
		duty_pending -= 1
	crown(slot)


## Ein Boss des Pflichttermins bringt gleich einen Nachfolger, aber erst später (nicht im selben Schritt): vorher
## anmelden, sonst gälte der Pflichttermin beim Tod des Vorgängers als erledigt (Game._check_duty). join_duty hebt es auf.
func hold_duty() -> void:
	duty_pending += 1


## Gehört der Körper auf diesem Platz zum Pflichttermin (auch im Augenblick seines Todes)?
func is_duty(slot: int) -> bool:
	var serial := game.enemies.serial[slot]
	for k in duty_slots.size():
		if duty_slots[k] == slot and duty_serials[k] == serial:
			return true
	return false


## Den Pflichttermin vergessen (alle Körper, gefallene mitgezählt): beim Feierabend (clear) und wenn er ohne Fall vom
## Feld ging und neu gerufen wird (Spawner.recall_duty).
func reset_duty() -> void:
	duty_slots.clear()
	duty_serials.clear()
	duty_fallen = 0


## Ist der Pflichttermin schon gekommen?
func duty_began() -> bool:
	return not duty_slots.is_empty()


## Steht noch ein Körper des Pflichttermins?
func duty_standing() -> bool:
	return duty_slot() >= 0


## Platz des ersten Körpers des Pflichttermins, der noch steht, sonst −1.
func duty_slot() -> int:
	var e := game.enemies
	for k in duty_slots.size():
		var slot := duty_slots[k]
		if e.is_alive(slot) and e.serial[slot] == duty_serials[k]:
			return slot
	return -1


## Für die Bots: Richtung zum Pflichttermin, wenn er weiter weg ist als near; ohne ihn oder nah genug null. Beim
## Krypto-Wal der Körper, der gerade dumpt (im Pump weg, wenn er zu nahe ist).
func duty_target(p: Vector2, near: float) -> Vector2:
	var slot := duty_slot()
	if slot < 0:
		return Vector2.ZERO
	# Krypto-Wal: zu dem, der gerade dumpt; im Pump Abstand halten (Whale.target)
	if game.enemies.kind[slot] == EnemyTypes.WHALE:
		return wal.target(p, near)
	# Holding: zum Kasten mit dem Sack, zur Briefkastenfirma, dem Fliehenden hinterher (Holding.target)
	if game.enemies.kind[slot] in Holding.BODIES:
		return holding.target(p, near)
	# Hochfrequenzhändler: Abstand zu seinem großen Körper (Hft.target)
	if game.enemies.kind[slot] == EnemyTypes.HFT:
		return hft.target(p, near)
	# Frontier-Modell: Abstand, in der Singularität beim Nachdenken heran (Frontier.target)
	if game.enemies.kind[slot] == EnemyTypes.FRONTIER:
		return frontier.target(p, near)
	var off := Vector2(game.enemies.px[slot], game.enemies.py[slot]) - p
	return off.normalized() if off.length() > near else Vector2.ZERO


## Die Altlasten um 16 Uhr (Spawner._legacy).
func add_legacy(slots: PackedInt32Array) -> void:
	for slot in slots:
		legacy_slots.append(slot)
		legacy_serials.append(game.enemies.serial[slot])


## Wessen Leben der große Balken zeigt: der Pflichttermin, sonst der zuletzt gekommene Boss, sonst eine Altlast, die noch
## steht (sonst verschwände er, solange die zweite noch lebt); −1 ohne. Auf Ebene 1 immer Enemies.boss_slot, im Abbild
## der Balken vom Server.
func bar_slot() -> int:
	var e := game.enemies
	if game.replica:
		return e.boss_slot
	var slot := duty_slot()
	if slot >= 0:
		return slot
	if e.boss_slot >= 0:
		return e.boss_slot
	for k in legacy_slots.size():
		var other := legacy_slots[k]
		if e.is_alive(other) and e.serial[other] == legacy_serials[k]:
			return other
	return -1


# ---------------------------------------------------------------------------
# Einschläge und Flächen der Bosse mit Phasen (BossPhases)

## Ein Einschlag: Wer im Kreis steht, wird getroffen; danach blitzt die Stelle kurz auf.
func _strike(mark: Array) -> void:
	var at := Vector2(mark[0], mark[1])
	marks.append([at.x, at.y, 0.0, MARK_FLASH])
	game.shake = maxf(game.shake, 0.12)
	Sfx.play("boom", 1.6, -8.0)
	var damage := float(mark[4]) if mark.size() > 4 else 0.0
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(at) <= STRIKE_RADIUS:
			game.hurt_player(damage * game.spawner.power_scale(), figure, Game.Hurt.STRIKE)


## Eine Fläche brennt: beim ersten Mal ein Ton, dann alle FIELD_TICK Sekunden Schaden für alle darin.
func _burn(zone: Array, dt: float) -> void:
	if not zone[9]:
		zone[9] = true
		zone[10] = FIELD_TICK
		Sfx.play("lights", 0.7)
	zone[10] = float(zone[10]) - dt
	if float(zone[10]) > 0.0:
		return
	zone[10] = float(zone[10]) + FIELD_TICK
	var at := Vector2(zone[0], zone[1])
	var r := float(zone[2])
	for figure in game.players:
		if not figure.downed and figure.position.distance_squared_to(at) < r * r:
			game.hurt_player(float(zone[8]) * FIELD_TICK * game.spawner.power_scale(), figure, Game.Hurt.FIELD)


## Bänder als [von, nach, Art]: verbundene Zwillinge [blau, rot, 0], auf dem Cloud-Campus die Fäden der Subagents
## [Orchestrator, Subagent, 1 + Auftrag, auf dem Rückweg + 4] (Agents.threads); im Abbild vom Server.
func beams() -> Array:
	if game.replica:
		return replica_beams
	var out: Array = []
	for slot in state:
		var info: Dictionary = state[slot]
		if info["kind"] == EnemyTypes.TWIN_BLUE and linked(slot):
			out.append([slot, info["partner"], 0])
	out.append_array(agents.threads())
	oase.threads(out)
	return out


## CEOs am Fallschirm; im Abbild vom Server.
func chutes() -> PackedInt32Array:
	if game.replica:
		return replica_chutes
	var out := PackedInt32Array()
	for slot in state:
		if state[slot]["kind"] == EnemyTypes.CEO and state[slot].get("fleeing", false):
			out.append(slot)
	return out


## Balken in Gold: nimmt gerade nur halben Schaden (verbundene Zwillinge).
func shielded(slot: int) -> bool:
	if game.replica:
		return game.enemies.shield[slot] == 1
	return damage_factor(slot) < 1.0


## Im Abbild: Markierungen, Flächen, Licht und Investitionsstopp altern zwischen den Spielständen weiter.
func replica_frame(dt: float) -> void:
	for mark in marks:
		mark[2] += dt
	for zone in zones:
		zone[3] = float(zone[3]) + dt
	dark_left = maxf(0.0, dark_left - dt)
	for entry in freezes:
		entry[4] = maxf(0.0, float(entry[4]) - dt)
	agents.replica_frame(dt)
	subs.replica_frame(dt)
	hyper.replica_frame(dt)
	mine.replica_frame(dt)
	wal.replica_frame(dt)
	ceo.replica_frame(dt)
	oase.replica_frame(dt)
	holding.replica_frame(dt)
	yacht.replica_frame(dt)
	meta.replica_frame(dt)
	hft.replica_frame(dt)
	frontier.replica_frame(dt)
	janitor.replica_frame(dt)
	queue_redraw()
	ground.queue_redraw()


func _draw() -> void:
	var e := game.enemies
	# Band zwischen verbundenen Zwillingen
	var pulse := 0.6 + 0.4 * sin(game.time * 8.0)
	for pair in beams():
		if int(pair[2]) != 0:
			continue
		var a := Vector2(e.px[pair[0]], e.py[pair[0]] - 10.0)
		var b := Vector2(e.px[pair[1]], e.py[pair[1]] - 10.0)
		draw_line(a, b, Color(1.0, 0.85, 0.3, 0.35 * pulse), 5.0)
		draw_line(a, b, Color(1.0, 0.95, 0.6, 0.9 * pulse), 1.5)
	# Fallschirm des CEO
	var flying := chutes()
	for slot in flying:
		var top := Vector2(e.px[slot], e.py[slot] - e.lift[slot] - 34.0)
		var canopy := PackedVector2Array()
		for k in 13:
			canopy.append(top + Vector2.from_angle(PI + PI * k / 12.0) * Vector2(18.0, 10.0))
		draw_colored_polygon(canopy, Color(1.0, 0.8, 0.25))
		draw_polyline(canopy, Color(0.55, 0.38, 0.08), 1.0)
		# Schnüre vom Rand des Schirms zu den Schultern, am Kopf vorbei
		var size: float = e.sprites[slot].scale.x
		for side in [-1.0, 1.0]:
			var shoulder := Vector2(e.px[slot] + 5.0 * size * side, e.py[slot] - e.lift[slot] - 2.0 * size)
			draw_line(top + Vector2(17.0 * side, 0.0), shoulder, Color(0.9, 0.9, 0.9, 0.8), 1.0)
	# Landeplätze und Druckwellen, Kisten, Ziel der Verlagerung
	for mark in marks:
		var at := Vector2(mark[0], mark[1])
		var age: float = mark[2]
		match int(mark[3]):
			MARK_LANDING:
				var grow := minf(1.0, age / CROUCH_TIME)
				draw_arc(at, SHOCKWAVE * grow, 0.0, TAU, 32, Color(1.0, 0.3, 0.2, 0.8), 2.0)
				draw_circle(at, SHOCKWAVE * grow, Color(1.0, 0.3, 0.2, 0.12))
			MARK_WAVE:
				var u := minf(1.0, age / 0.4)
				draw_arc(at, SHOCKWAVE * (0.6 + u), 0.0, TAU, 32, Color(1.0, 0.95, 0.7, 1.0 - u), 3.0)
			MARK_CRATE:
				_draw_crate(at, age)
			MARK_BURST:
				var u := minf(1.0, age / 0.4)
				draw_arc(at, CRATE_RADIUS * (0.5 + u * 0.7), 0.0, TAU, 28, Color(1.0, 0.7, 0.3, 1.0 - u), 3.0)
				for k in 6:
					var dir := Vector2.from_angle(TAU * k / 6.0 + 0.4)
					draw_line(at + dir * CRATE_RADIUS * u * 0.6, at + dir * CRATE_RADIUS * (0.4 + u), Color(0.75, 0.55, 0.3, 1.0 - u), 2.0)
			MARK_HOP:
				var u := clampf(age / HOP_WARN, 0.0, 1.0)
				draw_circle(at, HOP_REACH * u, Color(0.3, 0.9, 1.0, 0.16))
				draw_arc(at, HOP_REACH, 0.0, TAU, 32, Color(0.4, 0.95, 1.0, 0.5 + 0.4 * u), 2.0)
				var spin := game.time * 5.0
				for k in 3:
					draw_arc(at, HOP_REACH * 0.6, spin + TAU * k / 3.0, spin + TAU * k / 3.0 + 1.1, 8, Color(0.8, 1.0, 1.0, 0.8), 2.0)
			MARK_STRIKE:
				# Einschlag: rote Fläche wächst bis zum Einschlag, der Ring steht von Anfang an
				var u := clampf(age / STRIKE_WARN, 0.0, 1.0)
				draw_circle(at, STRIKE_RADIUS * u, Color(1.0, 0.2, 0.15, 0.14 + 0.14 * u))
				draw_arc(at, STRIKE_RADIUS, 0.0, TAU, 32, Color(1.0, 0.3, 0.2, 0.55 + 0.4 * u), 2.0)
			MARK_FLASH:
				var u := minf(1.0, age / float(MARK_LIFE[MARK_FLASH]))
				draw_arc(at, STRIKE_RADIUS * (0.6 + 0.6 * u), 0.0, TAU, 32, Color(1.0, 0.85, 0.6, 1.0 - u), 3.0)
			MARK_LOCKIN:
				# Stecker des Vendor Lock-in: der Ring zieht sich zusammen, der Stecker fällt von oben
				var u := clampf(age / Hyperscaler.LOCK_WARN, 0.0, 1.0)
				draw_circle(at, Hyperscaler.LOCK_REACH, Color(0.3, 0.8, 1.0, 0.16 + 0.16 * u))
				draw_arc(at, Hyperscaler.LOCK_REACH, 0.0, TAU, 28, Color(0.55, 0.95, 1.0, 0.95), 2.0)
				draw_arc(at, Hyperscaler.LOCK_REACH * (1.4 - 0.4 * u), 0.0, TAU, 28, Color(0.4, 0.9, 1.0, 0.4 + 0.5 * u), 2.0)
				var drop := (1.0 - u) * (1.0 - u) * 60.0
				draw_texture_rect_region(Hazards.TEXTURE, Rect2(at.x - 8.0, at.y - 12.0 - drop, 16.0, 16.0), Hazards.pic(Hazards.PIC_PLUG))
	# Cloud-Campus: Fäden, Aufträge und Kontext, Abos, Hyperscaler
	agents.draw(self)
	subs.draw(self)
	hyper.draw(self)
	mine.draw(self)
	wal.draw(self)
	ceo.draw(self)
	oase.draw(self)
	holding.draw(self)
	yacht.draw(self)
	verse.draw(self)
	meta.draw(self)
	hft.draw(self)
	frontier.draw(self)
	# Lebensbalken über Unterbossen (der Endboss hat den großen unten; beim Aufsichtsrat hat jeder Kopf einen eigenen,
	# auf dem Cloud-Campus auch die Replikate des Hyperscalers und der Anker). Felder lokal: die Schleife läuft je Bild
	# über alle Plätze; die Köpfe des Aufsichtsrats sind Bosse
	var state_of := e.state
	var flags := e.flags
	var kinds := e.kind
	for slot in e.high:
		var f := flags[slot]
		# Die meisten (gewöhnliche Finance Bros) gleich weiter; Replikate und Anker sind gelenkt
		if state_of[slot] != Enemies.ALIVE or not (f & (EnemyTypes.F_ELITE | EnemyTypes.F_BOSS | EnemyTypes.F_STEERED)):
			continue
		var kind := kinds[slot]
		if not (f & (EnemyTypes.F_ELITE | EnemyTypes.F_GADGET) or kind in BOARD or kind == EnemyTypes.REPLICA or kind == EnemyTypes.WHALE):
			continue
		# Die Briefkästen der Holding haben keinen eigenen Balken (ihr Schaden geht an die Holding)
		if kind == EnemyTypes.MAILBOX:
			continue
		# Der Krypto-Wal hat erst nach dem Halving eigene kleine Balken (je Hälfte)
		if kind == EnemyTypes.WHALE and not wal.is_half(slot):
			continue
		var share := clampf(e.hp[slot] / e.hp_max[slot], 0.0, 1.0)
		var top := Vector2(e.px[slot] - 12.0, e.py[slot] - e.lift[slot] - e.head(slot))
		if slot in flying:
			top.y -= 14.0  # über dem Fallschirm
		draw_rect(Rect2(top - Vector2(1, 1), Vector2(26, 4)), Color(0.05, 0.04, 0.08, 0.8))
		var color := Color(1.0, 0.85, 0.3) if shielded(slot) else Color(0.95, 0.3, 0.25)
		draw_rect(Rect2(top, Vector2(24.0 * share, 2)), color)


## Restposten-Kiste: fällt im Bogen herab (Schatten und Kreis wachsen), liegt dann blinkend, bis sie platzt.
func _draw_crate(at: Vector2, age: float) -> void:
	var u := clampf(age / CRATE_FLIGHT, 0.0, 1.0)
	var fuse := age > CRATE_FLIGHT
	var blink := fuse and int(age * 12.0) % 2 == 0
	draw_circle(at, CRATE_RADIUS * u, Color(1.0, 0.45, 0.15, 0.1 + (0.12 if blink else 0.0)))
	draw_arc(at, CRATE_RADIUS, 0.0, TAU, 28, Color(1.0, 0.55, 0.2, 0.35 + 0.5 * u), 2.0 if fuse else 1.0)
	draw_set_transform(at + Vector2(0, 2), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0 * (0.4 + 0.6 * u), Color(0.05, 0.04, 0.08, 0.45))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var height := (1.0 - u) * (1.0 - u) * 150.0
	var tint := Color(2.0, 2.0, 2.0) if blink else Color.WHITE
	draw_texture_rect_region(Art.CRATE, Rect2(at.x - 9.0, at.y - 20.0 - height, 18.0, 24.0), Rect2(0, 0, 24, 32), tint)


## Am Boden: stromlose Bereiche (angekündigt mit gelb-schwarzem Rand, dann dunkelblau mit durchgestrichenem Blitz und
## Restzeit) und leere Stühle des Aufsichtsrats (goldener Ring, der bis zur Nachwahl abläuft).
func _draw_ground() -> void:
	var t := game.time
	agents.draw_ground(ground)
	hyper.draw_ground(ground)
	wal.draw_ground(ground)
	ceo.draw_ground(ground)
	oase.draw_ground(ground)
	holding.draw_ground(ground)
	yacht.draw_ground(ground)
	meta.draw_ground(ground)
	hft.draw_ground(ground)
	frontier.draw_ground(ground)
	janitor.draw_ground(ground)
	for zone in zones:
		var at := Vector2(zone[0], float(zone[1]) + Hazards.FLOOR)
		var r: float = zone[2]
		var age: float = zone[3]
		var warn: float = zone[4]
		var life: float = zone[5]
		if int(zone[6]) == ZONE_FIELD:
			_draw_field(at, r, age, warn, life, t)
			continue
		if int(zone[6]) == ZONE_SEAT:
			var rest := clampf(1.0 - age / maxf(life, 0.01), 0.0, 1.0)
			ground.draw_circle(at, r, Color(0.1, 0.08, 0.04, 0.35))
			ground.draw_arc(at, r, -PI * 0.5, -PI * 0.5 + TAU * rest, 24, Color(1.0, 0.82, 0.3, 0.9), 2.0)
			# Stuhl: Lehne, Sitz, Beine
			var gold := Color(1.0, 0.85, 0.4, 0.9)
			ground.draw_rect(Rect2(at + Vector2(-4, -9), Vector2(2, 9)), gold)
			ground.draw_rect(Rect2(at + Vector2(-4, -1), Vector2(8, 2)), gold)
			ground.draw_rect(Rect2(at + Vector2(-4, 1), Vector2(1, 4)), gold)
			ground.draw_rect(Rect2(at + Vector2(3, 1), Vector2(1, 4)), gold)
			continue
		if age < warn:
			var u := age / maxf(warn, 0.01)
			ground.draw_circle(at, r * u, Color(1.0, 0.85, 0.2, 0.1))
			for k in 16:
				var from := TAU * k / 16.0 + t * 0.6
				ground.draw_arc(at, r, from, from + TAU / 32.0, 4, Color(1.0, 0.85, 0.2, 0.5 + 0.4 * u) if k % 2 == 0 else Color(0.1, 0.1, 0.1, 0.7), 2.0)
		else:
			var fade := clampf((warn + life - age) / 0.4, 0.0, 1.0)
			ground.draw_circle(at, r, Color(0.08, 0.1, 0.28, 0.42 * fade))
			ground.draw_arc(at, r, 0.0, TAU, 40, Color(0.45, 0.55, 1.0, 0.7 * fade), 1.0)
			var rest := clampf((warn + life - age) / maxf(life, 0.01), 0.0, 1.0)
			ground.draw_arc(at, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * rest, 32, Color(1.0, 1.0, 1.0, 0.35 * fade), 1.0)
		# Blitz in der Mitte, durchgestrichen, sobald der Strom weg ist
		var bolt := PackedVector2Array()
		for point in LIGHTNING:
			bolt.append(at + point)
		ground.draw_colored_polygon(bolt, Color(1.0, 0.85, 0.2, 0.85))
		if age >= warn:
			ground.draw_line(at + Vector2(-8, -8), at + Vector2(8, 8), Color(1.0, 0.3, 0.25, 0.9), 2.0)


## Brennende Fläche eines Bosses mit Phasen: angekündigt mit rot-schwarz gestricheltem Ring (ein Zeichenaufruf über
## draw_multiline_colors) und wachsender Füllung, dann dunkelrot mit Ring und Restzeit.
func _draw_field(at: Vector2, r: float, age: float, warn: float, life: float, t: float) -> void:
	if age < warn:
		var u := age / maxf(warn, 0.01)
		ground.draw_circle(at, r * u, Color(0.95, 0.15, 0.1, 0.12))
		var count := 24
		_dashes.resize(count * 2)
		_dash_colors.resize(count)
		var spin := t * 0.8
		for k in count:
			var from := TAU * k / count + spin
			_dashes[2 * k] = at + Vector2.from_angle(from) * r
			_dashes[2 * k + 1] = at + Vector2.from_angle(from + TAU / count) * r
			_dash_colors[k] = Color(1.0, 0.25, 0.2, 0.5 + 0.4 * u) if k % 2 == 0 else Color(0.08, 0.05, 0.05, 0.75)
		ground.draw_multiline_colors(_dashes, _dash_colors, 2.0)
		return
	var fade := clampf((warn + life - age) / 0.4, 0.0, 1.0)
	ground.draw_circle(at, r, Color(0.35, 0.04, 0.03, 0.42 * fade))
	ground.draw_arc(at, r, 0.0, TAU, 40, Color(1.0, 0.3, 0.2, 0.75 * fade), 1.0)
	var rest := clampf((warn + life - age) / maxf(life, 0.01), 0.0, 1.0)
	ground.draw_arc(at, r - 3.0, -PI * 0.5, -PI * 0.5 + TAU * rest, 32, Color(1.0, 0.85, 0.7, 0.4 * fade), 1.0)
