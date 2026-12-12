class_name Subscriptions
extends RefCounted
## Der SaaS-Vertriebler auf dem Cloud-Campus (Kartenbaum, Ebene 2; docs/kartenbaum.md): hängt der Figur ein Abo an,
## Schaden über Zeit, bis man ihn erledigt. Gelenkt über Bosses.state, kein Tactics-Stil.
##
## Er läuft auf die nächste Figur zu. Ist sie höchstens PITCH_RANGE nah, im Bild (Game.seen_rect) und hat sie weniger als
## MAX_PER_FIGURE Abos, kommt der Pitch: PITCH_WARN Sekunden steht er (act WINDUP: Warndreieck, Glühen), eine
## gestrichelte Vertragslinie führt zur Figur. Steht sie danach noch höchstens PITCH_BREAK nah, ist das Abo
## abgeschlossen: alle TICK Sekunden DAMAGE mal Spawner.power_scale (Game.Hurt.SUBSCRIPTION, Rundenstatistik „abo“),
## bis er fällt (auch durch den Not-Aus); sonst versucht er es nach RETRY wieder. Danach hält er KEEP_NEAR bis
## KEEP_FAR Abstand und läuft seitwärts mit FLEE_SPEED; ist er weiter als CATCH_UP weg, holt er mit CATCH_SPEED auf und
## bleibt so im Bild, also jagbar. Über ihm schwebt das Abo-Symbol (im Pitch blinkend), über der Figur je Abo eines.
## Bots: hunt zeigt zum eigenen Vertriebler, blocks und danger zeigen den Pitch. Online gehen Pitches und Abos mit dem
## Spielstand (encode/decode). Gehört zu Bosses (subs).

const PITCH_RANGE := 70.0
const PITCH_WARN := 1.0
const PITCH_BREAK := 110.0
const RETRY := 5.0
## Abo: Takt und Schaden je Takt (mal Spawner.power_scale), höchstens so viele je Figur
const TICK := 1.0
const DAMAGE := 1.5
const MAX_PER_FIGURE := 3
## Nach dem Verkauf: Abstand, Tempo seitwärts, ab hier holt er auf und so schnell
const KEEP_NEAR := 180.0
const KEEP_FAR := 260.0
const FLEE_SPEED := 40.0
const CATCH_UP := 320.0
const CATCH_SPEED := 70.0
const SIDE_TIME := Vector2(1.5, 3.0)
## Phasen
const APPROACH := 0
const PITCH := 1
const SOLD := 2
## Für die Bots: so viel Gefahr zählt ein Pitch kurz vor dem Abschluss (HumanPilot._danger)
const PITCH_DANGER := 3.0
## Im Pitch steht das Abo-Symbol so weit über dem Warndreieck (beide über dem Kopf)
const PITCH_LIFT := 14.0
## Bits im Spielstand
const BIT_PITCH := 1
const BIT_SOLD := 2
## Keine Figur (Spielstand)
const NOBODY := 0xFF

var bosses: Bosses
var game: Game
## Laufende Abos: [Platz des Vertrieblers, seine Nummer (Enemies.serial), Nummer der Figur, Zeit bis zum nächsten Takt]
var active: Array = []
## Einmal je Runde der Hinweis, wie man kündigt
var told := false
## Im Abbild vom Server: Platz → [Figur, Bits, Restzeit des Pitch]
var replica := {}
var _lines := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(_slot: int, info: Dictionary) -> void:
	info["saas"] = true
	info["phase"] = APPROACH
	info["target"] = -1
	info["left"] = 0.0
	info["cool"] = 0.0
	info["side"] = 1.0
	info["leg"] = 0.0


## Abos dieser Figur.
func count(index: int) -> int:
	var total := 0
	for entry in active:
		if int(entry[2]) == index:
			total += 1
	return total


func step(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	match int(info["phase"]):
		APPROACH:
			var prey := game.nearest_player(at)
			bosses.walk(slot, prey.position, e.speed[slot])
			info["cool"] = maxf(0.0, float(info["cool"]) - dt)
			if float(info["cool"]) <= 0.0 and not prey.downed and prey.position.distance_to(at) <= PITCH_RANGE \
					and count(prey.index) < MAX_PER_FIGURE and game.seen_rect().has_point(at):
				info["phase"] = PITCH
				info["target"] = prey.index
				info["left"] = PITCH_WARN
				e.act[slot] = Tactics.WINDUP
				bosses.say(slot, "saas_pitch")
				Sfx.play("windup", 1.2)
		PITCH:
			bosses.walk(slot, at, 0.0)
			info["left"] = float(info["left"]) - dt
			if float(info["left"]) > 0.0:
				return
			e.act[slot] = Tactics.CHASE
			var figure := _figure(int(info["target"]))
			if figure != null and not figure.downed and figure.position.distance_to(at) <= PITCH_BREAK \
					and count(figure.index) < MAX_PER_FIGURE:
				active.append([slot, e.serial[slot], figure.index, TICK])
				info["phase"] = SOLD
				Sfx.play("subscribe")
				bosses.say(slot, "saas_sold")
				if not told:
					told = true
					game.announce(Lang.t("Abo abgeschlossen! Erledige den Vertriebler, um zu kündigen."))
			else:
				info["phase"] = APPROACH
				info["cool"] = RETRY
		SOLD:
			_keep_away(slot, info, at, dt)


## Nach dem Verkauf: seitwärts im Band um die Figur mit dem Abo; zu weit weg holt er auf.
func _keep_away(slot: int, info: Dictionary, at: Vector2, dt: float) -> void:
	var figure := _figure(int(info["target"]))
	var prey := figure.position if figure != null else game.nearest_player(at).position
	var off := at - prey
	var d := off.length()
	if d > CATCH_UP:
		bosses.walk(slot, prey, CATCH_SPEED)
	elif d > KEEP_FAR:
		bosses.walk(slot, prey, FLEE_SPEED)
	elif d < KEEP_NEAR and d > 0.5:
		bosses.walk(slot, at + off / d * 40.0, FLEE_SPEED)
		if game.rng.randf() < dt * 0.25:
			bosses.say(slot, "saas_flee")
	else:
		info["leg"] = float(info["leg"]) - dt
		if float(info["leg"]) <= 0.0:
			info["side"] = -float(info["side"])
			info["leg"] = game.rng.randf_range(SIDE_TIME.x, SIDE_TIME.y)
		var side := off.orthogonal().normalized() * float(info["side"]) if d > 0.5 else Vector2.RIGHT
		bosses.walk(slot, at + side * 40.0, FLEE_SPEED)


func _figure(index: int) -> Player:
	return game.players[index] if index >= 0 and index < game.players.size() else null


## Je Schritt nach dem Verhalten (Bosses.update): Abos ohne lebenden Vertriebler sind gekündigt, die übrigen kosten Leben.
func update(dt: float) -> void:
	if active.is_empty():
		return
	var e := game.enemies
	var k := 0
	while k < active.size():
		var entry: Array = active[k]
		var slot := int(entry[0])
		var figure := _figure(int(entry[2]))
		if not e.is_alive(slot) or e.serial[slot] != int(entry[1]) or figure == null:
			active.remove_at(k)
			if figure != null:
				game.effects.text(figure.position.x - 30.0, figure.position.y - 34.0, Lang.t("Abo gekündigt!"), Color("#ff5ab4"))
			continue
		entry[3] = float(entry[3]) - dt
		if float(entry[3]) <= 0.0:
			entry[3] = float(entry[3]) + TICK
			if not figure.downed:
				game.hurt_player(DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.SUBSCRIPTION, slot)
		k += 1


## Für die Bots: Richtung zum nächsten Vertriebler, der dieser Figur ein Abo verkauft hat, wenn er weiter als near weg ist;
## sonst null.
func hunt(index: int, p: Vector2, near: float) -> Vector2:
	var e := game.enemies
	var best := Vector2.ZERO
	var best_d := INF
	for entry in active:
		var slot := int(entry[0])
		if int(entry[2]) != index or not e.is_alive(slot):
			continue
		var off := Vector2(e.px[slot], e.py[slot]) - p
		if off.length() < best_d:
			best_d = off.length()
			best = off
	if best_d == INF or best_d <= near:
		return Vector2.ZERO
	return best / best_d


## Laufende Pitches: [Platz, Figur, Restzeit] (am Gerät aus dem Zustand, im Abbild vom Server).
func pitches() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica:
			var entry: Array = replica[slot]
			if int(entry[1]) & BIT_PITCH:
				out.append([slot, int(entry[0]), float(entry[2])])
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("saas") and int(info["phase"]) == PITCH:
			out.append([slot, int(info["target"]), float(info["left"])])
	return out


## Für den Autopiloten: Liegt p im Bereich eines laufenden Pitch (dann geht er hinaus)?
func blocks(p: Vector2) -> bool:
	var e := game.enemies
	for entry in pitches():
		var slot := int(entry[0])
		if e.is_alive(slot) and p.distance_to(Vector2(e.px[slot], e.py[slot])) < PITCH_BREAK:
			return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden, wenn dann ein Pitch abschließt.
func danger(p: Vector2, at: float) -> float:
	var e := game.enemies
	var total := 0.0
	for entry in pitches():
		var slot := int(entry[0])
		if at >= float(entry[2]) - 0.2 and e.is_alive(slot) and p.distance_to(Vector2(e.px[slot], e.py[slot])) < PITCH_BREAK:
			total += PITCH_DANGER
	return total


## Gibt es Vertriebler mit Pitch oder Abo (für die Bots)?
func busy() -> bool:
	if game.replica:
		return not replica.is_empty()
	if not active.is_empty():
		return true
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("saas") and int(info["phase"]) == PITCH:
			return true
	return false


## Über allem (Bosses._draw): Vertragslinien der Pitches in einem Aufruf, das Abo-Symbol über jedem Vertriebler mit
## Abo (im Pitch blinkend, über dem Warndreieck von Hazards) und über jeder Figur je Abo ein kleines. Ohne Vertriebler
## (Ebene 1) gleich wieder raus, ohne etwas anzulegen.
func draw(canvas: CanvasItem) -> void:
	if not busy():
		return
	var e := game.enemies
	var t := game.time
	var view := game.view_rect().grow(40.0)
	_lines.clear()
	var signs: Array = []
	for entry in pitches():
		var slot := int(entry[0])
		var figure := _figure(int(entry[1]))
		if not e.is_alive(slot) or figure == null:
			continue
		var a := Vector2(e.px[slot], e.py[slot] - 8.0)
		var b := figure.position + Vector2(0.0, -6.0)
		var length := a.distance_to(b)
		var dir := (b - a) / maxf(length, 0.001)
		var k := fmod(t * 30.0, 6.0)
		while k < length:
			_lines.append_array([a + dir * k, a + dir * minf(length, k + 3.0)])
			k += 6.0
		if int(t * 8.0) % 2 == 0:
			signs.append(_head(slot) + Vector2(0.0, -PITCH_LIFT))
	var per_figure := {}
	for entry in _sold():
		var slot := int(entry[0])
		if e.is_alive(slot):
			signs.append(_head(slot))
		per_figure[int(entry[1])] = int(per_figure.get(int(entry[1]), 0)) + 1
	if not _lines.is_empty():
		canvas.draw_multiline(_lines, Color(1.0, 0.45, 0.75, 0.85), 1.0)
	for at in signs:
		if view.has_point(at):
			canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at - Vector2(8, 8), Vector2(16, 16)), Hazards.pic(Hazards.PIC_ABO))
	for index in per_figure:
		var figure := _figure(int(index))
		if figure == null or figure.downed:
			continue
		var n := mini(int(per_figure[index]), MAX_PER_FIGURE)
		for k in n:
			var at := figure.position + Vector2((k - (n - 1) * 0.5) * 9.0 - 5.0, -32.0)
			canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at, Vector2(10, 10)), Hazards.pic(Hazards.PIC_ABO),
				Color(1, 1, 1, 0.9))


## Über dem Kopf eines Vertrieblers.
func _head(slot: int) -> Vector2:
	var e := game.enemies
	return Vector2(e.px[slot], e.py[slot] - e.lift[slot] - 18.0 * e.sprites[slot].scale.y - 10.0)


## Verkaufte Abos: [Platz des Vertrieblers, Figur] (im Abbild vom Server).
func _sold() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica:
			var entry: Array = replica[slot]
			if int(entry[1]) & BIT_SOLD:
				out.append([slot, int(entry[0])])
		return out
	for entry in active:
		out.append([int(entry[0]), int(entry[2])])
	return out


## Je Vertriebler mit Pitch oder Abo: Platz, Figur, Bits (1 Pitch, 2 verkauft), Restzeit des Pitch.
func encode(b: StreamPeerBuffer) -> void:
	var entries := {}
	for entry in pitches():
		entries[int(entry[0])] = [int(entry[1]), BIT_PITCH, float(entry[2])]
	for entry in _sold():
		entries[int(entry[0])] = [int(entry[1]), BIT_SOLD, 0.0]
	b.put_u8(mini(entries.size(), 255))
	var written := 0
	for slot in entries:
		if written >= 255:
			break
		written += 1
		var entry: Array = entries[slot]
		b.put_u16(int(slot))
		b.put_u8(clampi(int(entry[0]), 0, NOBODY))
		b.put_u8(int(entry[1]))
		b.put_u8(clampi(roundi(float(entry[2]) * 100.0), 0, 255))


func decode(b: StreamPeerBuffer) -> void:
	replica.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		replica[slot] = [b.get_u8(), b.get_u8(), b.get_u8() / 100.0]


## Im Abbild: Pitches laufen weiter.
func replica_frame(dt: float) -> void:
	for slot in replica:
		var entry: Array = replica[slot]
		entry[2] = maxf(0.0, float(entry[2]) - dt)


func clear() -> void:
	active.clear()
	replica.clear()
