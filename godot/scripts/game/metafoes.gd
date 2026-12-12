class_name MetaFoes
extends RefCounted
## Die eigenen Gegner des Metaverse (Kartenbaum, Ebene 3; docs/konzept-metaverse.md); gehört zu Bosses (verse). Auf allen
## anderen Karten bleibt alles leer.
##
## Avatar (Nachschub ab 9:25 über Maps „mix“, Gruppen über das Ereignis „avatar“): ein schwebender Kopf ohne Beine, läuft
## geradewegs heran und fliegt durch Hindernisse (EnemyTypes.F_FLOAT, Enemies._avoid_obstacles lässt ihn aus). Kein eigenes
## Verhalten, braucht hier nichts.
##
## Influencer (Ereignis „influencer“ ab 10:50, höchstens INFLUENCER_MAX zugleich): hält Abstand zur nächsten Figur wie der
## Steuerberater und macht alle HYPE_EVERY Sekunden die gewöhnlichen Gegner im Umkreis HYPE_RANGE für HYPE_TIME schneller
## (Hype: Enemies.hyped, Tempo mal HYPE). Gehypte tragen eine rot-cyane Doppelkontur (Tönungsblock „rgb“, Enemies.TINT_RGB)
## und Tempostriche gegen die Laufrichtung (draw, ein Zeichenaufruf), damit es nicht nur an der Farbe hängt. Um den
## Influencer zeigt ein Ring, wie weit sein Hype reicht. Fällt er, ist der Hype nach HYPE_TIME vorbei: zuerst erledigen.
##
## Online geht der Hype je Gegner als Bit im Spielstand mit (KoopSnapshot), der Ring folgt aus der Sorte.

## Influencer: Abstand, seitwärts, höchstens so viele
const KEEP_NEAR := 120.0
const KEEP_FAR := 185.0
const SIDE_LEG := Vector2(1.2, 2.4)
const INFLUENCER_MAX := 3
## Hype: Takt, Reichweite, Dauer je Takt, Tempo
const HYPE_EVERY := 0.5
const HYPE_RANGE := 110.0
const HYPE_TIME := 1.2
const HYPE := 1.35
## Wer nie gehypt wird
const HYPE_SKIP := EnemyTypes.F_PROP | EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_STEERED | EnemyTypes.F_GADGET \
	| EnemyTypes.F_HOLLOW
## Ring um den Influencer (Farbe, Puls in Hz, höchstens 2) und Tempostriche
const RING := Color(1.0, 0.35, 0.75, 0.55)
const RING_PULSE := 1.0
const STREAK := Color(1.0, 1.0, 1.0, 0.55)

var bosses: Bosses
var game: Game
## Diese Runde: wie oft ein Gegner gehypt wurde (Tests)
var hyped_total := 0
var _streaks := PackedVector2Array()


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


func register(_slot: int, info: Dictionary) -> void:
	info["influencer"] = true
	info["leg"] = 0.0
	info["side"] = 1.0 if game.rng.randf() < 0.5 else -1.0
	info["hype"] = HYPE_EVERY


## Influencer: Abstand halten, dazwischen seitwärts; im Bild Hype verteilen.
func step_influencer(slot: int, info: Dictionary, dt: float) -> void:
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
	info["hype"] = float(info["hype"]) - dt
	if float(info["hype"]) <= 0.0:
		info["hype"] = HYPE_EVERY
		# Nur im Bild (man soll den Ring sehen)
		if game.seen_rect().has_point(at):
			_hype(at)


func _hype(at: Vector2) -> void:
	var e := game.enemies
	var until := game.time + HYPE_TIME
	for i in e.query_circle(at.x, at.y, HYPE_RANGE, false):
		if e.flags[i] & HYPE_SKIP:
			continue
		if e.hyped[i] <= game.time:
			hyped_total += 1
		e.hyped[i] = until


## Wie viele Influencer gerade leben (Spawner, Obergrenze).
func influencers() -> int:
	var count := 0
	for slot in bosses.state:
		if bosses.state[slot].has("influencer") and game.enemies.is_alive(slot):
			count += 1
	return count


## Über der Welt: Ring um jeden Influencer, Tempostriche hinter Gehypten (alles zusammen wenige Zeichenaufrufe).
func draw(canvas: CanvasItem) -> void:
	var e := game.enemies
	var now := game.time
	var view := game.view_rect().grow(24.0)
	var beat := 0.5 + 0.5 * sin(now * TAU * RING_PULSE)
	for slot in bosses.state:
		if not bosses.state[slot].has("influencer") or not e.is_alive(slot):
			continue
		var at := Vector2(e.px[slot], e.py[slot])
		if view.has_point(at):
			var ring := RING
			ring.a *= 0.6 + 0.4 * beat
			canvas.draw_arc(at, HYPE_RANGE, 0.0, TAU, 48, ring, 1.0)
	_streaks.clear()
	for i in e.high:
		if e.state[i] != Enemies.ALIVE or e.hyped[i] <= now:
			continue
		var x := e.px[i]
		var y := e.py[i]
		if not view.has_point(Vector2(x, y)):
			continue
		var mx := e.mx[i]
		var my := e.my[i]
		var length := sqrt(mx * mx + my * my)
		if length < 1.0:
			continue
		var bx := -mx / length
		var by := -my / length
		var r := e.radius[i]
		for k in 2:
			var side := (k * 2.0 - 1.0) * 3.0
			var sx := x + bx * (r + 2.0) - by * side
			var sy := y + by * (r + 2.0) + bx * side - 4.0
			_streaks.append(Vector2(sx, sy))
			_streaks.append(Vector2(sx + bx * 6.0, sy + by * 6.0))
	if not _streaks.is_empty():
		canvas.draw_multiline(_streaks, STREAK, 1.0)


func clear() -> void:
	pass
