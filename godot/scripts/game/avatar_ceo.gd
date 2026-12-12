class_name AvatarCeo
extends RefCounted
## Der Avatar-CEO, Endboss des Metaverse um 17 Uhr (Kartenbaum, Ebene 3; docs/konzept-metaverse.md): ein riesiger
## schwebender Kopf ohne Beine, eine Anspielung, keine echte Person. Vier Phasen (BossPhases, Plan „avatar_ceo“), gehört zu
## Bosses (meta). Er schwebt (EnemyTypes.F_FLOAT) und fliegt durch Hindernisse.
##
## - Phase 1, Keynote: hält Abstand wie ein Vortragender und projiziert Folien als breite Laserbahnen quer übers Bild
##   (BossPhases „keynote“): BEAMS Bahnen, je BEAM_WARN angekündigt (gestrichelter Rand, Folien am Rand, füllt sich), dann
##   BEAM_TIME heiß (Game.Hurt.KEYNOTE, je Figur einmal). Dazu Avatare an seiner Seite („avatars“).
## - Phase 2, Avatare: Er teilt sich in CLONES + 1 gleiche Köpfe; nur der echte hat Beine (Zeile 0 seines Bildes, die Klone
##   Zeile 1). Klone haben wenig Leben und keinen eigenen Balken (der verriete den Echten); wer einen
##   erledigt, löst einen Konfettiknall aus, der CONFETTI_AVATARS Avatare herbeiruft. Alle SHUFFLE_EVERY Sekunden mischen
##   sich alle („clones“: sie tauschen die Plätze mit Rauch), fehlende Klone kommen nach.
## - Phase 3, Reality Shift: Die Karte kippt alle SHIFT_EVERY Sekunden zwischen virtuell und echt (layer 0 und 1). Wände
##   (Reihen aus „shiftwand“) der geltenden Ebene stehen im Weg (Obstacles.set_extra), die der anderen sind Drahtgitter.
##   SHIFT_WARN vorher: Countdown 3-2-1 um ihn, ein Scanbalken wischt von oben nach unten, kommende Wände stehen als
##   gestrichelter Umriss (Puls 2 Hz), gehende als Drahtgitter. Neue Wände stehen nie auf einer Figur (eine Reihe, die eine
##   Figur berühren würde, bleibt diesmal weg), zwischen den Reihen bleibt immer ein Ausgang von mindestens zwei Figurbreiten
##   (WALL_GAP). Gewöhnliche Gegner gehören nach ihrem Platz zu einer der Ebenen (Enemies.phased): die der anderen sind
##   Drahtgitter (Tönungsblock „wire“), harmlos und nicht zu treffen. Die Wände entstehen jedes Mal neu um die Figuren.
## - Phase 4, Pivot to AI: alle PIVOT_EVERY Sekunden kopiert er PIVOT_TIME lang die stärkste Waffe der nächsten Figur (die
##   mit dem meisten Schaden in dieser Runde) und schießt sie im Fächer zurück („Das ist jetzt unsere Kernkompetenz.“):
##   Geschosse mit dem Bild der Waffe (Game.Hurt.PIVOT), langsam genug zum Ausweichen. Dazu wieder die Keynote.
## - Zwischen den Phasen stürzt die Keynote ab: Er zeigt Absturzbilder (Karo, grobe Polygone; Zeile 2 seines Bildes) und
##   über dem Balken steht höchstens CRASH_NAN Sekunden „NaN“ statt der Phase; dazu zuckt er kurz mit rot-cyanem Versatz.
##
## Bots: blocks und danger zeigen Bahnen, kommende Wände (vor dem Kippen) und die Geschosse der Kopie; threats meldet Bahnen
## und Geschosse für die Rundenstatistik. Online gehen Bahnen, Ebene, Takt des Kippens, Wände, Kopie und Absturz mit dem
## Spielstand (encode/decode); die Klone sind eigene Sorte (AVATAR_CLONE), also schon im Spielstand der Gegner.

const KEYNOTE := 0
const AVATARS := 1
const SHIFT := 2
const PIVOT := 3
## Keynote: Bahnen je Angriff (Phase 4 eine mehr), Ankündigung, heiß, Breite, Länge, Schaden (mal Phase und
## Spawner.power_scale), so weit seitlich der nächsten Figur liegen die übrigen
const BEAMS := 2
const BEAM_WARN := 1.2
const BEAM_TIME := 0.35
const BEAM_WIDTH := 26.0
const BEAM_LENGTH := 900.0
const BEAM_DAMAGE := 18.0
const BEAM_SPREAD := 70.0
## Abstand des Vortragenden in Phase 1
const KEEP_NEAR := 140.0
const KEEP_FAR := 210.0
## Avatare an seiner Seite (Phase 1 und 3): so viele je Ruf
const AVATAR_CALL := 4
## Klone: so viele, Leben als Anteil seines vollen Lebens, Abstand beim Erscheinen, Konfetti ruft so viele Avatare
const CLONES := 5
const CLONE_SHARE := 0.012
const CLONE_RING := 110.0
const CONFETTI_AVATARS := 2
## Kreis der Köpfe um die Figur in Phase 2 (Radius, Drehung in Bogenmaß je Sekunde)
const CLONE_ORBIT := 95.0
const CLONE_TURN := 0.35
## Reality Shift: Takt, Ankündigung, Reihen je Ebene, Stücke je Reihe, Abstand zur Mitte, Ausgang zwischen Reihen (zwei
## Figurbreiten und Luft), Rand um Figuren, auf denen keine Wand entsteht
const SHIFT_EVERY := 8.0
const SHIFT_WARN := 1.5
const WALL_ROWS := 4
const WALL_PIECES := Vector2i(2, 4)
const WALL_SEGMENT := 32.0
const WALL_REACH := Vector2(70.0, 210.0)
const WALL_GAP := 34.0
const WALL_CLEAR := 10.0
## Pivot to AI: Takt der Kopie, wie lange, Fächer (Geschosse, Öffnung), Tempo, Schaden, Reichweite, Flugzeit
const PIVOT_TIME := 10.0
const COPY_EVERY := 0.9
const COPY_SHOTS := 5
const COPY_FAN := 0.9
const COPY_SPEED := 115.0
const COPY_DAMAGE := 10.0
const COPY_RADIUS := 7.0
const COPY_LIFE := 3.2
## Absturz zwischen den Phasen: so lange NaN, so lange zuckt er
const CRASH_NAN := 1.0
const TWITCH := 0.5
## Abschreibung: Anteil am vollen Leben, von dem sie ihren Anteil nimmt (Bosses.write_off_base), wie beim Krypto-Wal
const WRITE_OFF := 0.3
## Bots: Rand um Bahnen und Geschosse, Gefahr
const BOT_MARGIN := 6.0
const BEAM_DANGER := 9.0
const COPY_DANGER := 6.0
const WALL_DANGER := 5.0
## Farben
const BEAM_EDGE := Color(0.55, 0.95, 1.0, 0.9)
const BEAM_FILL := Color(0.45, 0.85, 1.0, 0.18)
const BEAM_HOT := Color(1.0, 1.0, 1.0, 0.85)
const SCAN := Color(0.55, 1.0, 0.95, 0.3)
const WIRE := Color(0.5, 1.0, 1.0, 0.7)

var bosses: Bosses
var game: Game
## Bahnen der Keynote: [x, y, dx, dy, Länge, Breite, Alter, Ankündigung, Schaden, getroffene Figuren (Bits), Nummer]
var beams: Array = []
## Reality Shift: geltende Ebene (−1: kein Shift), Zeit bis zum nächsten Kippen
var layer := -1
var shift_clock := 0.0
## Wände: [links, Unterkante, Stücke, Ebene, steht (1/0)]; die der kommenden Ebene entstehen bei der Ankündigung
var walls: Array = []
## Geschosse der Kopie: [x, y, vx, vy, Restzeit, Schaden, Nummer]
var copies: Array = []
## Pivot to AI: Restzeit der Kopie, Bild der kopierten Waffe (Schlüssel in icons.png), Takt
var copy_left := 0.0
var copy_icon := ""
var copy_clock := 0.0
## Absturz und Zucken nach einem Phasenwechsel (Restzeit)
var crash := 0.0
var twitch := 0.0
var serial := 0
## Einmal je Runde die Hinweise
var told_clones := false
var told_shift := false
## Diese Runde (Tests): Konfettiknalle, Kippen, Kopien
var confetti := 0
var flips := 0
var pivots := 0
## Wandbilder in der Welt (y-sortiert zwischen Figuren und Gegnern), wiederverwendet
var _sprites: Array[Sprite2D] = []
var _dashes := PackedVector2Array()
var _wires := PackedVector2Array()
## Im Abbild: Gab es zuletzt Wände (dann räumt decode sie auch weg)?
var _had_walls := false
## Im Abbild: Plätze des Avatar-CEO vom Server
var replica := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(_slot: int, info: Dictionary) -> void:
	if int(info["kind"]) == EnemyTypes.AVATAR_CEO:
		info["avatar_ceo"] = true
		info["seen"] = 0
		info["side"] = 1.0
		info["leg"] = 0.0
	else:
		info["clone"] = true


static func _phase(info: Dictionary) -> int:
	return int((info.get("plan", BossPhases.NONE) as Dictionary).get("phase", 0))


static func _power(info: Dictionary) -> float:
	var run: Dictionary = info.get("plan", BossPhases.NONE)
	if run.is_empty():
		return 1.0
	return float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])


## Platz des Avatar-CEO, −1 ohne.
func boss() -> int:
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("avatar_ceo") and game.enemies.is_alive(slot):
			return slot
	if game.replica:
		for slot in replica:
			if game.enemies.is_alive(slot):
				return slot
	return -1


func active() -> bool:
	return boss() >= 0 or not beams.is_empty() or not copies.is_empty() or layer >= 0


## Er schwebt: in Phase 1 auf Abstand, seitwärts; sonst heran.
func step_boss(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at).position
	var off := prey - at
	var d := off.length()
	var sp := e.speed[slot]
	if _phase(info) == AVATARS:
		bosses.walk(slot, _ring_spot(slot, prey), sp)
		return
	if _phase(info) != KEYNOTE:
		bosses.walk(slot, prey, sp)
		return
	if d > KEEP_FAR:
		bosses.walk(slot, prey, sp)
	elif d < KEEP_NEAR:
		bosses.walk(slot, at - off, sp * 0.8)
	else:
		info["leg"] = float(info["leg"]) - dt
		if float(info["leg"]) <= 0.0:
			info["leg"] = game.rng.randf_range(1.5, 3.0)
			info["side"] = -float(info["side"])
		var side := off.orthogonal().normalized() * float(info["side"]) if d > 0.5 else Vector2.RIGHT
		bosses.walk(slot, at + side * 40.0, sp * 0.6)


## Ein Klon: wie er im Kreis um die Figur, jeder Kopf an seinem eigenen Platz (sonst stapeln sich alle sechs).
func step_clone(slot: int, _info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot])).position
	bosses.walk(slot, _ring_spot(slot, prey), e.speed[slot])


## Platz eines Kopfes in Phase 2: auf einem Kreis von CLONE_ORBIT um die Figur, der langsam dreht; jeder Kopf hat seinen
## Sitz (er selbst 0, die Klone 1 bis CLONES), gleichmäßig verteilt. Aus der Nähe geht es direkt auf die Figur.
func _ring_spot(slot: int, prey: Vector2) -> Vector2:
	var e := game.enemies
	if Vector2(e.px[slot], e.py[slot]).distance_to(prey) < CLONE_ORBIT * 0.45:
		return prey
	var seat := int((bosses.state.get(slot, BossPhases.NONE) as Dictionary).get("ring", 0))
	return prey + Vector2.from_angle(TAU * seat / (CLONES + 1) + game.time * CLONE_TURN) * CLONE_ORBIT


# ---------------------------------------------------------------------------
# Angriffe (BossPhases über Bosses.attack_<id>)

## Keynote: Bahnen quer übers Bild, eine durch die Stelle, wo die nächste Figur gleich ist, die übrigen daneben.
func keynote(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var prey := game.nearest_player(at)
	var aim := prey.position + prey.velocity * BEAM_WARN * 0.5
	var count := BEAMS + (1 if _phase(info) == PIVOT else 0)
	# Waagerecht, senkrecht oder schräg, aber immer quer durchs Bild
	var angle := float(game.rng.randi_range(0, 3)) * PI * 0.25
	var dir := Vector2.from_angle(angle)
	var across := dir.orthogonal()
	var power := _power(info) * game.spawner.power_scale()
	for k in count:
		var middle := aim + across * BEAM_SPREAD * 2.0 * (k - (count - 1) * 0.5)
		var start := middle - dir * BEAM_LENGTH * 0.5
		serial += 1
		beams.append([start.x, start.y, dir.x, dir.y, BEAM_LENGTH, BEAM_WIDTH, 0.0, BEAM_WARN, BEAM_DAMAGE * power, 0, serial])
	Sfx.play("windup", 1.2)
	if game.rng.randf() < 0.4:
		bosses.say(slot, "avatar_keynote")


## Avatare an seiner Seite.
func call_avatars(slot: int) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	for k in AVATAR_CALL:
		var spot := at + Vector2.from_angle(TAU * k / AVATAR_CALL + game.rng.randf() * 0.4) * BossPhases.SUMMON_RING * 1.3
		e.spawn(EnemyTypes.AVATAR, spot.x, spot.y, game.spawner.hp_scale())
	game.effects.poof(at.x, at.y)
	Sfx.play("teleport", 1.2)


## Klone mischen: Alle Köpfe tauschen die Plätze (mit Rauch), fehlende Klone kommen nach.
func shuffle(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	_fill_clones(slot)
	var heads: Array = [slot]
	for other in bosses.state:
		if (bosses.state[other] as Dictionary).has("clone") and e.is_alive(other):
			heads.append(other)
	if heads.size() < 2:
		return
	var spots: Array = []
	for head in heads:
		spots.append(Vector2(e.px[head], e.py[head]))
	# Fisher-Yates mit dem gemeinsamen Zufall
	for k in range(spots.size() - 1, 0, -1):
		var j := game.rng.randi_range(0, k)
		var tmp: Vector2 = spots[k]
		spots[k] = spots[j]
		spots[j] = tmp
	for k in heads.size():
		var head: int = heads[k]
		var spot: Vector2 = spots[k]
		game.effects.poof(e.px[head], e.py[head])
		e.px[head] = spot.x
		e.py[head] = spot.y
	Sfx.play("teleport", 0.9)
	bosses.say(slot, "avatar_clones")


## Fehlende Klone um ihn herum.
func _fill_clones(slot: int) -> void:
	var e := game.enemies
	var alive := 0
	var taken := {}
	for other in bosses.state:
		if (bosses.state[other] as Dictionary).has("clone") and e.is_alive(other):
			alive += 1
			taken[int(bosses.state[other].get("ring", 0))] = true
	var at := Vector2(e.px[slot], e.py[slot])
	var turn := game.rng.randf() * TAU
	var seats: Array = []
	for seat in range(1, CLONES + 1):
		if not taken.has(seat):
			seats.append(seat)
	for k in CLONES - alive:
		var spot := at + Vector2.from_angle(turn + TAU * (k + 1) / (CLONES + 1)) * CLONE_RING
		var clone := e.spawn(EnemyTypes.AVATAR_CLONE, spot.x, spot.y, 1.0)
		if clone < 0:
			break
		# Als Endboss des Orts groß: die Klone genauso (großes Bild, gleicher Körper), sonst verriete die Größe den Echten
		if e.crowned[slot] == 1:
			e.crown(clone)
		if k < seats.size():
			bosses.state[clone]["ring"] = seats[k]
		e.hp_max[clone] = maxf(1.0, e.hp_max[slot] * CLONE_SHARE)
		e.hp[clone] = e.hp_max[clone]
		e.speed[clone] = e.speed[slot]
		e.power[clone] = e.power[slot] * 0.4
		game.effects.poof(spot.x, spot.y)


## Pivot to AI: die stärkste Waffe der nächsten Figur kopieren.
func pivot(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
	var best: Weapon = null
	for weapon in prey.inventory.weapons:
		if best == null or weapon.total_damage() > best.total_damage():
			best = weapon
	copy_icon = best.icon_name() if best != null and AtlasIndex.ICONS.has(best.icon_name()) else ""
	copy_left = PIVOT_TIME
	copy_clock = 0.3
	pivots += 1
	bosses.say(slot, "avatar_pivot")
	game.effects.text(e.px[slot] - 30.0, e.py[slot] - 64.0, Lang.t("Kopiert!"), Color("#ffd35a"))
	Sfx.play("levelup", 0.7)


func _fire_copy(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 10.0)
	var prey := game.nearest_player(at).position
	var dir := (prey - at).normalized() if prey.distance_to(at) > 1.0 else Vector2.DOWN
	var power := _power(info) * game.spawner.power_scale()
	for k in COPY_SHOTS:
		var v := dir.rotated(COPY_FAN * ((k / float(COPY_SHOTS - 1)) - 0.5)) * COPY_SPEED
		serial += 1
		copies.append([at.x, at.y, v.x, v.y, COPY_LIFE, COPY_DAMAGE * power, serial])
	Sfx.play("whip", 1.4)


# ---------------------------------------------------------------------------
# Je Schritt

func update(dt: float) -> void:
	var slot := boss()
	if slot >= 0 and not game.replica:
		var info: Dictionary = bosses.state[slot]
		var phase := _phase(info)
		if phase != int(info["seen"]):
			_enter(slot, info, int(info["seen"]), phase)
		if phase == SHIFT:
			_shift(slot, dt)
		if copy_left > 0.0:
			copy_left -= dt
			copy_clock -= dt
			if copy_clock <= 0.0 and copy_left > 0.0:
				copy_clock = COPY_EVERY
				_fire_copy(slot, info)
	elif slot < 0 and layer >= 0 and not game.replica:
		_end_shift()
	crash = maxf(0.0, crash - dt)
	twitch = maxf(0.0, twitch - dt)
	_crash_look(slot)
	_update_beams(dt)
	_update_copies(dt)


## Absturzbilder (Zeile 2) während des Phasenwechsels, sonst der Echte (Zeile 0); bei Grafikfehlern „aus“ nie.
func _crash_look(slot: int) -> void:
	if slot < 0:
		return
	var crashed := crash > 0.0 and (game.glitch == null or game.glitch.level() != GlitchRule.OFF)
	var wanted := 2 if crashed else 0
	var e := game.enemies
	if e.row[slot] != wanted:
		e.row[slot] = wanted
		e.shown[slot] = -1


## Neue Phase: Absturz zwischen den Phasen, dann die Regel der Phase.
func _enter(slot: int, info: Dictionary, from: int, phase: int) -> void:
	info["seen"] = phase
	crash = float(BossPhases.PLANS["avatar_ceo"]["shift"])
	twitch = TWITCH
	var e := game.enemies
	if from == AVATARS:
		# Die Klone gehen mit dem Ende der Phase
		for other in bosses.state.keys():
			if (bosses.state[other] as Dictionary).has("clone") and e.is_alive(other):
				game.effects.poof(e.px[other], e.py[other])
				e.remove(other)
	if from == SHIFT:
		_end_shift()
	match phase:
		AVATARS:
			_fill_clones(slot)
			if not told_clones:
				told_clones = true
				game.announce(Lang.t("Nur der echte Avatar-CEO hat Beine! Klone platzen mit Konfetti."))
		SHIFT:
			layer = 0
			flips = 0
			shift_clock = SHIFT_EVERY
			_build_walls(1 - layer)
			_build_walls(layer)
			_solidify()
			if not told_shift:
				told_shift = true
				game.announce(Lang.t("Reality Shift! Gegner der anderen Ebene sind harmlos."))
		PIVOT:
			bosses.say(slot, "avatar_pivot")


## Reality Shift: Takt des Kippens; SHIFT_WARN vorher entstehen die Wände der kommenden Ebene neu um die Figuren.
func _shift(_slot: int, dt: float) -> void:
	var before := shift_clock
	shift_clock -= dt
	if before > SHIFT_WARN and shift_clock <= SHIFT_WARN:
		_build_walls(1 - layer)
		Sfx.play("windup", 0.6)
	if shift_clock <= 0.0:
		layer = 1 - layer
		flips += 1
		shift_clock += SHIFT_EVERY
		_solidify()
		game.flash(Color(0.5, 1.0, 1.0, 0.18))
		Sfx.play("teleport", 0.7)


func _end_shift() -> void:
	layer = -1
	shift_clock = 0.0
	walls.clear()
	game.obstacles.set_extra(PackedFloat32Array())
	_show_walls()


## Reihen der Ebene which neu um die Mitte der Figuren: WALL_ROWS Reihen aus 2 bis 4 Stücken, zwischen ihnen mindestens
## WALL_GAP frei (Ausgang), keine auf einer Figur.
func _build_walls(which: int) -> void:
	walls = walls.filter(func(wall: Array) -> bool: return int(wall[3]) != which)
	var info: Array = AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])
	var foot := float(info[4])
	var center := game.focus
	var placed: Array[Rect2] = []
	for wall in walls:
		placed.append(_wall_rect(wall, foot))
	for k in WALL_ROWS:
		for attempt in 10:
			var pieces := game.rng.randi_range(WALL_PIECES.x, WALL_PIECES.y)
			var width := pieces * WALL_SEGMENT
			var spot := center + Vector2.from_angle(game.rng.randf() * TAU) * game.rng.randf_range(WALL_REACH.x, WALL_REACH.y)
			var left := floorf(spot.x - width * 0.5)
			var bottom := floorf(spot.y)
			var area := Rect2(left, bottom - foot, width, foot)
			if placed.any(func(other: Rect2) -> bool: return other.grow(WALL_GAP).intersects(area)):
				continue
			if game.obstacles.active() and _hits_obstacle(area):
				continue
			placed.append(area)
			walls.append([left, bottom, pieces, which, 0])
			break


func _hits_obstacle(area: Rect2) -> bool:
	for k in 5:
		var x := area.position.x + area.size.x * k / 4.0
		if game.obstacles.blocked(x, area.end.y - Obstacles.FEET, 8.0):
			return true
	return false


static func _wall_rect(wall: Array, foot: float) -> Rect2:
	return Rect2(float(wall[0]), float(wall[1]) - foot, int(wall[2]) * WALL_SEGMENT, foot)


## Wände der geltenden Ebene stehen (nicht auf einer Figur), die übrigen nicht; danach Rechtecke und Bilder.
func _solidify() -> void:
	var info: Array = AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])
	var foot := float(info[4])
	var rects := PackedFloat32Array()
	for wall in walls:
		wall[4] = 0
		if int(wall[3]) != layer:
			continue
		var area := _wall_rect(wall, foot).grow(Player.RADIUS + WALL_CLEAR)
		var free := true
		for figure in game.players:
			# Körpermitte gegen das Rechteck um die Grundfläche (Füße 12 Pixel tiefer)
			if area.has_point(figure.position + Vector2(0.0, Obstacles.FEET)):
				free = false
				break
		if not free:
			continue
		wall[4] = 1
		rects.append_array(Obstacles.rect_for(float(wall[0]), float(wall[1]), int(wall[2]) * WALL_SEGMENT, foot))
	game.obstacles.set_extra(rects)
	_show_walls()


## Bilder der stehenden Wände (Sprite2D in der y-sortierten Ebene der Hindernisse), nur mit Bildschirm.
func _show_walls() -> void:
	if not game.with_hud and not game.replica:
		return
	var info: Array = AtlasIndex.OBSTACLES.get("shiftwand", [])
	var needed := 0
	if not info.is_empty():
		for wall in walls:
			if int(wall[4]) == 1:
				needed += int(wall[2])
	while _sprites.size() < needed:
		var sprite := Sprite2D.new()
		sprite.texture = Art.OBSTACLES
		sprite.centered = false
		sprite.region_enabled = true
		game.obstacles.layer.add_child(sprite)
		_sprites.append(sprite)
	var k := 0
	if not info.is_empty():
		for wall in walls:
			if int(wall[4]) != 1:
				continue
			for piece in int(wall[2]):
				var sprite := _sprites[k]
				sprite.region_rect = Rect2(info[0], info[1], info[2], info[3])
				sprite.position = Vector2(float(wall[0]) + piece * WALL_SEGMENT, float(wall[1]) - 12.0)
				sprite.offset = Vector2(0.0, 12.0 - float(info[3]))
				sprite.visible = true
				k += 1
	for rest in range(k, _sprites.size()):
		_sprites[rest].visible = false


## Bahnen altern; heiß treffen sie jede Figur darin einmal.
func _update_beams(dt: float) -> void:
	var k := 0
	while k < beams.size():
		var beam: Array = beams[k]
		beam[6] = float(beam[6]) + dt
		var age := float(beam[6])
		var warn := float(beam[7])
		if age > warn + BEAM_TIME:
			beams.remove_at(k)
			continue
		if age >= warn and not game.replica:
			for figure in game.players:
				var bit := 1 << figure.index
				if figure.downed or int(beam[9]) & bit:
					continue
				if Hazards.in_lane(beam, figure.position.x, figure.position.y, Player.RADIUS * 0.5):
					beam[9] = int(beam[9]) | bit
					game.hurt_player(float(beam[8]), figure, Game.Hurt.KEYNOTE)
		k += 1


## Geschosse der Kopie fliegen geradeaus, Hindernisse halten sie nicht auf (er hat sie aus dem Metaverse).
func _update_copies(dt: float) -> void:
	var k := 0
	var reach := COPY_RADIUS + Player.RADIUS
	while k < copies.size():
		var shot: Array = copies[k]
		shot[0] = float(shot[0]) + float(shot[2]) * dt
		shot[1] = float(shot[1]) + float(shot[3]) * dt
		shot[4] = float(shot[4]) - dt
		if float(shot[4]) <= 0.0:
			copies.remove_at(k)
			continue
		var hit := false
		if not game.replica:
			for figure in game.players:
				if figure.downed:
					continue
				if figure.position.distance_squared_to(Vector2(shot[0], shot[1])) < reach * reach:
					game.hurt_player(float(shot[5]), figure, Game.Hurt.PIVOT)
					hit = true
					break
		if hit:
			game.effects.poof(float(shot[0]), float(shot[1]))
			copies.remove_at(k)
			continue
		k += 1


## Ein Klon fiel: Konfettiknall, der Avatare herbeiruft. Fällt er selbst, ist alles vorbei.
func on_down(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	if info.has("clone"):
		confetti += 1
		var at := Vector2(e.px[slot], e.py[slot])
		for k in 10:
			game.effects.spark(at.x + game.rng.randf_range(-18.0, 18.0), at.y + game.rng.randf_range(-24.0, 8.0))
		game.effects.text(at.x - 26.0, at.y - 40.0, Lang.t("Konfetti!"), Color("#ff7ad9"))
		for k in CONFETTI_AVATARS:
			var spot := at + Vector2.from_angle(TAU * k / CONFETTI_AVATARS) * 26.0
			e.spawn(EnemyTypes.AVATAR, spot.x, spot.y, game.spawner.hp_scale())
		Sfx.play("puff", 0.8)
		return
	if info.has("avatar_ceo"):
		beams.clear()
		copies.clear()
		copy_left = 0.0
		_end_shift()
		for other in bosses.state.keys():
			if (bosses.state[other] as Dictionary).has("clone") and e.is_alive(other):
				game.effects.poof(e.px[other], e.py[other])
				e.remove(other)
		bosses.say(slot, "avatar_down")


func damage_factor(_slot: int, _info: Dictionary) -> float:
	return 1.0


## Gerade abgestürzt (NaN im Hud)?
func crashing() -> bool:
	return crash > float(BossPhases.PLANS["avatar_ceo"]["shift"]) - CRASH_NAN


## Für den Autopiloten: Bahnen (auch angekündigt), kommende Wände kurz vor dem Kippen, Geschosse in der Nähe.
func blocks(p: Vector2) -> bool:
	var reach := Player.RADIUS + BOT_MARGIN
	for beam in beams:
		if Hazards.in_lane(beam, p.x, p.y, reach):
			return true
	for shot in copies:
		if p.distance_to(Vector2(shot[0], shot[1])) < COPY_RADIUS + reach + 20.0:
			return true
	if layer >= 0 and shift_clock <= SHIFT_WARN:
		var foot := float(AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])[4])
		for wall in walls:
			if int(wall[3]) != layer and _wall_rect(wall, foot).grow(reach).has_point(p + Vector2(0.0, Obstacles.FEET)):
				return true
	return false


## Für das Spielermodell: Gefahr an p in at Sekunden.
func danger(p: Vector2, at: float) -> float:
	var total := 0.0
	var reach := Player.RADIUS
	for beam in beams:
		var left := float(beam[7]) - float(beam[6])
		if at >= left - 0.3 and at <= left + BEAM_TIME and Hazards.in_lane(beam, p.x, p.y, reach):
			total += BEAM_DANGER
	for shot in copies:
		var future := Vector2(float(shot[0]) + float(shot[2]) * at, float(shot[1]) + float(shot[3]) * at)
		if at <= float(shot[4]) and p.distance_to(future) < COPY_RADIUS + reach + 4.0:
			total += COPY_DANGER
	if layer >= 0 and at >= shift_clock - 0.2 and shift_clock <= SHIFT_WARN:
		var foot := float(AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])[4])
		for wall in walls:
			if int(wall[3]) != layer and _wall_rect(wall, foot).grow(reach).has_point(p + Vector2(0.0, Obstacles.FEET)):
				total += WALL_DANGER
	return total


## Für die Rundenstatistik (ReactionLog, wie Whale.threats): Bahnen als Linie, Geschosse als Kreis um ihr Ziel.
func threats(out: Array) -> void:
	for beam in beams:
		var start := Vector2(beam[0], beam[1])
		var path := PackedVector2Array([start, start + Vector2(beam[2], beam[3]) * float(beam[4])])
		out.append([int(beam[10]), ReactionLog.K_KEYNOTE, float(beam[6]), float(beam[7]) - float(beam[6]), Game.Hurt.KEYNOTE,
			Whale.SHAPE_LINE, path, float(beam[5]) * 0.5])


# ---------------------------------------------------------------------------
# Bild

## Am Boden: Bahnen der Keynote (gestrichelt angekündigt, füllen sich, heiß weiß), kommende Wände gestrichelt (Puls 2 Hz),
## gehende als Drahtgitter.
func draw_ground(canvas: CanvasItem) -> void:
	var t := game.time
	_dashes.clear()
	for beam in beams:
		var start := Vector2(beam[0], beam[1])
		var dir := Vector2(beam[2], beam[3])
		var across := dir.orthogonal() * float(beam[5]) * 0.5
		var length := float(beam[4])
		var age := float(beam[6])
		var warn := float(beam[7])
		var corners := PackedVector2Array([start + across, start + dir * length + across, start + dir * length - across,
			start - across])
		if age < warn:
			var fill := BEAM_FILL
			fill.a *= 0.4 + 1.2 * (age / warn)
			canvas.draw_colored_polygon(corners, fill)
			# Gestrichelter Rand
			var step := 12.0
			var d := 0.0
			while d < length:
				for side in [across, -across]:
					_dashes.append(start + dir * d + side)
					_dashes.append(start + dir * minf(d + 7.0, length) + side)
				d += step
			# Folien am Rand, alle 120 Pixel
			var f := 60.0
			while f < length:
				var spot := start + dir * f
				canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(spot.x - 6.0, spot.y - 5.0, 12.0, 9.0),
					Hazards.pic(Hazards.PIC_SLIDE))
				f += 120.0
		else:
			canvas.draw_colored_polygon(corners, BEAM_HOT)
	if not _dashes.is_empty():
		canvas.draw_multiline(_dashes, BEAM_EDGE, 1.0)
	# Wände: kommende gestrichelt (Puls 2 Hz), gehende als Drahtgitter
	if layer < 0 or walls.is_empty():
		return
	var info: Array = AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])
	var height := float(info[3])
	var warning := shift_clock <= SHIFT_WARN
	_dashes.clear()
	_wires.clear()
	var beat := 0.55 + 0.45 * sin(t * TAU * 2.0)
	for wall in walls:
		var left := float(wall[0])
		var bottom := float(wall[1])
		var width := int(wall[2]) * WALL_SEGMENT
		var top := bottom - height
		if int(wall[3]) == layer and int(wall[4]) == 1:
			if warning:
				# Geht gleich: Drahtgitter über dem Bild
				for x in range(0, int(width) + 1, int(WALL_SEGMENT / 2.0)):
					_wires.append(Vector2(left + x, top))
					_wires.append(Vector2(left + x, bottom))
				_wires.append(Vector2(left, top))
				_wires.append(Vector2(left + width, top))
				_wires.append(Vector2(left, bottom))
				_wires.append(Vector2(left + width, bottom))
			continue
		if int(wall[3]) == layer:
			continue
		if not warning:
			continue
		var d := 0.0
		var outline := [Vector2(left, top), Vector2(left + width, top), Vector2(left + width, bottom), Vector2(left, bottom)]
		for side in 4:
			var a: Vector2 = outline[side]
			var b: Vector2 = outline[(side + 1) % 4]
			var length := a.distance_to(b)
			var dir := (b - a) / length
			d = 0.0
			while d < length:
				_dashes.append(a + dir * d)
				_dashes.append(a + dir * minf(d + 5.0, length))
				d += 9.0
	if not _dashes.is_empty():
		var edge := WIRE
		edge.a = 0.35 + 0.6 * beat
		canvas.draw_multiline(_dashes, edge, 1.0)
	if not _wires.is_empty():
		canvas.draw_multiline(_wires, WIRE, 1.0)


## Über der Welt: Geschosse der Kopie (Bild der Waffe), Countdown und Scanbalken vor dem Kippen, Beine über dem Echten,
## Zucken nach dem Absturz.
func draw(canvas: CanvasItem) -> void:
	var e := game.enemies
	for shot in copies:
		var at := Vector2(shot[0], shot[1])
		if copy_icon != "":
			canvas.draw_texture_rect_region(Art.ICONS, Rect2(at.x - 8.0, at.y - 8.0, 16.0, 16.0),
				Art.cell_rect(AtlasIndex.ICONS[copy_icon]), Color(1.0, 0.85, 1.0))
		else:
			canvas.draw_circle(at, COPY_RADIUS, Color(1.0, 0.85, 0.3))
	var slot := boss()
	if slot < 0:
		return
	var at := Vector2(e.px[slot], e.py[slot] - e.lift[slot])
	var scale := e.sprites[slot].scale.x if e.sprites[slot] != null else 2.4
	# Zucken mit rot-cyanem Versatz nach einem Phasenwechsel (zwei getönte Kopien, 2 Wechsel je Sekunde)
	if twitch > 0.0 and game.glitch != null and game.glitch.level() == GlitchRule.FULL:
		var sprite := e.sprites[slot]
		if sprite != null and sprite.texture != null:
			var frame_w := float(sprite.texture.get_width()) / sprite.hframes
			var frame_h := float(sprite.texture.get_height()) / sprite.vframes
			var source := Rect2((sprite.frame % sprite.hframes) * frame_w, (sprite.frame / sprite.hframes) * frame_h, frame_w, frame_h)
			var size := Vector2(frame_w, frame_h) * scale
			var top := sprite.position + sprite.offset * scale - size * 0.5
			var jump := 2.0 if int(twitch * 4.0) % 2 == 0 else 3.0
			canvas.draw_texture_rect_region(sprite.texture, Rect2(top + Vector2(-jump, 0), size), source, Color(1.0, 0.2, 0.2, 0.45))
			canvas.draw_texture_rect_region(sprite.texture, Rect2(top + Vector2(jump, 0), size), source, Color(0.2, 1.0, 1.0, 0.45))
	# Countdown 3-2-1 und Scanbalken vor dem Kippen
	if layer >= 0 and shift_clock <= SHIFT_WARN:
		var count := clampi(ceili(shift_clock / (SHIFT_WARN / 3.0)), 1, 3)
		var font := Art.bold()
		var size_px := Art.text_size() * 2
		var label := str(count)
		# Über dem Kopf; im großen Bild (Endboss des Orts) ist der Kopf höher
		var spot := at + Vector2(-6.0, -(e.head(slot) if e.crowned[slot] == 1 else 22.0 * scale) - 8.0)
		canvas.draw_string(font, spot + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(0.02, 0.05, 0.08, 0.9))
		canvas.draw_string(font, spot, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(0.6, 1.0, 1.0))
		var view := game.view_rect()
		var u := 1.0 - clampf(shift_clock / SHIFT_WARN, 0.0, 1.0)
		var y := view.position.y + view.size.y * u
		canvas.draw_rect(Rect2(view.position.x, y - 12.0, view.size.x, 12.0), SCAN)
		canvas.draw_rect(Rect2(view.position.x, y, view.size.x, 2.0), Color(0.75, 1.0, 1.0, 0.85))


## Spielstand (KoopSnapshot über Bosses.encode_extra): Plätze, Bahnen, Ebene, Takt, Wände, Kopie, Absturz.
func encode(b: StreamPeerBuffer, center: Vector2) -> void:
	var list: Array = []
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("avatar_ceo") and game.enemies.is_alive(slot):
			list.append(slot)
	b.put_u8(mini(list.size(), 255))
	for k in mini(list.size(), 255):
		b.put_u16(int(list[k]))
	b.put_u8(mini(beams.size(), 255))
	for k in mini(beams.size(), 255):
		var beam: Array = beams[k]
		b.put_16(clampi(roundi(float(beam[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(beam[1]) - center.y), -32768, 32767))
		b.put_u8(roundi(fposmod(Vector2(beam[2], beam[3]).angle(), TAU) / TAU * 255.0))
		b.put_u8(clampi(roundi(float(beam[6]) * 100.0), 0, 255))
	b.put_8(layer)
	b.put_u8(clampi(roundi(shift_clock * 10.0), 0, 255))
	b.put_u8(mini(walls.size(), 255))
	for k in mini(walls.size(), 255):
		var wall: Array = walls[k]
		b.put_16(clampi(roundi(float(wall[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(wall[1]) - center.y), -32768, 32767))
		b.put_u8(int(wall[2]) | (int(wall[3]) << 4) | (int(wall[4]) << 5))
	b.put_u8(mini(copies.size(), 255))
	for k in mini(copies.size(), 255):
		var shot: Array = copies[k]
		b.put_16(clampi(roundi(float(shot[0]) - center.x), -32768, 32767))
		b.put_16(clampi(roundi(float(shot[1]) - center.y), -32768, 32767))
		b.put_16(clampi(roundi(float(shot[2])), -32768, 32767))
		b.put_16(clampi(roundi(float(shot[3])), -32768, 32767))
		b.put_u8(clampi(roundi(float(shot[4]) * 50.0), 0, 255))
	b.put_utf8_string(copy_icon)
	b.put_u8(clampi(roundi(crash * 50.0), 0, 255))
	b.put_u8(clampi(roundi(twitch * 50.0), 0, 255))


func decode(b: StreamPeerBuffer, center: Vector2) -> void:
	replica.clear()
	for k in b.get_u8():
		replica[b.get_u16()] = true
	beams.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var dir := Vector2.from_angle(b.get_u8() / 255.0 * TAU)
		var age := b.get_u8() / 100.0
		beams.append([x, y, dir.x, dir.y, BEAM_LENGTH, BEAM_WIDTH, age, BEAM_WARN, 0.0, 0, 0])
	layer = b.get_8()
	shift_clock = b.get_u8() / 10.0
	walls.clear()
	for k in b.get_u8():
		var left := center.x + b.get_16()
		var bottom := center.y + b.get_16()
		var bits := b.get_u8()
		walls.append([left, bottom, bits & 15, (bits >> 4) & 1, (bits >> 5) & 1])
	copies.clear()
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var vx := float(b.get_16())
		var vy := float(b.get_16())
		copies.append([x, y, vx, vy, b.get_u8() / 50.0, 0.0, 0])
	copy_icon = b.get_utf8_string()
	# Wie beim Server (pivot): nur ein bekanntes Bildzeichen, sonst Kreis; ein beschädigter Name darf draw nicht abbrechen
	# (Befund von Codex)
	if not AtlasIndex.ICONS.has(copy_icon):
		copy_icon = ""
	crash = b.get_u8() / 50.0
	twitch = b.get_u8() / 50.0
	# Stehende Wände auch im Abbild im Weg (die eigene Figur läuft sofort) und als Bild; nur wenn es Wände gibt oder eben
	# gab, sonst gehören die übrigen Hindernisse der Runde (etwa Rigs der Miner) anderen
	if walls.is_empty() and not _had_walls:
		return
	_had_walls = not walls.is_empty()
	_apply_walls()


## Rechtecke und Bilder der stehenden Wände (set_extra baut nur bei Änderung neu).
func _apply_walls() -> void:
	var rects := PackedFloat32Array()
	var foot := float(AtlasIndex.OBSTACLES.get("shiftwand", [0, 0, 32, 40, 10, 1])[4])
	for wall in walls:
		if int(wall[4]) == 1:
			rects.append_array(Obstacles.rect_for(float(wall[0]), float(wall[1]), int(wall[2]) * WALL_SEGMENT, foot))
	game.obstacles.set_extra(rects)
	_show_walls()


## Keine Ränder (WrapRule.apply über Bosses.wrap): Geschosse der Kopie, Bahnen und Wände in ihr Abbild nächst center;
## verschobene Wände bekommen neue Rechtecke und Bilder.
func wrap(center: Vector2) -> void:
	for shot in copies:
		var at := WrapRule.near(Vector2(shot[0], shot[1]), center)
		shot[0] = at.x
		shot[1] = at.y
	for beam in beams:
		var start := Vector2(beam[0], beam[1])
		var middle := start + Vector2(beam[2], beam[3]) * float(beam[4]) * 0.5
		var moved := WrapRule.near(middle, center) - middle
		beam[0] = start.x + moved.x
		beam[1] = start.y + moved.y
	var shifted := false
	for wall in walls:
		var at := Vector2(wall[0], wall[1])
		var near := WrapRule.near(at, center)
		if near != at:
			wall[0] = near.x
			wall[1] = near.y
			shifted = true
	if shifted and not game.replica:
		_apply_walls()


func replica_frame(dt: float) -> void:
	for beam in beams:
		beam[6] = float(beam[6]) + dt
	for shot in copies:
		shot[0] = float(shot[0]) + float(shot[2]) * dt
		shot[1] = float(shot[1]) + float(shot[3]) * dt
		shot[4] = maxf(0.0, float(shot[4]) - dt)
	shift_clock = maxf(0.0, shift_clock - dt)
	crash = maxf(0.0, crash - dt)
	twitch = maxf(0.0, twitch - dt)
	_crash_look(boss())


func clear() -> void:
	beams.clear()
	copies.clear()
	copy_left = 0.0
	crash = 0.0
	twitch = 0.0
	replica.clear()
	if layer >= 0 or not walls.is_empty():
		_end_shift()
