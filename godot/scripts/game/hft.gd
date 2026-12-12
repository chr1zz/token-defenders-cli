class_name Hft
extends RefCounted
## Der Hochfrequenzhändler, Endboss des Handelssaals um 17 Uhr (Kartenbaum, Ebene 3; docs/konzept-handelssaal.md): ein
## riesiger Roboter mit acht Monitoren als Kopf, größer als jeder andere Boss (Bild 56 × 64, ×2,6; Körper RADIUS, als
## Riese in Enemies.giants). Er stapft über Pulte und Kurstafeln (F_FLOAT). Vier Phasen (BossPhases, Plan „hft“), gehört
## zu Bosses (hft).
##
## - Phase 1, Front-Running („front“): Er läuft dorthin, wohin die nächste Figur gerade unterwegs ist: zu Tokens und
##   Koffern im Kegel vor ihr (SCOUT, SCOUT_CONE), sonst LEAD vor sie. Ein Geisterbild von ihm steht GHOST_WARN am Ziel
##   (gestrichelter Weg, Ring um das, was er kauft), dann stampft er mit RUN_SPEED hin und kauft alles im Umkreis GRAB weg:
##   Tokens (ihr Wert kommt mit seinen Tokens zurück, wenn er fällt) und gewöhnliche Koffer (fallen mit ihm wieder). Was er
##   schnappt, wird ein Schild (Enemies.guard: so viele Treffer schluckt er ohne Schaden). Wer die Richtung wechselt, kommt
##   zuerst an.
## - Phase 2, Spoofing („spoof“): LANES parallele Bahnen, LANE_WARN angekündigt; echte tragen Stempel (Quadrat mit Haken)
##   entlang der Bahn, Scheinorders nicht. LANE_PULL vor dem Einschlag ziehen sich die Scheinorders zurück (Kreuze,
##   verblassen), die echten schlagen LANE_HOT lang ein (Game.Hurt.SPOOF, je Figur einmal). Dazu weiter Front-Running.
## - Phase 3, Handelsstopp (ab 40 %): Die Arena schrumpft in ARENA_SHRINK von ARENA_FROM auf ein Achteck mit dem
##   Innenradius ARENA_R um die Figur (auf trockenem Land der Pits, center_for); niemand kommt hinaus (fence in
##   Player.moved), die Horde tritt hinter den Rand zurück und greift nicht an (Enemies.halt_*). Er greift mit
##   Orderlinien an („orders“: ORDER_LINES schmale Bahnen quer durch die Arena, ORDER_WARN angekündigt, Game.Hurt.ORDER).
##   Endet nach HALT_TIME (BossPhases.advance, das Leben bleibt) oder sobald die Schwelle der Phase 4 erreicht ist.
## - Phase 4, Margin Call (ab 25 %): Sein Schaden hängt am Marktindex (MarketRule, wirksamer Index samt Glocke): im
##   Bullenmarkt bis MARGIN_BULL mehr, im Bärenmarkt holt er sich Leben zurück („Nachschuss!“, MARGIN_HEAL je Sekunde),
##   höchstens bis zu dem, was er zu Beginn der Phase hatte. Dazu wieder Spoofing und Front-Running.
##
## Die Monitore (Zeilen seines Bildes) wechseln alle MONITOR_TICK zwischen zwei Fassungen der Kurse (weit unter 3 Hz),
## im Handelsstopp zeigen sie Pause-Zeichen, im Bärenmarkt des Margin Call rote Pfeile nach unten.
##
## Bots: blocks und danger zeigen echte Bahnen, Orderlinien und den Weg des Front-Running (Scheinorders kennen sie am
## fehlenden Stempel); threats meldet echte Bahnen und Orderlinien für die Rundenstatistik; target hält Abstand zum
## großen Körper. Online gehen Plätze, Geisterbild, Bahnen, Arena, Schild und Nachschuss mit dem Spielstand.

const FRONT := 0
const SPOOF := 1
const HALT := 2
const MARGIN := 3
## Körper (so in EnemyTypes) und Zeilen des Bildes
const RADIUS := 46.0
const ROW_A := 0
const ROW_B := 1
const ROW_HALT := 2
const ROW_BEAR := 3
const MONITOR_TICK := 0.8
## Front-Running: Geisterbild, Lauf, Suche vor der Figur (Abstand, Kegel als Kosinus), ohne Beute so weit voraus, Umkreis
## des Kaufs, Schild je Wert der Tokens (höchstens SHIELD_TOKENS je Kauf) und je Koffer, zusammen höchstens SHIELD_MAX
## Treffer (Bot-Runden: mit 200 schluckte er im Bullenmarkt fast alles, Phase 1 dauerte 150 s), Wert eines Koffers bei der
## Suche
const GHOST_WARN := 1.3
const RUN_SPEED := 210.0
const RUN_MAX := 2.6
const SCOUT := Vector2(70.0, 320.0)
const SCOUT_CONE := 0.55
const LEAD := 150.0
const GRAB := 60.0
const SHIELD_PER_VALUE := 0.1
const SHIELD_TOKENS := 10
const SHIELD_CHEST := 10
const SHIELD_MAX := 25
const CHEST_WORTH := 60.0
## Spoofing: Bahnen je Angriff, davon echt, Ankündigung, Rückzug der Scheinorders vor dem Einschlag, heiß, Breite,
## Länge, Abstand der Bahnen, Schaden (mal Phase und Spawner.power_scale)
const LANES := 4
const REAL := 2
const LANE_WARN := 1.6
const LANE_PULL := 0.5
const LANE_FADE := 0.35
const LANE_HOT := 0.3
const LANE_WIDTH := 30.0
const LANE_LENGTH := 820.0
const LANE_GAP := 72.0
const LANE_DAMAGE := 14.0
## Handelsstopp: Dauer, Innenradius des Achtecks, Anfang, Schrumpfen; die Horde steht HORDE_GAP hinter dem Rand in einem
## Band von HORDE_BAND und weicht mit HORDE_PACE ihres Tempos zurück
const HALT_TIME := 20.0
const ARENA_R := 180.0
const ARENA_FROM := 300.0
const ARENA_SHRINK := 3.0
const HORDE_GAP := 50.0
const HORDE_BAND := 30.0
const HORDE_PACE := 1.3
## Im Duell steht er so weit (Anteil am Innenradius) jenseits der Mitte, der Figur gegenüber
const DUEL := 0.45
## Orderlinien: Linien je Angriff, Abstand, Breite, Ankündigung, heiß, Schaden
const ORDER_LINES := 3
const ORDER_GAP := 74.0
const ORDER_WIDTH := 22.0
const ORDER_WARN := 1.2
const ORDER_HOT := 0.3
const ORDER_DAMAGE := 14.0
## Margin Call: Mehrschaden im vollen Bullenmarkt, Nachschuss je Sekunde (Anteil am vollen Leben) im vollen Bärenmarkt,
## mindestens dieser Teil davon in jedem Bärenmarkt, Takt der Anzeige
const MARGIN_BULL := 0.6
const MARGIN_HEAL := 0.006
const MARGIN_FLOOR := 0.35
const HEAL_TEXT := 1.5
## Abschreibung: Anteil am vollen Leben, von dem sie ihren Anteil nimmt (Bosses.write_off_base), wie beim Avatar-CEO
const WRITE_OFF := 0.3
## Bots: Rand, Gefahr
const BOT_MARGIN := 6.0
const LANE_DANGER := 9.0
const RUN_DANGER := 7.0
## Felder einer Bahn: Art (Spoofing, Orderlinie) und Zustand (Scheinorder, echt, zurückgezogen)
const KIND_SPOOF := 0
const KIND_ORDER := 1
const FAKE := 0
const LIVE := 1
const PULLED := 2
## Normalen des Achtecks (achsparallel und diagonal)
const NORMALS := [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.70710678, 0.70710678), Vector2(0.70710678, -0.70710678)]
## Farben
const LANE_EDGE := Color(1.0, 0.78, 0.3, 0.95)
const LANE_FILL := Color(1.0, 0.7, 0.2, 0.16)
const LANE_HOT_FILL := Color(1.0, 0.95, 0.8, 0.85)
const ORDER_EDGE := Color(0.45, 0.85, 1.0, 0.95)
const ORDER_FILL := Color(0.4, 0.8, 1.0, 0.16)
const STAMP := Color(0.92, 0.16, 0.2, 0.95)
const ARENA := Color(1.0, 0.82, 0.3, 0.9)
const GHOST := Color(0.7, 0.95, 1.0, 0.42)

var bosses: Bosses
var game: Game
## Bahnen: [x, y, dx, dy, Länge, Breite, Alter, Ankündigung, Schaden, getroffene Figuren (Bits), Nummer, Zustand, Art,
## heiß]
var lanes: Array = []
## Front-Running: läuft gerade (Geisterbild, dann Lauf), Ziel, Alter, unterwegs
var running := false
var run_at := Vector2.ZERO
var run_age := 0.0
var dashing := false
## Handelsstopp: Mitte, Innenradius jetzt (0: keine Arena), Anfangsradius, Alter, Restzeit, Takt der Orderlinien
var arena_at := Vector2.ZERO
var arena_r := 0.0
var arena_from := 0.0
var arena_age := 0.0
var halt_left := 0.0
var order_turn := 0
## Margin Call: Leben zu Beginn der Phase, holt er sich gerade Leben zurück, Anzeige
var margin_hp := 0.0
var healing := false
var heal_clock := 0.0
var heal_sum := 0.0
## Weggekaufte Koffer (fallen mit ihm wieder)
var chests := 0
var serial := 0
## Einmal je Runde die Hinweise
var told_front := false
var told_spoof := false
var told_halt := false
var told_margin := false
## Diese Runde (Tests): Käufe (Wert), Scheinorders zurückgezogen, Nachschuss (Leben), Handelsstopp nach Zeit beendet
var bought := 0.0
var pulled := 0
var healed := 0.0
var timed_out := false
## Im Abbild: Plätze vom Server, Schild
var replica := {}
var replica_guard := 0
var _dashes := PackedVector2Array()
var _marks := PackedVector2Array()
var _crosses := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(_slot: int, info: Dictionary) -> void:
	info["hft"] = true
	info["seen"] = 0


static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


static func _power(info: Dictionary) -> float:
	var run: Dictionary = info.get("plan", BossPhases.NONE)
	if run.is_empty():
		return 1.0
	return float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])


## Platz des Hochfrequenzhändlers, −1 ohne.
func boss() -> int:
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("hft") and game.enemies.is_alive(slot):
			return slot
	if game.replica:
		for slot in replica:
			if game.enemies.is_alive(slot):
				return slot
	return -1


func active() -> bool:
	return boss() >= 0 or not lanes.is_empty() or arena_r > 0.0


## Er stapft zur nächsten Figur; beim Front-Running steht er unter dem Geisterbild still und läuft dann zum Ziel.
func step_boss(slot: int, info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	if running:
		if not dashing:
			bosses.walk(slot, Vector2(e.px[slot], e.py[slot]), 0.0)
			return
		var at := Vector2(e.px[slot], e.py[slot])
		if at.distance_to(run_at) < 10.0 or run_age > GHOST_WARN + RUN_MAX:
			# Nicht angekommen: Er kauft dort, wo er steht, nicht fern am Ziel (Befund von Codex)
			run_at = at
			_grab(slot)
			return
		bosses.walk(slot, run_at, RUN_SPEED)
		return
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot])).position
	if _phase(info) == HALT and arena_r > 0.0:
		# Duell: Er hält sich auf der anderen Seite der Arena und greift mit Orderlinien an (Bot-Runden: drängte er die
		# Figur in der kleinen Arena, war seine Berührung tödlich)
		var away := arena_at - prey
		away = away.normalized() if away.length() > 1.0 else Vector2.UP
		prey = arena_at + away * arena_r * DUEL
	bosses.walk(slot, prey, e.speed[slot])


# ---------------------------------------------------------------------------
# Angriffe (BossPhases über Bosses.attack_<id>)

## Front-Running: das Ziel vor der nächsten Figur suchen, das Geisterbild aufstellen.
func front(slot: int, _info: Dictionary) -> void:
	if running or arena_r > 0.0:
		return
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var dir := prey.velocity.normalized() if prey.velocity.length() > 20.0 else prey.facing.normalized()
	if dir == Vector2.ZERO:
		dir = (prey.position - at).normalized() if prey.position.distance_to(at) > 1.0 else Vector2.RIGHT
	var spot := prey.position + dir * LEAD
	var best := 0.0
	var pk := game.pickups
	for i in pk.high:
		if pk.alive[i] == 0 or pk.pulled[i] == 1:
			continue
		var kind := int(pk.kind[i])
		if kind != Pickups.TOKEN and kind != Pickups.CHEST:
			continue
		var off := Vector2(pk.px[i], pk.py[i]) - prey.position
		var d := off.length()
		if d < SCOUT.x or d > SCOUT.y or off.dot(dir) < SCOUT_CONE * d:
			continue
		var worth := (float(pk.value[i]) if kind == Pickups.TOKEN else CHEST_WORTH) / (1.0 + d / 200.0)
		if worth > best:
			best = worth
			spot = Vector2(pk.px[i], pk.py[i])
	running = true
	dashing = false
	run_at = spot
	run_age = 0.0
	Sfx.play("windup", 0.7)
	if not told_front:
		told_front = true
		game.announce(Lang.t("Front-Running! Sein Geisterbild zeigt, wohin er läuft. Sei schneller."))
	elif game.rng.randf() < 0.35:
		bosses.say(slot, "hft_front")


## Am Ziel: Tokens und Koffer im Umkreis wegkaufen, daraus wird ein Schild.
func _grab(slot: int) -> void:
	running = false
	dashing = false
	var e := game.enemies
	var pk := game.pickups
	var value := pk.eat(run_at.x, run_at.y, GRAB)
	var shield := mini(SHIELD_TOKENS, int(ceilf(value * SHIELD_PER_VALUE)))
	var reach2 := GRAB * GRAB
	for i in pk.high:
		if pk.alive[i] == 1 and int(pk.kind[i]) == Pickups.CHEST and pk.pulled[i] == 0 \
				and Vector2(pk.px[i], pk.py[i]).distance_squared_to(run_at) <= reach2:
			pk.take(i)
			chests += 1
			shield += SHIELD_CHEST
	game.shake = maxf(game.shake, 0.15)
	game.effects.poof(run_at.x, run_at.y)
	if shield <= 0:
		return
	bought += value
	# Was er gefressen hat, kommt mit seinen Tokens zurück (wie bei der Heuschrecke)
	e.xp[slot] += value
	e.guard[slot] = mini(SHIELD_MAX, int(e.guard[slot]) + shield)
	game.effects.text(e.px[slot] - 24.0, e.py[slot] - 150.0, Lang.t("Gekauft!"), Color("#ffd35a"))
	Sfx.play("schild", 0.9)


## Spoofing: LANES parallele Bahnen um die Stelle, wo die nächste Figur gleich ist; REAL davon echt (mit Stempel).
func spoof(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * LANE_WARN * 0.5
	var dir := Vector2.from_angle(float(game.rng.randi_range(0, 3)) * PI * 0.25)
	var across := dir.orthogonal()
	var power := _power(info) * game.spawner.power_scale()
	var order := range(LANES)
	for k in range(LANES - 1, 0, -1):
		var j := game.rng.randi_range(0, k)
		var tmp: int = order[k]
		order[k] = order[j]
		order[j] = tmp
	var jitter := game.rng.randf_range(-0.5, 0.5)
	for k in LANES:
		var middle := aim + across * LANE_GAP * (k - (LANES - 1) * 0.5 + jitter)
		var start := middle - dir * LANE_LENGTH * 0.5
		var real := LIVE if order.find(k) < REAL else FAKE
		serial += 1
		lanes.append([start.x, start.y, dir.x, dir.y, LANE_LENGTH, LANE_WIDTH, 0.0, LANE_WARN, LANE_DAMAGE * power, 0, serial,
			real, KIND_SPOOF, LANE_HOT])
	Sfx.play("windup", 1.1)
	if not told_spoof:
		told_spoof = true
		game.announce(Lang.t("Spoofing! Nur Bahnen mit Stempel sind echt, die anderen zieht er zurück."))
	elif game.rng.randf() < 0.35:
		bosses.say(slot, "hft_spoof")


## Orderlinien im Handelsstopp: ORDER_LINES schmale Bahnen quer durch die Arena, abwechselnd waagerecht und senkrecht.
func orders(slot: int, info: Dictionary) -> void:
	if arena_r <= 0.0:
		return
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
	order_turn += 1
	var dir := Vector2.RIGHT if order_turn % 2 == 0 else Vector2.DOWN
	if order_turn % 3 == 0:
		dir = Vector2(0.70710678, 0.70710678 * (1.0 if game.rng.randf() < 0.5 else -1.0))
	var across := dir.orthogonal()
	var power := _power(info) * game.spawner.power_scale()
	var jitter := game.rng.randf_range(-0.5, 0.5)
	var length := arena_r * 2.4
	# Quer durch die Arena: Mitte der Linie auf der Senkrechten durch die Arenamitte, auf Höhe der Figur
	var side := (prey.position - arena_at).dot(across)
	for k in ORDER_LINES:
		var offset := side + ORDER_GAP * (k - (ORDER_LINES - 1) * 0.5 + jitter)
		var middle := arena_at + across * offset
		var start := middle - dir * length * 0.5
		serial += 1
		lanes.append([start.x, start.y, dir.x, dir.y, length, ORDER_WIDTH, 0.0, ORDER_WARN, ORDER_DAMAGE * power, 0, serial,
			LIVE, KIND_ORDER, ORDER_HOT])
	Sfx.play("whip", 1.2)


# ---------------------------------------------------------------------------
# Je Schritt

func update(dt: float) -> void:
	var slot := boss()
	if slot >= 0 and not game.replica:
		var info: Dictionary = bosses.state[slot]
		var phase := _phase(info)
		if phase != int(info["seen"]):
			_enter(slot, info, int(info["seen"]), phase)
		if running:
			run_age += dt
			if not dashing and run_age >= GHOST_WARN:
				dashing = true
				Sfx.play("charge", 0.8)
		if phase == HALT:
			_halt(slot, dt)
		elif phase == MARGIN:
			_margin(slot, dt)
		_look(slot)
	elif slot < 0 and not game.replica:
		if arena_r > 0.0:
			_end_halt()
		running = false
	_update_lanes(dt)


## Monitore: Kurse in zwei Fassungen (alle MONITOR_TICK), Handelsstopp, Bärenmarkt im Margin Call. Nur mit Bildschirm.
func _look(slot: int) -> void:
	if slot < 0 or (not game.with_hud and not game.replica):
		return
	var e := game.enemies
	var phase := bosses.phases.phase_of(slot).x
	var wanted := ROW_A if int(game.time / MONITOR_TICK) % 2 == 0 else ROW_B
	if phase == HALT:
		wanted = ROW_HALT
	elif phase == MARGIN and game.market != null and game.market.mood() < 0:
		wanted = ROW_BEAR
	if e.row[slot] != wanted:
		e.row[slot] = wanted
		e.shown[slot] = -1


## Neue Phase: Handelsstopp auf- und abbauen, Margin Call merkt sich sein Leben.
func _enter(slot: int, info: Dictionary, from: int, phase: int) -> void:
	info["seen"] = phase
	var e := game.enemies
	if from == HALT:
		_end_halt()
	match phase:
		HALT:
			running = false
			dashing = false
			lanes.clear()
			_begin_halt(slot)
		MARGIN:
			margin_hp = e.hp[slot]
			heal_sum = 0.0
			heal_clock = 0.0
			bosses.say(slot, "hft_margin")
			if not told_margin:
				told_margin = true
				game.announce(Lang.t("Margin Call! Im Bullenmarkt nimmt er mehr Schaden, im Bärenmarkt holt er sich Leben zurück."))


## Handelsstopp: Arena um die Figur auf trockenem Land, die Horde an den Rand.
func _begin_halt(slot: int) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at).position
	arena_at = center_for(prey, game.tide.octagon, true) if game.tide != null else prey
	arena_from = maxf(ARENA_FROM, maxf(prey.distance_to(arena_at), at.distance_to(arena_at)) + 40.0)
	arena_r = arena_from
	arena_age = 0.0
	halt_left = HALT_TIME
	order_turn = 0
	bosses.say(slot, "hft_halt")
	Sfx.play("ding", 0.8)
	game.flash(Color(0.4, 0.6, 1.0, 0.25))
	if not told_halt:
		told_halt = true
		game.announce(Lang.t("Handelsstopp! Duell in der Arena, die Horde wartet am Rand."))
	_apply_halt()


## Mitte der Arena: die Figur, auf Karten mit Flut (Steueroase, Handelssaal) so weit zur Mitte ihres Pits gerückt, dass
## das ganze Achteck auch bei Flut trocken bleibt.
static func center_for(p: Vector2, oct: bool, tide: bool) -> Vector2:
	if not tide:
		return p
	var middle := TideRule.island_of(p)
	var c := p
	var need := -(ARENA_R + RADIUS + TideRule.DEPTH + TideRule.WOBBLE)
	for k in 16:
		if TideRule.shore(c.x, c.y, oct) <= need:
			return c
		c = c.lerp(middle, 0.2)
	return middle


func _halt(slot: int, dt: float) -> void:
	var e := game.enemies
	arena_age += dt
	arena_r = lerpf(arena_from, ARENA_R, clampf(arena_age / ARENA_SHRINK, 0.0, 1.0))
	# Er selbst bleibt auch in der Arena
	var at := Vector2(e.px[slot], e.py[slot])
	var inside := clamp_octagon(at, arena_at, maxf(0.0, arena_r - RADIUS * 0.5))
	e.px[slot] = inside.x
	e.py[slot] = inside.y
	_apply_halt()
	halt_left -= dt
	if halt_left <= 0.0:
		timed_out = true
		_end_halt()
		bosses.phases.advance(slot)


func _apply_halt() -> void:
	var e := game.enemies
	e.halt_x = arena_at.x
	e.halt_y = arena_at.y
	e.halt_r = arena_r + HORDE_GAP


func _end_halt() -> void:
	arena_r = 0.0
	halt_left = 0.0
	game.enemies.halt_r = 0.0
	lanes = lanes.filter(func(lane: Array) -> bool: return int(lane[12]) != KIND_ORDER)


## Margin Call: Im Bärenmarkt Nachschuss bis zum Leben zu Beginn der Phase.
func _margin(slot: int, dt: float) -> void:
	healing = false
	var market := game.market
	if market == null or not game.rules_live():
		return
	var e := game.enemies
	if market.mood() >= 0 or e.hp[slot] >= margin_hp:
		heal_clock = 0.0
		return
	var amount := minf(e.hp_max[slot] * MARGIN_HEAL * maxf(market.bear(), MARGIN_FLOOR) * dt, margin_hp - e.hp[slot])
	e.hp[slot] += amount
	healed += amount
	heal_sum += amount
	healing = true
	heal_clock -= dt
	if heal_clock <= 0.0:
		heal_clock = HEAL_TEXT
		game.effects.text(e.px[slot] - 40.0, e.py[slot] - 160.0, Lang.t("Nachschuss!") + " +" + Fmt.integer(heal_sum),
			Color("#ff6b5e"))
		heal_sum = 0.0


## Bahnen altern; Scheinorders ziehen sich vor dem Einschlag zurück, echte treffen jede Figur darin einmal.
func _update_lanes(dt: float) -> void:
	var k := 0
	while k < lanes.size():
		var lane: Array = lanes[k]
		lane[6] = float(lane[6]) + dt
		var age := float(lane[6])
		var warn := float(lane[7])
		var state := int(lane[11])
		if state == FAKE and age >= warn - LANE_PULL:
			lane[11] = PULLED
			pulled += 1
			state = PULLED
		if state == PULLED and age >= warn - LANE_PULL + LANE_FADE:
			lanes.remove_at(k)
			continue
		if age > warn + float(lane[13]):
			lanes.remove_at(k)
			continue
		if state == LIVE and age >= warn and not game.replica:
			var cause := Game.Hurt.ORDER if int(lane[12]) == KIND_ORDER else Game.Hurt.SPOOF
			for figure in game.players:
				var bit := 1 << figure.index
				if figure.downed or int(lane[9]) & bit:
					continue
				if Hazards.in_lane(lane, figure.position.x, figure.position.y, Player.RADIUS * 0.5):
					lane[9] = int(lane[9]) | bit
					game.hurt_player(float(lane[8]), figure, cause)
		k += 1


## Er fiel: alles weg, die gekauften Koffer fallen wieder.
func on_down(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	lanes.clear()
	running = false
	dashing = false
	if arena_r > 0.0:
		_end_halt()
	for k in chests:
		game.pickups.spawn(Pickups.CHEST, e.px[slot] + game.rng.randf_range(-40.0, 40.0), e.py[slot] + game.rng.randf_range(-30.0, 30.0))
	chests = 0
	bosses.say(slot, "hft_down")


## Margin Call: Schaden nach dem Marktindex (im Bullenmarkt mehr).
func damage_factor(_slot: int, info: Dictionary) -> float:
	if _phase(info) != MARGIN or game.market == null or not game.rules_live():
		return 1.0
	return 1.0 + MARGIN_BULL * game.market.bull()


## Player.moved: Im Handelsstopp kommt niemand aus der Arena (auch im Abbild für die eigene Figur).
func fence(to: Vector2) -> Vector2:
	if arena_r <= 0.0:
		return to
	return clamp_octagon(to, arena_at, maxf(0.0, arena_r - Player.RADIUS))


## p ins Achteck um c mit dem Innenradius r (Abstand der Seiten zur Mitte).
static func clamp_octagon(p: Vector2, c: Vector2, r: float) -> Vector2:
	var q := p - c
	for pass_ in 2:
		for n: Vector2 in NORMALS:
			var d := q.dot(n)
			if d > r:
				q -= n * (d - r)
			elif d < -r:
				q -= n * (d + r)
	return c + q


static func in_octagon(p: Vector2, c: Vector2, r: float) -> bool:
	var q := p - c
	for n: Vector2 in NORMALS:
		if absf(q.dot(n)) > r:
			return false
	return true


## Ecken des Achtecks mit dem Innenradius r.
static func octagon(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var outer := r / cos(PI / 8.0)
	for k in 8:
		out.append(c + Vector2.from_angle(PI / 8.0 + TAU * k / 8.0) * outer)
	return out


## Für die Bots: zum Boss, mit Abstand zu seinem großen Körper.
func target(p: Vector2, near: float) -> Vector2:
	var slot := boss()
	if slot < 0:
		return Vector2.ZERO
	var off := Vector2(game.enemies.px[slot], game.enemies.py[slot]) - p
	return off.normalized() if off.length() > near + RADIUS * 0.5 else Vector2.ZERO


## Für den Autopiloten: echte Bahnen und Orderlinien (auch angekündigt), der Weg des Front-Running.
func blocks(p: Vector2) -> bool:
	var reach := Player.RADIUS + BOT_MARGIN
	for lane in lanes:
		if int(lane[11]) == LIVE and Hazards.in_lane(lane, p.x, p.y, reach):
			return true
	if running:
		var slot := boss()
		if slot >= 0:
			var at := Vector2(game.enemies.px[slot], game.enemies.py[slot])
			var near := Geometry2D.get_closest_point_to_segment(p, at, run_at)
			if p.distance_to(near) < RADIUS + reach:
				return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden.
func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	var reach := Player.RADIUS
	for lane in lanes:
		if int(lane[11]) != LIVE:
			continue
		var left := float(lane[7]) - float(lane[6])
		if at >= left - 0.3 and at <= left + float(lane[13]) and Hazards.in_lane(lane, p.x, p.y, reach):
			total += LANE_DANGER
	if running:
		var slot := boss()
		if slot >= 0:
			var from := Vector2(game.enemies.px[slot], game.enemies.py[slot])
			var near := Geometry2D.get_closest_point_to_segment(p, from, run_at)
			if p.distance_to(near) < RADIUS + reach + 4.0 and at >= GHOST_WARN - run_age - 0.3:
				total += RUN_DANGER
	return total


## Für die Rundenstatistik (ReactionLog, wie AvatarCeo.threats): echte Bahnen und Orderlinien als Linie.
func threats(out: Array) -> void:
	for lane in lanes:
		if int(lane[11]) != LIVE:
			continue
		var start := Vector2(lane[0], lane[1])
		var path := PackedVector2Array([start, start + Vector2(lane[2], lane[3]) * float(lane[4])])
		var kind := ReactionLog.K_ORDER if int(lane[12]) == KIND_ORDER else ReactionLog.K_SPOOF
		var cause := Game.Hurt.ORDER if int(lane[12]) == KIND_ORDER else Game.Hurt.SPOOF
		out.append([int(lane[10]), kind, float(lane[6]), float(lane[7]) - float(lane[6]), cause, Whale.SHAPE_LINE, path,
			float(lane[5]) * 0.5])


## Lichtpunkte, falls er je im Dunkeln steht (Darkness._warnings über Bosses.lights): er selbst groß, Ziel des Laufs.
func lights(out: Array, view: Rect2, center: Vector2) -> void:
	var slot := boss()
	if slot < 0:
		return
	var at := Vector2(game.enemies.px[slot], game.enemies.py[slot] - 40.0)
	if view.has_point(at):
		out.append([at.distance_squared_to(center), at, 110.0])
	if running and view.has_point(run_at):
		out.append([run_at.distance_squared_to(center), run_at, GRAB + 20.0])


# ---------------------------------------------------------------------------
# Bild

## Am Boden: Arena (Achteck mit goldenem Rand), Bahnen (gestrichelt angekündigt, füllen sich, heiß hell; echte mit
## Stempeln, Scheinorders mit Kreuzen, sobald sie sich zurückziehen), Weg und Ring des Front-Running.
func draw_ground(canvas: CanvasItem) -> void:
	if arena_r > 0.0:
		var ring := octagon(arena_at, arena_r)
		canvas.draw_colored_polygon(ring, Color(1.0, 0.85, 0.4, 0.07))
		ring.append(ring[0])
		canvas.draw_polyline(ring, ARENA, 3.0)
	var view := game.view_rect().grow(40.0)
	_dashes.clear()
	_marks.clear()
	_crosses.clear()
	var order_dashes := PackedVector2Array()
	for lane in lanes:
		var start := Vector2(lane[0], lane[1])
		var dir := Vector2(lane[2], lane[3])
		var across := dir.orthogonal() * float(lane[5]) * 0.5
		var length := float(lane[4])
		var age := float(lane[6])
		var warn := float(lane[7])
		var state := int(lane[11])
		var order := int(lane[12]) == KIND_ORDER
		var corners := PackedVector2Array([start + across, start + dir * length + across, start + dir * length - across,
			start - across])
		if state == LIVE and age >= warn:
			canvas.draw_colored_polygon(corners, LANE_HOT_FILL if not order else Color(0.8, 0.95, 1.0, 0.85))
			continue
		var fill := ORDER_FILL if order else LANE_FILL
		var fade := 1.0
		if state == PULLED:
			fade = clampf(1.0 - (age - (warn - LANE_PULL)) / LANE_FADE, 0.0, 1.0)
		fill.a *= (0.4 + 1.2 * clampf(age / warn, 0.0, 1.0)) * fade
		canvas.draw_colored_polygon(corners, fill)
		var into := order_dashes if order else _dashes
		var d := 0.0
		while d < length:
			var a := start + dir * d
			if view.has_point(a):
				for side in [across, -across]:
					into.append(a + side)
					into.append(start + dir * minf(d + 7.0, length) + side)
			d += 12.0
		if order:
			continue
		# Stempel (Quadrat mit Haken) auf echten, Kreuze auf zurückgezogenen Scheinorders, alle 150 Pixel
		var f := 75.0
		while f < length:
			var spot := start + dir * f
			if view.has_point(spot):
				if state == LIVE:
					_stamp(spot)
				elif state == PULLED:
					_cross(spot)
			f += 150.0
	if not _dashes.is_empty():
		canvas.draw_multiline(_dashes, LANE_EDGE, 1.0)
	if not order_dashes.is_empty():
		canvas.draw_multiline(order_dashes, ORDER_EDGE, 1.0)
	if not _marks.is_empty():
		canvas.draw_multiline(_marks, STAMP, 2.0)
	if not _crosses.is_empty():
		canvas.draw_multiline(_crosses, Color(0.9, 0.9, 0.95, 0.8), 2.0)
	# Front-Running: gestrichelter Weg vom Boss zum Ziel, Ring um das, was er kauft
	var slot := boss()
	if running and slot >= 0:
		var from := Vector2(game.enemies.px[slot], game.enemies.py[slot])
		var path := run_at - from
		var length := path.length()
		var dashes := PackedVector2Array()
		if length > 1.0:
			var dir := path / length
			var d := 0.0
			while d < length:
				dashes.append(from + dir * d)
				dashes.append(from + dir * minf(d + 8.0, length))
				d += 16.0
		var count := 20
		for k in count:
			if k % 2 == 0:
				dashes.append(run_at + Vector2.from_angle(TAU * k / count) * GRAB)
				dashes.append(run_at + Vector2.from_angle(TAU * (k + 1) / count) * GRAB)
		canvas.draw_multiline(dashes, GHOST, 2.0)


func _stamp(at: Vector2) -> void:
	var h := 7.0
	var corners := [at + Vector2(-h, -h), at + Vector2(h, -h), at + Vector2(h, h), at + Vector2(-h, h)]
	for k in 4:
		_marks.append(corners[k])
		_marks.append(corners[(k + 1) % 4])
	_marks.append(at + Vector2(-4.0, 0.0))
	_marks.append(at + Vector2(-1.0, 3.0))
	_marks.append(at + Vector2(-1.0, 3.0))
	_marks.append(at + Vector2(4.0, -4.0))


func _cross(at: Vector2) -> void:
	_crosses.append(at + Vector2(-5.0, -5.0))
	_crosses.append(at + Vector2(5.0, 5.0))
	_crosses.append(at + Vector2(5.0, -5.0))
	_crosses.append(at + Vector2(-5.0, 5.0))


## Über der Welt: Geisterbild am Ziel des Front-Running, Schild (goldener Ring, Bildzeichen und Treffer).
func draw(canvas: CanvasItem) -> void:
	var slot := boss()
	if slot < 0:
		return
	var e := game.enemies
	# Maßstab des Körpers (auf dem iPhone kleiner, Enemies.finale_shrink), nicht der Sorte
	var scale := e.sprites[slot].scale.x if e.sprites[slot] != null else float(EnemyTypes.TYPES[EnemyTypes.HFT]["scale"])
	var frame := Vector2(Art.HFT.get_width() / float(Enemies.COLUMNS), Art.HFT.get_height() / 4.0)
	var size := frame * scale
	var offset := float(EnemyTypes.TYPES[EnemyTypes.HFT]["offset"]) * scale
	if running and not dashing:
		var top := run_at + Vector2(-size.x * 0.5, offset - size.y * 0.5)
		canvas.draw_texture_rect_region(Art.HFT, Rect2(top, size), Rect2(0.0, e.row[slot] * frame.y, frame.x, frame.y), GHOST)
	var guard := int(e.guard[slot]) if not game.replica else replica_guard
	if guard > 0:
		var at := Vector2(e.px[slot], e.py[slot] - e.lift[slot] - 20.0)
		canvas.draw_arc(at, RADIUS + 14.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.3, 0.8), 2.0)
		var icon := at + Vector2(-18.0, -RADIUS - 14.0 - 8.0)
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(icon, Vector2(16.0, 16.0)), Hazards.pic(Hazards.PIC_SHIELD))
		var font := Art.bold()
		var label := str(guard)
		canvas.draw_string(font, icon + Vector2(19.0, 13.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(),
			Color(0.05, 0.04, 0.08, 0.9))
		canvas.draw_string(font, icon + Vector2(18.0, 12.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(),
			Color(1.0, 0.88, 0.4))


## Spielstand (KoopSnapshot über Bosses.encode_extra): Plätze, Front-Running, Bahnen, Arena, Schild, Nachschuss.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("hft") and game.enemies.is_alive(slot):
			list.append(slot)
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k]))
	var slot := boss()
	b.put_u8(clampi(int(game.enemies.guard[slot]) if slot >= 0 else 0, 0, 255))
	b.put_u8((1 if running else 0) | (2 if dashing else 0) | (4 if arena_r > 0.0 else 0) | (8 if healing else 0))
	if running:
		b.put_16(clampi(roundi(run_at.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(run_at.y - center.y), -32768, 32767))
		b.put_u8(clampi(roundi(run_age * 50.0), 0, 255))
	if arena_r > 0.0:
		b.put_16(clampi(roundi(arena_at.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(arena_at.y - center.y), -32768, 32767))
		b.put_u16(clampi(roundi(arena_r), 0, 65535))
	b.put_u8(mini(lanes.size(), 255))
	for k in mini(lanes.size(), 255):
		var lane: Array = lanes[k]
		b.put_16(clampi(roundi(float(lane[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(lane[1]) - center.y), -32768, 32767))
		b.put_u8(roundi(fposmod(Vector2(lane[2], lane[3]).angle(), TAU) / TAU * 255.0) % 256)
		b.put_u16(clampi(roundi(float(lane[4])), 0, 65535))
		b.put_u8(clampi(roundi(float(lane[6]) * 100.0), 0, 255))
		b.put_u8(int(lane[11]) | (int(lane[12]) << 2))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		replica[b.get_u16()] = true
	replica_guard = b.get_u8()
	var bits := b.get_u8()
	running = bits & 1 != 0
	dashing = bits & 2 != 0
	healing = bits & 8 != 0
	if running:
		run_at = Vector2(center.x + b.get_16(), center.y + b.get_16())
		run_age = b.get_u8() / 50.0
	if bits & 4:
		arena_at = Vector2(center.x + b.get_16(), center.y + b.get_16())
		arena_r = float(b.get_u16())
	else:
		arena_r = 0.0
	lanes.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var dir := Vector2.from_angle(b.get_u8() / 255.0 * TAU)
		var length := float(b.get_u16())
		var age := b.get_u8() / 100.0
		var code := b.get_u8()
		var order := (code >> 2) & 1 == KIND_ORDER
		lanes.append([x, y, dir.x, dir.y, length, ORDER_WIDTH if order else LANE_WIDTH, age, ORDER_WARN if order else LANE_WARN,
			0.0, 0, 0, code & 3, KIND_ORDER if order else KIND_SPOOF, ORDER_HOT if order else LANE_HOT])


func replica_frame(dt: float) -> void:
	for lane in lanes:
		lane[6] = float(lane[6]) + dt
	if running:
		run_age += dt
	_look(boss())


func clear() -> void:
	lanes.clear()
	running = false
	dashing = false
	replica.clear()
	replica_guard = 0
	healing = false
	if arena_r > 0.0:
		_end_halt()
