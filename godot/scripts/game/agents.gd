class_name Agents
extends RefCounted
## Orchestrator und Subagents auf dem Cloud-Campus (Kartenbaum, Ebene 2; Wunsch von chrizz vom 20.10.2026, Plan in
## docs/kartenbaum.md). Der Orchestrator ist der KI-Transformationsberater der Finance Bros: Er macht nichts selbst,
## sondern verteilt Aufträge an Subagents (Praktikanten), die parallel arbeiten und ihm berichten. Die Frage ist immer:
## Boss oder Boten?
##
## Orchestrator (Elite, gelenkt über Bosses.state): hält KEEP_NEAR bis KEEP_FAR Abstand und wechselt die Seite. Alle
## FAN_EVERY Sekunden (der erste FAN_FIRST nach dem Auftritt) und nur im Bild (Game.seen_rect, sonst wartet der Takt)
## holt er FAN_WARN lang aus (act WINDUP: Warndreieck, Glühen, Lichtpunkte am Boden) und schickt drei Subagents los,
## ab FAN_MORE_REPORTS Berichten vier; höchstens OWN_MAX eigene und MAP_MAX auf der Karte. Je Subagent unterwegs nimmt
## er SHIELD_EACH weniger Schaden, höchstens SHIELD_MAX. Kontext (CONTEXT Kästchen, auf niedrig CONTEXT_LOW): Ein Bericht
## mit Ergebnis gibt ein goldenes (Orchestrator und Subagents treffen GOLD_POWER härter, er läuft GOLD_SPEED schneller),
## ein erledigter Subagent ein graues. Ist der Kontext voll, kommt die Kompaktierung: COMPACT_WARN Papierwirbel, dann
## steht er COMPACT_TIME still, nimmt COMPACT_DAMAGE-fachen Schaden und hat keinen Schild; danach bleibt ein Kästchen.
##
## Subagents (gelenkt, Aufträge in JOBS): Recherche umkreist die nächste Figur, Budget saugt an der dichtesten
## Token-Stelle um den Orchestrator Tokens ein (Pickups.eat, höchstens cap; erledigt gibt es refund-mal zurück),
## Audit streicht eine Pizza, einen Magneten oder einen Not-Aus im Bild nach einem Countdown (wer es vorher einsammelt,
## schickt ihn ohne Ergebnis heim). Nach JOB_TIME Sekunden geben sie auf. Mit Ergebnis gehen sie zurück und berichten
## (REPORT_REACH), dann sind sie weg. Fällt der Orchestrator oder kappt ein Kettentreffer (Shell-Skript, KI-Agent) den
## Faden, werden sie Waisen: ORPHAN_TIME stehen mit „???“, dann zerfallen sie in ORPHAN_TOKENS Tokens und was sie trugen.
## Der Zähler „orphans“ (Erfolg Waisenprozesse) entsteht erst beim Fall eines Orchestrators.
##
## Fair und lesbar: Fäden in Auftragsfarbe zum Orchestrator, gestrichelt auf dem Hinweg, durchgezogen auf dem Rückweg
## (Bosses.beams, Art 1 bis 3, +4 zurück), Bildzeichen mit Fortschritt über den Köpfen, ✓ nach Erfolg, Kästchen und
## Schildpunkte am Balken des Orchestrators. Schaden nur durch Berührung. Bots: Subagents mit Beute sind Beute
## (loot_points). Online gehen Kontext, Aufträge und Fortschritt mit dem Spielstand (encode/decode), im Abbild zeichnen
## die Felder replica_*. Zufall nur aus game.rng. Gehört zu Bosses (agents) wie BossPhases.

## Fan-out: erster nach, dann alle, so lange angekündigt, so viele (ab FAN_MORE_REPORTS Berichten FAN_MORE), so weit um ihn
const FAN_FIRST := 3.0
const FAN_EVERY := 13.0
const FAN_WARN := 0.8
const FAN_COUNT := 3
const FAN_MORE := 4
const FAN_MORE_REPORTS := 3
const FAN_RING := 28.0
## Höchstens so viele eigene Subagents je Orchestrator und so viele auf der Karte
const OWN_MAX := 6
const MAP_MAX := 10
## „Nicht zuständig“: weniger Schaden je Subagent unterwegs, höchstens so viel
const SHIELD_EACH := 0.15
const SHIELD_MAX := 0.45
## Kontext: Kästchen (auf niedrig weniger), Stärkung je goldenem
const CONTEXT := 5
const CONTEXT_LOW := 3
const GOLD_POWER := 0.10
const GOLD_SPEED := 0.05
## Kompaktierung: Ankündigung, Stillstand, Schaden in dieser Zeit
const COMPACT_WARN := 1.0
const COMPACT_TIME := 4.0
const COMPACT_DAMAGE := 2.0
## Abstand des Orchestrators zur Figur, Seitenwechsel
const KEEP_NEAR := 140.0
const KEEP_FAR := 200.0
const SIDE_TIME := Vector2(1.2, 2.6)
## Aufträge: Zeit, Bericht in diesem Abstand; Waisen stehen so lange und zerfallen in so viele Tokens
const JOB_TIME := 12.0
const REPORT_REACH := 16.0
const ORPHAN_TIME := 1.5
const ORPHAN_TOKENS := 3
## Fortschritt über dem Kopf in Stufen
const STEPS := 8
## Aufträge (Kennung = Platz in JOBS)
const RESEARCH := 0
const BUDGET := 1
const AUDIT := 2
## Je Auftrag: Leben (mal Spawner.hp_scale), Tempo; Recherche: Abstand und Dauer des Umkreisens; Budget: beladen,
## Suchradius um den Orchestrator, Abstand zu jeder Figur, mindestens so viel Token-Wert, Saugradius, Dauer, höchstens
## so viel, Heilung je Token-Wert beim Bericht (höchstens heal_max des Lebens), Rückgabe beim Erledigen; Audit: zurück,
## Reichweite zum Ziel, Countdown, Ankunft
const JOBS := [
	{"hp": 24.0, "speed": 72.0, "orbit": 150.0, "time": 3.0},
	{"hp": 40.0, "speed": 52.0, "loaded": 40.0, "search": 400.0, "clear": 120.0, "min": 20.0, "radius": 40.0, "time": 2.5,
		"cap": 60.0, "heal": 3.0, "heal_max": 0.15, "refund": 1.5},
	{"hp": 30.0, "speed": 60.0, "back": 45.0, "reach": 450.0, "countdown": 4.0, "arrive": 16.0},
]
## Phasen eines Subagents: hin, bei der Arbeit, zurück, Waise
const OUT := 0
const WORK := 1
const BACK := 2
const ORPHAN := 3
## Budget: Raster für die dichteste Token-Stelle
const BUCKET := 40.0
## Bits je Orchestrator im Spielstand
const BIT_WARN := 1
const BIT_STILL := 2
const BIT_FAN := 4
## Farben der Fäden und Bildzeichen je Auftrag
const COLORS := [Color(0.45, 0.72, 1.0), Color(1.0, 0.82, 0.3), Color(1.0, 0.38, 0.32)]
const PICS := [Hazards.PIC_LUPE, Hazards.PIC_SACK, Hazards.PIC_PEN]
## Unbesetzt (Elternteil im Spielstand)
const NOBODY := 0xFFFF

var bosses: Bosses
var game: Game
## Im Abbild (Online-Koop) vom Server: Platz → [Gold, Grau, Bits, Schild]; Platz → [Elternteil, Auftrag, Phase,
## Ergebnis, Fortschritt, Arbeitsstelle, Countdown]
var replica_orchs := {}
var replica_agents := {}
## Fäden und Haken, wiederverwendet
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Ein Orchestrator oder Subagent kommt (Bosses.register). Ein Subagent ohne Fan-out (Testtaste, Tests) ist gleich eine
## Waise; seinen Auftrag setzt _fan_out danach.
func register(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	if e.kind[slot] == EnemyTypes.ORCHESTRATOR:
		info["orch"] = true
		info["fan"] = FAN_FIRST
		info["winding"] = 0.0
		info["fan_count"] = 0
		info["gold"] = 0
		info["grey"] = 0
		info["reports"] = 0
		info["compact"] = 0.0
		info["still"] = 0.0
		info["swirl"] = 0.0
		info["side"] = 1.0 if game.rng.randf() < 0.5 else -1.0
		info["leg"] = game.rng.randf_range(SIDE_TIME.x, SIDE_TIME.y)
		info["power0"] = e.power[slot]
		info["speed0"] = e.speed[slot]
		info["out"] = 0
		return
	info["agent"] = true
	info["parent"] = -1
	info["parent_serial"] = 0
	info["job"] = RESEARCH
	info["phase"] = ORPHAN
	info["left"] = JOB_TIME
	info["work"] = 0.0
	info["goal"] = Vector2(e.px[slot], e.py[slot])
	info["pickup"] = -1
	info["pickup_kind"] = -1
	info["carry"] = 0.0
	info["result"] = false
	info["orbit"] = 0.0
	info["orphan"] = 0.0
	info["countdown"] = 0.0


## Kontext voll ab so vielen Kästchen (auf niedrig weniger).
func limit() -> int:
	return CONTEXT_LOW if str(game.effort.get("id", "")) == "niedrig" else CONTEXT


# ---------------------------------------------------------------------------
# Orchestrator

func step_orchestrator(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if float(info["compact"]) > 0.0:
		# Kompaktierung angekündigt: Papierwirbel um ihn, er steht
		bosses.walk(slot, at, 0.0)
		info["compact"] = float(info["compact"]) - dt
		info["swirl"] = float(info["swirl"]) - dt
		if float(info["swirl"]) <= 0.0:
			info["swirl"] = 0.2
			var spin := Vector2.from_angle(game.time * 9.0) * 14.0
			game.effects.poof(at.x + spin.x, at.y - 8.0 + spin.y * 0.6)
		if float(info["compact"]) <= 0.0:
			info["still"] = COMPACT_TIME
			e.act[slot] = Tactics.DASH
		return
	if float(info["still"]) > 0.0:
		# Kompaktierung: steht still, doppelter Schaden, kein Schild (damage_factor); Pose wie beim Ausführen
		bosses.walk(slot, at, 0.0)
		e.act[slot] = Tactics.DASH
		info["still"] = float(info["still"]) - dt
		if float(info["still"]) <= 0.0:
			# Zusammenfassung: ein Kästchen bleibt, golden, wenn vorher eins golden war
			var golden := int(info["gold"]) > 0
			info["gold"] = 1 if golden else 0
			info["grey"] = 0 if golden else 1
			e.act[slot] = Tactics.CHASE
			_strengthen(slot, info)
		return
	if float(info["winding"]) > 0.0:
		bosses.walk(slot, at, 0.0)
		info["winding"] = float(info["winding"]) - dt
		if float(info["winding"]) <= 0.0:
			_fan_out(slot, info)
		return
	if int(info["gold"]) + int(info["grey"]) >= limit():
		info["compact"] = COMPACT_WARN
		info["swirl"] = 0.0
		bosses.say(slot, "orchestrator_compact")
		Sfx.play("compact")
		return
	_keep_distance(slot, info, at, dt)
	info["fan"] = float(info["fan"]) - dt
	if float(info["fan"]) > 0.0:
		return
	info["fan"] = 0.0
	# Fällig: nur im Bild und unter den Grenzen, sonst wartet der Takt
	var count := _fan_size(slot, info)
	if count <= 0 or not game.seen_rect().has_point(at):
		return
	info["winding"] = FAN_WARN
	info["fan_count"] = count
	e.act[slot] = Tactics.WINDUP
	Sfx.play("windup", 0.9)


## Abstand halten wie der Unternehmensberater: zu weit heran, zu nah zurück, dazwischen seitwärts mit Seitenwechsel.
func _keep_distance(slot: int, info: Dictionary, at: Vector2, dt: float) -> void:
	var prey := game.nearest_player(at).position
	var off := prey - at
	var d := off.length()
	var speed := float(info["speed0"]) * (1.0 + GOLD_SPEED * int(info["gold"]))
	if d > KEEP_FAR:
		bosses.walk(slot, prey, speed)
	elif d < KEEP_NEAR and d > 0.5:
		bosses.walk(slot, at - off / d * 40.0, speed * 0.8)
	else:
		info["leg"] = float(info["leg"]) - dt
		if float(info["leg"]) <= 0.0:
			info["side"] = -float(info["side"])
			info["leg"] = game.rng.randf_range(SIDE_TIME.x, SIDE_TIME.y)
		var side := off.orthogonal().normalized() * float(info["side"]) if d > 0.5 else Vector2.RIGHT
		bosses.walk(slot, at + side * 40.0, speed * 0.5)


## Wie viele Subagents der nächste Fan-out bringt: drei, ab FAN_MORE_REPORTS Berichten vier, unter den Grenzen.
func _fan_size(slot: int, info: Dictionary) -> int:
	var wanted := FAN_MORE if int(info["reports"]) >= FAN_MORE_REPORTS else FAN_COUNT
	var own := 0
	var all := 0
	var e := game.enemies
	for other in bosses.state:
		var entry: Dictionary = bosses.state[other]
		if not entry.has("agent") or not e.is_alive(other):
			continue
		all += 1
		if _child_of(entry, slot):
			own += 1
	return maxi(0, mini(wanted, mini(OWN_MAX - own, MAP_MAX - all)))


## Lichtpunkte des Fan-outs um die Mitte at (fester Winkel, damit das Abbild sie ohne eigene Daten zeichnet).
static func spots(at: Vector2, count: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in count:
		out.append(at + Vector2.from_angle(-PI * 0.5 + TAU * k / maxf(1.0, count)) * FAN_RING)
	return out


## Fan-out: die Subagents an den Lichtpunkten, je mit Auftrag, Leben und Tempo des Auftrags, stärker je goldenem
## Kästchen. Die Grenzen (OWN_MAX, MAP_MAX) gelten noch einmal beim Losschicken: Seit der Ankündigung kann ein anderer
## Orchestrator Subagents geschickt haben (Befund von Codex); die Lichtpunkte bleiben wie angekündigt.
func _fan_out(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	e.act[slot] = Tactics.CHASE
	info["fan"] = FAN_EVERY
	var at := Vector2(e.px[slot], e.py[slot])
	var budget := _budget_spot(at)
	var audits := PackedInt32Array()
	var gold := int(info["gold"])
	var sent := 0
	var first := -1
	var room := mini(int(info["fan_count"]), _fan_size(slot, info))
	for spot in spots(at, int(info["fan_count"])):
		if sent >= room:
			break
		var job := RESEARCH
		var target := -1
		match sent:
			1:
				if budget.x < INF:
					job = BUDGET
			2:
				target = _audit_target(at, audits)
				if target >= 0:
					job = AUDIT
				elif budget.x < INF:
					job = BUDGET
		var child := e.spawn(EnemyTypes.SUBAGENT, spot.x, spot.y, game.spawner.hp_scale())
		if child < 0:
			break
		sent += 1
		if first < 0:
			first = child
		var spec: Dictionary = JOBS[job]
		var scale := e.hp[child] / float(EnemyTypes.TYPES[EnemyTypes.SUBAGENT]["hp"])
		e.hp[child] = float(spec["hp"]) * scale
		e.hp_max[child] = e.hp[child]
		e.speed[child] = float(spec["speed"])
		e.power[child] *= 1.0 + GOLD_POWER * gold
		var agent: Dictionary = bosses.state[child]
		agent["parent"] = slot
		agent["parent_serial"] = e.serial[slot]
		agent["job"] = job
		agent["phase"] = OUT
		match job:
			BUDGET:
				agent["goal"] = budget
			AUDIT:
				audits.append(target)
				agent["pickup"] = target
				agent["pickup_kind"] = int(game.pickups.kind[target])
				agent["goal"] = Vector2(game.pickups.px[target], game.pickups.py[target])
	info["fan_count"] = 0
	if sent > 0:
		Sfx.play("delegate")
		bosses.say(slot, "orchestrator_delegate")
		bosses.say(first, "subagent_go")


## Die 40-px-Zelle mit dem meisten Token-Wert in JOBS[BUDGET]["search"] um at, mindestens „clear“ von jeder Figur und
## mit mindestens „min“ Wert (Eimer in einem Durchlauf über die Tokens); sonst Vector2(INF, INF).
func _budget_spot(at: Vector2) -> Vector2:
	var spec: Dictionary = JOBS[BUDGET]
	var search := float(spec["search"])
	var clear := float(spec["clear"])
	var pk := game.pickups
	var buckets := {}
	for i in pk.high:
		if pk.alive[i] == 0 or pk.kind[i] != Pickups.TOKEN or pk.pulled[i] == 1:
			continue
		var p := Vector2(pk.px[i], pk.py[i])
		if p.distance_squared_to(at) > search * search:
			continue
		var cell := Vector2i(floori(p.x / BUCKET), floori(p.y / BUCKET))
		buckets[cell] = float(buckets.get(cell, 0.0)) + pk.value[i]
	var best := Vector2(INF, INF)
	var best_value := float(spec["min"]) - 0.001
	for cell: Vector2i in buckets:
		var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * BUCKET
		if float(buckets[cell]) <= best_value:
			continue
		if game.players.any(func(figure: Player) -> bool: return figure.position.distance_to(middle) < clear):
			continue
		best_value = float(buckets[cell])
		best = middle
	return best


## Das nächste Fundstück im Bild für ein Audit (Pizza, Magnet, Not-Aus, nicht schon vergeben), höchstens „reach“ weit;
## sonst −1. Snackautomaten und Aktenkoffer sind kein Ziel.
func _audit_target(at: Vector2, taken: PackedInt32Array) -> int:
	var reach := float(JOBS[AUDIT]["reach"])
	var view := game.seen_rect()
	var pk := game.pickups
	var busy := taken.duplicate()
	for other in bosses.state:
		var entry: Dictionary = bosses.state[other]
		if entry.has("agent") and int(entry["job"]) == AUDIT and int(entry["phase"]) != ORPHAN:
			busy.append(int(entry["pickup"]))
	var best := -1
	var best_d2 := reach * reach
	for i in pk.high:
		if pk.alive[i] == 0 or pk.pulled[i] == 1 or i in busy:
			continue
		var kind := int(pk.kind[i])
		if kind != Pickups.PIZZA and kind != Pickups.MAGNET and kind != Pickups.NOTAUS:
			continue
		var p := Vector2(pk.px[i], pk.py[i])
		var d2 := p.distance_squared_to(at)
		if d2 < best_d2 and view.has_point(p):
			best_d2 = d2
			best = i
	return best


## Schaden und Tempo nach den goldenen Kästchen (Tempo rechnet _keep_distance mit).
func _strengthen(slot: int, info: Dictionary) -> void:
	game.enemies.power[slot] = float(info["power0"]) * (1.0 + GOLD_POWER * int(info["gold"]))


# ---------------------------------------------------------------------------
# Subagents

func _child_of(agent: Dictionary, parent: int) -> bool:
	return int(agent["parent"]) == parent and int(agent["phase"]) != ORPHAN \
		and game.enemies.serial[parent] == int(agent["parent_serial"])


func _parent_alive(agent: Dictionary) -> bool:
	var parent := int(agent["parent"])
	return game.enemies.is_alive(parent) and game.enemies.serial[parent] == int(agent["parent_serial"]) \
		and bosses.state.has(parent)


func step_agent(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if int(info["phase"]) != ORPHAN and not _parent_alive(info):
		_orphan(slot, info)
	var job := int(info["job"])
	var spec: Dictionary = JOBS[job]
	match int(info["phase"]):
		ORPHAN:
			bosses.walk(slot, at, 0.0)
			info["orphan"] = float(info["orphan"]) + dt
			if float(info["orphan"]) >= ORPHAN_TIME:
				_decay(slot, info)
			return
		BACK:
			var parent := int(info["parent"])
			var home := Vector2(e.px[parent], e.py[parent])
			var speed := float(spec.get("back", spec["speed"]))
			if job == BUDGET and float(info["carry"]) > 0.0:
				speed = float(spec["loaded"])
			bosses.walk(slot, home, speed)
			if at.distance_to(home) <= REPORT_REACH + e.radius[parent]:
				_report(slot, info)
			return
	info["left"] = float(info["left"]) - dt
	if float(info["left"]) <= 0.0:
		# Max. Schritte erreicht: ohne Ergebnis zurück (was er trägt, bringt er trotzdem)
		info["result"] = false
		info["phase"] = BACK
		bosses.say(slot, "subagent_abort")
		return
	match job:
		RESEARCH:
			_research(slot, info, at, spec, dt)
		BUDGET:
			_budget(slot, info, at, spec, dt)
		AUDIT:
			_audit(slot, info, at, spec, dt)


## Recherche: zur nächsten Figur, dann „orbit“ Pixel um sie herum, „time“ Sekunden lang.
func _research(slot: int, info: Dictionary, at: Vector2, spec: Dictionary, dt: float) -> void:
	var prey := game.nearest_player(at).position
	var orbit := float(spec["orbit"])
	var speed := float(spec["speed"])
	if int(info["phase"]) == OUT:
		var off := at - prey
		bosses.walk(slot, prey + (off.normalized() if off.length() > 0.5 else Vector2.RIGHT) * orbit, speed)
		if off.length() <= orbit + 12.0:
			info["phase"] = WORK
			info["orbit"] = off.angle()
			bosses.say(slot, "subagent_research")
		return
	info["orbit"] = float(info["orbit"]) + speed / orbit * dt
	bosses.walk(slot, prey + Vector2.from_angle(float(info["orbit"])) * orbit, speed)
	info["work"] = float(info["work"]) + dt
	if float(info["work"]) >= float(spec["time"]):
		info["result"] = true
		info["phase"] = BACK


## Budget: zur Token-Stelle, dort „time“ Sekunden im Radius saugen, gleichmäßig (je Sekunde höchstens cap / time), bis
## höchstens „cap“: Der Saugkreis steht also die ganze Zeit da, und wer schnell ist, holt sich die Tokens vorher oder
## erledigt ihn.
func _budget(slot: int, info: Dictionary, at: Vector2, spec: Dictionary, dt: float) -> void:
	var goal: Vector2 = info["goal"]
	if int(info["phase"]) == OUT:
		bosses.walk(slot, goal, float(spec["speed"]))
		if at.distance_to(goal) <= 8.0:
			info["phase"] = WORK
			bosses.say(slot, "subagent_budget")
		return
	bosses.walk(slot, at, 0.0)
	var room := minf(float(spec["cap"]) - float(info["carry"]), float(spec["cap"]) / float(spec["time"]) * dt)
	if room > 0.0:
		var eaten := game.pickups.eat(at.x, at.y, float(spec["radius"]), room)
		if eaten > 0.0:
			info["carry"] = float(info["carry"]) + eaten
			game.enemies.xp[slot] += eaten
	info["work"] = float(info["work"]) + dt
	if float(info["work"]) >= float(spec["time"]) or float(info["carry"]) >= float(spec["cap"]):
		info["result"] = float(info["carry"]) > 0.0
		info["phase"] = BACK


## Audit: zum Fundstück, dort ein Countdown, dann ist es gestrichen. Ist es vorher weg (eingesammelt, angezogen),
## geht er ohne Ergebnis heim.
func _audit(slot: int, info: Dictionary, at: Vector2, spec: Dictionary, dt: float) -> void:
	var pk := game.pickups
	var i := int(info["pickup"])
	var goal: Vector2 = info["goal"]
	if i < 0 or i >= pk.high or pk.alive[i] == 0 or pk.pulled[i] == 1 or int(pk.kind[i]) != int(info["pickup_kind"]) \
			or Vector2(pk.px[i], pk.py[i]).distance_to(goal) > 2.0:
		info["result"] = false
		info["phase"] = BACK
		return
	if int(info["phase"]) == OUT:
		bosses.walk(slot, goal, float(spec["speed"]))
		if at.distance_to(goal) <= float(spec["arrive"]):
			info["phase"] = WORK
			info["countdown"] = float(spec["countdown"])
		return
	bosses.walk(slot, at, 0.0)
	info["countdown"] = float(info["countdown"]) - dt
	if float(info["countdown"]) <= 0.0:
		pk.take(i)
		info["result"] = true
		info["phase"] = BACK
		bosses.say(slot, "subagent_audit")


## Zurück beim Orchestrator: mit Ergebnis ein goldenes Kästchen (Budget heilt ihn), dann ist der Subagent weg.
func _report(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var parent := int(info["parent"])
	var boss: Dictionary = bosses.state.get(parent, BossPhases.NONE)
	if bool(info["result"]) and boss.has("orch"):
		if int(boss["gold"]) + int(boss["grey"]) < limit():
			boss["gold"] = int(boss["gold"]) + 1
		boss["reports"] = int(boss["reports"]) + 1
		_strengthen(parent, boss)
		if int(info["job"]) == BUDGET:
			var spec: Dictionary = JOBS[BUDGET]
			var heal := minf(float(spec["heal"]) * float(info["carry"]), float(spec["heal_max"]) * e.hp_max[parent])
			e.hp[parent] = minf(e.hp_max[parent], e.hp[parent] + heal)
		Sfx.play("report")
		var lines: Array = EnemyTypes.SAYINGS["subagent_done"]
		game.effects.text(e.px[slot] - 30.0, e.py[slot] - 22.0, Lang.t(lines[0]), COLORS[int(info["job"])])
	e.remove(slot)
	bosses.state.erase(slot)


## Der Faden reißt: Waise, steht kurz mit „???“.
func _orphan(slot: int, info: Dictionary) -> void:
	info["phase"] = ORPHAN
	info["orphan"] = 0.0
	game.enemies.act[slot] = Tactics.CHASE
	bosses.say(slot, "subagent_orphan")


## Eine Waise zerfällt: ORPHAN_TOKENS Tokens und was sie trug.
func _decay(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var carry := float(info["carry"])
	if carry > 0.0 and game.recording():
		# Rundenstatistik: Gefressenes kommt zurück, ist nicht noch einmal gefallen
		game.pickups.returned(carry)
	game.effects.poof(at.x, at.y)
	for k in ORPHAN_TOKENS:
		var spot := at + Vector2.from_angle(TAU * k / ORPHAN_TOKENS) * 6.0
		game.pickups.spawn_token(spot.x, spot.y, 1.0)
	game.pickups.spawn_token(at.x, at.y, carry)
	e.remove(slot)
	bosses.state.erase(slot)


## Ein Kettentreffer (Shell-Skript, KI-Agent) kappt den Faden: sofort Waise.
func cut(slot: int) -> void:
	if not game.enemies.is_alive(slot):
		return
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	if not info.has("agent") or int(info["phase"]) == ORPHAN:
		return
	_orphan(slot, info)
	bosses.say(slot, "subagent_cut")


## Gefallen (Game.on_kill über Bosses.on_down): Ein Orchestrator lässt seine Subagents als Waisen zurück und merkt, wie
## viele unterwegs waren (Zähler „orphans“, erst hier angelegt); ein Subagent gibt seinem Orchestrator ein graues
## Kästchen, ein erledigtes Budget gibt mehr zurück, als es trug.
func on_down(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	if info.has("orch"):
		var out := 0
		for other in bosses.state:
			var agent: Dictionary = bosses.state[other]
			if agent.has("agent") and e.is_alive(other) and _child_of(agent, slot):
				out += 1
				_orphan(other, agent)
		game.counters["orphans"] = maxi(int(game.counters.get("orphans", 0)), out)
		game.effects.text(e.px[slot] - 34.0, e.py[slot] - 36.0, Lang.t("Ich eskaliere das!"), Color("#c9ccd6"))
		return
	if not info.has("agent"):
		return
	if int(info["phase"]) != ORPHAN and _parent_alive(info):
		var boss: Dictionary = bosses.state[int(info["parent"])]
		if int(boss["gold"]) + int(boss["grey"]) < limit():
			boss["grey"] = int(boss["grey"]) + 1
	var carry := float(info["carry"])
	if carry > 0.0:
		var refund := float(JOBS[BUDGET]["refund"]) - 1.0
		game.pickups.spawn_token(e.px[slot], e.py[slot] - 4.0, carry * refund)
		game.effects.text(e.px[slot] - 40.0, e.py[slot] - 26.0, Lang.t("Budget zurückgefordert!"), Color("#ffd35a"))


## Wie viel Schaden ein Orchestrator nimmt: bei der Kompaktierung COMPACT_DAMAGE, sonst weniger je Subagent unterwegs.
func damage_factor(_slot: int, info: Dictionary) -> float:
	if float(info.get("still", 0.0)) > 0.0:
		return COMPACT_DAMAGE
	return 1.0 - minf(SHIELD_MAX, SHIELD_EACH * int(info.get("out", 0)))


## Je Schritt nach dem Verhalten (Bosses.update): Subagents unterwegs je Orchestrator zählen (für den Schild, der je
## Treffer nachgeschlagen wird). Ist der Schild gerade voll geworden, sagt er es („Warte auf die Agents …“).
func update(_dt: float) -> void:
	var e := game.enemies
	var counts := {}
	var orchs := 0
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("orch"):
			orchs += 1
		elif info.has("agent") and int(info["phase"]) != ORPHAN and e.is_alive(slot):
			var parent := int(info["parent"])
			counts[parent] = int(counts.get(parent, 0)) + 1
	if orchs == 0:
		return
	var full := roundi(SHIELD_MAX / SHIELD_EACH)
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("orch"):
			var out := int(counts.get(slot, 0))
			if out >= full and int(info["out"]) < full and e.is_alive(slot):
				bosses.say(slot, "orchestrator_shield")
			info["out"] = out


## Gibt es gerade etwas von Orchestrator oder Subagents (für die Bots; im Abbild vom Server)?
func active() -> bool:
	if game.replica:
		return not (replica_orchs.is_empty() and replica_agents.is_empty())
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("orch") or info.has("agent"):
			return true
	return false


## Für die Bots: Subagents mit Beute (Ergebnis oder Getragenes) als [Lage, Wert].
func loot_points() -> Array:
	var out: Array = []
	var e := game.enemies
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("agent") or not e.is_alive(slot):
			continue
		var carry := float(info["carry"])
		if bool(info["result"]) or carry > 0.0:
			out.append([Vector2(e.px[slot], e.py[slot]), 3.0 + carry / 20.0])
	return out


## Fäden für Bosses.beams: [Orchestrator, Subagent, Art] mit Art 1 + Auftrag, auf dem Rückweg + 4.
func threads() -> Array:
	var out: Array = []
	var e := game.enemies
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("agent") or int(info["phase"]) == ORPHAN or not e.is_alive(slot) or not _parent_alive(info):
			continue
		out.append([int(info["parent"]), slot, 1 + int(info["job"]) + (4 if int(info["phase"]) == BACK else 0)])
	return out


# ---------------------------------------------------------------------------
# Ansicht: dieselben Einträge am Gerät (aus dem Zustand) und im Abbild (vom Server)

## Je Orchestrator [Platz, Gold, Grau, Bits, Schild, Zahl der Lichtpunkte].
func _orch_views() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica_orchs:
			var entry: Array = replica_orchs[slot]
			out.append([slot, entry[0], entry[1], int(entry[2]) & 15, entry[3], int(entry[2]) >> 4])
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("orch"):
			continue
		var bits := (BIT_WARN if float(info["compact"]) > 0.0 else 0) | (BIT_STILL if float(info["still"]) > 0.0 else 0) \
			| (BIT_FAN if float(info["winding"]) > 0.0 else 0)
		var shield := 0 if float(info["still"]) > 0.0 else mini(int(info["out"]), roundi(SHIELD_MAX / SHIELD_EACH))
		out.append([slot, int(info["gold"]), int(info["grey"]), bits, shield, int(info["fan_count"])])
	return out


## Je Subagent [Platz, Elternteil (−1), Auftrag, Phase, Ergebnis, Fortschritt 0 bis STEPS, Arbeitsstelle, Countdown].
func _agent_views() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica_agents:
			var entry: Array = replica_agents[slot]
			out.append([slot] + entry)
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("agent"):
			continue
		var parent := int(info["parent"]) if _parent_alive(info) else -1
		var spot: Vector2 = info["goal"]
		if int(info["job"]) == BUDGET and int(info["phase"]) == WORK:
			spot = Vector2(game.enemies.px[slot], game.enemies.py[slot])
		out.append([slot, parent, int(info["job"]), int(info["phase"]), bool(info["result"]), _progress(info), spot,
			float(info["countdown"])])
	return out


## Fortschritt eines Auftrags in STEPS Stufen.
static func _progress(info: Dictionary) -> int:
	var spec: Dictionary = JOBS[int(info["job"])]
	if bool(info["result"]):
		return STEPS
	var share := 0.0
	match int(info["job"]):
		AUDIT:
			if int(info["phase"]) == WORK:
				share = 1.0 - float(info["countdown"]) / float(spec["countdown"])
		_:
			share = float(info["work"]) / float(spec["time"])
	return clampi(floori(share * STEPS), 0, STEPS)


## Über allem (Bosses._draw): Fäden in einem Aufruf (gestrichelt hin, durchgezogen zurück), Bildzeichen mit Fortschritt
## und Haken über den Subagents, Kontext-Kästchen und Schildpunkte am Balken der Orchestratoren. Ohne sie (Ebene 1) gleich
## wieder raus, ohne etwas anzulegen.
func draw(canvas: CanvasItem) -> void:
	if not active():
		return
	var e := game.enemies
	var view := game.view_rect().grow(60.0)
	_lines.clear()
	_colors.clear()
	for beam in bosses.beams():
		var art := int(beam[2])
		if art < 1 or not e.is_alive(int(beam[0])) or not e.is_alive(int(beam[1])):
			continue
		var a := Vector2(e.px[beam[0]], e.py[beam[0]] - 14.0)
		var b := Vector2(e.px[beam[1]], e.py[beam[1]] - 8.0)
		if not (view.has_point(a) or view.has_point(b)):
			continue
		var color: Color = COLORS[(art - 1) & 3]
		if art >= 5:
			_lines.append_array([a, b])
			_colors.append(Color(color, 0.75))
		else:
			var length := a.distance_to(b)
			var dir := (b - a) / maxf(length, 0.001)
			var shift := fmod(game.time * 18.0, 8.0)
			var k := shift
			while k < length:
				_lines.append_array([a + dir * k, a + dir * minf(length, k + 4.0)])
				_colors.append(Color(color, 0.55))
				k += 8.0
	var pics: Array = []
	for entry in _agent_views():
		var slot := int(entry[0])
		if not e.is_alive(slot):
			continue
		var head := Vector2(e.px[slot], e.py[slot] - e.lift[slot] - 18.0 * e.sprites[slot].scale.y - 9.0)
		if not view.has_point(head) or int(entry[3]) == ORPHAN:
			continue
		var job := int(entry[2])
		pics.append([head, PICS[job]])
		# Fortschritt: STEPS Striche unter dem Bildzeichen
		var done := int(entry[5])
		for k in STEPS:
			var spot := Rect2(head.x - STEPS + k * 2, head.y + 8.0, 1.0, 2.0)
			canvas.draw_rect(spot, Color(COLORS[job], 1.0) if k < done else Color(0.1, 0.1, 0.14, 0.7))
		if bool(entry[4]):
			# Haken nach Erfolg
			var c := head + Vector2(7.0, -6.0)
			_lines.append_array([c, c + Vector2(2, 2), c + Vector2(2, 2), c + Vector2(6, -3)])
			_colors.append(Color(0.45, 1.0, 0.55))
			_colors.append(Color(0.45, 1.0, 0.55))
	if not _lines.is_empty():
		canvas.draw_multiline_colors(_lines, _colors, 1.0)
	for pic in pics:
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(pic[0] - Vector2(8, 8), Vector2(16, 16)), Hazards.pic(pic[1]))
	var full := limit()
	for entry in _orch_views():
		var slot := int(entry[0])
		if not e.is_alive(slot):
			continue
		var top := Vector2(e.px[slot] - 12.0, e.py[slot] - e.lift[slot] - 22.0 * e.sprites[slot].scale.y)
		if not view.has_point(top):
			continue
		var gold := int(entry[1])
		var grey := int(entry[2])
		for k in full:
			var box := Rect2(top.x + k * 5.0, top.y + 4.0, 3.0, 3.0)
			canvas.draw_rect(box.grow(1.0), Color(0.05, 0.04, 0.08, 0.85))
			var color := Color(1.0, 0.82, 0.3) if k < gold else (Color(0.62, 0.64, 0.7) if k < gold + grey else Color(0.18, 0.18, 0.24))
			canvas.draw_rect(box, color)
		for k in int(entry[4]):
			canvas.draw_rect(Rect2(top.x + 26.0 + (k % 3) * 3.0, top.y - 1.0 + floorf(k / 3.0) * 3.0, 2.0, 2.0), Color(0.55, 0.85, 1.0))


## Am Boden (Bosses.ground): Lichtpunkte des Fan-outs, Saugkreis des Budgets, roter gestrichelter Kreis mit Countdown
## (vier Punkte) beim Audit.
func draw_ground(canvas: CanvasItem) -> void:
	if not active():
		return
	var e := game.enemies
	var view := game.view_rect().grow(60.0)
	var t := game.time
	for entry in _orch_views():
		var slot := int(entry[0])
		if int(entry[3]) & BIT_FAN == 0 or not e.is_alive(slot):
			continue
		var pulse := 0.5 + 0.5 * sin(t * 14.0)
		for spot in spots(Vector2(e.px[slot], e.py[slot]), int(entry[5])):
			var at := spot + Vector2(0.0, Hazards.FLOOR)
			canvas.draw_circle(at, 5.0 + 2.0 * pulse, Color(0.7, 0.9, 1.0, 0.25 + 0.3 * pulse))
			canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 2)), Color(1, 1, 1, 0.9))
	_lines.clear()
	_colors.clear()
	var dots: Array = []
	for entry in _agent_views():
		if int(entry[3]) != WORK:
			continue
		var spot: Vector2 = entry[6]
		var at := spot + Vector2(0.0, Hazards.FLOOR)
		if not view.has_point(at):
			continue
		match int(entry[2]):
			BUDGET:
				var r := float(JOBS[BUDGET]["radius"])
				canvas.draw_circle(at, r, Color(1.0, 0.82, 0.3, 0.10 + 0.06 * sin(t * 10.0)))
				var spin := -t * 2.0
				for k in 16:
					if k % 2 == 0:
						var from := TAU * k / 16.0 + spin
						_lines.append_array([at + Vector2.from_angle(from) * r, at + Vector2.from_angle(from + TAU / 16.0) * r])
						_colors.append(Color(1.0, 0.85, 0.35, 0.7))
			AUDIT:
				var r := 14.0
				for k in 16:
					if k % 2 == 0:
						var from := TAU * k / 16.0 + t
						_lines.append_array([at + Vector2.from_angle(from) * r, at + Vector2.from_angle(from + TAU / 16.0) * r])
						_colors.append(Color(1.0, 0.3, 0.25, 0.9))
				dots.append([at, ceili(float(entry[7]))])
	if not _lines.is_empty():
		canvas.draw_multiline_colors(_lines, _colors, 1.0)
	for dot in dots:
		var at: Vector2 = dot[0]
		for k in 4:
			var lit := k < int(dot[1])
			canvas.draw_rect(Rect2(at.x - 7.0 + k * 4.0, at.y + 17.0, 2.0, 2.0), Color(1.0, 0.3, 0.25) if lit else Color(0.2, 0.08, 0.08, 0.7))


# ---------------------------------------------------------------------------
# Spielstand (Online-Koop)

## Orchestratoren (Platz, Gold, Grau, Bits mit der Zahl der Lichtpunkte darüber, Schild) und Subagents (Platz,
## Elternteil, Auftrag | Phase << 2 | Ergebnis << 4, Fortschritt, Arbeitsstelle relativ zur Mitte, Countdown).
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var orchs := _orch_views()
	b.put_u8(mini(orchs.size(), 255))
	for k in mini(orchs.size(), 255):
		var entry: Array = orchs[k]
		b.put_u16(int(entry[0]))
		b.put_u8(int(entry[1]))
		b.put_u8(int(entry[2]))
		b.put_u8(int(entry[3]) | (int(entry[5]) << 4))
		b.put_u8(int(entry[4]))
	var agents := _agent_views()
	b.put_u8(mini(agents.size(), 255))
	for k in mini(agents.size(), 255):
		var entry: Array = agents[k]
		var spot: Vector2 = entry[6]
		b.put_u16(int(entry[0]))
		b.put_u16(NOBODY if int(entry[1]) < 0 else int(entry[1]))
		b.put_u8(int(entry[2]) | (int(entry[3]) << 2) | ((1 if entry[4] else 0) << 4))
		b.put_u8(int(entry[5]))
		b.put_16(clampi(roundi(spot.x - center.x), -32768, 32767) if spot.x < INF else 0)
		b.put_16(clampi(roundi(spot.y - center.y), -32768, 32767) if spot.y < INF else 0)
		b.put_u8(clampi(roundi(float(entry[7]) * 10.0), 0, 255))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica_orchs.clear()
	replica_agents.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		replica_orchs[slot] = [b.get_u8(), b.get_u8(), b.get_u8(), b.get_u8()]
	for k in b.get_u8():
		var slot := b.get_u16()
		var parent := b.get_u16()
		var code := b.get_u8()
		var progress := b.get_u8()
		var spot := Vector2(center.x + b.get_16(), center.y + b.get_16())
		# Die zwei Bits fassen vier Aufträge, JOBS hat drei: ein beschädigter Wert darf PICS und COLORS nicht überlaufen
		# (Befund von Codex)
		replica_agents[slot] = [-1 if parent == NOBODY else parent, mini(code & 3, JOBS.size() - 1), (code >> 2) & 3,
			(code >> 4) & 1 == 1, progress, spot, b.get_u8() / 10.0]


## Im Abbild: Countdown weiterlaufen lassen.
func replica_frame(dt: float) -> void:
	for slot in replica_agents:
		var entry: Array = replica_agents[slot]
		entry[6] = maxf(0.0, float(entry[6]) - dt)


func clear() -> void:
	replica_orchs.clear()
	replica_agents.clear()
