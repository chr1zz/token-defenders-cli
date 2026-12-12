class_name CeoLeder
extends RefCounted
## Der CEO in Leather Jacket, geheimer Boss der Überstunden in der Mining-Halle (docs/konzept-mining-halle.md, Wunsch
## von chrizz: „CEO in Leather Jacket“, so in allen Sprachen). Eine Anspielung, kein Abbild: kein echter Name, kein
## Logo, keine Markenfarbe. Er kommt einmal je Runde, AT Spielsekunden nach Beginn der Überstunden (Maps „secret“,
## Spawner._plan_overtime), WARN vorher kündigt ihn eine Ansage an; sein Auftritt ist eine Keynote (Ton, Blitz,
## Scheinwerfer). Zwei Stufen Leben (BossPhases, Plan „ceo_leder“): erst die Lederjacke, eine Rüstung (JACKET_DAMAGE),
## dann er selbst (eigenes Bild ohne Jacke, Zeile 1). Gehört zu Bosses (ceo) wie der Krypto-Wal (wal).
##
## - Grafikkarten (BossPhases „gpu“): wirft eine Grafikkarte im Bogen auf die Stelle, wo die nächste Figur gleich ist;
##   der Landeplatz steht als roter Ring am Boden, bis sie einschlägt (Game.Hurt.GPU).
## - Chips (ohne Jacke, „chips“): eine Reihe kleiner Chips, ebenso angekündigt.
## - Warteschlange („queue“): QUEUE Käufer (Sorte BUYER) kommen hintereinander zu ihm. Wer bis zu ihm durchkommt, kauft:
##   Er bekommt SALE_HEAL seines Lebens zurück (höchstens bis zum Anfang seiner Stufe), „The more you buy, the more you
##   save!“. Käufer zu erledigen bringt ihr Geld als Tokens.
## Fällt er, gibt es einen dicken Koffer, viele Tokens und Token-Cache (Game.on_kill), und Game.secret_down meldet es:
## Sein Erfolg kommt über ein Ereignis (Achievements.unlock in main.gd), weil nach 17 Uhr keine Erfolge der Runde mehr
## geprüft werden. Die Enzyklopädie zeigt ihn erst nach der ersten Begegnung (Unlocks.boss_seen, Hud).
##
## Bots: blocks und danger zeigen die Landeplätze. Online gehen Jacke, Würfe und Scheinwerfer mit dem Spielstand.

## Auftritt: so viele Spielsekunden nach Beginn der Überstunden, so lange vorher die Ankündigung, so lange der Scheinwerfer
const AT := 70.0
const WARN := 3.0
const SPOT_TIME := 5.0
## So weit von der nächsten Figur tritt er auf (im Bild)
const STAGE := 150.0
## Die Lederjacke nimmt so viel des Schadens
const JACKET_DAMAGE := 0.6
## Grafikkarte: Flugzeit, Reichweite, Schaden (mal Spawner.power_scale), Bogenhöhe
const GPU_FLIGHT := 1.0
const GPU_RADIUS := 26.0
const GPU_DAMAGE := 18.0
const ARC := 70.0
## Chips: Zahl, Abstand, Flugzeit, Reichweite, Schaden
const CHIPS := 4
const CHIP_GAP := 30.0
const CHIP_FLIGHT := 0.8
const CHIP_RADIUS := 16.0
const CHIP_DAMAGE := 10.0
## Warteschlange: Käufer, Abstand in der Schlange, wie nahe der vorderste kommen muss, wie viel Leben ein Verkauf bringt
const QUEUE := 5
const QUEUE_GAP := 16.0
const SALE_REACH := 8.0
const SALE_HEAL := 0.03
## Belohnung (zusätzlich zum dicken Koffer): Tokens und ihr Wert
const REWARD_TOKENS := 24
const REWARD_VALUE := 25.0
## Art der Würfe
const CARD := 0
const CHIP := 1
## Bots: Rand um den Landeplatz, Gefahr in danger
const BOT_MARGIN := 8.0
const CARD_DANGER := 8.0
## Spielstand
const BIT_JACKET := 1
const NOBODY := 0xFFFF

var bosses: Bosses
var game: Game
## Würfe im Flug: [von x, von y, nach x, nach y, Alter, Flugzeit, Reichweite, Schaden, Art, Nummer]
var cards: Array = []
## Warteschlangen: je Schlange die Käufer als [Platz, Nummer (Enemies.serial)], der vorderste zuerst
var queues: Array = []
## Scheinwerfer nach dem Auftritt: Restzeit
var spot := 0.0
var serial := 0
## Einmal je Runde die Hinweise zur Jacke und zur Schlange
var told_queue := false
## Im Abbild vom Server: Platz → Bits; schon gemeldet, dass er fiel
var replica := {}
var _reported := {}
## Im Abbild: CEOs, die schon im Bild waren (Platz → Nummer), um ihren Fall zu bemerken
var _watch := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Er oder ein Käufer kommt (Bosses.register; die Phasen startet Bosses über „plan“).
func register(_slot: int, info: Dictionary) -> void:
	if int(info["kind"]) == EnemyTypes.CEO_LEDER:
		info["ceo"] = true
		info["jacket"] = true
	else:
		info["buyer"] = true


## Ankündigung (Spawner, Ereignis „keynote“): WARN vor dem Auftritt.
func tease() -> void:
	game.announce(Lang.t("Psst … gleich beginnt in der Halle eine Keynote."), true)
	Sfx.play("lights", 0.7)


## Auftritt (Spawner, Ereignis „ceo_leder“, auch über die Testtaste F7): auf der Bühne, also im Bild, STAGE von der nächsten
## Figur (nicht in einem Hindernis; findet sich keine Stelle, knapp außerhalb des Bildes), mit Keynote. Liefert den Platz
## (−1, wenn das Feld voll ist).
func arrive(scale: float) -> int:
	var at := _stage()
	var slot := game.enemies.spawn(EnemyTypes.CEO_LEDER, at.x, at.y, scale)
	if slot < 0:
		return -1
	spot = SPOT_TIME
	Sfx.play("keynote")
	Sfx.duck(-10.0)
	game.flash(Color(1.0, 0.85, 0.4, 0.45))
	game.shake = maxf(game.shake, 0.35)
	game.announce(Lang.t("Bühne frei: CEO in Leather Jacket!"), true)
	game.announce(Lang.t("Lederjacke zuerst, dann er. Lass keinen Käufer bis zur Kasse."))
	bosses.say(slot, "ceo_leder_come")
	return slot


## Wo er auftritt: im sicher sichtbaren Bild, STAGE von der nächsten Figur, frei von Hindernissen.
func _stage() -> Vector2:
	var prey := game.nearest_player(game.focus).position
	var seen := game.seen_rect().grow(-30.0)
	for attempt in 12:
		var spot := prey + Vector2.from_angle(game.rng.randf() * TAU) * STAGE
		if seen.has_point(spot) and not (game.obstacles.active() and game.obstacles.blocked(spot.x, spot.y, 20.0)):
			game.effects.poof(spot.x, spot.y)
			return spot
	return game.spawner.spawn_point(false)


## Er läuft heran; zieht er die Jacke aus (Phase 2), wechselt das Bild.
func step_boss(slot: int, info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if bool(info["jacket"]) and _phase(info) >= 1:
		info["jacket"] = false
		e.row[slot] = 1
		e.shown[slot] = -1
		Sfx.play("jacke")
		game.effects.poof(at.x, at.y - 10.0)
		game.effects.text(at.x - 40.0, at.y - 60.0, Lang.t("Lederjacke runter!"), Color("#ffd35a"))
		bosses.say(slot, "ceo_leder_jacket")
	bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


## Ein Käufer: der vorderste zu ihm (dort kauft er), die anderen hinter ihrem Vordermann. Ohne CEO jagen sie die Figur.
func step_buyer(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var boss := _boss()
	if boss < 0:
		bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])
		return
	var ahead := _ahead(slot)
	if ahead < 0:
		var till := Vector2(e.px[boss], e.py[boss])
		if at.distance_to(till) <= e.radius[boss] + e.radius[slot] + SALE_REACH:
			_sale(boss, slot)
			return
		bosses.walk(slot, till, e.speed[slot])
		return
	var front := Vector2(e.px[ahead], e.py[ahead])
	var off := at - front
	var place := front + (off.normalized() if off.length() > 0.5 else Vector2.RIGHT) * QUEUE_GAP
	bosses.walk(slot, place, e.speed[slot] if at.distance_to(place) > 2.0 else 0.0)


## Der Käufer vor diesem in seiner Schlange (−1: er ist vorn).
func _ahead(slot: int) -> int:
	var e := game.enemies
	for queue in queues:
		var before := -1
		for entry in queue:
			var other := int(entry[0])
			if not (e.is_alive(other) and e.serial[other] == int(entry[1])):
				continue
			if other == slot:
				return before
			before = other
	return -1


## Verkauft: Der Käufer geht mit seiner Karte, der CEO bekommt Leben zurück (höchstens bis zum Anfang seiner Stufe).
func _sale(boss: int, buyer: int) -> void:
	var e := game.enemies
	var info: Dictionary = bosses.state.get(boss, BossPhases.NONE)
	var top := 1.0
	var run: Dictionary = info.get("plan", BossPhases.NONE)
	if not run.is_empty():
		top = float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["from"])
	e.hp[boss] = minf(e.hp_max[boss] * top, e.hp[boss] + e.hp_max[boss] * SALE_HEAL)
	game.effects.poof(e.px[buyer], e.py[buyer])
	game.effects.text(e.px[boss] - 30.0, e.py[boss] - 64.0, Lang.t("Verkauft!"), Color("#8fd27a"))
	e.remove(buyer)
	Sfx.play("kasse")
	if game.rng.randf() < 0.5:
		bosses.say(boss, "ceo_leder_sale")


## Grafikkarte (BossPhases „gpu“ über Bosses.attack_gpu): im Bogen auf die Stelle, wo die nächste Figur bei der Landung ist.
func throw_card(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 20.0)
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * GPU_FLIGHT
	serial += 1
	cards.append([at.x, at.y, aim.x, aim.y, 0.0, GPU_FLIGHT, GPU_RADIUS, GPU_DAMAGE, CARD, serial])
	Sfx.play("throw", 0.8)
	if game.rng.randf() < 0.25:
		bosses.say(slot, "ceo_leder_throw")


## Chips (ohne Jacke, „chips“): eine Reihe quer zur Richtung auf die Figur.
func throw_chips(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 20.0)
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * CHIP_FLIGHT
	var across := (aim - at).orthogonal().normalized() if aim.distance_to(at) > 1.0 else Vector2.UP
	for k in CHIPS:
		var spot := aim + across * CHIP_GAP * (k - (CHIPS - 1) * 0.5)
		serial += 1
		cards.append([at.x, at.y, spot.x, spot.y, 0.0, CHIP_FLIGHT, CHIP_RADIUS, CHIP_DAMAGE, CHIP, serial])
	Sfx.play("throw", 1.3)


## Warteschlange („queue“): QUEUE Käufer hintereinander, vom Rand her auf ihn zu.
func call_queue(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var boss := Vector2(e.px[slot], e.py[slot])
	var start := game.spawner.spawn_point(false)
	var dir := (start - boss).normalized() if start.distance_to(boss) > 1.0 else Vector2.RIGHT
	var queue: Array = []
	for k in QUEUE:
		var spot := start + dir * QUEUE_GAP * k
		var buyer := e.spawn(EnemyTypes.BUYER, spot.x, spot.y, game.spawner.hp_scale())
		if buyer >= 0:
			queue.append([buyer, e.serial[buyer]])
	if queue.is_empty():
		return
	queues.append(queue)
	bosses.say(slot, "ceo_leder_queue")
	if not told_queue:
		told_queue = true
		game.announce(Lang.t("Warteschlange! Wer bis zu ihm kommt, kauft, und er wird stärker."))


## Je Schritt (Bosses.update): Würfe landen, Schlangen ohne Käufer weg, der Scheinwerfer geht aus.
func update(dt: float) -> void:
	spot = maxf(0.0, spot - dt)
	var k := 0
	while k < cards.size():
		var entry: Array = cards[k]
		entry[4] = float(entry[4]) + dt
		if float(entry[4]) < float(entry[5]):
			k += 1
			continue
		cards.remove_at(k)
		_land(entry)
	if not queues.is_empty():
		var e := game.enemies
		queues = queues.filter(func(queue: Array) -> bool:
			return queue.any(func(entry: Array) -> bool: return e.is_alive(int(entry[0])) and e.serial[int(entry[0])] == int(entry[1])))


func _land(entry: Array) -> void:
	var at := Vector2(entry[2], entry[3])
	bosses.marks.append([at.x, at.y, 0.0, Bosses.MARK_FLASH])
	game.effects.poof(at.x, at.y)
	Sfx.play("boom", 1.8 if int(entry[8]) == CHIP else 1.4, -8.0)
	for figure in game.players:
		if not figure.downed and figure.position.distance_to(at) <= float(entry[6]):
			game.hurt_player(float(entry[7]) * game.spawner.power_scale(), figure, Game.Hurt.GPU)


## Wie viel Schaden er nimmt: mit Lederjacke weniger.
func damage_factor(_slot: int, info: Dictionary) -> float:
	return JACKET_DAMAGE if bool(info.get("jacket", false)) else 1.0


## Gefallen (Game.on_kill über Bosses.on_down): Er geht ab, Würfe und Schlangen sind vorbei (die Käufer jagen ab jetzt
## die Figur), und Game meldet es (secret_down) für seinen Erfolg.
func on_down(slot: int, info: Dictionary) -> void:
	if not info.has("ceo"):
		return
	cards.clear()
	queues.clear()
	spot = 0.0
	var e := game.enemies
	bosses.say(slot, "ceo_leder_down")
	_reported[e.serial[slot]] = true
	game.secret_down.emit()


## Platz des CEO, −1 ohne.
func _boss() -> int:
	var e := game.enemies
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("ceo") and e.is_alive(slot):
			return slot
	return -1


## Steht er gerade im Bild, ob am Gerät oder im Abbild (Enzyklopädie: gesehen)?
func present() -> int:
	var e := game.enemies
	if game.replica:
		for slot in replica:
			if slot < Enemies.CAP and e.is_alive(slot) and e.kind[slot] == EnemyTypes.CEO_LEDER:
				return slot
		return -1
	return _boss()


## Gibt es gerade etwas von ihm (für die Bots)?
func active() -> bool:
	return not cards.is_empty() or present() >= 0


## Für den Autopiloten: Liegt p in einem Landeplatz?
func blocks(p: Vector2) -> bool:
	for entry in cards:
		if p.distance_to(Vector2(entry[2], entry[3])) < float(entry[6]) + Player.RADIUS + BOT_MARGIN:
			return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden (Landeplatz kurz vor dem Einschlag).
func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	for entry in cards:
		if at > float(entry[5]) - float(entry[4]) - 0.4 and p.distance_to(Vector2(entry[2], entry[3])) < float(entry[6]) + Player.RADIUS:
			total += CARD_DANGER
	return total


## Für die Rundenstatistik (ReactionLog, wie Whale.threats): Landeplätze der Würfe.
func threats(out: Array) -> void:
	for entry in cards:
		out.append([int(entry[9]), ReactionLog.K_GPU, float(entry[4]), float(entry[5]) - float(entry[4]), Game.Hurt.GPU,
			Whale.SHAPE_CIRCLE, Vector2(entry[2], entry[3]), float(entry[6])])


## Lichtpunkte in der dunklen Halle: er selbst (Scheinwerfer) und die Landeplätze.
func lights(out: Array, view: Rect2, center: Vector2) -> void:
	var slot := present()
	if slot >= 0:
		var e := game.enemies
		var at := Vector2(e.px[slot], e.py[slot] - 18.0)
		if view.has_point(at):
			out.append([0.0 if spot > 0.0 else at.distance_squared_to(center), at, 70.0 if spot > 0.0 else 40.0])
	for entry in cards:
		var at := Vector2(entry[2], entry[3])
		if view.has_point(at):
			out.append([at.distance_squared_to(center), at, float(entry[6]) + 10.0])


## Am Boden: Landeplätze (roter Ring, die Fläche wächst bis zum Einschlag), nach dem Auftritt der Scheinwerferkegel.
func draw_ground(canvas: CanvasItem) -> void:
	var slot := present()
	if slot >= 0 and spot > 0.0:
		var e := game.enemies
		var at := Vector2(e.px[slot], e.py[slot] + Hazards.FLOOR)
		var fade := clampf(spot / 1.0, 0.0, 1.0)
		canvas.draw_circle(at, 46.0, Color(1.0, 0.92, 0.6, 0.18 * fade))
		canvas.draw_arc(at, 46.0, 0.0, TAU, 32, Color(1.0, 0.9, 0.55, 0.5 * fade), 2.0)
	for entry in cards:
		var at := Vector2(entry[2], float(entry[3]) + Hazards.FLOOR)
		var u := clampf(float(entry[4]) / maxf(float(entry[5]), 0.01), 0.0, 1.0)
		var r := float(entry[6])
		canvas.draw_circle(at, r * u, Color(1.0, 0.2, 0.15, 0.14 + 0.14 * u))
		canvas.draw_arc(at, r, 0.0, TAU, 24, Color(1.0, 0.35, 0.2, 0.6 + 0.35 * u), 2.0)


## Über allem: Würfe im Bogen (Grafikkarte oder Chip, mit Schatten am Landeplatz).
func draw(canvas: CanvasItem) -> void:
	for entry in cards:
		var from := Vector2(entry[0], entry[1])
		var to := Vector2(entry[2], entry[3])
		var u := clampf(float(entry[4]) / maxf(float(entry[5]), 0.01), 0.0, 1.0)
		var at := from.lerp(to, u) + Vector2(0.0, -sin(u * PI) * ARC)
		var pic := Hazards.PIC_GPU if int(entry[8]) == CARD else Hazards.PIC_CHIP
		var size := 16.0 if int(entry[8]) == CARD else 12.0
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)), Hazards.pic(pic))


## Spielstand: je CEO Platz und Bits (Jacke), Restzeit des Scheinwerfers, Würfe (von, nach relativ zur Mitte, Alter,
## Flugzeit, Reichweite, Art).
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("ceo") and game.enemies.is_alive(slot):
			list.append([slot, BIT_JACKET if bool(info["jacket"]) else 0])
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k][0]))
		b.put_u8(int(list[k][1]))
	b.put_u8(clampi(roundi(spot * 10.0), 0, 255))
	b.put_u8(mini(cards.size(), 255))
	for k in mini(cards.size(), 255):
		var entry: Array = cards[k]
		for n in 4:
			var value := float(entry[n]) - (center.x if n % 2 == 0 else center.y)
			b.put_16(clampi(roundi(value), -32768, 32767))
		b.put_u8(clampi(roundi(float(entry[4]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(entry[5]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(entry[6])), 0, 255))
		b.put_u8(int(entry[8]))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		replica[slot] = b.get_u8()
	spot = b.get_u8() / 10.0
	cards.clear()
	for k in b.get_u8():
		var x0 := center.x + b.get_16()
		var y0 := center.y + b.get_16()
		var x1 := center.x + b.get_16()
		var y1 := center.y + b.get_16()
		var age := b.get_u8() / 100.0
		var flight := b.get_u8() / 100.0
		var r := float(b.get_u8())
		cards.append([x0, y0, x1, y1, age, flight, r, 0.0, b.get_u8(), k])


## Im Abbild je Bild: Würfe fliegen weiter, ohne Jacke das andere Bild; fällt er (verblasst), meldet es Game.secret_down
## für seinen Erfolg (einmal je Körper).
func replica_frame(dt: float) -> void:
	spot = maxf(0.0, spot - dt)
	for entry in cards:
		entry[4] = minf(float(entry[5]), float(entry[4]) + dt)
	var e := game.enemies
	for slot in replica:
		if slot >= Enemies.CAP or e.kind[slot] != EnemyTypes.CEO_LEDER:
			continue
		_watch[slot] = e.serial[slot]
		if e.state[slot] == Enemies.ALIVE and int(replica[slot]) & BIT_JACKET == 0 and e.row[slot] != 1:
			e.row[slot] = 1
			e.shown[slot] = -1
	for slot in _watch.keys():
		if e.kind[slot] != EnemyTypes.CEO_LEDER or e.serial[slot] != int(_watch[slot]) or e.state[slot] == Enemies.FREE:
			_watch.erase(slot)
		elif e.state[slot] == Enemies.DYING:
			_watch.erase(slot)
			if not _reported.has(e.serial[slot]):
				_reported[e.serial[slot]] = true
				game.secret_down.emit()


## Feierabend (Bosses.clear) und neue Runde.
func clear() -> void:
	cards.clear()
	queues.clear()
	replica.clear()
	_watch.clear()
	spot = 0.0
	told_queue = false
