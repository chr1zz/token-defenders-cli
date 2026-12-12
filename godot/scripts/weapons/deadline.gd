class_name Deadline
extends Weapon
## Deadline (Rosa, Product Owner): eine Risiko-Waffe. Über Rosa läuft ein Countdown ab (kleiner Balken mit Wecker), bei null
## schlägt die Deadline ein: eine rote Schockwelle rund um sie, die als scharfer Ring mit Stundenstrichen nach außen läuft
## und jeden, den ihre Front überstreicht, einmal trifft (wenig Rückstoß, anders als die Druckwelle des Aktenordners, die
## beige staubt und weit schleudert). Je weniger Leben Rosa hat, desto schneller läuft der Countdown (bis RISK_PACE
## kürzer) und desto härter trifft die Welle (bis RISK_DAMAGE mehr); das Risiko ist 1 − Anteil des Lebens. Bosse lassen
## sich von fremden Deadlines nicht beeindrucken: Sie nehmen nur den Grundschaden, ohne den Zuschlag fürs Risiko. Stufen:
## Schaden, Fläche, Abklingzeit; Gegenstände wie sonst (Admin-Rechte Schaden, Tastatur Abklingzeit, RAM-Upgrade Fläche).
## Mehr Geschosse (Zweiter Monitor) ändern nichts: Es gibt nur eine Deadline.
##
## Mit Noise-Cancelling wird daraus der Crunch: stärkere Wellen, und unter CRUNCH_AT Leben Dauerfeuer (eine Welle alle
## CRUNCH_BEAT Sekunden, je Welle CRUNCH_DAMAGE des Schadens), Bosse nehmen dann den vollen Schaden samt Zuschlag.
##
## Lesbarkeit: Der Countdown ist ein Balken, der gleichmäßig schrumpft und mit dem Risiko von Gelb nach Rot geht; die
## letzten WARN Sekunden wird er einmal hell (ein Wechsel, kein Blinken). Im Crunch steht er ruhig und voll in Rot (kein
## Sägezahn, der 3 Hz läuft). Die Welle: eine blasse Scheibe am Boden, darüber Ring und Stundenstriche; im Crunch nur Ring und
## Striche, ohne Scheibe, und nie öfter als CRUNCH_BEAT (unter 3 Hz, auch das Aufblitzen der Getroffenen über LOCK). Ring,
## Striche (ein draw_multiline_colors) und Balken (ein zweiter) auf einem einmal angelegten Kindknoten über den Figuren.
##
## Online-Koop: Der Server trifft; Gäste rechnen Countdown und Wellen nur fürs Auge (das Leben der Figuren kommt mit dem
## Spielstand, Enemies.hit trifft dort nicht). Kein Zufall aus game.rng außer Rosas Sprüchen.

## Endwerte nach Waffenlabor und Bots (docs/balancing.md, „Rosa und die Deadline“; erster Stand Schaden 22, Crunch 50)
const BASE := {"damage": 25.0, "cooldown": 3.0, "area": 1.0, "knock": 20.0}
const UPGRADES := [{"damage": 6.0}, {"area": 0.15}, {"cooldown": -0.25}, {"damage": 8.0}, {"area": 0.15},
	{"cooldown": -0.25}, {"damage": 10.0, "area": 0.1}]
const EVOLVED := {"damage": 58.0, "cooldown": 2.2, "area": 1.5, "knock": 24.0}
## Einzahl und Mehrzahl (für „amount“, das es hier nicht gibt)
const WORDS := ["", "", "", "", "", "", "", "", "", "", "", ""]
## Reichweite der Welle (Pixel, mal Fläche)
const RADIUS := 62.0
## Bei null Leben: so viel mehr Schaden, so viel kürzer der Countdown (linear über das Risiko)
const RISK_DAMAGE := 1.0
const RISK_PACE := 0.5
## Crunch: unter diesem Anteil des Lebens Dauerfeuer, so oft (Sekunden; nie unter 1/3 s) und mit diesem Anteil des Schadens
const CRUNCH_AT := 0.3
const CRUNCH_BEAT := 0.35
const CRUNCH_DAMAGE := 0.5
## So lange läuft die Front nach außen, so lange verblasst der Ring danach; Sperrzeit je Gegner (unter CRUNCH_BEAT)
const GROW := 0.16
const FADE := 0.2
const LOCK := 0.3
## Die letzten WARN Sekunden des Countdowns wird der Balken hell
const WARN := 0.5
## Höchstens so viele Wellen zugleich (Ringpuffer)
const WAVES := 6
## Striche am Ring (wie die Stunden einer Uhr) und Teilstücke des Rings
const TICKS := 12
const SEGMENTS := 36
## Countdown über dem Kopf: Breite, Höhe, Abstand über der Körpermitte
const BAR_W := 18.0
const BAR_H := 3.0
const BAR_UP := 25.0
## Farben: Deadline-Rot, Gelb bei vollem Leben, Crunch noch tiefer
const RED := Color(1.0, 0.27, 0.22)
const CALM := Color(1.0, 0.82, 0.3)
const CRUNCH_RED := Color(1.0, 0.16, 0.3)
## Was Rosa ab und zu sagt (der erste Spruch ist START), beim Eintritt in den Crunch CRUNCH_LINE (höchstens alle
## CRUNCH_SAY Sekunden)
const START := "Die Deadline steht!"
const LINES := ["Das ist out of scope.", "Was ist der Business Value?", "Das schieben wir in den nächsten Sprint.",
	"Done ist besser als perfekt."]
const CRUNCH_LINE := "Wir schaffen das bis Freitag!"
const CRUNCH_SAY := 20.0

## Wellen als Ringpuffer: Mitte, Alter (99: frei), Reichweite, Schaden für Gegner und für Bosse, im Crunch
var wave_x := PackedFloat32Array()
var wave_y := PackedFloat32Array()
var wave_t := PackedFloat32Array()
var wave_r := PackedFloat32Array()
var wave_damage := PackedFloat32Array()
var wave_boss := PackedFloat32Array()
var wave_crunch := PackedByteArray()
var wave_next := 0
## Wellen in dieser Runde (Tests, Figurenfoto)
var fired := 0
var talk := 4.0
var said_start := false
var crunch_said := -99.0
var was_crunch := false
var over := Node2D.new()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init() -> void:
	ground = true
	# Am Boden (Game.under, z −5) plus 10: über den Gegnern, unter den Schadenszahlen
	over.z_index = 10
	add_child(over)
	over.draw.connect(_draw_over)
	for buffer in [wave_x, wave_y, wave_t, wave_r, wave_damage, wave_boss]:
		buffer.resize(WAVES)
	wave_crunch.resize(WAVES)
	wave_t.fill(99.0)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Reichweite einer Welle (Pixel).
func radius() -> float:
	return RADIUS * area()


## Risiko: 0 bei vollem Leben, 1 bei keinem.
func risk() -> float:
	return clampf(1.0 - holder.hp / maxf(1.0, holder.max_hp), 0.0, 1.0)


## Crunch: entwickelt und unter CRUNCH_AT Leben (Dauerfeuer).
func crunch() -> bool:
	return evolved and not holder.downed and holder.hp < holder.max_hp * CRUNCH_AT


## So viel schneller als sonst läuft der Countdown (1 bei vollem Leben).
func pace() -> float:
	return 1.0 / (1.0 - RISK_PACE * risk())


## Schaden der nächsten Welle für gewöhnliche Gegner (boss false) und für Bosse.
func strike(boss: bool) -> float:
	var amount := damage()
	var on := crunch()
	if on:
		amount *= CRUNCH_DAMAGE
	if not boss or on:
		amount *= 1.0 + RISK_DAMAGE * risk()
	return amount


func update(dt: float) -> void:
	var on := crunch()
	if on:
		timer = minf(timer, CRUNCH_BEAT)
		timer -= dt
	else:
		timer -= dt * pace()
	if timer <= 0.0:
		timer = CRUNCH_BEAT if on else cooldown()
		_fire(on)
	if on and not was_crunch and not game.replica and game.time - crunch_said >= CRUNCH_SAY:
		crunch_said = game.time
		game.effects.text(holder.position.x, holder.position.y - 34.0, Lang.t(CRUNCH_LINE), CRUNCH_RED.lightened(0.4))
	was_crunch = on
	_sweep(dt)
	_chat(dt)
	queue_redraw()
	over.queue_redraw()


func _fire(on: bool) -> void:
	var at := holder.position
	var k := wave_next
	wave_next = (wave_next + 1) % WAVES
	wave_x[k] = at.x
	wave_y[k] = at.y
	wave_t[k] = 0.0
	wave_r[k] = radius()
	wave_damage[k] = strike(false)
	wave_boss[k] = strike(true)
	wave_crunch[k] = 1 if on else 0
	fired += 1
	if on:
		Sfx.play("zap", 0.8, -16.0)
	else:
		Sfx.play("gavel", 1.0 + 0.3 * risk(), -9.0)
		game.shake = maxf(game.shake, 0.06 + 0.06 * risk())


## Getroffen wird, wen die Front einer Welle in diesem Schritt überstreicht (wie beim Aktenordner).
func _sweep(dt: float) -> void:
	var enemies := game.enemies
	var push := knock()
	for k in WAVES:
		var before := wave_t[k]
		if before >= GROW + FADE:
			continue
		wave_t[k] = before + dt
		if before >= GROW:
			continue
		var r := wave_r[k]
		var r_old := r * before / GROW
		var r_new := r * minf(1.0, wave_t[k] / GROW)
		var cx := wave_x[k]
		var cy := wave_y[k]
		for slot in enemies.query_circle(cx, cy, r_new):
			var ox := enemies.px[slot] - cx
			var oy := enemies.py[slot] - cy
			if sqrt(ox * ox + oy * oy) + enemies.radius[slot] < r_old:
				continue
			var boss := (enemies.flags[slot] & EnemyTypes.F_BOSS) != 0
			enemies.hit(slot, wave_boss[k] if boss else wave_damage[k], source, cx, cy, push, LOCK)


## Ab und zu ein Spruch über Rosa. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		var words := START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), RED.lightened(0.45))


## Am Boden: die blasse Scheibe jeder Welle (nicht im Crunch).
func _draw() -> void:
	for k in WAVES:
		var age := wave_t[k]
		if age >= GROW + FADE or wave_crunch[k] == 1:
			continue
		var grow := minf(1.0, age / GROW)
		var fade := 1.0 - clampf((age - GROW) / FADE, 0.0, 1.0)
		draw_circle(Vector2(wave_x[k], wave_y[k]), wave_r[k] * grow, Color(RED, 0.16 * fade), true, -1.0, false)


## Über den Figuren: Ring und Stundenstriche jeder Welle, dann der Countdown über Rosa.
func _draw_over() -> void:
	_lines.resize(0)
	_colors.resize(0)
	for k in WAVES:
		var age := wave_t[k]
		if age >= GROW + FADE:
			continue
		var center := Vector2(wave_x[k], wave_y[k])
		var grow := minf(1.0, age / GROW)
		var fade := 1.0 - clampf((age - GROW) / FADE, 0.0, 1.0)
		var r := wave_r[k] * grow
		var ring := Color(CRUNCH_RED if wave_crunch[k] == 1 else RED, 0.9 * fade)
		for n in SEGMENTS:
			_lines.append(center + Vector2.from_angle(TAU * n / SEGMENTS) * r)
			_lines.append(center + Vector2.from_angle(TAU * (n + 1) / SEGMENTS) * r)
			_colors.append(ring)
		var tick := Color(1.0, 0.92, 0.85, 0.85 * fade)
		for n in TICKS:
			var dir := Vector2.from_angle(TAU * n / TICKS)
			_lines.append(center + dir * r)
			_lines.append(center + dir * maxf(0.0, r - (7.0 if n % 3 == 0 else 4.0)))
			_colors.append(tick)
	if not _lines.is_empty():
		over.draw_multiline_colors(_lines, _colors, 2.0)
	_lines.resize(0)
	_colors.resize(0)
	# Countdown: Rahmen, Grund, Füllung (Anteil, der noch bleibt)
	var top := holder.position + Vector2(-BAR_W * 0.5, -BAR_UP)
	var on := crunch()
	var share := 1.0 if on else clampf(timer / maxf(0.05, cooldown()), 0.0, 1.0)
	var fill := CRUNCH_RED if on else CALM.lerp(RED, risk())
	if not on and timer / pace() <= WARN:
		fill = fill.lightened(0.55)
	for row in int(BAR_H) + 2:
		var y := top.y - 1.0 + row + 0.5
		_lines.append(Vector2(top.x - 1.0, y))
		_lines.append(Vector2(top.x + BAR_W + 1.0, y))
		_colors.append(Color(0.08, 0.06, 0.1, 0.85))
	for row in int(BAR_H):
		var y := top.y + row + 0.5
		_lines.append(Vector2(top.x, y))
		_lines.append(Vector2(top.x + BAR_W * share, y))
		_colors.append(fill)
	over.draw_multiline_colors(_lines, _colors, 1.0)
	# Wecker links neben dem Balken
	var clock := Art.item_rect("deadline_uhr")
	over.draw_texture_rect_region(Art.ITEMS, Rect2(top.x - 11.0, top.y - 3.0, 9.0, 9.0), clock,
		CRUNCH_RED.lightened(0.3) if on else Color.WHITE)
