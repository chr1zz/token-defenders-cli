class_name Phishing
extends Weapon
## Phishing-Mail (Domir, Information Security Consultant): ein Köder mit Markierung. Im Takt der Abklingzeit wirft Domir
## amount leuchtende Umschläge („Sie haben gewonnen!“) vor die nächste Gruppe (Weapon.crowd_direction, THROW Pixel weit,
## mehrere im Fächer). Ein gelandeter Umschlag liegt LIFE Sekunden und lockt: Finance Bros im Umkreis LURE (mal Fläche),
## die noch nicht geklickt haben, laufen zu ihm hin (Enemies.add_lure; Elite, Bosse und Formationen nicht). Wer ihn
## berührt, klickt: Er gilt duration Sekunden als kompromittiert (Enemies.phish, kleiner Angelhaken über dem Kopf, Hazards)
## und nimmt bonus mehr Schaden aus allen Quellen, auch von den Waffen der anderen im Koop (Enemies.hit). Die Mail selbst
## macht wenig Schaden (je Klick, höchstens einmal je LOCK): genug, dass Domir am Anfang allein Junior-Analysten und Finance
## Bros erledigt und aufsteigt (mit 2 kam er im Waffenlabor allein kaum über null). Bosse und Geräte werden nie
## kompromittiert. Stufen: mehr Umschläge, Bonus, Abklingzeit, Radius, Dauer; Gegenstände wie sonst (Zweiter Monitor ein
## Umschlag mehr, Tastatur Abklingzeit, RAM-Upgrade größerer Radius, Admin-Rechte nur der Schaden der Mail).
##
## Mit Admin-Rechten wird daraus Zero Day: Alles im Umkreis ZONE (mal Fläche) um Domir ist kompromittiert, solange es dort
## steht (und duration Sekunden danach), und fällt ein Kompromittierter, springt die Markierung wie ein Wurm auf bis zu
## WORM_SPREAD Nachbarn ohne Markierung in WORM_RANGE, höchstens WORM_HOPS Sprünge weit (Enemies.worm_*). Die Umschläge
## kommen weiter.
##
## Der Bonus wirkt zentral in Enemies.hit (Feld phished mit Ablaufzeit, kein Objekt je Gegner); der zusätzliche Schaden
## zählt für diese Waffe (Enemies.phish_source), nicht für die Waffe, die getroffen hat. Gezeichnet aus items.png
## (Umschlag, Schein; Tönung je Zeichenbefehl), der Ring von Zero Day und die Sprünge des Wurms je in einem Aufruf
## (draw_multiline), die Haken über allen Köpfen zeichnet Hazards in einem Durchgang.
##
## Online-Koop: Der Server rechnet Köder, Markierung, Bonus und Wurm; die Markierung kommt mit dem Spielstand zu den Gästen
## (Bit 64 im Verhalten, Enemies.act_code, KoopProtocol.REVISION 14), die Sprünge des Wurms als Nachricht „wurm“ (je
## Spielstand höchstens eine je Waffe mit allen Sprüngen seitdem, KoopRecorder; show_jumps). Gäste werfen die Umschläge nur
## fürs Auge mit (dieselben Regeln aus dem Abbild der Gegner), ohne zu markieren. Kein Zufall aus game.rng, nur die Sprüche
## (_chat).

## Werte vor der ersten Messung auf dem NUC (Waffenlabor mit --laufen und --mit, docs/balancing.md, „Domir und die
## Phishing-Mail“): als zweite Waffe neben dem LAN-Kabel auf Stufe 8 etwa so viel wie Tacker oder Laserpointer daneben
## Messung auf dem NUC (04.11.2026, Figuren-Matrix, Stand Nachrunde 0.26): Domir 50,2 % Feierabend, gepaart −1,8 Pp zum
## Mittel der 15 (−6,3 bis +2,3), im Ziel ±5; Werte deshalb unverändert
const BASE := {"damage": 8.0, "cooldown": 2.6, "amount": 1, "area": 1.0, "duration": 6.0, "bonus": 0.4}
const UPGRADES := [{"amount": 1}, {"bonus": 0.1}, {"cooldown": -0.3}, {"area": 0.25}, {"duration": 2.0}, {"amount": 1},
	{"bonus": 0.1, "area": 0.15}]
const EVOLVED := {"damage": 12.0, "cooldown": 2.0, "amount": 3, "area": 1.4, "duration": 10.0, "bonus": 0.6}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Umschlag", "Umschläge", "envelope", "envelopes", "sobre", "sobres", "封邮件", "封邮件", "envelope", "envelopes", "封筒", "封筒"]
## So weit fliegt ein Umschlag (Pixel) in Richtung der Gruppe; so weit sieht Domir nach einer Gruppe; Fächer mehrerer
const THROW := 56.0
const LOOK := 170.0
const SPREAD := 0.55
## Flugzeit, Liegezeit (Sekunden); Radius des Köders (mal Fläche) und des Umschlags selbst (Berührung)
const FLY := 0.3
const LIFE := 3.0
const LURE := 70.0
const TOUCH := 6.0
## Berührungen im festen Takt prüfen; dieselbe Mail trifft einen Gegner höchstens so oft (Sekunden)
const CHECK := 0.1
const LOCK := 1.0
## Ohne Gruppe in Sicht: so bald sieht er wieder nach
const RETRY := 0.2
## Höchstens so viele Umschläge zugleich (die ältesten gehen zuerst)
const MAX_ENVELOPES := 12
## Zero Day: Umkreis um Domir (mal Fläche), Wurm: Sprünge, Nachbarn je Sprung, Reichweite
const ZONE := 75.0
const WORM_HOPS := 3
const WORM_SPREAD := 2
const WORM_RANGE := 56.0
## Sprünge des Wurms zu sehen: höchstens so viele zugleich, so lange
const TRAILS := 24
const TRAIL_TIME := 0.35
## Striche im Ring von Zero Day
const RING_DASHES := 28
## Höchstens so viele Sprünge je Nachricht an die Gäste (je Spielstand)
const MAX_SENT := TRAILS
const GREEN := Color(0.35, 1.0, 0.55)
## Was Domir ab und zu sagt (der erste Spruch einer Runde ist START), was Kompromittierte sagen; so oft ruft der Köder
const START := "Ich klicke nie auf Links."
const LINES := ["Bitte erst den Absender prüfen.", "Zwei Faktoren, bitte.", "Das war nur eine Übung.",
	"Verdächtige Mails bitte melden."]
const VICTIM := "Aber die Mail sah echt aus!"
const BAIT := "Sie haben gewonnen!"
const BAIT_EVERY := 18.0

## Umschläge: Ziel, Abwurf (für den Flug), Alter; belegt sind die ersten envelopes
var env_x := PackedFloat32Array()
var env_y := PackedFloat32Array()
var env_ox := PackedFloat32Array()
var env_oy := PackedFloat32Array()
var env_age := PackedFloat32Array()
var envelopes := 0
var check := 0.0
## Sprünge des Wurms als Ringpuffer: von, nach, Alter
var trail_from := PackedVector2Array()
var trail_to := PackedVector2Array()
var trail_t := PackedFloat32Array()
var trail_next := 0
## Puffer fürs Zeichnen (wachsen nur, nicht je Bild neu)
var _lines := PackedVector2Array()
var _colors := PackedColorArray()
var talk := 2.0
var said_start := false
var victim_talk := 14.0
var bait_talk := 0.0
## Dreht den Ring von Zero Day
var spin := 0.0
## Nachricht „wurm“ an die Gäste, die noch im KoopRecorder wartet (Lage dort), Sprünge kommen dazu, bis sie hinaus ist
var _jumps_msg := {}
var _jumps_at := -1


func _init() -> void:
	env_x.resize(MAX_ENVELOPES)
	env_y.resize(MAX_ENVELOPES)
	env_ox.resize(MAX_ENVELOPES)
	env_oy.resize(MAX_ENVELOPES)
	env_age.resize(MAX_ENVELOPES)
	trail_from.resize(TRAILS)
	trail_to.resize(TRAILS)
	trail_t.resize(TRAILS)
	trail_t.fill(99.0)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Schadensbonus auf Kompromittierte (Anteil, 0,4 heißt +40 %).
func bonus() -> float:
	return float(stats.get("bonus", 0.4))


## Radius des Köders und von Zero Day (Pixel).
func lure() -> float:
	return LURE * area()


func zone() -> float:
	return ZONE * area()


func update(dt: float) -> void:
	var enemies := game.enemies
	var live := not game.replica
	if live:
		# Wer gerade kompromittiert ist, nimmt so viel mehr (der höchste Bonus zählt, auch mit zwei Domirs im Koop)
		if bonus() >= enemies.phish_bonus:
			enemies.phish_bonus = bonus()
			enemies.phish_source = source
		if evolved:
			enemies.worm_hops = WORM_HOPS
	timer -= dt
	if timer <= 0.0:
		var toward := crowd_direction(LOOK, 1.0)
		if toward == Vector2.ZERO:
			timer = RETRY
		else:
			timer = cooldown()
			_throw(toward)
	var reach := lure()
	var k := 0
	while k < envelopes:
		env_age[k] += dt
		if env_age[k] >= FLY + LIFE:
			_drop(k)
			continue
		# Gelandet: lockt (der Server läuft die Gegner, Gäste sehen sie im Abbild hinlaufen)
		if live and env_age[k] >= FLY:
			enemies.add_lure(env_x[k], env_y[k], reach)
		k += 1
	check -= dt
	if check <= 0.0:
		check += CHECK
		if live:
			_clicks()
			if evolved:
				_zone()
	if live and evolved:
		_worm()
	for n in TRAILS:
		if trail_t[n] < TRAIL_TIME:
			trail_t[n] += dt
	spin += dt
	_chat(dt)
	queue_redraw()


## Umschläge vor die Gruppe werfen, mehrere im Fächer.
func _throw(toward: Vector2) -> void:
	var count := maxi(1, amount())
	var from := holder.position
	var walls := game.walls
	for n in count:
		if envelopes == MAX_ENVELOPES:
			_drop(0)
		var dir := toward.rotated(SPREAD * (n - (count - 1) * 0.5))
		var at := from + dir * THROW
		# Mauern: Der Umschlag landet vor der Wand
		if walls != null and walls.active():
			var stop := walls.shot_stop(from, at)
			if stop <= 1.0:
				at = from.lerp(at, stop) - dir * 2.0
		env_x[envelopes] = at.x
		env_y[envelopes] = at.y
		env_ox[envelopes] = from.x
		env_oy[envelopes] = from.y - 6.0
		env_age[envelopes] = 0.0
		envelopes += 1
	Sfx.play("throw", 1.5, -10.0)


## Umschlag k weg (die anderen rücken nach, Reihenfolge bleibt).
func _drop(k: int) -> void:
	for n in range(k, envelopes - 1):
		env_x[n] = env_x[n + 1]
		env_y[n] = env_y[n + 1]
		env_ox[n] = env_ox[n + 1]
		env_oy[n] = env_oy[n + 1]
		env_age[n] = env_age[n + 1]
	envelopes -= 1


## Wer einen gelandeten Umschlag berührt, klickt: kompromittiert und ein kleiner Treffer (höchstens einmal je LOCK).
func _clicks() -> void:
	var enemies := game.enemies
	var until := game.time + duration()
	var hit_damage := damage()
	var clicked := false
	for k in envelopes:
		if env_age[k] < FLY:
			continue
		var x := env_x[k]
		var y := env_y[k]
		var here := false
		for slot in enemies.query_circle(x, y, TOUCH, false):
			if enemies.phish(slot, until, 0):
				here = true
			enemies.hit(slot, hit_damage, source, x, y, 0.0, LOCK)
		clicked = clicked or here
		if here and bait_talk <= game.time:
			bait_talk = game.time + BAIT_EVERY
			game.effects.text(x - 30.0, y - 16.0, Lang.t(BAIT), Color(1.0, 0.86, 0.35))
	if clicked:
		Sfx.play("ping", 1.8, -14.0)


## Zero Day: alles im Umkreis um Domir ist kompromittiert.
func _zone() -> void:
	var enemies := game.enemies
	var until := game.time + duration()
	var p := holder.position
	for slot in enemies.query_circle(p.x, p.y, zone(), false):
		enemies.phish(slot, until, 0)


## Zero Day: Fiel ein Kompromittierter (Enemies.kill merkt sich die Stelle), springt die Markierung auf die nächsten
## Nachbarn ohne Markierung.
func _worm() -> void:
	var enemies := game.enemies
	if enemies.worm_count == 0:
		return
	var now := game.time
	var until := now + duration()
	var walls := game.walls
	var walled := walls != null and walls.active()
	for w in enemies.worm_count:
		var from := Vector2(enemies.worm_x[w], enemies.worm_y[w])
		var hops := enemies.worm_gen[w]
		for n in WORM_SPREAD:
			var best := -1
			var best_d2 := INF
			for slot in enemies.query_circle(from.x, from.y, WORM_RANGE, false):
				if enemies.phished[slot] > now or not enemies.can_phish(slot):
					continue
				# Sprungkette: nur mit freier Sicht (Mauern)
				if walled and not walls.clear(from, Vector2(enemies.px[slot], enemies.py[slot]), Walls.SIGHT):
					continue
				var d2 := from.distance_squared_to(Vector2(enemies.px[slot], enemies.py[slot]))
				if d2 < best_d2:
					best_d2 = d2
					best = slot
			if best < 0:
				break
			enemies.phish(best, until, hops)
			var to := Vector2(enemies.px[best], enemies.py[best])
			_trail(from, to)
			_send_jump(from, to)
	enemies.worm_count = 0


## Ein Sprung des Wurms zu sehen (grüne Linie, verblasst).
func _trail(from: Vector2, to: Vector2) -> void:
	trail_from[trail_next] = from
	trail_to[trail_next] = to
	trail_t[trail_next] = 0.0
	trail_next = (trail_next + 1) % TRAILS


## Online (Koop-Server): den Sprung den Gästen mitschicken. Alle Sprünge bis zum nächsten Spielstand in einer Nachricht
## (die noch wartende wird ergänzt, der KoopRecorder leert seine Liste mit jedem Stand), ganze Pixel.
func _send_jump(from: Vector2, to: Vector2) -> void:
	var recorder := game.recorder
	if recorder == null:
		return
	if _jumps_at < 0 or _jumps_at >= recorder.messages.size() or not is_same(recorder.messages[_jumps_at], _jumps_msg):
		_jumps_msg = {"t": "wurm", "p": []}
		_jumps_at = recorder.messages.size()
		recorder.message(_jumps_msg)
	var points: Array = _jumps_msg["p"]
	if points.size() < MAX_SENT * 4:
		points.append_array([roundi(from.x), roundi(from.y), roundi(to.x), roundi(to.y)])


## Beim Gast (KoopClient, Nachricht „wurm“): die Sprünge vom Server zeigen, an der ersten Phishing-Mail im Abbild, deren
## Figur steht (nur deren Waffen laufen dort weiter und verblassen die Linien; nur fürs Auge). Je vier Zahlen: von x, von y,
## nach x, nach y; was keine Zahl ist, wird übergangen.
static func show_jumps(game: Game, points: Array) -> void:
	var mail: Phishing = null
	for figure in game.players:
		if figure.downed:
			continue
		for weapon in figure.inventory.weapons:
			if weapon is Phishing:
				mail = weapon as Phishing
				break
		if mail != null:
			break
	if mail == null:
		return
	for k in range(0, mini(points.size(), MAX_SENT * 4) - 3, 4):
		var numbers := true
		for n in 4:
			var value: Variant = points[k + n]
			numbers = numbers and (value is float or value is int) and is_finite(float(value))
		if numbers:
			mail._trail(Vector2(float(points[k]), float(points[k + 1])), Vector2(float(points[k + 2]), float(points[k + 3])))


## Ab und zu ein Spruch: Domir (zuerst „Ich klicke nie auf Links.“, wenn er es selbst ist), und ein Kompromittierter, der es
## nicht fassen kann (Sprechblase wie bei allen Finance Bros, Effects.say). Nur im Spiel selbst: Gäste bekommen den Text
## über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		# Der erste Spruch ohne Zufall (wer nur Umschläge wirft, zieht keinen)
		if not said_start:
			said_start = true
			talk = 40.0
			if holder.hero.get("id", "") == "domir":
				game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(START), Color(0.7, 0.95, 0.75))
		else:
			talk = game.rng.randf_range(35.0, 55.0)
			var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
			game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(0.7, 0.95, 0.75))
	victim_talk -= dt
	if victim_talk <= 0.0:
		var enemies := game.enemies
		victim_talk = 4.0
		if enemies.phish_live <= game.time or enemies.high == 0:
			return
		# Ein Kompromittierter ab einem zufälligen Platz (nur für den Spruch)
		var start := game.rng.randi() % enemies.high
		for n in enemies.high:
			var slot := (start + n) % enemies.high
			if enemies.state[slot] == Enemies.ALIVE and enemies.phished[slot] > game.time:
				victim_talk = game.rng.randf_range(20.0, 32.0)
				game.effects.say(slot, Lang.t(VICTIM))
				return


func _draw() -> void:
	var items := Art.ITEMS
	var glow := Art.item_rect("umschlag_schein")
	var mail := Art.item_rect("umschlag")
	var t := game.time
	for k in envelopes:
		var age := env_age[k]
		var at := Vector2(env_x[k], env_y[k])
		if age < FLY:
			# Im Flug: im Bogen vom Abwurf zum Ziel, kreiselnd
			var u := age / FLY
			at = Vector2(env_ox[k], env_oy[k]).lerp(at, u) + Vector2(0.0, -16.0 * sin(PI * u))
			draw_set_transform(at, u * TAU, Vector2.ONE)
			draw_texture_rect_region(items, Rect2(-8, -8, 16, 16), mail)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		# Gelandet: Schein pulsiert (weit unter 3 Hz), der Umschlag wippt; die letzte halbe Sekunde verblasst er
		var fade := clampf((FLY + LIFE - age) / 0.5, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(t * TAU * 1.2 + k)
		var half := 13.0 + 4.0 * pulse
		draw_texture_rect_region(items, Rect2(at.x - half, at.y - half, half * 2.0, half * 2.0), glow,
			Color(1.0, 1.0, 1.0, (0.45 + 0.35 * pulse) * fade))
		var bob := -2.0 * absf(sin(t * 3.0 + k))
		draw_texture_rect_region(items, Rect2(at.x - 8.0, at.y - 8.0 + bob, 16.0, 16.0), mail, Color(1.0, 1.0, 1.0, fade))
	# Ring von Zero Day und Sprünge des Wurms: Striche in einem Aufruf. Die Puffer bekommen genau die nötige Größe (resize auf
	# eine ähnliche Größe legt nichts neu an, clear gäbe den Speicher jedes Bild frei)
	var dashes := RING_DASHES if evolved else 0
	var jumps := 0
	for n in TRAILS:
		if trail_t[n] < TRAIL_TIME:
			jumps += 1
	var count := dashes + jumps
	if count == 0:
		return
	_lines.resize(count * 2)
	_colors.resize(count)
	var seg := 0
	if evolved:
		# Zero Day: gestrichelter grüner Ring um Domir, dreht langsam
		var r := zone()
		var turn := spin * 0.4
		var center := holder.position
		for n in dashes:
			var a := turn + TAU * n / dashes
			_lines[seg * 2] = center + Vector2.from_angle(a) * r
			_lines[seg * 2 + 1] = center + Vector2.from_angle(a + TAU / dashes * 0.5) * r
			_colors[seg] = Color(GREEN, 0.45)
			seg += 1
	# Sprünge des Wurms: grüne Linie vom Gefallenen zum Nächsten, verblasst
	for n in TRAILS:
		var age := trail_t[n]
		if age >= TRAIL_TIME:
			continue
		_lines[seg * 2] = trail_from[n]
		_lines[seg * 2 + 1] = trail_to[n]
		_colors[seg] = Color(GREEN, 1.0 - age / TRAIL_TIME)
		seg += 1
	draw_multiline_colors(_lines, _colors, 1.0)
