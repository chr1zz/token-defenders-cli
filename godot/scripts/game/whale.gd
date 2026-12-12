class_name Whale
extends RefCounted
## Der Krypto-Wal, Endboss der Mining-Halle um 17 Uhr (Kartenbaum, Ebene 2; docs/konzept-mining-halle.md): ein
## riesiger Wal mit Münze (eigenes Krypto-Münzzeichen auf der Flanke), der über dem Boden schwimmt, drei Phasen (BossPhases, Plan „wal“: ab 50 % Halving, ab 25 % Airdrop). Gehört zu Bosses
## (wal) wie Hyperscaler und Mining; Bosses verteilt nur (register, step, update, on_down, damage_factor, attack_kurs,
## attack_rug, attack_airdrop, Zeichnen, Bots, Spielstand).
##
## Alle Phasen:
## - Marktzyklus: PUMP_TIME Pump, DUMP_TIME Dump, immer im Wechsel (cycle je Körper). Im Pump ist er groß, schneller und
##   nimmt PUMP_DAMAGE des Schadens, zu Beginn ruft er einen kleinen Schwarm Krypto-Bros (FOMO); im Dump schrumpft er,
##   wird langsam und nimmt DUMP_DAMAGE. Sein Kurs (price) läuft im Hud als Linie mit und knickt LEAD vor dem Wechsel,
##   dazu der Ton „pump“ oder „dump“.
## - Kurs-Sprint (BossPhases „kurs“): Die gezackte Kurslinie liegt SPRINT_WARN rot am Boden (er steht, act WINDUP), dann
##   läuft er sie ab. Wer im Weg steht, nimmt Schaden (Game.Hurt.COURSE) und wird ein Stück mitgerissen.
## - Rug Pull (BossPhases „rug“): zwei bis drei Teppiche, RUG_WARN später weggezogen. Wer darauf steht, rutscht höchstens
##   RUG_SLIDE weit in die Zugrichtung, nie in ein Hindernis und nie aus dem Bild (slide_end), und nimmt etwas Schaden
##   (Game.Hurt.RUGPULL).
## Ab Phase 2 (Halving): Er teilt sich in zwei Hälften (HALF_SIZE) mit je der Hälfte des Lebens. Beide teilen sich das
## Leben des Pflichttermins (pool): Der große Balken zeigt die Summe, die Schwellen der Phasen gelten für die Summe
## (BossPhases mit „pool“), und Feierabend ist erst, wenn beide fielen (die zweite kommt mit Bosses.join_duty dazu).
## Ihre Kurse laufen um PUMP_TIME versetzt (gegenläufig, soweit es geht): Meist pumpt der eine, wenn der andere dumpt, nur
## in 2 von 14 Sekunden pumpen beide zugleich (8 s Pump und 6 s Dump lassen sich nicht anders verschieben), dumpen beide
## nie zugleich.
## Ab Phase 3 (Airdrop, BossPhases „airdrop“): Kisten an Fallschirmen. Goldene (Schirm und Ring gold) bringen Tokens und
## manchmal eine Pizza, graue (Schirm grau, Ring rot) explodieren bei der Landung (Game.Hurt.AIRDROP).
## Abgang des letzten Körpers: „Das ist nur eine Korrektur!“
##
## Bots: blocks und danger zeigen Kurslinien, Teppiche und graue Kisten, loot_points goldene Kisten, target den Wal, der
## gerade dumpt (im Pump halten sie Abstand). Online gehen Körper, Zyklus, Summe, Kurslinien, Teppiche und Kisten mit dem
## Spielstand (encode/decode); die Rundenstatistik sieht Linien, Teppiche und graue Kisten über threats.

## Marktzyklus: Pump, Dump, so lange vor dem Wechsel knickt der Kurs
const PUMP_TIME := 8.0
const DUMP_TIME := 6.0
const CYCLE := PUMP_TIME + DUMP_TIME
const LEAD := 1.0
## Größe (mal Bild und Körper), Tempo und Schaden im Pump und im Dump; so schnell wächst und schrumpft er (je Sekunde)
const PUMP_SIZE := 1.15
const DUMP_SIZE := 0.85
const SIZE_RATE := 1.5
const PUMP_SPEED := 1.25
const DUMP_SPEED := 0.6
const PUMP_DAMAGE := 0.5
const DUMP_DAMAGE := 2.0
## FOMO: so viele Krypto-Bros zu Beginn jedes Pumps (im Bild), in diesem Abstand
const FOMO := 5
const FOMO_RING := 44.0
## Abschreibung (Waffe): Anteil am vollen Leben, von dem sie ihren Anteil nimmt (Bosses.write_off_base), für den CEO in
## Leather Jacket und den Yacht-Investor; beim Wal selbst nur WHALE_WRITE_OFF (sein Leben ist
## kleiner, damit der Kampf auch ohne Abschreibung zu schaffen ist, mit ihr aber nicht kürzer wird)
const WRITE_OFF := 0.3
const WHALE_WRITE_OFF := 0.15
## Halving: Größe der Hälften, Abstand beim Teilen
const HALF_SIZE := 0.72
const SPLIT_GAP := 46.0
## Fand die Teilung keinen Platz, kommt so viel später der nächste Versuch
const SPLIT_RETRY := 0.5
## Kurs-Sprint: Ankündigung, Tempo, Länge der Linie, wie weit über die Figur hinaus, Zacken (Zahl und Ausschlag), wie
## nahe sein Weg treffen muss, Schaden (mal Spawner.power_scale), wie weit er mitreißt, Prüfabstand gegen Hindernisse
const SPRINT_WARN := 1.0
const SPRINT_SPEED := 300.0
const SPRINT_MIN := 200.0
const SPRINT_MAX := 380.0
const SPRINT_OVERSHOOT := 110.0
const ZIGS := 5
const ZAG := 24.0
const COURSE_REACH := 8.0
const COURSE_DAMAGE := 18.0
const COURSE_DRAG := 60.0
const PROBE := 8.0
## Rug Pull: Ankündigung, Teppich (Breite, Höhe), Rutschweg, wie lange das Rutschen dauert, Schaden, Abstand der
## weiteren Teppiche, Rand zum Bild, so lange zieht der Teppich nach dem Ruck noch ab
const RUG_WARN := 1.2
const RUG_SIZE := Vector2(60.0, 40.0)
const RUG_SLIDE := 180.0
const RUG_TIME := 0.35
const RUG_DAMAGE := 10.0
const RUG_SPREAD := 72.0
const RUG_EDGE := 14.0
const RUG_GONE := 0.45
## Airdrop: Fallzeit, Reichweite der Explosion, Schaden, Anteil goldener Kisten, Beute der goldenen (Tokens, ihr Wert,
## Wahrscheinlichkeit einer Pizza), wo sie landen (Abstand zur Figur), Ausschnitt fürs Schweben
const DROP_TIME := 1.8
const DROP_RADIUS := 32.0
const DROP_DAMAGE := 24.0
const DROP_GOLD := 0.4
const DROP_TOKENS := 6
const DROP_VALUE := 8.0
const DROP_PIZZA := 0.3
const DROP_NEAR := 40.0
const DROP_FAR := 150.0
const DROP_HEIGHT := 150.0
## Sprint (info „sprint“)
const IDLE := 0
const WINDUP := 1
const DASH := 2
## Bots: so nahe bleiben sie im Pump höchstens, Rand um Teppiche und Linien, Gefahr in danger
const PUMP_KEEP := 150.0
const BOT_MARGIN := 10.0
const RUG_DANGER := 6.0
const COURSE_DANGER := 9.0
const DROP_DANGER := 7.0
## Rundenstatistik (ReactionLog): Formen der angekündigten Gefahren in threats
const SHAPE_CIRCLE := 0
const SHAPE_RECT := 1
const SHAPE_LINE := 2
## Münze auf der Flanke (Mitte im Bild relativ zur Bildmitte, Radius; tools/sprites.py WHALE_COIN): glänzt im Pump, matt
## im Dump (draw)
const COIN := Vector2(-3.0, -1.0)
const COIN_R := 5.0
## Dasselbe im großen Bild als Endboss des Orts (whale_gross.png, tools/endbosse.py WHALE_BIG_COIN)
const COIN_BIG := Vector2(-5.0, -1.0)
const COIN_R_BIG := 9.0
## Spielstand: Bits je Körper
const BIT_PUMP := 1
const BIT_HALF := 2
const BIT_WINDUP := 4
const BIT_DASH := 8
const NOBODY := 0xFFFF

var bosses: Bosses
var game: Game
## Teppiche: [x, y, Zugrichtung x, y, Alter, gezogen, Nummer für die Rundenstatistik]
var rugs: Array = []
## Wer gerade rutscht: [Nummer der Figur, von, nach, Zeit, Dauer]
var slides: Array = []
## Kisten im Fall: [x, y, Alter, golden, Nummer für die Rundenstatistik]
var drops: Array = []
## Laufende Nummer für die Gefahren der Rundenstatistik
var serial := 0
## Im Abbild vom Server: Körper (Platz → [Zyklus, Bits]), Anteil des gemeinsamen Lebens, Kurslinien (Platz → [Alter,
## Punkte])
var replica := {}
var _threats: Array = []


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Ein Körper kommt (Bosses.register; die Phasen startet Bosses über „plan“): Zyklus von vorn im Pump, gemeinsames
## Leben (pool) aus seinem vollen Leben, Gruppe ist seine eigene Nummer. Die zweite Hälfte bekommt Gruppe, pool, Phase
## und Zyklus in _split.
func register(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	info["wal"] = true
	info["cycle"] = 0.0
	info["half"] = false
	info["size"] = 1.0
	info["pool"] = e.hp_max[slot]
	info["group"] = e.serial[slot]
	info["seen"] = 0
	info["sprint"] = IDLE
	info["path"] = PackedVector2Array()
	info["seg"] = 0
	info["left"] = 0.0
	info["struck"] = []
	info["line"] = -1


## Pump oder Dump nach der Zeit im Zyklus.
static func pumping(cycle: float) -> bool:
	return fposmod(cycle, CYCLE) < PUMP_TIME


## Steigt der Kurs gerade (ohne Zacken)? Er läuft dem Zyklus LEAD voraus: Er knickt eine Sekunde vor jedem Wechsel.
static func rising(cycle: float) -> bool:
	return fposmod(cycle + LEAD, CYCLE) < PUMP_TIME


## Kurs (0 bis 1) zur Zeit im Zyklus: Er steigt, solange der Pump bald noch läuft, und fällt sonst; er knickt also LEAD
## vor jedem Wechsel. Dazu ein paar feste Zacken, damit es wie ein Börsenchart aussieht.
static func price(cycle: float) -> float:
	var u := fposmod(cycle + LEAD, CYCLE)
	var base := 0.0
	if u < PUMP_TIME:
		base = 0.18 + 0.68 * u / PUMP_TIME
	else:
		base = 0.86 - 0.68 * (u - PUMP_TIME) / DUMP_TIME
	return clampf(base + 0.05 * sin(cycle * 5.3) + 0.03 * sin(cycle * 12.1 + 1.0), 0.0, 1.0)


## Ein Körper je Schritt: Zyklus weiter (Knick, FOMO), Größe nachziehen, dann laufen oder sprinten.
func step(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var before := float(info["cycle"])
	var now := before + dt
	info["cycle"] = fposmod(now, CYCLE)
	_ticks(slot, info, before, now)
	var pump := pumping(now)
	var wanted := (PUMP_SIZE if pump else DUMP_SIZE) * (HALF_SIZE if bool(info["half"]) else 1.0)
	var size := move_toward(float(info["size"]), wanted, SIZE_RATE * dt)
	info["size"] = size
	e.sprites[slot].scale = Vector2.ONE * float(info["base"]) * size
	e.radius[slot] = float(info["radius"]) * size
	var at := Vector2(e.px[slot], e.py[slot])
	if int(info["sprint"]) != IDLE and BossPhases.damage_blocked(info["plan"]):
		_stop(slot, info)
	match int(info["sprint"]):
		WINDUP:
			bosses.walk(slot, at, 0.0)
			info["left"] = float(info["left"]) - dt
			if float(info["left"]) <= 0.0:
				info["sprint"] = DASH
				info["seg"] = 1
				var path: PackedVector2Array = info["path"]
				info["left"] = _length(path) / SPRINT_SPEED + 0.4
				e.act[slot] = Tactics.DASH
				Sfx.play("charge", 1.2)
		DASH:
			_dash(slot, info, dt)
		_:
			var target := game.nearest_player(at).position
			bosses.walk(slot, target, e.speed[slot] * (PUMP_SPEED if pump else DUMP_SPEED))


## Wechsel im Zyklus zwischen before und now (Sekunden seit Beginn, nicht geteilt): Knick LEAD vorher mit Ton, zu Beginn
## des Pumps der FOMO-Schwarm.
func _ticks(slot: int, info: Dictionary, before: float, now: float) -> void:
	var seen := game.seen_rect().has_point(Vector2(game.enemies.px[slot], game.enemies.py[slot]))
	if _crossed(before, now, CYCLE - LEAD):
		if seen:
			Sfx.play("pump")
			if game.rng.randf() < 0.4:
				bosses.say(slot, "wal_pump")
	if _crossed(before, now, PUMP_TIME - LEAD):
		if seen:
			Sfx.play("dump")
			if game.rng.randf() < 0.4:
				bosses.say(slot, "wal_dump")
	if _crossed(before, now, 0.0) and seen and not BossPhases.damage_blocked(info["plan"]):
		_fomo(slot)


## Lag die Stelle mark (im Zyklus) zwischen before und now?
static func _crossed(before: float, now: float, mark: float) -> bool:
	var a := fposmod(before - mark, CYCLE)
	return a + (now - before) >= CYCLE


## FOMO: ein kleiner Schwarm Krypto-Bros um ihn.
func _fomo(slot: int) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var count := FOMO if not bool(bosses.state[slot]["half"]) else (FOMO + 1) / 2
	for k in count:
		var spot := at + Vector2.from_angle(TAU * k / count + game.rng.randf() * 0.5) * FOMO_RING
		e.spawn(EnemyTypes.KRYPTO, spot.x, spot.y, game.spawner.hp_scale())
	game.effects.poof(at.x, at.y)


## Kurs-Sprint (BossPhases „kurs“ über Bosses.attack_kurs): gezackte Linie von ihm über die Stelle, wo die nächste
## Figur nach der Ankündigung ist, ein Stück darüber hinaus; endet vor dem ersten Hindernis. Zu kurz: kein Sprint.
func sprint(slot: int, info: Dictionary) -> void:
	if not info.has("sprint") or int(info["sprint"]) != IDLE:
		return
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var off := prey.position + prey.velocity * SPRINT_WARN - at
	var dir := off.normalized() if off.length() > 1.0 else Vector2.RIGHT
	var length := clampf(off.length() + SPRINT_OVERSHOOT, SPRINT_MIN, SPRINT_MAX)
	var side := dir.orthogonal() * (1.0 if game.rng.randf() < 0.5 else -1.0)
	var path := PackedVector2Array([at])
	var reach := e.radius[slot] * 0.6
	for k in range(1, ZIGS + 1):
		var u := float(k) / ZIGS
		var swing := 0.0 if k == ZIGS else ZAG * (1.0 if k % 2 == 1 else -1.0)
		var spot := at + dir * length * u + side * swing
		if not _clear(path[path.size() - 1], spot, reach):
			break
		path.append(spot)
	if path.size() < 3:
		return
	serial += 1
	info["sprint"] = WINDUP
	info["left"] = SPRINT_WARN
	info["path"] = path
	info["struck"] = []
	info["line"] = serial
	e.act[slot] = Tactics.WINDUP
	Sfx.play("windup", 0.8)
	if game.rng.randf() < 0.4:
		bosses.say(slot, "wal_sprint")


## Ist der Weg von a nach b frei von Hindernissen?
func _clear(a: Vector2, b: Vector2, reach: float) -> bool:
	if not game.obstacles.active():
		return true
	var steps := maxi(1, ceili(a.distance_to(b) / PROBE))
	for k in range(1, steps + 1):
		var p := a.lerp(b, float(k) / steps)
		if game.obstacles.blocked(p.x, p.y, reach):
			return false
	return true


static func _length(path: PackedVector2Array) -> float:
	var total := 0.0
	for k in range(1, path.size()):
		total += path[k - 1].distance_to(path[k])
	return total


## Er läuft die Linie ab; wer ihm dabei in den Weg kommt, wird getroffen und mitgerissen (einmal je Sprint).
func _dash(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var path: PackedVector2Array = info["path"]
	var at := Vector2(e.px[slot], e.py[slot])
	var seg := int(info["seg"])
	while seg < path.size() and at.distance_to(path[seg]) < SPRINT_SPEED * dt + 2.0:
		seg += 1
	info["seg"] = seg
	info["left"] = float(info["left"]) - dt
	if seg >= path.size() or float(info["left"]) <= 0.0:
		_stop(slot, info)
		game.effects.poof(at.x, at.y)
		game.shake = maxf(game.shake, 0.15)
		return
	var dir := (path[seg] - at).normalized()
	e.steer_x[slot] = dir.x * SPRINT_SPEED
	e.steer_y[slot] = dir.y * SPRINT_SPEED
	var struck: Array = info["struck"]
	for figure in game.players:
		if figure.downed or figure.index in struck:
			continue
		if figure.position.distance_to(at) <= e.radius[slot] + Player.RADIUS + COURSE_REACH:
			struck.append(figure.index)
			game.hurt_player(COURSE_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.COURSE, slot)
			_slide(figure, dir, COURSE_DRAG, RUG_TIME * 0.7)
			game.effects.text(figure.position.x - 20.0, figure.position.y - 30.0, Lang.t("Mitgerissen!"), Color("#ff7a5a"))


## Sprint vorbei oder abgebrochen.
func _stop(slot: int, info: Dictionary) -> void:
	info["sprint"] = IDLE
	info["path"] = PackedVector2Array()
	game.enemies.act[slot] = Tactics.CHASE


## Rug Pull (BossPhases „rug“ über Bosses.attack_rug): ein Teppich unter der nächsten Figur, wo sie gleich ist, einer oder
## zwei daneben; Zugrichtung vom Wal weg, etwas gestreut. Nie auf ein Hindernis.
func rug(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * RUG_WARN * 0.5
	var count := 2 + (1 if game.rng.randf() < 0.5 else 0)
	var across := (aim - at).orthogonal().normalized() if aim.distance_to(at) > 1.0 else Vector2.UP
	var placed := 0
	for k in count:
		var spot := aim + across * RUG_SPREAD * (0.0 if k == 0 else (1.0 if k == 1 else -1.0))
		if game.obstacles.active() and game.obstacles.blocked(spot.x, spot.y, RUG_SIZE.y * 0.5):
			continue
		var away := spot - at
		var dir := (away.normalized() if away.length() > 1.0 else Vector2.RIGHT).rotated(game.rng.randf_range(-0.6, 0.6))
		serial += 1
		rugs.append([spot.x, spot.y, dir.x, dir.y, 0.0, false, serial])
		placed += 1
	if placed > 0:
		Sfx.play("windup", 1.2)
		if game.rng.randf() < 0.5:
			bosses.say(slot, "wal_rug")


## Airdrop (BossPhases „airdrop“ über Bosses.attack_airdrop): Kisten am Fallschirm um die nächste Figur, im Bild und
## nicht auf Hindernissen; allein zwei, als Hälfte je eine.
func airdrop(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
	var seen := game.seen_rect().grow(-24.0)
	var count := 1 if bool(info.get("half", false)) else 2
	var dropped := 0
	for k in count:
		for attempt in 8:
			var spot := prey.position + Vector2.from_angle(game.rng.randf() * TAU) * game.rng.randf_range(DROP_NEAR, DROP_FAR)
			if not seen.has_point(spot) or (game.obstacles.active() and game.obstacles.blocked(spot.x, spot.y, 14.0)):
				continue
			serial += 1
			drops.append([spot.x, spot.y, 0.0, game.rng.randf() < DROP_GOLD, serial])
			dropped += 1
			break
	if dropped > 0:
		Sfx.play("fallschirm")
		if game.rng.randf() < 0.3:
			bosses.say(slot, "wal_drop")


## Je Schritt nach dem Verhalten (Bosses.update): Halving beim Eintritt in Phase 2, Teppiche ziehen, Rutschen, Kisten
## landen.
func update(dt: float) -> void:
	for slot in bosses.state.keys():
		var info: Dictionary = bosses.state[slot]
		if not info.has("wal") or not game.enemies.is_alive(slot):
			continue
		var phase := _phase(info)
		if phase == int(info["seen"]):
			continue
		# Als gesehen gilt die Phase erst, wenn die Teilung gelang: Scheitert sie (kein Platz im Feld, nicht einmal ein
		# gewöhnlicher Gegner zum Entfernen), kommt nach SPLIT_RETRY Sekunden der nächste Versuch (Befund von Codex; nicht
		# jeden Schritt, denn jeder Versuch durchsucht das ganze Feld)
		if phase == 1 and not bool(info["half"]) and _bodies(int(info["group"]), slot).is_empty():
			info["retry"] = float(info.get("retry", 0.0)) - dt
			if float(info["retry"]) > 0.0:
				continue
			if not _split(slot, info):
				info["retry"] = SPLIT_RETRY
				continue
		info["seen"] = phase
	_update_rugs(dt)
	_update_slides(dt)
	_update_drops(dt)


static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


## Halving: Der Körper wird zur ersten Hälfte, eine zweite mit derselben Hälfte des Lebens kommt daneben, um PUMP_TIME
## versetzt im Zyklus, mit derselben Phase. Gehörte er zum Pflichttermin, gehört sie auch dazu. Ist das Feld voll, gehen die
## am weitesten entfernten Finance Bros nach Hause. Liefert false, wenn auch dann kein Platz frei war (nichts geändert).
func _split(slot: int, info: Dictionary) -> bool:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var pool := float(info["pool"])
	var half := maxf(1.0, e.hp[slot] * 0.5)
	var dir := Vector2.from_angle(game.rng.randf() * TAU)
	var spot := at + dir * SPLIT_GAP
	if game.obstacles.active() and game.obstacles.blocked(spot.x, spot.y, 18.0):
		spot = at - dir * SPLIT_GAP
	if e.free_slots.is_empty():
		_make_room()
	var other := e.spawn(EnemyTypes.WHALE, spot.x, spot.y, 1.0)
	if other < 0:
		return false
	info["half"] = true
	e.hp[slot] = half
	e.hp_max[slot] = pool * 0.5
	e.hp[other] = half
	e.hp_max[other] = pool * 0.5
	e.speed[other] = e.speed[slot]
	e.power[other] = e.power[slot]
	var twin: Dictionary = bosses.state[other]
	twin["half"] = true
	twin["pool"] = pool
	twin["group"] = info["group"]
	twin["size"] = float(info["size"])
	twin["cycle"] = fposmod(float(info["cycle"]) + PUMP_TIME, CYCLE)
	twin["seen"] = 1
	twin["plan"] = (info["plan"] as Dictionary).duplicate(true)
	if bosses.is_duty(slot):
		bosses.join_duty(other)
	game.effects.poof(at.x, at.y)
	game.effects.poof(spot.x, spot.y)
	game.shake = maxf(game.shake, 0.3)
	Sfx.play("teleport", 0.8)
	bosses.say(slot, "wal_split")
	return true


## Platz für die zweite Hälfte: der am weitesten entfernte gewöhnliche Gegner geht.
func _make_room() -> void:
	var e := game.enemies
	var far := -1
	var best := -1.0
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and not (e.flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_PROP | EnemyTypes.F_STEERED)):
			var d := Vector2(e.px[i], e.py[i]).distance_squared_to(game.focus)
			if d > best:
				best = d
				far = i
	if far >= 0:
		e.remove(far)


## Lebende Körper einer Gruppe (ohne except).
func _bodies(group: int, except: int = -1) -> Array:
	var out: Array = []
	var e := game.enemies
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if slot != except and info.has("wal") and int(info["group"]) == group and e.is_alive(slot):
			out.append(slot)
	return out


## Anteil des gemeinsamen Lebens (großer Balken, Schwellen der Phasen); im Abbild vom Server.
func share(slot: int) -> float:
	if game.replica:
		return float(replica.get("share", 1.0))
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	if not info.has("wal"):
		return 1.0
	var e := game.enemies
	var total := 0.0
	for body in _bodies(int(info["group"])):
		total += maxf(0.0, e.hp[body])
	return clampf(total / maxf(float(info["pool"]), 0.001), 0.0, 1.0)


## BossPhases._enter mit „pool“: Die Summe aller Körper steht danach höchstens auf der Schwelle from (alle Körper im
## gleichen Verhältnis); fiel der Körper gerade (tödlicher Treffer, BossPhases.spare), steht er auf dem Rest bis zur
## Schwelle.
func pool_enter(slot: int, from: float) -> void:
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	var e := game.enemies
	if not info.has("wal"):
		e.hp[slot] = e.hp_max[slot] * from
		return
	var cap := float(info["pool"]) * from
	var others := _bodies(int(info["group"]), slot)
	var rest := 0.0
	for body in others:
		rest += maxf(0.0, e.hp[body])
	var own := maxf(0.0, e.hp[slot])
	if own <= 0.0:
		own = maxf(1.0, cap - rest)
	var total := own + rest
	var factor := cap / total if total > cap else 1.0
	e.hp[slot] = own * factor
	for body in others:
		e.hp[body] = maxf(0.0, e.hp[body]) * factor


## Steht noch ein anderer Körper der Gruppe (dann fällt dieser wirklich, BossPhases.spare)?
func has_peer(slot: int) -> bool:
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	return info.has("wal") and not _bodies(int(info["group"]), slot).is_empty()


## Ist ein anderer Körper der Gruppe schon in Phase k (dann ohne zweite Ansage)?
func peer_in(slot: int, k: int) -> bool:
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	if not info.has("wal"):
		return false
	for body in _bodies(int(info["group"]), slot):
		if _phase(bosses.state[body]) >= k:
			return true
	return false


## Wie viel Schaden er nimmt: im Pump wenig, im Dump viel.
func damage_factor(_slot: int, info: Dictionary) -> float:
	return PUMP_DAMAGE if pumping(float(info["cycle"])) else DUMP_DAMAGE


## Gefallen (Game.on_kill über Bosses.on_down): Fällt der letzte Körper, ist sein Markt weg (Teppiche, Kisten) und er
## sagt seinen letzten Satz.
func on_down(slot: int, info: Dictionary) -> void:
	if not _bodies(int(info["group"]), slot).is_empty():
		return
	rugs.clear()
	drops.clear()
	var e := game.enemies
	bosses.say(slot, "wal_down")
	game.effects.text(e.px[slot] - 60.0, e.py[slot] - 70.0, Lang.t("Das ist nur eine Korrektur!"), Color("#9fe2ff"))


## Teppiche: nach RUG_WARN gezogen, wer darauf steht, rutscht; danach zieht der Teppich ab.
func _update_rugs(dt: float) -> void:
	var k := 0
	while k < rugs.size():
		var entry: Array = rugs[k]
		entry[4] = float(entry[4]) + dt
		if not bool(entry[5]) and float(entry[4]) >= RUG_WARN:
			entry[5] = true
			_pull(entry)
		if float(entry[4]) >= RUG_WARN + RUG_GONE:
			rugs.remove_at(k)
			continue
		k += 1


func _pull(entry: Array) -> void:
	var dir := Vector2(entry[2], entry[3])
	var area := rug_rect(entry)
	var any := false
	for figure in game.players:
		if figure.downed or not area.has_point(figure.position):
			continue
		any = true
		_slide(figure, dir, RUG_SLIDE, RUG_TIME)
		game.hurt_player(RUG_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.RUGPULL)
		game.counters["rugged"] = int(game.counters.get("rugged", 0)) + 1
		game.effects.text(figure.position.x - 24.0, figure.position.y - 32.0, Lang.t("Rug Pull!"), Color("#ff9a3a"))
	if any or game.view_rect().has_point(Vector2(entry[0], entry[1])):
		Sfx.play("teppich")


## Fläche eines Teppichs (achsenparallel um seine Mitte).
static func rug_rect(entry: Array) -> Rect2:
	return Rect2(float(entry[0]) - RUG_SIZE.x * 0.5, float(entry[1]) - RUG_SIZE.y * 0.5, RUG_SIZE.x, RUG_SIZE.y)


## Eine Figur rutscht in Richtung dir, höchstens distance weit (slide_end), in seconds.
func _slide(figure: Player, dir: Vector2, distance: float, seconds: float) -> void:
	var to := slide_end(figure.position, dir, distance)
	if to.distance_to(figure.position) < 1.0:
		return
	for entry in slides:
		if int(entry[0]) == figure.index:
			slides.erase(entry)
			break
	slides.append([figure.index, figure.position, to, 0.0, seconds])


## Wohin eine Figur von from in Richtung dir rutscht: höchstens distance weit, in kleinen Schritten, und nur, solange sie
## nicht in ein Hindernis gerät und im Bild bleibt (mit RUG_EDGE Rand). Kommt sie keinen Schritt weit, bleibt sie.
func slide_end(from: Vector2, dir: Vector2, distance: float) -> Vector2:
	var view := game.view_rect().grow(-RUG_EDGE)
	var unit := dir.normalized()
	var end := from
	var step := 4.0
	var d := step
	while d <= distance + 0.01:
		var p := from + unit * d
		if not view.has_point(p) or (game.obstacles.active() and game.obstacles.blocked(p.x, p.y, Player.RADIUS + 1.0)):
			break
		end = p
		d += step
	return end


## Rutschende Figuren gleiten zum Ziel (am Anfang schnell, dann sanft).
func _update_slides(dt: float) -> void:
	var k := 0
	while k < slides.size():
		var entry: Array = slides[k]
		entry[3] = float(entry[3]) + dt
		var figure := _figure(int(entry[0]))
		var u := clampf(float(entry[3]) / maxf(float(entry[4]), 0.01), 0.0, 1.0)
		if figure == null or figure.downed:
			slides.remove_at(k)
			continue
		var from: Vector2 = entry[1]
		var to: Vector2 = entry[2]
		figure.position = from.lerp(to, 1.0 - (1.0 - u) * (1.0 - u))
		if u >= 1.0:
			slides.remove_at(k)
			continue
		k += 1


## Kisten landen: graue explodieren, goldene bringen Tokens und manchmal eine Pizza.
func _update_drops(dt: float) -> void:
	var k := 0
	while k < drops.size():
		var entry: Array = drops[k]
		entry[2] = float(entry[2]) + dt
		if float(entry[2]) < DROP_TIME:
			k += 1
			continue
		drops.remove_at(k)
		_land(entry)


func _land(entry: Array) -> void:
	var at := Vector2(entry[0], entry[1])
	game.effects.poof(at.x, at.y)
	if bool(entry[3]):
		for n in DROP_TOKENS:
			game.pickups.spawn_token(at.x + game.rng.randf_range(-14.0, 14.0), at.y + game.rng.randf_range(-10.0, 10.0), DROP_VALUE)
		if game.rng.randf() < DROP_PIZZA:
			game.pickups.spawn(Pickups.PIZZA, at.x, at.y)
		Sfx.play("kasse", 1.2)
		return
	bosses.marks.append([at.x, at.y, 0.0, Bosses.MARK_BURST])
	game.shake = maxf(game.shake, 0.15)
	Sfx.play("boom", 1.5, -6.0)
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(at) <= DROP_RADIUS:
			game.hurt_player(DROP_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.AIRDROP)


func _figure(index: int) -> Player:
	return game.players[index] if index >= 0 and index < game.players.size() else null


# ---------------------------------------------------------------------------
# Was Hud, Bots, Bild und Spielstand sehen (am Gerät aus dem Zustand, im Abbild vom Server)

## Körper als [Platz, Zyklus, Hälfte, Sprint, Alter des Sprints (ab Ankündigung), Linie], die Gruppe des großen
## Balkens zuerst.
func bodies() -> Array:
	var out: Array = []
	if game.replica:
		var lines: Dictionary = replica.get("lines", {})
		for slot in replica.get("bodies", {}):
			if not game.enemies.is_alive(slot):
				continue
			var entry: Array = replica["bodies"][slot]
			var bits := int(entry[1])
			var state := WINDUP if bits & BIT_WINDUP else (DASH if bits & BIT_DASH else IDLE)
			var line: Array = lines.get(slot, [0.0, PackedVector2Array()])
			out.append([slot, float(entry[0]), bits & BIT_HALF != 0, state, float(line[0]), line[1]])
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("wal") or not game.enemies.is_alive(slot):
			continue
		var state := int(info["sprint"])
		var age := SPRINT_WARN - float(info["left"]) if state == WINDUP else SPRINT_WARN
		out.append([slot, float(info["cycle"]), bool(info["half"]), state, age, info["path"]])
	return out


## Ist dieser Körper eine Hälfte nach dem Halving (kleiner Balken über ihm)?
func is_half(slot: int) -> bool:
	if game.replica:
		var entry: Array = (replica.get("bodies", {}) as Dictionary).get(slot, [0.0, 0])
		return int(entry[1]) & BIT_HALF != 0
	return bool((bosses.state.get(slot, BossPhases.NONE) as Dictionary).get("half", false))


## Gibt es gerade etwas vom Wal (für die Bots)?
func active() -> bool:
	if not rugs.is_empty() or not drops.is_empty() or not slides.is_empty():
		return true
	if game.replica:
		return not (replica.get("bodies", {}) as Dictionary).is_empty()
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("wal"):
			return true
	return false


## Für die Bots: Richtung zum Wal, der gerade dumpt (oder gleich dumpt), wenn er weiter weg ist als near; dumpt keiner, im
## Pump weg von einem, der näher ist als PUMP_KEEP; sonst null.
func target(p: Vector2, near: float) -> Vector2:
	var e := game.enemies
	var best := Vector2.ZERO
	var best_d := INF
	var close := Vector2.ZERO
	var close_d := INF
	for entry in bodies():
		var slot := int(entry[0])
		var off := Vector2(e.px[slot], e.py[slot]) - p
		var d := off.length()
		var cycle := float(entry[1])
		var dumping := not pumping(cycle) or not pumping(cycle + LEAD * 0.5)
		if dumping and d < best_d:
			best_d = d
			best = off
		elif not dumping and d < close_d:
			close_d = d
			close = off
	if best_d < INF:
		return best / best_d if best_d > near else Vector2.ZERO
	if close_d < PUMP_KEEP and close_d > 0.5:
		return -close / close_d
	return Vector2.ZERO


## Für die Bots: goldene Kisten im Fall als Beute [Stelle, Wert].
func loot_points() -> Array:
	var out: Array = []
	for entry in drops:
		if bool(entry[3]):
			out.append([Vector2(entry[0], entry[1]), 3.0])
	return out


## Für den Autopiloten: Liegt p auf einer angekündigten oder laufenden Kurslinie, auf einem Teppich vor dem Zug oder im
## Landekreis einer grauen Kiste?
func blocks(p: Vector2) -> bool:
	if rugs.is_empty() and drops.is_empty() and not _sprinting():
		return false
	var reach := Player.RADIUS + BOT_MARGIN
	for entry in rugs:
		if not bool(entry[5]) and rug_rect(entry).grow(reach).has_point(p):
			return true
	for entry in drops:
		if not bool(entry[3]) and p.distance_to(Vector2(entry[0], entry[1])) < DROP_RADIUS + reach:
			return true
	var e := game.enemies
	for entry in bodies():
		if int(entry[3]) == IDLE:
			continue
		var path: PackedVector2Array = entry[5]
		var width := e.radius[int(entry[0])] + reach
		if _near_path(p, path, width, int(entry[3]) == DASH):
			return true
	return false


## Läuft gerade ein Kurs-Sprint (angekündigt oder unterwegs)? Ohne Liste, die Bots fragen oft.
func _sprinting() -> bool:
	if game.replica:
		return not (replica.get("lines", {}) as Dictionary).is_empty()
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("wal") and int(info["sprint"]) != IDLE:
			return true
	return false


## Liegt p näher als width an der Linie (beim Lauf nur am Stück, das noch vor ihm liegt)?
func _near_path(p: Vector2, path: PackedVector2Array, width: float, _running: bool) -> bool:
	for k in range(1, path.size()):
		if Geometry2D.get_closest_point_to_segment(p, path[k - 1], path[k]).distance_to(p) < width:
			return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden (Teppich vor dem Zug, Kurslinie bis zum Ende des Laufs, graue Kiste
## kurz vor der Landung).
func danger(p: Vector2, at: float) -> float:
	if rugs.is_empty() and drops.is_empty() and not _sprinting():
		return 0.0
	var total := 0.0
	for entry in rugs:
		if not bool(entry[5]) and at < RUG_WARN - float(entry[4]) + 0.2 and rug_rect(entry).grow(Player.RADIUS).has_point(p):
			total += RUG_DANGER
	for entry in drops:
		if not bool(entry[3]) and at > DROP_TIME - float(entry[2]) - 0.4 and p.distance_to(Vector2(entry[0], entry[1])) < DROP_RADIUS + Player.RADIUS:
			total += DROP_DANGER
	var e := game.enemies
	for entry in bodies():
		if int(entry[3]) == IDLE:
			continue
		var path: PackedVector2Array = entry[5]
		if _near_path(p, path, e.radius[int(entry[0])] + Player.RADIUS + 2.0, int(entry[3]) == DASH):
			total += COURSE_DANGER
	return total


## Für die Rundenstatistik (ReactionLog): angekündigte Gefahren als [Nummer, Art (ReactionLog.K_…), Alter, Zeit bis zum
## Treffer, Ursache (Game.Hurt), Form (SHAPE_…), a, b]: Kurslinien (Linie, Reichweite), Teppiche vor dem Zug (Fläche),
## graue Kisten im Fall (Mitte, Radius).
func threats(out: Array) -> void:
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("wal") or int(info["sprint"]) == IDLE:
			continue
		var path: PackedVector2Array = info["path"]
		var windup := int(info["sprint"]) == WINDUP
		var age := SPRINT_WARN - float(info["left"]) if windup else SPRINT_WARN
		var left := float(info["left"]) + _length(path) / SPRINT_SPEED if windup else float(info["left"])
		out.append([int(info["line"]), ReactionLog.K_COURSE, age, left, Game.Hurt.COURSE, SHAPE_LINE, path,
			game.enemies.radius[slot] + COURSE_REACH])
	for entry in rugs:
		if not bool(entry[5]):
			out.append([int(entry[6]), ReactionLog.K_RUGPULL, float(entry[4]), RUG_WARN - float(entry[4]), Game.Hurt.RUGPULL,
				SHAPE_RECT, rug_rect(entry), 0.0])
	for entry in drops:
		if not bool(entry[3]):
			out.append([int(entry[4]), ReactionLog.K_AIRDROP, float(entry[2]), DROP_TIME - float(entry[2]), Game.Hurt.AIRDROP,
				SHAPE_CIRCLE, Vector2(entry[0], entry[1]), DROP_RADIUS])


## Lichtpunkte in der dunklen Halle (Darkness._warnings): Anfang der Kurslinie, Teppiche und Landeplätze im Fall, dazu
## die Wale selbst, damit man Pump und Dump sieht. Je Eintrag [Abstand², Stelle, Radius].
func lights(out: Array, view: Rect2, center: Vector2) -> void:
	var e := game.enemies
	for entry in bodies():
		var slot := int(entry[0])
		var at := Vector2(e.px[slot], e.py[slot] - 16.0)
		if view.has_point(at):
			out.append([at.distance_squared_to(center), at, 40.0 if not bool(entry[2]) else 30.0])
		if int(entry[3]) != IDLE and (entry[5] as PackedVector2Array).size() > 1:
			var path: PackedVector2Array = entry[5]
			var mid := path[path.size() / 2]
			if view.has_point(mid):
				out.append([mid.distance_squared_to(center), mid, _length(path) * 0.5])
	for entry in rugs:
		var at := Vector2(entry[0], entry[1])
		if view.has_point(at):
			out.append([at.distance_squared_to(center), at, RUG_SIZE.x * 0.6])
	for entry in drops:
		var at := Vector2(entry[0], entry[1])
		if view.has_point(at):
			out.append([at.distance_squared_to(center), at, DROP_RADIUS + 10.0])


## Am Boden (Bosses.ground): Kurslinien (gezackt, rot, in der Ankündigung pulsierend, im Lauf dunkler), Teppiche
## (bei Zug rutschen sie weg und verblassen), Landekreise der Kisten (grau: rot, gold: golden).
func draw_ground(canvas: CanvasItem) -> void:
	var t := game.time
	for entry in bodies():
		if int(entry[3]) == IDLE:
			continue
		var path: PackedVector2Array = entry[5]
		if path.size() < 2:
			continue
		var shifted := PackedVector2Array()
		for point in path:
			shifted.append(point + Vector2(0.0, Hazards.FLOOR))
		var warn := int(entry[3]) == WINDUP
		var u := clampf(float(entry[4]) / SPRINT_WARN, 0.0, 1.0)
		var glow := 0.55 + 0.35 * absf(sin(t * 6.0)) if warn else 0.4
		canvas.draw_polyline(shifted, Color(0.15, 0.02, 0.02, 0.8), 9.0)
		canvas.draw_polyline(shifted, Color(1.0, 0.18, 0.15, glow), 5.0)
		canvas.draw_polyline(shifted, Color(1.0, 0.75, 0.6, glow * (0.4 + 0.6 * u)), 1.0)
		# Pfeilspitze am Ende: wohin er läuft
		var tip := shifted[shifted.size() - 1]
		var back := (shifted[shifted.size() - 2] - tip).normalized() * 10.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip + back.rotated(0.5), tip + back.rotated(-0.5)]),
			Color(1.0, 0.3, 0.2, glow))
	for entry in rugs:
		_draw_rug(canvas, entry, t)
	for entry in drops:
		var at := Vector2(entry[0], float(entry[1]) + Hazards.FLOOR)
		var u := clampf(float(entry[2]) / DROP_TIME, 0.0, 1.0)
		var gold := bool(entry[3])
		var ring := Color(1.0, 0.82, 0.3, 0.9) if gold else Color(1.0, 0.25, 0.2, 0.55 + 0.4 * u)
		canvas.draw_circle(at, DROP_RADIUS * u, Color(ring.r, ring.g, ring.b, 0.12 + 0.1 * u))
		canvas.draw_arc(at, DROP_RADIUS, 0.0, TAU, 28, ring, 2.0)


func _draw_rug(canvas: CanvasItem, entry: Array, t: float) -> void:
	var age := float(entry[4])
	var dir := Vector2(entry[2], entry[3])
	var area := rug_rect(entry)
	var fade := 1.0
	if bool(entry[5]):
		var u := clampf((age - RUG_WARN) / RUG_GONE, 0.0, 1.0)
		area.position += dir * RUG_SLIDE * 0.6 * (1.0 - (1.0 - u) * (1.0 - u))
		fade = 1.0 - u
	area.position.y += Hazards.FLOOR
	var warn := clampf(age / RUG_WARN, 0.0, 1.0)
	# Perserteppich: roter Grund, goldener Rand, dunkles Muster, Fransen an den Schmalseiten
	canvas.draw_rect(area, Color(0.62, 0.12, 0.14, 0.9 * fade))
	canvas.draw_rect(area.grow(-3.0), Color(0.85, 0.62, 0.22, 0.9 * fade), false, 2.0)
	canvas.draw_rect(area.grow(-9.0), Color(0.35, 0.06, 0.1, 0.85 * fade))
	var middle := area.get_center()
	canvas.draw_colored_polygon(PackedVector2Array([middle + Vector2(-8, 0), middle + Vector2(0, -6), middle + Vector2(8, 0),
		middle + Vector2(0, 6)]), Color(0.9, 0.7, 0.3, 0.9 * fade))
	for k in 6:
		var y := area.position.y + 4.0 + k * (area.size.y - 8.0) / 5.0
		canvas.draw_line(Vector2(area.position.x - 3.0, y), Vector2(area.position.x, y), Color(0.95, 0.9, 0.75, fade), 1.0)
		canvas.draw_line(Vector2(area.end.x, y), Vector2(area.end.x + 3.0, y), Color(0.95, 0.9, 0.75, fade), 1.0)
	if not bool(entry[5]):
		# Ankündigung: Pfeil in Zugrichtung, pulsierender Rand
		var pulse := 0.5 + 0.4 * absf(sin(t * 7.0))
		canvas.draw_rect(area.grow(2.0), Color(1.0, 0.55, 0.2, pulse * (0.5 + 0.5 * warn)), false, 2.0)
		var tip := middle + dir * 26.0
		canvas.draw_line(middle + dir * 10.0, tip, Color(1.0, 0.85, 0.5, pulse), 2.0)
		canvas.draw_colored_polygon(PackedVector2Array([tip + dir * 5.0, tip + dir.orthogonal() * 5.0, tip - dir.orthogonal() * 5.0]),
			Color(1.0, 0.85, 0.5, pulse))


## Über allem (Bosses._draw): Die Ankündigungen noch einmal dünn über der Horde (Kurslinie, Rand der Teppiche, Landekreis
## grauer Kisten; am Boden verdeckt sie sonst das Gedränge), dazu die Kisten am Fallschirm (Schirm gold oder grau,
## darunter die Kiste).
func draw(canvas: CanvasItem) -> void:
	var pulse := 0.45 + 0.35 * absf(sin(game.time * 6.0))
	# Münze auf der Flanke: im Pump glänzt sie (Schein und ein funkelndes Token), im Dump wird sie matt
	var e := game.enemies
	for entry in bodies():
		var slot := int(entry[0])
		var sprite: Sprite2D = e.sprites[slot]
		if sprite == null or not sprite.visible:
			continue
		var size := sprite.scale.x
		var big := e.crowned[slot] == 1
		var local := (COIN_BIG if big else COIN) * size
		if sprite.flip_h:
			local.x = -local.x
		var coin := sprite.position + local
		var r := (COIN_R_BIG if big else COIN_R) * size
		if pumping(float(entry[1])):
			var shine := 0.5 + 0.5 * sin(game.time * 5.0 + slot)
			canvas.draw_circle(coin, r * 1.35, Color(1.0, 0.85, 0.35, 0.12 + 0.12 * shine))
			var star := r * (0.7 + 0.3 * shine)
			canvas.draw_texture_rect_region(Art.ITEMS, Rect2(coin + Vector2(-r * 0.9, -r * 1.1) - Vector2(star, star) * 0.5,
				Vector2(star, star)), Art.item_rect("token_l0"))
		else:
			canvas.draw_circle(coin, r, Color(0.1, 0.09, 0.14, 0.5))
	for entry in bodies():
		if int(entry[3]) != WINDUP:
			continue
		var path: PackedVector2Array = entry[5]
		if path.size() >= 2:
			canvas.draw_polyline(path, Color(0.12, 0.02, 0.02, 0.6), 5.0)
			canvas.draw_polyline(path, Color(1.0, 0.22, 0.16, pulse + 0.15), 3.0)
	for entry in rugs:
		if not bool(entry[5]):
			canvas.draw_rect(rug_rect(entry), Color(0.12, 0.05, 0.02, 0.5), false, 3.0)
			canvas.draw_rect(rug_rect(entry), Color(1.0, 0.65, 0.2, pulse + 0.15), false, 1.0)
	for entry in drops:
		if not bool(entry[3]):
			canvas.draw_arc(Vector2(entry[0], entry[1]), DROP_RADIUS, 0.0, TAU, 24, Color(1.0, 0.25, 0.2, pulse), 1.0)
	for entry in drops:
		var at := Vector2(entry[0], entry[1])
		var u := clampf(float(entry[2]) / DROP_TIME, 0.0, 1.0)
		var gold := bool(entry[3])
		var height := (1.0 - u) * DROP_HEIGHT
		var sway := sin(game.time * 3.0 + float(entry[4])) * 4.0 * (1.0 - u)
		var crate := at + Vector2(sway, -height - 10.0)
		var tint := Color(1.5, 1.2, 0.45) if gold else Color(0.62, 0.62, 0.68)
		canvas.draw_texture_rect_region(Art.CRATE, Rect2(crate.x - 8.0, crate.y - 10.0, 16.0, 20.0), Rect2(0, 0, 24, 32), tint)
		var top := crate + Vector2(0.0, -24.0)
		var canopy := PackedVector2Array()
		for k in 13:
			canopy.append(top + Vector2.from_angle(PI + PI * k / 12.0) * Vector2(16.0, 10.0))
		canvas.draw_colored_polygon(canopy, Color(1.0, 0.8, 0.25) if gold else Color(0.55, 0.56, 0.62))
		canvas.draw_polyline(canopy, Color(0.4, 0.3, 0.1) if gold else Color(0.2, 0.2, 0.24), 1.0)
		for side in [-1.0, 1.0]:
			canvas.draw_line(top + Vector2(15.0 * side, 0.0), crate + Vector2(6.0 * side, -9.0), Color(0.9, 0.9, 0.9, 0.8), 1.0)


# ---------------------------------------------------------------------------
# Spielstand (Online-Koop)

## Körper (Platz, Zyklus in Zehntelsekunden, Bits), Anteil des gemeinsamen Lebens, Kurslinien (Platz, Alter, Punkte
## relativ zur Mitte), Teppiche (Mitte, Richtung, Alter, gezogen), Kisten (Stelle, Alter, golden).
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list := bodies()
	b.put_u8(mini(list.size(), 255))
	var first := int(list[0][0]) if not list.is_empty() else -1
	for k in mini(list.size(), 255):
		var entry: Array = list[k]
		var slot := int(entry[0])
		var bits := (BIT_PUMP if pumping(float(entry[1])) else 0) | (BIT_HALF if bool(entry[2]) else 0) \
			| (BIT_WINDUP if int(entry[3]) == WINDUP else 0) | (BIT_DASH if int(entry[3]) == DASH else 0)
		b.put_u16(slot)
		b.put_u8(clampi(roundi(fposmod(float(entry[1]), CYCLE) * 10.0), 0, 255))
		b.put_u8(bits)
	b.put_u8(clampi(roundi(share(first) * 255.0), 0, 255) if first >= 0 else 255)
	var lines: Array = list.filter(func(entry: Array) -> bool: return int(entry[3]) != IDLE)
	b.put_u8(mini(lines.size(), 255))
	for k in mini(lines.size(), 255):
		var entry: Array = lines[k]
		var path: PackedVector2Array = entry[5]
		b.put_u16(int(entry[0]))
		b.put_u8(clampi(roundi(float(entry[4]) * 100.0), 0, 255))
		b.put_u8(mini(path.size(), 255))
		for n in mini(path.size(), 255):
			b.put_16(clampi(roundi(path[n].x - center.x), -32768, 32767))
			b.put_16(clampi(roundi(path[n].y - center.y), -32768, 32767))
	b.put_u8(mini(rugs.size(), 255))
	for k in mini(rugs.size(), 255):
		var entry: Array = rugs[k]
		b.put_16(clampi(roundi(float(entry[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(entry[1]) - center.y), -32768, 32767))
		b.put_u8(posmod(roundi(atan2(float(entry[3]), float(entry[2])) / TAU * 256.0), 256))
		b.put_u8(clampi(roundi(float(entry[4]) * 100.0), 0, 255))
		b.put_u8(1 if bool(entry[5]) else 0)
	b.put_u8(mini(drops.size(), 255))
	for k in mini(drops.size(), 255):
		var entry: Array = drops[k]
		b.put_16(clampi(roundi(float(entry[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(entry[1]) - center.y), -32768, 32767))
		b.put_u8(clampi(roundi(float(entry[2]) * 100.0), 0, 255))
		b.put_u8(1 if bool(entry[3]) else 0)


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list := {}
	for k in b.get_u8():
		var slot := b.get_u16()
		var cycle := b.get_u8() / 10.0
		list[slot] = [cycle, b.get_u8()]
	replica["bodies"] = list
	replica["share"] = b.get_u8() / 255.0
	var lines := {}
	for k in b.get_u8():
		var slot := b.get_u16()
		var age := b.get_u8() / 100.0
		var path := PackedVector2Array()
		for n in b.get_u8():
			path.append(Vector2(center.x + b.get_16(), center.y + b.get_16()))
		lines[slot] = [age, path]
	replica["lines"] = lines
	rugs.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var dir := Vector2.from_angle(b.get_u8() / 256.0 * TAU)
		var age := b.get_u8() / 100.0
		rugs.append([x, y, dir.x, dir.y, age, b.get_u8() == 1, 0])
	drops.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var age := b.get_u8() / 100.0
		drops.append([x, y, age, b.get_u8() == 1, k])


## Im Abbild je Bild: Zyklen, Teppiche, Kisten und Linien laufen weiter; die Größe der Wale folgt dem Zyklus.
func replica_frame(dt: float) -> void:
	var list: Dictionary = replica.get("bodies", {})
	var e := game.enemies
	for slot in list:
		var entry: Array = list[slot]
		entry[0] = fposmod(float(entry[0]) + dt, CYCLE)
		if slot < Enemies.CAP and e.is_alive(slot) and e.kind[slot] == EnemyTypes.WHALE:
			# Als Endboss des Orts mit dem Maßstab aus „finale“ (Enemies.crown)
			var base := float(Enemies.look_of(EnemyTypes.WHALE, e.crowned[slot] == 1)["scale"])
			var wanted := (PUMP_SIZE if pumping(float(entry[0])) else DUMP_SIZE) * (HALF_SIZE if int(entry[1]) & BIT_HALF else 1.0)
			var now := e.sprites[slot].scale.x / base
			e.sprites[slot].scale = Vector2.ONE * base * move_toward(now, wanted, SIZE_RATE * dt)
	for slot in replica.get("lines", {}):
		var line: Array = replica["lines"][slot]
		line[0] = float(line[0]) + dt
	for entry in rugs:
		entry[4] = float(entry[4]) + dt
	for entry in drops:
		entry[2] = minf(DROP_TIME, float(entry[2]) + dt)


## Feierabend (Bosses.clear): Teppiche, Rutschen, Kisten und das Abbild weg.
func clear() -> void:
	rugs.clear()
	slides.clear()
	drops.clear()
	replica.clear()


## Für ReactionLog: wiederverwendete Liste der Gefahren.
func threat_list() -> Array:
	_threats.clear()
	threats(_threats)
	return _threats
