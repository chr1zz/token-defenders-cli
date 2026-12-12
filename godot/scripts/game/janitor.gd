class_name Janitor
extends RefCounted
## Der Hausmeister, geheimer Gast der Überstunden in der Singularität (docs/konzept-singularitaet.md), wie der
## Yacht-Investor in der Steueroase (Yacht): frei erfunden, ohne Vorbild. Er kommt einmal je Runde, AT Spielsekunden nach
## Beginn der Überstunden (Maps „secret“, Spawner._plan_overtime), WARN vorher kündigt ihn das Brummen eines Staubsaugers
## an. Gehört zu Bosses (janitor).
##
## - Sog: Um ihn liegt ein Kreis (SUCK_R, immer gezeichnet, Staubfäden ziehen hinein). Tokens und Funde darin gleiten zu
##   ihm und verschwinden im Beutel (nicht die Koffer), Figuren darin zieht er sanft heran.
## - Steckdose: Beim Auftritt steht eine Steckdose des Modells am Boden (Stecker und Blitz-Zeichen, Kabel zu ihm), hinter
##   der Figur, von ihm aus gesehen. Erreicht er sie, steckt er ein: OUTAGE_WARN lang pulsiert das Licht ruhig (Darkness,
##   höchstens 1 Hz), dann ist Bosses.DARK_TIME Stromausfall wie beim Liquidator (Bosses.dark_phase), danach Flutlicht.
##   Ein Stromausfall je Besuch: Ist das Licht danach wieder normal, zieht er den Stecker und geht mit dem Beutel
##   (Feierabend, ohne Beute; vorher machte er alle 12 s wieder dunkel, bis er fiel, Bot-Probe 04.12.2026).
## Fällt er, gibt es einen dicken Koffer, Tokens, Token-Cache (Game.on_kill) und den Inhalt des Beutels zurück (bis
## BAG_MAX). Die Enzyklopädie zeigt ihn erst nach der ersten Begegnung (Hud, Unlocks.SECRET_HAUSMEISTER).
##
## Bots: blocks und danger zeigen den Sog, hunt zieht sie bis an seinen Rand. Online gehen er und die Steckdose mit dem
## Spielstand, der Sog der Figur wirkt auch in der Vorausrechnung (Player.moved, pull).

## Auftritt: so viele Spielsekunden nach Beginn der Überstunden, so lange vorher das Brummen
const AT := 70.0
const WARN := 4.0
## Sog: Radius, Tempo der Funde (am Rand halb so schnell), Abstand, ab dem sie im Beutel sind, Zug an den Figuren
const SUCK_R := 110.0
const SUCK_SPEED := 150.0
const SUCK_EAT := 14.0
const PULL := 28.0
## Was er einsaugt (Koffer, Backofen und Schließfach-Koffer nicht)
const SUCKS := [Pickups.TOKEN, Pickups.PIZZA, Pickups.MAGNET, Pickups.NOTAUS, Pickups.CACHE, Pickups.NFT, Pickups.RUG,
	Pickups.FAKE]
## Steckdose: so weit hinter der Figur (von seinem Eingang aus), ab diesem Abstand steckt er ein
const SOCKET_BEYOND := 240.0
const PLUG_REACH := 18.0
## Stromausfall: Vorwarnung (ruhiges Pulsieren mit WARN_HZ)
const OUTAGE_WARN := 3.0
const WARN_HZ := 1.0
## Belohnung (zusätzlich zum dicken Koffer): Tokens und ihr Wert, höchstens so viel aus dem Beutel zurück
const REWARD_TOKENS := 20
const REWARD_VALUE := 25.0
const BAG_MAX := 600.0
## Brummen, solange er im Bild ist (Sekunden zwischen zwei Tönen)
const HUM_EVERY := 4.0
## Bots: Rand um den Sog, Gefahr darin, wie weit sie ihn jagen
const BOT_MARGIN := 14.0
const SUCK_DANGER := 3.0
const HUNT_REACH := 900.0

var bosses: Bosses
var game: Game
## Steckdose (Vector2.INF: keine), eingesteckt, Zeit bis zum nächsten Stromausfall
var socket := Vector2.INF
var plugged := false
var outage_wait := 0.0
## Der Stromausfall dieses Besuchs lief schon (danach geht er)
var outage_done := false
## Wert der eingesaugten Tokens (kommt zurück, wenn er fällt)
var bag := 0.0
var _hum := 0.0
## Im Abbild: seine Plätze
var replica := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Er kommt (Bosses.register).
func register(_slot: int, info: Dictionary) -> void:
	info["janitor"] = true


## Ankündigung (Spawner, Ereignis „hausmeister_tease“): WARN vor dem Auftritt.
func tease() -> void:
	game.announce(Lang.t("Irgendwo brummt ein Staubsauger …"), true)
	Sfx.play("staubsauger")


## Auftritt (Spawner, Ereignis „hausmeister“, auch über die Testtaste F7): Er kommt vom Rand, die Steckdose liegt hinter
## der Figur. Liefert den Platz (−1, wenn das Feld voll ist).
func arrive(scale: float) -> int:
	var prey := game.nearest_player(game.focus).position
	var door := game.spawner.spawn_point(false)
	var slot := game.enemies.spawn(EnemyTypes.HAUSMEISTER, door.x, door.y, scale)
	if slot < 0:
		return -1
	var away := (prey - door).normalized() if prey.distance_to(door) > 1.0 else Vector2.RIGHT
	socket = game.obstacles.push_out(prey.x + away.x * SOCKET_BEYOND, prey.y + away.y * SOCKET_BEYOND, 16.0)
	plugged = false
	outage_wait = 0.0
	outage_done = false
	bag = 0.0
	_hum = HUM_EVERY
	Sfx.play("staubsauger", 0.9)
	game.shake = maxf(game.shake, 0.2)
	game.announce(Lang.t("Der Hausmeister kommt!"), true)
	game.announce(Lang.t("Er saugt Tokens und Funde weg und will an die Steckdose (Blitz). Halte ihn auf, sonst geht das Licht aus!"))
	bosses.say(slot, "hausmeister_come")
	return slot


## Er läuft zur Steckdose; dort steckt er ein und bleibt stehen.
func step_boss(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if socket == Vector2.INF:
		bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])
		return
	if plugged:
		if outage_done and bosses.dark_phase == Bosses.LIGHT_NORMAL:
			_leave(slot, at)
			return
		bosses.walk(slot, socket, 0.0)
		return
	if at.distance_to(socket) <= PLUG_REACH:
		_plug(slot)
		bosses.walk(slot, socket, 0.0)
		return
	bosses.walk(slot, socket, e.speed[slot])


## Nach dem Stromausfall: Stecker raus, Feierabend; der Beutel geht mit ihm.
func _leave(slot: int, at: Vector2) -> void:
	game.announce(Lang.t("Der Hausmeister zieht den Stecker und macht Feierabend. Die Tokens im Beutel nimmt er mit."))
	game.effects.poof(at.x, at.y)
	game.enemies.remove(slot)
	bosses.state.erase(slot)
	plugged = false
	outage_done = false
	socket = Vector2.INF
	bag = 0.0


func _plug(slot: int) -> void:
	plugged = true
	outage_wait = 0.0
	Sfx.play("lights", 0.7)
	game.announce(Lang.t("Der Hausmeister steckt ein: Gleich ist der Strom weg!"), true)
	bosses.say(slot, "hausmeister_plug")


## Je Schritt (Bosses.update): Sog, Stromausfall, Brummen.
func update(dt: float) -> void:
	var slot := _boss()
	if slot < 0:
		if socket != Vector2.INF or plugged:
			socket = Vector2.INF
			plugged = false
		return
	var e := game.enemies
	_suck(Vector2(e.px[slot], e.py[slot]), dt)
	_hum_tick(Vector2(e.px[slot], e.py[slot]), dt)
	if plugged and not outage_done and bosses.dark_phase == Bosses.LIGHT_NORMAL:
		outage_wait -= dt
		if outage_wait <= 0.0:
			outage_done = true
			bosses.dark_phase = Bosses.LIGHT_WARN
			bosses.dark_left = OUTAGE_WARN
			game.ensure_darkness()
			Sfx.play("brownout")
			game.announce(Lang.t("Stromausfall in drei Sekunden!"), true)


## Tokens und Funde im Sog gleiten zu ihm, ganz nah landen sie im Beutel.
func _suck(at: Vector2, dt: float) -> void:
	var pk := game.pickups
	if pk == null:
		return
	var reach2 := SUCK_R * SUCK_R
	for i in pk.high:
		if pk.alive[i] == 0 or pk.pulled[i] == 1 or not (int(pk.kind[i]) in SUCKS):
			continue
		var off := at - Vector2(pk.px[i], pk.py[i])
		var d2 := off.length_squared()
		if d2 > reach2:
			continue
		var d := sqrt(d2)
		if d <= SUCK_EAT:
			if pk.kind[i] == Pickups.TOKEN:
				bag += pk.value[i]
				if game.recording():
					pk.eaten += pk.value[i]
			pk._free(i)
			continue
		var step := minf(d, SUCK_SPEED * (1.0 - 0.5 * d / SUCK_R) * dt)
		pk.px[i] += off.x / d * step
		pk.py[i] += off.y / d * step


func _hum_tick(at: Vector2, dt: float) -> void:
	_hum -= dt
	if _hum <= 0.0:
		_hum = HUM_EVERY
		if game.view_rect().grow(40.0).has_point(at):
			Sfx.play("staubsauger", 1.0, -6.0)


## Gefallen (Game.on_kill über Bosses.on_down): Steckdose aus, das Licht kommt zurück (Bosses._light).
func on_down(slot: int, info: Dictionary) -> void:
	if not info.has("janitor"):
		return
	bosses.say(slot, "hausmeister_down")
	plugged = false
	socket = Vector2.INF


## Was aus dem Beutel zurückkommt (Game.on_kill), danach leer.
func empty_bag() -> float:
	var out := minf(bag, BAG_MAX)
	bag = 0.0
	return out


## Platz des Hausmeisters, −1 ohne.
func _boss() -> int:
	var e := game.enemies
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("janitor") and e.is_alive(slot):
			return slot
	return -1


## Steht er gerade im Bild, ob am Gerät oder im Abbild (Enzyklopädie: gesehen; Sog der Figur)?
func present() -> int:
	var e := game.enemies
	if game.replica:
		for slot in replica:
			if slot < Enemies.CAP and e.is_alive(slot) and e.kind[slot] == EnemyTypes.HAUSMEISTER:
				return slot
		return -1
	return _boss()


## Gibt es gerade etwas von ihm (für die Bots)?
func active() -> bool:
	return present() >= 0


## Sog an der Figur (Player.moved): Wer im Kreis steht, wird sanft zu ihm gezogen, am Rand kaum.
func pull(to: Vector2, dt: float) -> Vector2:
	var slot := present()
	if slot < 0:
		return to
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var d := to.distance_to(at)
	if d >= SUCK_R or d < 1.0:
		return to
	return to + (at - to) / d * minf(d, PULL * (1.0 - d / SUCK_R) * dt)


## Für den Autopiloten: Liegt p im Sog?
func blocks(p: Vector2) -> bool:
	var slot := present()
	if slot < 0:
		return false
	var e := game.enemies
	return p.distance_to(Vector2(e.px[slot], e.py[slot])) < SUCK_R + Player.RADIUS + BOT_MARGIN


## Für das Spielermodell: Gefahr an p (im Sog).
func danger(p: Vector2, _at: float) -> float:
	var slot := present()
	if slot < 0:
		return 0.0
	var e := game.enemies
	return SUCK_DANGER if p.distance_to(Vector2(e.px[slot], e.py[slot])) < SUCK_R + Player.RADIUS else 0.0


## Für die Bots: Richtung zu ihm, wenn er näher als HUNT_REACH und weiter als near (mindestens bis an den Sog) weg ist;
## sonst null.
func hunt(p: Vector2, near: float) -> Vector2:
	var slot := present()
	if slot < 0:
		return Vector2.ZERO
	var e := game.enemies
	var off := Vector2(e.px[slot], e.py[slot]) - p
	var d := off.length()
	if d > HUNT_REACH or d <= maxf(near, SUCK_R + BOT_MARGIN + 30.0):
		return Vector2.ZERO
	return off / d


## Lichtpunkt im Stromausfall (Darkness._spots): die Steckdose glimmt.
func spots(out: PackedVector3Array) -> void:
	if socket == Vector2.INF or out.size() >= Darkness.SPOTS:
		return
	var at := (socket - game.camera.position) / game.view_size + Vector2(0.5, 0.5)
	out.append(Vector3(at.x, at.y, 30.0 / maxf(game.view_size.y, 1.0)))


## Am Boden: der Sog (Kreis mit Staubfäden, die langsam hineinziehen), die Steckdose (Platte mit zwei Löchern und Blitz,
## ein ruhig pulsierender Ring) und das Kabel von ihm zur Steckdose (gestrichelt, eingesteckt durchgezogen).
func draw_ground(canvas: CanvasItem) -> void:
	var slot := present()
	var e := game.enemies
	var at := Vector2.INF
	if slot >= 0:
		at = Vector2(e.px[slot], e.py[slot] + Hazards.FLOOR)
		canvas.draw_circle(at, SUCK_R, Color(0.75, 0.85, 0.95, 0.07))
		canvas.draw_arc(at, SUCK_R, 0.0, TAU, 48, Color(0.8, 0.9, 1.0, 0.55), 2.0)
		# Staubfäden: kurze Bögen, die sich langsam (eine Runde in vier Sekunden) nach innen drehen
		for k in 6:
			var u := fposmod(game.time * 0.35 + k / 6.0, 1.0)
			var r := SUCK_R * (1.0 - u) + 12.0
			var turn := TAU * k / 6.0 + game.time * TAU * 0.25
			canvas.draw_arc(at, r, turn, turn + 0.5, 6, Color(0.85, 0.9, 1.0, 0.25 + 0.45 * u), 1.5)
		# Kessel des Staubsaugers hinter ihm
		var behind := Vector2(-18.0, -4.0)
		if e.sprites.size() > slot and e.sprites[slot] != null and e.sprites[slot].flip_h:
			behind.x = 18.0
		var body := Vector2(e.px[slot], e.py[slot]) + behind
		canvas.draw_circle(body, 9.0, Color(0.1, 0.1, 0.12))
		canvas.draw_circle(body, 7.5, Color(0.78, 0.25, 0.22))
		canvas.draw_circle(body + Vector2(-2.0, -2.5), 2.5, Color(1.0, 0.7, 0.6, 0.8))
	if socket == Vector2.INF:
		return
	var plate := socket + Vector2(0.0, Hazards.FLOOR)
	if at != Vector2.INF:
		if plugged:
			canvas.draw_line(at, plate, Color(0.12, 0.12, 0.14), 2.0)
		else:
			canvas.draw_dashed_line(at, plate, Color(0.9, 0.9, 0.95, 0.5), 1.5, 6.0)
	var pulse := 0.5 + 0.5 * sin(game.time * TAU * 0.8)
	canvas.draw_arc(plate, 24.0, 0.0, TAU, 32, Color(1.0, 0.85, 0.3, 0.45 + 0.3 * pulse), 2.0)
	canvas.draw_rect(Rect2(plate - Vector2(10.0, 12.0), Vector2(20.0, 24.0)), Color(0.08, 0.08, 0.1))
	canvas.draw_rect(Rect2(plate - Vector2(9.0, 11.0), Vector2(18.0, 22.0)), Color(0.9, 0.9, 0.88))
	canvas.draw_circle(plate + Vector2(0.0, 3.0), 6.0, Color(0.7, 0.7, 0.68))
	canvas.draw_circle(plate + Vector2(-2.5, 3.0), 1.4, Color(0.1, 0.1, 0.1))
	canvas.draw_circle(plate + Vector2(2.5, 3.0), 1.4, Color(0.1, 0.1, 0.1))
	# Blitz-Zeichen über der Steckdose (Form, nicht nur Farbe)
	var bolt := PackedVector2Array([Vector2(2, -34), Vector2(-5, -24), Vector2(0, -24), Vector2(-3, -15), Vector2(6, -27),
		Vector2(1, -27), Vector2(4, -34)])
	for k in bolt.size():
		bolt[k] += plate
	canvas.draw_colored_polygon(bolt, Color(1.0, 0.82, 0.2))
	bolt.append(bolt[0])
	canvas.draw_polyline(bolt, Color(0.1, 0.08, 0.05), 1.0)


## Spielstand: Plätze des Hausmeisters, Steckdose (Stelle relativ zur Mitte), eingesteckt.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("janitor") and game.enemies.is_alive(slot):
			list.append(slot)
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k]))
	b.put_u8((1 if socket != Vector2.INF else 0) | (2 if plugged else 0))
	if socket != Vector2.INF:
		b.put_16(clampi(roundi(socket.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(socket.y - center.y), -32768, 32767))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		replica[b.get_u16()] = true
	var bits := b.get_u8()
	plugged = bits & 2 != 0
	if bits & 1 != 0:
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		socket = Vector2(x, y)
	else:
		socket = Vector2.INF


## Im Abbild je Bild: Brummen, Darkness für den Stromausfall (Bosses.dark_phase kommt mit dem Spielstand).
func replica_frame(dt: float) -> void:
	var slot := present()
	if slot >= 0:
		var e := game.enemies
		_hum_tick(Vector2(e.px[slot], e.py[slot]), dt)
	if bosses.dark_phase != Bosses.LIGHT_NORMAL and (slot >= 0 or plugged):
		game.ensure_darkness()


## Feierabend (Bosses.clear) und neue Runde.
func clear() -> void:
	replica.clear()
	socket = Vector2.INF
	plugged = false
	outage_wait = 0.0
	outage_done = false
	bag = 0.0
