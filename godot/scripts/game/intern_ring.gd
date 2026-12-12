class_name InternRing
extends RefCounted
## Der Kreis um den Praktikanten draußen (Wunsch von chrizz, 29.11.2026: „wenn man einen intern finden muss um ihn rum ein
## timer von 90 sekunden laufen der im kreis abläuft bis man ihn bekommt“; entschieden: nur im Kreis läuft die Zeit).
##
## Erreicht eine Figur den Praktikanten (REACH), erscheint um ihn ein Kreis (RADIUS). Ein Ring darin zeigt DURATION
## Sekunden an und läuft im Kreis ab wie ein Uhrzeiger (Internship zeichnet ihn); klein dabei die Restsekunden. Die Zeit läuft
## nur, solange mindestens eine stehende Figur im Kreis steht, im Koop zählt jede. Draußen hält sie an, setzt aber nicht
## zurück. Nach DURATION Sekunden gehört der Praktikant zum Team, wie vorher nach dem Fund (Game.find_intern).
##
## Solange sie läuft, kommen in Schüben zusätzliche Gegner rund um den Praktikanten (Wunsch von chrizz: „es müssen ein paar
## mehr gegner um ihn rum spawnen“, Spawner.ring_burst), von außerhalb des Kreises: der erste nach FIRST_BURST Sekunden,
## dann alle BURST_EVERY. Auf Karten mit Mauern steht der Kreis ganz im Praktikantenraum (Walls.intern_room, vier Türen):
## Dann kommt jeder Schub draußen vor einer Tür an und läuft durch sie herein. Die Schübe hängen an der Zeit im Kreis, nicht an der Uhr: Wer draußen zögert, bekommt nichts
## obendrauf, und jede Runde bringt dieselben 18 Schübe, ganz gleich, wie oft jemand den Kreis verlässt.
##
## Warum 120 Pixel: Das Bild reicht auf dem PC 640 × 360 Weltpixel weit, auf dem iPhone mit seinem Zoom (ScreenFit) auf
## kleinen Geräten bis herunter auf etwa 450 × 250. Ein Kreis mit 240 Pixeln Durchmesser passt auch dort ganz hinein, mit der
## Figur in der Mitte sieht man seinen Rand ringsum. Größer wäre auf kleinen Schirmen nicht mehr zu überblicken, kleiner
## ließe der Horde keinen Platz zum Kreisen: 120 Pixel sind anderthalb Sekunden Weg bis zum Rand, knapp zehn Sekunden für
## eine Runde am Rand entlang. Die Auren der Praktikanten reichen 48 bis 72 Pixel (Interns), der Kreis ist größer als jede.
##
## Warum 90 Sekunden: Vorgabe von chrizz. Die Figur darf ihn verlassen (Ausweichen, Kiten, ein Koffer am Rand): Die Zeit
## steht dann, bis sie zurück ist, nichts geht verloren.
##
## Nur auf dem Rechner, der die Runde rechnet (Einzelspiel, Koop an einem Gerät, Koop-Server): Im Abbild trägt der Spielstand
## die Zahlen (KoopSnapshot) und Internship.replicate setzt sie ein.

const DURATION := 90.0
const RADIUS := 120.0
## So nahe an ihn heran gilt er als erreicht (Pixel zwischen den Körpermitten)
const REACH := 14.0
## Erster Schub nach so vielen Sekunden im Kreis, dann alle BURST_EVERY; so weit hinter der Kante des Kreises kommen die
## Gegner an (von bis, Pixel), und so breit streut ein Schub (Bogenmaß, halbe Breite)
const FIRST_BURST := 3.0
const BURST_EVERY := 5.0
const BURST_GAP := Vector2(40.0, 90.0)
const BURST_ARC := 0.6
## Mit Mauern steht der Kreis im Praktikantenraum (Walls.intern_room): Dann kommt jeder Schub draußen vor einer der vier Türen
## an, BURST_GAP vor der Wand und bis so weit seitlich der Mitte der Tür (Pixel; die Tür ist 80 breit), und läuft durch sie
## herein (Spawner.ring_burst)
const ROOM_SPREAD := 64.0

var game: Game
## Der Kreis steht (eine Figur hat den Praktikanten erreicht); bis dahin nichts
var started := false
## Sekunden im Kreis (0 bis DURATION)
var elapsed := 0.0
## Wer steht gerade im Kreis: je Figur ein Bit (Nummer der Figur), 0: keiner, die Zeit steht
var mask := 0
## Für Tests und Messreihen (reset lässt sie stehen): wann der Kreis zuerst stand (Spielzeit, −1: nie), wie viele Schübe und
## wie viele Gegner er brachte
var begun_at := -1.0
var bursts := 0
var spawned := 0
## Sekunden bis zum nächsten Schub (Zeit im Kreis)
var _burst := FIRST_BURST


func _init(game_: Game) -> void:
	game = game_


## Jeden Spielschritt (Internship.update), nur auf dem Rechner, der rechnet.
func update(dt: float) -> void:
	if game.intern_id == "" or game.intern_spot == Vector2.INF:
		return
	if not started:
		for figure in game.players:
			if not figure.downed and figure.position.distance_to(game.intern_spot) < REACH:
				_begin()
				break
		if not started:
			return
	mask = inside_mask()
	if mask == 0:
		return
	elapsed += dt
	_burst -= dt
	if _burst <= 0.0:
		_burst += BURST_EVERY
		bursts += 1
		spawned += game.spawner.ring_burst(game.intern_spot, RADIUS, BURST_EVERY)
	if elapsed >= DURATION:
		game.find_intern()


## Der Kreis erscheint: Ansage (im Koop an alle) und ein Ton.
func _begin() -> void:
	started = true
	begun_at = game.time
	elapsed = 0.0
	_burst = FIRST_BURST
	game.announce_fmt("Bleib %d Sekunden im Kreis!", [int(DURATION)], true)
	Sfx.play("latch", 1.1)


## Der Praktikant ist dabei (Game.find_intern) oder die Runde fängt neu an: alles zurück.
func reset() -> void:
	started = false
	elapsed = 0.0
	mask = 0
	_burst = FIRST_BURST


## Bit je stehender Figur im Kreis (Nummer der Figur), gemessen an der Körpermitte.
func inside_mask() -> int:
	var bits := 0
	for figure in game.players:
		if not figure.downed and inside(figure.position):
			bits |= 1 << figure.index
	return bits


## Liegt p im Kreis (margin: so weit weiter innen)? Ohne Praktikanten draußen nie.
func inside(p: Vector2, margin: float = 0.0) -> bool:
	return game.intern_spot != Vector2.INF and p.distance_to(game.intern_spot) <= RADIUS - margin


## Steht der Kreis noch (der Praktikant wartet, jemand hat ihn erreicht)?
func active() -> bool:
	return started and game.intern_id != "" and game.intern_spot != Vector2.INF


## Läuft die Zeit gerade (jemand steht im Kreis)?
func running() -> bool:
	return active() and mask != 0


## Wie viele Figuren stehen im Kreis?
func inside_count() -> int:
	var count := 0
	for k in 4:
		if mask & (1 << k) != 0:
			count += 1
	return count


## Restzeit in Sekunden.
func remaining() -> float:
	return maxf(0.0, DURATION - elapsed)


## Wie viel von DURATION schon verstrichen ist (0 bis 1).
func share() -> float:
	return clampf(elapsed / DURATION, 0.0, 1.0)
