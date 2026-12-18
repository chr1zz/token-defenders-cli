class_name GlitchRule
extends MapRule
## Kartenregel des Metaverse: Render-Nebel und Grafikfehler (Kartenbaum, Ebene 3; Wunsch von chrizz, 20.10.2026;
## docs/konzept-metaverse.md). Zwei Glitches sind Mechanik, die übrigen Optik.
##
## Mechanik (gleich in allen Stufen der Einstellung, Zufall aus game.rng, online vom Server):
## - Render-Nebel mit Pop-in: Am Bildrand liegt ein Nebelband von FOG Pixeln. Gegner darin sind grobe Silhouetten in der
##   Farbe ihrer Sorte (Tönungsblock „lod“, Enemies._sync) und ploppen beim Verlassen scharf auf (Krümel aus Effects).
##   Boden und Deko liegen dort unter einem dunklen Schleier mit Rasterlinien (ein NinePatchRect, +1 Zeichenaufruf, kein
##   Vollbild-Shader). Fair: Lage und Sorte bleiben sichtbar, Fähigkeiten beginnen erst außerhalb des Nebels (Game.seen_rect
##   ist um FOG kleiner, auch auf dem Koop-Server); Bosse (eigene Bilder), Warnungen am Boden, Tokens und der Koffer-Pfeil
##   liegen über dem Schleier.
## - Paketverlust (ab LAG_FROM alle LAG_EVERY Sekunden): Ein „Metaverse-Ping“ springt auf Gelb, dann Rot, und über den
##   Gegnern im Bild füllt sich LAG_WARN lang ein Ladekreisel. Dann frieren alle gewöhnlichen Gegner LAG_TIME ein, ihre
##   Würfe hängen in der Luft (Game.lag_left: dt 0 für Bosses, Enemies und Hazards). Figur und Eingabe laufen weiter,
##   Vorwarnzeiten pausieren mit, kein Gummiband. Nie, solange ein Boss lebt (dann um LAG_RETRY später).
##
## Optik (eigener Zufall wie in darkness.gd, nie game.rng; Stufe „voll“, „sanft“ oder „aus“, Settings „glitches“):
## - Weltriss (nur voll): alle TEAR_EVERY Sekunden rutscht ein waagerechtes Band der Welt (TEAR_HEIGHT hoch) für
##   TEAR_TIME um TEAR_SHIFT zur Seite: Boden (FloorView.set_tear), Hindernisse (Obstacles.tear) und Gegner (sprite.offset).
##   Figur, Warnmarken, Tokens und Koffer bleiben stehen, Trefferflächen auch.
## - Textur fehlt: fest je Feld sind manche Deko-Teile das Schachbrett (FloorView), alle FLASH_EVERY Sekunden wird ein
##   sichtbares Teil FLASH_TIME lang zum Karo (voll und sanft).
## - T-Pose: alle TPOSE_EVERY Sekunden gleitet ein Finance Bro im Bild TPOSE_TIME steif in T-Pose (Zeile Enemies.TPOSE_ROW),
##   Tempo und Trefferfläche bleiben; höchstens einer zugleich, nie Avatare (voll und sanft).
## - GPU überhitzt: Steigt die Hitze (HeatRule, Render-Server), erscheinen um die Figur bunte Blockartefakte (4 bis 16, je
##   heißer, desto mehr), höchstens ARTIFACT_HZ Wechsel je Sekunde; kurz vor dem Schaden „Treiber reagiert nicht mehr.“
##   (voll und sanft; der Hitzebalken bleibt immer).
## - Unter MIN_FPS Bildern je Sekunde setzt die Optik aus. Nichts wechselt die Helligkeit schneller als 3 Hz, keine
##   Vollbild-Blitze, kein rotes Blinken, Glitch-Flächen bleiben klein.
##
## Bots messen dieselbe Mechanik (Nebel ändert nichts an dem, was sie wissen; Paketverlust stoppt nur Gegner).

## Breite des Nebelbands am Bildrand (Pixel der Welt)
const FOG := 40.0
## Ping unter den Zählern (ping_spot): Kasten in Hud-Pixeln, Abstand zum dritten Zähler, Höhe einer Zeile ohne Hud
const PING_BOX := Vector2(64.0, 15.0)
const PING_GAP := 3.0
const PING_ROW := 18.0
const FOG_COLOR := Color(0.07, 0.04, 0.13)
const FOG_ALPHA := 0.78
## Paketverlust: ab 11 Uhr, Abstand, Ankündigung (Ping gelb, dann rot, Ladekreisel), Dauer, Aufschub bei lebendem Boss
const LAG_FROM := 225.0
const LAG_EVERY := Vector2(75.0, 120.0)
const LAG_WARN := 1.2
const LAG_TIME := 0.8
const LAG_RETRY := 10.0
## Weltriss: Abstand, Höhe des Bands, Versatz, Dauer (2 bis 4 Bilder bei 60 fps)
const TEAR_EVERY := Vector2(15.0, 35.0)
const TEAR_HEIGHT := Vector2(6.0, 20.0)
const TEAR_SHIFT := Vector2(4.0, 12.0)
const TEAR_TIME := Vector2(0.034, 0.067)
## Textur fehlt kurz: Abstand, Dauer
const FLASH_EVERY := Vector2(20.0, 40.0)
const FLASH_TIME := Vector2(1.0, 2.0)
## T-Pose: Abstand, Dauer
const TPOSE_EVERY := Vector2(25.0, 45.0)
const TPOSE_TIME := Vector2(1.0, 3.0)
## GPU überhitzt: ab dieser Hitze, Zahl der Artefakte, Wechsel je Sekunde, Abstand zur Figur, Warnung kurz vor dem Schaden
const ARTIFACT_FROM := 25.0
const ARTIFACTS := Vector2i(4, 16)
const ARTIFACT_HZ := 3.0
const ARTIFACT_RING := Vector2(12.0, 30.0)
const DRIVER_AT := 88.0
## Unter so vielen Bildern je Sekunde keine Optik
const MIN_FPS := 30
## Stufen der Einstellung „glitches“
const FULL := 0
const SOFT := 1
const OFF := 2
const LEVELS := ["voll", "sanft", "aus"]
const SETTING := "glitches"
## Bildzeichen in hazards.png (tools/sprites.py HAZARDS: kreisel0..3, ping, artefakt0..3)
const PIC_SPIN := ["kreisel0", "kreisel1", "kreisel2", "kreisel3"]
const PIC_ARTIFACTS := ["artefakt0", "artefakt1", "artefakt2", "artefakt3"]

## Paketverlust: nächster Termin, Restzeit der Ankündigung (−1: keine), schon einmal angesagt
var lag_next := 0.0
var lag_warn := -1.0
var told_lag := false
## Diese Runde (Tests): wie oft Paketverlust kam
var lags := 0
## Optik: eigener Zufall, Takte, Weltriss (Band und Versatz, Restzeit), T-Pose (Platz, Nummer, bis), Artefakte
var looks := RandomNumberGenerator.new()
var tear_next := 0.0
var tear_y := 0.0
var tear_height := 0.0
var tear_shift := 0.0
var tear_left := 0.0
var flash_next := 0.0
var flash_left := 0.0
var tpose_next := 0.0
var tpose_at := -1
var tpose_serial := 0
var tpose_until := 0.0
var artifact_tick := 0.0
var _artifact_seed := 0
var _driver_told := PackedByteArray()
## Nebel (nur mit Bildschirm) und eine Ebene über der Welt für Kreisel, Ping und Artefakte
var fog: NinePatchRect
var overlay: Node2D
## Stufe der Einstellung, beim Aufbau gelesen (Tests setzen sie direkt)
var _level := FULL


func setup(game_: Game) -> void:
	super(game_)
	game.glitch = self
	lag_next = LAG_FROM + game.rng.randf_range(0.0, LAG_EVERY.x * 0.5)
	looks.seed = hash(str(game.seed_value)) ^ 0x6c17c4
	tear_next = looks.randf_range(TEAR_EVERY.x, TEAR_EVERY.y)
	flash_next = looks.randf_range(FLASH_EVERY.x, FLASH_EVERY.y)
	tpose_next = looks.randf_range(TPOSE_EVERY.x * 0.5, TPOSE_EVERY.y)
	_level = level_setting()
	if game.with_hud or game.replica:
		fog = NinePatchRect.new()
		fog.texture = _fog_texture()
		fog.patch_margin_left = int(FOG)
		fog.patch_margin_right = int(FOG)
		fog.patch_margin_top = int(FOG)
		fog.patch_margin_bottom = int(FOG)
		fog.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
		fog.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
		# Die Mitte der Textur ist ganz durchsichtig: nicht über den ganzen Bildschirm mischen (docs/leistung-review.md D3)
		fog.draw_center = false
		fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fog.z_as_relative = false
		fog.z_index = -8
		game.add_child(fog)
		overlay = Node2D.new()
		overlay.z_as_relative = false
		overlay.z_index = 4
		game.add_child(overlay)
		overlay.draw.connect(_draw_over)


## Stufe aus den Einstellungen; im Browser mit „weniger Bewegung“ zuerst „sanft“.
static func level_setting() -> int:
	var stored := str(Settings.read(SETTING, ""))
	if stored in LEVELS:
		return LEVELS.find(stored)
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches", true)):
		return SOFT
	return FULL


func level() -> int:
	return _level


func set_level(value: int) -> void:
	_level = clampi(value, FULL, OFF)


## Ausschnitt ohne Nebelband (Enemies._sync: wer draußen liegt, ist grob).
func fog_inner() -> Rect2:
	return game.view_rect().grow(-FOG)


## Platz des Gegners in T-Pose, −1 ohne.
func tpose_slot() -> int:
	if tpose_at < 0 or game.time >= tpose_until:
		return -1
	var e := game.enemies
	if e.state[tpose_at] != Enemies.ALIVE or e.serial[tpose_at] != tpose_serial:
		return -1
	return tpose_at


## Optik gerade erlaubt (Stufe, mindestens MIN_FPS mit Bildschirm)?
func _cosmetic(soft_too: bool) -> bool:
	if _level == OFF or (_level == SOFT and not soft_too):
		return false
	if not game.with_hud and not game.replica:
		return false
	return Engine.get_frames_per_second() >= MIN_FPS or Engine.get_frames_per_second() == 0


func update(dt: float) -> void:
	_lag(dt)
	_looks(dt)


## Paketverlust: Ankündigung, dann Stillstand der Gegner; nie mit lebendem Boss.
func _lag(dt: float) -> void:
	if game.lag_left > 0.0:
		game.lag_left = maxf(0.0, game.lag_left - dt)
		return
	if lag_warn >= 0.0:
		lag_warn -= dt
		if lag_warn <= 0.0:
			lag_warn = -1.0
			if _boss_alive():
				lag_next = game.time + LAG_RETRY
				return
			game.lag_left = LAG_TIME
			lags += 1
			Sfx.play("teleport", 0.5)
		return
	if game.time < lag_next:
		return
	if _boss_alive() or game.duty and game.time >= Game.RUN_LENGTH:
		lag_next = game.time + LAG_RETRY
		return
	lag_warn = LAG_WARN
	lag_next = game.time + LAG_WARN + LAG_TIME + game.rng.randf_range(LAG_EVERY.x, LAG_EVERY.y)
	if not told_lag:
		told_lag = true
		game.announce(Lang.t("Paketverlust! Diesmal laggen die anderen."), true)
	Sfx.play("windup", 0.5)


func _boss_alive() -> bool:
	return game.bosses.bar_slot() >= 0


## Optik nach eigenem Zufall.
func _looks(dt: float) -> void:
	var now := game.time
	if tear_left > 0.0:
		tear_left -= dt
		if tear_left <= 0.0:
			_set_tear(0.0)
	elif now >= tear_next:
		tear_next = now + looks.randf_range(TEAR_EVERY.x, TEAR_EVERY.y)
		if _cosmetic(false):
			var view := game.view_rect()
			tear_height = floorf(looks.randf_range(TEAR_HEIGHT.x, TEAR_HEIGHT.y))
			tear_y = floorf(looks.randf_range(view.position.y + 20.0, view.end.y - 20.0 - tear_height))
			tear_left = looks.randf_range(TEAR_TIME.x, TEAR_TIME.y)
			_set_tear(looks.randf_range(TEAR_SHIFT.x, TEAR_SHIFT.y) * (1.0 if looks.randf() < 0.5 else -1.0))
	if flash_left > 0.0:
		flash_left -= dt
		if flash_left <= 0.0:
			game.floor_view.restore_missing()
	elif now >= flash_next:
		flash_next = now + looks.randf_range(FLASH_EVERY.x, FLASH_EVERY.y)
		if _cosmetic(true) and game.floor_view.flash_missing(game.view_rect(), looks):
			flash_left = looks.randf_range(FLASH_TIME.x, FLASH_TIME.y)
	if now >= tpose_next:
		tpose_next = now + looks.randf_range(TPOSE_EVERY.x, TPOSE_EVERY.y)
		if _cosmetic(true):
			_pick_tpose()


func _set_tear(shift: float) -> void:
	tear_shift = shift
	var view := game.view_rect()
	game.floor_view.set_tear(view, tear_y, tear_height, shift)
	game.obstacles.tear(tear_y, tear_height, shift)


## Ein gewöhnlicher Finance Bro im Bild (nicht im Nebel) geht in T-Pose.
func _pick_tpose() -> void:
	var e := game.enemies
	var inner := fog_inner()
	var found: Array = []
	for i in e.high:
		if e.state[i] == Enemies.ALIVE and e.kind[i] in Enemies.TPOSE_KINDS and inner.has_point(Vector2(e.px[i], e.py[i])) \
				and e.act[i] == Tactics.CHASE:
			found.append(i)
	if found.is_empty():
		return
	tpose_at = found[looks.randi_range(0, found.size() - 1)]
	tpose_serial = e.serial[tpose_at]
	tpose_until = game.time + looks.randf_range(TPOSE_TIME.x, TPOSE_TIME.y)
	if looks.randf() < 0.35:
		game.effects.say(tpose_at, Lang.t("Das ist keine T-Pose, das ist Power-Posing."))


## Im Browser beim Online-Koop: nur die Optik läuft mit (den Paketverlust bringt der Spielstand).
func replica_frame(dt: float) -> void:
	_looks(dt)


## Am Boden (jedes Bild mit Bildschirm): Nebel ans Bild legen.
func draw_ground(_canvas: CanvasItem) -> void:
	if fog != null:
		var view := game.view_rect()
		fog.position = view.position - Vector2.ONE
		fog.size = view.size + Vector2(2.0, 2.0)
	if overlay != null:
		overlay.queue_redraw()


## Über der Welt: Ladekreisel über den Gegnern und Ping bei Paketverlust, Artefakte um überhitzte Figuren.
## Linke obere Ecke des Pings in Hud-Pixeln: rechtsbündig mit den Zählern, PING_GAP unter dem dritten (below: seine Zeile
## im Hud, Hud.cache_label); ohne Hud dort, wo die Zähler stehen (Hud.BAR_HEIGHT + 40, eine Zeile hoch).
static func ping_spot(hud_size: Vector2, below: Rect2) -> Vector2:
	var right := below.end.x if below.size.x > 0.0 else hud_size.x - 4.0
	var bottom := below.end.y if below.size.y > 0.0 else Hud.BAR_HEIGHT + 40.0 + PING_ROW
	return Vector2(right - PING_BOX.x, bottom + PING_GAP)


func _draw_over() -> void:
	var e := game.enemies
	var now := game.time
	var view := game.view_rect()
	# In Rack 42 ruht der Paketverlust (Game.rules_live): dann auch keine Anzeige (Codex-Review PR #79)
	if (lag_warn >= 0.0 or game.lag_left > 0.0) and not game.in_rack():
		var u := 1.0 - clampf(lag_warn / LAG_WARN, 0.0, 1.0) if lag_warn >= 0.0 else 1.0
		var pic := Hazards.pic_named(PIC_SPIN[int(now * 8.0) % 4])
		var inner := view.grow(-4.0)
		for i in e.high:
			if e.state[i] != Enemies.ALIVE or e.flags[i] & (EnemyTypes.F_PROP | EnemyTypes.F_GADGET):
				continue
			var at := Vector2(e.px[i], e.py[i] - e.radius[i] * 2.0 - 10.0)
			if not inner.has_point(at):
				continue
			overlay.draw_texture_rect_region(Hazards.TEXTURE, Rect2(at.x - 4.5, at.y - 4.5, 9.0, 9.0), pic, Color(1, 1, 1, 0.5 + 0.5 * u))
		# Metaverse-Ping oben rechts unter den drei Zählern (ping_spot, in Hud-Pixeln, auch mit der Vergrößerung des
		# iPhones gleich groß wie das Hud): gelb, dann rot, im Stillstand rot mit „LAG“
		var color := Color("#ffd35a") if u < 0.5 and game.lag_left <= 0.0 else Color("#ff6a5a")
		var below := Rect2()
		if game.hud != null and game.hud.cache_label != null and game.hud.cache_label.is_inside_tree():
			below = (game.hud.cache_label.get_parent() as Control).get_global_rect()
		var zoom := maxf(game.world_zoom, 0.01)
		var spot := ping_spot(game.view_size * zoom, below)
		overlay.draw_set_transform(view.position + spot / zoom, 0.0, Vector2(1.0 / zoom, 1.0 / zoom))
		overlay.draw_rect(Rect2(Vector2.ZERO, PING_BOX), Color(0.04, 0.04, 0.07, 0.7))
		overlay.draw_texture_rect_region(Hazards.TEXTURE, Rect2(2.0, 1.0, 12.0, 12.0), Hazards.pic_named("ping"), color)
		var ms := 80 + int(u * 900.0) if game.lag_left <= 0.0 else 999
		overlay.draw_string(Art.font(), Vector2(16.0, 12.0), "%d ms" % ms, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), color)
		overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# GPU überhitzt: Artefakte um Figuren mit Hitze (voll und sanft)
	var heat := game.map_rule_of("hitze") as HeatRule
	if heat == null or not _cosmetic(true):
		return
	var beat := int(now * ARTIFACT_HZ)
	if _driver_told.size() != game.players.size():
		_driver_told.resize(game.players.size())
		_driver_told.fill(0)
	for figure in game.players:
		var value := heat.heat_of(figure)
		if figure.downed or value < ARTIFACT_FROM:
			_driver_told[figure.index] = 0 if value < ARTIFACT_FROM else _driver_told[figure.index]
			continue
		if value >= DRIVER_AT and _driver_told[figure.index] == 0:
			_driver_told[figure.index] = 1
			game.effects.text(figure.position.x - 46.0, figure.position.y - 44.0, Lang.t("Treiber reagiert nicht mehr."), Color("#ff9a8a"))
		var share := clampf((value - ARTIFACT_FROM) / (HeatRule.FULL - ARTIFACT_FROM), 0.0, 1.0)
		var count := roundi(lerpf(ARTIFACTS.x, ARTIFACTS.y, share))
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(beat * 31 + figure.index * 7 + _artifact_seed)
		for k in count:
			var spot := figure.position + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(ARTIFACT_RING.x, ARTIFACT_RING.y)
			var pic := Hazards.pic_named(PIC_ARTIFACTS[rng.randi_range(0, 3)])
			overlay.draw_texture_rect_region(Hazards.TEXTURE, Rect2(spot - pic.size * 0.5, pic.size), pic)


## Spielstand (KoopSnapshot, je Regel mit Länge davor): Ankündigung und Stillstand des Paketverlusts.
func encode(_center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(clampi(roundi(maxf(lag_warn, 0.0) * 100.0) + (1 if lag_warn >= 0.0 else 0), 0, 255))
	b.put_u8(clampi(roundi(game.lag_left * 100.0), 0, 255))
	return b.data_array


func decode(data: PackedByteArray, _center: Vector2) -> void:
	if data.size() < 2:
		return
	var warn := int(data[0])
	lag_warn = (warn - 1) / 100.0 if warn > 0 else -1.0
	game.lag_left = data[1] / 100.0


## Feierabend: nichts Verschobenes oder Verkarotes bleibt im Bild.
func clear() -> void:
	lag_warn = -1.0
	game.lag_left = 0.0
	tpose_at = -1
	if tear_shift != 0.0:
		tear_left = 0.0
		_set_tear(0.0)
	if flash_left > 0.0:
		flash_left = 0.0
		game.floor_view.restore_missing()


## Schleier des Nebels: 96 × 96, außen dunkel (FOG_ALPHA), nach innen in FOG Pixeln durchsichtig, mit Rasterlinien jede
## vierte Zeile und alle 16 Pixel, damit es nach Drahtgitter und nicht nach Vignette aussieht; die Mitte ist leer.
static func _fog_texture() -> ImageTexture:
	var size := 96
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var edge := minf(minf(x, size - 1 - x), minf(y, size - 1 - y))
			var u := clampf(1.0 - edge / FOG, 0.0, 1.0)
			var alpha := FOG_ALPHA * u * u
			var color := FOG_COLOR
			if u > 0.0 and (x % 16 == 0 or y % 16 == 0):
				color = Color(0.35, 0.85, 0.95)
				alpha = maxf(alpha, 0.28 * u)
			elif u > 0.0 and y % 4 == 0:
				alpha = minf(1.0, alpha + 0.08 * u)
			image.set_pixel(x, y, Color(color.r, color.g, color.b, alpha))
	return ImageTexture.create_from_image(image)
