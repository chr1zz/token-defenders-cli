class_name Hyperscaler
extends RefCounted
## Der Hyperscaler, Endboss des Cloud-Campus um 17 Uhr (Kartenbaum, Ebene 2; docs/kartenbaum.md): riesig, im Anzug,
## mit Wolke statt Beinen, drei Phasen (BossPhases, Plan „hyperscaler“: Lift and Shift, ab 66 % Auto-Scaling, ab 33 %
## Region-Ausfall). Gehört zu Bosses (hyper) wie Agents und Subscriptions; Bosses verteilt nur (register, step_*,
## on_down, damage_factor, attack_sprint, attack_lockin, Zeichnen, Bots, Spielstand).
##
## Alle Phasen:
## - Migrations-Sprint (BossPhases „sprint“): Er bleibt SPRINT_WARN stehen (act WINDUP), die Bahn liegt am Boden
##   (Hazards.CHARGE, Bots weichen aus), dann stürmt er mit SPRINT_SPEED über die Stelle, wo die Figur gleich ist, bis
##   SPRINT_OVERSHOOT dahinter; wer im Weg steht, wird berührt. Wo er landet, bleibt eine Datenwolke (LatencyRule.drop).
## - Vendor Lock-in (BossPhases „lockin“): ein Stecker am Boden (Bosses.MARK_LOCKIN, LOCK_WARN angekündigt); wer dann
##   höchstens LOCK_REACH davon steht, hängt LOCK_TIME lang an einem Anker (Sorte ANCHOR) und kommt nur LEASH weit weg
##   (tether in Player.moved). Wer den Anker trifft, bis er fällt, ist sofort frei.
## Ab Phase 2 (Auto-Scaling):
## - Replikate: erst eines, unter SECOND_SHARE zwei, Nachschub nach SCALE_EVERY. Replikate nehmen nur REPLICA_DAMAGE
##   des Schadens, die Primärinstanz mit der goldenen Krone den vollen. Alle CROWN_EVERY Sekunden und wenn ein Replikat
##   fällt, springt die Krone hörbar (Tausch der Lage mit einem Replikat: Platz, Pflichttermin, großer Balken und das
##   Ziel der Bots bleiben bei der Primärinstanz).
## - Egress-Gebühren: Um die Primärinstanz liegt seine Region (REGION); wer draußen steht, zahlt je EGRESS_TICK Leben
##   (Game.Hurt.EGRESS). Nach einem Phasenwechsel, einem Sprint und einem Sprung der Krone erst nach GRACE.
## Ab Phase 3 (Region-Ausfall): Ein Viertel um die Primärinstanz (OUTAGE_ARC bis OUTAGE_RADIUS) fällt aus und brennt
## (Game.Hurt.OUTAGE); alle OUTAGE_EVERY Sekunden dreht es eine Viertelrunde im Uhrzeigersinn weiter, OUTAGE_WARN vorher
## steht das nächste gestrichelt am Boden, ein Uhrzeiger zeigt die Richtung.
##
## Bots: Bahn, Stecker und Einschläge sehen sie über Hazards und Bosses.marks; blocks und danger zeigen Region und
## Ausfall. Online gehen Primärinstanz, Phase, Ausfall und Anker mit dem Spielstand (encode/decode).

## Replikate nehmen so viel des Schadens (nur die Primärinstanz mit der Krone nimmt vollen)
const REPLICA_DAMAGE := 0.25
## Scheitel über der Körpermitte im großen Bild (hyperscaler_gross.png, Bildzeilen), für die Krone
const HEAD_BIG := 51.0
## Migrations-Sprint: Ankündigung, Tempo, wie weit über das Ziel hinaus, Länge der Bahn, ihre Breite
const SPRINT_WARN := 1.0
const SPRINT_SPEED := 300.0
const SPRINT_OVERSHOOT := 140.0
const SPRINT_MIN := 200.0
const SPRINT_MAX := 380.0
const SPRINT_WIDTH := 52.0
## Phasen des Sprints (info „sprint“)
const IDLE := 0
const WINDUP := 1
const DASH := 2
## Vendor Lock-in: Ankündigung (Bosses.MARK_LIFE), Reichweite des Steckers, Dauer, Länge der Leine
const LOCK_WARN := 0.9
const LOCK_REACH := 36.0
const LOCK_TIME := 4.0
const LEASH := 56.0
## Auto-Scaling: zweites Replikat unter diesem Anteil am Leben, Nachschub, Abstand beim Erscheinen, Sprung der Krone
const SECOND_SHARE := 0.5
const SCALE_EVERY := 8.0
const SCALE_FIRST := 1.6
const SCALE_RING := 60.0
const CROWN_EVERY := 11.0
const CROWN_FLY := 0.4
## Egress: Radius der Region, Takt, Schaden je Sekunde (mal Spawner.power_scale), Schonzeit
const REGION := 240.0
const EGRESS_TICK := 0.5
const EGRESS_DAMAGE := 6.0
const GRACE := 2.0
## Region-Ausfall: Reichweite, Breite des Viertels, Takt der Drehung, Ankündigung, Schaden je Sekunde
const OUTAGE_RADIUS := 420.0
const OUTAGE_ARC := PI * 0.5
const OUTAGE_EVERY := 8.0
const OUTAGE_WARN := 1.5
const OUTAGE_DAMAGE := 8.0
## Bots: Rand, ab dem sie die Region meiden, und so viel Gefahr zählen Egress und Ausfall (HumanPilot._danger)
const BOT_MARGIN := 16.0
const EGRESS_DANGER := 2.0
const OUTAGE_DANGER := 3.0
## Spielstand: keine Primärinstanz, Bits
const NOBODY := 0xFFFF
const BIT_REGION := 1
const BIT_OUTAGE := 2
const BIT_SECTOR := 4
## Zeichnen: Striche des Rings um die Region
const DASHES := 48

var bosses: Bosses
var game: Game
## Angekündigte Stecker: [x, y, Restzeit]
var locks: Array = []
## Wer am Anker hängt: [Nummer der Figur, Platz des Ankers, seine Nummer (Enemies.serial), Restzeit]
var leashes: Array = []
## Einmal je Runde der Hinweis zum Anker und zur Region
var told_lock := false
## Krone im Flug nach einem Sprung: [von, Alter]; leer ohne
var crown_fly: Array = []
## Im Abbild vom Server: Primärinstanz, Bits, Winkel des Viertels, Zeit bis zur Drehung, Anker [Figur, Platz]
var replica := {}
var _dashes := PackedVector2Array()
var _lines := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Primärinstanz, Replikat oder Anker kommt (Bosses.register; die Phasen startet Bosses über „plan“).
func register(_slot: int, info: Dictionary) -> void:
	match int(info["kind"]):
		EnemyTypes.HYPERSCALER:
			info["hyper"] = "primary"
			info["sprint"] = IDLE
			info["left"] = 0.0
			info["dir"] = Vector2.RIGHT
			info["length"] = 0.0
			info["seen"] = 0
			info["grace"] = 0.0
			info["scale"] = SCALE_FIRST
			info["crown"] = CROWN_EVERY
			info["egress"] = EGRESS_TICK
			info["outage"] = false
			info["angle"] = 0.0
			info["turn"] = 0.0
			info["burn"] = EGRESS_TICK
		EnemyTypes.REPLICA:
			info["hyper"] = "replica"
		_:
			info["hyper"] = "anchor"


## Primärinstanz: läuft auf die nächste Figur zu oder sprintet (die übrigen Angriffe macht BossPhases).
func step_primary(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if int(info["sprint"]) != IDLE and info.has("plan") and BossPhases.damage_blocked(info["plan"]):
		# Phasenwechsel: Der Sprint fällt aus
		_stop(slot, info)
	match int(info["sprint"]):
		WINDUP:
			bosses.walk(slot, at, 0.0)
			info["left"] = float(info["left"]) - dt
			if float(info["left"]) <= 0.0:
				info["sprint"] = DASH
				info["left"] = float(info["length"]) / SPRINT_SPEED
				e.act[slot] = Tactics.DASH
				Sfx.play("migrate")
		DASH:
			var dir: Vector2 = info["dir"]
			e.steer_x[slot] = dir.x * SPRINT_SPEED
			e.steer_y[slot] = dir.y * SPRINT_SPEED
			info["left"] = float(info["left"]) - dt
			if float(info["left"]) <= 0.0:
				_stop(slot, info)
				var rule := _latency()
				if rule != null:
					rule.drop(Vector2(e.px[slot], e.py[slot]))
				# Die Region ist mitgesprungen: erst nach der Schonzeit kostet das Draußen
				info["grace"] = maxf(float(info["grace"]), GRACE)
				game.effects.poof(e.px[slot], e.py[slot])
				game.shake = maxf(game.shake, 0.2)
		_:
			bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


## Replikat: läuft heran.
func step_replica(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	bosses.walk(slot, game.nearest_player(Vector2(e.px[slot], e.py[slot])).position, e.speed[slot])


## Anker: steht.
func step_anchor(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	bosses.walk(slot, Vector2(e.px[slot], e.py[slot]), 0.0)


## Migrations-Sprint (BossPhases „sprint“ über Bosses.attack_sprint): Bahn über die Stelle, wo die nächste Figur nach
## der Ankündigung ist, und ein Stück darüber hinaus.
func sprint(slot: int, info: Dictionary) -> void:
	if not info.has("sprint") or int(info["sprint"]) != IDLE:
		return
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var off := _near(prey.position + prey.velocity * SPRINT_WARN, at) - at
	var dir := off.normalized() if off.length() > 1.0 else Vector2.RIGHT
	var length := clampf(off.length() + SPRINT_OVERSHOOT, SPRINT_MIN, SPRINT_MAX)
	info["sprint"] = WINDUP
	info["left"] = SPRINT_WARN
	info["dir"] = dir
	info["length"] = length
	e.act[slot] = Tactics.WINDUP
	game.hazards.lane(Hazards.CHARGE, slot, at.x, at.y, dir.x, dir.y, length, SPRINT_WIDTH, SPRINT_WARN,
		length / SPRINT_SPEED + 0.1)
	Sfx.play("windup", 0.7)
	if game.rng.randf() < 0.4:
		bosses.say(slot, "hyper_sprint")


## Sprint vorbei oder abgebrochen: Die Bahn geht mit (Hazards: Besitzer wieder im CHASE).
func _stop(slot: int, info: Dictionary) -> void:
	info["sprint"] = IDLE
	game.enemies.act[slot] = Tactics.CHASE


## Vendor Lock-in (BossPhases „lockin“ über Bosses.attack_lockin): Stecker dorthin, wo die nächste Figur gleich ist;
## nicht auf eine, die schon hängt.
func lockin(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
	if prey.downed or tethered(prey.index):
		return
	var aim := prey.position + prey.velocity * LOCK_WARN * 0.5
	locks.append([aim.x, aim.y, LOCK_WARN])
	bosses.marks.append([aim.x, aim.y, 0.0, Bosses.MARK_LOCKIN])
	Sfx.play("windup", 1.4)
	if game.rng.randf() < 0.5:
		bosses.say(slot, "hyper_lockin")


## Je Schritt nach dem Verhalten (Bosses.update): Stecker schnappen zu, Leinen laufen ab, dann nach der Phase der
## Primärinstanz Replikate und Krone, Egress und Ausfall.
func update(dt: float) -> void:
	var e := game.enemies
	var k := 0
	while k < locks.size():
		var lock: Array = locks[k]
		lock[2] = float(lock[2]) - dt
		if float(lock[2]) > 0.0:
			k += 1
			continue
		locks.remove_at(k)
		_snap(Vector2(lock[0], lock[1]))
	k = 0
	while k < leashes.size():
		var entry: Array = leashes[k]
		entry[3] = float(entry[3]) - dt
		var anchor := int(entry[1])
		var holds := e.is_alive(anchor) and e.serial[anchor] == int(entry[2])
		var figure := _figure(int(entry[0]))
		if holds and float(entry[3]) > 0.0 and figure != null and not figure.downed:
			k += 1
			continue
		leashes.remove_at(k)
		if holds:
			game.effects.poof(e.px[anchor], e.py[anchor])
			e.remove(anchor)
		if figure != null:
			game.effects.text(figure.position.x - 24.0, figure.position.y - 34.0, Lang.t("Losgekommen!"), Color("#7fd8ff"))
	if not crown_fly.is_empty():
		crown_fly[1] = float(crown_fly[1]) + dt
		if float(crown_fly[1]) >= CROWN_FLY:
			crown_fly.clear()
	var slot := _primary()
	if slot < 0:
		return
	var info: Dictionary = bosses.state[slot]
	var phase := _phase(info)
	if phase != int(info["seen"]):
		_enter(slot, info, phase)
	if phase < 1:
		return
	_scale(slot, info, dt)
	if float(info["grace"]) > 0.0:
		info["grace"] = float(info["grace"]) - dt
	else:
		_egress(slot, info, dt)
	if phase >= 2:
		_outage(slot, info, dt)


## Phase der Primärinstanz (0 ohne Plan).
static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


## Neue Phase: Schonzeit, Ansage der Regel, Takt der Replikate und des Ausfalls von vorn.
func _enter(slot: int, info: Dictionary, phase: int) -> void:
	info["seen"] = phase
	info["grace"] = GRACE
	info["egress"] = EGRESS_TICK
	if phase == 1:
		info["scale"] = SCALE_FIRST
		info["crown"] = CROWN_EVERY
		game.announce(Lang.t("Egress-Gebühren: Bleib in seiner Region!"))
	elif phase >= 2:
		var e := game.enemies
		var at := Vector2(e.px[slot], e.py[slot])
		var prey := game.nearest_player(at)
		info["outage"] = false
		var seen := _near(prey.position, at)
		info["angle"] = (seen - at).angle() if seen.distance_to(at) > 1.0 else 0.0
		info["turn"] = GRACE + OUTAGE_WARN
		info["burn"] = EGRESS_TICK
		game.announce(Lang.t("Region-Ausfall: Raus aus dem roten Viertel!"))


## Stecker schnappt zu: Wer nah genug steht und noch frei ist, hängt an einem neuen Anker.
func _snap(at: Vector2) -> void:
	var e := game.enemies
	for figure in game.players:
		if figure.downed or tethered(figure.index) or _near(figure.position, at).distance_to(at) > LOCK_REACH:
			continue
		var anchor := e.spawn(EnemyTypes.ANCHOR, at.x, at.y, game.spawner.hp_scale())
		if anchor < 0:
			continue
		leashes.append([figure.index, anchor, e.serial[anchor], LOCK_TIME])
		Sfx.play("lockin")
		if not told_lock:
			told_lock = true
			game.announce(Lang.t("Vendor Lock-in! Triff den Anker, um loszukommen."))


## Replikate nachziehen und die Krone springen lassen.
func _scale(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var others := _replicas(-1)
	var wanted := 1 if _phase(info) == 1 and bosses.boss_share(slot) > SECOND_SHARE else 2
	if others.size() < wanted:
		info["scale"] = float(info["scale"]) - dt
		if float(info["scale"]) <= 0.0:
			info["scale"] = SCALE_EVERY
			var spot := Vector2(e.px[slot], e.py[slot]) + Vector2.from_angle(game.rng.randf() * TAU) * SCALE_RING
			if e.spawn(EnemyTypes.REPLICA, spot.x, spot.y, game.spawner.boss_scale()) >= 0:
				game.effects.poof(spot.x, spot.y)
				Sfx.play("migrate", 1.3)
				if game.rng.randf() < 0.5:
					bosses.say(slot, "hyper_scale")
	if others.is_empty():
		return
	info["crown"] = float(info["crown"]) - dt
	if float(info["crown"]) <= 0.0:
		info["crown"] = CROWN_EVERY
		swap(slot, others[game.rng.randi_range(0, others.size() - 1)])


## Replikate, die stehen (ohne das auf Platz except).
func _replicas(except: int) -> Array:
	var e := game.enemies
	var out: Array = []
	for other in bosses.state:
		if other != except and str(bosses.state[other].get("hyper", "")) == "replica" and e.is_alive(other):
			out.append(other)
	return out


## Die Krone springt: Primärinstanz und Replikat tauschen die Lage (der Platz der Primärinstanz bleibt Pflichttermin
## und großer Balken). Ein laufender Sprint fällt aus, Egress hat kurz Schonzeit.
func swap(slot: int, other: int) -> void:
	var e := game.enemies
	var info: Dictionary = bosses.state[slot]
	if int(info["sprint"]) != IDLE:
		_stop(slot, info)
	var from := Vector2(e.px[slot], e.py[slot])
	e.px[slot] = e.px[other]
	e.py[slot] = e.py[other]
	e.px[other] = from.x
	e.py[other] = from.y
	for i in [slot, other]:
		e.kx[i] = 0.0
		e.ky[i] = 0.0
		game.effects.poof(e.px[i], e.py[i])
	crown_fly = [from, 0.0]
	info["grace"] = maxf(float(info["grace"]), GRACE * 0.5)
	Sfx.play("crown")
	game.effects.text(e.px[slot] - 22.0, e.py[slot] - 60.0, Lang.t("Failover!"), Color("#ffd35a"))
	if game.rng.randf() < 0.4:
		bosses.say(slot, "hyper_crown")


## Egress: Wer außerhalb der Region steht, zahlt im Takt.
func _egress(slot: int, info: Dictionary, dt: float) -> void:
	info["egress"] = float(info["egress"]) - dt
	if float(info["egress"]) > 0.0:
		return
	info["egress"] = float(info["egress"]) + EGRESS_TICK
	var e := game.enemies
	var middle := Vector2(e.px[slot], e.py[slot])
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(_near(middle, figure.position)) > REGION:
			game.hurt_player(EGRESS_DAMAGE * EGRESS_TICK * game.spawner.power_scale(), figure, Game.Hurt.EGRESS, slot)
			game.effects.text(figure.position.x - 18.0, figure.position.y - 30.0, Lang.t("Egress!"), Color("#ff7a5a"))


## Region-Ausfall: erst angekündigt, dann brennt das Viertel und dreht alle OUTAGE_EVERY Sekunden weiter.
func _outage(slot: int, info: Dictionary, dt: float) -> void:
	info["turn"] = float(info["turn"]) - dt
	if float(info["turn"]) <= 0.0:
		if bool(info["outage"]):
			info["angle"] = wrapf(float(info["angle"]) + OUTAGE_ARC, -PI, PI)
		info["outage"] = true
		info["turn"] = OUTAGE_EVERY
		Sfx.play("outage")
	if not bool(info["outage"]):
		return
	info["burn"] = float(info["burn"]) - dt
	if float(info["burn"]) > 0.0:
		return
	info["burn"] = float(info["burn"]) + EGRESS_TICK
	var e := game.enemies
	var middle := Vector2(e.px[slot], e.py[slot])
	for figure in game.players:
		if not figure.downed and in_sector(figure.position, _near(middle, figure.position), float(info["angle"])):
			game.hurt_player(OUTAGE_DAMAGE * EGRESS_TICK * game.spawner.power_scale(), figure, Game.Hurt.OUTAGE, slot)


## Metaverse (WrapRule): ein Punkt at im Abbild nächst p, damit Region, Viertel, Sprint und Stecker durch den Torus gelten
## (die Primärinstanz kann knapp jenseits des Portals im anderen Abbild liegen); sonst at.
func _near(at: Vector2, p: Vector2) -> Vector2:
	return WrapRule.near(at, p) if game.wrap != null else at


## Liegt p im Viertel um middle mit dieser Mitte (Winkel)?
static func in_sector(p: Vector2, middle: Vector2, angle: float) -> bool:
	var off := p - middle
	if off.length_squared() > OUTAGE_RADIUS * OUTAGE_RADIUS:
		return false
	if off.length_squared() < 1.0:
		return true
	return absf(angle_difference(angle, off.angle())) <= OUTAGE_ARC * 0.5


## Gefallen (Game.on_kill über Bosses.on_down): Fällt ein Replikat, springt die Krone und Nachschub kommt nach
## SCALE_EVERY; fällt die Primärinstanz, sind Stecker und Anker weg.
func on_down(slot: int, info: Dictionary) -> void:
	match str(info.get("hyper", "")):
		"replica":
			var primary := _primary()
			if primary < 0:
				return
			var main: Dictionary = bosses.state[primary]
			main["scale"] = SCALE_EVERY
			var others := _replicas(slot)
			if not others.is_empty():
				main["crown"] = CROWN_EVERY
				swap(primary, others[game.rng.randi_range(0, others.size() - 1)])
			else:
				Sfx.play("crown", 0.8)
		"primary":
			locks.clear()
			var e := game.enemies
			for entry in leashes:
				var anchor := int(entry[1])
				if e.is_alive(anchor) and e.serial[anchor] == int(entry[2]):
					e.remove(anchor)
			leashes.clear()


## Wie viel Schaden ein Teil nimmt (Replikate weniger).
func damage_factor(_slot: int, info: Dictionary) -> float:
	return REPLICA_DAMAGE if str(info.get("hyper", "")) == "replica" else 1.0


## Gibt es gerade etwas vom Hyperscaler (für die Bots)?
func active() -> bool:
	if game.replica:
		return not replica.is_empty() and int(replica.get("slot", NOBODY)) != NOBODY
	if not leashes.is_empty() or not locks.is_empty():
		return true
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("hyper"):
			return true
	return false


## Platz der Primärinstanz, −1 ohne.
func _primary() -> int:
	var e := game.enemies
	for slot in bosses.state:
		if str(bosses.state[slot].get("hyper", "")) == "primary" and e.is_alive(slot):
			return slot
	return -1


## Hängt diese Figur an einem Anker?
func tethered(index: int) -> bool:
	for entry in _anchors():
		if int(entry[0]) == index:
			return true
	return false


## Leinen als [Figur, Platz des Ankers] (am Gerät aus dem Zustand, im Abbild vom Server).
func _anchors() -> Array:
	if game.replica:
		return replica.get("anchors", [])
	var out: Array = []
	for entry in leashes:
		out.append([int(entry[0]), int(entry[1])])
	return out


## Player.moved: Wer am Anker hängt, kommt nur LEASH weit weg (auch im Abbild für die eigene Figur).
func tether(index: int, to: Vector2) -> Vector2:
	if leashes.is_empty() and (not game.replica or replica.get("anchors", []).is_empty()):
		return to
	var e := game.enemies
	for entry in _anchors():
		if int(entry[0]) != index:
			continue
		var anchor := int(entry[1])
		if anchor < 0 or anchor >= e.px.size():
			continue
		var at := Vector2(e.px[anchor], e.py[anchor])
		# Metaverse: durch den Torus gemessen (Anker und Figur können auf zwei Seiten des Portals liegen)
		var off := to - at if game.wrap == null else WrapRule.delta(at, to)
		if off.length() > LEASH:
			return to - off + off.normalized() * LEASH
	return to


## Was die Bots und das Bild über die Primärinstanz wissen müssen: Platz, Phase ab 1 (Region), Ausfall an, Winkel,
## Zeit bis zur Drehung; leer ohne (im Abbild vom Server).
func _view() -> Dictionary:
	if game.replica:
		var slot := int(replica.get("slot", NOBODY))
		if slot == NOBODY or not game.enemies.is_alive(slot):
			return BossPhases.NONE
		var bits := int(replica.get("bits", 0))
		return {"slot": slot, "region": bits & BIT_REGION != 0, "outage": bits & BIT_OUTAGE != 0,
			"sector": bits & BIT_SECTOR != 0, "angle": float(replica.get("angle", 0.0)), "turn": float(replica.get("turn", 0.0))}
	var slot := _primary()
	if slot < 0:
		return BossPhases.NONE
	var info: Dictionary = bosses.state[slot]
	var phase := int(info["seen"])
	return {"slot": slot, "region": phase >= 1, "outage": bool(info["outage"]), "sector": phase >= 2,
		"angle": float(info["angle"]), "turn": float(info["turn"])}


## Für den Autopiloten: außerhalb der Region (mit Rand) oder im Viertel, das gerade brennt oder angekündigt ist (wie am
## Boden gezeigt).
func blocks(p: Vector2) -> bool:
	var view := _view()
	if view.is_empty() or not bool(view["region"]):
		return false
	var e := game.enemies
	var middle := _near(Vector2(e.px[int(view["slot"])], e.py[int(view["slot"])]), p)
	if p.distance_to(middle) > REGION - BOT_MARGIN:
		return true
	if not bool(view["sector"]):
		return false
	var angle := float(view["angle"])
	if bool(view["outage"]) and in_sector(p, middle, angle):
		return true
	if float(view["turn"]) <= OUTAGE_WARN or not bool(view["outage"]):
		return in_sector(p, middle, _next(view))
	return false


## Für den Autopiloten v1: Richtung zur Primärinstanz, wenn p außerhalb ihrer Region liegt (mit BOT_MARGIN Puffer
## nach innen), sonst null.
func home(p: Vector2) -> Vector2:
	var view := _view()
	if view.is_empty() or not bool(view["region"]):
		return Vector2.ZERO
	var e := game.enemies
	var off := _near(Vector2(e.px[int(view["slot"])], e.py[int(view["slot"])]), p) - p
	return off.normalized() if off.length() > REGION - BOT_MARGIN else Vector2.ZERO


## Für das Spielermodell: Gefahr an p in at Sekunden (Egress draußen, Ausfall im Viertel zu dieser Zeit).
func danger(p: Vector2, at: float) -> float:
	var view := _view()
	if view.is_empty() or not bool(view["region"]):
		return 0.0
	var e := game.enemies
	var middle := _near(Vector2(e.px[int(view["slot"])], e.py[int(view["slot"])]), p)
	var total := EGRESS_DANGER if p.distance_to(middle) > REGION else 0.0
	if bool(view["sector"]):
		var later := at >= float(view["turn"])
		if (later or bool(view["outage"])) and in_sector(p, middle, _next(view) if later else float(view["angle"])):
			total += OUTAGE_DANGER
	return total


## Das Viertel nach der nächsten Drehung (vor dem ersten Ausfall das erste).
static func _next(view: Dictionary) -> float:
	return wrapf(float(view["angle"]) + (OUTAGE_ARC if bool(view["outage"]) else 0.0), -PI, PI)


## Über allem (Bosses._draw): Krone über der Primärinstanz (im Flug nach einem Sprung), Kabel und Stecker der Anker.
func draw(canvas: CanvasItem) -> void:
	var view := _view()
	var anchors := _anchors()
	if view.is_empty() and anchors.is_empty():
		return
	var e := game.enemies
	if not view.is_empty():
		var slot := int(view["slot"])
		# Auf dem Scheitel (Körpermitte ist Bildzeile 18 von 32, als Endboss des Orts im großen Bild 51 Zeilen über der
		# Körpermitte), unter den Sprechblasen
		var rows := HEAD_BIG if e.crowned[slot] == 1 else 17.0
		var head := Vector2(e.px[slot], e.py[slot] - e.lift[slot] - rows * e.sprites[slot].scale.y - 5.0)
		var at := head + Vector2(0.0, sin(game.time * 3.0) * 1.5)
		if not crown_fly.is_empty():
			var u := clampf(float(crown_fly[1]) / CROWN_FLY, 0.0, 1.0)
			var from: Vector2 = crown_fly[0]
			at = (from + Vector2(0.0, head.y - e.py[slot])).lerp(head, u) + Vector2(0.0, -sin(u * PI) * 30.0)
		# Doppelt so groß wie die anderen Zeichen: Sie zeigt, wen man treffen muss
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(16, 24), Vector2(32, 32)), Hazards.pic(Hazards.PIC_CROWN))
	_lines.clear()
	for entry in anchors:
		var figure := _figure(int(entry[0]))
		var anchor := int(entry[1])
		if figure == null or anchor < 0 or anchor >= e.px.size() or not e.is_alive(anchor):
			continue
		var a := Vector2(e.px[anchor], e.py[anchor])
		var b := figure.position + Vector2(0.0, 2.0)
		# Kabel leicht durchhängend in drei Stücken
		var sag := Vector2(0.0, 6.0 * (1.0 - clampf(a.distance_to(b) / LEASH, 0.0, 1.0)))
		var m1 := a.lerp(b, 0.33) + sag
		var m2 := a.lerp(b, 0.66) + sag
		_lines.append_array([a, m1, m1, m2, m2, b])
	if not _lines.is_empty():
		canvas.draw_multiline(_lines, Color(0.03, 0.08, 0.14, 0.9), 4.0)
		canvas.draw_multiline(_lines, Color(0.55, 0.95, 1.0, 1.0), 2.0)
		for entry in anchors:
			var anchor := int(entry[1])
			if anchor >= 0 and anchor < e.px.size() and e.is_alive(anchor):
				var at := Vector2(e.px[anchor], e.py[anchor] - 14.0)
				canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(6, 6), Vector2(12, 12)), Hazards.pic(Hazards.PIC_PLUG))


## Am Boden (Bosses.ground): gestrichelter Ring der Region (rot, wenn eine Figur draußen steht), das ausgefallene
## Viertel, das nächste gestrichelt und der Uhrzeiger.
func draw_ground(canvas: CanvasItem) -> void:
	var view := _view()
	if view.is_empty() or not bool(view["region"]):
		return
	var e := game.enemies
	var slot := int(view["slot"])
	var middle := Vector2(e.px[slot], e.py[slot] + Hazards.FLOOR)
	var outside := false
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(_near(middle, figure.position)) > REGION:
			outside = true
	# Metaverse: auch im Abbild nächst den Figuren, wenn er jenseits des Portals steht (dort gelten Region und Viertel,
	# _near); das Bild reicht nie über eine Periode, beide Abbilder zusammen zeigen also alles, was trifft
	_draw_region(canvas, view, middle, outside)
	var seen := _near(middle, game.focus)
	if seen != middle:
		_draw_region(canvas, view, seen, outside)


func _draw_region(canvas: CanvasItem, view: Dictionary, middle: Vector2, outside: bool) -> void:
	var t := game.time
	_dashes.resize(DASHES)
	for k in DASHES / 2:
		var from := TAU * 2.0 * k / DASHES + t * 0.2
		_dashes[2 * k] = middle + Vector2.from_angle(from) * REGION
		_dashes[2 * k + 1] = middle + Vector2.from_angle(from + TAU / DASHES) * REGION
	canvas.draw_multiline(_dashes, Color(1.0, 0.4, 0.3, 0.95) if outside else Color(0.5, 0.85, 1.0, 0.8), 3.0)
	if not bool(view["sector"]):
		return
	var angle := float(view["angle"])
	if bool(view["outage"]):
		canvas.draw_colored_polygon(_wedge(middle, angle), Color(0.9, 0.12, 0.08, 0.22))
	var turn := float(view["turn"])
	if turn <= OUTAGE_WARN or not bool(view["outage"]):
		var next := _next(view)
		var edge := _wedge(middle, next)
		edge.append(edge[0])
		var pulse := 0.5 + 0.4 * absf(sin(t * 6.0))
		canvas.draw_polyline(edge, Color(1.0, 0.3, 0.2, pulse), 2.0)
	# Uhrzeiger: von der Mitte zur Kante, die als Nächstes ausfällt
	var hand := Vector2.from_angle(angle + OUTAGE_ARC * 0.5) * 46.0
	canvas.draw_line(middle, middle + hand, Color(1.0, 0.85, 0.4, 0.9), 2.0)


## Viertel als Polygon (Mitte, Bogen).
static func _wedge(middle: Vector2, angle: float) -> PackedVector2Array:
	var points := PackedVector2Array([middle])
	var pieces := 12
	for k in pieces + 1:
		points.append(middle + Vector2.from_angle(angle - OUTAGE_ARC * 0.5 + OUTAGE_ARC * k / pieces) * OUTAGE_RADIUS)
	return points


func _figure(index: int) -> Player:
	return game.players[index] if index >= 0 and index < game.players.size() else null


func _latency() -> LatencyRule:
	for rule in game.map_rules:
		if rule is LatencyRule:
			return rule
	return null


## Spielstand: Primärinstanz (NOBODY ohne), Bits (Region, Ausfall, Viertel), Winkel als Byte, Zeit bis zur Drehung in
## Zehntelsekunden, dann je Leine Figur und Platz des Ankers.
func encode(b: StreamPeerBuffer, _center: Vector2) -> void:
	var view := _view()
	if view.is_empty():
		b.put_u16(NOBODY)
	else:
		b.put_u16(int(view["slot"]))
		b.put_u8((BIT_REGION if bool(view["region"]) else 0) | (BIT_OUTAGE if bool(view["outage"]) else 0)
			| (BIT_SECTOR if bool(view["sector"]) else 0))
		b.put_u8(int(round(wrapf(float(view["angle"]), 0.0, TAU) / TAU * 256.0)) & 0xFF)
		b.put_u8(clampi(roundi(float(view["turn"]) * 10.0), 0, 255))
	var anchors := _anchors()
	b.put_u8(mini(anchors.size(), 255))
	for k in mini(anchors.size(), 255):
		b.put_u8(clampi(int(anchors[k][0]), 0, 255))
		b.put_u16(int(anchors[k][1]))


func decode(b: StreamPeerBuffer, _center: Vector2) -> void:
	replica.clear()
	var slot := b.get_u16()
	replica["slot"] = slot
	if slot != NOBODY:
		replica["bits"] = b.get_u8()
		replica["angle"] = wrapf(b.get_u8() / 256.0 * TAU, -PI, PI)
		replica["turn"] = b.get_u8() / 10.0
	var anchors: Array = []
	for k in b.get_u8():
		anchors.append([b.get_u8(), b.get_u16()])
	replica["anchors"] = anchors


## Im Abbild je Bild: Die Drehung des Ausfalls läuft weiter.
func replica_frame(dt: float) -> void:
	if replica.has("turn"):
		replica["turn"] = maxf(0.0, float(replica["turn"]) - dt)


func clear() -> void:
	locks.clear()
	leashes.clear()
	crown_fly.clear()
	replica.clear()
	told_lock = false
