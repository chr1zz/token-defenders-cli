class_name Tacker
extends Weapon
## Tacker (Hendrik, Poststelle): eine Schrotflinte. Ein Schuss streut Heftklammern in einem festen Fächer (Kegel CONE)
## nach vorn; jede Klammer trifft einen Finance Bro und ist dann verbraucht (Durchschlag 1, ab Stufe 7 zwei). Der Schaden
## fällt mit der Strecke, die die Klammer geflogen ist: aus nächster Nähe voll, am Ende der kurzen Reichweite (reach) nur
## noch FAR. Mehrere Klammern dürfen denselben treffen (Sperrzeit null), aus der Nähe trifft der Tacker also hart. Stufen:
## mehr Klammern, Schaden, kürzere Abklingzeit, Tempo (weiter), Durchschlag; Gegenstände wie sonst (Zweiter Monitor mehr
## Klammern, Admin-Rechte Schaden, Tastatur Abklingzeit, RAM-Upgrade größere Klammern).
##
## Zielrichtung, damit er am Handy ohne Zielen trifft: zur nächsten Gruppe in Reichweite (Weapon.crowd_direction, nähere
## zählen viel mehr, NEAR, weil der Schaden mit der Strecke fällt). Ist niemand in Reichweite, tackert er nicht (kein
## Schuss ins Leere, die Abklingzeit bleibt) und sieht gleich wieder nach. Wer Hendrik spielt, geht also nahe heran; wohin
## er läuft, ist egal.
##
## Mit Admin-Rechten wird daraus der Elektrotacker: Die Klammern stehen unter Strom und schlagen durch (pierce), jede
## trifft mehrere hintereinander. Wo eine trifft, springt ein kleiner blauer Funke, einmal, und verblasst (kein Flackern;
## höchstens so oft, wie der Tacker schießt, unter 3 Hz an einer Stelle).
##
## Online-Koop: Gäste rechnen die Klammern nur fürs Auge mit (Enemies.hit trifft dort nicht, die Klammer wird wie bei
## Projectiles am ersten Gegner verbraucht). Kein Zufall aus game.rng (Fächer fest, Richtung aus der Lage der Gegner),
## nur Hendriks Sprüche (_chat).

const BASE := {"damage": 9.0, "cooldown": 1.05, "amount": 5, "speed": 1.0, "area": 1.0, "pierce": 1, "knock": 6.0}
const UPGRADES := [{"amount": 2}, {"damage": 4.0}, {"cooldown": -0.15}, {"amount": 2}, {"damage": 4.0, "speed": 0.15},
	{"pierce": 1, "damage": 3.0}, {"amount": 2, "damage": 4.0}]
const EVOLVED := {"damage": 24.0, "cooldown": 0.75, "amount": 14, "speed": 1.3, "area": 1.2, "pierce": 4, "knock": 7.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Klammer", "Klammern", "staple", "staples", "grapa", "grapas", "枚订书钉", "枚订书钉", "grampo", "grampos", "ホチキス針", "ホチキス針"]
## Tempo der Klammern in Pixeln je Sekunde (mal Tempo) und wie lange sie fliegen: Reichweite 122 Pixel auf Stufe 1
const SPEED := 380.0
const LIFE := 0.32
## Halber Öffnungswinkel des Fächers (Bogenmaß, rund 23 Grad)
const CONE := 0.4
## Trefferradius einer Klammer (mal Fläche)
const RADIUS := 3.5
## Anteil des Schadens am Ende der Reichweite (dazwischen linear)
const FAR := 0.35
## Zielen: Gegner, deren Körper die Reichweite berührt (die schnellsten Klammern erreichen sie), nähere zählen bis zu so
## viel mehr
const LOOK := 1.0
const NEAR := 3.0
## Ohne Gegner in Reichweite: so bald sieht er wieder nach
const RETRY := 0.1
## Jede dritte Klammer etwas langsamer, damit der Fächer nicht wie ein Lineal aussieht (fest, ohne Zufall)
const SLOWER := 0.08
## Funken des Elektrotackers: wie viele zugleich und wie lange
const SPARKS := 24
const SPARK_TIME := 0.18
const SPARK_COLOR := Color(0.55, 0.85, 1.0)
## So lange ist der Tacker selbst nach einem Schuss zu sehen
const SHOW := 0.16
## Was Hendrik ab und zu sagt
const LINES := ["Hauspost!", "Das kommt in die Umlaufmappe.", "Unterschrift hier, hier und hier.",
	"Früher hatten wir Rohrpost."]


## Eine Heftklammer im Flug.
class Staple:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	## Wo sie losflog (Strecke für den Schaden, Rückstoß weg davon)
	var start := Vector2.ZERO
	var left := 0.0
	var pierce := 1
	## Wen sie schon getroffen hat (Schlüssel aus Platz und Enemies.serial)
	var hits := PackedInt64Array()


var staples: Array = []
## Richtung des letzten Schusses und wie lange der Tacker noch zu sehen ist
var shot_dir := Vector2.RIGHT
var shown := 0.0
## Funken als Ringpuffer: Lage und Alter
var spark_x := PackedFloat32Array()
var spark_y := PackedFloat32Array()
var spark_t := PackedFloat32Array()
var spark_next := 0
var talk := 25.0


func _init() -> void:
	spark_x.resize(SPARKS)
	spark_y.resize(SPARKS)
	spark_t.resize(SPARKS)
	spark_t.fill(99.0)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Wie weit eine Klammer fliegt (Pixel).
func reach() -> float:
	return SPEED * speed() * LIFE


func update(dt: float) -> void:
	timer -= dt
	shown = maxf(0.0, shown - dt)
	if timer <= 0.0:
		var toward := crowd_direction(reach() * LOOK, NEAR)
		if toward == Vector2.ZERO:
			timer = RETRY
		else:
			timer = cooldown()
			_fire(toward)
	_fly(dt)
	for k in SPARKS:
		if spark_t[k] < SPARK_TIME:
			spark_t[k] += dt
	_chat(dt)
	queue_redraw()


## Ein Schuss: amount Klammern gleichmäßig über den Fächer, aus dem Tacker vor der Figur.
func _fire(toward: Vector2) -> void:
	var count := amount()
	var muzzle := holder.position + toward * 6.0
	var pace := SPEED * speed()
	for k in count:
		var staple := Staple.new()
		staple.pos = muzzle
		staple.start = muzzle
		staple.vel = toward.rotated(2.0 * CONE * ((k + 0.5) / count - 0.5)) * pace * (1.0 - SLOWER * (k % 3))
		staple.left = LIFE
		staple.pierce = pierce()
		staples.append(staple)
	shot_dir = toward
	shown = SHOW
	Sfx.play("zap" if evolved else "latch", 1.35, -2.0)


## Klammern fliegen geradeaus und treffen; der Schaden fällt mit der Strecke.
func _fly(dt: float) -> void:
	var enemies := game.enemies
	var radius := RADIUS * area()
	var full := reach()
	var hit_damage := damage()
	var push := knock()
	var walls := game.walls
	var walled := walls != null and walls.active()
	var k := 0
	while k < staples.size():
		var staple: Staple = staples[k]
		# Im letzten Schritt nur noch die Restzeit: Jede Klammer fliegt genau LIFE Sekunden weit
		var step := minf(dt, staple.left)
		staple.left -= dt
		var from := staple.pos
		staple.pos += staple.vel * step
		var spent := staple.left <= 0.0
		# An einer Wand endet die Klammer, getroffen wird nur, wer davor steht
		if walled:
			var stop := walls.shot_stop(from, staple.pos)
			if stop <= 1.0:
				staple.pos = from.lerp(staple.pos, stop)
				spent = true
		# Auf der ganzen Strecke seit dem letzten Schritt, der Reihe nach (Weapon.swept_hits); der Schaden nach der Strecke
		# bis zur Stelle des Treffers
		for n in swept_hits(from, staple.pos, radius):
			var slot := swept_slots[n]
			var key := (int(enemies.serial[slot]) << 9) | slot
			if staple.hits.has(key):
				continue
			var share := clampf(from.lerp(staple.pos, swept_t[n]).distance_to(staple.start) / full, 0.0, 1.0)
			var landed := enemies.hit(slot, hit_damage * lerpf(1.0, FAR, share), source, staple.start.x, staple.start.y,
				push, 0.0)
			# Im Abbild (Online-Koop) trifft nur der Server; hier wird die Klammer nur fürs Auge verbraucht
			if landed or game.replica:
				staple.hits.append(key)
				if evolved:
					_spark(enemies.px[slot], enemies.py[slot])
				staple.pierce -= 1
				if staple.pierce <= 0:
					spent = true
					break
		if spent:
			staples.remove_at(k)
			continue
		k += 1


func _spark(x: float, y: float) -> void:
	spark_x[spark_next] = x
	spark_y[spark_next] = y
	spark_t[spark_next] = 0.0
	spark_next = (spark_next + 1) % SPARKS


## Ab und zu ein Spruch über Hendrik. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(35.0, 55.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(0.95, 0.85, 0.6))


func _draw() -> void:
	var items := Art.ITEMS
	if shown > 0.0:
		# Der Tacker selbst vor der Figur, in Schussrichtung (nach links nicht kopfüber)
		var at := holder.position + shot_dir * 11.0
		draw_set_transform(at, shot_dir.angle(), Vector2(1.0, -1.0 if shot_dir.x < 0.0 else 1.0))
		# Der Elektrotacker bläulich (Tönung je Zeichenbefehl, bündelt)
		draw_texture_rect_region(items, Rect2(-8, -8, 16, 16), Art.item_rect("stapler"),
			Color(0.62, 0.86, 1.0) if evolved else Color.WHITE)
	if not staples.is_empty():
		var rect := Art.item_rect("staple_e" if evolved else "staple")
		var size := 1.0 + (area() - 1.0) * 0.5
		for staple: Staple in staples:
			draw_set_transform(staple.pos, staple.vel.angle(), Vector2(size, size))
			draw_texture_rect_region(items, Rect2(-8, -8, 16, 16), rect)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var spark := Art.item_rect("spark")
	for k in SPARKS:
		var age := spark_t[k]
		if age >= SPARK_TIME:
			continue
		var fade := 1.0 - age / SPARK_TIME
		var half := 4.0 + 3.0 * age / SPARK_TIME
		draw_texture_rect_region(items, Rect2(spark_x[k] - half, spark_y[k] - half, half * 2.0, half * 2.0), spark,
			Color(SPARK_COLOR, fade))
