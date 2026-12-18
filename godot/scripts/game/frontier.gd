class_name Frontier
extends RefCounted
## Das Frontier-Modell, Endboss der Singularität um 17 Uhr (Kartenbaum, Ebene 4; docs/konzept-singularitaet.md): ein
## Kern aus Licht mit kreisenden Ringen aus Zeichen und Knoten, der größte Boss von allen (Bild 76 × 84, ×2,5; Körper
## RADIUS, als Riese in Enemies.giants). Es schwebt (F_FLOAT) und hält Abstand. Vier Phasen (BossPhases, Plan
## „frontier“), gehört zu Bosses (frontier).
##
## - Phase 1, Pretraining („predict“): Es hat die ganze Runde zugesehen (observe, je SAMPLE: Drehsinn beim Kreisen,
##   Lieblingsrichtung, Lieblingsabstand zum Modell) und sagt voraus, wo die nächste Figur gleich ist (forecast).
##   Dorthin legt es PREDICT_AT Einschläge (Bosses.MARK_STRIKE, wie alle Einschläge angekündigt), dazu eine gestrichelte
##   Linie der Vorhersage. Wer anders läuft als sonst, steht nicht drin.
## - Phase 2, Fine-Tuning („tune“): zwei Angriffe anderer Endbosse zugleich (RECIPES, zwei verschiedene Bosse): Sprung der
##   Heuschrecke (Einschläge im Kreuz), Keynote des Avatar-CEO, Spoofing des Hochfrequenzhändlers, Rug Pull und Airdrop
##   des Krypto-Wals. Alle über deren eigene Kanäle (angekündigt, für Bots sichtbar); über dem Modell steht, was kommt.
##   Dazu weiter Pretraining.
## - Phase 3, Alignment: ALIGN_TIME lang kämpfen ALLIES Finance Bros auf der Seite der Figuren („Gemeinsam gegen die
##   Kostenstelle!“), mit Abzeichen (Herz auf grüner Plakette) und grünem Ring, dann laufen sie weg. So lange greift das
##   Modell schwächer an (ALLY_WEAK, kein Fine-Tuning). Sie sind keine Gegner (eigene Felder, unverwundbar).
## - Phase 4, Singularität: Die Arena schrumpft in ARENA_SHRINK auf einen Ring mit ARENA_R um das Modell (fence in
##   Player.moved, die Horde wartet am Rand wie im Handelsstopp, Enemies.halt_*). Es feuert FIRE_TIME lang Muster
##   (Wellen aus Geschossen, die sich vom Körper ausbreiten, mit GAPS Lücken; jede Welle WAVE_WARN angekündigt, die
##   Lücken drehen sich je Welle um GAP_STEP weiter), dann denkt es THINK_TIME lang nach („Denkt nach …“ mit Kreisel):
##   Nur dann nimmt es Schaden (damage_factor), sonst 0. Wellen alle WAVE_EVERY, nichts blinkt.
##
## Bots: blocks und danger zeigen die Wellen außerhalb der Lücken; target hält Abstand, in der Singularität beim
## Nachdenken heran, sonst in die Mitte des Rings; threats meldet Wellen als Ring (SHAPE_RING) für die Rundenstatistik.
## Online gehen Plätze, Vorhersage, Fine-Tuning, Verbündete, Arena, Nachdenken und Wellen mit dem Spielstand.

const PRETRAIN := 0
const FINETUNE := 1
const ALIGN := 2
const SINGULAR := 3
## Körper (so in EnemyTypes) und Zeilen des Bildes
const RADIUS := 58.0
const ROW_CALM := 0
const ROW_HOT := 1
const ROW_THINK := 2
## Abstand, den es außerhalb der Singularität zur nächsten Figur hält
const HOVER := 170.0
## Beobachtung: so oft, Gewicht jeder Probe, Richtungen im Fächer, höchster Drehsinn (rad/s), erst ab diesem Tempo
## zählt eine Bewegung, Lieblingsabstand zu Beginn
const SAMPLE := 0.2
const LEARN := 0.03
const BINS := 8
const TURN_MAX := 3.0
const MOVING := 20.0
const KEEP_START := 170.0
## Vorhersage: Schritt, Länge, Zeitpunkte der Einschläge, Zug zum Lieblingsabstand je Sekunde, Schaden je Einschlag
## (mal Phase und Spawner.power_scale)
const STEP := 0.1
const SPAN := 1.4
const PREDICT_AT := [0.6, 1.0, 1.4]
const PULL := 0.6
const PREDICT_DAMAGE := 12.0
## Fine-Tuning: Bausteine, so lange steht ihr Name über dem Modell, Kreuz der Heuschrecke
const RECIPES := ["locust", "keynote", "spoof", "rug", "airdrop"]
const RECIPE_NAMES := ["Heuschrecke", "Keynote", "Spoofing", "Rug Pull", "Airdrop"]
## Bosse dahinter (zwei verschiedene je Angriff): Heuschrecke, Avatar-CEO, Hochfrequenzhändler, Krypto-Wal, Krypto-Wal
const RECIPE_BOSS := [0, 1, 2, 3, 3]
const TUNE_SHOW := 2.5
const CROSS_GAP := 56.0
const CROSS_DAMAGE := 14.0
## Alignment: Zahl (mehr je weiterer Figur), Dauer, Tempo, Flucht, Suche, Reichweite, Takt, Anteil am Leben je Treffer
## (gewöhnliche Gegner, das Modell), Abschwächung des Modells
const ALLIES := 4
const ALIGN_TIME := 30.0
const ALLY_SPEED := 110.0
const ALLY_FLEE := 170.0
const FLEE_TIME := 2.2
const ALLY_SEEK := 170.0
const ALLY_REACH := 14.0
const ALLY_HIT := 0.6
const ALLY_SHARE := 0.34
const ALLY_BOSS := 0.0004
const ALLY_WEAK := 0.5
const ALLY_SHOUT := 6.0
## Singularität: Ring (Innenradius jetzt ARENA_R), Anfang, Schrumpfen; Feuern, Nachdenken; Wellen: Abstand, Ankündigung,
## Tempo, Lücken, halbe Breite einer Lücke (rad), Drehung je Welle, Breite des Bandes, Geschosse je Kreis, Schaden
const ARENA_R := 190.0
const ARENA_FROM := 320.0
const ARENA_SHRINK := 3.0
const FIRE_TIME := 5.4
const THINK_TIME := 5.0
const WAVE_EVERY := 1.6
const WAVE_WARN := 0.9
const WAVE_SPEED := 70.0
const GAPS := 3
const GAP_HALF := 0.36
const GAP_STEP := 0.6
const WAVE_BAND := 7.0
const BULLETS := 72
const WAVE_DAMAGE := 14.0
## Texte über und unter dem Kern (Abstand zur Körpermitte, mal Maßstab)
const CORE_TEXT := 44.0
## Belohnung (Game.on_kill), Abschreibung (Bosses.write_off_base)
const REWARD_TOKENS := 24
const REWARD_VALUE := 25.0
const WRITE_OFF := 0.3
## Bots: Rand, Gefahr, Vorlauf der Welle
const BOT_MARGIN := 6.0
const WAVE_DANGER := 9.0
const WAVE_LEAD := 0.45
## Form für ReactionLog._covers (nach Whale.SHAPE_* und TideRule.SHAPE_DEEP)
const SHAPE_RING := 4
## Farben
const FORECAST := Color(0.55, 0.85, 1.0, 0.75)
const ARENA := Color(0.75, 0.55, 1.0, 0.9)
const BULLET := Color(1.0, 0.62, 0.35)
const BULLET_DARK := Color(0.12, 0.04, 0.1, 0.85)
const GATE := Color(0.6, 1.0, 0.7, 0.85)
const ALLY_RING := Color(0.45, 0.95, 0.55, 0.9)
const ALLY_TINT := Color(0.85, 1.15, 0.85)
const THINK := Color(0.6, 0.9, 1.0)

var bosses: Bosses
var game: Game
## Beobachtung je Figur (Game.MAX_PLAYERS): Drehsinn (rad/s, gleitend), Lieblingsabstand zum Modell, Richtungen im
## Fächer (BINS je Figur), letzte Richtung (null: stand), Proben
var turn := PackedFloat32Array()
var keep := PackedFloat32Array()
var bins := PackedFloat32Array()
var heading := PackedVector2Array()
var samples := 0
var _sample := 0.0
## Vorhersage im Bild: Weg und Alter
var forecast := PackedVector2Array()
var forecast_age := 0.0
## Fine-Tuning: die zwei Bausteine (RECIPES, −1: keiner) und wie lange schon
var tune_a := -1
var tune_b := -1
var tune_age := 0.0
## Verbündete: [x, y, Zustand (0 kämpft, 1 flieht), Rest, Ziel, Takt, Rufen, nach links, Platz neben der Figur (Winkel)]
var allies: Array = []
var align_left := 0.0
## Singularität: Mitte, Innenradius jetzt (0: keine Arena), Anfangsradius, Alter, denkt nach, Rest des Abschnitts,
## Takt der Wellen, Winkel der Lücken für die nächste Welle, Drehsinn, Abschnitte
var arena_at := Vector2.ZERO
var arena_r := 0.0
var arena_from := 0.0
var arena_age := 0.0
var thinking := false
var cycle_left := 0.0
var wave_clock := 0.0
var gap_angle := 0.0
var gap_turn := 1.0
var cycles := 0
## Wellen: [Alter, Winkel der Lücken, Lücken, getroffene Figuren (Bits), Nummer, Schaden]
var waves: Array = []
var serial := 0
## Einmal je Runde die Hinweise
var told_predict := false
var told_tune := false
var told_align := false
var told_singular := false
## Diese Runde (Tests): Vorhersagen, Fine-Tunings, Treffer der Verbündeten, Wellen
var predicted := 0
var tuned := 0
var ally_hits := 0
var fired := 0
## Im Abbild: Plätze vom Server, Fortschritt des Nachdenkens, gemeldeter Abgang
var replica := {}
var think_share := 0.0
var _watch := -1
var _watch_serial := -1
var _reported := false
var _skip := PackedInt32Array()
var _bullets := PackedVector2Array()
var _shadow := PackedVector2Array()
var _gates := PackedVector2Array()
var _dashes := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game
	_reset_habits()


func _reset_habits() -> void:
	turn.resize(Game.MAX_PLAYERS)
	turn.fill(0.0)
	keep.resize(Game.MAX_PLAYERS)
	keep.fill(KEEP_START)
	bins.resize(Game.MAX_PLAYERS * BINS)
	bins.fill(0.0)
	heading.resize(Game.MAX_PLAYERS)
	heading.fill(Vector2.ZERO)
	samples = 0
	_sample = 0.0


func register(_slot: int, info: Dictionary) -> void:
	info["frontier"] = true
	info["seen"] = 0


static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


static func _power(info: Dictionary) -> float:
	var run: Dictionary = info.get("plan", BossPhases.NONE)
	if run.is_empty():
		return 1.0
	return float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])


## Platz des Frontier-Modells, −1 ohne.
func boss() -> int:
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("frontier") and game.enemies.is_alive(slot):
			return slot
	if game.replica:
		for slot in replica:
			if game.enemies.is_alive(slot):
				return slot
	return -1


func active() -> bool:
	return boss() >= 0 or not waves.is_empty() or not allies.is_empty() or arena_r > 0.0 or not forecast.is_empty()


## Kämpfen die Verbündeten gerade (das Modell greift schwächer an)?
func aligned() -> bool:
	for ally in allies:
		if int(ally[2]) == 0:
			return true
	return false


## Es schwebt in HOVER Abstand zur nächsten Figur; in der Singularität bleibt es in der Mitte des Rings.
func step_boss(slot: int, info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	if _phase(info) == SINGULAR and arena_r > 0.0:
		bosses.walk(slot, Vector2(e.px[slot], e.py[slot]), 0.0)
		return
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at).position
	var away := at - prey
	away = away.normalized() if away.length() > 1.0 else Vector2.UP
	var spot := prey + away * HOVER
	bosses.walk(slot, spot, e.speed[slot] if at.distance_to(spot) > 12.0 else 0.0)


# ---------------------------------------------------------------------------
# Beobachtung und Vorhersage

## Je Schritt auf der Karte des Modells (auch bevor es kommt): je SAMPLE Drehsinn, Richtung und Abstand jeder Figur.
func observe(dt: float) -> void:
	_sample -= dt
	if _sample > 0.0:
		return
	_sample += SAMPLE
	var slot := boss()
	var model := Vector2(game.enemies.px[slot], game.enemies.py[slot]) if slot >= 0 else Vector2.INF
	samples += 1
	for figure in game.players:
		var k := figure.index
		if k < 0 or k >= Game.MAX_PLAYERS:
			continue
		var v := figure.velocity
		if figure.downed or v.length() < MOVING:
			heading[k] = Vector2.ZERO
			continue
		var dir := v.normalized()
		if heading[k] != Vector2.ZERO:
			var spin := clampf(heading[k].angle_to(dir) / SAMPLE, -TURN_MAX, TURN_MAX)
			turn[k] = lerpf(turn[k], spin, LEARN)
		heading[k] = dir
		var bin := posmod(roundi(dir.angle() / TAU * BINS), BINS)
		for b in BINS:
			bins[k * BINS + b] *= 1.0 - LEARN
		bins[k * BINS + bin] += LEARN
		if slot >= 0:
			keep[k] = lerpf(keep[k], figure.position.distance_to(model), LEARN)


## Liebste Richtung einer Figur (Mitte des vollsten Fachs), null ohne Beobachtung.
func favourite(k: int) -> Vector2:
	var best := -1
	var most := 0.0
	for b in BINS:
		if bins[k * BINS + b] > most:
			most = bins[k * BINS + b]
			best = b
	return Vector2.from_angle(TAU * best / BINS) if best >= 0 else Vector2.ZERO


## Wo eine Figur in den nächsten SPAN Sekunden nach ihren Gewohnheiten ist, je STEP ein Punkt (der erste: jetzt). Sie
## läuft weiter, dreht sich mit ihrem Drehsinn und hält ihren Lieblingsabstand zum Modell; steht sie, läuft sie in ihre
## liebste Richtung.
func predict(figure: Player, model: Vector2) -> PackedVector2Array:
	var k := clampi(figure.index, 0, Game.MAX_PLAYERS - 1)
	var pos := figure.position
	var v := figure.velocity
	var speed := v.length()
	var dir := v / speed if speed >= MOVING else favourite(k)
	if speed < MOVING:
		speed = Player.BASE_SPEED * figure.move_mult * 0.8 if dir != Vector2.ZERO else 0.0
	var out := PackedVector2Array([pos])
	var steps := roundi(SPAN / STEP)
	for n in steps:
		dir = dir.rotated(turn[k] * STEP)
		pos += dir * speed * STEP
		if model != Vector2.INF:
			var off := pos - model
			var d := off.length()
			if d > 1.0:
				pos += off / d * (keep[k] - d) * PULL * STEP
		out.append(pos)
	return out


# ---------------------------------------------------------------------------
# Angriffe (BossPhases über Bosses.attack_<id>)

## Pretraining: Einschläge auf den vorhergesagten Weg der nächsten Figur.
func attack_predict(slot: int, info: Dictionary) -> void:
	if arena_r > 0.0:
		return
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	forecast = predict(prey, at)
	forecast_age = 0.0
	var damage := PREDICT_DAMAGE * _power(info) * (ALLY_WEAK if aligned() else 1.0)
	for t: float in PREDICT_AT:
		var spot := forecast[clampi(roundi(t / STEP), 0, forecast.size() - 1)]
		bosses.marks.append([spot.x, spot.y, 0.0, Bosses.MARK_STRIKE, damage])
	predicted += 1
	Sfx.play("whip", 0.9)
	if not told_predict:
		told_predict = true
		game.announce(Lang.t("Pretraining! Es sagt voraus, wohin du läufst. Lauf anders als sonst."))
	elif game.rng.randf() < 0.3:
		bosses.say(slot, "frontier_predict")


## Fine-Tuning: zwei Angriffe anderer Endbosse zugleich (nicht, solange die Verbündeten kämpfen).
func attack_tune(slot: int, info: Dictionary) -> void:
	if arena_r > 0.0 or aligned():
		return
	var a := game.rng.randi_range(0, RECIPES.size() - 1)
	var b := game.rng.randi_range(0, RECIPES.size() - 2)
	if b >= a:
		b += 1
	# Zwei verschiedene Bosse (Rug Pull und Airdrop sind beide vom Krypto-Wal)
	if RECIPE_BOSS[a] == RECIPE_BOSS[b]:
		b = (b + 1) % RECIPES.size()
		if b == a or RECIPE_BOSS[a] == RECIPE_BOSS[b]:
			b = (a + 2) % RECIPES.size()
	tune_a = a
	tune_b = b
	tune_age = 0.0
	tuned += 1
	_recipe(slot, info, a)
	_recipe(slot, info, b)
	if not told_tune:
		told_tune = true
		game.announce(Lang.t("Fine-Tuning! Es kombiniert gelernte Angriffe anderer Endbosse."))
	elif game.rng.randf() < 0.3:
		bosses.say(slot, "frontier_tune")


func _recipe(slot: int, info: Dictionary, k: int) -> void:
	match RECIPES[k]:
		"locust":
			# Sprung der Heuschrecke: fünf Einschläge im Kreuz, wo die nächste Figur gleich ist
			var e := game.enemies
			var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
			var aim := prey.position + prey.velocity * Bosses.STRIKE_WARN * 0.5
			var damage := CROSS_DAMAGE * _power(info)
			for off: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var spot := aim + off * CROSS_GAP
				bosses.marks.append([spot.x, spot.y, 0.0, Bosses.MARK_STRIKE, damage])
			Sfx.play("whip", 1.2)
		"keynote":
			bosses.meta.keynote(slot, info)
		"spoof":
			bosses.hft.spoof(slot, info)
		"rug":
			bosses.wal.rug(slot, info)
		"airdrop":
			bosses.wal.airdrop(slot, info)


# ---------------------------------------------------------------------------
# Je Schritt

func update(dt: float) -> void:
	if not game.replica and (str(game.map.get("finale", "")) == "frontier" or boss() >= 0):
		observe(dt)
	var slot := boss()
	if slot >= 0 and not game.replica:
		var info: Dictionary = bosses.state[slot]
		var phase := _phase(info)
		if phase != int(info["seen"]):
			_enter(slot, info, int(info["seen"]), phase)
		if phase == SINGULAR and not BossPhases.damage_blocked(info["plan"]):
			_singular(slot, info, dt)
		_look(slot)
	elif slot < 0 and not game.replica and arena_r > 0.0:
		_end_arena()
	if not forecast.is_empty():
		forecast_age += dt
		if forecast_age > Bosses.STRIKE_WARN:
			forecast.clear()
	if tune_a >= 0:
		tune_age += dt
		if tune_age > TUNE_SHOW:
			tune_a = -1
			tune_b = -1
	_update_allies(slot, dt)
	_update_waves(dt)


## Bild: ruhig, in der Singularität heiß, beim Nachdenken gedimmt mit offenem Auge. Nur mit Bildschirm.
func _look(slot: int) -> void:
	if slot < 0 or (not game.with_hud and not game.replica):
		return
	var e := game.enemies
	var wanted := ROW_CALM
	if thinking:
		wanted = ROW_THINK
	elif bosses.phases.phase_of(slot).x == SINGULAR:
		wanted = ROW_HOT
	if e.row[slot] != wanted:
		e.row[slot] = wanted
		e.shown[slot] = -1


## Neue Phase: Verbündete kommen (Alignment), die Arena der Singularität.
func _enter(slot: int, info: Dictionary, _from: int, phase: int) -> void:
	info["seen"] = phase
	match phase:
		ALIGN:
			_call_allies(slot)
		SINGULAR:
			_send_allies_away()
			forecast.clear()
			_begin_arena(slot)


## Alignment: Finance Bros um die nächste Figur, die auf ihrer Seite kämpfen.
func _call_allies(slot: int) -> void:
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot])).position
	var count := ALLIES + maxi(0, game.players.size() - 1)
	allies.clear()
	for k in count:
		var spot := prey + Vector2.from_angle(TAU * k / count + 0.4) * 70.0
		allies.append([spot.x, spot.y, 0, ALIGN_TIME, -1, game.rng.randf_range(0.1, ALLY_HIT), ALLY_SHOUT * k / count, false,
			TAU * k / count])
		game.effects.poof(spot.x, spot.y)
	align_left = ALIGN_TIME
	bosses.say(slot, "frontier_align")
	Sfx.play("teleport", 1.1)
	game.effects.text(prey.x - 70.0, prey.y - 48.0, Lang.t("Gemeinsam gegen die Kostenstelle!"), Color("#7ff09a"))
	if not told_align:
		told_align = true
		game.announce(Lang.t("Alignment! Ein paar Finance Bros kämpfen 30 Sekunden lang auf deiner Seite."))


func _send_allies_away() -> void:
	for ally in allies:
		if int(ally[2]) == 0:
			ally[2] = 1
			ally[3] = FLEE_TIME


## Verbündete: schützen die nächste Figur (Gegner in ALLY_SEEK um sie, sonst das Modell, wenn es nahe ist, sonst zu ihr),
## schlagen im Takt zu, fliehen nach ALIGN_TIME.
func _update_allies(slot: int, dt: float) -> void:
	if allies.is_empty():
		return
	var e := game.enemies
	var model := Vector2(e.px[slot], e.py[slot]) if slot >= 0 else Vector2.INF
	if not game.replica:
		align_left -= dt
		if align_left <= 0.0:
			_send_allies_away()
	var k := 0
	while k < allies.size():
		var ally: Array = allies[k]
		var at := Vector2(ally[0], ally[1])
		ally[3] = float(ally[3]) - dt
		if int(ally[2]) == 1:
			# Flucht: weg vom Modell (ohne Modell nach oben), dann verschwunden
			var away := (at - model).normalized() if model != Vector2.INF and at.distance_to(model) > 1.0 else Vector2.UP
			at += away * ALLY_FLEE * dt
			ally[7] = away.x < 0.0
			if float(ally[3]) <= 0.0 and not game.replica:
				game.effects.poof(at.x, at.y)
				allies.remove_at(k)
				continue
		elif not game.replica:
			_ally_fight(ally, model, dt)
			at = Vector2(ally[0], ally[1])
		ally[0] = at.x
		ally[1] = at.y
		k += 1


func _ally_fight(ally: Array, model: Vector2, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(ally[0], ally[1])
	var target := int(ally[4])
	ally[5] = float(ally[5]) - dt
	ally[6] = float(ally[6]) - dt
	if float(ally[6]) <= 0.0:
		ally[6] = ALLY_SHOUT * game.rng.randf_range(1.5, 2.5)
		game.effects.text(at.x - 60.0, at.y - 30.0, Lang.t("Gemeinsam gegen die Kostenstelle!"), Color("#7ff09a"))
	var guard := game.nearest_player(at).position
	# Abgeworbene (Abwerben) leben weiter, sind aber keine Gegner mehr: hit lehnt sie ab (Review PR #68)
	if target < 0 or not e.is_alive(target) or e.is_turned(target) or e.kind[target] == EnemyTypes.FRONTIER \
			or Vector2(e.px[target], e.py[target]).distance_to(guard) > ALLY_SEEK * 1.3:
		# Jeder nimmt sich einen anderen vor
		_skip.clear()
		for other in allies:
			if other != ally and int(other[4]) >= 0:
				_skip.append(int(other[4]))
		target = e.nearest(guard.x, guard.y, ALLY_SEEK, _skip)
		if target >= 0 and e.flags[target] & (EnemyTypes.F_BOSS | EnemyTypes.F_GADGET):
			target = -1
		if target < 0 and model != Vector2.INF and model.distance_to(guard) < ALLY_SEEK + RADIUS * 2.0:
			target = boss()
		ally[4] = target
	var goal := guard + Vector2.from_angle(float(ally[8]) if ally.size() > 8 else 0.0) * 36.0
	if target >= 0:
		goal = Vector2(e.px[target], e.py[target])
	var off := goal - at
	var d := off.length()
	var reach := e.radius[target] + ALLY_REACH if target >= 0 else 8.0
	if d > reach:
		var go := off / d * minf(ALLY_SPEED * dt, d - reach)
		at = game.obstacles.push_out(at.x + go.x, at.y + go.y, 6.0)
		ally[0] = at.x
		ally[1] = at.y
		ally[7] = off.x < 0.0
	elif target >= 0 and float(ally[5]) <= 0.0:
		ally[5] = ALLY_HIT
		var model_hit := e.kind[target] == EnemyTypes.FRONTIER
		var amount := e.hp_max[target] * (ALLY_BOSS if model_hit else ALLY_SHARE)
		if e.hit(target, amount, Game.SPECIAL_SOURCE, at.x, at.y, 60.0, 0.2):
			ally_hits += 1
			game.effects.spark(goal.x - off.x / maxf(d, 1.0) * e.radius[target], goal.y - off.y / maxf(d, 1.0) * e.radius[target])


## Singularität: Arena um das Modell, die Horde an den Rand.
func _begin_arena(slot: int) -> void:
	var e := game.enemies
	arena_at = Vector2(e.px[slot], e.py[slot])
	var far := 0.0
	for figure in game.players:
		if not figure.downed:
			far = maxf(far, figure.position.distance_to(arena_at))
	arena_from = maxf(ARENA_FROM, far + 40.0)
	arena_r = arena_from
	arena_age = 0.0
	thinking = false
	cycle_left = FIRE_TIME
	wave_clock = WAVE_WARN
	gap_angle = game.rng.randf() * TAU
	gap_turn = 1.0
	cycles = 0
	bosses.say(slot, "frontier_singular")
	Sfx.play("ding", 0.6)
	if not told_singular:
		told_singular = true
		game.announce(Lang.t("Singularität! Weiche durch die Lücken aus. Schaden nimmt es nur, während es nachdenkt."))
	_apply_arena()


func _singular(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	if arena_r <= 0.0:
		_begin_arena(slot)
	arena_age += dt
	arena_r = lerpf(arena_from, ARENA_R, clampf(arena_age / ARENA_SHRINK, 0.0, 1.0))
	e.px[slot] = arena_at.x
	e.py[slot] = arena_at.y
	_apply_arena()
	cycle_left -= dt
	if cycle_left <= 0.0:
		thinking = not thinking
		if thinking:
			cycle_left = THINK_TIME
			bosses.say(slot, "frontier_think")
			Sfx.play("ding", 1.2)
		else:
			cycle_left = FIRE_TIME
			wave_clock = WAVE_WARN
			cycles += 1
			gap_turn = -gap_turn
	if thinking:
		return
	wave_clock -= dt
	if wave_clock <= 0.0:
		wave_clock += WAVE_EVERY
		_fire(info)


## Eine Welle: GAPS Lücken um gap_angle, die nächste Welle dreht die Lücken um GAP_STEP weiter.
func _fire(info: Dictionary) -> void:
	serial += 1
	waves.append([0.0, gap_angle, GAPS, 0, serial, WAVE_DAMAGE * _power(info)])
	gap_angle = fposmod(gap_angle + GAP_STEP * gap_turn, TAU)
	fired += 1
	Sfx.play("windup", 1.4)


func _apply_arena() -> void:
	var e := game.enemies
	e.halt_x = arena_at.x
	e.halt_y = arena_at.y
	e.halt_r = arena_r + Hft.HORDE_GAP


func _end_arena() -> void:
	arena_r = 0.0
	thinking = false
	game.enemies.halt_r = 0.0


## Radius einer Welle (vom Körper aus, erst nach der Ankündigung), −1 während der Ankündigung.
static func wave_radius(age: float) -> float:
	if age < WAVE_WARN:
		return -1.0
	return RADIUS + (age - WAVE_WARN) * WAVE_SPEED


## Liegt der Winkel in einer der gaps Lücken um angle0?
static func in_gap(angle: float, angle0: float, gaps: int) -> bool:
	for k in gaps:
		if absf(wrapf(angle - (angle0 + TAU * k / gaps), -PI, PI)) < GAP_HALF:
			return true
	return false


## Wellen altern und treffen jede Figur außerhalb der Lücken einmal; am Rand der Arena sind sie vorbei.
func _update_waves(dt: float) -> void:
	var edge := (arena_r if arena_r > 0.0 else ARENA_R) + WAVE_BAND
	var k := 0
	while k < waves.size():
		var wave: Array = waves[k]
		wave[0] = float(wave[0]) + dt
		var r := wave_radius(float(wave[0]))
		if r > edge:
			waves.remove_at(k)
			continue
		if r > 0.0 and not game.replica:
			for figure in game.players:
				var bit := 1 << figure.index
				if figure.downed or int(wave[3]) & bit:
					continue
				var off := figure.position - arena_at
				if absf(off.length() - r) <= WAVE_BAND + Player.RADIUS * 0.5 and not in_gap(off.angle(), float(wave[1]), int(wave[2])):
					wave[3] = int(wave[3]) | bit
					game.hurt_player(float(wave[5]) * game.spawner.power_scale(), figure, Game.Hurt.PATTERN)
		k += 1


## Er fiel: Arena, Wellen und Verbündete weg.
func on_down(slot: int, _info: Dictionary) -> void:
	waves.clear()
	forecast.clear()
	tune_a = -1
	tune_b = -1
	_send_allies_away()
	if arena_r > 0.0:
		_end_arena()
	bosses.say(slot, "frontier_down")


## Singularität: Schaden nur beim Nachdenken.
func damage_factor(_slot: int, info: Dictionary) -> float:
	if _phase(info) != SINGULAR:
		return 1.0
	return 1.0 if thinking else 0.0


## Player.moved: In der Singularität kommt niemand aus dem Ring (auch im Abbild für die eigene Figur).
func fence(to: Vector2) -> Vector2:
	if arena_r <= 0.0:
		return to
	var off := to - arena_at
	var r := maxf(0.0, arena_r - Player.RADIUS)
	return arena_at + off.limit_length(r)


## Für die Bots: Abstand zum großen Körper; in der Singularität beim Nachdenken heran, sonst in die Mitte des Rings.
func target(p: Vector2, near: float) -> Vector2:
	var slot := boss()
	if slot < 0:
		return Vector2.ZERO
	var off := Vector2(game.enemies.px[slot], game.enemies.py[slot]) - p
	if arena_r <= 0.0:
		return off.normalized() if off.length() > near + RADIUS * 0.6 else Vector2.ZERO
	var want := RADIUS + near if thinking else (RADIUS + arena_r) * 0.5
	var d := off.length()
	if d > want + 16.0:
		return off / d
	if d < want - 16.0 and d > 1.0:
		return -off / d
	return Vector2.ZERO


## Wo eine Welle in at Sekunden ist und ob p dann außerhalb ihrer Lücken in ihrem Band liegt.
func _wave_at(wave: Array, p: Vector2, at: float, reach: float) -> bool:
	var r := wave_radius(float(wave[0]) + at)
	if r < 0.0:
		return false
	var off := p - arena_at
	return absf(off.length() - r) <= WAVE_BAND + reach and not in_gap(off.angle(), float(wave[1]), int(wave[2]))


## Für den Autopiloten: Wellen jetzt und kurz danach (außerhalb der Lücken).
func blocks(p: Vector2) -> bool:
	if waves.is_empty():
		return false
	var reach := Player.RADIUS + BOT_MARGIN
	for wave in waves:
		var age := float(wave[0])
		if age + WAVE_LEAD < WAVE_WARN:
			continue
		var r0 := wave_radius(maxf(age, WAVE_WARN))
		var r1 := wave_radius(age + WAVE_LEAD)
		var off := p - arena_at
		var d := off.length()
		if d >= r0 - WAVE_BAND - reach and d <= r1 + WAVE_BAND + reach and not in_gap(off.angle(), float(wave[1]), int(wave[2])):
			return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden.
func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	for wave in waves:
		if _wave_at(wave, p, at, Player.RADIUS):
			total += WAVE_DANGER
	return total


## Für die Rundenstatistik (ReactionLog): jede Welle als Ring außerhalb der Lücken (SHAPE_RING).
func threats(out: Array) -> void:
	for wave in waves:
		var age := float(wave[0])
		var r := maxf(wave_radius(age), RADIUS)
		var left := (maxf(arena_r, ARENA_R) - r) / WAVE_SPEED + maxf(0.0, WAVE_WARN - age)
		out.append([int(wave[4]), ReactionLog.K_PATTERN, age, left, Game.Hurt.PATTERN, SHAPE_RING,
			PackedFloat32Array([arena_at.x, arena_at.y, r, float(wave[1]), float(wave[2]), maxf(arena_r, ARENA_R)]), WAVE_BAND])


## ReactionLog._covers für SHAPE_RING: p liegt außerhalb der Lücken zwischen der Welle und dem Rand der Arena.
static func ring_covers(ring: PackedFloat32Array, band: float, p: Vector2) -> bool:
	var off := p - Vector2(ring[0], ring[1])
	var d := off.length()
	return d + Player.RADIUS >= ring[2] - band and d <= ring[5] + Player.RADIUS and not in_gap(off.angle(), ring[3], int(ring[4]))


## Lichtpunkte, falls es je im Dunkeln steht (Darkness über Bosses.lights).
func lights(out: Array, view: Rect2, center: Vector2) -> void:
	var slot := boss()
	if slot < 0:
		return
	var at := Vector2(game.enemies.px[slot], game.enemies.py[slot])
	if view.has_point(at):
		out.append([at.distance_squared_to(center), at, 130.0])


# ---------------------------------------------------------------------------
# Bild

## Am Boden: Ring der Arena, Lücken der angekündigten Wellen als Gänge, Weg der Vorhersage.
func draw_ground(canvas: CanvasItem) -> void:
	if arena_r > 0.0:
		canvas.draw_circle(arena_at, arena_r, Color(0.6, 0.45, 1.0, 0.06))
		canvas.draw_arc(arena_at, arena_r, 0.0, TAU, 96, ARENA, 3.0)
	_gates.clear()
	for wave in waves:
		if float(wave[0]) >= WAVE_WARN:
			continue
		# Angekündigt: die Ränder jeder Lücke als gestrichelte Gänge vom Körper bis zum Rand
		var gaps := int(wave[2])
		var outer := maxf(arena_r, ARENA_R)
		for g in gaps:
			for side in [-1.0, 1.0]:
				var dir := Vector2.from_angle(float(wave[1]) + TAU * g / gaps + side * GAP_HALF)
				var d := RADIUS + 4.0
				while d < outer:
					_gates.append(arena_at + dir * d)
					_gates.append(arena_at + dir * minf(d + 8.0, outer))
					d += 16.0
	if not _gates.is_empty():
		canvas.draw_multiline(_gates, GATE, 2.0)
	if forecast.size() > 1:
		# Weg der Vorhersage: gestrichelt mit dunklem Rand, Punkte an den Einschlägen
		_dashes.clear()
		for n in range(1, forecast.size()):
			if n % 2 == 1:
				_dashes.append(forecast[n - 1])
				_dashes.append(forecast[n])
		canvas.draw_multiline(_dashes, BULLET_DARK, 5.0)
		canvas.draw_multiline(_dashes, FORECAST, 3.0)
		for t: float in PREDICT_AT:
			var spot := forecast[clampi(roundi(t / STEP), 0, forecast.size() - 1)]
			canvas.draw_circle(spot, 4.0, BULLET_DARK)
			canvas.draw_circle(spot, 2.5, FORECAST)


## Über der Welt: Wellen (Geschosse mit dunklem Rand, Pfosten an den Lücken), Verbündete mit Abzeichen, über dem Modell
## der Name des Fine-Tunings, in der Singularität Kreisel mit „Denkt nach …“ oder das Schild.
func draw(canvas: CanvasItem) -> void:
	_draw_waves(canvas)
	_draw_allies(canvas)
	var slot := boss()
	if slot < 0:
		return
	var e := game.enemies
	# Alles am Kern (Körpermitte, Maßstab des Körpers: auf dem iPhone kleiner), so ist es zu sehen, wann immer das Modell
	# im Bild ist
	var body := Vector2(e.px[slot], e.py[slot] - e.lift[slot])
	var scale := e.sprites[slot].scale.x / float(EnemyTypes.TYPES[EnemyTypes.FRONTIER]["scale"]) if e.sprites[slot] != null else 1.0
	var font := Art.bold()
	if tune_a >= 0 and tune_b >= 0:
		var label := Lang.t(RECIPE_NAMES[tune_a]) + " + " + Lang.t(RECIPE_NAMES[tune_b])
		_label(canvas, font, body + Vector2(0.0, -CORE_TEXT * scale), label, Color(1.0, 0.85, 0.45))
	if bosses.phases.phase_of(slot).x != SINGULAR or arena_r <= 0.0:
		return
	var below := body + Vector2(0.0, CORE_TEXT * scale)
	if thinking:
		# Kreisel am Kern: ein Bogen dreht sich gleichmäßig; außen der Fortschritt des Nachdenkens
		var share := think_share if game.replica else clampf(1.0 - cycle_left / THINK_TIME, 0.0, 1.0)
		var spin := fmod(game.time * 3.0, TAU)
		canvas.draw_arc(body, 20.0 * scale, spin, spin + 4.0, 24, THINK, 3.0)
		canvas.draw_arc(body, (RADIUS + 10.0) * scale, -PI * 0.5, -PI * 0.5 + TAU * share, 64, THINK, 3.0)
		_label(canvas, font, below, Lang.t("Denkt nach …"), THINK)
	else:
		# Schild: jetzt nimmt es keinen Schaden
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(below + Vector2(-8.0, -12.0), Vector2(16.0, 16.0)), Hazards.pic(Hazards.PIC_SHIELD))


## Text mittig auf dunklem Grund.
func _label(canvas: CanvasItem, font: Font, at: Vector2, text: String, color: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x
	var left := at + Vector2(-width * 0.5, 4.0)
	canvas.draw_rect(Rect2(left + Vector2(-4.0, -12.0), Vector2(width + 8.0, 16.0)), Color(0.05, 0.04, 0.1, 0.82))
	canvas.draw_string(font, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), color)


func _draw_waves(canvas: CanvasItem) -> void:
	if waves.is_empty():
		return
	_bullets.clear()
	_shadow.clear()
	_gates.clear()
	var step := TAU / BULLETS
	for wave in waves:
		var age := float(wave[0])
		var angle0 := float(wave[1])
		var gaps := int(wave[2])
		var r := wave_radius(age)
		if r < 0.0:
			# Angekündigt: gestrichelter Ring knapp um den Körper
			r = RADIUS + 6.0
			for n in BULLETS:
				var a := step * n
				if n % 2 == 0 and not in_gap(a, angle0, gaps):
					_gates.append(arena_at + Vector2.from_angle(a) * r)
					_gates.append(arena_at + Vector2.from_angle(a + step) * r)
			continue
		for n in BULLETS:
			var a := step * (n + 0.5)
			if in_gap(a, angle0, gaps):
				continue
			var dir := Vector2.from_angle(a)
			var tangent := dir.orthogonal() * 4.0
			var at := arena_at + dir * r
			_shadow.append(at - tangent * 1.3)
			_shadow.append(at + tangent * 1.3)
			_bullets.append(at - tangent)
			_bullets.append(at + tangent)
		# Pfosten an den Rändern der Lücken
		for g in gaps:
			for side in [-1.0, 1.0]:
				var dir := Vector2.from_angle(angle0 + TAU * g / gaps + side * GAP_HALF)
				_gates.append(arena_at + dir * (r - 7.0))
				_gates.append(arena_at + dir * (r + 7.0))
	if not _shadow.is_empty():
		canvas.draw_multiline(_shadow, BULLET_DARK, 6.0)
		canvas.draw_multiline(_bullets, BULLET, 3.0)
	if not _gates.is_empty():
		canvas.draw_multiline(_gates, GATE, 2.0)


func _draw_allies(canvas: CanvasItem) -> void:
	if allies.is_empty():
		return
	var row := float(EnemyTypes.TYPES[EnemyTypes.BRO]["row"]) * 32.0
	var column := int(game.time * 8.0) & 3
	var badge := Hazards.pic_named("verbuendet")
	for ally in allies:
		var at := Vector2(ally[0], ally[1])
		canvas.draw_arc(at + Vector2(0.0, 6.0), 11.0, 0.0, TAU, 20, ALLY_RING, 2.0)
		var left := bool(ally[7])
		if left:
			canvas.draw_set_transform(at, 0.0, Vector2(-1.0, 1.0))
			canvas.draw_texture_rect_region(Art.ENEMIES, Rect2(Vector2(-12.0, -20.0), Vector2(24.0, 32.0)), Rect2(column * 24.0, row, 24.0, 32.0),
				ALLY_TINT)
			canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			canvas.draw_texture_rect_region(Art.ENEMIES, Rect2(at + Vector2(-12.0, -20.0), Vector2(24.0, 32.0)), Rect2(column * 24.0, row, 24.0, 32.0),
				ALLY_TINT)
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at + Vector2(-8.0, -38.0), Vector2(16.0, 16.0)), badge)


## Spielstand (KoopSnapshot über Bosses.encode_extra): Plätze, Vorhersage, Fine-Tuning, Verbündete, Arena, Nachdenken,
## Wellen.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("frontier") and game.enemies.is_alive(slot):
			list.append(slot)
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k]))
	b.put_u8((1 if arena_r > 0.0 else 0) | (2 if thinking else 0) | (4 if tune_a >= 0 and tune_b >= 0 else 0))
	if arena_r > 0.0:
		b.put_16(clampi(roundi(arena_at.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(arena_at.y - center.y), -32768, 32767))
		b.put_u16(clampi(roundi(arena_r), 0, 65535))
		b.put_u8(clampi(roundi(clampf(1.0 - cycle_left / THINK_TIME, 0.0, 1.0) * 255.0) if thinking else 0, 0, 255))
	if tune_a >= 0 and tune_b >= 0:
		b.put_u8(tune_a | (tune_b << 4))
		b.put_u8(clampi(roundi(tune_age * 50.0), 0, 255))
	b.put_u8(mini(forecast.size(), 255))
	for k in mini(forecast.size(), 255):
		b.put_16(clampi(roundi(forecast[k].x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(forecast[k].y - center.y), -32768, 32767))
	if not forecast.is_empty():
		b.put_u8(clampi(roundi(forecast_age * 100.0), 0, 255))
	b.put_u8(mini(allies.size(), 255))
	for k in mini(allies.size(), 255):
		var ally: Array = allies[k]
		b.put_16(clampi(roundi(float(ally[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(ally[1]) - center.y), -32768, 32767))
		b.put_u8(int(ally[2]) | (2 if bool(ally[7]) else 0))
	b.put_u8(mini(waves.size(), 255))
	for k in mini(waves.size(), 255):
		var wave: Array = waves[k]
		b.put_u16(clampi(roundi(float(wave[0]) * 100.0), 0, 65535))
		b.put_u8(roundi(fposmod(float(wave[1]), TAU) / TAU * 255.0) % 256)
		b.put_u8(int(wave[2]))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		replica[b.get_u16()] = true
	var bits := b.get_u8()
	thinking = bits & 2 != 0
	if bits & 1:
		arena_at = Vector2(center.x + b.get_16(), center.y + b.get_16())
		arena_r = float(b.get_u16())
		think_share = b.get_u8() / 255.0
	else:
		arena_r = 0.0
		think_share = 0.0
	if bits & 4:
		var code := b.get_u8()
		tune_a = code & 15
		tune_b = code >> 4
		tune_age = b.get_u8() / 50.0
	else:
		tune_a = -1
		tune_b = -1
	forecast.clear()
	for k in b.get_u8():
		forecast.append(Vector2(center.x + b.get_16(), center.y + b.get_16()))
	if not forecast.is_empty():
		forecast_age = b.get_u8() / 100.0
	allies.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var code := b.get_u8()
		allies.append([x, y, code & 1, FLEE_TIME, -1, 0.0, 0.0, code & 2 != 0])
	waves.clear()
	for k in b.get_u8():
		var age := b.get_u16() / 100.0
		var angle := b.get_u8() / 255.0 * TAU
		waves.append([age, angle, b.get_u8(), 0, 0, 0.0])


## Im Abbild: Wellen altern weiter, Bild nach dem Zustand; fällt das Modell, meldet es game.frontier_down (einmal).
func replica_frame(dt: float) -> void:
	for wave in waves:
		wave[0] = float(wave[0]) + dt
	if not forecast.is_empty():
		forecast_age += dt
	var slot := boss()
	_look(slot)
	var e := game.enemies
	if slot >= 0:
		_watch = slot
		_watch_serial = e.serial[slot]
	elif _watch >= 0:
		if e.serial[_watch] == _watch_serial and e.state[_watch] == Enemies.DYING and not _reported:
			_reported = true
			game.frontier_down.emit()
		_watch = -1


## Feierabend (Bosses.clear) und neue Runde: alles weg, auch die Beobachtung.
func clear() -> void:
	waves.clear()
	forecast.clear()
	allies.clear()
	tune_a = -1
	tune_b = -1
	replica.clear()
	think_share = 0.0
	_watch = -1
	_reported = false
	if arena_r > 0.0:
		_end_arena()
	thinking = false
	_reset_habits()
