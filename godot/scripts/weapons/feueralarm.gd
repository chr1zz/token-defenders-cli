class_name Feueralarm
extends Weapon
## Feueralarm (Greta, Sicherheitsbeauftragte): Selten, aber über den ganzen Bildschirm. Im Takt der Abklingzeit kündigt
## Greta den Alarm WARN Sekunden an (ruhiger roter Puls um sie, PULSE_HZ unter 3 Hz, Ruf „Feueralarm!“ und Ton), dann
## läuft ein Ring von ihr aus mit SPREAD Pixeln je Sekunde bis über die fernste Ecke des Bilds. Wen er erreicht, der nimmt
## einmal Schaden; gewöhnliche Finance Bros fliehen danach FLEE Sekunden (mal Wirkdauer) von Greta weg (Tactics.SCARED,
## Schweißtropfen über dem Kopf wie beim Schreck der Junior-Analysten), nie länger als bis FREE vor dem nächsten Alarm, nie
## verlängert und danach FREE lang nicht wieder (Enemies.flee: das Fenster gehört dem Gegner, auch gegen zwei Gretas im
## Koop; Entscheidung chrizz 13.12.2026, keine Dauerflucht). Elite nimmt vollen Schaden, flieht aber nicht,
## Bosse nehmen nur BOSS_SHARE und fliehen nicht. Nie getroffen: Geräte, Automaten, Abgeworbene. Gelenkte, Ringe und
## Schwärme fliehen nicht (sie laufen nach eigenen Regeln), ebenso Algo-Bots (Style.GRID: ax/ay ist ihre Fahrtrichtung auf
## dem Raster, eine schräge Flucht ließe sie danach stehen) und Fast-Track-Trainees (Style.GLIDE: ax/ay ist ihr Schwung).
## Mehr Geschosse: weitere Ringe im Abstand GAP. Jeder Ring trifft jeden, den er überstreicht, einmal, auch wer ihm
## entgegenläuft (_sweep); gemerkt je Ring (Nummer, Platz und Kennung), nicht über eine Sperrzeit: Beim Verlassen eines
## Latenzfelds läuft die Waffe mit doppeltem Takt, dann kommen zwei Ringe schneller nacheinander (Review PR #68).
##
## Mit der Kaffeemaschine wird daraus die Evakuierung: Alarm öfter und härter, und wo er losging, bleibt ein Sammelplatz
## (grüne Fläche mit Schild): Wer aus dem Team darin steht, wird im Takt HEAL_EVERY geheilt.
##
## Fotosensibilität: kein Blitz, kein Flackern. Die Warnung pulsiert ruhig (PULSE_HZ 1,5), der Ring ist eine durchgehende
## Linie, die nach außen ausläuft.
##
## Kein Zufall aus game.rng außer Gretas Sprüchen (die Fluchtrichtung ist weg von ihr, bei Gleichstand eine feste Richtung
## je Platz). Online-Koop: Vorwarnung, Ursprung, Ringe samt Reichweite und Sammelplätze kommen mit dem Spielstand
## (KoopSnapshot._encode_alarms, REVISION 28, take); Gäste lassen sie zwischen zwei Spielständen nur weiterlaufen und lösen
## nie selbst aus. Treffen, scheuchen und heilen tut nur der Server (die Flucht kommt mit dem Verhaltensbyte der Gegner).
##
## Ebenen: Die Waffe liegt über den Figuren (Ringe und Warnung oben), die Sammelplätze zeichnet ein einmal angelegter
## Kindknoten am Boden (rally_floor, z wie Game.under).

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Okan, Greta und Mia“)
const BASE := {"damage": 10.0, "cooldown": 15.0, "amount": 1, "area": 1.0, "duration": 1.0}
const UPGRADES := [{"damage": 4.0}, {"cooldown": -1.5}, {"duration": 0.25}, {"damage": 5.0}, {"amount": 1},
	{"cooldown": -1.5}, {"damage": 6.0, "duration": 0.25}]
const EVOLVED := {"damage": 30.0, "cooldown": 9.0, "amount": 2, "area": 1.0, "duration": 1.5, "rally": 1.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch, Chinesisch, Portugiesisch und Japanisch
const WORDS := ["Alarmwelle", "Alarmwellen", "alarm wave", "alarm waves", "ola de alarma", "olas de alarma", "道警报波",
	"道警报波", "onda de alarme", "ondas de alarme", "警報波", "警報波"]
## Vorwarnung (Sekunden), Puls darin (Hz, ruhig), Tempo des Rings (Pixel je Sekunde), Rand über die Ecke des Bilds hinaus
const WARN := 1.0
const PULSE_HZ := 1.5
const SPREAD := 520.0
const MARGIN := 24.0
## Abstand weiterer Ringe (Sekunden), höchstens so viele zugleich: zwei Geschosse der Waffe (ab Stufe 6 und entwickelt),
## Niklas' eigenes und zwei Zweite Monitore (Review PR #68)
const GAP := 0.45
const RINGS := 5
## Sperrzeit je Gegner (Sekunden, Enemies.hit): keine. Dass ein Ring jeden nur einmal trifft, merkt sich die Waffe je Ring
## (_hit_ring); eine Sperrzeit schluckte bei doppeltem Takt (Latenz) den Treffer des nächsten Rings (Review PR #68)
const LOCK := 0.0
## Flucht (Sekunden, mal Wirkdauer), Anteil des Schadens an Bossen
const FLEE := 2.5
## Fluchtfreies Fenster je Alarm (Sekunden): Die Flucht endet spätestens so lange vor dem nächsten Alarm, und danach flieht
## derselbe Gegner so lange nicht wieder (Enemies.FLEE_REST). 2 s: In den Bot-Runden änderten 0,25 s und 2 s die Siege
## nicht, mit 2 s kommt die Horde nach jedem Alarm sichtbar zurück (docs/balancing.md, „Siege im Spätspiel und im Koop“)
const FREE := Enemies.FLEE_REST
const BOSS_SHARE := 0.25
## Wer nicht flieht: Bosse, Elite, Gelenkte, Ringe, Schwärme (dazu die Stile GRID und GLIDE, _sweep); wer gar nichts
## abbekommt: Geräte und Automaten
const NO_FLEE := EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_STEERED | EnemyTypes.F_RING | EnemyTypes.F_SWARM
const SKIP := EnemyTypes.F_GADGET | EnemyTypes.F_PROP
## Z-Index des Bodens der Sammelplätze, relativ zur Waffe in Game.over (z 5): zusammen −5 wie Game.under
const FLOOR_Z := -10
## Evakuierung: Sammelplatz (Radius in Pixeln mal Fläche, Dauer in Sekunden mal Wirkdauer), Heilung je Takt, Takt
const RALLY_RADIUS := 44.0
const RALLY_TIME := 6.0
const HEAL := 4.0
const HEAL_EVERY := 1.0
const RALLIES := 3
## Farben: Alarm, Sammelplatz
const ALARM := Color(1.0, 0.32, 0.22)
const SAFE := Color(0.3, 0.85, 0.45)
## Was Greta ruft und ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt EVAC_START)
const CALL := "Feueralarm!"
const START := "Das ist nur eine Übung."
const EVAC_START := "Alle raus, zum Sammelplatz!"
const LINES := ["Bitte Ruhe bewahren.", "Aufzüge nicht benutzen!", "Der Notausgang ist kein Lager.", "Wer fehlt noch?"]

## Vorwarnung läuft noch so lange (0: keine), Ursprung des laufenden Alarms, Ringe: Radius (negativ: wartet noch), Zahl
var warn_left := 0.0
var origin := Vector2.ZERO
var ring_r := PackedFloat32Array()
var rings := 0
## Nur der Server: Nummer je laufendem Ring (steigt mit jedem Ring), nächste Nummer; je Gegnerplatz die Nummer des
## letzten Rings, der ihn traf, und seine Kennung dabei (Enemies.serial, falls der Platz neu vergeben wurde)
var ring_id := PackedInt32Array()
## Nur der Server: Abstand zum Ursprung (im Quadrat) je Gegnerplatz beim letzten Schritt der Ringe, dazu Kennung
## (Enemies.serial) und Nummer des Schritts (_step); gilt nur vom vorigen Schritt desselben Alarms (_record)
var _seen_d2 := PackedFloat64Array()
var _seen_serial := PackedInt32Array()
var _seen_step := PackedInt32Array()
var _step := 0
var _next_ring := 1
var _hit_ring := PackedInt32Array()
var _hit_serial := PackedInt32Array()
## Bis zu diesem Radius trifft der Alarm (fernste Ecke des Bilds beim Auslösen)
var reach := 0.0
## Sammelplätze: Lage, Restzeit; Zahl; Zeit bis zum nächsten Heiltakt
var rally_x := PackedFloat32Array()
var rally_y := PackedFloat32Array()
var rally_left := PackedFloat32Array()
var rallies := 0
var heal_beat := 0.0
## Uhr der Waffe (für den Puls)
var clock := 0.0
## Tests und Figurenfoto: Alarme, erreichte und geflohene Gegner, geheilte Lebenspunkte in dieser Runde
var alarms := 0
var reached := 0
var fled := 0
var healed := 0.0
var talk := 6.0
var said_start := false
## Sammelplätze am Boden: Kindknoten, einmal angelegt, zeichnet über das Signal draw (_draw_floor)
var rally_floor := Node2D.new()


func _init() -> void:
	ring_r.resize(RINGS)
	ring_id.resize(RINGS)
	rally_x.resize(RALLIES)
	rally_y.resize(RALLIES)
	rally_left.resize(RALLIES)
	rally_floor.z_index = FLOOR_Z
	add_child(rally_floor)
	rally_floor.draw.connect(_draw_floor)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


## Die Wirkdauer ist hier ein Faktor (FLEE mal Wirkdauer): als Anteil ausweisen, nicht in Sekunden.
static func describe(next_level: int) -> String:
	return Weapon.describe_delta(Weapon.duration_as_share(UPGRADES[next_level - 2]), WORDS)


## So lange fliehen die Erreichten (Sekunden): FLEE mal Wirkdauer, aber immer FREE kürzer als die Abklingzeit (keine
## Dauerflucht, wie Stechuhr.freeze_time).
func flee_time() -> float:
	return maxf(0.1, minf(FLEE * duration(), cooldown() - FREE))


## Evakuierung: Sammelplatz am Ursprung?
func evacuates() -> bool:
	return float(stats.get("rally", 0.0)) > 0.0


func rally_radius() -> float:
	return RALLY_RADIUS * area()


## Läuft gerade ein Alarm (Vorwarnung oder Ringe)?
func sounding() -> bool:
	return warn_left > 0.0 or rings > 0


func update(dt: float) -> void:
	clock += dt
	var had_rallies := rallies > 0
	if game.replica:
		# Gäste: Alarm, Ringe und Sammelplätze setzt der Spielstand (take); bis zum nächsten nur weiterlaufen lassen
		warn_left = maxf(0.0, warn_left - dt)
	else:
		timer -= dt
		if timer <= 0.0 and not sounding():
			timer = cooldown()
			_warn()
		if warn_left > 0.0:
			warn_left -= dt
			if warn_left <= 0.0:
				_sound()
	if rings > 0:
		_spread(dt)
	if rallies > 0:
		_rally(dt)
	if not game.replica:
		_chat(dt)
	if had_rallies or rallies > 0:
		rally_floor.queue_redraw()
	queue_redraw()


## Online-Koop, im Abbild: der Zustand des Servers aus dem Spielstand (Zahl der Alarme, Vorwarnung, Ursprung, Ringe und
## Reichweite, Sammelplätze). Felder fest angelegt, es wird nur kopiert.
func take(alarms_: int, warn: float, at: Vector2, radii: PackedFloat32Array, reach_: float, xs: PackedFloat32Array,
		ys: PackedFloat32Array, lefts: PackedFloat32Array) -> void:
	if rallies > 0 or xs.size() > 0:
		# Auch, wenn der Spielstand den letzten Platz wegnimmt: sonst bliebe der zuletzt gezeichnete Kreis stehen
		rally_floor.queue_redraw()
	alarms = alarms_
	warn_left = warn
	origin = at
	reach = reach_
	rings = mini(radii.size(), RINGS)
	for k in rings:
		ring_r[k] = radii[k]
	rallies = mini(xs.size(), RALLIES)
	for k in rallies:
		rally_x[k] = xs[k]
		rally_y[k] = ys[k]
		rally_left[k] = lefts[k]


## Vorwarnung: Puls um Greta, Ruf und Ton.
func _warn() -> void:
	warn_left = WARN
	origin = holder.position
	alarms += 1
	Sfx.play("horn", 1.35, -10.0)
	if not game.replica:
		game.effects.text(origin.x, origin.y - 34.0, Lang.t(CALL), ALARM)


## Der Alarm geht los: so viele Ringe, wie die Waffe Geschosse hat, im Abstand GAP, vom Ursprung aus.
func _sound() -> void:
	warn_left = 0.0
	origin = holder.position
	var view := game.view_rect().grow(MARGIN)
	reach = 0.0
	for corner in [view.position, view.position + Vector2(view.size.x, 0.0), view.end,
			view.position + Vector2(0.0, view.size.y)]:
		reach = maxf(reach, origin.distance_to(corner))
	rings = 0
	for n in mini(amount(), RINGS):
		ring_r[rings] = -GAP * SPREAD * n
		ring_id[rings] = _next_ring
		_next_ring += 1
		rings += 1
	# Gemerkte Abstände des vorigen Alarms gelten nicht mehr (anderer Ursprung)
	_step += 1
	if evacuates():
		_open_rally(origin)


## Ringe wachsen; wen ein Ring in diesem Schritt überstreicht, den trifft er (eine Schleife über alle Gegner je Ring und
## Schritt, solange er läuft, also höchstens gut eine Sekunde je Alarm).
func _spread(dt: float) -> void:
	var k := 0
	while k < rings:
		var from := ring_r[k]
		ring_r[k] = from + SPREAD * dt
		# Der gespeicherte Wert (32 Bit) ist die Grenze dieses und des nächsten Schritts: Mit dem ungerundeten läge ein
		# Gegner genau auf dem Radius erst außerhalb von hi, danach innerhalb von lo (Review PR #68)
		var to := ring_r[k]
		if to > 0.0 and not game.replica:
			_sweep(maxf(from, -1.0), minf(to, reach), ring_id[k])
		if to > reach:
			# Reihenfolge halten (älteste zuerst): _sweep verwirft den Treffer eines älteren Rings, wenn ein jüngerer schon traf
			rings -= 1
			for m in range(k, rings):
				ring_r[m] = ring_r[m + 1]
				ring_id[m] = ring_id[m + 1]
			continue
		k += 1
	if not game.replica and rings > 0:
		_record()


## Nach allen Ringen eines Schritts: jeden Abstand zum Ursprung merken, damit der nächste Schritt weiß, wer da noch außerhalb
## stand (auch nach einer Pause im Latenzfeld, in der die Waffe nicht lief, die Gegner aber schon).
func _record() -> void:
	var e := game.enemies
	if _seen_d2.size() != Enemies.CAP:
		_seen_d2.resize(Enemies.CAP)
		_seen_serial.resize(Enemies.CAP)
		_seen_step.resize(Enemies.CAP)
		_seen_step.fill(-1)
	var state := e.state
	var px := e.px
	var py := e.py
	var serial := e.serial
	var at := near_view(origin)
	var ox := at.x
	var oy := at.y
	for i in e.high:
		if state[i] != Enemies.ALIVE:
			continue
		var dx := px[i] - ox
		var dy := py[i] - oy
		_seen_d2[i] = dx * dx + dy * dy
		_seen_serial[i] = serial[i]
		_seen_step[i] = _step
	_step += 1


## Alle treffen und scheuchen, die der Ring beim Wachsen von from auf to (vom Ursprung) überstreicht: wer jetzt zwischen
## beiden steht, und wer schon innerhalb von from steht, aber beim vorigen Schritt noch außerhalb stand (lief dem Ring
## entgegen; gemerkter Abstand je Platz und Kennung, _record, statt einer Schätzung aus dem Tempo: auch nach einer Pause im
## Latenzfeld und bei jedem, der danach stehen bleibt oder ausholt, Review PR #68). Wen dieser Ring (id) schon traf,
## den nicht noch einmal; jeder weitere Ring trifft wieder. Fliehen nur, wer nicht noch im fluchtfreien Fenster steht
## (Enemies.flee). Läuft für jeden Ring in jedem Schritt über alle Gegner: Felder lokal, Abgeworbene nur prüfen, solange
## es welche gibt (Review PR #68, Leistung im Browser).
func _sweep(from: float, to: float, id: int) -> void:
	if to <= from:
		return
	var e := game.enemies
	if _hit_ring.size() != Enemies.CAP:
		_hit_ring.resize(Enemies.CAP)
		_hit_ring.fill(0)
		_hit_serial.resize(Enemies.CAP)
		_hit_serial.fill(-1)
	var hurt := damage()
	var flee := flee_time()
	# Der erste Schritt eines Rings nimmt auch, wer genau im Ursprung steht
	var lo := from * from if from > 0.0 else -1.0
	var hi := to * to
	# Metaverse: vom Abbild des Ursprungs nächst der Bildmitte, dort stehen die Gegner (Greta kann durchs Portal gegangen sein)
	var at := near_view(origin)
	var ox := at.x
	var oy := at.y
	var known := _seen_d2.size() == Enemies.CAP
	var last := _step - 1
	var now := game.time
	var loyal := e.turn_live > now
	var state := e.state
	var flags := e.flags
	var px := e.px
	var py := e.py
	var serial := e.serial
	# Nur gelesen (das Schreiben in _record kommt nach allen Ringen): lokal wie die Felder der Gegner, auch turned
	# (10. Codex-Durchgang, Leistung im Browser)
	var turned := e.turned
	var seen_d2 := _seen_d2
	var seen_serial := _seen_serial
	var seen_step := _seen_step
	for i in e.high:
		if state[i] != Enemies.ALIVE:
			continue
		var f := flags[i]
		if f & SKIP or (loyal and turned[i] > now):
			continue
		var dx := px[i] - ox
		var dy := py[i] - oy
		var d2 := dx * dx + dy * dy
		if d2 > hi:
			continue
		if _hit_ring[i] >= id and _hit_serial[i] == serial[i]:
			continue
		# Schon innerhalb: nur, wer beim vorigen Schritt noch außerhalb stand (neu Erschienene nicht)
		if d2 <= lo and not (known and seen_step[i] == last and seen_serial[i] == serial[i] and seen_d2[i] > lo):
			continue
		var amount_hit := hurt * (BOSS_SHARE if f & EnemyTypes.F_BOSS else 1.0)
		var tag := serial[i]
		if not e.hit(i, amount_hit, source, ox, oy, 0.0, LOCK):
			continue
		_hit_ring[i] = id
		_hit_serial[i] = tag
		reached += 1
		if e.state[i] != Enemies.ALIVE or f & NO_FLEE:
			continue
		var st := e.style[i]
		if st == EnemyTypes.Style.GRID or st == EnemyTypes.Style.GLIDE:
			continue
		var a := e.act[i]
		if (a != Tactics.CHASE and a != Tactics.SCARED) or not e.flee(i, flee):
			continue
		var d := sqrt(d2)
		var away := Vector2(dx / d, dy / d) if d > 0.5 else Vector2.from_angle(float(i) * 2.399963)
		e.act[i] = Tactics.SCARED
		e.act_time[i] = flee
		e.ax[i] = away.x
		e.ay[i] = away.y
		fled += 1


## Evakuierung: einen Sammelplatz öffnen (der älteste weicht, wenn alle belegt sind).
func _open_rally(at: Vector2) -> void:
	var k := rallies
	if rallies >= RALLIES:
		k = 0
		for n in rallies:
			if rally_left[n] < rally_left[k]:
				k = n
	else:
		rallies += 1
	rally_x[k] = at.x
	rally_y[k] = at.y
	rally_left[k] = RALLY_TIME * duration()


## Sammelplätze laufen ab; im Takt heilen sie jede stehende Figur darin (je Takt einmal, auch in zwei Plätzen).
func _rally(dt: float) -> void:
	var k := 0
	while k < rallies:
		rally_left[k] -= dt
		if rally_left[k] <= 0.0:
			rallies -= 1
			rally_x[k] = rally_x[rallies]
			rally_y[k] = rally_y[rallies]
			rally_left[k] = rally_left[rallies]
			continue
		k += 1
	heal_beat -= dt
	if heal_beat > 0.0 or rallies == 0:
		return
	heal_beat = HEAL_EVERY
	if game.replica:
		return
	var r := rally_radius()
	for figure: Player in game.players:
		if figure.downed:
			continue
		for n in rallies:
			if figure.position.distance_squared_to(near_view(Vector2(rally_x[n], rally_y[n]))) <= r * r:
				var before := figure.hp
				game.heal(HEAL * holder.might, true, figure)
				healed += figure.hp - before
				break


## Ab und zu ein Spruch über Greta. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := EVAC_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), ALARM.lightened(0.4))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)


## Sammelplätze am Boden (Fläche, Rand und Schild, unter Figuren und Gegnern; Kindknoten rally_floor).
func _draw_floor() -> void:
	if rallies == 0:
		return
	var r := rally_radius()
	var sign_rect := Art.item_rect("sammelplatz")
	for k in rallies:
		var at := near_view(Vector2(rally_x[k], rally_y[k]))
		var fade := clampf(rally_left[k], 0.0, 1.0)
		rally_floor.draw_circle(at, r, Color(SAFE, 0.16 * fade))
		rally_floor.draw_arc(at, r, 0.0, TAU, 40, Color(SAFE, 0.6 * fade), 1.0)
		rally_floor.draw_texture_rect_region(Art.ITEMS, Rect2(at - Vector2(8.0, 22.0), Vector2(16.0, 16.0)), sign_rect,
			Color(1, 1, 1, fade))


## Über den Figuren: die Warnung um Greta (ruhiger Puls) und die Ringe (eine Linie je Ring, nach außen blasser). Bögen nur,
## solange ein Alarm läuft.
func _draw() -> void:
	if warn_left > 0.0:
		var at := holder.position
		var pulse := 0.5 + 0.5 * sin(clock * TAU * PULSE_HZ)
		draw_arc(at, 18.0 + 6.0 * pulse, 0.0, TAU, 32, Color(ALARM, 0.35 + 0.35 * pulse), 2.0)
		draw_texture_rect_region(Art.ITEMS, Rect2(at + Vector2(-8.0, -44.0), Vector2(16.0, 16.0)),
			Art.item_rect("alarmglocke"), Color(1, 1, 1, 0.6 + 0.4 * pulse))
	var center := near_view(origin)
	for k in rings:
		var r := ring_r[k]
		if r <= 0.0:
			continue
		var fade := clampf(1.0 - r / maxf(reach, 1.0), 0.0, 1.0)
		draw_arc(center, r, 0.0, TAU, 72, Color(ALARM, 0.25 + 0.55 * fade), 3.0)
		if r > 10.0:
			draw_arc(center, r - 8.0, 0.0, TAU, 72, Color(ALARM, 0.12 + 0.2 * fade), 2.0)
