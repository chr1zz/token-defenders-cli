class_name MapView
extends Control
## Kartenansicht (M, am Gamepad die Ansichtstaste, auf Touch die Minimap antippen; seit 0.32, Game.open_map): die große Karte
## über dem Bild. Zeigt die erkundete Fläche (Explored: alles, was schon im Bild war) als Kacheln in einer Farbe des Ortes,
## den Start, die Figuren, Koffer und Funde in den Farben der Minimap (Tokens nicht), lebende Bosse, den Rahmen des
## aktuellen Bildes und, sobald man dem Praktikanten weit draußen nahe kam (Internship.REVEAL, Game.intern_revealed), ein
## goldenes „?“ an seiner Stelle, ebenso ein „?“ in Fusionslila für den Merge-Request (MergeFund.REVEAL,
## Game.merge_revealed). Oben steht der Ort, unten die Gerüchte (Game.intern_rumor, solange er nicht gefunden ist, und
## Game.merge_rumor, solange der Merge-Request liegt) und der Knopf zum Schließen mit der Taste dahinter (Controls.prompt, mit
## Gamepad der Knopf).
##
## Die Runde steht derweil (State.PAUSED, wie bei der Turbo-Warnung); online läuft sie weiter, die Tafel liegt dann nur
## darüber (Game.open_map). Geschlossen wird mit M, Esc, P, B, der Ansichts- oder Menütaste (Game._unhandled_input) oder dem
## Knopf; die Tafel selbst lauscht auf nichts.
##
## Der Maßstab passt zu allem, was die Karte fassen muss: erkundete Felder, Start, Figuren und das „?“, mit Rand, im
## Seitenverhältnis der Fläche, höchstens MAX_ZOOM (zu Beginn sind nur ein paar Felder erkundet). Ein Feld ist, solange es
## mehr als SNAP_FROM Pixel groß wird, ganze Pixel groß, damit die Kacheln gleich aussehen. Im Metaverse (WrapRule) immer
## die ganze Zelle wie auf der Minimap, mit dem Portal als Rahmen; ein „?“ in einer anderen Kopie der Welt steht am
## Rand der Zelle, in seiner Richtung von den Figuren.
##
## Leistung: Die Kacheln sind ein Bild, ein Pixel je Feld (Explored.to_image), das die Grafikkarte vergrößert und nur neu
## entsteht, wenn Felder dazukommen; neu gezeichnet wird zehnmal je Sekunde (das „?“ pulsiert), solange die Tafel offen ist.

signal closed

## Rand um alles, was die Karte fassen muss (Weltpixel), größter Maßstab (Pixel der Karte je Weltpixel), ab wie vielen
## Pixeln je Feld die Felder ganzzahlig groß werden, Takt des Neuzeichnens, Rand der Tafel
const MARGIN := 128.0
const MAX_ZOOM := 0.5
const SNAP_FROM := 6.0
const REDRAW := 0.1
const SIDE := 12.0
const PAPER := Color(0.035, 0.04, 0.075, 0.94)
const SHADOW := Color(0.02, 0.02, 0.04, 0.9)
const VIEW := Color(1.0, 1.0, 1.0, 0.5)
## Die Kacheln je Ort (Farbe des Bodens, heller und kräftiger, damit Figuren und Funde sich abheben); sonst DEFAULT_TILE
const TILES := {"buero": Color("#456a9e"), "rechenzentrum": Color("#3f7f94"), "fabrik": Color("#7a7058"),
	"zentrale": Color("#78688a"), "campus": Color("#4a8a7c"), "halle": Color("#8a5e48"), "oase": Color("#b9a46c"),
	"metaverse": Color("#6a58b4"), "handelssaal": Color("#d6b88a"), "singularitaet": Color("#3a4e8c")}
const DEFAULT_TILE := Color("#456a9e")
## Mauern erkundeter Gebäude (Walls), hell über den Kacheln
const WALL := Color(0.86, 0.9, 0.98, 0.8)
## Ein „?“ aus 3 × 5 Bildpunkten
const QUESTION := ["###", "..#", ".#.", "...", ".#."]

var game: Game
var title: Label
var canvas: Control
var rumor_label: Label
var back_button: Button
var opened_at := 0
## Die Kacheln als Bild und für welche Felder (Explored.version) es gebaut ist
var tiles: ImageTexture
var tiles_version := -1
var tiles_map := ""
var _timer := 0.0
## Für einen Zeichendurchgang: die Welt, die die Fläche zeigt (im Metaverse die Zelle), Maßstab, Lage der Fläche darin
var _world := Rect2()
var _scale := 1.0
var _offset := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.94))
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(SIDE))
	add_child(margin)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(list)
	title = UiTheme.heading("")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	canvas = Control.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.custom_minimum_size = Vector2(0, 60)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_map)
	canvas.resized.connect(canvas.queue_redraw)
	list.add_child(canvas)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(bottom)
	rumor_label = UiTheme.label("", 13, UiTheme.GOLD)
	rumor_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rumor_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rumor_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(rumor_label)
	back_button = UiTheme.button("")
	back_button.custom_minimum_size.x = 140.0
	back_button.size_flags_vertical = Control.SIZE_SHRINK_END
	back_button.pressed.connect(_back)
	bottom.add_child(back_button)
	_label_back()
	InputPrompts.watch(_label_back)
	visible = false


## Mit der Taste (oder dem Knopf am Gamepad) dahinter, wie die anderen Tafeln.
func _label_back() -> void:
	back_button.text = Lang.t("Zurück") + "  " + Controls.prompt("map")


## Öffnen: Ort, Gerücht und Beschriftung frisch, Fokus auf den Knopf.
func open() -> void:
	title.text = Maps.place(game.map) if game != null else ""
	_label_back()
	var rumor := rumor_text()
	rumor_label.text = rumor
	rumor_label.visible = rumor != ""
	if game != null and game.hud != null:
		# Mit dem Finger wenigstens so hoch wie die Knöpfe unten rechts
		back_button.custom_minimum_size.y = maxf(28.0, game.hud.buttons)
	visible = true
	opened_at = Time.get_ticks_msec()
	_timer = 0.0
	canvas.queue_redraw()
	if is_inside_tree():
		back_button.call_deferred("grab_focus")


## Die Gerüchte unten, je eine Zeile: das zum Praktikanten, solange er noch wartet (nach dem Fund steht es nicht mehr da), und das
## zum Merge-Request, solange er noch liegt (eingesammelt ist es weg); sonst leer.
func rumor_text() -> String:
	if game == null:
		return ""
	var lines: PackedStringArray = []
	if game.intern_found == "" and game.intern_rumor != "":
		lines.append(game.intern_rumor)
	if game.merge_spot != Vector2.INF and game.merge_rumor != "":
		lines.append(game.merge_rumor)
	# Rack 42 erst, wenn höchstens noch ein anderes Gerücht steht (drei passten im Spanischen nicht in 600 × 320); angesagt wurde
	# es zu Beginn ohnehin, und nahe an der Tür zeigen „?“ und Pfeil den Weg
	if game.rack_spot != Vector2.INF and game.rack_rumor != "" and lines.size() < 2:
		lines.append(game.rack_rumor)
	return "\n".join(lines)


func _back() -> void:
	# Die ersten Augenblicke zählt kein Druck (wer die Tafel mit dem Finger öffnete, trifft den Knopf nicht gleich mit)
	if not visible or Time.get_ticks_msec() - opened_at < TurboPanel.GUARD_MS:
		return
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	# In Rack 42 zeigt die Karte nichts (abseits der Welt; Game.open_map lässt sie dort nicht auf). Online kann sie offen sein,
	# wenn die anderen die Figur mit hineinnehmen: dann zu, statt Funde von draußen zu zeigen (Codex volle Runde 16.12.2026)
	if game != null and game.in_rack():
		closed.emit()
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = REDRAW
		canvas.queue_redraw()


# ---------------------------------------------------------------------------
# Was die Karte fasst

## Wo das „?“ in der Welt steht, Vector2.INF ohne: nur wenn der Praktikant weit draußen noch wartet und man ihm auf
## Game.intern_revealed nahe kam. Im Metaverse (WrapRule) sitzt er in einer Kopie der Welt, absolut weit weg: Dort liegt er,
## wenn er in der Zelle der Figuren steht, an seinem Platz, sonst am Rand der Zelle in seiner Richtung von den Figuren.
static func intern_marker(game_: Game) -> Vector2:
	return marker_of(game_, game_.intern_spot, game_.intern_revealed)


## Dasselbe für den Merge-Request weit draußen (Game.merge_spot, merge_revealed).
static func merge_marker(game_: Game) -> Vector2:
	return marker_of(game_, game_.merge_spot, game_.merge_revealed)


## Dasselbe für die Tür nach Rack 42 (Game.rack_spot, rack_revealed).
static func rack_marker(game_: Game) -> Vector2:
	return marker_of(game_, game_.rack_spot, game_.rack_revealed)


## Wo das „?“ eines Fundes weit draußen steht: an seiner Stelle, im Metaverse am Rand der Zelle, wenn er in einer anderen Kopie
## der Welt liegt; Vector2.INF, solange er nicht gezeigt wird (revealed fehlt) oder nicht (mehr) liegt.
static func marker_of(game_: Game, spot: Vector2, revealed: bool) -> Vector2:
	if not revealed or spot == Vector2.INF or not is_finite(spot.x) or not is_finite(spot.y):
		return Vector2.INF
	# In Rack 42 (abseits der Welt) zeigt die Minimap keine Funde draußen
	if game_.in_rack():
		return Vector2.INF
	if game_.wrap == null:
		return spot
	var cell := game_.wrap.cell_rect()
	if cell.has_point(spot):
		return spot
	return edge_point(game_.focus, spot - game_.focus, cell)


## Wo ein Strahl von from (innerhalb von rect) in Richtung dir den Rand von rect trifft.
static func edge_point(from: Vector2, dir: Vector2, rect: Rect2) -> Vector2:
	if dir == Vector2.ZERO:
		return from
	var reach := INF
	if dir.x > 0.0:
		reach = minf(reach, (rect.end.x - from.x) / dir.x)
	elif dir.x < 0.0:
		reach = minf(reach, (rect.position.x - from.x) / dir.x)
	if dir.y > 0.0:
		reach = minf(reach, (rect.end.y - from.y) / dir.y)
	elif dir.y < 0.0:
		reach = minf(reach, (rect.position.y - from.y) / dir.y)
	return from + dir * maxf(reach, 0.0)


## Der Ausschnitt der Welt, den die Karte zeigt: im Metaverse die Zelle der Figuren, sonst alles, was sie fassen muss (erkundete
## Felder, Start, Figuren, das „?“) mit MARGIN Rand.
func fit_rect() -> Rect2:
	if game.wrap != null:
		return game.wrap.cell_rect()
	var box := Rect2(Vector2.ZERO, Vector2.ZERO)
	for figure in game.players:
		box = box.expand(figure.position)
	var marker := intern_marker(game)
	if marker != Vector2.INF:
		box = box.expand(marker)
	marker = merge_marker(game)
	if marker != Vector2.INF:
		box = box.expand(marker)
	marker = rack_marker(game)
	if marker != Vector2.INF:
		box = box.expand(marker)
	if game.explored != null and game.explored.count() > 0:
		box = box.merge(game.explored.bounds())
	return box.grow(MARGIN)


# ---------------------------------------------------------------------------
# Zeichnen

## Ort auf der Fläche für einen Punkt der Welt (im Metaverse in der Zelle: jedes Abbild an denselben Platz, wrapped).
func to_canvas(world: Vector2, wrapped: bool = true) -> Vector2:
	if wrapped and game.wrap != null:
		world = WrapRule.in_cell(world, _world)
	return (world - _world.position) * _scale + _offset


func _fit(size: Vector2) -> void:
	_world = fit_rect()
	var room := size - Vector2(12.0, 12.0)
	_scale = minf(maxf(room.x, 1.0) / _world.size.x, maxf(room.y, 1.0) / _world.size.y)
	if game.wrap == null:
		_scale = minf(_scale, MAX_ZOOM)
	# Ganze Pixel je Feld: Sonst sind die Kacheln mal einen Pixel breiter, mal schmaler
	var cell := Explored.CELL * _scale
	if cell >= SNAP_FROM:
		_scale = floorf(cell) / Explored.CELL
	_offset = ((size - _world.size * _scale) * 0.5).round()


func _draw_map() -> void:
	if game == null or game.pickups == null or game.explored == null or game.enemies == null:
		return
	var size := canvas.size
	var area := Rect2(Vector2.ZERO, size)
	canvas.draw_rect(area, PAPER)
	UiTheme.outline(canvas, area.grow(-1.0), UiTheme.EDGE)
	if size.x < 20.0 or size.y < 20.0:
		return
	_fit(size)
	var inner := area.grow(-6.0)
	var torus := game.wrap != null
	_draw_tiles()
	_draw_walls()
	if torus:
		Minimap.draw_portal(canvas, Rect2(to_canvas(_world.position, false), _world.size * _scale), game.time,
			game.glitch.level() if game.glitch != null else GlitchRule.FULL)
	# Das Bild, das man gerade sieht
	var view := game.view_rect()
	var shown := Rect2(to_canvas(view.position, false), view.size * _scale).intersection(inner)
	if shown.has_area():
		UiTheme.outline(canvas, shown, VIEW)
	_draw_start()
	_draw_pickups(inner)
	_draw_bosses(inner)
	_draw_intern(inner)
	_draw_merge(inner)
	_draw_marker(inner, rack_marker(game), Rack42.GLOW)
	_draw_figures(inner)


## Die Kacheln: ein Bild, ein Pixel je erkundetem Feld, auf die Fläche gestreckt (nearest).
func _draw_tiles() -> void:
	var explored := game.explored
	var map_id := str(game.map.get("id", ""))
	if tiles == null or tiles_version != explored.version or tiles_map != map_id:
		tiles_version = explored.version
		tiles_map = map_id
		tiles = ImageTexture.create_from_image(explored.to_image(TILES.get(map_id, DEFAULT_TILE)))
	if explored.count() == 0:
		return
	var bounds := explored.bounds()
	if explored.is_torus():
		bounds.position = _world.position
	canvas.draw_texture_rect(tiles, Rect2(to_canvas(bounds.position, false), bounds.size * _scale), false)


## Grundrisse erkundeter Gebäude: jedes Wandstück, dessen Mitte in einem erkundeten Feld liegt (Walls.outline_rects).
func _draw_walls() -> void:
	var walls := game.walls
	if walls == null or not walls.active() or game.explored.count() == 0:
		return
	var explored := game.explored
	for rect in walls.outline_rects(explored.bounds()):
		if not explored.cells.has(explored.key_of(rect.get_center())):
			continue
		var at := to_canvas(rect.position, false)
		canvas.draw_rect(Rect2(at, (rect.size * _scale).max(Vector2.ONE)), WALL)


## Der Start (die Mitte der Welt) als helles Kreuz mit Namen.
func _draw_start() -> void:
	var at := to_canvas(Vector2.ZERO).round()
	canvas.draw_rect(Rect2(at - Vector2(4.0, 4.0), Vector2(9.0, 9.0)), SHADOW)
	canvas.draw_rect(Rect2(at - Vector2(3.0, 0.0), Vector2(7.0, 1.0)), UiTheme.INK)
	canvas.draw_rect(Rect2(at - Vector2(0.0, 3.0), Vector2(1.0, 7.0)), UiTheme.INK)
	var font := Art.font()
	var size := Art.text_size()
	var label := Lang.t("Start")
	var where := at + Vector2(8.0, float(size) * 0.25)
	canvas.draw_string_outline(font, where, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, 4, SHADOW)
	canvas.draw_string(font, where, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, UiTheme.INK)


## Koffer und Funde mit den Farben der Minimap, Tokens nicht; was außerhalb der Fläche liegt, blasser am Rand.
func _draw_pickups(inner: Rect2) -> void:
	# Die Felder lokal (heiße Schleife, wie bei der Minimap): im Spätspiel liegen über 400 Tokens herum
	var pk := game.pickups
	var alive := pk.alive
	var kind := pk.kind
	var px := pk.px
	var py := pk.py
	for i in pk.high:
		var k := kind[i]
		if alive[i] == 0 or k == Pickups.TOKEN or not Minimap.COLORS.has(k):
			continue
		var at := to_canvas(Vector2(px[i], py[i]))
		var color: Color = Minimap.COLORS[k]
		if not inner.has_point(at):
			at = at.clamp(inner.position, inner.end)
			color.a = 0.6
		var spot := Rect2((at - Vector2(2.5, 2.5)).round(), Vector2(5, 5))
		canvas.draw_rect(spot.grow(1.0), Minimap.NOTAUS_RING if k == Pickups.NOTAUS else Color(SHADOW, 0.9 * color.a))
		canvas.draw_rect(spot, color)


## Lebende Bosse wie auf der Minimap: Endbosse, CFO und die Boss-Ereignisse, der fliehende Berechtigte größer und pink.
func _draw_bosses(inner: Rect2) -> void:
	var e := game.enemies
	var flags := e.flags
	var states := e.state
	var px := e.px
	var py := e.py
	for i in e.high:
		var f := flags[i]
		if states[i] != Enemies.ALIVE or not (f & EnemyTypes.F_BOSS or (f & EnemyTypes.F_ELITE and f & EnemyTypes.F_STEERED)):
			continue
		var at := to_canvas(Vector2(px[i], py[i]))
		var color := Minimap.BOSS
		var ring := Minimap.BOSS_RING
		if not inner.has_point(at):
			at = at.clamp(inner.position, inner.end)
			color.a = 0.7
			ring.a = 0.7
		if e.kind[i] == EnemyTypes.OWNER:
			var big := Rect2((at - Vector2(4.5, 4.5)).round(), Vector2(9, 9))
			canvas.draw_rect(big.grow(1.0), Color.WHITE)
			canvas.draw_rect(big, Holding.OWNER_MARK)
			continue
		# Riesen (Körper über Enemies.MAX_RADIUS) größer
		var half := 6.5 if e.radius[i] > Enemies.MAX_RADIUS else 3.5
		var spot := Rect2((at - Vector2(half, half)).round(), Vector2(half, half) * 2.0)
		canvas.draw_rect(spot.grow(1.0), ring)
		canvas.draw_rect(spot, color)


## Das „?“ des Praktikanten: pulsierend in Gold, mit einem Schein dahinter; weiter weg als die Fläche reicht, am Rand.
func _draw_intern(inner: Rect2) -> void:
	_draw_marker(inner, intern_marker(game), UiTheme.GOLD)


## Das „?“ des Merge-Requests: wie das des Praktikanten, in Fusionslila.
func _draw_merge(inner: Rect2) -> void:
	_draw_marker(inner, merge_marker(game), MergeFund.GLOW)


func _draw_marker(inner: Rect2, marker: Vector2, color: Color) -> void:
	if marker == Vector2.INF:
		return
	# Im Metaverse liegt der Punkt schon in der Zelle (auf dem Rand, wenn er in einer anderen Kopie sitzt): nicht einwickeln,
	# und das „?“ bleibt ganz in der Zelle statt auf ihrem Portal
	var limit := inner
	if game.wrap != null:
		limit = inner.intersection(Rect2(to_canvas(_world.position, false), _world.size * _scale))
	var at := to_canvas(marker, false).clamp(limit.position + Vector2(10.0, 13.0), limit.end - Vector2(10.0, 13.0)).round()
	var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
	canvas.draw_circle(at, 11.0 + 4.0 * pulse, Color(color, 0.12 + 0.12 * pulse))
	draw_question(canvas, at, 3.0, color.lerp(Color.WHITE, 0.35 * pulse))


## Die Figuren zuletzt, obenauf: im Koop je Figur in ihrer Farbe.
func _draw_figures(inner: Rect2) -> void:
	var coop := game.players.size() > 1
	for figure in game.players:
		var at := to_canvas(figure.position).clamp(inner.position, inner.end)
		var spot := Rect2((at - Vector2(3.5, 3.5)).round(), Vector2(7, 7))
		canvas.draw_rect(spot.grow(1.0), SHADOW)
		canvas.draw_rect(spot, figure.color() if coop else UiTheme.INK)


## Ein „?“ aus Bildpunkten zu unit Pixeln, mittig bei center, auf dunklem Grund (auch die Minimap, dort unit 1).
static func draw_question(canvas_item: CanvasItem, center: Vector2, unit: float, color: Color) -> void:
	var top_left := (center - Vector2(3.0, 5.0) * unit * 0.5).round()
	canvas_item.draw_rect(Rect2(top_left - Vector2(unit, unit), Vector2(5.0, 7.0) * unit), Color(SHADOW, 0.85))
	for row in QUESTION.size():
		var line: String = QUESTION[row]
		for col in line.length():
			if line[col] == "#":
				canvas_item.draw_rect(Rect2(top_left + Vector2(col, row) * unit, Vector2(unit, unit)), color)
