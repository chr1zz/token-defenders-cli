class_name Yacht
extends RefCounted
## Der Yacht-Investor, geheimer Gast der Überstunden in der Steueroase (docs/konzept-steueroase.md), wie der CEO in
## Leather Jacket in der Mining-Halle (CeoLeder): frei erfunden, keine echte Person, keine Marke. Er kommt einmal je Runde,
## AT Spielsekunden nach Beginn der Überstunden (Maps „secret“, Spawner._plan_overtime), WARN vorher kündigt ihn ein
## Schiffshorn an. Seine Yacht legt im Wasser nahe der Figur an (dock: tiefes Wasser kurz vor dem Strand, möglichst im
## Bild), er geht an Land. Zwei Stufen (BossPhases, Plan „yacht“): erst Party, ab der Hälfte „Die Party ist vorbei!“
## (schneller, dazu Korkenregen). Gehört zu Bosses (yacht).
##
## - Champagnerkorken (BossPhases „corks“): CORKS Korken im Bogen auf die Stelle, wo die nächste Figur gleich ist, und
##   daneben; jeder Landeplatz steht als Ring am Boden, bis er einschlägt (Game.Hurt.CORK).
## - Korkenregen (ab Phase 2, „cork_rain“): RAIN Korken im Kreis um die Figur, die Mitte bleibt frei.
## - Bodyguards (BossPhases „guards“): GUARDS Bodyguards (Sorte BODYGUARD) stellen sich zwischen ihn und die Figur; wer ihm
##   zu nahe kommt, den gehen sie an. Ohne ihn jagen sie die Figur.
## Fällt er, gibt es einen dicken Koffer, viele Tokens und Token-Cache (Game.on_kill); beim ersten Sieg statt des Koffers
## den Schließfach-Koffer (Pickups.VAULT, Game.vault_due) mit dem Offshore-Konto. Game.yacht_down meldet den Sieg für seinen
## Erfolg (Achievements.unlock in main.gd), die Enzyklopädie zeigt ihn erst nach der ersten Begegnung (Hud).
##
## Bots: blocks und danger zeigen die Landeplätze. Online gehen Yacht und Korken mit dem Spielstand.

## Auftritt: so viele Spielsekunden nach Beginn der Überstunden, so lange vorher das Schiffshorn
const AT := 75.0
const WARN := 4.0
## Anlegen: so weit im Wasser liegt die Yacht (shore), so lange gleitet sie heran, so weit sucht sie um die Figur
const DOCK_SHORE := Vector2(40.0, 120.0)
const DOCK_TIME := 1.5
const DOCK_REACH := 560.0
## So lange fährt die Yacht nach seinem Fall oder am Ende der Überstunden ab
const LEAVE_TIME := 3.0
## Korken: Zahl, Abstand, Flugzeit, Reichweite, Schaden (mal Phase und Spawner.power_scale), Bogenhöhe
const CORKS := 3
const CORK_GAP := 34.0
const CORK_FLIGHT := 1.1
const CORK_RADIUS := 22.0
const CORK_DAMAGE := 14.0
const ARC := 60.0
## Korkenregen: Zahl, Abstand zur Figur
const RAIN := 6
const RAIN_RING := 64.0
## Bodyguards: je Ruf, höchstens zugleich, Abstand vor ihm, ab welchem Abstand zu ihm sie die Figur angehen
const GUARDS := 2
const GUARD_MAX := 4
const GUARD_KEEP := 52.0
const GUARD_CHASE := 150.0
## Belohnung (zusätzlich zum dicken Koffer): Tokens und ihr Wert
const REWARD_TOKENS := 24
const REWARD_VALUE := 25.0
## Bots: Rand um den Landeplatz, Gefahr in danger
const BOT_MARGIN := 8.0
const CORK_DANGER := 8.0
## Größe der Yacht im Bild
const SIZE := Vector2(112.0, 48.0)

var bosses: Bosses
var game: Game
## Liegeplatz der Yacht (Vector2.INF: keine), wie lange sie schon da ist, wie lange sie noch abfährt (−1: bleibt)
var dock := Vector2.INF
var dock_age := 0.0
var leaving := -1.0
## Korken im Flug: [von x, von y, nach x, nach y, Alter, Flugzeit, Reichweite, Schaden, Nummer]
var corks: Array = []
var serial := 0
## Im Abbild: Plätze des Yacht-Investors, schon gemeldet, dass er fiel
var replica := {}
var _reported := {}
var _watch := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Er oder ein Bodyguard kommt (Bosses.register; die Phasen startet Bosses über „plan“).
func register(_slot: int, info: Dictionary) -> void:
	if int(info["kind"]) == EnemyTypes.YACHT_INVESTOR:
		info["yacht"] = true
	else:
		info["guard"] = true


## Ankündigung (Spawner, Ereignis „yacht_tease“): WARN vor dem Auftritt.
func tease() -> void:
	game.announce(Lang.t("Am Horizont: eine Yacht hält auf die Insel zu …"), true)
	Sfx.play("horn")


## Auftritt (Spawner, Ereignis „yacht“, auch über die Testtaste F7): Die Yacht legt an, er geht an Land. Liefert den Platz
## (−1, wenn das Feld voll ist).
func arrive(scale: float) -> int:
	var prey := game.nearest_player(game.focus).position
	var berth := _berth(prey)
	var land := berth
	if game.tide != null:
		land = berth - TideRule.outward(berth) * (TideRule.shore(berth.x, berth.y) + 34.0)
	else:
		land = berth + Vector2(0.0, 40.0)
	var slot := game.enemies.spawn(EnemyTypes.YACHT_INVESTOR, land.x, land.y, scale)
	if slot < 0:
		return -1
	dock = berth
	dock_age = 0.0
	leaving = -1.0
	Sfx.play("horn", 1.1)
	Sfx.duck(-8.0)
	game.flash(Color(1.0, 0.95, 0.7, 0.35))
	game.shake = maxf(game.shake, 0.25)
	game.announce(Lang.t("Der Yacht-Investor legt an!"), true)
	game.announce(Lang.t("Champagnerkorken fliegen! Achte auf die Ringe am Boden."))
	bosses.say(slot, "yacht_come")
	return slot


## Wo die Yacht anlegt: im Wasser kurz vor dem Strand, möglichst im Bild und nahe der Figur; ohne Wasser neben ihr.
func _berth(prey: Vector2) -> Vector2:
	if game.tide == null:
		return game.spawner.spawn_point(false)
	var seen := game.seen_rect().grow(-30.0)
	var best := Vector2.INF
	var best_score := INF
	for ring in range(4, 15):
		var r := ring * DOCK_REACH / 14.0
		for k in 24:
			var at := prey + Vector2.from_angle(TAU * k / 24.0) * r
			var d := TideRule.shore(at.x, at.y)
			if d < DOCK_SHORE.x or d > DOCK_SHORE.y:
				continue
			var score := r + (0.0 if seen.has_point(at) else 400.0)
			if score < best_score:
				best_score = score
				best = at
	return best if best != Vector2.INF else game.spawner.spawn_point(false)


## Er läuft heran.
func step_boss(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


## Ein Bodyguard: vor ihm, zwischen ihm und der Figur; kommt sie ihm zu nahe, geht er sie an. Ohne ihn jagt er.
func step_guard(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var boss := _boss()
	var prey := game.nearest_player(at).position
	if boss < 0:
		bosses.walk(slot, prey, e.speed[slot])
		return
	var chief := Vector2(e.px[boss], e.py[boss])
	if prey.distance_to(chief) < GUARD_CHASE:
		bosses.walk(slot, prey, e.speed[slot])
		return
	var toward := (prey - chief).normalized() if prey.distance_to(chief) > 1.0 else Vector2.RIGHT
	var side := toward.orthogonal() * (18.0 if slot % 2 == 0 else -18.0)
	var post := chief + toward * GUARD_KEEP + side
	bosses.walk(slot, post, e.speed[slot] if at.distance_to(post) > 4.0 else 0.0)


static func _phase_power(info: Dictionary) -> float:
	var run: Dictionary = info.get("plan", BossPhases.NONE)
	if run.is_empty():
		return 1.0
	return float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])


## Champagnerkorken (BossPhases „corks“): im Bogen auf die Stelle, wo die nächste Figur bei der Landung ist, und daneben.
func throw_corks(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 22.0)
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * CORK_FLIGHT
	var across := (aim - at).orthogonal().normalized() if aim.distance_to(at) > 1.0 else Vector2.UP
	var power := _phase_power(info)
	for k in CORKS:
		_cork(at, aim + across * CORK_GAP * (k - (CORKS - 1) * 0.5), power)
	Sfx.play("korken")
	if game.rng.randf() < 0.3:
		bosses.say(slot, "yacht_cork")


## Korkenregen (ab Phase 2, „cork_rain“): im Kreis um die Figur, die Mitte bleibt frei.
func cork_rain(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 22.0)
	var prey := game.nearest_player(at)
	var turn := game.rng.randf() * TAU
	var power := _phase_power(info)
	for k in RAIN:
		_cork(at, prey.position + Vector2.from_angle(turn + TAU * k / RAIN) * RAIN_RING, power)
	Sfx.play("korken", 0.85)
	bosses.say(slot, "yacht_cork")


func _cork(from: Vector2, to: Vector2, power: float) -> void:
	serial += 1
	corks.append([from.x, from.y, to.x, to.y, 0.0, CORK_FLIGHT, CORK_RADIUS, CORK_DAMAGE * power, serial])


## Bodyguards (BossPhases „guards“): neben ihm, höchstens GUARD_MAX zugleich.
func call_guards(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var alive := 0
	for i in e.high:
		if e.is_alive(i) and e.kind[i] == EnemyTypes.BODYGUARD:
			alive += 1
	var count := mini(GUARDS, GUARD_MAX - alive)
	for k in count:
		var spot := at + Vector2.from_angle(TAU * k / maxf(1.0, count) + 0.4) * 30.0
		e.spawn(EnemyTypes.BODYGUARD, spot.x, spot.y, game.spawner.hp_scale())
	if count > 0:
		bosses.say(slot, "yacht_guards")


## Je Schritt (Bosses.update): Korken landen, die Yacht legt an oder fährt ab.
func update(dt: float) -> void:
	if dock == Vector2.INF and corks.is_empty():
		return
	dock_age += dt
	if leaving >= 0.0:
		leaving += dt
		if leaving >= LEAVE_TIME:
			dock = Vector2.INF
			leaving = -1.0
	elif dock != Vector2.INF and _boss() < 0 and dock_age > DOCK_TIME:
		leaving = 0.0
	var k := 0
	while k < corks.size():
		var entry: Array = corks[k]
		entry[4] = float(entry[4]) + dt
		if float(entry[4]) < float(entry[5]):
			k += 1
			continue
		corks.remove_at(k)
		_land(entry)


func _land(entry: Array) -> void:
	var at := Vector2(entry[2], entry[3])
	bosses.marks.append([at.x, at.y, 0.0, Bosses.MARK_FLASH])
	game.effects.poof(at.x, at.y)
	Sfx.play("korken", 1.4, -6.0)
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(at) <= float(entry[6]):
			game.hurt_player(float(entry[7]) * game.spawner.power_scale(), figure, Game.Hurt.CORK)


## Wie viel Schaden er nimmt (immer voll; Bosses.damage_factor).
func damage_factor(_slot: int, _info: Dictionary) -> float:
	return 1.0


## Gefallen (Game.on_kill über Bosses.on_down): Korken sind vorbei, die Yacht fährt ab, Game meldet es (yacht_down).
func on_down(slot: int, info: Dictionary) -> void:
	if not info.has("yacht"):
		return
	corks.clear()
	if dock != Vector2.INF:
		leaving = 0.0
	var e := game.enemies
	bosses.say(slot, "yacht_down")
	_reported[e.serial[slot]] = true
	game.yacht_down.emit()


## Platz des Yacht-Investors, −1 ohne.
func _boss() -> int:
	var e := game.enemies
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("yacht") and e.is_alive(slot):
			return slot
	return -1


## Steht er gerade im Bild, ob am Gerät oder im Abbild (Enzyklopädie: gesehen)?
func present() -> int:
	var e := game.enemies
	if game.replica:
		for slot in replica:
			if slot < Enemies.CAP and e.is_alive(slot) and e.kind[slot] == EnemyTypes.YACHT_INVESTOR:
				return slot
		return -1
	return _boss()


## Gibt es gerade etwas von ihm (für die Bots)?
func active() -> bool:
	return not corks.is_empty() or present() >= 0 or dock != Vector2.INF


## Für den Autopiloten: Liegt p in einem Landeplatz?
func blocks(p: Vector2) -> bool:
	for entry in corks:
		if p.distance_to(Vector2(entry[2], entry[3])) < float(entry[6]) + Player.RADIUS + BOT_MARGIN:
			return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden (Landeplatz kurz vor dem Einschlag).
func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	for entry in corks:
		if at > float(entry[5]) - float(entry[4]) - 0.4 and p.distance_to(Vector2(entry[2], entry[3])) < float(entry[6]) + Player.RADIUS:
			total += CORK_DANGER
	return total


## Für die Rundenstatistik (ReactionLog, wie Whale.threats): Landeplätze der Korken.
func threats(out: Array) -> void:
	for entry in corks:
		out.append([int(entry[8]), ReactionLog.K_CORK, float(entry[4]), float(entry[5]) - float(entry[4]), Game.Hurt.CORK,
			Whale.SHAPE_CIRCLE, Vector2(entry[2], entry[3]), float(entry[6])])


## Am Boden (über dem Wasser, unter allem anderen): die Yacht (gleitet heran, schaukelt, fährt ab) und die Landeplätze der
## Korken (Ring in Champagnergold, die Fläche wächst bis zum Einschlag).
func draw_ground(canvas: CanvasItem) -> void:
	if dock != Vector2.INF:
		var arrive := clampf(dock_age / DOCK_TIME, 0.0, 1.0)
		var away := clampf(leaving / LEAVE_TIME, 0.0, 1.0) if leaving >= 0.0 else 0.0
		var out := TideRule.outward(dock) if game.tide != null else Vector2.RIGHT
		var shift := out * ((1.0 - arrive) * (1.0 - arrive) * 160.0 + away * away * 220.0)
		var bob := sin(game.time * 1.6) * 1.5
		var at := dock + shift + Vector2(0.0, bob)
		var color := Color(1, 1, 1, 1.0 - away)
		var flip := out.x < 0.0
		var rect := Rect2(at - SIZE * 0.5, SIZE)
		if flip:
			rect = Rect2(at + Vector2(SIZE.x * 0.5, -SIZE.y * 0.5), Vector2(-SIZE.x, SIZE.y))
		canvas.draw_texture_rect(Art.YACHT, rect, false, color)
	for entry in corks:
		var at := Vector2(entry[2], float(entry[3]) + Hazards.FLOOR)
		var u := clampf(float(entry[4]) / maxf(float(entry[5]), 0.01), 0.0, 1.0)
		var r := float(entry[6])
		canvas.draw_circle(at, r * u, Color(1.0, 0.85, 0.35, 0.14 + 0.16 * u))
		canvas.draw_arc(at, r, 0.0, TAU, 24, Color(1.0, 0.45, 0.2, 0.6 + 0.35 * u), 2.0)


## Über allem: Korken im Bogen, darunter ein kleiner Schaumschweif.
func draw(canvas: CanvasItem) -> void:
	for entry in corks:
		var from := Vector2(entry[0], entry[1])
		var to := Vector2(entry[2], entry[3])
		var u := clampf(float(entry[4]) / maxf(float(entry[5]), 0.01), 0.0, 1.0)
		var at := from.lerp(to, u) + Vector2(0.0, -sin(u * PI) * ARC)
		var back := from.lerp(to, maxf(0.0, u - 0.08)) + Vector2(0.0, -sin(maxf(0.0, u - 0.08) * PI) * ARC)
		canvas.draw_line(back, at, Color(1.0, 0.97, 0.85, 0.6), 2.0)
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(7, 7), Vector2(14, 14)), Hazards.pic(Hazards.PIC_CORK))


## Spielstand: Plätze des Investors, Yacht (Stelle relativ zur Mitte, Alter, Abfahrt), Korken.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("yacht") and game.enemies.is_alive(slot):
			list.append(slot)
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k]))
	b.put_u8(1 if dock != Vector2.INF else 0)
	if dock != Vector2.INF:
		b.put_16(clampi(roundi(dock.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(dock.y - center.y), -32768, 32767))
		b.put_u8(clampi(roundi(dock_age * 10.0), 0, 255))
		b.put_u8(clampi(roundi(leaving * 10.0) + 1, 0, 255))
	b.put_u8(mini(corks.size(), 255))
	for k in mini(corks.size(), 255):
		var entry: Array = corks[k]
		for n in 4:
			var value := float(entry[n]) - (center.x if n % 2 == 0 else center.y)
			b.put_16(clampi(roundi(value), -32768, 32767))
		b.put_u8(clampi(roundi(float(entry[4]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(entry[5]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(entry[6])), 0, 255))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		replica[b.get_u16()] = true
	if b.get_u8() == 1:
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		dock = Vector2(x, y)
		dock_age = b.get_u8() / 10.0
		leaving = (b.get_u8() - 1) / 10.0
	else:
		dock = Vector2.INF
	corks.clear()
	for k in b.get_u8():
		var x0 := center.x + b.get_16()
		var y0 := center.y + b.get_16()
		var x1 := center.x + b.get_16()
		var y1 := center.y + b.get_16()
		var age := b.get_u8() / 100.0
		var flight := b.get_u8() / 100.0
		corks.append([x0, y0, x1, y1, age, flight, float(b.get_u8()), 0.0, k])


## Im Abbild je Bild: Korken fliegen weiter, die Yacht schaukelt; fällt er (verblasst), meldet es Game.yacht_down.
func replica_frame(dt: float) -> void:
	dock_age += dt
	if leaving >= 0.0:
		leaving += dt
	for entry in corks:
		entry[4] = minf(float(entry[5]), float(entry[4]) + dt)
	var e := game.enemies
	for slot in replica:
		if slot < Enemies.CAP and e.kind[slot] == EnemyTypes.YACHT_INVESTOR:
			_watch[slot] = e.serial[slot]
	for slot in _watch.keys():
		if e.kind[slot] != EnemyTypes.YACHT_INVESTOR or e.serial[slot] != int(_watch[slot]) or e.state[slot] == Enemies.FREE:
			_watch.erase(slot)
		elif e.state[slot] == Enemies.DYING:
			_watch.erase(slot)
			if not _reported.has(e.serial[slot]):
				_reported[e.serial[slot]] = true
				game.yacht_down.emit()


## Feierabend (Bosses.clear) und neue Runde.
func clear() -> void:
	corks.clear()
	replica.clear()
	_watch.clear()
	dock = Vector2.INF
	dock_age = 0.0
	leaving = -1.0
