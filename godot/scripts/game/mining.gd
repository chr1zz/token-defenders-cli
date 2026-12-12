class_name Mining
extends RefCounted
## Miner, ihre Rigs und die NFTs der NFT-Bros in der Mining-Halle (Kartenbaum, Ebene 2; docs/konzept-mining-halle.md).
## Gelenkt über Bosses.state wie die Gegner des Cloud-Campus, kein Tactics-Stil; gehört zu Bosses (mine).
##
## Der Miner (Ereignis „miner“ in Maps, ab 10 Uhr) sucht sich eine freie Stelle SPOT_NEAR bis SPOT_FAR von der nächsten
## Figur im Bild (nicht in Hindernissen, RIG_SPACING von anderen Rigs), läuft hin und baut dort BUILD_TIME Sekunden ein
## Rig: Über ihm ein Fortschrittsring mit Schraubenschlüssel, am Boden das halb durchsichtige Rig, dazu das Werkzeug.
## Wer ihn vorher erledigt, verhindert es (stopped) und bekommt BONUS Token-Erfahrung extra. Steht das Rig, ist es ein
## Hindernis (Obstacles.set_extra) und eine Wärmequelle (rig_gap, HeatRule), lässt sich zerschlagen wie ein Snackautomat
## und bringt dann RIG_TOKENS Tokens („verkauft“, Kasse). Mehr als MAX_RIGS gebaute Rigs im Umkreis RIG_NEAR gibt es
## nicht: Dann und nach dem Bau läuft der Miner einfach mit der Horde. Rigs weit weg nimmt Enemies wie alle
## Kisten vom Feld (PROP_FAR).
##
## Der NFT-Bro (mischt sich ab 12:30 unter den Nachschub, Maps „mix“) lässt statt eines Tokens ein glänzendes NFT mit
## doppeltem Wert fallen (drop_nft). Die Hälfte (RUG_SHARE) ist ein Rug Pull: Es zittert von Anfang an, wird nicht
## angezogen und platzt nach Pickups.RUG_TIME mit eigenem Ton; wer es berührt, bringt es nur früher zum Platzen.
## Die Bots meiden zitternde NFTs.
##
## Online gehen die Bauten (Platz des Miners, Fortschritt, Stelle) mit dem Spielstand (encode/decode); die Rigs selbst
## kommen als Gegner, ihre Hindernisse baut das Abbild daraus nach (replica_frame).

const BUILD_TIME := 8.0
## Wo ein Miner baut: Abstand zur nächsten Figur, Versuche je Suche, so nah gilt er als angekommen, so oft sucht er neu,
## wenn er nicht ankommt
const SPOT_NEAR := 90.0
const SPOT_FAR := 170.0
const SPOT_TRIES := 10
const ARRIVE := 6.0
const RETARGET := 4.0
## Abstand eines neuen Rigs zu anderen Rigs und Freiraum um die Stelle (Hindernisse)
const RIG_SPACING := 48.0
const SPOT_FREE := 18.0
## Höchstens so viele gebaute Rigs im Umkreis um die Mitte der Figuren
const MAX_RIGS := 6
const RIG_NEAR := 700.0
## Belohnung: verhinderter Bau (Token-Erfahrung), zerschlagenes Rig (so viele Tokens, Wert je Token)
const BONUS := 6.0
const RIG_TOKENS := 5
const RIG_VALUE := 4.0
## Grundfläche eines gebauten Rigs (rig.png, 24 × 32, Füße 9 Pixel unter der Lage): Breite, Tiefe, Unterkante
const RIG_WIDTH := 20.0
const RIG_FOOT := 8.0
const RIG_BOTTOM := 9.0
## Rug Pull: Anteil der NFTs, die platzen
const RUG_SHARE := 0.5
## Werkzeugton alle so viele Sekunden, solange einer im Bild baut
const BUILD_SOUND := 1.2
## Phasen
const SEEK := 0
const BUILD := 1
const DONE := 2

var bosses: Bosses
var game: Game
## Gebaute Rigs: [Platz, Nummer (Enemies.serial), x, y]
var rigs: Array = []
## Diese Runde: gebaute und verhinderte Rigs (für spätere Erfolge und Tests)
var built := 0
var stopped := 0
## Im Abbild vom Server: Platz des Miners → [Fortschritt 0 bis 1, Stelle]
var replica := {}
var _sound := 0.0
var _rects := PackedFloat32Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(_slot: int, info: Dictionary) -> void:
	info["miner"] = true
	info["phase"] = SEEK
	info["spot"] = Vector2.INF
	info["left"] = BUILD_TIME
	info["retarget"] = 0.0


func step_miner(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	match int(info["phase"]):
		SEEK:
			if rigs_near() >= MAX_RIGS:
				info["phase"] = DONE
				return
			info["retarget"] = float(info["retarget"]) - dt
			var spot: Vector2 = info["spot"]
			if spot == Vector2.INF or float(info["retarget"]) <= 0.0:
				spot = _find_spot(at, slot)
				info["spot"] = spot
				info["retarget"] = RETARGET if spot != Vector2.INF else 1.0
			if spot == Vector2.INF:
				bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])
				return
			if at.distance_to(spot) <= ARRIVE:
				info["phase"] = BUILD
				info["left"] = BUILD_TIME
				bosses.walk(slot, at, 0.0)
				bosses.say(slot, "miner_build")
				return
			bosses.walk(slot, spot, e.speed[slot])
		BUILD:
			bosses.walk(slot, at, 0.0)
			info["left"] = float(info["left"]) - dt
			if float(info["left"]) > 0.0:
				return
			info["phase"] = DONE
			# Noch einmal prüfen: Zwischen Wahl und Fertigstellung kann neben der Stelle etwas entstanden sein (Befund von
			# Codex)
			if rigs_near() < MAX_RIGS and not _rig_too_close(info["spot"], slot):
				_raise(info["spot"])
				bosses.say(slot, "miner_done")
		DONE:
			bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


## Eine freie Stelle für ein Rig: zufällig um die nächste Figur, im sicher sichtbaren Bild, nicht in Hindernissen und
## nicht zu nah an anderen Rigs und an den Stellen anderer Miner (own: der suchende Miner, seine zählt nicht).
## Vector2.INF, wenn keine passt.
func _find_spot(at: Vector2, own: int = -1) -> Vector2:
	var prey := game.nearest_player(at).position
	var seen := game.seen_rect().grow(-20.0)
	var rng := game.rng
	for attempt in SPOT_TRIES:
		var spot := prey + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(SPOT_NEAR, SPOT_FAR)
		spot = spot.round()
		if not seen.has_point(spot) or game.obstacles.blocked(spot.x, spot.y, SPOT_FREE) \
				or game.obstacles.blocked(spot.x, spot.y + RIG_BOTTOM, SPOT_FREE):
			continue
		if _rig_too_close(spot, own):
			continue
		return spot
	return Vector2.INF


## Zu nah an einem Rig oder an der Stelle eines anderen lebenden Miners (own: der Platz des fragenden, seine eigene Stelle
## zählt nicht)? Die Stelle ist belegt, sobald ein Miner sie gewählt hat, nicht erst beim Bauen: Zwei Miner, die zugleich
## auftreten, würfeln ihre Stelle um dieselbe Figur und kamen sich sonst zu nahe (Befund von Codex).
func _rig_too_close(spot: Vector2, own: int = -1) -> bool:
	for rig in rigs:
		if spot.distance_to(Vector2(rig[2], rig[3])) < RIG_SPACING:
			return true
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if slot != own and info.has("miner") and int(info["phase"]) != DONE and game.enemies.is_alive(slot) \
				and info["spot"] != Vector2.INF and spot.distance_to(info["spot"]) < RIG_SPACING:
			return true
	return false


## Das Rig steht: als Gegner (zum Zerschlagen) und als Hindernis.
func _raise(spot: Vector2) -> void:
	var slot := game.enemies.spawn(EnemyTypes.RIG, spot.x, spot.y, game.spawner.hp_scale())
	if slot < 0:
		return
	rigs.append([slot, game.enemies.serial[slot], spot.x, spot.y])
	built += 1
	# Für den Erfolg „Baustopp“ (Achievements, Prüfung „no_rig_win“): nur, wenn es eins gab, wie „orphans“
	game.counters["rigs"] = int(game.counters.get("rigs", 0)) + 1
	if game.view_rect().grow(40.0).has_point(spot):
		Sfx.play("build", 0.8)
	_push_rects()


## Gebaute Rigs im Umkreis RIG_NEAR um die Mitte der Figuren.
func rigs_near() -> int:
	var count := 0
	for rig in rigs:
		if game.focus.distance_to(Vector2(rig[2], rig[3])) <= RIG_NEAR:
			count += 1
	return count


## Wie viele Rigs stehen (für den Spawner: Sie zählen nicht als Snackautomaten).
func rig_count() -> int:
	return rigs.size()


## Abstand eines Punkts (etwa der Füße) zur Grundfläche des nächsten gebauten Rigs, INF ohne.
func rig_gap(x: float, y: float) -> float:
	var best := INF
	for rig in rigs:
		var rx := float(rig[2])
		var ry := float(rig[3])
		var ox := x - clampf(x, rx - RIG_WIDTH * 0.5, rx + RIG_WIDTH * 0.5)
		var oy := y - clampf(y, ry + RIG_BOTTOM - RIG_FOOT, ry + RIG_BOTTOM)
		best = minf(best, ox * ox + oy * oy)
	return sqrt(best) if best < INF else INF


## Je Schritt (Bosses.update): Rigs, die zerschlagen oder vom Feld genommen sind, sind auch als Hindernis weg; der
## Werkzeugton, solange einer im Bild baut.
func update(dt: float) -> void:
	if not rigs.is_empty():
		var e := game.enemies
		var before := rigs.size()
		rigs = rigs.filter(func(rig: Array) -> bool: return e.is_alive(int(rig[0])) and e.serial[int(rig[0])] == int(rig[1]))
		if rigs.size() != before:
			_push_rects()
	_sound -= dt
	if _sound <= 0.0:
		_sound = BUILD_SOUND
		var view := game.view_rect()
		for entry in builds():
			if view.has_point(entry[2]):
				Sfx.play("build")
				break


func _push_rects() -> void:
	_rects.clear()
	for rig in rigs:
		_rects.append_array(Obstacles.rect_for(float(rig[2]) - RIG_WIDTH * 0.5, float(rig[3]) + RIG_BOTTOM, RIG_WIDTH, RIG_FOOT))
	game.obstacles.set_extra(_rects)


## Ein Miner fiel (Bosses.on_down): Stand sein Rig noch nicht, ist es verhindert, mit etwas Token-Erfahrung extra.
func on_down(slot: int, info: Dictionary) -> void:
	if int(info.get("phase", DONE)) == DONE:
		return
	stopped += 1
	var e := game.enemies
	game.pickups.spawn_token(e.px[slot] + 6.0, e.py[slot], BONUS)
	game.effects.text(e.px[slot] - 30.0, e.py[slot] - 30.0, Lang.t("Rig verhindert!"), Color("#f7d04a"))


## Ein Rig wurde zerschlagen (Game.on_kill): Der Rechner wird verkauft, Tokens fallen.
func on_rig_down(slot: int) -> void:
	var e := game.enemies
	var x := e.px[slot]
	var y := e.py[slot]
	for k in RIG_TOKENS:
		game.pickups.spawn_token(x + game.rng.randf_range(-16.0, 16.0), y + game.rng.randf_range(-12.0, 12.0), RIG_VALUE)
	game.effects.text(x - 26.0, y - 30.0, Lang.t("Rig verkauft!"), Color("#ffd35a"))
	Sfx.play("kasse")


## Ein NFT-Bro fiel: statt eines Tokens ein NFT mit doppeltem Wert, die Hälfte davon ein Rug Pull.
func drop_nft(x: float, y: float, value: float) -> void:
	var rug := game.rng.randf() < RUG_SHARE
	game.pickups.spawn(Pickups.RUG if rug else Pickups.NFT, x, y, value)
	if not rug and game.recording():
		game.pickups.dropped += value


## Laufende Bauten: [Platz des Miners, Fortschritt 0 bis 1, Stelle] (am Gerät aus dem Zustand, im Abbild vom Server).
func builds() -> Array:
	var out: Array = []
	if game.replica:
		for slot in replica:
			out.append([slot, float(replica[slot][0]), replica[slot][1]])
		return out
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("miner") and int(info["phase"]) == BUILD:
			out.append([slot, 1.0 - float(info["left"]) / BUILD_TIME, info["spot"]])
	return out


## Für die Bots: Richtung zum nächsten Miner, der im Bild ein Rig baut, wenn er weiter als near weg ist; sonst null.
func hunt(p: Vector2, near: float) -> Vector2:
	var view := game.view_rect()
	var best := Vector2.ZERO
	var best_d := INF
	for entry in builds():
		var spot: Vector2 = entry[2]
		if not view.has_point(spot):
			continue
		var d := spot.distance_to(p)
		if d < best_d:
			best_d = d
			best = spot - p
	if best_d == INF or best_d <= near:
		return Vector2.ZERO
	return best / best_d


## Baut gerade einer (für die Bots)?
func busy() -> bool:
	return not builds().is_empty()


## Über allem (Bosses._draw): je Bau das halb durchsichtige Rig am Boden (deckt mit dem Fortschritt auf), darüber der
## Ring mit dem Schraubenschlüssel über dem Kopf des Miners. Ohne Bauten gleich wieder raus.
func draw(canvas: CanvasItem) -> void:
	var list := builds()
	if list.is_empty():
		return
	var e := game.enemies
	var view := game.view_rect().grow(40.0)
	for entry in list:
		var slot := int(entry[0])
		var share := clampf(float(entry[1]), 0.0, 1.0)
		var spot: Vector2 = entry[2]
		if not view.has_point(spot):
			continue
		canvas.draw_texture_rect_region(Art.RIG, Rect2(spot + Vector2(-12.0, -22.0), Vector2(24, 32)), Rect2(0, 0, 24, 32),
			Color(1, 1, 1, 0.2 + 0.4 * share))
		if slot < 0 or slot >= Enemies.CAP or not e.is_alive(slot):
			continue
		var head := Vector2(e.px[slot], e.py[slot] - 30.0)
		canvas.draw_arc(head, 9.0, 0.0, TAU, 24, Color(0.05, 0.04, 0.08, 0.75), 3.0)
		canvas.draw_arc(head, 9.0, -PI * 0.5, -PI * 0.5 + TAU * share, 24, Color("#f7d04a"), 2.0)
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(head - Vector2(6, 6), Vector2(12, 12)), Hazards.pic(Hazards.PIC_BUILD))


## Je Bau: Platz des Miners, Fortschritt (Byte), Stelle relativ zur Mitte.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list := builds()
	var count := mini(list.size(), 255)
	b.put_u8(count)
	for k in count:
		var entry: Array = list[k]
		var spot: Vector2 = entry[2]
		b.put_u16(int(entry[0]))
		b.put_u8(clampi(roundi(float(entry[1]) * 255.0), 0, 255))
		b.put_16(clampi(roundi(spot.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(spot.y - center.y), -32768, 32767))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		var slot := b.get_u16()
		var share := b.get_u8() / 255.0
		var spot := Vector2(center.x + b.get_16(), center.y + b.get_16())
		replica[slot] = [share, spot]


## Im Abbild: Die Rigs kommen als Gegner vom Server, ihre Hindernisse hier nachbauen (für die Vorausrechnung der eigenen
## Figur).
func replica_frame(_dt: float) -> void:
	var e := game.enemies
	var found: Array = []
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.kind[i] == EnemyTypes.RIG:
			found.append([i, e.serial[i], e.px[i], e.py[i]])
	if found.size() != rigs.size() or found.any(func(rig: Array) -> bool:
			return not rigs.any(func(other: Array) -> bool: return Vector2(other[2], other[3]).distance_to(Vector2(rig[2], rig[3])) < 1.0)):
		rigs = found
		_push_rects()


## Feierabend und Feierabendrunde (Bosses.clear): Die Bauten sind vorbei (die Miner gehen mit der Horde), die Rigs
## bleiben stehen wie die Snackautomaten, auch für die Überstunden.
func clear() -> void:
	replica.clear()
