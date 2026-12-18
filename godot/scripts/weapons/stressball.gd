class_name Stressball
extends Weapon
## Stressball (Mia, Social Media): Im Takt der Abklingzeit wirft Mia so viele Bälle, wie die Waffe Geschosse hat, zur
## dichtesten Gruppe (Weapon.crowd_direction, sonst in Blickrichtung; mehrere im Fächer SPREAD). Ein Ball fliegt
## LIFE Sekunden (mal Wirkdauer) mit SPEED (mal Tempo), prallt von den Rändern des Bilds ab (nur, wenn er nach außen fliegt,
## dann wird er an den Rand zurückgesetzt) und von Hindernissen und Mauern (Obstacles.blocked_shot_wide: die Achse spiegeln, auf
## der der Weg frei wird, wie die Grafikkarte), schlägt durch alles durch und trifft jeden auf seinem Weg (Weapon.swept_hits,
## Sperrzeit LOCK je Gegner, also höchstens knapp 3-mal je Sekunde).
##
## Mit der Quietscheente wird daraus Viral: Bei jedem Abprall teilt sich der Ball (zwei Hälften um SPLIT gedreht), höchstens
## MAX_BALLS zugleich; jede Hälfte fliegt mit der Restzeit weiter.
##
## Als Abprall zählt (Ton, Teilung) nur, wer nicht noch vom letzten gestaucht ist (SQUASH; jeder Abprall staucht neu): Liegt
## ein Hindernis weniger als einen Schritt vor der Bildkante, prallt ein Ball dort abwechselnd an Kante und Hindernis ab, bis
## er an der Lücke vorbei ist (Review PR #68: sonst ein Abprall je Schritt, mit Viral sofort MAX_BALLS).
##
## Bälle als gepackte Felder (Lage, Tempo, Restzeit, Generation), gezeichnet als Bilder aus dem Atlas (bündelt). Kein
## Zufall aus game.rng außer Mias Sprüchen. Online-Koop: Gäste werfen und lassen die Bälle nach denselben Regeln fürs Auge
## fliegen (das Bild ist dort ihr eigenes), treffen tut nur der Server. Nichts im Spielstand.

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Okan, Greta und Mia“)
const BASE := {"damage": 8.0, "cooldown": 1.8, "amount": 1, "area": 1.0, "duration": 1.0, "speed": 1.0}
const UPGRADES := [{"damage": 3.0}, {"amount": 1}, {"duration": 0.25}, {"damage": 4.0, "area": 0.2}, {"speed": 0.2},
	{"amount": 1}, {"damage": 5.0, "duration": 0.25}]
const EVOLVED := {"damage": 45.0, "cooldown": 1.6, "amount": 3, "area": 1.3, "duration": 1.4, "speed": 1.2, "split": 1.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch, Chinesisch, Portugiesisch und Japanisch
const WORDS := ["Stressball", "Stressbälle", "stress ball", "stress balls", "pelota antiestrés", "pelotas antiestrés",
	"个解压球", "个解压球", "bolinha antiestresse", "bolinhas antiestresse", "ストレスボール", "ストレスボール"]
## Flugtempo (Pixel je Sekunde, mal Tempo), Flugzeit (Sekunden, mal Wirkdauer), Radius (Pixel, mal Fläche), Sperrzeit je
## Gegner, Fächer mehrerer Bälle (Bogenmaß), so weit sucht Mia nach einer Gruppe, nähere zählen so viel mehr
const SPEED := 170.0
const LIFE := 4.2
const RADIUS := 6.0
const LOCK := 0.34
const SPREAD := 0.3
const AIM := 220.0
const NEAR := 1.0
## Viral: Drehung der Hälften (Bogenmaß), höchstens so viele Bälle (Felder fest angelegt)
const SPLIT := 0.3
const MAX_BALLS := 24
## Rand des Bilds (Pixel): so weit vor der Kante prallen sie ab
const EDGE := 4.0
## Wer so nah an der Kante endet (Pixel; Rundung des Schnittpunkts), gilt als dort angekommen
const EDGE_EPS := 0.01
## Hindernisse prüfen in Teilschritten zu höchstens so vielen Pixeln: Schreibtische auf dem Cloud-Campus sind nur 2 px tief
## (Obstacles._rect), mit dem halben Radius also 8 px; beim Verlassen eines Latenzfelds (doppelter Takt) fliegt ein Ball
## gut 11 px je Schritt und sprang sonst darüber (Review PR #68)
const OBSTACLE_STEP := 4.0
## Kurz gestaucht nach einem Abprall (Sekunden); so lange zählt ein weiterer Abprall nicht neu (Rattern in einer Lücke)
const SQUASH := 0.12
## Was Mia ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt VIRAL_START)
const START := "Moment, das muss ich posten."
const VIRAL_START := "Das geht gerade viral!"
const LINES := ["Link in der Bio.", "Bitte liken und teilen.", "Das ist jetzt Content.", "Kurz eine Story machen."]

## Bälle: Lage, Tempo (Pixel je Sekunde), Restzeit, Generation (wie oft geteilt), Zeit seit dem letzten Abprall; Zahl
var ball_x := PackedFloat32Array()
var ball_y := PackedFloat32Array()
var ball_vx := PackedFloat32Array()
var ball_vy := PackedFloat32Array()
var ball_left := PackedFloat32Array()
var ball_gen := PackedInt32Array()
var ball_bump := PackedFloat32Array()
var balls := 0
## Tests und Figurenfoto: geworfene Bälle, Abpraller, Teilungen und Treffer in dieser Runde
var thrown := 0
var bounces := 0
var splits := 0
var hits := 0
var talk := 5.0
var said_start := false
## Blickrichtung (look_dir), jedes Bild nachgesehen
var facing := Vector2.RIGHT


func _init() -> void:
	# Gepackte Felder sind Werte: jedes einzeln, nicht über eine Liste (die hielte Kopien)
	ball_x.resize(MAX_BALLS)
	ball_y.resize(MAX_BALLS)
	ball_vx.resize(MAX_BALLS)
	ball_vy.resize(MAX_BALLS)
	ball_left.resize(MAX_BALLS)
	ball_bump.resize(MAX_BALLS)
	ball_gen.resize(MAX_BALLS)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


## Die Wirkdauer ist hier ein Faktor (LIFE mal Wirkdauer): als Anteil ausweisen, nicht in Sekunden.
static func describe(next_level: int) -> String:
	return Weapon.describe_delta(Weapon.duration_as_share(UPGRADES[next_level - 2]), WORDS)


func radius() -> float:
	return RADIUS * area()


func life() -> float:
	return LIFE * duration()


func pace() -> float:
	return SPEED * speed()


## Viral: Teilt sich der Ball bei jedem Abprall?
func viral() -> bool:
	return float(stats.get("split", 0.0)) > 0.0


func update(dt: float) -> void:
	# Jedes Bild: Im Abbild folgt look_dir der Bewegung der Figur nur, wenn es jedes Bild gefragt wird (Review PR #68)
	facing = look_dir()
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		_throw()
	if balls > 0:
		_fly(dt)
	if not game.replica:
		_chat(dt)
	queue_redraw()


## Werfen: zur dichtesten Gruppe, sonst in Blickrichtung; mehrere im Fächer.
func _throw() -> void:
	# Nur Gegner der eigenen Ebene (Reality Shift): die anderen trifft kein Ball (Enemies.hit)
	var dir := crowd_direction(AIM, NEAR, true)
	if dir == Vector2.ZERO:
		dir = facing
	var count := amount()
	var p := holder.position
	var made := 0
	for n in count:
		if balls >= MAX_BALLS:
			break
		var turn := (float(n) - (count - 1) * 0.5) * SPREAD
		_add(p.x, p.y, dir.rotated(turn) * pace(), life(), 0)
		made += 1
	if made > 0:
		thrown += made
		Sfx.play("throw", 1.3, -8.0)


## Anteil der Strecke from → to bis zur ersten Kante des Bilds, über die er hinausflöge (1, wenn er drin bleibt; from liegt im
## Bild).
static func _edge_share(from: Vector2, to: Vector2, view: Rect2) -> float:
	var share := 1.0
	if to.x < view.position.x and to.x < from.x:
		share = minf(share, (view.position.x - from.x) / (to.x - from.x))
	elif to.x > view.end.x and to.x > from.x:
		share = minf(share, (view.end.x - from.x) / (to.x - from.x))
	if to.y < view.position.y and to.y < from.y:
		share = minf(share, (view.position.y - from.y) / (to.y - from.y))
	elif to.y > view.end.y and to.y > from.y:
		share = minf(share, (view.end.y - from.y) / (to.y - from.y))
	return clampf(share, 0.0, 1.0)


func _add(x: float, y: float, v: Vector2, left: float, gen: int) -> void:
	ball_x[balls] = x
	ball_y[balls] = y
	ball_vx[balls] = v.x
	ball_vy[balls] = v.y
	ball_left[balls] = left
	ball_gen[balls] = gen
	ball_bump[balls] = 0.0
	balls += 1


## Ein Schritt für alle Bälle: fliegen, treffen (ganze Strecke), abprallen; abgelaufene weg.
func _fly(dt: float) -> void:
	var view := game.view_rect().grow(-EDGE)
	var r := radius()
	var hurt := damage()
	var obstacles := game.obstacles
	var blocking := obstacles != null and obstacles.active()
	var split := viral()
	var e := game.enemies
	var bumped := false
	# Rückwärts und nur die bei Schrittbeginn vorhandenen: Abgespaltene (hinten angehängt) fliegen erst im nächsten Schritt,
	# und wer beim Entfernen nach vorn getauscht wird, kam schon dran (Review PR #68)
	var k := balls - 1
	while k >= 0:
		ball_left[k] -= dt
		# Noch gestaucht vom letzten Abprall: Ein weiterer zählt nicht neu (Rattern zwischen Bildkante und Hindernis)
		var fresh := ball_bump[k] <= 0.0
		ball_bump[k] = maxf(0.0, ball_bump[k] - dt)
		if ball_left[k] <= 0.0:
			_remove(k)
			k -= 1
			continue
		var from := Vector2(ball_x[k], ball_y[k])
		var v := Vector2(ball_vx[k], ball_vy[k])
		# Liegt er schon jenseits einer Kante des Bilds (die Kamera sprang, etwa beim Portalwechsel im Metaverse), erst an die
		# Kante setzen, gleich wohin er fliegt: Das ist kein Flug und trifft niemanden. Fliegt er hinaus, prallt er unten an
		# der Kante ab (Review PR #68: vorher blieb einer, der hinein oder entlang flog, unsichtbar draußen)
		from.x = clampf(from.x, view.position.x, view.end.x)
		from.y = clampf(from.y, view.position.y, view.end.y)
		# Hat die Kante (die Kamera, nicht sein Flug) ihn in ein Hindernis geschoben, platzt er dort. Sonst flöge er hindurch:
		# Wer schon drinsteckt, fliegt erst hinaus, das gilt nur für einen, der neben einem Hindernis geworfen wurde
		# (10. Codex-Durchgang)
		if blocking and (from.x != ball_x[k] or from.y != ball_y[k]) and obstacles.blocked_shot_wide(from.x, from.y, r * 0.5):
			game.effects.puff(from.x, from.y)
			_remove(k)
			k -= 1
			continue
		var to := from + v * dt
		var bounced := false
		# Hindernisse und Mauern: die Achse spiegeln, die blockiert (wie die Grafikkarte). Mit altem x ist der Weg frei: Die
		# x-Bewegung stößt an, also x spiegeln (und umgekehrt); geht beides oder keins, zurück. Geprüft in Teilschritten
		# (OBSTACLE_STEP); der Ball bleibt am letzten freien Punkt. Wer schon drinsteckt (geworfen neben einem Hindernis),
		# fliegt erst hinaus, sonst kehrte er auf der Stelle immer wieder um
		if blocking and not obstacles.blocked_shot_wide(from.x, from.y, r * 0.5):
			# Nur bis zur ersten Bildkante, die er erreicht: Dort prallt er zuerst ab, ein Hindernis knapp dahinter zählt nicht
			# (sonst kehrte er draußen um und bliebe jenseits der Kante; Review PR #68)
			var share := _edge_share(from, to, view)
			var stop := from.lerp(to, share)
			var parts := maxi(1, ceili(from.distance_to(stop) / OBSTACLE_STEP))
			var last := from
			for n in range(1, parts + 1):
				var at := from.lerp(stop, float(n) / parts)
				if not obstacles.blocked_shot_wide(at.x, at.y, r * 0.5):
					last = at
					continue
				var flip_x := not obstacles.blocked_shot_wide(last.x, at.y, r * 0.5)
				var flip_y := not obstacles.blocked_shot_wide(at.x, last.y, r * 0.5)
				if flip_x and not flip_y:
					v.x = -v.x
				elif flip_y and not flip_x:
					v.y = -v.y
				else:
					v = -v
				to = last
				bounced = true
				break
			# Frei bis zur Kante: Er endet am geprüften Schnittpunkt. Die Kante einzeln zu begrenzen, ließe ihn schräg daneben
			# landen, womöglich in einem Hindernis, durch das er dann hinausflöge (Review PR #68)
			if not bounced and share < 1.0:
				to = stop
		# Ränder des Bilds: nur nach außen fliegende, an die Kante zurück (auch wer genau auf ihr endet)
		if to.x <= view.position.x + EDGE_EPS and v.x < 0.0:
			v.x = -v.x
			to.x = maxf(to.x, view.position.x)
			bounced = true
		elif to.x >= view.end.x - EDGE_EPS and v.x > 0.0:
			v.x = -v.x
			to.x = minf(to.x, view.end.x)
			bounced = true
		if to.y <= view.position.y + EDGE_EPS and v.y < 0.0:
			v.y = -v.y
			to.y = maxf(to.y, view.position.y)
			bounced = true
		elif to.y >= view.end.y - EDGE_EPS and v.y > 0.0:
			v.y = -v.y
			to.y = minf(to.y, view.end.y)
			bounced = true
		if not game.replica:
			# Auch über das Raster der Gegner hinaus: Ein breites Bild (1152 × 600 auf Stufe 1) reicht weiter (Review PR #68)
			var found := swept_hits(from, to, r, true)
			for m in found:
				if e.hit(swept_slots[m], hurt, source, to.x, to.y, 0.0, LOCK):
					hits += 1
		ball_x[k] = to.x
		ball_y[k] = to.y
		ball_vx[k] = v.x
		ball_vy[k] = v.y
		if bounced:
			ball_bump[k] = SQUASH
		if bounced and fresh:
			bounces += 1
			bumped = true
			if split and balls < MAX_BALLS:
				splits += 1
				var gen := ball_gen[k] + 1
				ball_gen[k] = gen
				ball_vx[k] = v.rotated(-SPLIT).x
				ball_vy[k] = v.rotated(-SPLIT).y
				_add(to.x, to.y, v.rotated(SPLIT), ball_left[k], gen)
				ball_bump[balls - 1] = SQUASH
		k -= 1
	if bumped:
		Sfx.play("puff", 1.6, -16.0)


func _remove(k: int) -> void:
	balls -= 1
	ball_x[k] = ball_x[balls]
	ball_y[k] = ball_y[balls]
	ball_vx[k] = ball_vx[balls]
	ball_vy[k] = ball_vy[balls]
	ball_left[k] = ball_left[balls]
	ball_gen[k] = ball_gen[balls]
	ball_bump[k] = ball_bump[balls]


## Ab und zu ein Spruch über Mia. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := VIRAL_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), Color("#ff8ad8"))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Bälle als Bilder (rosa, viral mit Herz), nach einem Abprall kurz gestaucht, am Ende der Flugzeit blasser.
func _draw() -> void:
	if balls == 0:
		return
	var region := Art.item_rect("stressball_viral" if evolved else "stressball")
	var size := 2.0 * radius() + 4.0
	for k in balls:
		var fade := clampf(ball_left[k] * 2.0, 0.2, 1.0)
		var squash := ball_bump[k] / SQUASH * 0.3
		var w := size * (1.0 + squash)
		var h := size * (1.0 - squash)
		draw_texture_rect_region(Art.ITEMS, Rect2(ball_x[k] - w * 0.5, ball_y[k] - h * 0.5, w, h), region,
			Color(1, 1, 1, fade))
