class_name Minimap
extends Control
## Kleine Karte unten links (Wunsch von chrizz, 0.17.8): wo seltene Funde liegen, in der Farbe ihres Bildes. Koffer gold,
## Token-Cache türkis, Magnet rot und blinkend, Pizza orange, Not-Aus rot mit gelbem Rand und blinkend; Tokens nicht.
## Die Mitte ist die Mitte der Figuren (im Koop je Figur ein Punkt in ihrer Farbe), der helle Rahmen zeigt, was gerade
## im Bild ist. Was weiter weg liegt, steht blasser am Rand, in seiner Richtung. Seit 0.17.17 (Wunsch von chrizz) auch die
## Bosse: Endbosse, CFO und die Boss-Ereignisse (Zwillinge, Heuschrecken-Partner, CEO), größer und rot wie der
## Lebensbalken des Bosses. Der fliehende wirtschaftlich Berechtigte der Holding (Steueroase) größer und pink.
##
## Im Metaverse (WrapRule) zeigt sie die ganze Zelle, die Welt im Pac-Man-Stil: Alles steht an seinem Platz in der Zelle, der
## Rahmen ist das Portal (Pink und Cyan, ein heller Strich läuft um), durch das man auf die andere Seite springt.
##
## Seit 0.32 (Praktikanten): Hat man dem Praktikanten weit draußen nahe gekommen (Internship.REVEAL, Game.intern_revealed), steht
## ein kleines goldenes „?“ am Rand in seiner Richtung (MapView.intern_marker, im Metaverse am Rand der Zelle). Ein Klick oder
## Tippen auf die Minimap öffnet die Kartenansicht (Game.open_map, MapView); der Daumenstick lässt die Fläche aus (Hud._on_buttons).
##
## Leistung: neu gezeichnet zehnmal je Sekunde (die Punkte wandern langsam, ein Kartenpixel sind SCALE Spielpixel), nur
## aus Rechtecken, also ein Zeichenaufruf; die Felder der Funde lokal.

const SIZE := Vector2(96, 54)
## Spielpixel der Welt je Pixel der Karte: 96 × 54 zeigen etwa die doppelte Bildbreite
const SCALE := 14.0
const REDRAW := 0.1
const BACKGROUND := Color(0.04, 0.04, 0.07, 0.62)
const VIEW := Color(1.0, 1.0, 1.0, 0.2)
const COLORS := {Pickups.CHEST: Color("#ffd35a"), Pickups.OVEN: Color("#ff9a2b"), Pickups.VAULT: Color("#73e6ff"), Pickups.CACHE: Color("#5fd3ff"), Pickups.MAGNET: Color("#e0403c"),
	Pickups.PIZZA: Color("#f0a040"), Pickups.NOTAUS: Color("#e0403c")}
const NOTAUS_RING := Color("#f7d04a")
const BOSS := Color("#e0403c")
const BOSS_RING := Color("#ff9a8a")
## Mauern der Gebäude (Walls), blass unter allem anderen
const WALL := Color(0.66, 0.72, 0.84, 0.55)

var game: Game
var timer := 0.0
## Für einen Zeichendurchgang: Mitte der Karte, im Metaverse die Zelle samt Maßstab und Lage auf der Karte
var _center := Vector2.ZERO
var _cell := Rect2()
var _cell_scale := SCALE
var _cell_at := Vector2.ZERO
## Für einen Zeichendurchgang: im Metaverse und nicht in Rack 42 (dort die normale Projektion um die Figuren)
var _torus := false


func _init(game_: Game) -> void:
	game = game_
	custom_minimum_size = SIZE
	size = SIZE
	# Anklickbar: öffnet die Kartenansicht (auf Touch tippt man sie an)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_label_tip()
	InputPrompts.watch(_label_tip)


## Tipp: Karte öffnen, mit der Taste (mit Gamepad dem Knopf) dahinter.
func _label_tip() -> void:
	tooltip_text = Lang.t("Karte öffnen") + " " + Controls.prompt("map")


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		game.open_map()


func _process(delta: float) -> void:
	timer -= delta
	if timer <= 0.0:
		timer = REDRAW
		queue_redraw()


## Ort auf der Karte für einen Punkt der Welt (Mitte der Karte = Mitte der Figuren).
static func to_map(world: Vector2, center: Vector2) -> Vector2:
	return (world - center) / SCALE + SIZE * 0.5


## Metaverse: die Zelle der Figuren auf die Karte legen (Zelle, Maßstab, Lage); liefert den Rahmen um sie.
func _fit_cell() -> Rect2:
	_cell = game.wrap.cell_rect()
	_cell_scale = maxf(WrapRule.PERIOD.x / (SIZE.x - 6.0), WrapRule.PERIOD.y / (SIZE.y - 6.0))
	_cell_at = ((SIZE - WrapRule.PERIOD / _cell_scale) * 0.5).round()
	return Rect2(_cell_at, WrapRule.PERIOD / _cell_scale)


## Ort auf der Karte in diesem Zeichendurchgang: im Metaverse in der Zelle (jedes Abbild an denselben Platz), in Rack 42 auch
## dort um die Figuren (der Raum liegt außerhalb der Torus-Periode, Codex volle Runde 16.12.2026).
func _map(world: Vector2) -> Vector2:
	if not _torus:
		return to_map(world, _center)
	return (WrapRule.in_cell(world, _cell) - _cell.position) / _cell_scale + _cell_at


func _draw() -> void:
	if game == null or game.pickups == null:
		return
	var area := Rect2(Vector2.ZERO, SIZE)
	draw_rect(area, BACKGROUND)
	UiTheme.outline(self, area, UiTheme.EDGE)
	_begin()
	var view := game.view_rect()
	var inner := area.grow(-3.0)
	var shown: Rect2
	if _torus:
		# Metaverse: die ganze Zelle, eingerahmt vom Portal; der helle Rahmen ist das Bild in ihr
		var frame := _fit_cell()
		inner = frame
		_draw_portal(frame)
		shown = Rect2((view.position - _cell.position) / _cell_scale + _cell_at, view.size / _cell_scale).intersection(frame)
	else:
		shown = Rect2(to_map(view.position, _center), view.size / SCALE).intersection(area.grow(-1.0))
	_draw_walls(inner)
	if shown.has_area():
		UiTheme.outline(self, shown, VIEW)
	# Funde: blinkende (Magnet, Not-Aus) dreimal je Sekunde; was außerhalb liegt, blasser am Rand
	var pk := game.pickups
	var alive := pk.alive
	var kind := pk.kind
	var px := pk.px
	var py := pk.py
	var lit := int(game.time * 3.0) % 2 == 0
	for i in pk.high:
		var k := kind[i]
		if alive[i] == 0 or k == Pickups.TOKEN or not COLORS.has(k):
			continue
		if (k == Pickups.MAGNET or k == Pickups.NOTAUS) and not lit:
			continue
		if not shows(Vector2(px[i], py[i])):
			continue
		var at := _map(Vector2(px[i], py[i]))
		var color: Color = COLORS[k]
		if not inner.has_point(at):
			at = at.clamp(inner.position, inner.end)
			color.a = 0.6
		var spot := Rect2((at - Vector2(1.5, 1.5)).round(), Vector2(3, 3))
		draw_rect(spot.grow(1.0), NOTAUS_RING if k == Pickups.NOTAUS else Color(0.02, 0.02, 0.04, 0.9 * color.a))
		draw_rect(spot, color)
	# Bosse über den Funden, unter den Figuren
	var e := game.enemies
	if e != null:
		var flags := e.flags
		var states := e.state
		for i in e.high:
			var f := flags[i]
			if states[i] != Enemies.ALIVE or not (f & EnemyTypes.F_BOSS
					or (f & EnemyTypes.F_ELITE and f & EnemyTypes.F_STEERED)) or not shows(Vector2(e.px[i], e.py[i])):
				continue
			var at := _map(Vector2(e.px[i], e.py[i]))
			var color := BOSS
			var ring := BOSS_RING
			if not inner.has_point(at):
				at = at.clamp(inner.position, inner.end)
				color.a = 0.7
				ring.a = 0.7
			if e.kind[i] == EnemyTypes.OWNER:
				# Der fliehende wirtschaftlich Berechtigte größer und pink wie seine Markierung im Bild, mit hellem Rand,
				# der im Takt der Funde (1,5 Hz) an- und ausgeht
				var big := Rect2((at - Vector2(3.5, 3.5)).round(), Vector2(7, 7))
				draw_rect(big.grow(1.0), Color.WHITE if lit else Color(0.02, 0.02, 0.04, 0.9))
				draw_rect(big, Holding.OWNER_MARK)
				continue
			# Riesen (Körper über Enemies.MAX_RADIUS, der Hochfrequenzhändler) als größerer Punkt
			var half := 4.5 if e.radius[i] > Enemies.MAX_RADIUS else 2.5
			var spot := Rect2((at - Vector2(half, half)).round(), Vector2(half, half) * 2.0)
			draw_rect(spot.grow(1.0), ring)
			draw_rect(spot, color)
	_draw_intern(inner)
	_draw_merge(inner)
	var rack := rack_on_map(inner)
	if rack != Vector2.INF:
		MapView.draw_question(self, rack, 1.0, Color(Rack42.GLOW, 0.75 + 0.25 * sin(game.time * 6.0)))
	# Figuren zuletzt, obenauf
	var coop := game.players.size() > 1
	for figure in game.players:
		var at := _map(figure.position).clamp(inner.position, inner.end)
		var spot := Rect2((at - Vector2(1.5, 1.5)).round(), Vector2(3, 3))
		draw_rect(spot.grow(1.0), Color(0.02, 0.02, 0.04, 0.9))
		draw_rect(spot, figure.color() if coop else UiTheme.INK)


## Für einen Zeichendurchgang (und Tests): Mitte und Projektion; im Metaverse außerhalb von Rack 42 die Zelle.
func _begin() -> void:
	_center = game.focus
	_torus = game.wrap != null and not game.in_rack()
	if _torus:
		_fit_cell()


## Wo ein Punkt der Welt jetzt auf der Minimap steht (Tests).
func spot_of(world: Vector2) -> Vector2:
	_begin()
	return _map(world)


## Zeichnet die Minimap diesen Fund oder Boss? In Rack 42 nur, was im Raum liegt: Draußen ist nichts erreichbar (Codex volle
## Runde 16.12.2026: vorher drängten sich die Funde von draußen am Rand oder lagen im Metaverse scheinbar im Raum).
func shows(world: Vector2) -> bool:
	return not game.in_rack() or Rack42.area().has_point(world)


## Mauern der Gebäude in Reichweite der Karte (Walls.outline_rects), je Wandstück ein Rechteck, mindestens ein Pixel breit.
func _draw_walls(inner: Rect2) -> void:
	var walls := game.walls
	if walls == null or not walls.active() or game.wrap != null or game.in_rack():
		return
	var half := SIZE * 0.5 * SCALE
	for rect in walls.outline_rects(Rect2(_center - half, half * 2.0)):
		var a := to_map(rect.position, _center)
		var b := to_map(rect.end, _center)
		var spot := Rect2(a.round(), (b - a).round().max(Vector2.ONE)).intersection(inner)
		if spot.has_area():
			draw_rect(spot, WALL)


## Der Praktikant weit draußen (nur, wenn Game.intern_revealed): ein kleines goldenes „?“, das sanft blinkt. Er liegt immer
## weit weg: am Rand in seiner Richtung von der Mitte (ein Strahl, nicht die nächste Ecke).
func _draw_intern(inner: Rect2) -> void:
	var at := intern_on_map(inner)
	if at != Vector2.INF:
		MapView.draw_question(self, at, 1.0, Color(UiTheme.GOLD, 0.75 + 0.25 * sin(game.time * 6.0)))


## Der Merge-Request weit draußen (Fusions-Fund, nur wenn Game.merge_revealed): ein kleines „?“ in Fusionslila, im selben Takt.
func _draw_merge(inner: Rect2) -> void:
	var at := merge_on_map(inner)
	if at != Vector2.INF:
		MapView.draw_question(self, at, 1.0, Color(MergeFund.GLOW, 0.75 + 0.25 * sin(game.time * 6.0)))


## Wo das „?“ des Praktikanten auf der Karte steht (Vector2.INF: keins, solange Game.intern_revealed fehlt); inner ist die
## Fläche, in der Dinge stehen (sonst der Rahmen der Zelle im Metaverse). Auch für Tests.
func intern_on_map(inner: Rect2 = Rect2(Vector2(3, 3), SIZE - Vector2(6, 6))) -> Vector2:
	return _marker_on_map(MapView.intern_marker(game), inner)


## Dasselbe für den Merge-Request (Game.merge_revealed).
func merge_on_map(inner: Rect2 = Rect2(Vector2(3, 3), SIZE - Vector2(6, 6))) -> Vector2:
	return _marker_on_map(MapView.merge_marker(game), inner)


## Dasselbe für die Tür nach Rack 42 (Game.rack_revealed).
func rack_on_map(inner: Rect2 = Rect2(Vector2(3, 3), SIZE - Vector2(6, 6))) -> Vector2:
	return _marker_on_map(MapView.rack_marker(game), inner)


## Wo ein Fund weit draußen (MapView.intern_marker, merge_marker) auf der Karte steht: am Rand in seiner Richtung von der Mitte
## (ein Strahl, nicht die nächste Ecke), im Metaverse an seinem Platz in der Zelle.
func _marker_on_map(marker: Vector2, inner: Rect2) -> Vector2:
	if marker == Vector2.INF:
		return Vector2.INF
	var at: Vector2
	if game.wrap != null:
		# Im Metaverse steht er schon an seinem Platz in der Zelle oder, in einer anderen Kopie der Welt, an ihrem Rand
		inner = _fit_cell()
		at = (marker - _cell.position) / _cell_scale + _cell_at
	else:
		at = to_map(marker, game.focus)
		if not inner.has_point(at):
			at = MapView.edge_point(SIZE * 0.5, at - SIZE * 0.5, inner)
	return at.clamp(inner.position + Vector2(3.0, 4.0), inner.end - Vector2(3.0, 4.0)).round()


## Metaverse: das Portal als Rahmen der Zelle, Pink außen, Cyan innen, ein heller Strich läuft um (fließend, kein Blinken).
func _draw_portal(frame: Rect2) -> void:
	draw_portal(self, frame, game.time, game.glitch.level() if game.glitch != null else GlitchRule.FULL)


## Das Portal um einen Rahmen, auf der Minimap und der Kartenansicht (MapView); time ist die Spielzeit, level die Stufe der
## Glitch-Optik (GlitchRule: aus, und der Strich steht).
static func draw_portal(canvas_item: CanvasItem, frame: Rect2, time: float, level: int) -> void:
	UiTheme.outline(canvas_item, frame.grow(1.0), Color(WrapRule.PINK, 0.95))
	UiTheme.outline(canvas_item, frame, Color(WrapRule.CYAN, 0.7))
	var around := 2.0 * (frame.size.x + frame.size.y)
	var run := 0.0 if level == GlitchRule.OFF else fposmod(time * 40.0, around)
	for k in 2:
		var at := fposmod(run + around * 0.5 * k, around)
		var spot: Vector2
		if at < frame.size.x:
			spot = frame.position + Vector2(at, -1.0)
		elif at < frame.size.x + frame.size.y:
			spot = frame.position + Vector2(frame.size.x, at - frame.size.x)
		elif at < 2.0 * frame.size.x + frame.size.y:
			spot = frame.position + Vector2(2.0 * frame.size.x + frame.size.y - at, frame.size.y)
		else:
			spot = frame.position + Vector2(-1.0, around - at)
		canvas_item.draw_rect(Rect2((spot - Vector2(1.5, 1.5)).round(), Vector2(3, 3)), Color(1.0, 0.92, 1.0, 0.95))
