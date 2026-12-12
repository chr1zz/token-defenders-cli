class_name WrapRule
extends MapRule
## Kartenregel des Metaverse: Keine Ränder (Kartenbaum, Ebene 3; docs/konzept-metaverse.md). Wer rechts hinausläuft,
## kommt links herein, Gegner, Tokens und Geschosse ebenso, wie bei Pac-Man.
##
## Die Welt ist ein Torus aus PERIOD (1.536 × 1.024 Pixel, sechs mal vier Felder zu 256). Boden, Deko und Hindernisse
## wiederholen sich mit dieser Periode (FloorView und Obstacles würfeln jedes Feld aus seiner Lage modulo CHUNKS), also
## sieht jede Stelle der Welt genauso aus wie ihre Abbilder eine Periode weiter.
##
## Sichtbarer Rand mit Sprung (Wunsch chrizz, 18.11.2026: „die metaverse map läuft ganz normal, da ist nichts mit rechts
## raus links wieder rein“): Die Welt ist in Zellen von PERIOD geteilt (Ursprung ORIGIN, der Start liegt in der Mitte
## einer Zelle). Die Kamera bleibt in der Zelle, in der die Mitte der Figuren (Game.focus) steht (camera_center,
## Game.view_center): Das Bild reicht nie über den Rand hinaus. An den Rändern flimmert ein Glitch-Portal in Pink und
## Cyan (_draw_portal, auch auf der Minimap). Läuft die Figur hinein, wechselt sie in die Nachbarzelle, die Kamera springt
## mit, und weil die Nachbarzelle genauso aussieht, steht die Figur auf der anderen Seite des Bildes: rechts raus, links
## rein. Dazu ein kurzer Glitch (JUMP_TIME): RGB-Versatz und Scanlines an der Figur, das Portal, durch das sie kam,
## blitzt auf. Keine Pause, kein Eingabeverlust.
##
## Warum die Zelle mitwandert, statt die Figuren um eine Periode zurückzusetzen: Fürs Auge ist es dasselbe, aber keine
## Lage springt. Spuren, Rundenstatistik, Bots, Spielstand online, Effekte, Waffenfelder, Würfe und Flächen der Bosse
## liegen weiter stetig um die Figur; ein Teleport hätte jedes davon im Augenblick des Sprungs eine Periode weit weg
## gelassen.
##
## Alles, was sich bewegt oder liegt (Gegner, Tokens und Funde, Geschosse der Figuren und der Gegner, Latenzfelder,
## Folien, Kopien und Wände des Avatar-CEO, beim Zellwechsel auch Schadenszahlen und Funken), hält apply nach jedem
## Bewegen der Figuren im Abbild, das der Bildmitte (Game.view_center) am nächsten liegt: höchstens eine halbe Periode
## entfernt. Das Bild ist kleiner als eine Periode (ScreenFit, siehe unten), liegt also ganz in diesem Ausschnitt; was
## man sieht, steht damit am richtigen Platz, und was gleich durchs Portal kommt, liegt schon knapp dahinter (Treffer und
## Berührung über den Rand hinweg gelten, solange es höchstens (PERIOD − Bild) / 2 hinter dem Rand liegt, bei 1.200 px
## Bildbreite 168 px). Gegner jagen die Figuren auf dem kürzesten Weg durch den Torus (Enemies.update: Abstand über
## delta), also durchs Portal, auch wenn sie im Ausschnitt weiter weg liegen.
##
## Bildgröße (ScreenFit): Die Stufe wird so gewählt, dass mindestens 600 × 320 Weltpixel passen; die nächste Stufe passt
## nicht mehr, das Bild ist also unter 1.200 × 640, wenn die Breite die Stufe begrenzt. Begrenzt die Höhe (sehr breite
## Fenster, 32:9 bei 1440 px Höhe: 1.280 × 360), kann es breiter sein; ab PERIOD (nur bei Fenstern unter 640 Pixel Höhe
## und über 1.536 Breite) bleibt die Kamera auf der Mitte der Zelle und das Bild zeigt an beiden Seiten über den Rand. Auf
## dem iPhone (world_zoom) ist das Bild kleiner.
##
## Neue Gegner kommen außerhalb des Bildes (outside, Spawner): nach dem Einwickeln nicht im Bild und nicht näher als
## SPAWN_NEAR an einer Figur, sonst auf der Linie eine halbe Periode von der Bildmitte (am weitesten vom Bild weg).
##
## Koop an einem Gerät: Die Figuren gehen gemeinsam durchs Portal. Die Zelle hängt an ihrer Mitte; solange eine Figur
## schon drüben ist und die Mitte noch nicht, schaut die Kamera so weit über den Rand, dass alle im Bild bleiben (dort ist
## dieselbe Welt, alles richtig gezeichnet). Überquert die Mitte den Rand, springt das Bild für alle. Online-Koop rechnet
## jedes Gerät seine Kamera selbst; der Spielstand trägt weiter nur KoopSnapshot.REACH um die Mitte.
##
## Weit draußen setzt das Spiel Gegner sonst vor die Figuren (Enemies.FAR) und vergisst ferne Geschosse
## (Projectiles.TOO_FAR); im Torus ist nichts weit draußen, beides ruht hier (Game.wrap).

## Größe der Welt: sechs mal vier Felder zu 256 Pixeln (FloorView.CHUNK, Obstacles.CHUNK)
const PERIOD := Vector2(1536.0, 1024.0)
const CHUNKS := Vector2i(6, 4)
## Ecke der Zelle um den Start: die Ränder liegen eine halbe Periode vom Start, auf Feldgrenzen
const ORIGIN := -PERIOD * 0.5
## Portal: Farben, halbe Breite (so weit reicht es von der Kante ins Bild), Takt der Glitch-Blöcke (höchstens 3 Hz)
const PINK := Color(1.0, 0.3, 0.82)
const CYAN := Color(0.3, 0.95, 1.0)
const PORTAL := 14.0
const PORTAL_HZ := 3.0
const DASH := 12.0
const DASH_GAP := 10.0
const DASH_SPEED := 30.0
## Sprung durchs Portal: so lange RGB-Versatz und Scanlines an der Figur und das Aufblitzen des Portals
const JUMP_TIME := 0.18
const JUMP_SHIFT := 3.0
## Neue Gegner: so weit vom Bildrand nach außen und mindestens so weit von jeder Figur (durch den Torus gemessen)
const SPAWN_MARGIN := 24.0
const SPAWN_NEAR := 160.0
## Effekte (Zahlen, Funken) nur einwickeln, wenn die Bildmitte so weit sprang (Zellwechsel)
const JUMP_FAR := 64.0

## Ebene über der Welt für den Sprung-Glitch an den Figuren (nur mit Bildschirm, angelegt beim ersten draw_ground); das
## Portal selbst liegt am Boden (Game.rule_layer), die Figuren laufen darüber hinein
var portal: Node2D
var _canvas: CanvasItem
## Zelle der Mitte beim letzten Bild und wann zuletzt gesprungen wurde (Spielzeit), dazu durch welche Kante: Richtung, in
## die die Mitte die alte Zelle verließ
var _cell := Vector2.INF
var jump_at := -1.0
var jump_dir := Vector2.ZERO
var _last_center := Vector2.INF
## Zufall der Glitch-Blöcke (eigener, nie game.rng; je Takt und Rand neu gesät)
var _looks := RandomNumberGenerator.new()


func setup(game_: Game) -> void:
	super(game_)
	game.wrap = self
	# Das Raster der Gegner deckt den ganzen Ausschnitt um die Bildmitte (eine Periode), nicht nur die Umgebung der Figur
	game.enemies.use_grid(ceili(PERIOD.x / Enemies.CELL) + 2, ceili(PERIOD.y / Enemies.CELL) + 2)


## Um so viel muss ein Wert v verschoben werden, damit er höchstens eine halbe Periode von c liegt.
static func shift(v: float, c: float, period: float) -> float:
	return -period * floorf((v - c) / period + 0.5)


## Ein Punkt in seinem Abbild nächst center.
static func near(p: Vector2, center: Vector2) -> Vector2:
	return Vector2(p.x + shift(p.x, center.x, PERIOD.x), p.y + shift(p.y, center.y, PERIOD.y))


## Kürzester Weg im Torus von from nach to.
static func delta(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	return Vector2(d.x - PERIOD.x * floorf(d.x / PERIOD.x + 0.5), d.y - PERIOD.y * floorf(d.y / PERIOD.y + 0.5))


## Feld in der Grundperiode (FloorView, Obstacles): Inhalt und Zufall eines Feldes hängen nur davon ab.
static func base_chunk(key: Vector2i) -> Vector2i:
	return Vector2i(posmod(key.x, CHUNKS.x), posmod(key.y, CHUNKS.y))


## Linke obere Ecke der Zelle, in der p liegt.
static func cell_of(p: Vector2) -> Vector2:
	return ((p - ORIGIN) / PERIOD).floor() * PERIOD + ORIGIN


## Bildmitte (Game.view_center): in der Zelle der Mitte der Figuren, so dass das Bild nicht über ihren Rand reicht; im
## Koop so weit darüber, dass jede Figur im Bild bleibt, wer schon jenseits des Randes ist, samt Game.LEASH_MARGIN (das
## Gummiband hält sie so eng, dass das immer geht). Ist das Bild breiter (höher) als die Zelle, die Mitte der Zelle.
func camera_center(focus: Vector2, view: Vector2) -> Vector2:
	var cell := cell_of(focus)
	var c := Vector2(_clamp_axis(focus.x, cell.x, PERIOD.x, view.x), _clamp_axis(focus.y, cell.y, PERIOD.y, view.y))
	var figures := game.players
	if figures.size() > 1:
		var own := Rect2(cell, PERIOD)
		var low := Vector2(-INF, -INF)
		var high := Vector2(INF, INF)
		for figure in figures:
			# Wer schon drüben ist, ganz im Bild; wer in der Zelle steht, ist es ohnehin
			var half := view * 0.5 - (Vector2.ZERO if own.has_point(figure.position) else Game.LEASH_MARGIN)
			low = low.max(figure.position - half)
			high = high.min(figure.position + half)
		if low.x <= high.x:
			c.x = clampf(c.x, low.x, high.x)
		if low.y <= high.y:
			c.y = clampf(c.y, low.y, high.y)
	return c


static func _clamp_axis(v: float, start: float, period: float, size: float) -> float:
	if size >= period:
		return start + period * 0.5
	return clampf(v, start + size * 0.5, start + period - size * 0.5)


## Nach dem Bewegen der Figuren (Game.step): alles in sein Abbild nächst der Bildmitte.
func apply(center: Vector2) -> void:
	var w := PERIOD.x
	var h := PERIOD.y
	game.enemies.wrap(center.x, center.y, w, h)
	game.pickups.wrap(center.x, center.y, w, h)
	game.projectiles.wrap(center.x, center.y, w, h)
	game.hazards.wrap(center.x, center.y, w, h)
	game.bosses.meta.wrap(center)
	for map_rule in game.map_rules:
		if map_rule != self:
			map_rule.wrap(center, PERIOD)
	# Kurzlebige Effekte nur beim Zellwechsel (dann springt die Bildmitte um bis zu eine Bildbreite)
	if _last_center == Vector2.INF or _last_center.distance_squared_to(center) > JUMP_FAR * JUMP_FAR:
		game.effects.wrap(center.x, center.y, w, h)
	_last_center = center
	_watch_cell()


## Für neue Gegner (Spawner): der Punkt p im Abbild nächst der Bildmitte, wenn er dort außerhalb des Bildes und weit
## genug von jeder Figur liegt; sonst auf der Linie eine halbe Periode von der Bildmitte (auf der Achse, auf der p weiter
## draußen lag), dem Ort, der am weitesten vom Bild weg ist.
func outside(p: Vector2) -> Vector2:
	var view := game.view_rect()
	var c := view.get_center()
	var q := near(p, c)
	if spawn_ok(q):
		return q
	# Ersatz: erst auf der Achse, auf der p weiter draußen lag, dann auf der anderen, dann beides (die Ecke gegenüber);
	# hält keiner den Abstand (sehr breites Bild, Figur am Rand), der, der am weitesten von den Figuren liegt
	var off := q - c
	var across := Vector2(c.x + (PERIOD.x * 0.5 if off.x >= 0.0 else -PERIOD.x * 0.5), q.y)
	var down := Vector2(q.x, c.y + (PERIOD.y * 0.5 if off.y >= 0.0 else -PERIOD.y * 0.5))
	var options := [across, down] if absf(off.x) / PERIOD.x >= absf(off.y) / PERIOD.y else [down, across]
	options.append(Vector2(across.x, down.y))
	var best := Vector2(options[0])
	var best_gap := -1.0
	for option: Vector2 in options:
		if spawn_ok(option):
			return near(option, c)
		var gap := _gap_to_figures(option) if not view.grow(SPAWN_MARGIN).has_point(near(option, c)) else -1.0
		if gap > best_gap:
			best_gap = gap
			best = option
	return near(best, c)


## Taugt p für einen neuen Gegner: nach dem Einwickeln nicht im Bild (SPAWN_MARGIN Rand) und mindestens SPAWN_NEAR von
## jeder stehenden Figur (durch den Torus gemessen)?
func spawn_ok(p: Vector2) -> bool:
	var view := game.view_rect()
	return not view.grow(SPAWN_MARGIN).has_point(near(p, view.get_center())) and _gap_to_figures(p) >= SPAWN_NEAR


## Abstand von p zur nächsten stehenden Figur, durch den Torus gemessen (INF ohne).
func _gap_to_figures(p: Vector2) -> float:
	var best := INF
	for figure in game.players:
		if not figure.downed:
			best = minf(best, delta(figure.position, p).length())
	return best


## Liegt p (in irgendeinem Abbild) im Bild, um margin vergrößert?
func visible(p: Vector2, margin: float = 0.0) -> bool:
	var view := game.view_rect()
	return view.grow(margin).has_point(near(p, view.get_center()))


## Läuft der Sprung-Glitch gerade (Spielzeit)?
func jumping() -> bool:
	return jump_at >= 0.0 and game.time - jump_at < JUMP_TIME


## Zellwechsel der Mitte bemerken (je Bild, auch im Browser beim Online-Koop): Sprung-Glitch starten.
func _watch_cell() -> void:
	var cell := cell_of(game.focus)
	if _cell != Vector2.INF and cell != _cell:
		jump_at = game.time
		jump_dir = ((cell - _cell) / PERIOD).round()
	_cell = cell


## Stufe der Glitch-Optik (GlitchRule, im Metaverse immer da): voll flimmert, sanft fließt nur, aus steht still.
func _level() -> int:
	return game.glitch.level() if game.glitch != null else GlitchRule.FULL


## Am Boden (Game.rule_layer, über dem Nebel, unter Tokens und Figuren): das Portal an jedem Zellrand im Bild. Dazu eine
## eigene Ebene über der Welt für den Sprung-Glitch an den Figuren.
func draw_ground(canvas: CanvasItem) -> void:
	_watch_cell()
	_canvas = canvas
	_draw_portal()
	if portal == null:
		portal = Node2D.new()
		portal.z_as_relative = false
		portal.z_index = 4
		canvas.add_child(portal)
		portal.draw.connect(_draw_jump)
	if jumping() or portal.get_meta("drawn", false):
		portal.queue_redraw()


## Sprung-Glitch an den Figuren (über der Welt), solange er läuft.
func _draw_jump() -> void:
	portal.set_meta("drawn", false)
	if not jumping() or _level() == GlitchRule.OFF:
		return
	portal.set_meta("drawn", true)
	var strength := 1.0 - (game.time - jump_at) / JUMP_TIME
	for figure in game.players:
		_glitch_figure(figure, strength)


## Das Portal an jedem Zellrand im Bild: Schein, zwei Farblinien je Seite (Cyan außen, Pink an der Kante), wandernde
## Striche und, nur auf „voll“, Glitch-Blöcke, die PORTAL_HZ-mal je Sekunde neu fallen. Nur gefüllte Rechtecke (gebündelt).
## Nach einem Sprung blitzt das Portal, durch das die Figuren kamen, auf.
func _draw_portal() -> void:
	var view := game.view_rect().grow(PORTAL * 3.0)
	var level := _level()
	var t := game.time
	var pulse := 1.0 if level == GlitchRule.OFF else 0.85 + 0.15 * sin(t * 4.0)
	var flow := 0.0 if level == GlitchRule.OFF else t * DASH_SPEED * (1.0 if level == GlitchRule.FULL else 0.5)
	var flash := 0.0
	if jumping():
		flash = 1.0 - (t - jump_at) / JUMP_TIME
	var cell := cell_of(game.focus)
	var x := ceilf((view.position.x - ORIGIN.x) / PERIOD.x) * PERIOD.x + ORIGIN.x
	while x <= view.end.x:
		var lit := flash if jump_dir.x != 0.0 and is_equal_approx(x, cell.x + (PERIOD.x if jump_dir.x < 0.0 else 0.0)) else 0.0
		_seam(x, view.position.y, view.end.y, true, pulse, flow, lit, level)
		x += PERIOD.x
	var y := ceilf((view.position.y - ORIGIN.y) / PERIOD.y) * PERIOD.y + ORIGIN.y
	while y <= view.end.y:
		var lit := flash if jump_dir.y != 0.0 and is_equal_approx(y, cell.y + (PERIOD.y if jump_dir.y < 0.0 else 0.0)) else 0.0
		_seam(y, view.position.x, view.end.x, false, pulse, flow, lit, level)
		y += PERIOD.y


## Ein Rand bei at (senkrecht: x, sonst y) von from bis to.
func _seam(at: float, from: float, to: float, upright: bool, pulse: float, flow: float, lit: float, level: int) -> void:
	var length := to - from
	# Schein, zur Kante hin dichter und heller
	_band(at - PORTAL, from, PORTAL * 2.0, length, upright, Color(PINK, 0.3 * pulse))
	_band(at - PORTAL * 0.5, from, PORTAL, length, upright, Color(PINK.lerp(Color.WHITE, 0.35), 0.4 * pulse))
	# Zuckende Querstriche wie ein gestörtes Bildsignal, fließen mit dem Rand (je Seite gegenläufig)
	for side in [-1.0, 1.0]:
		var shift := fposmod(flow * side * 0.5, 4.0)
		var s := floorf(from / 4.0) * 4.0 - 4.0 + shift
		var n := int(floorf(s / 4.0))
		while s < to:
			var reach := 3.0 + float(posmod(n * 7 + int(at), 6))
			var color := Color(CYAN if n % 2 == 0 else PINK, 0.5)
			_band(at if side > 0.0 else at - reach, s, reach, 1.0, upright, color)
			s += 4.0
			n += 1
	# Je Seite: Cyan außen, Pink an der Kante, dazwischen ein heller Kern
	for side in [-1.0, 1.0]:
		_band(at + side * 7.0 - 1.0, from, 2.0, length, upright, Color(CYAN, 0.9 * pulse))
		_band(at + side * 3.0 - 1.5, from, 3.0, length, upright, Color(PINK, 0.95 * pulse))
	_band(at - 1.0, from, 2.0, length, upright, Color(1.0, 0.9, 1.0, 0.95))
	# Wandernde Striche, links und rechts gegenläufig
	var period := DASH + DASH_GAP
	for side in [-1.0, 1.0]:
		var offset := fposmod(flow * side, period)
		var s := floorf(from / period) * period - period + offset
		var color := Color(CYAN if side < 0.0 else PINK, 0.85)
		while s < to:
			_band(at + side * 11.0 - 1.5, s, 3.0, DASH, upright, color)
			s += period
	# Glitch-Blöcke: fest je Takt, Rand und Lage (eigener Zufall, nie game.rng)
	if level == GlitchRule.FULL:
		var beat := int(floorf(game.time * PORTAL_HZ))
		var rng := _looks
		rng.seed = hash(Vector3i(beat, int(at), 1 if upright else 0))
		var count := int(length / 70.0) + 2
		for k in count:
			var along := from + rng.randf() * length
			var size := Vector2(rng.randf_range(6.0, PORTAL + 8.0), rng.randf_range(3.0, 16.0))
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var start := at if side > 0.0 else at - size.x
			_band(start, along, size.x, size.y, upright, Color(PINK if rng.randf() < 0.5 else CYAN, 0.6))
	# Nach dem Sprung: das Portal, durch das die Figuren kamen, blitzt breit auf
	if lit > 0.0:
		_band(at - PORTAL * 2.5, from, PORTAL * 5.0, length, upright, Color(PINK.lerp(Color.WHITE, 0.4), 0.45 * lit))
		_band(at - PORTAL, from, PORTAL * 2.0, length, upright, Color(CYAN.lerp(Color.WHITE, 0.5), 0.5 * lit))


## Rechteck quer zum Rand: across ab at, along ab from (senkrechter Rand: across ist x).
func _band(at: float, from: float, across: float, along: float, upright: bool, color: Color) -> void:
	if upright:
		_canvas.draw_rect(Rect2(at, from, across, along), color)
	else:
		_canvas.draw_rect(Rect2(from, at, along, across), color)


## Sprung-Glitch an einer Figur: ihr Bild zweimal versetzt in Pink und Cyan, dazu Scanlines, die seitlich zucken.
func _glitch_figure(figure: Player, strength: float) -> void:
	var sprite := figure.sprite
	if sprite == null or sprite.texture == null:
		return
	var size := Vector2(sprite.texture.get_width() / float(sprite.hframes), sprite.texture.get_height())
	var source := Rect2(Vector2(size.x * sprite.frame, 0.0), size)
	var top_left := figure.position + sprite.offset - size * 0.5
	var shift := JUMP_SHIFT * (0.5 + strength)
	var drawn := Rect2(top_left, size)
	if sprite.flip_h:
		drawn = Rect2(top_left + Vector2(size.x, 0.0), Vector2(-size.x, size.y))
	portal.draw_texture_rect_region(sprite.texture, Rect2(drawn.position + Vector2(-shift, 0.0), drawn.size), source,
		Color(CYAN, 0.7 * strength))
	portal.draw_texture_rect_region(sprite.texture, Rect2(drawn.position + Vector2(shift, 0.0), drawn.size), source,
		Color(PINK, 0.7 * strength))
	var beat := int(game.time * 60.0)
	var y := top_left.y + float(beat % 3)
	while y < top_left.y + size.y:
		var jitter := float((int(y) * 7 + beat * 3) % 5 - 2) * strength * 2.0
		portal.draw_rect(Rect2(top_left.x - 2.0 + jitter, y, size.x + 4.0, 1.0), Color(PINK if int(y) % 2 == 0 else CYAN, 0.45 * strength))
		y += 3.0


## Für die Minimap: die Zelle der Mitte (dort liegt alles, was man sieht) und ein Punkt der Welt in ihr.
func cell_rect() -> Rect2:
	return Rect2(cell_of(game.focus), PERIOD)


static func in_cell(p: Vector2, cell: Rect2) -> Vector2:
	return Vector2(cell.position.x + fposmod(p.x - cell.position.x, PERIOD.x),
		cell.position.y + fposmod(p.y - cell.position.y, PERIOD.y))
