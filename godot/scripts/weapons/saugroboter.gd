class_name Saugroboter
extends Weapon
## Saugroboter (Ben, Facility-Manager): der erste Begleiter, der selbst kämpft. Ein runder Saugroboter fährt von allein
## herum: Er sucht sich an der Leine die dichteste Gruppe Finance Bros, vor allem die, die Ben nahe sind (Gewicht je
## Richtung wie Weapon.crowd_direction, aber vom Roboter aus), darin den nächsten noch nicht gerammten Gegner (wer vorn
## liegt, zählt näher, AHEAD), und fährt in Bögen hin (höchstens TURN je Sekunde Drehung), bis er ihn erwischt (oder nach
## CHASE aufgibt). Bens eigene Bewegung fährt er mit (CARRY): Ben läuft fast so schnell, wie der Roboter fährt, sonst
## hinge er immer hinter ihm und rammte nur, was hinterherläuft. Wen er berührt, den rammt er:
## Schaden über Enemies.hit mit Sperrzeit LOCK (je Gegner höchstens knapp 3 Hz, auch bei mehreren Robotern, sie teilen sich
## die Quelle), kurz gebremst nach jedem Stoß (BUMP). Liegende Tokens (und NFTs) unter ihm fliegen zu Ben wie beim Magneten,
## nur entlang seiner Bahn (Pickups.sweep). Ohne Gegner in Reichweite holt er den nächsten Token oder dreht Runden um Ben.
## Er bleibt an der Leine: nie weiter als LEASH von Ben (Ziele werden auf den Kreis geholt, wer draußen ist, fährt zurück;
## ist Ben weit weg, etwa nach einem Sprung der Karte, oder liegt draußen eine Wand zwischen ihnen, steht er wieder neben
## ihm). An Hindernissen und Wänden prallt er ab (Obstacles.push_out, Abprall an der Kante), um Möbel fährt er herum
## (Obstacles.detour). Mehrere Roboter halten Abstand voneinander, ohne einander in Möbel zu schieben. Stufen: Schaden,
## Tempo (Projektiltempo), Größe (Fläche: Körper und Saugbreite); Gegenstände wie sonst (Zweiter Monitor ein Roboter mehr,
## Admin-Rechte Schaden, RAM-Upgrade größer). Abklingzeit und Dauer ändern nichts.
##
## Mit dem WLAN-Repeater wird daraus die Saugflotte: drei Roboter (weiß, mit Funklicht), schneller, größer, härter.
##
## Lesbarkeit: Der Roboter ist ein Bild aus items.png (graphitgrau mit grüner Lampe, die Flotte weiß mit blauer), davor
## dreht sich langsam die Seitenbürste (unter 3 Hz), dahinter liegt eine kurze helle Spur (frisch gesaugt). Kein Blinken.
## Spur in einem draw_multiline_colors am Boden, Roboter auf einem einmal angelegten Kindknoten über den Figuren (Bürsten in
## einem zweiten draw_multiline_colors); keine Knoten je Bild.
##
## Bewegung ohne Zufall (kein game.rng außer Bens Sprüchen): Ziel, Lenkung, Abprall und Leine hängen nur von der Lage ab.
## Online-Koop: Der Server fährt, trifft und saugt; die Lage der Roboter geht mit dem Spielstand (KoopSnapshot, wie die
## Bewertung der Risikomatrix), Gäste gleiten dorthin (take, wie Gegner im Abbild), ohne selbst zu rechnen.

## Endwerte nach Waffenlabor und Bots (docs/balancing.md, „Ben und der Saugroboter“)
const BASE := {"damage": 22.0, "amount": 1, "area": 1.0, "speed": 1.0, "knock": 10.0}
const UPGRADES := [{"damage": 6.0}, {"speed": 0.15}, {"area": 0.25}, {"damage": 7.0}, {"speed": 0.15}, {"area": 0.25},
	{"damage": 10.0, "speed": 0.1}]
const EVOLVED := {"damage": 55.0, "amount": 3, "area": 1.7, "speed": 1.5, "knock": 12.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Roboter", "Roboter", "robot", "robots", "robot", "robots", "台机器人", "台机器人", "robô", "robôs", "ロボット", "ロボット"]
## Körperradius (Pixel, mal Fläche), Tempo (Pixel je Sekunde, mal Projektiltempo), höchste Drehung (Bogenmaß je Sekunde,
## mal Projektiltempo: Wendekreis DRIVE / TURN = 12,5 Pixel, eng genug, um im Gedränge gleich den nächsten zu erwischen)
const BODY := 8.0
const DRIVE := 100.0
const TURN := 8.0
## Leine: so weit höchstens von Ben; weiter als FAR (Sprung, Karte ohne Ränder) steht er sofort wieder neben ihm
const LEASH := 110.0
const FAR := 300.0
## So viel von Bens eigener Bewegung fährt jeder Roboter mit (er fährt um Ben herum, nicht hinter ihm her: Ben läuft
## fast so schnell, wie der Roboter fährt, und sonst rammte er nur, was hinter Ben herläuft)
const CARRY := 1.0
## Gewicht eines Gegners beim Zielen: 1, dazu bis NEAR_BEN, je näher er Ben ist, und bis 1, je näher er dem Roboter ist
## (innerhalb LOOK); so oft sucht er ein neues Ziel
const NEAR_BEN := 3.0
const LOOK := 120.0
const RETARGET := 0.4
## Beim Wählen des nächsten Gegners: wer hinter dem Roboter liegt, zählt bis zu 1 + AHEAD-mal so weit weg
const AHEAD := 1.5
## So lange höchstens hinter einem Gegner her (Sekunden), dann ein neues Ziel; wen er so aufgab, den lässt er GIVE_UP
## Sekunden lang aus (sonst wählte er gleich wieder denselben, etwa hinter einem Möbel)
const CHASE := 2.0
const GIVE_UP := 3.0
## Sperrzeit je Gegner (über 1/3 s: Getroffene blitzen höchstens knapp 3-mal je Sekunde), nach einem Stoß so lange gebremst
const LOCK := 0.34
const BUMP := 0.15
const BUMP_SLOW := 0.5
## Saugbreite über den Körper hinaus, so oft wird gesaugt
const SUCK := 6.0
const SUCK_EVERY := 0.1
## Ohne Ziel: Runden um Ben in diesem Abstand und Tempo (Bogenmaß je Sekunde)
const IDLE := 34.0
const IDLE_SPIN := 0.9
## Roboter halten so viele Körperradien Abstand voneinander
const APART := 2.4
## Höchstens so viele Roboter (Ringpuffer der Spur je Roboter)
const MAX_BOTS := 8
const TRAIL := 8
const TRAIL_EVERY := 0.06
## Gezeichnet so weit unter der Lage (Lage ist die Körpermitte wie bei Figuren, der Roboter fährt am Boden)
const DRAW_DOWN := 8.0
## Seitenbürste: Drehung (Bogenmaß je Sekunde; drei Borsten, unter 3 Hz an einer Stelle)
const BRUSH_SPIN := 5.0
## Staubsauger-Geräusch: beim ersten Losfahren und nach einem großen Happen Tokens (ab SOUND_TOKENS), höchstens alle
## SOUND_EVERY Sekunden, leise und hoch (ein kleiner Sauger)
const SOUND_TOKENS := 6
const SOUND_EVERY := 30.0
## Grün wie die Lampe des Roboters; die Flotte in Funkblau
const GREEN := Color(0.44, 0.88, 0.54)
const FLEET := Color(0.37, 0.83, 1.0)
## Was Ben ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt FLEET_START)
const START := "Saugroboter läuft!"
const FLEET_START := "Die Flotte ist unterwegs!"
const LINES := ["Wer hat hier wieder Krümel liegen lassen?", "Dafür gibt es ein Ticket.", "Der fährt nach Plan.",
	"Bitte nicht auf den Roboter treten."]

## Roboter: Lage, Richtung (Bogenmaß), Ziel, Bremse nach einem Stoß; belegt sind die ersten bots
var bot_x := PackedFloat32Array()
var bot_y := PackedFloat32Array()
var bot_dir := PackedFloat32Array()
var goal_x := PackedFloat32Array()
var goal_y := PackedFloat32Array()
## Gegner, den Roboter k gerade anfährt (Platz in Enemies, −1: keiner, dann goal_x/goal_y)
var prey := PackedInt32Array()
## Wie lange Roboter k ihn schon verfolgt (nach CHASE gibt er auf, etwa hinter einem Möbel)
var chase := PackedFloat32Array()
## Zuletzt aufgegebener Gegner je Roboter (Platz, −1: keiner) und bis wann er ausgelassen wird (GIVE_UP)
var quit_slot := PackedInt32Array()
var quit_until := PackedFloat32Array()
var bump := PackedFloat32Array()
var bots := 0
## Spur je Roboter (Ringpuffer zu TRAIL Punkten, MAX_BOTS × TRAIL), nächster Platz, Füllstand
var trail_x := PackedFloat32Array()
var trail_y := PackedFloat32Array()
var trail_next := PackedInt32Array()
var trail_fill := PackedInt32Array()
var trail_timer := 0.0
## Abbild (Online-Koop): Lage und Richtung vom Server, zu denen die Roboter gleiten
var seen_x := PackedFloat32Array()
var seen_y := PackedFloat32Array()
var seen_dir := PackedFloat32Array()
var seen := 0
## Tests und Figurenfoto: Stöße und eingesaugte Tokens in dieser Runde
var rams := 0
var sucked := 0
var retarget := 0.0
## Je Schritt darf nur ein Roboter nach erwischter Beute sofort neu zielen, die anderen beim nächsten RETARGET (die volle
## Suche über alle Gegner an der Leine bleibt so begrenzt; Codex 08.12.2026)
var quick_aim := true
## Wo Ben im letzten Schritt stand und wie weit er seitdem lief (die Roboter fahren um ihn herum, CARRY)
var last_holder := Vector2.INF
var carry := Vector2.ZERO
var suck_timer := 0.0
var sound_at := -99.0
var talk := 4.0
var said_start := false
## Die Roboter über den Figuren (die Spur liegt am Boden darunter): ein Kindknoten, einmal angelegt
var top := Node2D.new()
var _weight := PackedFloat32Array()
var _sum_x := PackedFloat32Array()
var _sum_y := PackedFloat32Array()
## Beim Zielen je Richtung der nächste angreifbare Gegner (Abstand mit AHEAD, Platz)
var _near := PackedFloat32Array()
var _pick := PackedInt32Array()
var _points := PackedFloat32Array()
var _lines := PackedVector2Array()
var _colors := PackedColorArray()


func _init() -> void:
	ground = true
	# Am Boden (Game.under, z −5) plus 10: über den Gegnern, unter den Schadenszahlen
	top.z_index = 10
	add_child(top)
	top.draw.connect(_draw_bots)
	for array in [bot_x, bot_y, bot_dir, goal_x, goal_y, bump, seen_x, seen_y, seen_dir]:
		array.resize(MAX_BOTS)
	prey.resize(MAX_BOTS)
	chase.resize(MAX_BOTS)
	prey.fill(-1)
	quit_slot.resize(MAX_BOTS)
	quit_slot.fill(-1)
	quit_until.resize(MAX_BOTS)
	trail_x.resize(MAX_BOTS * TRAIL)
	trail_y.resize(MAX_BOTS * TRAIL)
	trail_next.resize(MAX_BOTS)
	trail_fill.resize(MAX_BOTS)
	_weight.resize(AIM_SECTORS)
	_sum_x.resize(AIM_SECTORS)
	_sum_y.resize(AIM_SECTORS)
	_near.resize(AIM_SECTORS)
	_pick.resize(AIM_SECTORS)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Körperradius eines Roboters (Pixel).
func radius() -> float:
	return BODY * area()


## Tempo eines Roboters (Pixel je Sekunde).
func drive() -> float:
	return DRIVE * speed()


## Wie viele Roboter fahren (Zweiter Monitor einer mehr).
func count() -> int:
	return clampi(amount(), 1, MAX_BOTS)


func update(dt: float) -> void:
	if game.replica:
		_glide(dt)
	else:
		_fleet()
		var p := holder.position
		carry = Vector2.ZERO if last_holder == Vector2.INF or p.distance_to(last_holder) > FAR * 0.25 else (p - last_holder) * CARRY
		last_holder = p
		retarget -= dt
		quick_aim = true
		var aim := retarget <= 0.0
		if aim:
			retarget = RETARGET
		for k in bots:
			# Wer einen Gegner verfolgt, bleibt an ihm dran (bis zum Stoß, sonst wechselt er ständig hin und her)
			chase[k] += dt
			if aim and (prey[k] < 0 or chase[k] > CHASE):
				# Nach CHASE nicht erwischt (hinter einer Wand, einem Möbel): diesen eine Weile auslassen (Befund von Codex)
				if prey[k] >= 0:
					quit_slot[k] = prey[k]
					quit_until[k] = game.time + GIVE_UP
				_aim(k)
			_drive(k, dt)
		_apart()
		suck_timer -= dt
		if suck_timer <= 0.0:
			suck_timer = SUCK_EVERY
			_suck()
		_chat(dt)
	_track(dt)
	queue_redraw()
	top.queue_redraw()


## So viele Roboter wie amount(): neue starten neben Ben (im Kreis verteilt), überzählige fahren heim.
func _fleet() -> void:
	var want := count()
	if bots == want:
		return
	var p := holder.position
	while bots < want:
		var k := bots
		var at := p + Vector2.from_angle(TAU * k / float(want) + 0.6) * (Player.RADIUS + radius() + 4.0)
		# Neben einer dünnen Wand läge der Platz sonst schon dahinter (wie _home; Codex 08.12.2026)
		var walls := game.walls
		if walls != null and walls.active() and not walls.clear(p, at, Walls.WALK):
			at = p
		at = _free_at(at)
		bot_x[k] = at.x
		bot_y[k] = at.y
		bot_dir[k] = TAU * k / float(want) + 0.6
		goal_x[k] = at.x
		goal_y[k] = at.y
		prey[k] = -1
		quit_slot[k] = -1
		bump[k] = 0.0
		trail_next[k] = 0
		trail_fill[k] = 0
		bots += 1
	bots = want
	retarget = 0.0
	if not game.replica and game.time - sound_at >= SOUND_EVERY:
		sound_at = game.time
		Sfx.play("staubsauger", 1.6, -12.0)


## Ein Platz ohne Hindernis nahe at.
func _free_at(at: Vector2) -> Vector2:
	if game.obstacles == null:
		return at
	return game.obstacles.push_out(at.x, at.y, radius())


## Neues Ziel für Roboter k: die dichteste Gruppe an der Leine, vor allem nah an Ben, sonst der nächste Token an der Leine,
## sonst eine Runde um Ben. Ziele außerhalb der Leine holt er auf ihren Rand. Es zählt nur, wen er erreichen und treffen
## kann: nicht hinter einer Wand (Walls.clear, wie Weapon.crowd_direction), nicht auf der anderen Ebene des Reality Shift
## (Enemies.phased) und nicht der eben aufgegebene (GIVE_UP; alles Befunde von Codex). Ein Durchgang über die Gegner:
## Gewicht je Richtung und darin gleich der nächste noch nicht gerammte.
func _aim(k: int) -> void:
	var enemies := game.enemies
	var mx := bot_x[k]
	var my := bot_y[k]
	var me := Vector2(mx, my)
	var p := holder.position
	var reach := LEASH + radius()
	var found := enemies.query_circle(p.x, p.y, reach, false)
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer()
	var skip := quit_slot[k] if quit_until[k] > game.time else -1
	var now := game.time
	var src := source
	# Blickrichtung einmal je Suche: wer vorn liegt, zählt näher (er muss nicht erst wenden)
	var fx := cos(bot_dir[k])
	var fy := sin(bot_dir[k])
	_weight.fill(0.0)
	_sum_x.fill(0.0)
	_sum_y.fill(0.0)
	_near.fill(INF)
	_pick.fill(-1)
	var any := false
	for slot in found:
		if slot == skip or (layer >= 0 and enemies.phased(slot, layer)):
			continue
		var ex := enemies.px[slot]
		var ey := enemies.py[slot]
		if walled and not walls.clear(me, Vector2(ex, ey), Walls.WALK):
			continue
		var ox := ex - mx
		var oy := ey - my
		var d := sqrt(ox * ox + oy * oy)
		# Wer Ben nahe ist, zählt am meisten (er verteidigt Ben), wer dem Roboter nahe ist, etwas mehr
		var bx := ex - p.x
		var by := ey - p.y
		var to_ben := sqrt(bx * bx + by * by)
		var w := 1.0 + (1.0 - minf(to_ben, reach) / reach) * NEAR_BEN + (1.0 - minf(d, LOOK) / LOOK)
		var s := posmod(roundi(atan2(oy, ox) / TAU * AIM_SECTORS), AIM_SECTORS) if d > 0.5 else 0
		_weight[s] += w
		_sum_x[s] += ox * w
		_sum_y[s] += oy * w
		any = true
		# Angefahren wird später ein bestimmter Gegner der Gruppe: der nächste, den er gerade nicht schon gerammt hat (sonst
		# zielt er auf die Mitte zwischen ihnen und fährt oft ins Leere); Abstand mal bis zu 1 + AHEAD, wenn er hinten liegt
		if enemies.immune[slot * Enemies.SOURCES + src] > now:
			continue
		var lead := d
		if d > 0.5:
			lead *= 1.0 + AHEAD * 0.5 * (1.0 - (ox * fx + oy * fy) / d)
		if lead < _near[s]:
			_near[s] = lead
			_pick[s] = slot
	var goal := Vector2.INF
	prey[k] = -1
	chase[k] = 0.0
	if any:
		var best := -1
		var best_score := 0.0
		for s in AIM_SECTORS:
			var score := _weight[s] + 0.5 * (_weight[(s + 1) % AIM_SECTORS] + _weight[(s + AIM_SECTORS - 1) % AIM_SECTORS])
			if score > best_score:
				best_score = score
				best = s
		if best >= 0:
			var left := (best + AIM_SECTORS - 1) % AIM_SECTORS
			var right := (best + 1) % AIM_SECTORS
			var w := _weight[best] + _weight[left] + _weight[right]
			goal = me + Vector2(_sum_x[best] + _sum_x[left] + _sum_x[right], _sum_y[best] + _sum_y[left] + _sum_y[right]) / w
			# Er verfolgt ihn bis zum Stoß (_drive)
			var nearest := _near[best]
			prey[k] = _pick[best]
			if _near[left] < nearest:
				nearest = _near[left]
				prey[k] = _pick[left]
			if _near[right] < nearest:
				prey[k] = _pick[right]
	if goal == Vector2.INF:
		var token := game.pickups.nearest_token(p.x, p.y, LEASH)
		if token >= 0:
			var spot := Vector2(game.pickups.px[token], game.pickups.py[token])
			if not walled or walls.clear(me, spot, Walls.WALK):
				goal = spot
	if goal == Vector2.INF:
		goal = p + Vector2.from_angle(game.time * IDLE_SPIN + TAU * k / float(maxi(1, bots))) * IDLE
	var off := goal - p
	if off.length() > LEASH:
		goal = p + off.normalized() * LEASH
	goal_x[k] = goal.x
	goal_y[k] = goal.y


## Roboter k einen Schritt fahren: zum Ziel lenken (höchstens TURN je Sekunde), um Möbel herum, an Hindernissen abprallen,
## unterwegs rammen.
func _drive(k: int, dt: float) -> void:
	var p := holder.position
	var at := Vector2(bot_x[k], bot_y[k])
	var r := radius()
	if at.distance_to(p) > FAR:
		_home(k)
		return
	var goal := Vector2(goal_x[k], goal_y[k])
	var slot := prey[k]
	if slot >= 0:
		var enemies := game.enemies
		var there := Vector2(enemies.px[slot], enemies.py[slot])
		var layer := game.bosses.shift_layer()
		if enemies.state[slot] != Enemies.ALIVE or there.distance_to(p) > LEASH + r + enemies.radius[slot] \
				or (layer >= 0 and enemies.phased(slot, layer)) or enemies.is_turned(slot):
			# Erledigt, aus der Reichweite, nach einem Ebenenwechsel nicht mehr zu treffen oder inzwischen abgeworben (Jannik,
			# Review PR #63): gleich ein neues Ziel
			prey[k] = -1
			_aim(k)
			goal = Vector2(goal_x[k], goal_y[k])
		else:
			goal = there
	# An der Leine: wer draußen ist, fährt zu Ben zurück
	if at.distance_to(p) > LEASH:
		goal = p
	var heading := bot_dir[k]
	var off := goal - at
	if off.length() > 2.0:
		var want := off.angle()
		# Drehung wächst mit dem Tempo: gleicher Wendekreis auf jeder Stufe (sonst schießt ein schneller Roboter übers Ziel)
		var turn := TURN * speed() * dt
		heading += clampf(angle_difference(heading, want), -turn, turn)
	var dir := Vector2.from_angle(heading)
	if game.obstacles != null and game.obstacles.active():
		var around := game.obstacles.detour(at, goal, dir, r)
		if around != dir:
			dir = around.normalized()
			heading = dir.angle()
	bump[k] = maxf(0.0, bump[k] - dt)
	var pace := drive() * (BUMP_SLOW if bump[k] > 0.0 else 1.0)
	var to := at + carry + dir * pace * dt
	if game.obstacles != null and game.obstacles.active():
		var pushed := game.obstacles.push_out(to.x, to.y, r)
		var normal := pushed - to
		if normal.length() > 0.01:
			# Abprall: die Richtung an der Kante spiegeln (wie ein Saugroboter, der anstößt und abdreht)
			var n := normal.normalized()
			if dir.dot(n) < 0.0:
				dir = dir.bounce(n)
				heading = dir.angle()
			to = pushed
	# Draußen und der Weg zu Ben durch eine Wand versperrt (Ben lief weiter): nicht bis FAR jenseits der Wand hängen,
	# sondern gleich wieder neben Ben (Befund von Codex)
	var walls := game.walls
	if to.distance_squared_to(p) > LEASH * LEASH and walls != null and walls.active() \
			and not walls.clear(to, p, Walls.WALK):
		_home(k)
		return
	_ram(k, at, to, r)
	bot_x[k] = to.x
	bot_y[k] = to.y
	bot_dir[k] = wrapf(heading, -PI, PI)


## Roboter k wieder neben Ben (hinter ihm, von der Fahrtrichtung aus; liegt dort eine Wand zwischen ihnen, auf Bens Platz,
## von dem ihn das Hinausschieben freistellt), Spur neu, alle zielen neu.
func _home(k: int) -> void:
	var p := holder.position
	var at := p + Vector2.from_angle(bot_dir[k] + PI) * (Player.RADIUS + radius() + 4.0)
	var walls := game.walls
	if walls != null and walls.active() and not walls.clear(p, at, Walls.WALK):
		at = p
	at = _free_at(at)
	bot_x[k] = at.x
	bot_y[k] = at.y
	prey[k] = -1
	trail_fill[k] = 0
	retarget = 0.0


## Rammen: jeder Gegner, den der Körper auf der Strecke berührt (Weapon.swept_hits), Sperrzeit LOCK.
func _ram(k: int, from: Vector2, to: Vector2, r: float) -> void:
	var enemies := game.enemies
	var hits := swept_hits(from, to, r)
	var hurt := damage()
	var push := knock()
	# Rückstoß immer von Ben weg (kommt der Roboter von außen, schöbe er die Gegner sonst auf Ben zu)
	var p := holder.position
	var caught := false
	for n in hits:
		var slot := swept_slots[n]
		if enemies.hit(slot, hurt, source, p.x, p.y, push, LOCK):
			rams += 1
			bump[k] = BUMP
			caught = caught or slot == prey[k]
	# Die Beute erwischt: gleich die nächste (die eben Gerammten nicht, Sperrzeit), höchstens einer je Schritt; die anderen
	# fahren weiter zur alten Stelle in der Horde und zielen beim nächsten RETARGET
	if caught:
		if quick_aim:
			quick_aim = false
			_aim(k)
		else:
			prey[k] = -1


## Roboter schieben sich auseinander, damit sie nicht aufeinander fahren.
func _apart() -> void:
	if bots < 2:
		return
	var gap := radius() * APART
	var moved := false
	for a in bots:
		for b in range(a + 1, bots):
			var ox := bot_x[b] - bot_x[a]
			var oy := bot_y[b] - bot_y[a]
			var d := sqrt(ox * ox + oy * oy)
			if d >= gap:
				continue
			var nx := 1.0 if d < 0.01 else ox / d
			var ny := 0.0 if d < 0.01 else oy / d
			var push := (gap - d) * 0.5
			bot_x[a] -= nx * push
			bot_y[a] -= ny * push
			bot_x[b] += nx * push
			bot_y[b] += ny * push
			moved = true
	# Wer dabei in ein Hindernis oder eine Wand geschoben wurde (etwa der vordere an einer Rackkante), kommt wieder heraus:
	# gerammt, gesaugt, gezeichnet und übertragen wird diese Lage (Befund von Codex)
	if moved and game.obstacles != null and game.obstacles.active():
		var r := radius()
		for k in bots:
			var at := game.obstacles.push_out(bot_x[k], bot_y[k], r)
			bot_x[k] = at.x
			bot_y[k] = at.y


## Was unter den Robotern liegt, fliegt zu Ben (Tokens und NFTs, wie beim Magneten).
func _suck() -> void:
	if holder.downed:
		return
	_points.resize(bots * 2)
	for k in bots:
		_points[k * 2] = bot_x[k]
		_points[k * 2 + 1] = bot_y[k] + DRAW_DOWN * 0.5
	var got := game.pickups.sweep(_points, radius() + SUCK, holder)
	sucked += got
	if got >= SOUND_TOKENS and game.time - sound_at >= SOUND_EVERY:
		sound_at = game.time
		Sfx.play("staubsauger", 1.8, -14.0)


## Abbild: Lage vom Server (take); die Roboter gleiten dorthin wie Gegner im Abbild.
func _glide(dt: float) -> void:
	if seen != bots:
		for k in range(bots, seen):
			bot_x[k] = seen_x[k]
			bot_y[k] = seen_y[k]
			bot_dir[k] = seen_dir[k]
			trail_fill[k] = 0
		bots = seen
	var blend := 1.0 - exp(-14.0 * dt)
	for k in bots:
		var ox := seen_x[k] - bot_x[k]
		var oy := seen_y[k] - bot_y[k]
		if ox * ox + oy * oy > 6400.0:
			bot_x[k] = seen_x[k]
			bot_y[k] = seen_y[k]
			trail_fill[k] = 0
		else:
			bot_x[k] += ox * blend
			bot_y[k] += oy * blend
		bot_dir[k] = lerp_angle(bot_dir[k], seen_dir[k], blend)


## Online-Koop: Lage und Richtung der Roboter aus dem Spielstand (KoopSnapshot).
func take(xs: PackedFloat32Array, ys: PackedFloat32Array, dirs: PackedFloat32Array) -> void:
	seen = mini(xs.size(), MAX_BOTS)
	for k in seen:
		seen_x[k] = xs[k]
		seen_y[k] = ys[k]
		seen_dir[k] = dirs[k]


## Spur: alle TRAIL_EVERY Sekunden ein Punkt je Roboter.
func _track(dt: float) -> void:
	trail_timer -= dt
	if trail_timer > 0.0:
		return
	trail_timer = TRAIL_EVERY
	for k in bots:
		var at := k * TRAIL + trail_next[k]
		trail_x[at] = bot_x[k]
		trail_y[at] = bot_y[k] + DRAW_DOWN
		trail_next[k] = (trail_next[k] + 1) % TRAIL
		trail_fill[k] = mini(trail_fill[k] + 1, TRAIL)


## Ab und zu ein Spruch über Ben. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := FLEET_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), (FLEET if evolved else GREEN).lightened(0.35))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Spur am Boden: frisch gesaugte helle Streifen, hinten blasser.
func _draw() -> void:
	if bots == 0:
		return
	_lines.resize(0)
	_colors.resize(0)
	var tint := FLEET if evolved else GREEN
	for k in bots:
		var fill := trail_fill[k]
		if fill < 2:
			continue
		var newest := (trail_next[k] + TRAIL - 1) % TRAIL
		var last := Vector2(bot_x[k], bot_y[k] + DRAW_DOWN)
		for n in fill - 1:
			var at := k * TRAIL + (newest - n + TRAIL) % TRAIL
			var point := Vector2(trail_x[at], trail_y[at])
			if point.distance_squared_to(last) < 900.0:
				_lines.append(last)
				_lines.append(point)
				_colors.append(Color(tint.lightened(0.5), 0.16 * (1.0 - float(n) / TRAIL)))
			last = point
	if not _lines.is_empty():
		draw_multiline_colors(_lines, _colors, radius() * 1.4)


## Die Roboter (auf top): Schatten, Bild, davor die Seitenbürste.
func _draw_bots() -> void:
	if bots == 0:
		return
	var r := radius()
	var items := Art.ITEMS
	var body := Art.item_rect("saugflotte" if evolved else "saugroboter")
	# Das Bild (13 Pixel) liegt mitten in einer Zelle zu 16: so groß, dass der Roboter selbst 2r + 2 breit ist
	var half := (r + 1.0) * 16.0 / 13.0
	for k in bots:
		var c := Vector2(bot_x[k], bot_y[k] + DRAW_DOWN)
		top.draw_texture_rect_region(items, Rect2(c.x - half, c.y - half, half * 2.0, half * 2.0), body)
	# Seitenbürsten: drei Borsten vorn rechts, drehen sich langsam
	_lines.resize(0)
	_colors.resize(0)
	var bristle := Color(0.95, 0.95, 0.9, 0.85)
	for k in bots:
		var dir := Vector2.from_angle(bot_dir[k])
		var c := Vector2(bot_x[k], bot_y[k] + DRAW_DOWN)
		var hub := c + dir * r * 0.8 + dir.orthogonal() * r * 0.55
		var spin := game.time * BRUSH_SPIN + k * 1.3
		for n in 3:
			var arm := Vector2.from_angle(spin + TAU * n / 3.0) * maxf(3.0, r * 0.45)
			_lines.append(hub)
			_lines.append(hub + arm)
			_colors.append(bristle)
	top.draw_multiline_colors(_lines, _colors, 1.0)
