class_name Rack42
extends Node
## Rack 42, der versteckte Serverraum einer Runde (docs/konzept-rack-42.md; Wunsch von chrizz, 16.12.2026: „man soll mehr zu
## tun haben“, „der versteckte serverraum soll über ein portal erreichbar sein, also nicht connected auf der normalen karte
## sondern extra wo“). Finance will den letzten eigenen Server abschalten, die Schatten-IT hat ihn heimlich weiterlaufen
## lassen: Auf ihm liegen die letzten Tokens.
##
## Ablauf (Game.step ruft update vor dem Spawner):
## - OPEN: Draußen steht eine Tür (Game.rack_spot, RackSpot), mit Gerücht, „?“ ab REVEAL und Pfeil ab POINT wie beim
##   Merge-Request. Stehen alle stehenden Figuren ENTER_TIME lang auf ihr (Liegende kommen mit), springen alle nach drinnen
##   (enter). Solange ein Boss lebt, bleibt sie zu (blocked), ab CLOSE_AT (16 Uhr, Altlasten) ganz.
## - RUNNING: Der Server hat hp_max Leben, DURATION Sekunden lang kommen Schübe aus zwei Kabelschächten (der nächste blinkt
##   SHAFT_WARN vorher), darunter Saboteure (EnemyTypes.SABOTEUR), die zum Server laufen und ihm DRAIN je Sekunde nehmen.
##   Wer hinausgeht (über die Tür unten im Raum), lässt ihn ungeschützt: Die Uhr läuft weiter, der Server verliert AWAY_DRAIN
##   seines Lebens je Sekunde, und wer im Raum stand, wartet dort (_park), bis es zurückgeht (Codex volle Runde 16.12.2026:
##   vorher räumte jeder Wechsel den Raum, und rein und raus ersetzte die Verteidigung).
## - HELD: Uhr abgelaufen, Server lebt. Ein dicker Koffer liegt neben ihm, alle Figuren bekommen Rechenzeit (Player.rack_pace,
##   PACE mal schneller feuernde Waffen bis Feierabend, Game.weapon_pace).
## - FALLEN: Server ohne Leben, das Licht im Raum geht aus, keine Belohnung.
## - DONE: Nach der Rückkehr (oder ab 16 Uhr, oder gefallen, während keiner drin war) ist die Tür für diese Runde zu.
##
## Der Raum liegt weit abseits der Welt (CENTER): kein Gebäude, kein Möbel (Walls.clear_area, Obstacles.void_area), die
## Kartenregeln ruhen (Game.rules_live), das Metaverse faltet nicht (Game.in_rack), draußen entsteht nichts (Spawner.update).
## Die Wände sind nur ein Bild: Die Figuren hält fence im Raum, die Gegner hält update darin (keep_in), Geschosse fliegen
## ins Dunkel hinaus. Die Horde draußen geht beim Betreten (Game._clear_floor wie in der Feierabendrunde).
##
## Im Abbild des Online-Koops rechnet niemand: Der Spielstand trägt Abschnitt, drinnen, Leben, Uhr und den nächsten Schacht
## (KoopSnapshot), replicate setzt es ein, replica_frame lässt die Bilder laufen.

enum Phase { OPEN, RUNNING, HELD, FALLEN, DONE }

## Mitte des Raums, weit abseits jeder Karte (Funde liegen höchstens 10.000 Pixel weit draußen). Nicht weiter weg: Godot rechnet
## Vector2 in 32 Bit, bei 200.000 Pixeln (Genauigkeit 1/64) scheiterten kleine Dreiecke der Waffenbilder; hier 1/256.
const CENTER := Vector2(50000.0, 50000.0)
## Halbe Innenmaße (Pixel): 832 × 512, mit Wänden 848 × 544, größer als jeder Ausschnitt (Wunsch von chrizz nach dem Test im
## iOS-Simulator, 16.12.2026: „der raum muss viel größer sein“; vorher 288 × 176, das passte ganz ins Bild). Die Kamera folgt der
## Figur, man läuft den Saboteuren von den Schächten entgegen. Kleiner als das Gegnerraster (1024 × 768 um die Bildmitte).
const HALF := Vector2(416.0, 256.0)
## Wände: oben die Front in Dreiviertelansicht, sonst dünn
const WALL_TOP := 24.0
const WALL := 8.0
## Der Server (Körpermitte) und sein Körper für die Saboteure
const SERVER := CENTER + Vector2(0.0, -10.0)
const SERVER_R := 14.0
## Eingang und Ausgang: die Tür unten in der Mitte des Raums
const EXIT := CENTER + Vector2(0.0, HALF.y - 34.0)
## So lange (Sekunden) hält man den Server
const DURATION := 75.0
## Erster Schub nach FIRST_BURST, dann alle BURST_EVERY Sekunden; der Schacht dafür blinkt SHAFT_WARN vorher
const FIRST_BURST := 3.0
const BURST_EVERY := 5.0
const SHAFT_WARN := 1.2
## Saboteure je Schub: SABO_SHARE des Schubs, wenigstens SABO_MIN und je SABO_RAMP Sekunden Verteidigung einer mehr (Wunsch von
## chrizz nach der ersten Messung, 16.12.2026: „Mehr Saboteure“; vorher ein Drittel, mindestens einer, 57 von 58 Bots hielten)
const SABO_SHARE := 0.5
const SABO_MIN := 2
const SABO_RAMP := 25.0
## Leben des Servers allein; je weitere Figur die Hälfte mehr
const SERVER_HP := 400.0
## Was ein Saboteur am Server je Sekunde abschneidet (erst 6, dann 9; seit der Messung vom 16.12.2026 7, docs/balancing.md)
const DRAIN := 7.0
## Ohne Schutz (keiner drin): Anteil des vollen Lebens je Sekunde
const AWAY_DRAIN := 0.06
## Tür: so nahe (Pixel zwischen Tür und Körpermitte) und so lange (Sekunden) stehen alle darauf
const REACH := 22.0
const ENTER_TIME := 1.0
## Nach dem Ende der Verteidigung (gehalten oder gefallen) bleibt so lange (Sekunden), um die Beute zu nehmen; dann geht es von
## selbst hinaus. Drinnen ruht der Nachschub draußen, sonst ließen sich Endboss und Überstunden im Raum aussitzen
## (Codex-Review PR #79). Was im Raum liegt, kommt ohnehin mit vor die Tür.
const LINGER := 15.0
## Hinweise an der Tür (gehen online als Zahl über die Leitung)
const HINT_BOSS := 1
const HINT_ALL := 2
## Ab hier ist die Tür zu: 16 Uhr (1 Spielsekunde = 32 Bürosekunden, 7 Stunden nach 9 Uhr), die Altlasten kommen
const CLOSE_AT := 787.5
## Wie beim Merge-Request: „?“ auf Karte und Minimap, Pfeil am Bildrand
const REVEAL := 2500.0
const POINT := 1200.0
## Rechenzeit: so viel schneller feuern die Waffen bis Feierabend
const PACE := 1.1
## Dazu Token-Cache wie von einem Boss (in Münzen um den Server; Endbosse 60, Unterbosse 30) und ein zweiter Koffer, wenn
## der Server bei Ende noch so viel Leben hatte (Wunsch von chrizz, 16.12.2026: „Token-Cache und zweiter Koffer bei viel
## Leben“; so lohnt es sich, die Saboteure abzufangen)
const CACHE := 50.0
const CACHE_COINS := 10
const BONUS_LIFE := 0.75
## Server-Cyan für Tür, Pfeil, „?“ und Uhr (vom Gold des Praktikanten und vom Lila des Merge-Requests zu unterscheiden)
const GLOW := Color("#5fe3ff")
## Bilder nur, solange die Tür so weit über den Rand des Bildes hinaus liegt (Schein und Lichtsäule reichen weit)
const DRAW_MARGIN := 200.0
## Leuchten der Tür auf der Hauptkarte (Wunsch von chrizz, 16.12.2026: „die zugänge sollen glowen auf der hauptkarte“):
## Schein am Boden (Radius), Lichtsäule über der Tür (Höhe), aufsteigende Funken; additiv gezeichnet, Puls langsam (unter 1 Hz)
const GLOW_RADIUS := 104.0
const BEAM_HEIGHT := 170.0
const MOTES := 16
## Das Tor (Wunsch von chrizz, 16.12.2026: „die tür sieht schon etwas fad und scheisse aus, kann man die portale nicht
## mächtiger und schöner machen“): ein aufrechter Ring wie beim Wurmloch-Sprung (WormholeFx) statt einer Tür. Mitte des
## Wirbels über der Körpermitte (GATE_LIFT), Ring außen und innen (Pixel), Chevrons ringsum, Sockel unter den Füßen.
const GATE_LIFT := 8.0
const GATE_OUTER := 30.0
const GATE_INNER := 22.0
const CHEVRONS := 9
## Schein am Boden aus so vielen Stufen, Hof aus so vielen Bändern bis HALO_OUTER (Pixel um die Mitte des Wirbels)
const GLOW_RINGS := 10
const HALO_BANDS := 6
const HALO_OUTER := GATE_OUTER + HALO_BANDS * 4.0
## Blitze am Ring: so viele zugleich, Form wechselt so oft je Sekunde (unter 3 Hz, kein Flackern)
const ARCS := 3
const ARC_RATE := 2.5
## Lichtpunkt in der Notbeleuchtung (Darkness._warnings), Pixel
const DARK_LIGHT := 72.0
## Um den Raum: so weit (Pixel) zählt eine Lage noch zu ihm (holds)
const ROOM_ZONE := 2000.0
## Schachte links und rechts (Körpermitten der Gegner, die herauskommen)
const SHAFTS := [CENTER + Vector2(-HALF.x + 6.0, 0.0), CENTER + Vector2(HALF.x - 6.0, 0.0)]

var game: Game
var phase := Phase.OPEN
## Sind die Figuren gerade drinnen?
var inside := false
## Sekunden seit dem Beginn der Verteidigung
var clock := 0.0
var hp := 0.0
var hp_max := SERVER_HP
## Bis zum nächsten Schub, und aus welchem Schacht (0 links, 1 rechts)
var burst_left := FIRST_BURST
var next_shaft := 0
## Wie lange alle schon auf der Tür stehen (draußen oder drinnen)
var hold := 0.0
## Restzeit im Raum nach dem Ende der Verteidigung (LINGER)
var linger := 0.0
## Hinweis an der Tür (HINT_*), solange _note_left läuft
var hint := 0
## Wo die Figuren beim Zurückkommen stehen (vor der Tür draußen)
var back_at := Vector2.INF
## Für Zusammenfassung, Bots und Tests: wann es begann und endete (−1: noch nicht)
var started_at := -1.0
var ended_at := -1.0
var times_left := 0
## Wer beim Hinausgehen während der Verteidigung im Raum stand: je Gegner [Sorte, x, y, Leben, volles Leben]. Kommt beim
## Zurückkommen wieder an seine Stelle (_unpark); verfällt, wenn die Verteidigung endet.
var parked: Array = []
## Hinweis an der Tür (Boss, Koop): Text und Restzeit
var _note := ""
var _note_left := 0.0
var _clock_fx := 0.0
var _door: Node2D
var _glow: Node2D
var _room: Node2D
var _top: Node2D
## Der Wurmloch-Übergang beim Betreten und Verlassen (nur mit Bild)
var _fx: WormholeFx
## Feste Bodengeometrie des Raums (_build_floor): Linien als Punktpaare für draw_multiline; Flächen als waagrechte Striche
## so dick wie hoch
var _floor_grid := PackedVector2Array()
var _floor_plates := PackedVector2Array()
var _floor_holes := PackedVector2Array()
var _floor_paths := PackedVector2Array()
## Zeichen auf dem Ring des Tors und ihr Punktpuffer (zwei Punkte je Zeichen, _draw_gate)
const GLYPHS := 24
var _glyph_marks := PackedVector2Array()
## Gebündelte Bilder des Tors (Codex volle Runde 16.12.2026: vorher einige Dutzend Aufrufe je Bild und Tor): die Chevrons als
## eine Dreiecksliste (zwei Dreiecke je Chevron, feste Indizes), Schein am Boden und Hof als einmal erzeugte Verläufe in Stufen
## (wie die zehn Kreise und sechs Bögen vorher), Funken, Blitze, Lichter am Sockel und Spiralarme je ein Linienaufruf.
var _chev_points := PackedVector2Array()
var _chev_colors := PackedColorArray()
var _chev_index := PackedInt32Array()
var _spiral := PackedVector2Array()
## Puffer für Funken, Blitze und Sockellichter des Tors, einmal angelegt und je Bild neu befüllt (Codex 16.12.2026)
var _motes := PackedVector2Array()
var _mote_tones := PackedColorArray()
var _bolts := PackedVector2Array()
var _bolt_shades := PackedColorArray()
var _lamps := PackedVector2Array()
var _lamp_tones := PackedColorArray()
static var _floor_glow: GradientTexture2D
static var _halo: GradientTexture2D
## Schrankreihen (_build_racks) und die LEDs dieses Bilds je Farbe
var _rack_tall := PackedVector2Array()
var _rack_low := PackedVector2Array()
var _rack_edges := PackedVector2Array()
var _led_spots := PackedVector2Array()
var _led_rate := PackedFloat32Array()
var _led_shift := PackedFloat32Array()
var _led_cycle := PackedInt32Array()
var _leds_on := PackedVector2Array()
var _leds_off := PackedVector2Array()


func setup(game_: Game) -> void:
	_glyph_marks.resize(GLYPHS * 2)
	_chev_points.resize(CHEVRONS * 6)
	_chev_colors.resize(CHEVRONS * 6)
	_chev_index.resize(CHEVRONS * 6)
	for k in CHEVRONS * 6:
		_chev_index[k] = k
	_spiral.resize(3 * 7 * 2)
	game = game_
	arm()
	if game.rack_spot == Vector2.INF or not game.with_hud and not game.replica:
		return
	_make_canvases()


## Abschnitt nach der Tür dieser Runde (Game.rack_spot, RackSpot.place): offen oder gar keine. Hält den Raum frei von
## Gebäuden und Möbeln (auch auf Mauerkarten und im Metaverse). Tests rufen es nach RackSpot.place noch einmal.
func arm() -> void:
	hp_max = SERVER_HP * (1.0 + 0.5 * float(game.players.size() - 1))
	hp = hp_max
	phase = Phase.OPEN if game.rack_spot != Vector2.INF else Phase.DONE
	if phase == Phase.DONE:
		return
	if game.walls != null:
		game.walls.clear_area(area().grow(Walls.BLOCK_PX))
	game.obstacles.void_area = area().grow(Obstacles.CHUNK)


func _make_canvases() -> void:
	if _door != null:
		return
	# Das Leuchten unter der Tür, additiv (heller Boden statt grauem Schleier)
	_glow = Node2D.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_glow.draw.connect(_draw_glow)
	_glow.visible = false
	game.under.add_child(_glow)
	_door = Node2D.new()
	_door.draw.connect(_draw_door)
	_door.visible = false
	game.under.add_child(_door)
	_room = Node2D.new()
	_room.z_as_relative = false
	_room.z_index = -6
	_room.draw.connect(_draw_room)
	_room.visible = false
	game.add_child(_room)
	_top = Node2D.new()
	_top.draw.connect(_draw_top)
	_top.visible = false
	game.over.add_child(_top)
	_fx = WormholeFx.new()
	game.add_child(_fx)


## Der Raum samt Wänden (Weltpixel).
static func area() -> Rect2:
	return Rect2(CENTER - HALF - Vector2(WALL, WALL_TOP), HALF * 2.0 + Vector2(WALL * 2.0, WALL_TOP + WALL))


## Liegt p in Rack 42 oder um ihn herum (ROOM_ZONE: Geschosse fliegen ins Dunkel hinaus)? Für Lagen, die sich Waffen merken:
## Die faltet das Metaverse draußen nicht vor die Figuren (Game.fold).
static func holds(p: Vector2) -> bool:
	return absf(p.x - CENTER.x) < HALF.x + ROOM_ZONE and absf(p.y - CENTER.y) < HALF.y + ROOM_ZONE


## Der Innenraum, in dem sich Körper bewegen dürfen (Körpermitten; oben bleibt Platz für Köpfe vor der Wand).
static func floor_rect() -> Rect2:
	return Rect2(CENTER - HALF + Vector2(8.0, 6.0), HALF * 2.0 - Vector2(16.0, 12.0))


## Ist die Tür draußen offen (zum Hineingehen)?
func door_open() -> bool:
	return game.rack_spot != Vector2.INF and not inside and phase in [Phase.OPEN, Phase.RUNNING, Phase.HELD]


## Wohin die Saboteure laufen (Enemies.update): der Server, solange er verteidigt wird; sonst Vector2.INF.
func target() -> Vector2:
	return SERVER if inside and phase == Phase.RUNNING else Vector2.INF


## Player.moved: drinnen bleibt jede Figur im Raum.
func fence(to: Vector2) -> Vector2:
	if not inside:
		return to
	var r := floor_rect()
	return Vector2(clampf(to.x, r.position.x, r.end.x), clampf(to.y, r.position.y, r.end.y))


## Restzeit der Verteidigung (Sekunden).
func left() -> float:
	return maxf(0.0, DURATION - clock)


func update(dt: float) -> void:
	_clock_fx += dt
	_note_left -= dt
	if phase == Phase.DONE:
		_show()
		return
	if not inside:
		_outside(dt)
	else:
		_inside(dt)
	_show()


func _outside(dt: float) -> void:
	var spot := game.rack_spot
	if not game.rack_revealed and game.focus.distance_to(spot) <= REVEAL:
		game.rack_revealed = true
		game.announce(Lang.t("Rack 42 ist nicht mehr weit!"))
	if phase == Phase.RUNNING:
		# Keiner drin: Der Server ist ungeschützt, die Uhr läuft weiter
		clock += dt
		hp -= AWAY_DRAIN * hp_max * dt
		if hp <= 0.0:
			_fall()
			_close(Lang.t("Server abgeschaltet."))
			return
		if clock >= DURATION:
			_hold()
			# draußen gewonnen: Die Tür ist zu, kein Eintritt mehr in diesem Schritt (Codex-Review PR #79)
			return
	elif phase == Phase.OPEN and game.time >= CLOSE_AT:
		_close(Lang.t("Rack 42 ist zu.") if game.rack_revealed else "")
		return
	if _on_door(spot, dt):
		_enter()


func _inside(dt: float) -> void:
	if phase == Phase.RUNNING:
		clock += dt
		burst_left -= dt
		if burst_left <= 0.0:
			burst_left += BURST_EVERY
			_burst()
		_guard(dt, true)
		if hp <= 0.0:
			_fall()
		elif clock >= DURATION:
			_hold()
	else:
		if phase in [Phase.HELD, Phase.FALLEN]:
			linger -= dt
			if linger <= 0.0:
				_leave()
				return
		_guard(dt, false)
	if _on_door(EXIT, dt):
		_leave()


## Stehen alle stehenden Figuren lange genug auf der Tür? Zählt hold hoch (oder setzt es zurück) und schreibt Hinweise.
func _on_door(at: Vector2, dt: float) -> bool:
	var standing := 0
	var on := 0
	for figure in game.players:
		if figure.downed:
			continue
		standing += 1
		if figure.position.distance_to(at) <= REACH:
			on += 1
	if standing == 0 or on == 0:
		hold = 0.0
		return false
	if not inside and _blocked():
		hold = 0.0
		_hint(HINT_BOSS)
		return false
	if on < standing:
		hold = 0.0
		_hint(HINT_ALL)
		return false
	hold += dt
	if hold < ENTER_TIME:
		return false
	hold = 0.0
	return true


## Steht ein anderer stehender Kollege auf der Tür (at, sonst draußen die Tür)? Autopiloten folgen ihm (AutoPilot._rack).
func mate_waiting(me: Player, at := Vector2.INF) -> bool:
	var door := game.rack_spot if at == Vector2.INF else at
	if door == Vector2.INF:
		return false
	for figure in game.players:
		if figure != me and not figure.downed and figure.position.distance_to(door) <= REACH:
			return true
	return false


func _hint(code: int) -> void:
	hint = code
	_note = Lang.t("Erst den Boss erledigen!") if code == HINT_BOSS else Lang.t("Alle auf die Tür!")
	_note_left = 0.5


## Der Hinweis, der gerade an der Tür steht (für den Spielstand), 0 ohne
func hint_now() -> int:
	return hint if _note_left > 0.0 else 0


## Lebt ein Boss oder ein gelenkter Unterboss (CFO, Zwillinge, Golden-Parachute-CEO, Heuschrecken-Partner, Endbosse), bleibt
## die Tür zu: Beim Betreten ginge die Horde samt ihm (Game._clear_floor), der Kampf wäre verloren.
func _blocked() -> bool:
	var e := game.enemies
	for i in e.high:
		if e.state[i] != Enemies.ALIVE:
			continue
		var f := e.flags[i]
		if f & EnemyTypes.F_BOSS or (f & EnemyTypes.F_ELITE and f & EnemyTypes.F_STEERED):
			return true
	return false


func _enter() -> void:
	inside = true
	back_at = game.rack_spot + Vector2(0.0, 30.0)
	game.clear_for_rack()
	game.pickups.release_all()
	# Messpause und Hitzerand: einmal beim Übergang (Codex volle Runde 16.12.2026)
	game.rack_switched()
	_place_figures(EXIT + Vector2(0.0, -40.0))
	_wormhole()
	Sfx.play("latch", 0.8)
	if phase == Phase.OPEN:
		phase = Phase.RUNNING
		started_at = game.time
		clock = 0.0
		hp = hp_max
		burst_left = FIRST_BURST
		next_shaft = game.rng.randi_range(0, 1)
		game.announce(Lang.t("Rack 42: Haltet den Server 75 Sekunden!"), true)
		Sfx.play("charge", 0.9)
	elif phase == Phase.RUNNING:
		_unpark()
		game.announce(Lang.t("Zurück in Rack 42!"), true)
	else:
		linger = LINGER


func _leave() -> void:
	inside = false
	times_left += 1
	# Was im Raum liegt (Tokens, der Koffer), kommt mit vor die Tür; die Gegner darin gehen
	var p := game.pickups
	var r := area()
	for i in p.high:
		if p.alive[i] != 0 and r.has_point(Vector2(p.px[i], p.py[i])):
			p.px[i] = back_at.x + game.rng.randf_range(-24.0, 24.0)
			p.py[i] = back_at.y + game.rng.randf_range(8.0, 30.0)
	if phase == Phase.RUNNING:
		_park()
	game.clear_for_rack()
	_place_figures(back_at)
	# Handelssaal: Was im Raum fiel und verloren ging, zählt nicht nach (der Marktindex ruhte, Codex-Review PR #79)
	if game.market != null:
		game.market.clear()
	for figure in game.players:
		figure.safe_time = maxf(figure.safe_time, 2.0)
	_wormhole()
	Sfx.play("latch", 1.1)
	if phase in [Phase.HELD, Phase.FALLEN]:
		_close("")
	elif phase == Phase.RUNNING:
		game.announce(Lang.t("Der Server ist jetzt ungeschützt!"), true)


## Der Sprung durch die Tür: am Gerät mit Bild der Wurmloch-Tunnel (WormholeFx), auf dem Koop-Server nichts (das Abbild spielt
## ihn selbst, sobald der Spielstand meldet, dass die Figuren drin oder draußen sind).
func _wormhole() -> void:
	if _fx != null:
		_fx.play()


func _place_figures(at: Vector2) -> void:
	var n := game.players.size()
	for k in n:
		var figure: Player = game.players[k]
		figure.position = at + Vector2((k - (n - 1) * 0.5) * 22.0, 0.0)
	game.focus = game.players[0].position if n == 1 else at
	game.obstacles.follow(game.view_center())


func _close(text: String) -> void:
	phase = Phase.DONE
	parked.clear()
	game.rack_spot = Vector2.INF
	if text != "":
		game.announce(text, true)


## Hinausgehen während der Verteidigung: Wer im Raum steht, wartet dort (Sorte, Lage, Leben), statt mit der Horde zu gehen.
## Sonst räumte jeder Wechsel die laufenden Angriffe ab, und rein und gleich wieder raus ersetzte die Verteidigung (Codex volle
## Runde 16.12.2026; Konzept: „Die Uhr läuft weiter, die Saboteure machen weiter“, das tut AWAY_DRAIN). Abgeworbene nicht.
func _park() -> void:
	parked.clear()
	var e := game.enemies
	var r := area()
	for i in e.high:
		if e.state[i] != Enemies.ALIVE or e.flags[i] & EnemyTypes.F_PROP or e.is_turned(i):
			continue
		var at := Vector2(e.px[i], e.py[i])
		if r.has_point(at):
			parked.append([e.kind[i], at.x, at.y, e.hp[i], e.hp_max[i]])


## Zurück in den Raum: Wer dort wartete, steht wieder an seiner Stelle, mit dem Leben von vorher.
func _unpark() -> void:
	var e := game.enemies
	for entry: Array in parked:
		var i := e.spawn(int(entry[0]), float(entry[1]), float(entry[2]))
		if i < 0:
			break
		e.hp[i] = float(entry[3])
		e.hp_max[i] = float(entry[4])
	parked.clear()


## Ein Schub aus dem angekündigten Schacht: so viele wie um den Praktikanten (Spawner.ring_burst_size), davon SABO_SHARE
## Saboteure; sind das weniger als saboteurs_due, kommen die fehlenden dazu. Die anderen aus den Sorten der Minute, alle mit dem
## Leben dieser Minute.
func _burst() -> void:
	var s := game.spawner
	var e := game.enemies
	var size := s.ring_burst_size(BURST_EVERY)
	var share := roundi(size * SABO_SHARE)
	var saboteurs := maxi(share, saboteurs_due())
	var count := size - share + saboteurs
	var mouth: Vector2 = SHAFTS[next_shaft]
	var wave: Dictionary = Spawner.WAVES[s.minute()]
	for k in count:
		if e.alive_count >= Enemies.CAP - Spawner.TRAINEE_SPARE:
			break
		var type := EnemyTypes.SABOTEUR if k < saboteurs else s._mixed(s._pick(wave["types"]))
		var at := mouth + Vector2(0.0, game.rng.randf_range(-12.0, 12.0))
		if e.spawn(type, at.x, at.y, s.hp_scale()) < 0:
			break
	Sfx.play("charge", 0.8, -3.0)
	next_shaft = game.rng.randi_range(0, 1)


## Wenigstens so viele Saboteure je Schub: SABO_MIN, je SABO_RAMP Sekunden Verteidigung einer mehr.
func saboteurs_due() -> int:
	return SABO_MIN + floori(clock / SABO_RAMP)


## Ein Durchlauf über die Gegner je Schritt (Codex volle Runde 16.12.2026: vorher zwei, _sabotage und _keep_in): Rückstoß und
## Laufwege bringen niemanden aus dem Raum hinaus; während der Verteidigung (sabotage) schneiden Saboteure am Server ihm Leben
## ab, und niemand steht im Server (hinausgeschoben an seinen Rand). Felder lokal, Abstände im Quadrat; px und py allein
## geschrieben (sonst kopierte Godot sie bei jedem Schreiben).
func _guard(dt: float, sabotage: bool) -> void:
	var e := game.enemies
	var r := floor_rect().grow(4.0)
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := r.end.x
	var y1 := r.end.y
	var sx := SERVER.x
	var sy := SERVER.y
	var states := e.state
	var flags := e.flags
	var kinds := e.kind
	var radii := e.radius
	var px := e.px
	var py := e.py
	e.px = PackedFloat32Array()
	e.py = PackedFloat32Array()
	var cut := 0
	for i in e.high:
		# Automaten der Hauptkarte bleiben draußen an ihrer Stelle (im Metaverse räumt sie niemand ab, Codex-Review PR #79)
		if states[i] != Enemies.ALIVE or flags[i] & EnemyTypes.F_PROP:
			continue
		var x := clampf(px[i], x0, x1)
		var y := clampf(py[i], y0, y1)
		if sabotage:
			var ox := x - sx
			var oy := y - sy
			var d2 := ox * ox + oy * oy
			var reach := SERVER_R + radii[i]
			if d2 < (reach + 3.0) * (reach + 3.0):
				# Abgeworbene (Jannik) sabotieren nicht mehr (Codex-Review PR #79)
				if kinds[i] == EnemyTypes.SABOTEUR and not e.is_turned(i):
					cut += 1
				if d2 < reach * reach:
					var d := sqrt(d2)
					if d > 0.01:
						x = sx + ox / d * reach
						y = sy + oy / d * reach
					else:
						x = sx
						y = sy + reach
		px[i] = x
		py[i] = y
	e.px = px
	e.py = py
	hp -= DRAIN * dt * cut


func _hold() -> void:
	phase = Phase.HELD
	parked.clear()
	ended_at = game.time
	linger = LINGER
	_clear_room()
	var bonus := hp >= hp_max * BONUS_LIFE
	# Drinnen am Server; lief die Uhr draußen ab, gleich vor der Tür, und die Tür geht zu (sonst ließe sich nach 16 Uhr noch
	# hinein, die Horde wäre weg, und im Metaverse holte der Torus die Beute aus dem Raum; Codex-Review PR #79)
	var base := SERVER + Vector2(0.0, 30.0) if inside else back_at + Vector2(0.0, 40.0)
	game.pickups.spawn(Pickups.CHEST, base.x - (16.0 if bonus else 0.0), base.y, 3.0)
	if bonus:
		game.pickups.spawn(Pickups.CHEST, base.x + 16.0, base.y, 3.0)
	# Münzen im Kreis um die Koffer (fest, ohne game.rng: der Zufall der Runde bleibt gleich)
	for k in CACHE_COINS:
		var spot := base + Vector2(0.0, -22.0) + Vector2.from_angle(TAU * float(k) / CACHE_COINS) * 34.0
		game.pickups.spawn(Pickups.CACHE, spot.x, spot.y, CACHE / CACHE_COINS)
	for figure in game.players:
		figure.rack_pace = true
	if bonus:
		game.announce(Lang.t("Server fast unversehrt! Zwei Koffer und Rechenzeit: Alle Waffen feuern schneller bis Feierabend."), true)
	else:
		game.announce(Lang.t("Server gesichert! Rechenzeit: Alle Waffen feuern schneller bis Feierabend."), true)
	game.flash(Color(GLOW, 0.35))
	Sfx.play("win", 1.2)
	if not inside:
		_close("")


func _fall() -> void:
	phase = Phase.FALLEN
	parked.clear()
	ended_at = game.time
	linger = LINGER
	hp = 0.0
	_clear_room()
	if inside:
		game.announce(Lang.t("Server abgeschaltet."), true)
	Sfx.play("brownout")


## Die Gegner im Raum gehen (Ende der Verteidigung).
func _clear_room() -> void:
	if not inside:
		return
	var e := game.enemies
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and not (e.flags[i] & EnemyTypes.F_PROP):
			game.effects.poof(e.px[i], e.py[i])
			e.remove(i)


## Bodenplatten (Pixel)
const FLOOR_TILE := 32.0


## Baut die feste Bodengeometrie einmal: Raster, Lochplatten der zwei Kaltgänge, gestrichelte Wege von den Schächten zum
## Server (zur Orientierung im großen Raum).
func _build_floor() -> void:
	var inner := Rect2(CENTER - HALF, HALF * 2.0)
	var tile := FLOOR_TILE
	var x := inner.position.x
	while x <= inner.end.x:
		_floor_grid.append_array([Vector2(x, inner.position.y), Vector2(x, inner.end.y)])
		x += tile
	var y := inner.position.y
	while y <= inner.end.y:
		_floor_grid.append_array([Vector2(inner.position.x, y), Vector2(inner.end.x, y)])
		y += tile
	for band: float in [-1.0, 1.0]:
		var by := CENTER.y + band * HALF.y * 0.5 - tile * 0.5
		var bx := inner.position.x + tile * 2.0
		while bx + tile <= inner.end.x - tile * 2.0:
			var mid_y := by + tile * 0.5
			_floor_plates.append_array([Vector2(bx + 2.0, mid_y), Vector2(bx + tile - 2.0, mid_y)])
			for d in 9:
				var hole := Vector2(bx + 7.0 + float(d % 3) * 8.0, by + 8.0 + floorf(d / 3.0) * 8.0)
				_floor_holes.append_array([hole, hole + Vector2(2.0, 0.0)])
			bx += tile
	for k in 2:
		var from: Vector2 = SHAFTS[k] + Vector2(12.0 if k == 0 else -12.0, 0.0)
		var to := SERVER + Vector2(-30.0 if k == 0 else 30.0, 10.0)
		var steps := int(from.distance_to(to) / 16.0)
		for s in steps:
			if s % 2 == 0:
				_floor_paths.append_array([from.lerp(to, float(s) / steps), from.lerp(to, float(s + 1) / steps)])


## Baut die Schrankreihen einmal: Gehäuse als waagrechte Striche so dick wie hoch (oben 34, unten 12), Rahmen als Linien,
## LEDs als Stellen mit Takt (Rate, Versatz, Länge des Zyklus).
func _build_racks() -> void:
	var inner := Rect2(CENTER - HALF, HALF * 2.0)
	var per_side := int((HALF.x - 60.0) / 26.0)
	for k in per_side * 2:
		var side := -1.0 if k < per_side else 1.0
		var rx := CENTER.x + side * (40.0 + float(k % per_side) * 26.0) - 10.0
		var box := Rect2(Vector2(rx, inner.position.y - 18.0), Vector2(20.0, 34.0))
		_rack_tall.append_array([Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y)])
		_rack_outline(box)
		for row in 5:
			_led_spots.append(box.position + Vector2(3.0 + float((row * 5 + k) % 12), 4.5 + row * 6.0))
			_led_rate.append(1.5)
			_led_shift.append(float(k * 3 + row))
			_led_cycle.append(4)
	for k in per_side * 2:
		var side := -1.0 if k < per_side else 1.0
		var rx := CENTER.x + side * (70.0 + float(k % per_side) * 26.0) - 10.0
		if absf(rx + 10.0 - CENTER.x) > HALF.x - 30.0:
			continue
		var box := Rect2(Vector2(rx, inner.end.y - 12.0), Vector2(20.0, 12.0))
		_rack_low.append_array([Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y)])
		_rack_outline(box)
		_led_spots.append(box.position + Vector2(4.0 + float(k * 7 % 12), 4.5))
		_led_rate.append(1.2)
		_led_shift.append(float(k * 5))
		_led_cycle.append(5)


func _rack_outline(box: Rect2) -> void:
	var a := box.position + Vector2(0.5, 0.5)
	var b := Vector2(box.end.x - 0.5, box.position.y + 0.5)
	var c := box.end - Vector2(0.5, 0.5)
	var d := Vector2(box.position.x + 0.5, box.end.y - 0.5)
	_rack_edges.append_array([a, b, b, c, c, d, d, a])


## Für Game.summary und Messreihen.
func summary() -> Dictionary:
	var outcome := "" if ended_at < 0.0 else ("gefallen" if hp <= 0.0 else "gehalten")
	return {"phase": Phase.keys()[phase].to_lower(), "ergebnis": outcome, "start": int(started_at), "ende": int(ended_at),
		"leben": snappedf(maxf(hp, 0.0) / hp_max, 0.01), "raus": times_left}


# ---------------------------------------------------------------------------
# Online-Koop: Abbild

## Der Spielstand meldet den Abschnitt, ob die Figuren drin sind, das Leben (Anteil), die Uhr und den nächsten Schacht.
func replicate(phase_: int, inside_: bool, life: float, clock_: float, shaft: int, burst: float, hint_ := 0,
		linger_ := 0.0) -> void:
	if hint_ != 0:
		_hint(hint_)
	elif hint != 0:
		# Der Server zeigt keinen mehr: auch hier gleich weg (Codex-Review PR #79)
		hint = 0
		_note_left = 0.0
	linger = linger_
	if phase_ == Phase.DONE and phase != Phase.DONE:
		game.rack_spot = Vector2.INF
	phase = phase_ as Phase
	if inside_ != inside:
		_wormhole()
		# Der Server leerte beim Wechsel die Geschosse (clear_for_rack), die nur fürs Auge hier auch (Codex-Review PR #79)
		game.projectiles.clear()
		game.pickups.release_all()
	inside = inside_
	hp = life * hp_max
	clock = clock_
	next_shaft = shaft
	burst_left = burst


func replica_frame(delta: float) -> void:
	_clock_fx += delta
	_note_left -= delta
	_show()


# ---------------------------------------------------------------------------
# Bilder

func _show() -> void:
	if _door == null:
		return
	var view := game.view_rect().grow(DRAW_MARGIN)
	_door.visible = door_open() and view.has_point(door_at())
	_glow.visible = _door.visible
	if _door.visible:
		_door.queue_redraw()
		_glow.queue_redraw()
	_room.visible = inside
	_top.visible = inside
	if inside:
		_room.queue_redraw()
		_top.queue_redraw()


## Farben des Tors je Ort: Ring und Zeichenspur (docs/konzept-rack-42.md, Tabelle „Eingang“)
const DOORS := {
	"buero": [Color("#6b4a2e"), Color("#a8794a")],
	"rechenzentrum": [Color("#2a2e38"), Color("#5a6274")],
	"fabrik": [Color("#5a5a48"), Color("#8a8a6a")],
	"zentrale": [Color("#b8962e"), Color("#e8d9b0")],
	"campus": [Color("#8ea4c4"), Color("#dce8ff")],
	"halle": [Color("#3a3f44"), Color("#6e767e")],
	"oase": [Color("#7a6a48"), Color("#c8ae78")],
	"metaverse": [Color("#5a2fc0"), Color("#b39aff")],
	"handelssaal": [Color("#4a4f58"), Color("#a8b0bc")],
	"singularitaet": [Color("#1a1030"), Color("#5a4a96")],
}


## Wo die Tür steht; Vector2.INF ohne Tür. Auch im Metaverse nur an ihrer echten Lage wie der Merge-Request: _outside und
## _on_door prüfen genau diese (vorher faltete sie ins Abbild nächst der Bildmitte und leuchtete dort, ohne aufzugehen,
## Codex-Review PR #79).
func door_at() -> Vector2:
	return game.rack_spot


## Das Leuchten des Tors (additiv): Schein am Boden, Lichtsäule, Hof um den Ring, Funken, die in den Wirbel gesogen werden,
## und Blitze am Ring. Steht jemand darauf, wird alles heller. Schein und Hof sind einmal erzeugte Verläufe (glow_textures),
## Funken und Blitze je ein Aufruf.
func _draw_glow() -> void:
	var at := door_at()
	if at == Vector2.INF:
		return
	var c := _glow
	var charge := minf(hold / ENTER_TIME, 1.0)
	var pulse := 0.5 + 0.5 * sin(_clock_fx * 2.4)
	var boost := 1.0 + charge
	var where := at
	at = Vector2.ZERO
	var mid := at - Vector2(0.0, GATE_LIFT)
	var base := at + Vector2(0.0, 18.0)
	glow_textures()
	# Schein am Boden: flach (Ellipse über die Skalierung), von außen nach innen heller; der Verlauf hat die Stufen der zehn
	# Kreise (Alpha n/10), die Stärke eines Kreises kommt aus der Farbe (über 1: heller statt deckender)
	c.draw_set_transform(where + base, 0.0, Vector2(1.0, 0.45))
	var reach := GLOW_RADIUS * (0.92 + 0.08 * pulse)
	var strength := (0.04 + 0.03 * pulse) * boost * GLOW_RINGS
	c.draw_texture_rect(_floor_glow, Rect2(-reach, -reach, reach * 2.0, reach * 2.0), false,
		Color(GLOW.r * maxf(strength, 1.0), GLOW.g * maxf(strength, 1.0), GLOW.b * maxf(strength, 1.0), minf(strength, 1.0)))
	c.draw_set_transform(where)
	# Lichtsäule aus dem Wirbel nach oben
	var y0 := mid.y
	var y1 := mid.y - BEAM_HEIGHT
	var bright := Color(GLOW, (0.16 + 0.1 * pulse) * boost)
	var clear := Color(GLOW, 0.0)
	for w: float in [GATE_INNER * 0.9, GATE_INNER * 0.4]:
		c.draw_polygon(PackedVector2Array([Vector2(mid.x - w, y0), Vector2(mid.x + w, y0), Vector2(mid.x + w * 0.25, y1),
			Vector2(mid.x - w * 0.25, y1)]), PackedColorArray([bright, bright, clear, clear]))
	# Hof um den Ring: sechs Bänder, nach außen blasser (ein Verlauf)
	c.draw_texture_rect(_halo, Rect2(mid - Vector2(HALO_OUTER, HALO_OUTER), Vector2(HALO_OUTER, HALO_OUTER) * 2.0), false,
		Color(GLOW, 0.12 * boost * (0.8 + 0.2 * pulse)))
	# Der Wirbel leuchtet
	c.draw_circle(mid, GATE_INNER, Color(0.15, 0.45, 1.0, (0.18 + 0.08 * pulse) * boost))
	c.draw_circle(mid, GATE_INNER * 0.45, Color(0.6, 0.9, 1.0, (0.2 + 0.1 * pulse) * boost))
	# Funken: kreisen von außen in den Wirbel; je ein Quadrat aus 2 × 2 als kurzer, dicker Strich
	if _motes.size() != MOTES * 2:
		_motes.resize(MOTES * 2)
		_mote_tones.resize(MOTES)
	for k in MOTES:
		var phase := fposmod(_clock_fx * (0.3 + 0.3 * charge) + float(k) / float(MOTES), 1.0)
		var angle := float(k) * 2.4 + phase * 2.6
		var spot := (mid + Vector2.from_angle(angle) * (GATE_OUTER + 34.0) * (1.0 - phase)).round()
		_motes[k * 2] = spot + Vector2(0.0, 1.0)
		_motes[k * 2 + 1] = spot + Vector2(2.0, 1.0)
		_mote_tones[k] = Color(GLOW, 0.9 * phase)
	c.draw_multiline_colors(_motes, _mote_tones, 2.0)
	# Blitze am Ring: zackige Linien nach außen, die Form wechselt mit ARC_RATE, jede blendet weich ein und aus
	var step := int(_clock_fx * ARC_RATE)
	# Feste Größe (clear gäbe den Speicher frei): ausgeblendete Blitze bleiben mit Alpha 0 im Puffer
	if _bolts.size() != ARCS * 8:
		_bolts.resize(ARCS * 8)
		_bolt_shades.resize(ARCS * 4)
	var used := 0
	for k in ARCS:
		var life := 0.5 + 0.5 * sin(_clock_fx * 1.7 + float(k) * 2.1)
		if life < 0.35 and charge < 0.5:
			continue
		var seed := hash(Vector2i(step, k))
		var angle := float(seed % 628) / 100.0
		var dir := Vector2.from_angle(angle)
		var side := dir.orthogonal()
		var last := mid + dir * GATE_OUTER
		var length := 14.0 + float((seed >> 10) % 14)
		var shade := Color(0.7, 0.95, 1.0, 0.7 * life * boost)
		for j in 4:
			var jag := (float((seed >> (j * 3 + 12)) % 7) - 3.0) * 2.0
			var next := mid + dir * (GATE_OUTER + length * float(j + 1) / 4.0) + side * jag
			_bolts[used * 2] = last
			_bolts[used * 2 + 1] = next
			_bolt_shades[used] = shade
			used += 1
			last = next
	for k in range(used, ARCS * 4):
		_bolt_shades[k] = Color(GLOW, 0.0)
		_bolts[k * 2] = mid
		_bolts[k * 2 + 1] = mid
	if not _bolts.is_empty():
		c.draw_multiline_colors(_bolts, _bolt_shades, 1.0)
	c.draw_set_transform(Vector2.ZERO)


## Schein am Boden und Hof des Tors als Verläufe in Stufen, einmal erzeugt (statt zehn Kreisen und sechs Bögen je Bild): Der
## Schein hat Alpha n/10, wo n der zehn Kreise (Radius GLOW_RADIUS · (1 − 0,085 · (k + 1))) die Stelle decken; der Hof sechs
## Bänder zu 4 Pixeln ab GATE_OUTER + 2, jedes blasser (0,12 − 0,018 · k, relativ zum ersten).
static func glow_textures() -> void:
	if _floor_glow != null:
		return
	var steps := Gradient.new()
	steps.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array([0.0])
	var colors := PackedColorArray([Color(1, 1, 1, 1.0)])
	for k in GLOW_RINGS:
		# Außerhalb des Kreises k decken noch k Kreise weniger: ab seinem Radius (von innen gezählt)
		var inner := GLOW_RINGS - 1 - k
		offsets.append(1.0 - 0.085 * float(inner + 1))
		colors.append(Color(1, 1, 1, float(GLOW_RINGS - 1 - k) / GLOW_RINGS))
	steps.offsets = offsets
	steps.colors = colors
	_floor_glow = _radial(steps, int(GLOW_RADIUS * 2.0))
	var bands := Gradient.new()
	bands.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var band_at := PackedFloat32Array([0.0])
	var band_tone := PackedColorArray([Color(1, 1, 1, 0.0)])
	for k in HALO_BANDS:
		band_at.append((GATE_OUTER + float(k) * 4.0) / HALO_OUTER)
		band_tone.append(Color(1, 1, 1, (0.12 - float(k) * 0.018) / 0.12))
	band_at.append((GATE_OUTER + HALO_BANDS * 4.0) / HALO_OUTER)
	band_tone.append(Color(1, 1, 1, 0.0))
	bands.offsets = band_at
	bands.colors = band_tone
	_halo = _radial(bands, int(HALO_OUTER * 2.0))


static func _radial(gradient: Gradient, side: int) -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = side
	texture.height = side
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture


func _draw_door() -> void:
	var at := door_at()
	var c := _door
	_draw_gate(c, at, minf(hold / ENTER_TIME, 1.0))
	var mark := at + Vector2(0.0, -GATE_LIFT - GATE_OUTER - 24.0)
	if game.rack_revealed:
		c.draw_circle(mark, 6.0, Color(0.05, 0.1, 0.14, 0.85))
		c.draw_string(ThemeDB.fallback_font, mark + Vector2(-3.5, 4.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GLOW)
	if phase == Phase.RUNNING:
		_draw_life(c, mark + Vector2(-14.0, -14.0), 28.0)
	if _note_left > 0.0 and _note != "":
		_draw_note(c, at + Vector2(0.0, 34.0), _note)
	elif game.focus.distance_to(game.rack_spot) < 90.0:
		_draw_note(c, at + Vector2(0.0, 34.0), Lang.t("Hier summt etwas …"))


## Das Tor (Füße an at + (0, 16)): Sockel, Wirbel (blaue Wellen laufen nach innen, drei Spiralarme drehen sich), Ring in den
## Farben des Ortes mit einer langsam drehenden Zeichenspur, Chevrons ringsum, oben die 42. charge 0 bis 1: Wer darauf steht,
## lässt die Chevrons nacheinander einrasten, der Wirbel dreht schneller und wird heller.
func _draw_gate(c: CanvasItem, where: Vector2, charge: float) -> void:
	# Relativ zur Tür zeichnen: im Raum (50.000 px) scheitern kleine Dreiecke sonst an der 32-Bit-Rechnung
	c.draw_set_transform(where)
	var at := Vector2.ZERO
	var look: Array = DOORS.get(str(game.map.get("id", "")), DOORS["buero"])
	var frame: Color = look[0]
	var track: Color = look[1]
	var edge := frame.darkened(0.55)
	var mid := at - Vector2(0.0, GATE_LIFT)
	var t := _clock_fx
	var pulse := 0.5 + 0.5 * sin(t * 2.4)
	# Sockel: zwei Stufen, vorne eine Reihe Lichter
	var foot := at.y + 16.0
	c.draw_rect(Rect2(Vector2(at.x - 30.0, foot - 2.0), Vector2(60.0, 8.0)), Color(0, 0, 0, 0.35))
	c.draw_rect(Rect2(Vector2(at.x - 26.0, foot - 4.0), Vector2(52.0, 6.0)), edge)
	c.draw_rect(Rect2(Vector2(at.x - 26.0, foot - 4.0), Vector2(52.0, 2.0)), frame)
	c.draw_rect(Rect2(Vector2(at.x - 20.0, foot - 8.0), Vector2(40.0, 5.0)), frame.darkened(0.3))
	c.draw_rect(Rect2(Vector2(at.x - 20.0, foot - 8.0), Vector2(40.0, 1.0)), frame.lightened(0.25))
	if _lamps.size() != 10:
		_lamps.resize(10)
		_lamp_tones.resize(5)
	for k in 5:
		var on := int(t * 2.0 + k) % 5 != 0 or charge > 0.0
		var x := at.x - 18.0 + k * 9.0
		_lamps[k * 2] = Vector2(x, foot - 0.5)
		_lamps[k * 2 + 1] = Vector2(x + 2.0, foot - 0.5)
		_lamp_tones[k] = Color(GLOW, 0.95 if on else 0.3)
	c.draw_multiline_colors(_lamps, _lamp_tones, 1.0)
	# Wirbel
	c.draw_circle(mid, GATE_INNER, Color(0.03, 0.1, 0.32))
	var waves := 6
	for k in waves:
		var phase := fposmod(float(k) / float(waves) - t * (0.45 + 0.6 * charge), 1.0)
		c.draw_arc(mid, maxf(GATE_INNER * phase, 1.0), 0.0, TAU, 32, Color(0.25, 0.65, 1.0, 0.25 + 0.45 * (1.0 - phase)), 2.0)
	# Drei Spiralarme aus je sieben Strichen, ein Aufruf
	var spin := t * (0.8 + 2.5 * charge)
	var n := 0
	for arm in 3:
		var last := mid + Vector2.from_angle(spin + float(arm) * TAU / 3.0) * GATE_INNER * 0.15
		for j in range(1, 8):
			var f := float(j) / 7.0
			var next := mid + Vector2.from_angle(spin + float(arm) * TAU / 3.0 + f * 2.2) * GATE_INNER * (0.15 + 0.8 * f)
			_spiral[n] = last
			_spiral[n + 1] = next
			n += 2
			last = next
	c.draw_multiline(_spiral, Color(0.75, 0.95, 1.0, 0.35 + 0.25 * pulse), 1.0)
	c.draw_circle(mid, 3.0 + 2.0 * pulse + 3.0 * charge, Color(0.85, 0.97, 1.0, 0.9))
	# Ring
	var band := GATE_OUTER - GATE_INNER
	c.draw_arc(mid, GATE_INNER + band * 0.5, 0.0, TAU, 48, frame, band)
	c.draw_arc(mid, GATE_INNER + band * 0.5, 0.0, TAU, 48, track.darkened(0.25), 2.0)
	# die Zeichenspur in einem Aufruf über einen festen Puffer (Codex-Review PR #79)
	for k in GLYPHS:
		var angle := float(k) / GLYPHS * TAU - t * (0.15 + 0.6 * charge)
		var dir := Vector2.from_angle(angle)
		_glyph_marks[k * 2] = mid + dir * (GATE_INNER + 2.5)
		_glyph_marks[k * 2 + 1] = mid + dir * (GATE_INNER + band - 2.5)
	c.draw_multiline(_glyph_marks, track, 1.0)
	c.draw_arc(mid, GATE_OUTER, 0.0, TAU, 48, edge, 1.0)
	c.draw_arc(mid, GATE_INNER, 0.0, TAU, 48, edge, 1.0)
	# Chevrons: im Stand rasten sie nacheinander ein, ohne Figur läuft langsam ein Licht um (alle in einer Dreiecksliste)
	chevrons(mid, charge, t, edge, frame.lightened(0.15))
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _chev_index, _chev_points, _chev_colors)
	# Oben auf dem Ring: Plakette mit der 42
	var plate := Rect2(mid + Vector2(-9.0, -GATE_OUTER - 9.0), Vector2(18.0, 9.0))
	c.draw_rect(plate, edge)
	c.draw_rect(plate.grow(-1.0), Color(0.04, 0.07, 0.1))
	c.draw_string(ThemeDB.fallback_font, plate.position + Vector2(3.0, 8.0), "42", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, GLOW)
	c.draw_set_transform(Vector2.ZERO)


## Die Chevrons als Dreiecksliste (_chev_points, _chev_colors; je Chevron Rand und Licht, zwei Dreiecke): im Stand (charge)
## eingerastet orange, sonst ein umlaufendes Licht (t). Auch für Tests.
func chevrons(mid: Vector2, charge: float, t: float, edge: Color, dim: Color) -> void:
	var locked := int(charge * CHEVRONS + 0.001)
	var idle := int(t * 1.5) % CHEVRONS
	for k in CHEVRONS:
		var angle := -PI * 0.5 + float(k) / CHEVRONS * TAU
		var dir := Vector2.from_angle(angle)
		var side := dir.orthogonal()
		var tip := mid + dir * (GATE_INNER + 1.0)
		var back := mid + dir * (GATE_OUTER + 4.0)
		var lit := k < locked if charge > 0.0 else (k == idle or k == 0)
		var light := Color(1.0, 0.55, 0.2) if lit else dim
		var v := k * 6
		_chev_points[v] = back + side * 5.0
		_chev_points[v + 1] = back - side * 5.0
		_chev_points[v + 2] = tip
		_chev_points[v + 3] = back + side * 3.5 - dir
		_chev_points[v + 4] = back - side * 3.5 - dir
		_chev_points[v + 5] = tip + dir * 3.0
		for j in 3:
			_chev_colors[v + j] = edge
			_chev_colors[v + 3 + j] = light


## Ist der Ausgang im Raum im Bild (mit DRAW_MARGIN für den Schein)? Sonst zeichnet _draw_room ihn nicht.
func exit_in_view() -> bool:
	return game.view_rect().grow(DRAW_MARGIN).has_point(EXIT)


func _draw_note(c: CanvasItem, at: Vector2, text: String) -> void:
	var font := Art.font()
	var size := Art.small_size()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var box := Rect2(at - Vector2(width * 0.5 + 3.0, size * 0.5 + 2.0), Vector2(width + 6.0, size + 4.0))
	c.draw_rect(box, Color(0.04, 0.06, 0.09, 0.8))
	c.draw_string(font, Vector2(box.position.x + 3.0, box.end.y - 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, GLOW)


func _draw_life(c: CanvasItem, at: Vector2, width: float) -> void:
	var share := clampf(hp / hp_max, 0.0, 1.0)
	c.draw_rect(Rect2(at, Vector2(width, 4.0)), Color(0.05, 0.05, 0.08, 0.85))
	var tone := GLOW if share > 0.35 else Color(1.0, 0.4, 0.35)
	c.draw_rect(Rect2(at + Vector2(1.0, 1.0), Vector2((width - 2.0) * share, 2.0)), tone)


## Boden, Wände, Racks, Schächte und Server; ringsum Dunkel (der Raum liegt „extra wo“).
func _draw_room() -> void:
	var c := _room
	var r := area()
	var dark := Color(0.01, 0.01, 0.02)
	var far := 2400.0
	c.draw_rect(Rect2(r.position - Vector2(far, far), Vector2(r.size.x + far * 2.0, far)), dark)
	c.draw_rect(Rect2(Vector2(r.position.x - far, r.end.y), Vector2(r.size.x + far * 2.0, far)), dark)
	c.draw_rect(Rect2(Vector2(r.position.x - far, r.position.y), Vector2(far, r.size.y)), dark)
	c.draw_rect(Rect2(Vector2(r.end.x, r.position.y), Vector2(far, r.size.y)), dark)
	var lit := phase != Phase.FALLEN
	var inner := Rect2(CENTER - HALF, HALF * 2.0)
	# Boden: dunkle Doppelboden-Platten
	c.draw_rect(inner, Color(0.09, 0.10, 0.13) if lit else Color(0.04, 0.04, 0.05))
	# Bodenraster, Kaltgänge aus Lochplatten und gestrichelte Laufwege: feste Geometrie, einmal gebaut und je Art in einem
	# Aufruf gezeichnet (vorher einige hundert Einzelaufrufe je Bild, Codex-Review PR #79)
	if _floor_grid.is_empty():
		_build_floor()
	c.draw_multiline(_floor_grid, Color(0.14, 0.16, 0.2, 0.7), 1.0)
	c.draw_multiline(_floor_plates, Color(0.13, 0.15, 0.19) if lit else Color(0.06, 0.06, 0.07), FLOOR_TILE - 4.0)
	c.draw_multiline(_floor_holes, Color(0.07, 0.08, 0.1), 2.0)
	c.draw_multiline(_floor_paths, Color(0.55, 0.45, 0.15, 0.35), 2.0)
	# Wände: oben die Front, an den Seiten und unten dünn
	var wall := Color(0.2, 0.22, 0.27)
	var front := Color(0.28, 0.31, 0.37)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, WALL_TOP)), front)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 4.0)), wall)
	c.draw_rect(Rect2(Vector2(r.position.x, r.position.y), Vector2(WALL, r.size.y)), wall)
	c.draw_rect(Rect2(Vector2(r.end.x - WALL, r.position.y), Vector2(WALL, r.size.y)), wall)
	c.draw_rect(Rect2(Vector2(r.position.x, r.end.y - WALL), Vector2(r.size.x, WALL)), wall)
	# Racks an der oberen Wand und unten links und rechts der Tür (nur Bild, im Weg stehen sie nicht), mit LEDs (langsam,
	# unter 3 Hz): Gehäuse und Rahmen fest, je Art ein Aufruf; die LEDs je Farbe einer (Codex-Review PR #79)
	if _rack_tall.is_empty():
		_build_racks()
	c.draw_multiline(_rack_tall, Color(0.12, 0.13, 0.16), 34.0)
	c.draw_multiline(_rack_low, Color(0.12, 0.13, 0.16), 12.0)
	c.draw_multiline(_rack_edges, Color(0.05, 0.05, 0.07), 1.0)
	_leds_on.clear()
	_leds_off.clear()
	for k in _led_spots.size():
		var spot: Vector2 = _led_spots[k]
		var on := lit and int(_clock_fx * _led_rate[k] + _led_shift[k]) % _led_cycle[k] != 0
		var into := _leds_on if on else _leds_off
		into.append(spot)
		into.append(spot + Vector2(2.0, 0.0))
	# leere Listen lehnt draw_multiline ab (FALLEN: alle aus)
	if not _leds_on.is_empty():
		c.draw_multiline(_leds_on, Color(0.4, 1.0, 0.6), 1.0)
	if not _leds_off.is_empty():
		c.draw_multiline(_leds_off, Color(0.15, 0.2, 0.18), 1.0)
	# Schächte links und rechts: Gitter, der nächste blinkt vor dem Schub
	for k in 2:
		var mouth: Vector2 = SHAFTS[k]
		var grate := Rect2(Vector2((r.position.x if k == 0 else r.end.x - WALL) - 2.0, mouth.y - 18.0), Vector2(WALL + 4.0, 36.0))
		c.draw_rect(grate, Color(0.02, 0.02, 0.03))
		for bar in 5:
			c.draw_line(grate.position + Vector2(0.0, 4.0 + bar * 7.0), grate.position + Vector2(grate.size.x, 4.0 + bar * 7.0), Color(0.35, 0.37, 0.42), 1.0)
		if phase == Phase.RUNNING and k == next_shaft and burst_left <= SHAFT_WARN:
			var blink := 0.5 + 0.5 * sin(_clock_fx * TAU * 2.0)
			c.draw_rect(grate.grow(3.0), Color(1.0, 0.4, 0.3, 0.25 + 0.4 * blink), false, 2.0)
	# Tür unten in der Mitte: der Weg zurück; nur im Bild (Codex volle Runde 16.12.2026)
	if exit_in_view():
		var pulse := 0.5 + 0.5 * sin(_clock_fx * 2.4)
		c.draw_circle(EXIT + Vector2(0.0, 8.0), 40.0, Color(GLOW, 0.05 + 0.04 * pulse))
		_draw_gate(c, EXIT, minf(hold / ENTER_TIME, 1.0) if inside else 0.0)
	# Der Server: golden glühend, solange er läuft
	var glow := 0.5 + 0.5 * sin(_clock_fx * TAU * 0.8)
	if lit:
		c.draw_circle(SERVER + Vector2(0.0, 6.0), 26.0 + 3.0 * glow, Color(1.0, 0.82, 0.3, 0.10 + 0.08 * glow))
	var box := Rect2(SERVER + Vector2(-12.0, -18.0), Vector2(24.0, 34.0))
	c.draw_rect(Rect2(box.position + Vector2(1.0, 32.0), Vector2(22.0, 4.0)), Color(0, 0, 0, 0.4))
	c.draw_rect(box, Color(0.16, 0.17, 0.21))
	c.draw_rect(box, Color(0.04, 0.04, 0.06), false, 1.0)
	for row in 6:
		var led := Color(1.0, 0.82, 0.3) if lit and int(_clock_fx * 2.0 + row) % 3 != 0 else Color(0.25, 0.2, 0.1)
		if phase == Phase.FALLEN:
			led = Color(0.6, 0.1, 0.08) if row % 2 == 0 else Color(0.1, 0.05, 0.05)
		c.draw_rect(Rect2(box.position + Vector2(4.0, 3.0 + row * 5.0), Vector2(16.0, 3.0)), Color(0.09, 0.1, 0.12))
		c.draw_rect(Rect2(box.position + Vector2(5.0 + float(row * 4 % 10), 4.0 + row * 5.0), Vector2(2.0, 1.0)), led)


## Über allem: Leben des Servers, die Uhr als Ring, Hinweise an der Tür; gefallen ist es dunkel.
func _draw_top() -> void:
	var c := _top
	if phase == Phase.FALLEN:
		c.draw_rect(area(), Color(0.0, 0.0, 0.02, 0.55))
	if phase == Phase.RUNNING:
		_draw_life(c, SERVER + Vector2(-20.0, -30.0), 40.0)
		var share := clampf(clock / DURATION, 0.0, 1.0)
		c.draw_arc(SERVER + Vector2(0.0, 2.0), 30.0, -PI * 0.5 + TAU * share, -PI * 0.5 + TAU, 48, Color(GLOW, 0.8), 2.0)
		var secs := str(ceili(left()))
		c.draw_string(Art.font(), SERVER + Vector2(-8.0, -36.0), secs, HORIZONTAL_ALIGNMENT_CENTER, 16.0, Art.small_size(), GLOW)
	if _note_left > 0.0 and _note != "":
		_draw_note(c, EXIT + Vector2(0.0, -GATE_LIFT - GATE_OUTER - 20.0), _note)
	elif phase in [Phase.HELD, Phase.FALLEN]:
		_draw_note(c, EXIT + Vector2(0.0, -GATE_LIFT - GATE_OUTER - 20.0),
			Lang.t("Zurück an die Arbeit in %d s") % maxi(ceili(linger), 0))
