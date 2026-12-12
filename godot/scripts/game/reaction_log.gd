class_name ReactionLog
extends RefCounted
## Woran eine Figur scheitert, wie sie auf Angekündigtes reagiert und wie sie sammelt: für die Rundenstatistik
## (RunLog, Schema 5) und um das Spielermodell an unseren Spielern zu eichen (Autopilot v3). Gezählt wird bei
## Ereignissen: beim Treffer (Game.hurt_player mit seiner Ursache), beim Aufheben und Fallenlassen (Pickups). Je
## Schritt prüft step nur die wenigen angekündigten Gefahren gegen die eigene Lage: Bahnen, Ziellinien, Meetings und
## Geschosse aus Hazards, Landeplätze, Kisten und Verlagerungen aus Bosses.marks. Es bleiben nur Summen und Mediane,
## keine Lagen und keine Eingaben. Gemessen wird nur, solange Game.recording gilt (measuring, ohne Turbo).
##
## Schaden je Quelle, gruppiert wie tools/schaden.gd und die Statistikseite: ansturm (Investmentbanker), wurf (Folie,
## Kurszettel), sprung (Finance Bro), boss (Unterbosse und Endbosse), gedraenge (mehrere berühren die Figur zugleich),
## andere (alle übrigen Gegner), dazu die Endbosse: druckwelle (Landung der Heuschrecke), verlagerung (Outsourcer),
## kiste (Restposten des Liquidators), seit 0.17.3 ring (Kapitalabruf des Private-Equity-Partners), für die Bosse mit
## Phasen ab Ebene 2 einschlag (BossPhases: strike, volley) und flaeche (field), auf dem Cloud-Campus abo (SaaS-Vertriebler,
## Subscriptions), egress und ausfall (Egress-Gebühren und Region-Ausfall des Hyperscalers), in der Mining-Halle hitze
## (HeatRule), vom Krypto-Wal kurs (Kurs-Sprint), rugpull (Rug Pull) und airdrop (graue Kisten), vom CEO in Leather
## Jacket grafikkarte (Grafikkarten und Chips), in der Steueroase flut (tiefes Wasser bei Flut, TideRule) und jetski
## (Jetski-Investor beim Rammen, Offshore), geldwaesche (Bahn des Geldsacks der Holding) und korken (Champagnerkorken des
## Yacht-Investors in den Überstunden), im Handelssaal spoofing und orderlinie, in der Singularität muster (Wellen des
## Frontier-Modells). Die Kontoauszüge der Briefkastenfirma zählen wie Kurszettel als „wurf“. Die
## Berührung von Subagents, SaaS-Vertrieblern, dem Anker, dem Miner und
## den Käufern des CEO, dem Steuerberater zählt als „andere“, nicht als „boss“. Stromlose Bereiche und der
## Investitionsstopp machen keinen Schaden. Gezählt wird, was an Leben wirklich verloren ging. Woran die Figur
## scheiterte: die Quelle des letzten Treffers, bevor sie zu Boden ging (im Koop das letzte Mal; wer wieder aufsteht
## wie Dana, ist nicht gescheitert).
##
## Ausweichen je Art (ansturm, sprung, wurf, meeting, boss, ring; in der Mining-Halle kurs, rugpull, airdrop und
## grafikkarte, in der Steueroase flut, jetski, geldwaesche und korken, im Metaverse keynote und kopie, im Handelssaal spoofing und orderlinie, in der Singularität muster; angekündigt über Bosses.threats mit ihrer Form,
## die Flut mit der Form TideRule.SHAPE_DEEP: bedroht, wer bei der Warnung jenseits des Strands im Wasser steht): Bedroht hat eine Gefahr, wenn die Figur während der
## Vorwarnung in der Bahn, auf der Ziellinie oder im Kreis lag oder ein Wurf auf sie zuflog; ausgewichen heißt, es kam
## kein Treffer daraus (beim Meeting und beim roten Ring: nicht drin, als es begann). Die Reaktionszeit läuft von der
## ersten Bedrohung (meist die Ankündigung selbst) bis die Figur draußen ist, gezählt nur fürs Ausgewichene. Würfe
## zielen bis kurz vor dem Wurf mit (Tactics.SLIDE_LOCK), bis dahin kommt man nicht von der Ziellinie: Dort ist die
## Reaktionszeit mindestens die Ausholzeit ohne die feste Phase (0,4 s). Was ohne Treffer endet, weil der Besitzer
## vorher fiel oder die Gefahr verschwand, zählt nicht; ebenso, was begann, während die Figur am Boden lag oder online
## ein Autopilot für sie lief (beim Wählen, im Menü). Einschläge zählen wie Landeplätze als „boss“; ob die Figur einer
## brennenden Fläche ausweicht, zählt (noch) nicht, nur der Schaden daraus.

## Quellen des Schadens, Reihenfolge wie auf der Statistikseite (Schlüssel im Datensatz)
const SOURCES := ["ansturm", "wurf", "sprung", "boss", "gedraenge", "andere", "druckwelle", "verlagerung", "kiste",
	"ring", "einschlag", "flaeche", "abo", "egress", "ausfall", "hitze", "kurs", "rugpull", "airdrop", "grafikkarte", "flut", "jetski",
	"geldwaesche", "korken", "keynote", "kopie", "spoofing", "orderlinie", "muster"]
const S_CHARGE := 0
const S_THROW := 1
const S_LUNGE := 2
const S_BOSS := 3
const S_CROWD := 4
const S_OTHER := 5
const S_WAVE := 6
const S_HOP := 7
const S_CRATE := 8
const S_RING := 9
const S_STRIKE := 10
const S_FIELD := 11
const S_SUB := 12
const S_EGRESS := 13
const S_OUTAGE := 14
const S_HEAT := 15
const S_COURSE := 16
const S_RUGPULL := 17
const S_AIRDROP := 18
const S_GPU := 19
const S_FLOOD := 20
const S_JETSKI := 21
const S_LAUNDER := 22
const S_CORK := 23
## Metaverse: Folien der Keynote und Kopie der stärksten Waffe (AvatarCeo)
const S_KEYNOTE := 24
const S_PIVOT := 25
const S_SPOOF := 26
const S_ORDER := 27
## Singularität: Wellen der Muster des Frontier-Modells (Frontier)
const S_PATTERN := 28
## Gelenkte Gegner, die bei Berührung als „andere“ zählen (kein Boss, keine Elite)
const PLAIN_STEERED := [EnemyTypes.SUBAGENT, EnemyTypes.SAAS, EnemyTypes.ANCHOR, EnemyTypes.MINER, EnemyTypes.BUYER,
	EnemyTypes.ADVISER, EnemyTypes.JETSKI, EnemyTypes.BODYGUARD, EnemyTypes.INFLUENCER]
## Arten angekündigter Gefahren (Schlüssel im Datensatz unter „ausweichen“, dazu „alle“)
const KINDS := ["ansturm", "sprung", "wurf", "meeting", "boss", "ring", "kurs", "rugpull", "airdrop", "grafikkarte", "flut",
	"jetski", "geldwaesche", "korken", "keynote", "kopie", "spoofing", "orderlinie", "muster"]
const K_CHARGE := 0
const K_LUNGE := 1
const K_THROW := 2
const K_MEETING := 3
const K_BOSS := 4
const K_RING := 5
## Krypto-Wal und CEO in Leather Jacket (Bosses.threats: Form statt Mitte und Radius)
const K_COURSE := 6
const K_RUGPULL := 7
const K_AIRDROP := 8
const K_GPU := 9
## Steueroase: Flut (TideRule.threats), Bahn eines Jetskis (Offshore.threats), Bahn der Geldwäsche (Holding.threats),
## Landeplätze der Champagnerkorken (Yacht.threats)
const K_FLOOD := 10
const K_JETSKI := 11
const K_LAUNDER := 12
const K_CORK := 13
## Metaverse: Folien der Keynote (Linie), Würfe der kopierten Waffe (Kreis um den Landeplatz; AvatarCeo.threats)
const K_KEYNOTE := 14
const K_PIVOT := 15
## Handelssaal: echte Bahnen des Spoofings und Orderlinien im Handelsstopp (Linien; Hft.threats)
const K_SPOOF := 16
const K_ORDER := 17
## Singularität: Wellen der Muster des Frontier-Modells (Ring außerhalb der Lücken; Frontier.threats)
const K_PATTERN := 18
## So lange nach dem Einschlag einer Boss-Markierung zählt ein Treffer noch zu ihr: Die Heuschrecke landet durch die
## Rundung der Schritte bis zu 0,07 s nach CROUCH_TIME + JUMP_TIME (Bosses.MARK_LIFE, Bosses.LAND_SLACK)
const GRACE := 0.25

## Verlorenes Leben je Quelle (SOURCES)
var damage := PackedFloat32Array()
## Quelle des letzten Treffers und die, nach der die Figur zuletzt zu Boden ging (−1: keine)
var last_source := -1
var down_source := -1
## Je Art (KINDS): bedrohlich, davon ausgewichen, Reaktionszeiten der Ausgewichenen in Sekunden
var threatened := PackedInt32Array()
var dodged := PackedInt32Array()
var reaction_times: Array[PackedFloat32Array] = []
## Selbst eingesammelte Token-Erfahrung (Rohwert wie Pickups.value), selbst geöffnete Aktenkoffer und wie lange
## jeder davor schon zu sehen war (im Bild oder als Pfeil am Bildrand)
var collected := 0.0
var chests := 0
var chest_waits := PackedFloat32Array()
## Laufende Gefahren: Schlüssel → Eintrag (_threat). Bahnen und Ziellinien: Besitzer, seine Nummer (Enemies.serial),
## 0 oder 1 (Wurf); Meetings und Markierungen: Lage, dazu Zeitpunkt der Ankündigung in Millisekunden und Art (Rest 2
## oder 3 nach 4), damit zwei an derselben Stelle getrennt bleiben
var _open := {}
var _stamp := 0
var _gone: Array = []


func _init() -> void:
	damage.resize(SOURCES.size())
	threatened.resize(KINDS.size())
	dodged.resize(KINDS.size())
	for k in KINDS.size():
		reaction_times.append(PackedFloat32Array())


## Ein Treffer (Game.hurt_player, bevor er abgezogen wird): Quelle zählen und der Gefahr zuordnen, aus der er kam.
## slot: Gegner bei Berührung, Geschoss bei Würfen; crowd: wie viele Gegner die Figur gerade berühren; lost: so viel
## Leben geht wirklich verloren.
func hurt(game: Game, figure: Player, cause: int, slot: int, crowd: int, lost: float) -> void:
	var source := _source(game, cause, slot, crowd)
	damage[source] += lost
	last_source = source
	if _open.is_empty():
		return
	# Ein Wurf im Flug, zu dem das Geschoss gehört
	if cause == Game.Hurt.SHOT:
		var claimed := false
		for key in _open:
			var t: Dictionary = _open[key]
			if int(t["kind"]) == K_THROW and t["flight"] and not t["done"] and slot in (t["shots"] as PackedInt32Array):
				t["hit"] = true
				claimed = true
		if claimed:
			return
	var p := figure.position
	for key in _open:
		var t: Dictionary = _open[key]
		if t["done"] or t["hit"]:
			continue
		var kind: int = t["kind"]
		if cause == Game.Hurt.TOUCH:
			if (kind == K_CHARGE or kind == K_LUNGE) and slot >= 0 and int(t["owner"]) == slot \
					and game.enemies.serial[slot] == int(t["serial"]):
				t["hit"] = true
		elif cause == Game.Hurt.SHOT:
			# Noch nicht verknüpft (geworfen und getroffen im selben Schritt): die Figur lag auf der festen Ziellinie
			if kind == K_THROW and not t["flight"] and t["in"] and game.time >= float(t["until"]) - 0.05:
				t["hit"] = true
		elif kind == K_BOSS and int(t["mark"]) == _mark_of(cause) and p.distance_to(t["center"]) <= float(t["radius"]) + 1.0:
			t["hit"] = true
		elif kind >= K_COURSE and int(t["cause"]) == cause and _covers(t, p):
			t["hit"] = true


## Woher der Treffer kam (SOURCES), wie tools/schaden.gd: Würfe, Endboss-Mechaniken, sonst die Berührung; berühren
## mehrere zugleich, ist es Gedränge, sonst zählt die Sorte des Gegners.
static func _source(game: Game, cause: int, slot: int, crowd: int) -> int:
	match cause:
		Game.Hurt.SHOT:
			return S_THROW
		Game.Hurt.WAVE:
			return S_WAVE
		Game.Hurt.HOP:
			return S_HOP
		Game.Hurt.CRATE:
			return S_CRATE
		Game.Hurt.CALL:
			return S_RING
		Game.Hurt.STRIKE:
			return S_STRIKE
		Game.Hurt.FIELD:
			return S_FIELD
		Game.Hurt.SUBSCRIPTION:
			return S_SUB
		Game.Hurt.EGRESS:
			return S_EGRESS
		Game.Hurt.OUTAGE:
			return S_OUTAGE
		Game.Hurt.HEAT:
			return S_HEAT
		Game.Hurt.COURSE:
			return S_COURSE
		Game.Hurt.RUGPULL:
			return S_RUGPULL
		Game.Hurt.AIRDROP:
			return S_AIRDROP
		Game.Hurt.GPU:
			return S_GPU
		Game.Hurt.FLOOD:
			return S_FLOOD
		Game.Hurt.JETSKI:
			return S_JETSKI
		Game.Hurt.LAUNDER:
			return S_LAUNDER
		Game.Hurt.CORK:
			return S_CORK
		Game.Hurt.KEYNOTE:
			return S_KEYNOTE
		Game.Hurt.PIVOT:
			return S_PIVOT
		Game.Hurt.SPOOF:
			return S_SPOOF
		Game.Hurt.ORDER:
			return S_ORDER
		Game.Hurt.PATTERN:
			return S_PATTERN
		Game.Hurt.TOUCH:
			var e := game.enemies
			if slot < 0 or slot >= Enemies.CAP:
				return S_OTHER
			if crowd > 1:
				return S_CROWD
			var flags := e.flags[slot]
			if flags & EnemyTypes.F_BOSS or (flags & EnemyTypes.F_STEERED and not e.kind[slot] in PLAIN_STEERED):
				return S_BOSS
			if e.style[slot] == EnemyTypes.Style.CHARGE:
				return S_CHARGE
			if e.style[slot] == EnemyTypes.Style.LUNGE:
				return S_LUNGE
	return S_OTHER


## Zu welcher Markierung der Bosse eine Ursache gehört (−1: zu keiner).
static func _mark_of(cause: int) -> int:
	match cause:
		Game.Hurt.WAVE:
			return Bosses.MARK_LANDING
		Game.Hurt.HOP:
			return Bosses.MARK_HOP
		Game.Hurt.STRIKE:
			return Bosses.MARK_STRIKE
		Game.Hurt.FIELD, Game.Hurt.SUBSCRIPTION, Game.Hurt.EGRESS, Game.Hurt.OUTAGE, Game.Hurt.HEAT, Game.Hurt.COURSE, \
				Game.Hurt.RUGPULL, Game.Hurt.AIRDROP, Game.Hurt.GPU, Game.Hurt.FLOOD, Game.Hurt.JETSKI, Game.Hurt.LAUNDER, \
				Game.Hurt.CORK, Game.Hurt.KEYNOTE, Game.Hurt.PIVOT, Game.Hurt.SPOOF, Game.Hurt.ORDER, Game.Hurt.PATTERN:
			return -1
	return Bosses.MARK_CRATE


## Wann eine Markierung einschlägt, gerechnet ab ihrem Erscheinen.
static func _impact(mark: int) -> float:
	match mark:
		Bosses.MARK_LANDING:
			return Bosses.CROUCH_TIME + Bosses.JUMP_TIME
		Bosses.MARK_HOP:
			return Bosses.HOP_WARN
		Bosses.MARK_STRIKE:
			return Bosses.STRIKE_WARN
	return Bosses.CRATE_TIME


## Die Figur ging zu Boden (Game._check_downs): Woran sie scheiterte, ist die Quelle des letzten Treffers.
func went_down() -> void:
	down_source = last_source


## Die Figur hat einen Aktenkoffer geöffnet, der seit waited Sekunden zu sehen war (−1: unbekannt).
func chest_taken(waited: float) -> void:
	chests += 1
	if waited >= 0.0:
		chest_waits.append(waited)


## Je Schritt (Game._measure), nach allem anderen. live: Die Figur steht und ihr Spieler steuert sie selbst; sonst
## zählen laufende Gefahren nur, wenn sie schon getroffen haben, und neue werden nicht verfolgt.
func step(game: Game, figure: Player, dt: float, live: bool) -> void:
	if not live:
		if not _open.is_empty():
			_close_all()
		return
	var hz := game.hazards
	var marks: Array = game.bosses.marks
	# Krypto-Wal und CEO in Leather Jacket (Mining-Halle): Kurslinien, Teppiche, graue Kisten, Würfe; sonst leer
	var threats: Array = game.bosses.threats() if game.bosses.has_campus() else []
	if _open.is_empty() and hz.lanes.is_empty() and hz.zones.is_empty() and marks.is_empty() and threats.is_empty():
		return
	_stamp += 1
	var now := game.time
	var p := figure.position
	# Erst im Schritt ihrer Ankündigung gesehen, sonst begann sie, während nicht gemessen wurde: zählt nicht
	var fresh := dt * 1.5
	# Bahnen (Sprung, Ansturm) und Ziellinien (ein Wurf, der Fächer zusammen); im Flug zählen die Geschosse
	for lane in hz.lanes:
		var throw := int(lane[9]) == Hazards.AIM
		var key := Vector3i(int(lane[10]), int(lane[11]), 1 if throw else 0)
		var t: Dictionary
		if _open.has(key):
			t = _open[key]
		else:
			var kind := K_THROW if throw else (K_CHARGE if int(lane[9]) == Hazards.CHARGE else K_LUNGE)
			t = _threat(kind, now - float(lane[6]) + dt, float(lane[6]) > fresh)
			t["until"] = float(t["born"]) + float(lane[7])
			t["ends"] = float(t["until"]) + float(lane[8])
			t["owner"] = int(lane[10])
			t["serial"] = int(lane[11])
			_open[key] = t
		if t["flight"]:
			continue
		if int(t["seen"]) != _stamp:
			t["seen"] = _stamp
			t["in"] = false
			t["warning"] = false
			(t["lanes"] as Array).clear()
		(t["lanes"] as Array).append(lane)
		if float(lane[6]) < float(lane[7]):
			t["warning"] = true
		if not t["in"] and Hazards.in_lane(lane, p.x, p.y, Player.RADIUS + (Hazards.SHOT_RADIUS if throw else 0.0)):
			t["in"] = true
	# Meetings: drin ist, wer nachher gebremst wird (Hazards.drag); beim roten Ring, wer beim ersten Brennen drin ist
	for zone in hz.zones:
		var key := Vector3i(roundi(float(zone[0])), roundi(float(zone[1])), 2 + 4 * roundi((now - float(zone[3])) * 1000.0))
		var t: Dictionary
		if _open.has(key):
			t = _open[key]
		else:
			var ring := int(zone[6]) == Hazards.CALL
			t = _threat(K_RING if ring else K_MEETING, now - float(zone[3]) + dt, float(zone[3]) > fresh)
			t["center"] = Vector2(zone[0], zone[1])
			t["radius"] = float(zone[2])
			_open[key] = t
		t["seen"] = _stamp
		t["warning"] = float(zone[3]) < float(zone[4])
	# Landeplätze, Kisten und Verlagerungen der Bosse (Druckwellen und Splitter nur fürs Bild)
	for mark in marks:
		var reach := Bosses.mark_reach(int(mark[3]))
		if reach <= 0.0:
			continue
		var key := Vector3i(roundi(float(mark[0]) * 4.0), roundi(float(mark[1]) * 4.0),
			3 + 4 * (roundi((now - float(mark[2])) * 1000.0) * 8 + int(mark[3])))
		if _open.has(key):
			continue
		var t := _threat(K_BOSS, now - float(mark[2]) + dt, float(mark[2]) > fresh)
		t["until"] = float(t["born"]) + _impact(int(mark[3]))
		t["center"] = Vector2(mark[0], mark[1])
		t["radius"] = reach
		t["mark"] = int(mark[3])
		_open[key] = t
	# Angekündigtes mit Form (Bosses.threats): drin ist, wer in der Form liegt; getroffen, wer bis zum Treffer drin war
	for threat in threats:
		var key := Vector3i(int(threat[0]), int(threat[1]), 4)
		var t: Dictionary
		if _open.has(key):
			t = _open[key]
		else:
			t = _threat(int(threat[1]), now - float(threat[2]) + dt, float(threat[2]) > fresh)
			t["cause"] = int(threat[4])
			_open[key] = t
		t["seen"] = _stamp
		t["last"] = now
		t["until"] = now + float(threat[3])
		t["shape"] = threat
		t["in"] = _covers(t, p)
	_gone.clear()
	for key in _open:
		var t: Dictionary = _open[key]
		var seen := int(t["seen"]) == _stamp
		var kind: int = t["kind"]
		if kind == K_CHARGE or kind == K_LUNGE:
			if seen:
				_track(t, now, t["warning"])
			else:
				# Vor ihrem Ende ohne Treffer verschwunden (Besitzer erledigt oder versetzt): zählt nicht
				if now < float(t["ends"]) - 0.05 and not t["hit"]:
					t["void"] = true
				_finish(t)
				_gone.append(key)
		elif kind == K_THROW:
			if not t["flight"] and seen:
				_track(t, now, t["warning"])
			elif not t["flight"] and not _launch(t, game, dt):
				# Ohne Wurf vorbei (Besitzer erledigt): zählt nicht
				if not t["hit"]:
					t["void"] = true
				_finish(t)
				_gone.append(key)
			else:
				_on_course(t, game, p)
				if (t["shots"] as PackedInt32Array).is_empty():
					_finish(t)
					_gone.append(key)
				else:
					_track(t, now, true)
		elif kind == K_MEETING or kind == K_RING:
			if not seen:
				# Vor dem Beginn weg (Not-Aus): zählt nicht
				if not t["done"]:
					t["void"] = true
					_finish(t)
				_gone.append(key)
			elif not t["done"]:
				var middle: Vector2 = t["center"]
				t["in"] = p.distance_squared_to(middle) < float(t["radius"]) * float(t["radius"])
				if t["warning"]:
					_track(t, now, true)
				else:
					# Das Meeting beginnt: Wer jetzt drin ist, wird gebremst
					_track(t, now, false)
					t["hit"] = t["in"]
					_finish(t)
		elif kind >= K_COURSE:
			if int(t["seen"]) == _stamp:
				_track(t, now, true)
			elif now >= float(t["until"]) + GRACE:
				# Vorbei (eingeschlagen, gezogen, gelandet); früher verschwunden (Boss gefallen): zählt nicht. Maßgeblich ist,
				# wann sie zuletzt zu sehen war: until bleibt auf dem zuletzt vorhergesagten Ende stehen, und jetzt liegt
				# es immer mehr als 0,1 s zurück (bis 0.34.1 stand hier now < until - 0.1, was nie wahr wurde; Befund von
				# Codex)
				if float(t["last"]) < float(t["until"]) - 0.1 and not t["hit"]:
					t["void"] = true
				_finish(t)
				_gone.append(key)
		else:
			t["in"] = p.distance_to(t["center"]) <= float(t["radius"])
			if now < float(t["until"]):
				_track(t, now, true)
			elif now >= float(t["until"]) + GRACE:
				_finish(t)
				_gone.append(key)
	for key in _gone:
		_open.erase(key)


## Liegt p in der Form einer Gefahr aus Bosses.threats (Whale.SHAPE_…: Kreis, Fläche, Linie)?
static func _covers(t: Dictionary, p: Vector2) -> bool:
	var threat: Array = t.get("shape", [])
	if threat.size() < 8:
		return false
	match int(threat[5]):
		Whale.SHAPE_CIRCLE:
			return p.distance_to(threat[6]) <= float(threat[7]) + Player.RADIUS
		Whale.SHAPE_RECT:
			return (threat[6] as Rect2).grow(Player.RADIUS * 0.5).has_point(p)
		Whale.SHAPE_LINE:
			var path: PackedVector2Array = threat[6]
			for k in range(1, path.size()):
				if Geometry2D.get_closest_point_to_segment(p, path[k - 1], path[k]).distance_to(p) <= float(threat[7]) + Player.RADIUS:
					return true
		TideRule.SHAPE_DEEP:
			return (threat[6] as TideRule).covers(p)
		Frontier.SHAPE_RING:
			return Frontier.ring_covers(threat[6], float(threat[7]), p)
	return false


## Neue Gefahr: Art, seit wann angekündigt; late: erst später gesehen, zählt nicht.
static func _threat(kind: int, born: float, late: bool) -> Dictionary:
	return {"kind": kind, "born": born, "until": born, "ends": born, "owner": -1, "serial": 0, "mark": -1, "seen": 0, "cause": -1,
		"last": born, "lanes": [], "shots": PackedInt32Array(), "center": Vector2.ZERO, "radius": 0.0, "flight": false, "in": false,
		"warning": false,
		"threatened": false, "since": -1.0, "out": -1.0, "hit": false, "void": late, "done": false}


## Bedroht ab dem ersten Schritt, in dem die Figur drin liegt (solange die Gefahr noch kommt: can_start), draußen ab
## dem ersten danach, in dem sie es nicht mehr ist; nach einem Treffer zählt kein Draußen mehr.
static func _track(t: Dictionary, now: float, can_start: bool) -> void:
	if t["void"] or t["done"]:
		return
	if not t["threatened"]:
		if t["in"] and can_start:
			t["threatened"] = true
			t["since"] = now
	elif not t["hit"] and float(t["out"]) < 0.0 and not t["in"]:
		t["out"] = now


## Die Ziellinien eines Wurfs sind weg: Die Geschosse, die gerade an ihrem Anfang in ihre Richtung losgeflogen sind,
## gehören zu diesem Wurf. Ohne solche ist der Wurf ausgefallen.
static func _launch(t: Dictionary, game: Game, dt: float) -> bool:
	var lanes: Array = t["lanes"]
	if lanes.is_empty():
		return false
	var hz := game.hazards
	var from := Vector2(lanes[0][0], lanes[0][1])
	var shots := PackedInt32Array()
	for i in hz.shot_high:
		if hz.shot_alive[i] == 0:
			continue
		var full := Tactics.SLIDE_RANGE.y / Tactics.SLIDE_SPEED if hz.shot_kind[i] == Hazards.SLIDE else Tactics.FAN_RANGE.y / Tactics.FAN_SPEED
		var v := Vector2(hz.shot_vx[i], hz.shot_vy[i])
		if hz.shot_life[i] < full - 2.5 * dt or Vector2(hz.shot_x[i], hz.shot_y[i]).distance_to(from) > 24.0 + v.length() * 2.0 * dt:
			continue
		var dir := v.normalized()
		for lane in lanes:
			if dir.dot(Vector2(lane[2], lane[3])) > 0.98:
				shots.append(i)
				break
	if shots.is_empty():
		return false
	t["shots"] = shots
	t["flight"] = true
	return true


## Im Flug: Welche Geschosse des Wurfs fliegen noch, und kommt eins davon der Figur so nahe, dass es trifft?
static func _on_course(t: Dictionary, game: Game, p: Vector2) -> void:
	var hz := game.hazards
	var reach := Hazards.SHOT_RADIUS + Player.RADIUS
	var shots: PackedInt32Array = t["shots"]
	var left := PackedInt32Array()
	var inside := false
	for i in shots:
		if hz.shot_alive[i] == 0:
			continue
		left.append(i)
		if inside:
			continue
		var rel := p - Vector2(hz.shot_x[i], hz.shot_y[i])
		var v := Vector2(hz.shot_vx[i], hz.shot_vy[i])
		var ahead := clampf(rel.dot(v) / maxf(v.length_squared(), 0.001), 0.0, maxf(0.0, hz.shot_life[i]))
		inside = (rel - v * ahead).length() < reach
	t["shots"] = left
	t["in"] = inside


## Vorbei: Bedrohliches zählen, ohne Treffer als ausgewichen, mit Reaktionszeit, wenn die Figur hinausfand.
func _finish(t: Dictionary) -> void:
	if t["done"]:
		return
	t["done"] = true
	if t["void"] or not t["threatened"]:
		return
	var kind: int = t["kind"]
	threatened[kind] += 1
	if t["hit"]:
		return
	dodged[kind] += 1
	if float(t["out"]) >= 0.0:
		reaction_times[kind].append(float(t["out"]) - float(t["since"]))


## Messen setzt aus (Figur am Boden, Autopilot steuert, Ende der Runde): Was schon getroffen hat, zählt, der Rest nicht.
func _close_all() -> void:
	for key in _open:
		var t: Dictionary = _open[key]
		if not t["hit"]:
			t["void"] = true
		_finish(t)
	_open.clear()


## Für den Datensatz (RunLog, Schema 5): schaden, ausweichen, sammeln und, wenn die Figur zu Boden ging, tod.
## Zahlen gerundet; Reaktions- und Wartezeiten als Median in Sekunden, −1 ohne. Was noch läuft, wird abgeschlossen.
func metrics(pickups: Pickups) -> Dictionary:
	_close_all()
	var lost := {}
	for k in SOURCES.size():
		if damage[k] >= 0.5:
			lost[SOURCES[k]] = roundi(damage[k])
	var dodge := {}
	var everything := PackedFloat32Array()
	var counts := [0, 0]
	for k in KINDS.size():
		everything.append_array(reaction_times[k])
		counts[0] += threatened[k]
		counts[1] += dodged[k]
		if threatened[k] > 0:
			dodge[KINDS[k]] = [threatened[k], dodged[k], snappedf(BehaviorLog.median(reaction_times[k]), 0.01)]
	dodge["alle"] = [counts[0], counts[1], snappedf(BehaviorLog.median(everything), 0.01)]
	var out := {"schaden": lost, "ausweichen": dodge,
		"sammeln": {"fallen": roundi(pickups.dropped), "eingesammelt": roundi(collected), "gefressen": roundi(pickups.eaten),
			"koffer": pickups.chests_dropped, "geoeffnet": chests, "koffer_zeit": snappedf(BehaviorLog.median(chest_waits), 0.1)}}
	if down_source >= 0:
		out["tod"] = SOURCES[down_source]
	return out
