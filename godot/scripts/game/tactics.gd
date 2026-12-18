class_name Tactics
extends RefCounted
## Was die normalen Finance Bros außer Laufen können, je Sorte ein Verhalten (EnemyTypes.Style). Der Junior-Analyst
## kommt im Rudel und erschrickt, wenn neben ihm einer fällt. Der Finance Bro holt aus der Nähe kurz aus und springt
## („Hast du mal kurz?“). Der Investmentbanker zeigt seine Bahn, stürmt los und läuft aus. Der Unternehmensberater hält
## Abstand, wirft Folien oder setzt ein Meeting an, das bremst. Der Private-Equity-Partner kommt von der Seite und
## sichert Finance Bros in seiner Nähe ab (sie nehmen weniger Schaden); ab und zu bleibt er stehen und ruft Kapital ab:
## Sein Ring flackert rot und brennt kurz. Der Hedgefonds-Manager springt weg, wenn man ihm zu nahe kommt („Short!“),
## und wirft einen Fächer aus Kurszetteln. Der Heuschrecken-Analyst hüpft in Sätzen. Der Fast-Track-Trainee rutscht
## auf dem Bürostuhl in Schüben heran: schiebt sich an, rollt ohne zu lenken übers Ziel hinaus, bremst kurz und schiebt
## wieder an; ankündigen muss er nichts, er ist nur schnell. Wie sie laufen, rechnet
## Enemies.update; hier fällt, wann eine Fähigkeit beginnt, und was in ihren Schritten passiert (ausholen, ausführen,
## verschnaufen). Jede gefährliche Fähigkeit wird angekündigt: Pose, Ausrufezeichen, Bahn, Ziellinie oder Kreis am
## Boden (Hazards), und von jeder Sorte holen nur wenige gleichzeitig aus. Zufall nur aus game.rng.

## Zustände eines Gegners (Enemies.act): jagt (oder hüpft, zickzackt, hält Abstand), holt aus, führt aus
## (Sprung, Ansturm, Satz), verschnauft, ist erschrocken, setzt ein Meeting an
const CHASE := 0
const WINDUP := 1
const DASH := 2
const RECOVER := 3
const SCARED := 4
const CAST := 5

## Junior-Analyst: Rudel wanken gemeinsam (Anteil seitlich, Takt); Schreck im Umkreis eines gefallenen
## Kollegen, so lange und so schnell (Anteil seines Tempos)
const PACK_SWAY := 0.45
const PACK_PULSE := 2.3
const PANIC_RADIUS := 44.0
const PANIC_TIME := 0.7
const PANIC_SPEED := 1.4
## Finance Bro: springt, wenn zwischen ihm und der Figur weniger als so viel Platz ist (Körper zu Körper);
## ausholen, springen (Tempo), verschnaufen, Pause bis zum nächsten Mal
const LUNGE_GAP := 40.0
const LUNGE_WINDUP := 0.55
const LUNGE_TIME := 0.25
const LUNGE_SPEED := 200.0
const LUNGE_REST := 0.5
const LUNGE_COOL := Vector2(5.0, 8.0)
## Krypto-Bro: Zickzack mit Haken in diesem Winkel (Bogenmaß) und so langen Abschnitten; das Tempo pumpt um
## so viel (Anteil) in diesem Takt
const ZIG_ANGLE := Vector2(0.45, 0.8)
const ZIG_LEG := Vector2(0.35, 0.6)
const ZIG_PUMP := 0.6
const ZIG_PULSE := 2.4
## Unternehmensberater: hält diesen Abstand (Mitte zu Mitte), wirft aus dieser Entfernung; ausholen, die
## Ziellinie steht so lange vor dem Wurf fest, Tempo und Schaden (Anteil der Berührung) der Folie, Pause
const KEEP_NEAR := 95.0
const KEEP_FAR := 150.0
const SLIDE_RANGE := Vector2(70.0, 230.0)
const SLIDE_WINDUP := 0.65
const SLIDE_LOCK := 0.25
const SLIDE_SPEED := 125.0
## Schaden einer Folie als Anteil der Berührung (0.16.1: 0,5 → 0,35, Würfe machten bei den Bots ein Viertel bis ein Drittel des Schadens)
const SLIDE_POWER := 0.35
const SLIDE_COOL := Vector2(4.5, 7.0)
## Statt einer Folie manchmal ein Meeting: so oft, so groß, Vorwarnung, Dauer, Tempo der Figur darin
const MEETING_CHANCE := 0.25
const MEETING_RADIUS := 34.0
const MEETING_WARN := 0.9
const MEETING_TIME := 5.0
const MEETING_SLOW := 0.55
const MEETING_MAX := 2
## Höchstens so viele Folien und Kurszettel gleichzeitig in der Luft (alle zusammen), damit es kein Kugelhagel wird
const SLIDES_MAX := 3
const TICKETS_MAX := 6
## Investmentbanker: Ansturm aus dieser Entfernung (Mitte zu Mitte); Vorwarnung, Tempo, Dauer, Auslaufen,
## Verschnaufen (länger nach einem Hindernis), Schaden der Berührung im Ansturm (Faktor; 1 wie sonst auch, die
## Gefahr ist das Tempo), Pause
const CHARGE_RANGE := Vector2(40.0, 170.0)
const CHARGE_WINDUP := 0.9
const CHARGE_SPEED := 230.0
const CHARGE_TIME := 0.8
const CHARGE_COAST := 0.35
const CHARGE_REST := 0.7
const CHARGE_STUN := 1.1
## Schaden des Ansturms als Anteil der Berührung (0.16.1: 1,0 → 0,8, größte Schadensquelle des Autopiloten)
const CHARGE_POWER := 0.8
const CHARGE_COOL := Vector2(7.0, 10.0)
## Private-Equity-Partner: kommt im Bogen von der Seite, so schräg (Bogenmaß, aus der Ferne), ab dieser Nähe
## geradewegs; sichert Finance Bros in diesem Umkreis ab, die dann nur so viel Schaden nehmen
const FLANK_ANGLE := 0.75
const FLANK_NEAR := 90.0
const BACKING_RADIUS := 64.0
const BACKING_DAMAGE := 0.85
const BACKING_EVERY := 0.25
## Die Absicherung rechnet reihum in BACKING_SLICES Teilen: Jeder Teil kommt alle BACKING_EVERY Sekunden Spielzeit
## dran, egal wie lang ein Schritt ist (eine Uhr zählt die fälligen Teile, ein langer Schritt holt nach; bei 60 Bildern
## je Sekunde meist ein Teil je Schritt). Im Spätspiel auf max leben bis zu 190 Partner; je Bild alle neu zu rechnen
## kostete dort die Hälfte der Gegnerzeit. Bis 0.17.5 hing die Zahl der Teile an der Länge des Schritts; schwankte sie,
## kamen manche Partner zu spät dran und ihre Absicherung flackerte.
const BACKING_SLICES := 16
## Kapitalabruf (Wunsch von chrizz, 0.17.3): Ist die Figur so nahe (Anteil von BACKING_RADIUS) und er im Bild, bleibt
## er bei jeder Prüfung mit dieser Wahrscheinlichkeit stehen; sein Ring flackert von Gold nach Rot (Vorwarnung) und
## brennt dann: Wer drin steht, verliert je Takt diesen Anteil seiner Berührung (leicht, die Rüstung zieht ab). Fällt
## er vorher, ist der Ring weg. Pause bis zum nächsten Mal; wie viele zugleich, regelt BUSY_MAX. Im Spiel bewusst aus
## (Entscheidung von chrizz, 29.11.2026): first_cool gibt FLANK keine erste Pause, also kommt der Abruf nie.
const CALL_REACH := 1.3
const CALL_CHANCE := 0.1
const CALL_WARN := 1.1
const CALL_TIME := 2.4
const CALL_TICK := 0.5
const CALL_POWER := 0.2
const CALL_COOL := Vector2(9.0, 14.0)
## Hedgefonds-Manager: springt weg, wenn so wenig Platz ist (Körper zu Körper): Dauer, Tempo, Höhe, Pause bis
## zum nächsten Sprung (eigene, unabhängig vom Fächer), höchstens so oft (danach ist er zu erwischen, sein
## Aktenkoffer soll zuverlässig kommen). Fächer aus drei Kurszetteln aus dieser Entfernung: ausholen, Winkel
## zwischen ihnen, Tempo, Schaden (Anteil der Berührung), Pause
const SHORT_TIMES := 2
const SHORT_GAP := 42.0
const SHORT_TIME := 0.32
const SHORT_SPEED := 175.0
const SHORT_HEIGHT := 14.0
const SHORT_COOL := 2.2
const FAN_RANGE := Vector2(80.0, 240.0)
const FAN_WINDUP := 0.7
const FAN_SPREAD := 0.38
const FAN_SPEED := 115.0
## Schaden eines Kurszettels als Anteil der Berührung (0.16.1: 0,5 → 0,35, ein Fächer trifft mit bis zu drei)
const FAN_POWER := 0.35
const FAN_COOL := Vector2(6.5, 9.0)
## Heuschrecken-Analyst: Pause, Satz (Dauer und Anteil seines Tempos), Höhe
const HOP_REST := 0.36
const HOP_TIME := 0.26
const HOP_SPEED := 2.5
const HOP_HEIGHT := 9.0
## Fast-Track-Trainee (seit 0.33): Anschub (so lange, beim Jagen; Beschleunigung als Anteil seines Tempos je Sekunde,
## schneller als sein Tempo wird er nicht; zielt so weit voraus, wie die Figuren in dieser Zeit laufen, höchstens so weit,
## wie er bis zu ihnen braucht), Ausrollen ohne zu lenken (so lange, Reibung je Sekunde: er schießt übers Ziel hinaus),
## kurzer Halt mit den Füßen am Boden (so lange, starke Reibung), dann der nächste Anschub. Im Mittel schafft er so gut
## drei Viertel seines Tempos (mit 70 etwa 1,35-mal so schnell wie ein Finance Bro, in der Spitze 1,7-mal). Der Schwung
## steckt in Enemies.ax/ay (Pixel je Sekunde); Rückstoß trifft ihn auch beim Rutschen.
const GLIDE_PUSH := Vector2(0.45, 0.6)
const GLIDE_ACCEL := 5.0
const GLIDE_LEAD := 0.35
const GLIDE_ROLL := Vector2(0.55, 0.7)
const GLIDE_FRICTION := 0.5
const GLIDE_STOP := Vector2(0.14, 0.2)
const GLIDE_BRAKE := 8.0
## So oft sagt er beim Losrutschen im Bild etwas
const GLIDE_TALK := 0.03
## Höchstens so viele je Verhalten gleichzeitig beim Ausholen und Ausführen (Reihenfolge wie EnemyTypes.Style),
## damit es lesbar bleibt
const BUSY_MAX := [0, 0, 3, 0, 2, 1, 2, 1, 1000, 1000, 0]

var game: Game
## Je Verhalten: wie viele gerade ausholen oder ausführen (aus dem letzten Schritt, plus neu begonnene) und
## die Zählung im laufenden Schritt
var busy := PackedInt32Array()
var counting := PackedInt32Array()
## Wo gerade ein Junior-Analyst gefallen ist (für den Schreck im nächsten Schritt)
var panics := PackedVector2Array()
var backing_slice := 0
## Fällige Teile der Absicherung (zählt mit der Spielzeit hoch, der Rest bleibt für den nächsten Schritt)
var backing_clock := 0.0


func _init(game_: Game) -> void:
	game = game_
	busy.resize(BUSY_MAX.size())
	counting.resize(BUSY_MAX.size())


## Erste Pause nach dem Auftauchen; ohne Fähigkeit (oder im Kreis) nie.
func first_cool(i: int) -> float:
	var e := game.enemies
	if e.flags[i] & (EnemyTypes.F_RING | EnemyTypes.F_SWARM):
		return INF
	match e.style[i]:
		EnemyTypes.Style.LUNGE:
			return game.rng.randf_range(2.0, 4.0)
		EnemyTypes.Style.KEEP:
			return game.rng.randf_range(2.5, 4.5)
		EnemyTypes.Style.CHARGE:
			return game.rng.randf_range(1.5, 3.5)
		EnemyTypes.Style.SHORT:
			return game.rng.randf_range(2.0, 3.0)
		EnemyTypes.Style.HOP:
			return game.rng.randf_range(0.0, HOP_REST)
		EnemyTypes.Style.GLIDE:
			return game.rng.randf_range(GLIDE_PUSH.x, GLIDE_PUSH.y)
		EnemyTypes.Style.FLANK:
			# Der Private-Equity-Partner hat mit Absicht keine erste Pause (Entscheidung von chrizz, 29.11.2026): Sein
			# cool läuft nie ab, consider kommt für ihn nie zum Zug, der Kapitalabruf (CALL_*, Zweig FLANK in consider)
			# geschieht im Spiel nicht. Die Mechanik bleibt erhalten und ist einzeln getestet (test_partner_calls_capital,
			# dort wird cool von Hand auf 0 gesetzt); test_capital_call_is_off hält den gewollten Zustand fest.
			return INF
	return INF


## Vor der Bewegung: Zählung des letzten Schritts übernehmen, Schreck verteilen (Raster vom letzten Schritt).
func begin() -> void:
	for k in busy.size():
		busy[k] = counting[k]
	counting.fill(0)
	if panics.is_empty():
		return
	var e := game.enemies
	for k in mini(panics.size(), 24):
		var at := panics[k]
		for j in e.query_circle(at.x, at.y, PANIC_RADIUS, false):
			if e.style[j] != EnemyTypes.Style.PACK or e.act[j] != CHASE or e.flags[j] & EnemyTypes.F_RING:
				continue
			var off := Vector2(e.px[j], e.py[j]) - at
			var away := off.normalized() if off.length() > 0.5 else Vector2.from_angle(game.rng.randf() * TAU)
			e.act[j] = SCARED
			e.act_time[j] = PANIC_TIME * game.rng.randf_range(0.8, 1.2)
			e.ax[j] = away.x
			e.ay[j] = away.y
			if game.rng.randf() < 0.03:
				_say(j, "junior_panic")
	panics.clear()


## Ein Junior-Analyst ist gefallen: Wer neben ihm stand, erschrickt im nächsten Schritt.
func panic(x: float, y: float) -> void:
	if panics.size() < 64:
		panics.append(Vector2(x, y))


## Nach der Bewegung (Raster ist neu): Private-Equity-Partner sichern alle Finance Bros in ihrer Nähe ab, je
## Schritt die fälligen Teile von ihnen (BACKING_SLICES); die Absicherung hält länger, als der Umlauf dauert. Partner
## in einem Kreis sichern nicht ab (Kreis-Mitglieder haben kein eigenes Verhalten).
func finish(dt: float) -> void:
	backing_clock += dt * BACKING_SLICES / BACKING_EVERY
	var due := int(backing_clock)
	if due <= 0:
		return
	backing_clock -= due
	var e := game.enemies
	var until := game.time + BACKING_EVERY + 0.1
	var state := e.state
	var style := e.style
	var flags := e.flags
	var px := e.px
	var py := e.py
	for n in mini(due, BACKING_SLICES):
		backing_slice = (backing_slice + 1) % BACKING_SLICES
		for i in range(backing_slice, e.high, BACKING_SLICES):
			if state[i] == Enemies.ALIVE and style[i] == EnemyTypes.Style.FLANK and not (flags[i] & EnemyTypes.F_RING) \
					and not e.is_turned(i):
				e.back_around(px[i], py[i], BACKING_RADIUS, until)


## Pause vorbei: Fähigkeit beginnen, wenn die Lage passt, sonst bald wieder nachsehen. ox, oy, d: Weg zur
## gejagten Figur (Mitte zu Mitte).
func consider(i: int, ox: float, oy: float, d: float) -> void:
	var e := game.enemies
	var st := e.style[i]
	e.cool[i] = 0.25
	if d < 0.5:
		return
	var ux := ox / d
	var uy := oy / d
	var gap := d - e.radius[i] - Player.RADIUS
	match st:
		EnemyTypes.Style.LUNGE:
			if gap < LUNGE_GAP and _free(st) and _seen(i):
				_start(i, WINDUP, LUNGE_WINDUP, ux, uy)
				game.hazards.lane(Hazards.LUNGE, i, e.px[i], e.py[i], ux, uy, _reach(i, ux, uy, LUNGE_SPEED * LUNGE_TIME), 12.0,
					LUNGE_WINDUP, LUNGE_TIME)
				Sfx.play("windup", game.rng.randf_range(0.95, 1.1), -4.0)
				if game.rng.randf() < 0.2:
					_say(i, "bro_lunge")
		EnemyTypes.Style.CHARGE:
			if d > CHARGE_RANGE.x and d < CHARGE_RANGE.y and _free(st) and _seen(i):
				_start(i, WINDUP, CHARGE_WINDUP, ux, uy)
				var length := _reach(i, ux, uy, CHARGE_SPEED * (CHARGE_TIME + CHARGE_COAST * 0.5))
				game.hazards.lane(Hazards.CHARGE, i, e.px[i], e.py[i], ux, uy, length, 18.0, CHARGE_WINDUP,
					length / CHARGE_SPEED + CHARGE_COAST)
				Sfx.play("windup", 0.7, -2.0)
				if game.rng.randf() < 0.25:
					_say(i, "banker_charge")
		EnemyTypes.Style.KEEP:
			if d > SLIDE_RANGE.x and d < SLIDE_RANGE.y and _free(st) and _seen(i) \
					and game.hazards.flying(Hazards.SLIDE) + busy[st] < SLIDES_MAX:
				if game.hazards.meetings() < MEETING_MAX and game.rng.randf() < MEETING_CHANCE:
					# Meeting dort, wo die Figur gerade ist
					_start(i, CAST, MEETING_WARN, ux, uy)
					game.hazards.zone(e.px[i] + ox, e.py[i] + oy, MEETING_RADIUS, MEETING_WARN, MEETING_TIME)
					Sfx.play("meeting")
					if game.rng.randf() < 0.3:
						_say(i, "berater_meeting")
				else:
					_start(i, WINDUP, SLIDE_WINDUP, ux, uy)
					game.hazards.lane(Hazards.AIM, i, e.px[i], e.py[i], ux, uy, SLIDE_RANGE.y, 6.0, SLIDE_WINDUP, 0.0)
					Sfx.play("windup", 1.5, -6.0)
					if game.rng.randf() < 0.15:
						_say(i, "berater_slide")
		EnemyTypes.Style.SHORT:
			if d > FAN_RANGE.x and d < FAN_RANGE.y and _free(st) and _seen(i) \
					and game.hazards.flying(Hazards.TICKET) + 3 <= TICKETS_MAX:
				_start(i, WINDUP, FAN_WINDUP, ux, uy)
				for k in 3:
					game.hazards.lane(Hazards.AIM, i, e.px[i], e.py[i], ux, uy, FAN_RANGE.y, 6.0, FAN_WINDUP, 0.0, (k - 1) * FAN_SPREAD)
				Sfx.play("windup", 1.25, -4.0)
				if game.rng.randf() < 0.25:
					_say(i, "hedge_fan")
		EnemyTypes.Style.FLANK:
			if d < BACKING_RADIUS * CALL_REACH and not (e.flags[i] & EnemyTypes.F_RING) and _free(st) and _seen(i) \
					and game.rng.randf() < CALL_CHANCE:
				# Kapitalabruf: er steht, solange der Ring flackert und brennt
				_start(i, CAST, CALL_WARN + CALL_TIME, ux, uy)
				game.hazards.zone(e.px[i], e.py[i], BACKING_RADIUS, CALL_WARN, CALL_TIME, Hazards.CALL, i, e.power[i] * CALL_POWER)
				Sfx.play("windup", 0.6, -3.0)
				if game.rng.randf() < 0.35:
					_say(i, "pe_call")
		EnemyTypes.Style.HOP:
			_start(i, DASH, HOP_TIME, ux, uy)
		EnemyTypes.Style.GLIDE:
			# Anschub vorbei: ausrollen mit dem Schwung, den er hat (ax, ay bleiben)
			_start(i, DASH, game.rng.randf_range(GLIDE_ROLL.x, GLIDE_ROLL.y), e.ax[i], e.ay[i])
			if game.rng.randf() < GLIDE_TALK and _seen(i):
				_say(i, "trainee_glide")


## Hedgefonds-Manager, die Figur ist zu nahe: Short! Sprung weg von ihr, etwas zur Seite (zählt nicht zu den
## Beschäftigten, damit der Fächer davon unabhängig bleibt).
func short(i: int, ux: float, uy: float) -> void:
	var e := game.enemies
	var away := Vector2(-ux, -uy).rotated(game.rng.randf_range(-0.6, 0.6))
	e.act[i] = DASH
	e.act_time[i] = SHORT_TIME
	e.ax[i] = away.x
	e.ay[i] = away.y
	Sfx.play("whip", 0.8, -3.0)
	if game.rng.randf() < 0.35:
		_say(i, "hedge_short")


## Ein Schritt in einer Fähigkeit; liefert die eigene Bewegung (Pixel je Sekunde).
func step(i: int, ox: float, oy: float, d: float, dt: float) -> Vector2:
	var e := game.enemies
	e.act_time[i] -= dt
	var left := e.act_time[i]
	var st := e.style[i]
	var a := e.act[i]
	if a == SCARED:
		if left <= 0.0:
			e.act[i] = CHASE
		return Vector2(e.ax[i], e.ay[i]) * e.speed[i] * PANIC_SPEED
	if a == WINDUP or a == CAST or (a == DASH and st != EnemyTypes.Style.SHORT):
		counting[st] += 1
	if a == WINDUP:
		# Folie und Fächer zielen mit, bis die Ziellinie kurz vor dem Wurf feststeht
		if (st == EnemyTypes.Style.KEEP or st == EnemyTypes.Style.SHORT) and left > SLIDE_LOCK and d > 0.5:
			e.ax[i] = ox / d
			e.ay[i] = oy / d
			game.hazards.aim(i, e.ax[i], e.ay[i])
		if left <= 0.0:
			_release(i)
		return Vector2.ZERO
	if a == CAST:
		if left <= 0.0:
			_start(i, RECOVER, 0.25, e.ax[i], e.ay[i])
		return Vector2.ZERO
	if a == RECOVER:
		var brake := Vector2.ZERO
		if st == EnemyTypes.Style.GLIDE:
			# Halt: bremst mit den Füßen, der Schwung ist danach fast weg
			var keep := exp(-GLIDE_BRAKE * dt)
			e.ax[i] *= keep
			e.ay[i] *= keep
			brake = Vector2(e.ax[i], e.ay[i])
		if left <= 0.0:
			e.act[i] = CHASE
			e.cool[i] = _cooldown(st)
		return brake
	# Ausführen: Sprung, Ansturm, Satz
	var dir := Vector2(e.ax[i], e.ay[i])
	var v := Vector2.ZERO
	match st:
		EnemyTypes.Style.LUNGE:
			v = dir * LUNGE_SPEED
			if left <= 0.0:
				_start(i, RECOVER, LUNGE_REST, dir.x, dir.y)
		EnemyTypes.Style.CHARGE:
			# Erst volles Tempo, dann auslaufen; vor einem Hindernis prallt er ab und ist kurz benommen
			v = dir * CHARGE_SPEED * minf(1.0, left / CHARGE_COAST)
			if game.obstacles.active() and game.obstacles.blocked(e.px[i] + dir.x * 10.0, e.py[i] + dir.y * 10.0, e.radius[i]):
				_start(i, RECOVER, CHARGE_STUN, dir.x, dir.y)
				game.effects.poof(e.px[i] + dir.x * 8.0, e.py[i] + dir.y * 8.0)
				Sfx.play("hit", 0.6, -2.0)
				return Vector2.ZERO
			if left <= 0.0:
				_start(i, RECOVER, CHARGE_REST, dir.x, dir.y)
		EnemyTypes.Style.SHORT:
			v = dir * SHORT_SPEED
			e.lift[i] = sin(clampf(1.0 - left / SHORT_TIME, 0.0, 1.0) * PI) * SHORT_HEIGHT
			if left <= 0.0:
				# Gelandet: Pause bis zum nächsten Sprung; der Fächer kann gleich danach kommen
				e.lift[i] = 0.0
				e.act[i] = CHASE
				e.act_time[i] = SHORT_COOL
				e.cool[i] = minf(e.cool[i], 0.4)
		EnemyTypes.Style.HOP:
			v = dir * e.speed[i] * HOP_SPEED
			e.lift[i] = sin(clampf(1.0 - left / HOP_TIME, 0.0, 1.0) * PI) * HOP_HEIGHT
			if left <= 0.0:
				e.lift[i] = 0.0
				e.act[i] = CHASE
				e.cool[i] = HOP_REST * game.rng.randf_range(0.8, 1.2)
		EnemyTypes.Style.GLIDE:
			# Rollt aus, ohne zu lenken; danach kurz bremsen
			var keep := exp(-GLIDE_FRICTION * dt)
			e.ax[i] *= keep
			e.ay[i] *= keep
			v = Vector2(e.ax[i], e.ay[i])
			if left <= 0.0:
				_start(i, RECOVER, game.rng.randf_range(GLIDE_STOP.x, GLIDE_STOP.y), e.ax[i], e.ay[i])
		_:
			if left <= 0.0:
				e.act[i] = CHASE
	return v


## Zurück zum Jagen ohne Fähigkeit (etwa wenn er vor die Figuren versetzt wird).
func reset(i: int) -> void:
	var e := game.enemies
	e.act[i] = CHASE
	e.lift[i] = 0.0
	e.cool[i] = maxf(e.cool[i], 1.0)
	# Restzeit des abgebrochenen Zustands (etwa einer Flucht vor dem Feueralarm): Beim Jagen nimmt der Zickzack act_time
	# als Länge des Hakens und liefe sonst in der alten Richtung weiter (Review PR #68)
	e.act_time[i] = 0.0


## Ausholen vorbei: springen, losstürmen, werfen.
func _release(i: int) -> void:
	var e := game.enemies
	var dir := Vector2(e.ax[i], e.ay[i])
	match e.style[i]:
		EnemyTypes.Style.LUNGE:
			_start(i, DASH, LUNGE_TIME, dir.x, dir.y)
			Sfx.play("whip", 1.3, -6.0)
		EnemyTypes.Style.CHARGE:
			_start(i, DASH, CHARGE_TIME + CHARGE_COAST, dir.x, dir.y)
			Sfx.play("charge")
		EnemyTypes.Style.KEEP:
			game.hazards.shoot(Hazards.SLIDE, e.px[i] + dir.x * 6.0, e.py[i] - 4.0 + dir.y * 6.0, dir * SLIDE_SPEED,
				SLIDE_RANGE.y / SLIDE_SPEED, e.power[i] * SLIDE_POWER)
			Sfx.play("slide")
			_start(i, RECOVER, 0.3, dir.x, dir.y)
		EnemyTypes.Style.SHORT:
			for k in 3:
				var way := dir.rotated((k - 1) * FAN_SPREAD)
				game.hazards.shoot(Hazards.TICKET, e.px[i] + way.x * 10.0, e.py[i] - 6.0 + way.y * 10.0, way * FAN_SPEED,
					FAN_RANGE.y / FAN_SPEED, e.power[i] * FAN_POWER)
			Sfx.play("slide", 1.3)
			_start(i, RECOVER, 0.35, dir.x, dir.y)
		_:
			e.act[i] = CHASE


## Neuer Zustand; wer gerade erst aus dem Jagen heraus beginnt, zählt gleich bei den Beschäftigten mit
## (im laufenden und im nächsten Schritt).
func _start(i: int, state: int, seconds: float, dirx: float, diry: float) -> void:
	var e := game.enemies
	if e.act[i] == CHASE and (state == WINDUP or state == CAST or state == DASH):
		busy[e.style[i]] += 1
		counting[e.style[i]] += 1
	e.act[i] = state
	e.act_time[i] = seconds
	e.ax[i] = dirx
	e.ay[i] = diry


## Pause bis zur nächsten Fähigkeit dieser Sorte.
func _cooldown(st: int) -> float:
	var span := Vector2(3.0, 5.0)
	match st:
		EnemyTypes.Style.LUNGE:
			span = LUNGE_COOL
		EnemyTypes.Style.CHARGE:
			span = CHARGE_COOL
		EnemyTypes.Style.KEEP:
			span = SLIDE_COOL
		EnemyTypes.Style.SHORT:
			span = FAN_COOL
		EnemyTypes.Style.FLANK:
			span = CALL_COOL
		EnemyTypes.Style.HOP:
			span = Vector2(HOP_REST * 0.8, HOP_REST * 1.2)
		EnemyTypes.Style.GLIDE:
			span = GLIDE_PUSH
	return game.rng.randf_range(span.x, span.y)


## Holen gerade weniger aus, als für diese Sorte erlaubt sind?
func _free(st: int) -> bool:
	return busy[st] < int(BUSY_MAX[st])


## Fähigkeiten nur im Bild, damit man die Ankündigung sieht (online im Bild aller Mitspieler, Game.seen_rect).
func _seen(i: int) -> bool:
	var e := game.enemies
	return game.seen_rect().grow(-8.0).has_point(Vector2(e.px[i], e.py[i]))


## Wie weit er in diese Richtung frei kommt (höchstens length), damit die Bahn nicht durch Schränke führt.
func _reach(i: int, ux: float, uy: float, length: float) -> float:
	var obstacles := game.obstacles
	if not obstacles.active():
		return length
	var e := game.enemies
	var r := e.radius[i]
	var free := 0.0
	while free < length:
		var next := minf(free + 8.0, length)
		if obstacles.blocked(e.px[i] + ux * next, e.py[i] + uy * next, r):
			return maxf(free, 8.0)
		free = next
	return length


func _say(i: int, key: String) -> void:
	var lines: Array = EnemyTypes.SAYINGS[key]
	game.effects.say(i, Lang.t(lines[game.rng.randi_range(0, lines.size() - 1)]))
