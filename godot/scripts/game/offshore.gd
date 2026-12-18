class_name Offshore
extends RefCounted
## Die Gegner der Steueroase (Kartenbaum, Ebene 2; docs/konzept-steueroase.md), gelenkt über Bosses.state wie die
## Gegner von Cloud-Campus und Mining-Halle; gehört zu Bosses (oase). Auf allen anderen Karten bleibt alles leer.
##
## Steuerberater (Ereignis „steuerberater“ ab 11 Uhr): hält Abstand zur nächsten Figur (KEEP_NEAR bis KEEP_FAR, dazwischen
## seitwärts) und gibt alle SHIELD_EVERY Sekunden bis zu SHIELD_MAX gewöhnlichen Finance Bros im Umkreis SHIELD_RANGE einen
## blauen Abschreibungs-Schild für SHIELD_HITS Treffer (Enemies.guard; ein Treffer auf den Schild macht keinen Schaden).
## Die Verbindung ist zu sehen (Bosses.beams, Art BEAM_SHIELD, ein Schild über dem Kopf); reißt sie (weiter als
## LINK_BREAK) oder fällt der Steuerberater, sind die Schilde weg. Erst ihn ausschalten lohnt sich.
##
## Strohmann (Ereignis „strohmann“ ab 12 Uhr, höchstens STRAW_MAX zugleich): sieht aus wie ein Finance Bro, flimmert
## aber durchscheinend (Enemies._sync, langsamer als 3 Hz) und hat keinen Körper (EnemyTypes.F_HOLLOW): Er schluckt
## Geschosse und Treffer ohne Schaden und platzt, sobald eine Figur ihn berührt (Enemies._touch_player). Die Bots laufen
## nicht vor ihm weg.
##
## Jetski-Investor (nur bei Flut, ab JETSKI_FROM): Mit dem Steigen der Flut (TideRule, on_flood) kommen einer, ab
## JETSKI_MORE zwei. Er rast im Wasser am Inselrand entlang: Seine Bahn liegt parallel zum Strand, durch die Figur, wenn sie
## im Wasser steht, sonst kurz vor der Wasserkante; sie steht LANE_WARN vorher am Boden, dann fährt er sie mit DASH_SPEED
## ab und rammt, wer im Weg ist (Game.Hurt.JETSKI). Danach dreht er kurz bei und sucht die nächste Bahn. Geht die Flut
## zurück (on_ebb), fährt er weg. Erledigt bringt er JETSKI_TOKENS Tokens extra. Das Wasser bremst ihn nicht.
##
## Online gehen die Bahnen der Jetskis mit dem Spielstand (encode/decode), die Schilde als Fäden über Bosses.beams.

## Steuerberater: Abstand, Tempo seitwärts, Schilde (Takt, Reichweite, höchstens so viele, Treffer je Schild), so weit
## hält die Verbindung, höchstens so viele zugleich
const KEEP_NEAR := 130.0
const KEEP_FAR := 195.0
const SIDE_LEG := Vector2(1.4, 2.6)
const SHIELD_EVERY := 3.0
const SHIELD_RANGE := 115.0
const SHIELD_MAX := 6
const SHIELD_HITS := 2
const LINK_BREAK := 230.0
const ADVISER_MAX := 3
## Art der Fäden in Bosses.beams (0 Zwillinge, 1 bis 8 Agents)
const BEAM_SHIELD := 10
## Strohmänner: höchstens so viele zugleich
const STRAW_MAX := 4
## Jetski: ab dieser Spielsekunde (13 Uhr), ab dann zwei (15 Uhr), höchstens so viele; halbe Länge einer Bahn, so weit
## vor der Wasserkante, Ankündigung, Tempo beim Rammen und dazwischen, Pause nach einer Fahrt, Schaden beim Rammen (mal
## Berührung), Abfahrt, Tokens beim Erledigen und ihr Wert
const JETSKI_FROM := 450.0
const JETSKI_MORE := 675.0
const JETSKI_MAX := 3
const LANE_HALF := 300.0
const LANE_OUT := 22.0
const LANE_MIN := 160.0
const LANE_WARN := 1.0
const DASH_SPEED := 270.0
const CRUISE_SPEED := 110.0
const REST_TIME := 1.3
const SEEK_TIME := 3.0
const RAM_POWER := 1.8
const LEAVE_TIME := 0.8
const JETSKI_TOKENS := 6
const JETSKI_VALUE := 4.0
## Zustände des Jetskis
const SEEK := 0
const WARN := 1
const DASH := 2
const REST := 3
const LEAVE := 4

var bosses: Bosses
var game: Game
## Steuerberater → Schützlinge als [Platz, Nummer (Enemies.serial)]
var links := {}
## Im Abbild vom Server: Platz des Jetskis → [Zustand, von, nach, Alter]
var replica := {}
## Diese Runde: gebrochene Schilde, gerammte Treffer (für Tests)
var shields_given := 0
var rams := 0
## Einmal je Runde die Ansage beim ersten Jetski
var told := false
var _bubbles := PackedVector2Array()
var _lines := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(slot: int, info: Dictionary) -> void:
	match int(info["kind"]):
		EnemyTypes.ADVISER:
			info["adviser"] = true
			info["shield"] = SHIELD_EVERY * 0.5
			info["leg"] = 0.0
			info["side"] = 1.0
			links[slot] = []
		EnemyTypes.JETSKI:
			info["jetski"] = true
			info["state"] = WARN
			info["from"] = Vector2(game.enemies.px[slot], game.enemies.py[slot])
			info["to"] = info["from"]
			info["left"] = LANE_WARN
			info["hit"] = []
			info["allies"] = []
			info["lane"] = 0


# ---------------------------------------------------------------------------
# Steuerberater

func step_adviser(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at).position
	var off := prey - at
	var d := off.length()
	var sp := e.speed[slot]
	if d > KEEP_FAR:
		bosses.walk(slot, prey, sp)
	elif d < KEEP_NEAR:
		bosses.walk(slot, at - off, sp * 0.85)
	else:
		info["leg"] = float(info["leg"]) - dt
		if float(info["leg"]) <= 0.0:
			info["leg"] = game.rng.randf_range(SIDE_LEG.x, SIDE_LEG.y)
			info["side"] = -float(info["side"])
		var side := off.orthogonal().normalized() * float(info["side"]) if d > 0.5 else Vector2.RIGHT
		bosses.walk(slot, at + side * 40.0, sp * 0.6)
	info["shield"] = float(info["shield"]) - dt
	if float(info["shield"]) <= 0.0:
		info["shield"] = SHIELD_EVERY
		# Fähigkeiten nur im Bild (man soll die Verbindung sehen)
		if game.seen_rect().has_point(at):
			_shield(slot, at)


## Schilde verteilen: die nächsten gewöhnlichen Finance Bros im Umkreis ohne Schild.
func _shield(slot: int, at: Vector2) -> void:
	var e := game.enemies
	var mine: Array = links.get(slot, [])
	var free := SHIELD_MAX - mine.size()
	if free <= 0:
		return
	var skip := EnemyTypes.F_PROP | EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_STEERED | EnemyTypes.F_SWARM \
		| EnemyTypes.F_HOLLOW | EnemyTypes.F_GADGET
	var found: Array = []
	for i in e.query_circle(at.x, at.y, SHIELD_RANGE, false):
		if e.flags[i] & skip or e.guard[i] > 0:
			continue
		found.append([Vector2(e.px[i], e.py[i]).distance_squared_to(at), i])
	if found.is_empty():
		return
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(free, found.size()):
		var i: int = found[k][1]
		e.guard[i] = SHIELD_HITS
		mine.append([i, e.serial[i]])
		shields_given += 1
	links[slot] = mine
	if game.view_rect().grow(20.0).has_point(at):
		Sfx.play("schild")
	if game.rng.randf() < 0.3:
		bosses.say(slot, "adviser_shield")


## Je Schritt: Verbindungen prüfen; gebrochene Schilde, gefallene oder ferne Schützlinge fallen heraus.
func _update_links() -> void:
	if links.is_empty():
		return
	var e := game.enemies
	for slot in links.keys():
		if not e.is_alive(slot) or e.kind[slot] != EnemyTypes.ADVISER:
			_release(slot)
			continue
		var at := Vector2(e.px[slot], e.py[slot])
		var kept: Array = []
		for entry in links[slot]:
			var i := int(entry[0])
			if not e.is_alive(i) or e.serial[i] != int(entry[1]) or e.guard[i] == 0:
				continue
			if Vector2(e.px[i], e.py[i]).distance_squared_to(at) > LINK_BREAK * LINK_BREAK:
				e.guard[i] = 0
				continue
			kept.append(entry)
		links[slot] = kept


## Ein Steuerberater ist weg: Seine Schilde verschwinden.
func _release(slot: int) -> void:
	var e := game.enemies
	for entry in links.get(slot, []):
		var i := int(entry[0])
		if e.is_alive(i) and e.serial[i] == int(entry[1]):
			e.guard[i] = 0
	links.erase(slot)


## Fäden für Bosses.beams: [Steuerberater, Schützling, BEAM_SHIELD].
func threads(out: Array) -> void:
	for slot in links:
		for entry in links[slot]:
			out.append([slot, int(entry[0]), BEAM_SHIELD])


## Für die Bots: Richtung zum nächsten Steuerberater im Bild, der gerade Schilde hält, wenn er weiter als near weg ist.
func hunt(p: Vector2, near: float) -> Vector2:
	if links.is_empty():
		return Vector2.ZERO
	var e := game.enemies
	var view := game.view_rect()
	var best := Vector2.ZERO
	var best_d := INF
	for slot in links:
		if (links[slot] as Array).is_empty() or not e.is_alive(slot):
			continue
		var at := Vector2(e.px[slot], e.py[slot])
		if not view.has_point(at):
			continue
		var d := at.distance_to(p)
		if d < best_d:
			best_d = d
			best = at - p
	if best_d == INF or best_d <= near:
		return Vector2.ZERO
	return best / best_d


# ---------------------------------------------------------------------------
# Jetski-Investor

## Die Flut steigt (TideRule): ab 13 Uhr Jetskis, je nach Uhrzeit einer oder zwei.
func on_flood() -> void:
	if game.time < JETSKI_FROM:
		return
	var count := 2 if game.time >= JETSKI_MORE else 1
	count = mini(count, JETSKI_MAX - jetskis().size())
	for k in count:
		var prey := game.players[k % game.players.size()]
		if prey.downed:
			prey = game.nearest_player(game.focus)
		var lane := lane_for(prey.position, Vector2.INF)
		if lane.is_empty():
			continue
		var start: Vector2 = lane[0]
		var slot := game.enemies.spawn(EnemyTypes.JETSKI, start.x, start.y, game.spawner.hp_scale())
		if slot < 0:
			continue
		var info: Dictionary = bosses.state[slot]
		_begin_lane(slot, info, lane)
	if count > 0:
		Sfx.play("jetski")
		if not told:
			told = true
			game.announce(Lang.t("Jetski-Investoren! Bei Flut raus aus dem Wasser."), true)


## Die Flut geht zurück: Alle Jetskis fahren weg.
func on_ebb() -> void:
	for slot in jetskis():
		var info: Dictionary = bosses.state[slot]
		info["state"] = LEAVE
		info["left"] = LEAVE_TIME
		info["to"] = Vector2(game.enemies.px[slot], game.enemies.py[slot]) + TideRule.outward(info["to"]) * 160.0


## Plätze aller Jetskis.
func jetskis() -> Array:
	var out: Array = []
	for slot in bosses.state:
		if bosses.state[slot].has("jetski") and game.enemies.is_alive(slot):
			out.append(slot)
	return out


## Bahn für einen Jetski zur Figur bei p: [Anfang, Ende] parallel zum Strand, durch p, wenn p im Wasser liegt, sonst
## LANE_OUT vor der Wasserkante; nur so weit, wie Wasser ist. Angefangen wird am Ende, das näher an from liegt (ohne from
## das fernere von p). Leer, wenn keine Bahn von LANE_MIN Länge ins Wasser passt.
func lane_for(p: Vector2, from: Vector2) -> Array:
	var tide := game.tide
	var edge := tide.line() if tide != null else 0.0
	var n := TideRule.outward(p)
	var d := TideRule.shore(p.x, p.y)
	var wanted := maxf(d, edge + LANE_OUT)
	var middle := p + n * (wanted - d)
	if TideRule.shore(middle.x, middle.y) <= edge + 6.0:
		return []
	var t := n.orthogonal()
	var ends: Array = []
	for side: float in [-1.0, 1.0]:
		var reach := 0.0
		while reach < LANE_HALF:
			var probe := middle + t * side * (reach + 10.0)
			if TideRule.shore(probe.x, probe.y) <= edge + 8.0:
				break
			reach += 10.0
		ends.append(middle + t * side * reach)
	var a: Vector2 = ends[0]
	var b: Vector2 = ends[1]
	if a.distance_to(b) < LANE_MIN:
		return []
	var near_a := a.distance_to(from) <= b.distance_to(from) if from != Vector2.INF else a.distance_to(p) >= b.distance_to(p)
	return [a, b] if near_a else [b, a]


func _begin_lane(slot: int, info: Dictionary, lane: Array) -> void:
	info["from"] = lane[0]
	info["to"] = lane[1]
	info["hit"] = []
	info["allies"] = []
	info["lane"] = int(info.get("lane", 0)) + 1
	var at := Vector2(game.enemies.px[slot], game.enemies.py[slot])
	if at.distance_to(lane[0]) > 30.0:
		info["state"] = SEEK
		info["left"] = SEEK_TIME
	else:
		info["state"] = WARN
		info["left"] = LANE_WARN
		if game.view_rect().grow(40.0).has_point(at):
			Sfx.play("jetski", 1.2)


func step_jetski(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	info["left"] = float(info["left"]) - dt
	match int(info["state"]):
		SEEK:
			var start: Vector2 = info["from"]
			bosses.walk(slot, start, CRUISE_SPEED)
			if at.distance_to(start) <= 8.0 or float(info["left"]) <= 0.0:
				e.px[slot] = start.x
				e.py[slot] = start.y
				info["state"] = WARN
				info["left"] = LANE_WARN
		WARN:
			bosses.walk(slot, at, 0.0)
			var aim: Vector2 = info["to"] - info["from"]
			e.dx[slot] = aim.x
			if float(info["left"]) <= 0.0:
				info["state"] = DASH
				info["left"] = (info["to"] as Vector2).distance_to(info["from"]) / DASH_SPEED + 0.1
		DASH:
			var target: Vector2 = info["to"]
			bosses.walk(slot, target, DASH_SPEED)
			e.kx[slot] = 0.0
			e.ky[slot] = 0.0
			_ram(slot, info, at)
			if at.distance_to(target) <= 6.0 or float(info["left"]) <= 0.0:
				info["state"] = REST
				info["left"] = REST_TIME
		REST:
			bosses.walk(slot, at, 0.0)
			if float(info["left"]) <= 0.0:
				var prey := game.nearest_player(at)
				var lane := lane_for(prey.position, at)
				if lane.is_empty():
					info["left"] = 0.5
				else:
					_begin_lane(slot, info, lane)
		LEAVE:
			bosses.walk(slot, info["to"], CRUISE_SPEED * 1.5)
			if float(info["left"]) <= 0.0:
				e.remove(slot)


## Beim Rammen: wer in der Bahn steht, nimmt einmal je Fahrt Schaden.
func _ram(slot: int, info: Dictionary, at: Vector2) -> void:
	var e := game.enemies
	var reach := e.radius[slot] + Player.RADIUS + 2.0
	var hit: Array = info["hit"]
	for figure in game.players:
		if figure.downed or figure.index in hit or figure.position.distance_to(at) > reach:
			continue
		hit.append(figure.index)
		rams += 1
		game.hurt_player(e.power[slot] * RAM_POWER, figure, Game.Hurt.JETSKI, slot)
		game.shake = maxf(game.shake, 0.15)
	# Abgeworbene (Abwerben) rammt er ebenso, je Fahrt einmal, mit dem Anteil, den sie auch bei Berührung nehmen
	# (Abwerben.ALLY_HURT). Die Berührung selbst nimmt Jetskis aus (Enemies.touch_harmless), wie bei den Figuren übernimmt
	# das hier die Fahrt (10. Codex-Durchgang)
	var now := game.time
	if e.turn_live > now:
		# Felder lokal, erst der Abstand, dann die Liste: läuft je Jetski in jedem Schritt der Fahrt über alle Plätze
		# (11. Codex-Durchgang; mit der Übernahme bleibt turn_live gesetzt)
		var rammed: Array = info["allies"]
		var turned := e.turned
		var state := e.state
		var px := e.px
		var py := e.py
		var radius := e.radius
		var near := e.radius[slot] + 2.0
		for i in e.high:
			if turned[i] <= now or state[i] != Enemies.ALIVE:
				continue
			var dx := px[i] - at.x
			var dy := py[i] - at.y
			var rr := near + radius[i]
			if dx * dx + dy * dy > rr * rr or e.serial[i] in rammed:
				continue
			rammed.append(e.serial[i])
			e.hp[i] -= e.power[slot] * RAM_POWER * Abwerben.ALLY_HURT
			e.flash[i] = 0.1
			if e.hp[i] <= 0.0:
				e.kill(i)


## Bahnen der Jetskis: [Platz, Zustand, von, nach, Restzeit] (am Gerät aus dem Zustand, im Abbild vom Server).
func lanes() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica:
			var entry: Array = replica[slot]
			out.append([slot, entry[0], entry[1], entry[2], entry[3]])
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("jetski") and int(info["state"]) != LEAVE:
			out.append([slot, int(info["state"]), info["from"], info["to"], float(info["left"])])
	return out


## Liegt p (mit Körper) in der Bahn eines Jetskis, der gleich losfährt oder fährt?
func in_lane(p: Vector2, margin: float) -> bool:
	for entry in lanes():
		var state := int(entry[1])
		if state != WARN and state != DASH:
			continue
		if Geometry2D.get_closest_point_to_segment(p, entry[2], entry[3]).distance_to(p) <= 10.0 + Player.RADIUS + margin:
			return true
	return false


# ---------------------------------------------------------------------------
# Für Bosses: Schritt, Bots, Statistik, Spielstand, Bild

func update(_dt: float) -> void:
	_update_links()


## Gibt es gerade etwas, worauf die Bots achten (Jetskis, Steuerberater mit Schilden, Flut im Anmarsch)?
func active() -> bool:
	if not links.is_empty() or not replica.is_empty():
		return true
	for slot in bosses.state:
		if bosses.state[slot].has("jetski"):
			return true
	return game.tide != null and game.tide.phase() != TideRule.EBB


func blocks(p: Vector2) -> bool:
	return in_lane(p, 4.0)


func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	for entry in lanes():
		var state := int(entry[1])
		if state != WARN and state != DASH:
			continue
		var opens := float(entry[4]) if state == WARN else 0.0
		if at < opens - 0.15:
			continue
		if Geometry2D.get_closest_point_to_segment(p, entry[2], entry[3]).distance_to(p) <= 10.0 + Player.RADIUS + 2.0:
			total += 30.0
	return total


## Angekündigte Gefahren für die Rundenstatistik: Bahnen der Jetskis (Linie) und die Flut (TideRule.threats).
func threats(out: Array) -> void:
	for entry in lanes():
		var state := int(entry[1])
		if state != WARN and state != DASH:
			continue
		var slot := int(entry[0])
		var info: Dictionary = bosses.state.get(slot, {})
		var key := slot * 1000 + int(info.get("lane", 0))
		var age := LANE_WARN - float(entry[4]) if state == WARN else LANE_WARN
		var left := float(entry[4]) + (entry[3] as Vector2).distance_to(entry[2]) / DASH_SPEED if state == WARN else float(entry[4])
		out.append([key, ReactionLog.K_JETSKI, age, left, Game.Hurt.JETSKI, Whale.SHAPE_LINE,
			PackedVector2Array([entry[2], entry[3]]), 10.0])
	if game.tide != null:
		game.tide.threats(out)


## Ein gelenkter Gegner der Steueroase fiel (Bosses.on_down): Steuerberater lassen ihre Schilde fallen, Jetskis Tokens.
func on_down(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	if info.has("adviser"):
		if not (links.get(slot, []) as Array).is_empty():
			game.effects.text(e.px[slot] - 34.0, e.py[slot] - 30.0, Lang.t("Schilde weg!"), Color("#8fd0ff"))
		_release(slot)
	elif info.has("jetski"):
		for k in JETSKI_TOKENS:
			game.pickups.spawn_token(e.px[slot] + game.rng.randf_range(-18.0, 18.0), e.py[slot] + game.rng.randf_range(-14.0, 14.0),
				JETSKI_VALUE)


## Je Bahn: Platz, Zustand, Restzeit (Byte, Zehntel), Anfang und Ende relativ zur Mitte.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list := lanes()
	var count := mini(list.size(), 255)
	b.put_u8(count)
	for k in count:
		var entry: Array = list[k]
		b.put_u16(int(entry[0]))
		b.put_u8(int(entry[1]))
		b.put_u8(clampi(roundi(float(entry[4]) * 10.0), 0, 255))
		for at: Vector2 in [entry[2], entry[3]]:
			b.put_16(clampi(roundi(at.x - center.x), -32768, 32767))
			b.put_16(clampi(roundi(at.y - center.y), -32768, 32767))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		var state := b.get_u8()
		var left := b.get_u8() / 10.0
		var from := Vector2(center.x + b.get_16(), center.y + b.get_16())
		var to := Vector2(center.x + b.get_16(), center.y + b.get_16())
		replica[slot] = [state, from, to, left]


func replica_frame(dt: float) -> void:
	for slot in replica:
		replica[slot][3] = maxf(0.0, float(replica[slot][3]) - dt)


## Über allem (Bosses._draw): Fäden der Steuerberater (eine Linie je Schützling, ein Aufruf) und Schilde über den
## Köpfen.
func draw(canvas: CanvasItem) -> void:
	var e := game.enemies
	var view := game.view_rect().grow(40.0)
	_lines.clear()
	_bubbles.clear()
	for beam in bosses.beams():
		if int(beam[2]) != BEAM_SHIELD:
			continue
		var a := int(beam[0])
		var b := int(beam[1])
		if not e.is_alive(a) or not e.is_alive(b):
			continue
		var from := Vector2(e.px[a], e.py[a] - 12.0)
		var to := Vector2(e.px[b], e.py[b] - 8.0)
		if not view.has_point(from) and not view.has_point(to):
			continue
		_lines.append(from)
		_lines.append(to)
		_bubbles.append(Vector2(e.px[b], e.py[b] - e.lift[b] - 30.0))
	if not _lines.is_empty():
		var pulse := 0.6 + 0.25 * sin(game.time * TAU * 1.2)
		canvas.draw_multiline(_lines, Color(0.05, 0.15, 0.35, 0.5 * pulse), 3.0)
		canvas.draw_multiline(_lines, Color(0.55, 0.85, 1.0, pulse), 1.0)
		for at in _bubbles:
			canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(8, 8), Vector2(16, 16)), Hazards.pic(Hazards.PIC_SHIELD))


## Am Boden (Bosses._draw_ground): Bahnen der Jetskis, angekündigt als rotes Band mit Pfeilen in Fahrtrichtung, beim
## Rammen die Gischt dahinter.
func draw_ground(canvas: CanvasItem) -> void:
	var e := game.enemies
	for entry in lanes():
		var state := int(entry[1])
		var from: Vector2 = entry[2]
		var to: Vector2 = entry[3]
		if state == WARN:
			var u := clampf(1.0 - float(entry[4]) / LANE_WARN, 0.0, 1.0)
			canvas.draw_line(from, to, Color(0.9, 0.12, 0.1, 0.35 + 0.25 * u), 18.0)
			canvas.draw_line(from, to, Color(1.0, 0.95, 0.9, 0.85), 1.0)
			var dir := (to - from).normalized()
			var length := from.distance_to(to)
			var chevrons := PackedVector2Array()
			var k := 18.0
			while k < length * u:
				var tip := from + dir * k
				chevrons.append(tip)
				chevrons.append(tip - dir * 6.0 + dir.orthogonal() * 5.0)
				chevrons.append(tip)
				chevrons.append(tip - dir * 6.0 - dir.orthogonal() * 5.0)
				k += 22.0
			if not chevrons.is_empty():
				canvas.draw_multiline(chevrons, Color(1.0, 0.95, 0.85, 0.95), 2.0)
		elif state == DASH:
			var slot := int(entry[0])
			if slot >= 0 and slot < Enemies.CAP and e.is_alive(slot):
				var at := Vector2(e.px[slot], e.py[slot] + 6.0)
				var back := (from - to).normalized()
				canvas.draw_line(at, at + back * 34.0, Color(0.92, 1.0, 1.0, 0.75), 5.0)


func clear() -> void:
	for slot in links.keys():
		_release(slot)
	links.clear()
	replica.clear()
