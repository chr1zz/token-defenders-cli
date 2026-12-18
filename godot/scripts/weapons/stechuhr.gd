class_name Stechuhr
extends Weapon
## Stechuhr (Yusuf, Controller): Im Takt der Abklingzeit stempelt Yusuf einen Kegel nach vorn (zur dichtesten Gruppe im
## Umkreis, Weapon.crowd_direction; am Handy ohne Zielen). Wen der Kegel erfasst, der nimmt einen kleinen Treffer und friert
## ein (Enemies.freeze): gewöhnliche Gegner stehen still, wer sich nicht wegschubsen lässt, kriecht (Enemies.FREEZE_RESIST mal
## resist), Elite, Bosse und Gelenkte frieren nur ein Viertel der Zeit ein und danach drei Sekunden gar nicht (keine
## Dauersperre, Enemies.FREEZE_BOSS, FREEZE_LOCK). Ohne Gegner im Umkreis kein Stempel (RETRY). Stufen: Schaden, Wirkdauer
## (wie lange sie stehen), Fläche (Reichweite und Breite des Kegels), Abklingzeit; Gegenstände wie sonst.
##
## Mit der Mech. Tastatur wird daraus die Kernarbeitszeit: weiter und öfter (das Einfrieren wird mit dem kürzeren Takt
## eher kürzer, freeze_time), und Eingefrorene nehmen doppelten Schaden
## aus jeder Quelle (Enemies.freeze_gain je Gegner, der Mehrschaden zählt für die Stechuhr, die ihn einfror, wie bei der
## Phishing-Mail).
##
## Lesbarkeit: Der Stempel ist ein blasser Kegel am Boden mit Minutenstrichen am Rand und einem Zeiger, der einmal durch ihn
## streicht (SHOW Sekunden, kein Blinken); über jedem Eingefrorenen eine kleine Stechuhr (Hazards, „eingefroren“), sein
## Laufbild steht still. Kegel und Striche: ein draw_colored_polygon und ein draw_multiline_colors.
##
## Kein Zufall aus game.rng außer Yusufs Sprüchen. Online-Koop: Der Server trifft und friert ein; wer eingefroren ist, kommt
## mit dem Spielstand (Bit 64 im Zusatzbyte, KoopProtocol.REVISION 26), Gäste stempeln nur fürs Auge.

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Yusuf, Jannik und Malte“)
const BASE := {"damage": 10.0, "cooldown": 2.2, "area": 1.0, "duration": 1.0}
const UPGRADES := [{"damage": 4.0}, {"duration": 0.25}, {"area": 0.15}, {"damage": 5.0}, {"cooldown": -0.3},
	{"area": 0.15}, {"damage": 6.0, "duration": 0.25}]
const EVOLVED := {"damage": 26.0, "cooldown": 1.6, "area": 1.45, "duration": 1.6, "bonus": 1.0}
## Einzahl und Mehrzahl (für „amount“, das es hier nicht gibt: Mehr Geschosse ändern nichts, es gibt nur eine Stechuhr)
const WORDS := ["", "", "", "", "", "", "", "", "", "", "", ""]
## Reichweite (Pixel, mal Fläche), halber Öffnungswinkel (Bogenmaß, mal Wurzel der Fläche), Einfrieren (Sekunden, mal
## Wirkdauer, höchstens bis FREE vor dem nächsten Stempel), Sperrzeit je Gegner, neuer Versuch ohne Gegner, so lange steht
## der Stempel im Bild
const RANGE := 84.0
const HALF := 0.6
const FREEZE := 1.2
const LOCK := 0.34
const RETRY := 0.3
const SHOW := 0.35
## So lange kommt ein Eingefrorener vor dem nächsten Stempel mindestens los (Sekunden; freeze_time). Dasselbe sichert
## Enemies.freeze je Gegner, auch gegen zwei Stechuhren im Koop (Enemies.FREEZE_THAW)
const FREE := Enemies.FREEZE_THAW
## Kegel aus so vielen Teilstücken, Minutenstriche am Rand
const SEGMENTS := 10
const TICKS := 7
## Farben: kühles Blau der Stechuhr, Zeiger
const ICE := Color(0.62, 0.85, 1.0)
const HAND := Color(0.15, 0.2, 0.35, 0.9)
## Was Yusuf ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt CORE_START)
const START := "Zeit ist Geld."
const CORE_START := "Kernarbeitszeit: Alle bleiben!"
const LINES := ["Das geht aufs Zeitkonto.", "Bitte erst ausstempeln.", "Auf welche Kostenstelle?",
	"Das ist nicht budgetiert."]

## Letzter Stempel: Richtung, Lage, Alter (99: keiner im Bild), Reichweite und halber Winkel damals
var shot_dir := Vector2.RIGHT
var shot_at := Vector2.ZERO
var shot_age := 99.0
var shot_range := RANGE
var shot_half := HALF
## Tests und Figurenfoto: Stempel, Treffer und neu Eingefrorene in dieser Runde
var stamps := 0
var hits := 0
var freezes := 0
var talk := 4.0
var said_start := false
## Blickrichtung (look_dir), jedes Bild nachgesehen
var facing := Vector2.RIGHT
var _fan := PackedVector2Array()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init() -> void:
	ground = true


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


## Die Wirkdauer ist hier ein Faktor (FREEZE bzw. LIFE mal Wirkdauer): als Anteil ausweisen, nicht in Sekunden.
static func describe(next_level: int) -> String:
	return Weapon.describe_delta(Weapon.duration_as_share(UPGRADES[next_level - 2]), WORDS)


## Reichweite des Kegels (Pixel).
func reach() -> float:
	return RANGE * area()


## Halber Öffnungswinkel (wächst mit der Wurzel der Fläche, höchstens ein Viertelkreis).
func half_angle() -> float:
	return minf(HALF * sqrt(area()), PI * 0.25)


## So lange friert ein gewöhnlicher Gegner ein (Sekunden): FREEZE mal Wirkdauer, aber immer FREE kürzer als die
## Abklingzeit, sonst stünde, wer im Kegel bleibt, ab Stufe 8 für immer (Review PR #63, docs/balancing.md).
func freeze_time() -> float:
	return maxf(0.1, minf(FREEZE * duration(), cooldown() - FREE))


## Kernarbeitszeit: so viel mehr Schaden nehmen Eingefrorene (Anteil).
func bonus() -> float:
	return float(stats.get("bonus", 0.0))


func update(dt: float) -> void:
	# Jedes Bild: Im Abbild folgt look_dir der Bewegung der Figur nur, wenn es jedes Bild gefragt wird (Review PR #68)
	facing = look_dir()
	shot_age += dt
	timer -= dt
	if timer <= 0.0:
		_stamp()
	if not game.replica:
		_chat(dt)
	queue_redraw()


## Stempeln: Kegel zur dichtesten Gruppe, trifft und friert ein, wen er erfasst (nur der Server).
func _stamp() -> void:
	var p := holder.position
	var r := reach()
	# Nur Gegner der eigenen Ebene zählen (Reality Shift): Die anderen erreicht der Stempel nicht
	var dir := crowd_direction(r, 1.0, true)
	if dir == Vector2.ZERO:
		# Steht einer genau auf Yusuf, hat er keine Richtung (crowd_direction), gehört aber zum Kegel: dann in Blickrichtung
		# stempeln, sonst verletzte er einen stillstehenden Yusuf, ohne dass die Stechuhr auslöst (Review PR #68)
		if not _overlapped(p):
			timer = RETRY
			return
		dir = facing
	timer = cooldown()
	shot_dir = dir
	shot_at = p
	shot_age = 0.0
	shot_range = r
	shot_half = half_angle()
	stamps += 1
	Sfx.play("latch", 1.5, -8.0)
	if game.replica:
		return
	var enemies := game.enemies
	var edge := cos(shot_half)
	var hurt := damage()
	var hold := freeze_time()
	var gain := bonus()
	# Sperrzeit höchstens gut ein halber Takt: Beim Verlassen eines Latenzfelds stempelt die Uhr doppelt so schnell
	# (weapon_pace höchstens 2), bei voll verkürzter Abklingzeit (0,64 s) fiele der nachgeholte Stempel sonst in die feste
	# Sperre des vorigen (wie Toner-Spur; Review PR #68)
	var lock := minf(LOCK, maxf(0.05, cooldown() * 0.5 - 0.02))
	# Metaverse, Reality Shift: Gegner der anderen Ebene friert der Stempel nicht ein (er trifft sie auch nicht, Enemies.hit)
	var layer := game.bosses.shift_layer()
	for slot in enemies.query_circle_wide(p.x, p.y, r, false):
		if layer >= 0 and enemies.phased(slot, layer):
			continue
		var ox := enemies.px[slot] - p.x
		var oy := enemies.py[slot] - p.y
		var d := sqrt(ox * ox + oy * oy)
		# Im Kegel: Richtung innerhalb des Winkels; wer fast auf Yusuf steht, gehört immer dazu
		if d > enemies.radius[slot] + Player.RADIUS and (ox * dir.x + oy * dir.y) / d < edge:
			continue
		if enemies.freeze(slot, hold, source, gain):
			freezes += 1
		if enemies.hit(slot, hurt, source, p.x, p.y, 0.0, lock):
			hits += 1


## Steht ein Gegner der eigenen Ebene genau auf Yusuf (näher als crowd_direction eine Richtung kennt)?
func _overlapped(p: Vector2) -> bool:
	var enemies := game.enemies
	var layer := game.bosses.shift_layer()
	for slot in enemies.query_circle_wide(p.x, p.y, 1.0, false):
		if layer >= 0 and enemies.phased(slot, layer):
			continue
		var ox := enemies.px[slot] - p.x
		var oy := enemies.py[slot] - p.y
		if ox * ox + oy * oy < 0.25:
			return true
	return false


## Ab und zu ein Spruch über Yusuf. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := CORE_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), ICE.lightened(0.3))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Am Boden: der Kegel (blass, verblasst über SHOW), Minutenstriche am Rand, der Zeiger streicht einmal hindurch.
func _draw() -> void:
	if shot_age >= SHOW:
		return
	var fade := 1.0 - shot_age / SHOW
	var base := shot_dir.angle()
	# Puffer mit fester Größe, über Indizes gefüllt (resize(0) gäbe den Speicher jedes Bild frei)
	_fan.resize(SEGMENTS + 2)
	_fan[0] = shot_at
	for n in SEGMENTS + 1:
		_fan[n + 1] = shot_at + Vector2.from_angle(base - shot_half + 2.0 * shot_half * n / SEGMENTS) * shot_range
	draw_colored_polygon(_fan, Color(ICE, 0.22 * fade))
	_lines.resize(TICKS * 2 + 2)
	_colors.resize(TICKS + 1)
	var tick_color := Color(ICE.lightened(0.4), 0.8 * fade)
	for n in TICKS:
		var along := Vector2.from_angle(base - shot_half + 2.0 * shot_half * n / (TICKS - 1))
		_lines[n * 2] = shot_at + along * shot_range * 0.86
		_lines[n * 2 + 1] = shot_at + along * shot_range
		_colors[n] = tick_color
	# Zeiger: streicht von links nach rechts durch den Kegel
	var sweep := Vector2.from_angle(base - shot_half + 2.0 * shot_half * clampf(shot_age / (SHOW * 0.7), 0.0, 1.0))
	_lines[TICKS * 2] = shot_at
	_lines[TICKS * 2 + 1] = shot_at + sweep * shot_range * 0.8
	_colors[TICKS] = Color(HAND, HAND.a * fade)
	draw_multiline_colors(_lines, _colors, 1.5)
