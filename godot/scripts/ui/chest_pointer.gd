class_name ChestPointer
extends CanvasLayer
## Pfeile am Bildrand zu Aktenkoffern außerhalb des Bildes, wie in Vampire Survivors. Seit 0.16 springen
## Hedgefonds-Manager weg und fallen oft weit von der Figur entfernt; ihre Koffer lagen dann ungesehen herum
## (die Bots ließen sechs von zehn liegen). Die Bots kennen dieselbe Reichweite (AutoPilot, HumanPilot). Liegt
## über der Notbeleuchtung und unter dem Hud.

## Abstand der Pfeile vom Bildrand, höchstens so viele (die nächsten), so weit weg zeigt der Pfeil noch
const MARGIN := 24.0
const MAX_SHOWN := 3
const REACH := 1400.0
const GOLD := Color(1.0, 0.82, 0.3)

## Koffer liegen still: Ihre Plätze sucht der Pfeil nur alle SCAN Sekunden unter allen Pickups (im Spätspiel über 400
## Tokens), dazwischen prüft er nur diese; gezeichnet wird nur, wenn es Pfeile gibt oder eben noch gab
const SCAN := 0.2

var game: Game
var canvas: Node2D
var slots := PackedInt32Array()
var scan := 0.0
var drawn := false


func _ready() -> void:
	layer = 2
	canvas = Node2D.new()
	canvas.draw.connect(_draw_pointers)
	add_child(canvas)


func _process(delta: float) -> void:
	if game == null or game.pickups == null:
		return
	# Im Stillstand (Pause, Aufstieg, Koffer) stehen die Pfeile: nicht jedes Bild neu zeichnen (Leerlauf, A2); am
	# Rundenende einmal neu zeichnen, dann leert _draw_pointers
	if game.state != Game.State.RUNNING and not game.replica:
		if game.state == Game.State.OVER and drawn:
			canvas.queue_redraw()
		return
	scan -= delta
	if scan <= 0.0:
		scan = SCAN
		slots.clear()
		var pk := game.pickups
		for i in pk.high:
			if pk.alive[i] == 1 and Pickups.holds_chest(pk.kind[i]):
				slots.append(i)
	if not slots.is_empty() or drawn or intern_target(game) != Vector2.INF or merge_target(game) != Vector2.INF \
			or rack_target(game) != Vector2.INF:
		canvas.queue_redraw()


## Der Praktikant weit draußen (seit 0.32), wenn er näher als Internship.POINT ist: seine Stelle, sonst Vector2.INF.
static func intern_target(game_: Game) -> Vector2:
	if game_.intern_id == "" or game_.intern_spot == Vector2.INF or game_.players.is_empty():
		return Vector2.INF
	if game_.players[0].position.distance_to(game_.intern_spot) > Internship.POINT:
		return Vector2.INF
	return game_.intern_spot


## Der Merge-Request weit draußen (Fusions-Fund), wenn die Mitte der Figuren näher als MergeFund.POINT ist: seine Stelle, sonst
## Vector2.INF. Gemessen an der Mitte aller Figuren (Game.focus), im Koop zeigt der Pfeil also allen dasselbe.
static func merge_target(game_: Game) -> Vector2:
	if game_.merge_spot == Vector2.INF or game_.players.is_empty():
		return Vector2.INF
	if game_.focus.distance_to(game_.merge_spot) > MergeFund.POINT:
		return Vector2.INF
	return game_.merge_spot


## Die Tür nach Rack 42, wenn die Mitte der Figuren näher als Rack42.POINT ist und sie offen ist: ihre Stelle, sonst
## Vector2.INF.
static func rack_target(game_: Game) -> Vector2:
	if game_.rack_spot == Vector2.INF or game_.rack == null or not game_.rack.door_open():
		return Vector2.INF
	if game_.focus.distance_to(game_.rack_spot) > Rack42.POINT:
		return Vector2.INF
	return game_.rack_spot


## Die nächsten Koffer außerhalb des Bildes: [Abstand, Ort] je Koffer, nach Abstand.
static func outside(game_: Game, view: Rect2) -> Array:
	var found: Array = []
	var pk := game_.pickups
	var center := view.get_center()
	var inner := view.grow(-4.0)
	for i in pk.high:
		if pk.alive[i] == 0 or not Pickups.holds_chest(pk.kind[i]) or pk.pulled[i] == 1:
			continue
		var at := Vector2(pk.px[i], pk.py[i])
		var d := at.distance_to(center)
		if d < REACH and not inner.has_point(at):
			found.append([d, at])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found


func _draw_pointers() -> void:
	drawn = false
	if game == null or game.pickups == null or game.state == Game.State.OVER:
		return
	var view := game.view_rect()
	# Bildschirmgröße des Hud: auf dem iPhone ist die Welt vergrößert (Game.world_zoom)
	var size := game.view_size * game.world_zoom
	var found: Array = []
	var pk := game.pickups
	var center := view.get_center()
	var inner := view.grow(-4.0)
	for i in slots:
		if pk.alive[i] == 0 or not Pickups.holds_chest(pk.kind[i]) or pk.pulled[i] == 1:
			continue
		var at := Vector2(pk.px[i], pk.py[i])
		var d := at.distance_to(center)
		if d < REACH and not inner.has_point(at):
			found.append([d, at])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	drawn = not found.is_empty()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
	var half := size * 0.5 - Vector2(MARGIN, MARGIN)
	for k in mini(found.size(), MAX_SHOWN):
		var dir: Vector2 = (found[k][1] - view.get_center()).normalized()
		# Wo die Richtung den (eingerückten) Bildrand schneidet, in Bildschirmkoordinaten
		var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var spot := size * 0.5 + dir * reach
		canvas.draw_circle(spot, 11.0, Color(GOLD, 0.16 + 0.14 * pulse))
		canvas.draw_texture_rect_region(Art.ITEMS, Rect2(spot - Vector2(8, 9), Vector2(16, 16)), Art.item_rect("chest"))
		# Spitze zeigt nach draußen zum Koffer
		var tip := spot + dir * (17.0 + 2.0 * pulse)
		var side := dir.orthogonal() * 5.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), Color(GOLD, 0.95))
	# Zum Praktikanten (seit 0.32): ein „?“ in seiner Farbe statt des Koffers
	var intern := intern_target(game)
	if intern != Vector2.INF and not inner.has_point(intern):
		drawn = true
		var color: Color = Interns.get_intern(game.intern_id).get("color", GOLD)
		var dir := (intern - center).normalized()
		var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var spot := size * 0.5 + dir * reach
		canvas.draw_circle(spot, 11.0, Color(color, 0.2 + 0.16 * pulse))
		canvas.draw_string(ThemeDB.fallback_font, spot + Vector2(-4.0, 5.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, GOLD)
		var tip := spot + dir * (17.0 + 2.0 * pulse)
		var side := dir.orthogonal() * 5.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), Color(color, 0.95))
	# Zum Merge-Request (Fusions-Fund): dasselbe in Fusionslila
	var merge := merge_target(game)
	if merge != Vector2.INF and not inner.has_point(merge):
		drawn = true
		var dir := (merge - center).normalized()
		var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var spot := size * 0.5 + dir * reach
		canvas.draw_circle(spot, 11.0, Color(MergeFund.GLOW, 0.2 + 0.16 * pulse))
		canvas.draw_string(ThemeDB.fallback_font, spot + Vector2(-4.0, 5.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		var tip := spot + dir * (17.0 + 2.0 * pulse)
		var side := dir.orthogonal() * 5.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), Color(MergeFund.GLOW, 0.95))
	# Zur Tür nach Rack 42: dasselbe in Server-Cyan
	var rack := rack_target(game)
	if rack != Vector2.INF and not inner.has_point(rack):
		drawn = true
		var dir := (rack - center).normalized()
		var reach := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
		var spot := size * 0.5 + dir * reach
		canvas.draw_circle(spot, 11.0, Color(Rack42.GLOW, 0.2 + 0.16 * pulse))
		canvas.draw_string(ThemeDB.fallback_font, spot + Vector2(-4.0, 5.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		var tip := spot + dir * (17.0 + 2.0 * pulse)
		var side := dir.orthogonal() * 5.0
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 7.0 + side, tip - dir * 7.0 - side]), Color(Rack42.GLOW, 0.95))
