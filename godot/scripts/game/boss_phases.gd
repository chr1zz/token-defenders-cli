class_name BossPhases
extends RefCounted
## Bosse mit Phasen (Kartenbaum ab Ebene 2, docs/kartenbaum.md): ein Plan je Boss (PLANS, Schlüssel „plan“ in
## EnemyTypes.TYPES) mit Phasen nach dem Anteil am Leben. Fällt das Leben unter die Schwelle der nächsten Phase, kommt
## der Phasenwechsel: Ansage, Ton, Blitz, der Boss steht kurz still und nimmt keinen Schaden (shift), danach läuft er
## mit dem Tempo und den Angriffen der neuen Phase. Ein tödlicher Treffer vor der letzten Phase bringt nur die nächste
## (Bosses.spare), und keine Phase wird übersprungen: Beim Eintritt steht das Leben auf ihrer Schwelle, was darüber
## hinaus traf, ist verloren. Gehört zu Bosses (phases). Der Zustand je Boss steht in Bosses.state unter „plan“ als eigenes
## Wörterbuch (id, phase, shift, clocks, speed0, power0, tick): Das Verhalten der Sorte hat dort eigene Schlüssel (die
## Heuschrecke etwa „phase“ als Text), so kommt sich nichts in die Quere. Nur für Sorten mit F_BOSS und F_STEERED
## (register, spare und damage_factor laufen nur für gelenkte Gegner).
##
## Angriffe als Bausteine (ATTACKS), alle angekündigt über die vorhandenen Kanäle, damit Bots, Rundenstatistik und
## Online-Koop sie ohne Weiteres sehen: strike und volley als Markierung am Boden (Bosses.MARK_STRIKE, schlägt nach
## Bosses.STRIKE_WARN ein), field als Fläche (Bosses.ZONE_FIELD, brennt nach der Vorwarnung, fällt mit dem Boss), summon
## ruft Finance Bros an seine Seite. Angegriffen wird nur im Bild (Game.seen_rect, wie bei Tactics): Ist ein Angriff
## fällig und der Boss nicht zu sehen, wartet er. Eigene Angriffe eines Bosses: Eintrag in ATTACKS (mindestens every)
## und eine Methode attack_<id>(slot, info) in Bosses. Zufall nur aus game.rng.
##
## Online geht je Boss mit Phasen die Phase mit (encode/decode, Bit 7: Phasenwechsel), die Markierungen und Flächen
## kommen über ihre eigenen Felder im Spielstand; das Hud zeigt Phase, Schwellen und Wechsel (phase_of, thresholds,
## shifting).

## So oft frischt der Boss seinen Schaden bei Berührung auf (Spawner.power_scale wächst ab 17 Uhr mit dem Zuschlag)
const POWER_TICK := 1.0
## Pläne: shift Sekunden Phasenwechsel; je Phase from Anteil am Leben, ab dem sie gilt (absteigend, die erste 1),
## name Ansage beim Eintritt (leer: keine), attacks Kennungen aus ATTACKS, speed und power Faktoren auf Tempo und Schaden
const PLANS := {
	"probe": {"shift": 1.5, "phases": [
		{"from": 1.0, "name": "", "attacks": ["strike"], "speed": 1.0, "power": 1.0},
		{"from": 0.66, "name": "Phase 2: Eskalation!", "attacks": ["volley", "summon"], "speed": 1.15, "power": 1.1},
		{"from": 0.33, "name": "Phase 3: Krisensitzung!", "attacks": ["strike", "field", "summon"], "speed": 1.3, "power": 1.25},
	]},
	# Der Hyperscaler (Cloud-Campus): Lift and Shift, Auto-Scaling ab 66 %, Region-Ausfall ab 33 %. Sprint und Lock-in
	# kommen aus Hyperscaler (über Bosses.attack_<id>), dazu dort ab Phase 2 Replikate und Egress, ab Phase 3 der Ausfall
	"hyperscaler": {"shift": 1.5, "phases": [
		{"from": 1.0, "name": "", "attacks": ["sprint", "lockin", "strike"], "speed": 1.0, "power": 1.0},
		{"from": 0.66, "name": "Phase 2: Auto-Scaling!", "attacks": ["sprint", "lockin", "volley"], "speed": 1.1, "power": 1.1},
		{"from": 0.33, "name": "Phase 3: Region-Ausfall!", "attacks": ["sprint", "lockin", "strike"], "speed": 1.2, "power": 1.2},
	]},
	# Der Krypto-Wal (Mining-Halle): Marktzyklus in allen Phasen, Kurs-Sprint und Rug Pull, ab 50 % Halving (zwei Hälften
	# mit gemeinsamem Leben: „pool“, die Schwellen gelten für die Summe, Whale), ab 25 % dazu Airdrop
	"wal": {"shift": 1.5, "pool": true, "phases": [
		{"from": 1.0, "name": "", "attacks": ["kurs", "rug"], "speed": 1.0, "power": 1.0},
		{"from": 0.5, "name": "Phase 2: Halving!", "attacks": ["kurs", "rug"], "speed": 1.05, "power": 1.0},
		{"from": 0.25, "name": "Phase 3: Airdrop!", "attacks": ["kurs", "rug", "airdrop"], "speed": 1.1, "power": 1.1},
	]},
	# Der CEO in Leather Jacket (geheimer Boss der Überstunden in der Mining-Halle): erst die Lederjacke, dann er
	# (CeoLeder); Grafikkarten, ohne Jacke dazu Chips, und die Warteschlange der Käufer
	"ceo_leder": {"shift": 2.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["gpu", "queue"], "speed": 1.0, "power": 1.0},
		{"from": 0.55, "name": "Die Lederjacke ist runter!", "attacks": ["gpu", "chips", "queue"], "speed": 1.25, "power": 1.2},
	]},
	# Die Holding (Steueroase): drei Schachteln als eigene Körper mit je einem Plan (Holding); die Phase im Hud ist die
	# Schachtel (phase_of fragt Holding). Erst Geldwäsche, dann Teleport, Kontoauszüge und Strohmänner, zuletzt nur Flucht
	"holding": {"shift": 1.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["launder"], "speed": 1.0, "power": 1.0},
	]},
	"briefkastenfirma": {"shift": 1.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["teleport", "statements", "straw"], "speed": 1.0, "power": 1.0},
	]},
	"berechtigter": {"shift": 1.0, "phases": [
		{"from": 1.0, "name": "", "attacks": [], "speed": 1.0, "power": 1.0},
	]},
	# Der Yacht-Investor (geheimer Gast der Überstunden in der Steueroase): Champagnerkorken und Bodyguards, ab der Hälfte
	# schneller und mit Korkenregen (Yacht)
	"yacht": {"shift": 2.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["corks", "guards"], "speed": 1.0, "power": 1.0},
		{"from": 0.5, "name": "Die Party ist vorbei!", "attacks": ["corks", "cork_rain", "guards"], "speed": 1.2, "power": 1.15},
	]},
	# Der Avatar-CEO (Metaverse, Ebene 3): Keynote, Avatare (Klone, nur der echte hat Beine), Reality Shift (das Kippen
	# zwischen den Ebenen läuft in AvatarCeo), Pivot to AI (kopiert die stärkste Waffe)
	"avatar_ceo": {"shift": 2.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["keynote", "avatars"], "speed": 1.0, "power": 1.0},
		{"from": 0.72, "name": "Phase 2: Avatare!", "attacks": ["clones", "keynote"], "speed": 1.1, "power": 1.05},
		{"from": 0.45, "name": "Phase 3: Reality Shift!", "attacks": ["strike", "avatars"], "speed": 1.15, "power": 1.1},
		{"from": 0.2, "name": "Phase 4: Pivot to AI!", "attacks": ["pivot", "keynote"], "speed": 1.25, "power": 1.2},
	]},
	# Der Hochfrequenzhändler (Handelssaal, Ebene 3): Front-Running, Spoofing, Handelsstopp mit Arena und Orderlinien
	# (endet nach Zeit über advance oder an der Schwelle), Margin Call nach dem Marktindex (alles in Hft)
	"hft": {"shift": 1.5, "phases": [
		{"from": 1.0, "name": "", "attacks": ["front"], "speed": 1.0, "power": 1.0},
		{"from": 0.7, "name": "Phase 2: Spoofing!", "attacks": ["spoof", "front"], "speed": 1.05, "power": 1.05},
		{"from": 0.4, "name": "Phase 3: Handelsstopp!", "attacks": ["orders"], "speed": 1.1, "power": 1.1},
		{"from": 0.25, "name": "Phase 4: Margin Call!", "attacks": ["spoof", "front"], "speed": 1.2, "power": 1.2},
	]},
	# Frontier-Modell (Singularität): Pretraining (Vorhersage), Fine-Tuning (zwei Angriffe anderer Endbosse zugleich),
	# Alignment (Verbündete, es greift schwächer an), Singularität (Ring um das Modell, Muster; Schaden nur beim Nachdenken)
	"frontier": {"shift": 2.0, "phases": [
		{"from": 1.0, "name": "", "attacks": ["predict"], "speed": 1.0, "power": 1.0},
		{"from": 0.72, "name": "Phase 2: Fine-Tuning!", "attacks": ["tune", "predict"], "speed": 1.05, "power": 1.05},
		{"from": 0.48, "name": "Phase 3: Alignment!", "attacks": ["predict", "tune"], "speed": 1.05, "power": 1.1},
		{"from": 0.25, "name": "Phase 4: Singularität!", "attacks": ["pattern"], "speed": 0.6, "power": 1.15},
	]},
}
## Angriffe: every Abstand in Sekunden (der erste nach der Hälfte), damage Schaden je Einschlag (field: je Sekunde), mal
## Spawner.power_scale beim Einschlag und mal dem Faktor der Phase; count Einschläge bzw. Gerufene, gap Abstand der
## Einschläge einer Salve, radius, warn und time der Fläche, max Flächen je Boss, kind gerufene Sorte
const ATTACKS := {
	"strike": {"every": 3.2, "count": 1, "damage": 20.0},
	"volley": {"every": 4.5, "count": 3, "damage": 16.0, "gap": 44.0},
	"field": {"every": 8.0, "radius": 56.0, "warn": 1.6, "time": 5.0, "damage": 10.0, "max": 2},
	"summon": {"every": 11.0, "count": 4, "kind": EnemyTypes.BRO},
	# Hyperscaler: Migrations-Sprint, Vendor Lock-in (Werte in Hyperscaler)
	"sprint": {"every": 7.0},
	"lockin": {"every": 12.0},
	# Krypto-Wal: Kurs-Sprint, Rug Pull, Airdrop (Werte in Whale)
	"kurs": {"every": 7.5},
	"rug": {"every": 9.0},
	"airdrop": {"every": 2.6},
	# CEO in Leather Jacket: Grafikkarte, Chips, Warteschlange (Werte in CeoLeder)
	"gpu": {"every": 2.6},
	"chips": {"every": 5.0},
	"queue": {"every": 14.0},
	# Holding: Geldwäsche; Briefkastenfirma: Teleport, Kontoauszüge, Strohmänner (Werte in Holding)
	"launder": {"every": 7.0},
	"teleport": {"every": 6.0},
	"statements": {"every": 4.0},
	"straw": {"every": 13.0},
	# Yacht-Investor: Champagnerkorken, Korkenregen, Bodyguards (Werte in Yacht)
	"corks": {"every": 2.8},
	"cork_rain": {"every": 6.5},
	"guards": {"every": 15.0},
	# Avatar-CEO: Folien, Klone mischen, Kopie der stärksten Waffe, Avatare rufen (Werte in AvatarCeo)
	"keynote": {"every": 6.0},
	"clones": {"every": 12.0},
	"pivot": {"every": 15.0},
	"avatars": {"every": 14.0},
	# Hochfrequenzhändler: Front-Running, Spoofing, Orderlinien (Werte in Hft)
	"front": {"every": 5.0},
	"spoof": {"every": 6.0},
	"orders": {"every": 3.2},
	# Frontier-Modell: Vorhersage, Fine-Tuning, Muster der Singularität (Werte in Frontier)
	"predict": {"every": 3.0},
	"tune": {"every": 6.5},
	"pattern": {"every": 1.0},
}
## Abstand eigener Angriffe ohne Eintrag in ATTACKS
const EVERY := 6.0
## Abstand der Gerufenen zum Boss
const SUMMON_RING := 34.0
## Bit für den Phasenwechsel im Spielstand
const SHIFT_BIT := 128
## Leer, zum Nachschlagen ohne neues Wörterbuch je Aufruf
const NONE := {}

var bosses: Bosses
var game: Game
## Im Abbild (Online-Koop): Platz → Phase | SHIFT_BIT, vom Server
var replica := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Der Plan einer Sorte, leer ohne Phasen.
static func plan_of(kind: int) -> Dictionary:
	if kind < 0 or kind >= EnemyTypes.TYPES.size():
		return {}
	return PLANS.get(str(EnemyTypes.TYPES[kind].get("plan", "")), {})


## Ein Boss mit Phasen kommt (Bosses.register): erste Phase, Takt der Angriffe zur Hälfte, Grundwerte merken.
func start(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var kind := e.kind[slot]
	var plan := plan_of(kind)
	if plan.is_empty():
		return
	info["plan"] = {"id": str(EnemyTypes.TYPES[kind]["plan"]), "phase": 0, "shift": 0.0, "clocks": _clocks(plan["phases"][0]),
		"speed0": e.speed[slot], "power0": float(EnemyTypes.TYPES[kind]["power"]), "tick": 0.0}


## Zwischenboss um 16 Uhr (Ebene 3, Spawner._legacy): gleich in Phase k und dort bleiben, ohne Wechsel und ohne
## Ansage; das Leben bleibt voll (es ist ohnehin nur ein Anteil des Endbosses), ein tödlicher Treffer lässt ihn fallen.
func pin(slot: int, k: int) -> void:
	var info: Dictionary = bosses.state.get(slot, NONE)
	if not info.has("plan"):
		return
	var run: Dictionary = info["plan"]
	var phases: Array = PLANS[run["id"]]["phases"]
	k = clampi(k, 0, phases.size() - 1)
	run["phase"] = k
	run["pinned"] = true
	run["clocks"] = _clocks(phases[k])
	game.enemies.speed[slot] = float(run["speed0"]) * float(phases[k]["speed"])


## Takt der Angriffe einer Phase: jeder zuerst nach der Hälfte seines Abstands.
static func _clocks(phase: Dictionary) -> Dictionary:
	var clocks := {}
	for id in phase["attacks"]:
		clocks[id] = _every(str(id)) * 0.5
	return clocks


static func _every(id: String) -> float:
	return float(ATTACKS.get(id, {}).get("every", EVERY))


## Je Schritt nach dem Verhalten der Sorte (Bosses.update): Phasenwechsel abwarten, nächste Phase nach dem Leben,
## Schaden bei Berührung auffrischen, fällige Angriffe im Bild.
func step(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var run: Dictionary = info["plan"]
	var plan: Dictionary = PLANS[run["id"]]
	var phases: Array = plan["phases"]
	var k := int(run["phase"])
	if float(run["shift"]) > 0.0:
		run["shift"] = float(run["shift"]) - dt
		e.steer_x[slot] = 0.0
		e.steer_y[slot] = 0.0
		return
	if k + 1 < phases.size() and not run.get("pinned", false) and bosses.boss_share(slot) <= float(phases[k + 1]["from"]):
		_enter(slot, run, k + 1)
		return
	var phase: Dictionary = phases[k]
	run["tick"] = float(run["tick"]) - dt
	if float(run["tick"]) <= 0.0:
		run["tick"] = POWER_TICK
		e.power[slot] = float(run["power0"]) * game.spawner.power_scale() * float(phase["power"])
	var clocks: Dictionary = run["clocks"]
	var seen := game.seen_rect().has_point(Vector2(e.px[slot], e.py[slot]))
	for id in phase["attacks"]:
		var left := float(clocks.get(id, 0.0)) - dt
		if left > 0.0:
			clocks[id] = left
		elif seen:
			clocks[id] = _every(str(id))
			_attack(slot, info, str(id))
		else:
			# Fällig, aber nicht im Bild: wartet, bis man ihn sieht
			clocks[id] = 0.0


## In die Phase k: Leben auf ihre Schwelle, Tempo und Takt neu, Ansage; so lange steht er still und nimmt keinen
## Schaden (shift). run ist der Zustand der Phasen (Bosses.state[slot]["plan"]).
func _enter(slot: int, run: Dictionary, k: int, keep := false) -> void:
	var e := game.enemies
	var plan: Dictionary = PLANS[run["id"]]
	var phase: Dictionary = plan["phases"][k]
	run["phase"] = k
	run["shift"] = float(plan["shift"])
	run["tick"] = 0.0
	# Mit gemeinsamem Leben (pool, Krypto-Wal nach dem Halving) gilt die Schwelle für die Summe aller Körper, und nur der
	# erste Körper sagt die Phase an
	var pool := bool(plan.get("pool", false))
	var quiet := pool and bosses.pool_peer_in(slot, k)
	if keep:
		pass
	elif pool:
		bosses.pool_enter(slot, float(phase["from"]))
	else:
		e.hp[slot] = e.hp_max[slot] * float(phase["from"])
	e.speed[slot] = float(run["speed0"]) * float(phase["speed"])
	e.steer_x[slot] = 0.0
	e.steer_y[slot] = 0.0
	run["clocks"] = _clocks(phase)
	if quiet:
		return
	if str(phase["name"]) != "":
		game.announce(Lang.t(str(phase["name"])), true)
	Sfx.play("boss")
	game.flash(Color(1.0, 0.55, 0.2, 0.3))
	game.shake = maxf(game.shake, 0.25)
	game.effects.poof(e.px[slot], e.py[slot])


## Vorzeitig in die nächste Phase, das Leben bleibt (Hft: Handelsstopp endet nach Zeit). In der letzten nichts.
func advance(slot: int) -> void:
	var info: Dictionary = bosses.state.get(slot, NONE)
	if not info.has("plan"):
		return
	var run: Dictionary = info["plan"]
	var k := int(run["phase"])
	if k + 1 < (PLANS[run["id"]]["phases"] as Array).size():
		_enter(slot, run, k + 1, true)


## Ein tödlicher Treffer (Bosses.spare): vor der letzten Phase nur die nächste, er bleibt (true); in der letzten fällt er.
## Bei gemeinsamem Leben (pool) fällt ein Körper, solange noch ein anderer steht.
func spare(slot: int, info: Dictionary) -> bool:
	var run: Dictionary = info["plan"]
	var plan: Dictionary = PLANS[run["id"]]
	var k := int(run["phase"])
	if k + 1 >= (plan["phases"] as Array).size() or run.get("pinned", false):
		return false
	# Gemeinsames Leben: Steht noch ein anderer Körper, fällt dieser wirklich (der andere trägt die Phasen weiter)
	if bool(plan.get("pool", false)) and bosses.pool_has_peer(slot):
		return false
	_enter(slot, run, k + 1)
	return true


## Gerade im Phasenwechsel (kein Schaden, Bosses.damage_factor)? run ist der Zustand der Phasen (Bosses.state[slot]["plan"]).
static func damage_blocked(run: Dictionary) -> bool:
	return float(run.get("shift", 0.0)) > 0.0


## Phase (ab 0) und Zahl der Phasen des Bosses auf diesem Platz, (0, 0) ohne Phasen; im Abbild vom Server.
func phase_of(slot: int) -> Vector2i:
	if slot < 0:
		return Vector2i.ZERO
	# Die Holding: Phase ist die Schachtel (aus der Sorte, also auch im Abbild)
	var nested := bosses.holding.phase_of(slot)
	if nested.y > 0:
		return nested
	var count := (plan_of(game.enemies.kind[slot]).get("phases", []) as Array).size()
	if count == 0:
		return Vector2i.ZERO
	if game.replica:
		return Vector2i(int(replica.get(slot, 0)) & (SHIFT_BIT - 1), count)
	return Vector2i(int(_run(slot).get("phase", 0)), count)


## Zustand der Phasen des Bosses auf diesem Platz, leer ohne.
func _run(slot: int) -> Dictionary:
	var info: Dictionary = bosses.state.get(slot, NONE)
	return info.get("plan", NONE)


## Schwellen der Phasen nach der ersten (Anteil am Leben), für die Striche im Balken des Hud.
func thresholds(slot: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if slot < 0:
		return out
	var phases: Array = plan_of(game.enemies.kind[slot]).get("phases", [])
	for k in range(1, phases.size()):
		out.append(float(phases[k]["from"]))
	return out


## Gerade im Phasenwechsel? (Hud: Balken in Gold; im Abbild vom Server)
func shifting(slot: int) -> bool:
	if slot < 0:
		return false
	if game.replica:
		return int(replica.get(slot, 0)) & SHIFT_BIT != 0
	return damage_blocked(_run(slot))


## Ein Angriff: auf die Stelle, wo die nächste Figur gleich ist (bis zum Einschlag), angekündigt am Boden. info ist der
## ganze Zustand des Bosses (Bosses.state[slot], die Phasen unter „plan“), den bekommen auch eigene Angriffe.
func _attack(slot: int, info: Dictionary, id: String) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var run: Dictionary = info["plan"]
	var plan: Dictionary = PLANS[run["id"]]
	var power := float(plan["phases"][int(run["phase"])]["power"])
	var spec: Dictionary = ATTACKS.get(id, {})
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * Bosses.STRIKE_WARN
	match id:
		"strike":
			for k in int(spec["count"]):
				bosses.marks.append([aim.x, aim.y, 0.0, Bosses.MARK_STRIKE, float(spec["damage"]) * power])
			Sfx.play("whip", 1.3)
		"volley":
			var dir := (aim - at).normalized() if aim.distance_to(at) > 1.0 else Vector2.RIGHT
			var count := int(spec["count"])
			for k in count:
				var spot := aim + dir * float(spec["gap"]) * (k - (count - 1) * 0.5)
				bosses.marks.append([spot.x, spot.y, 0.0, Bosses.MARK_STRIKE, float(spec["damage"]) * power])
			Sfx.play("whip", 1.1)
		"field":
			var own := 0
			for zone in bosses.zones:
				if int(zone[6]) == Bosses.ZONE_FIELD and int(zone[7]) == slot:
					own += 1
			if own < int(spec["max"]):
				# Radius geht als Byte über die Leitung (KoopSnapshot)
				var radius := minf(float(spec["radius"]), 255.0)
				bosses.zones.append([aim.x, aim.y, radius, 0.0, float(spec["warn"]), float(spec["time"]), Bosses.ZONE_FIELD,
					slot, float(spec["damage"]) * power, false, 0.0, e.serial[slot]])
				Sfx.play("windup", 0.8)
		"summon":
			var count := int(spec["count"])
			for k in count:
				var spot := at + Vector2.from_angle(TAU * k / count) * SUMMON_RING
				e.spawn(int(spec["kind"]), spot.x, spot.y, game.spawner.hp_scale())
			game.effects.poof(at.x, at.y)
			Sfx.play("teleport")
		_:
			if bosses.has_method("attack_" + id):
				bosses.call("attack_" + id, slot, info)


## Für den Spielstand (KoopSnapshot): je lebendem Boss mit Phasen Platz und Phase (Bit 7: im Wechsel).
func encode(b: StreamPeerBuffer) -> void:
	var e := game.enemies
	var entries: Array = []
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("plan") and e.is_alive(slot):
			var run: Dictionary = info["plan"]
			entries.append([slot, int(run["phase"]) | (SHIFT_BIT if damage_blocked(run) else 0)])
	b.put_u8(mini(entries.size(), 255))
	for k in mini(entries.size(), 255):
		b.put_u16(int(entries[k][0]))
		b.put_u8(int(entries[k][1]))


## Im Abbild: Phasen aus dem Spielstand.
func decode(b: StreamPeerBuffer) -> void:
	replica.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		replica[slot] = b.get_u8()


func clear() -> void:
	replica.clear()
