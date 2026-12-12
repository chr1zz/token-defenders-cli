class_name BossShow
extends Node2D
## Auftritt, Präsenz und Abgang der Endbosse des Orts (Enemies.crowned: Pflichttermin um 17 Uhr, auf Ebene 1 der eigene
## um 16 Uhr; docs/konzept-endbosse.md). Nur fürs Auge, an Spielzeit und Spiel ändert sich nichts:
## - Auftritt (arrive, einmal je Runde beim ersten Körper): INTRO_TIME lang (beim Frontier-Modell länger, FINALES
##   „intro“) steht das Spiel (Game._process ruft step
##   nicht, holding), das Bild wird dunkler, die Kamera schwenkt zum Boss und zurück (Game.view_pan), Banner mit Namen und
##   Untertitel (Bosses.FINALES „sub“), der Boden bebt, die Horde weicht im Bild zurück. Leertaste, Enter, Tippen, Klick
##   oder A am Gamepad überspringen. Ohne Bildschirm (Bots, Messläufe, Koop-Server, Tests) gibt es ihn nicht: Dort ruft
##   niemand _process, step läuft wie bisher, die Uhr verliert nichts. Online hält die Runde nie an (Game.nonstop, mehrere
##   Spieler, der Server rechnet): Der Browser zeigt Banner, Abdunkeln und Beben ohne Pause und ohne Schwenk (Nachricht
##   „auftritt“), sonst stünde man blind mitten im Kampf.
## - Präsenz: weicher Schatten unter jedem Endboss des Orts, schwere Schritte lassen das Bild leicht wackeln.
## - Abgang (depart, wenn der letzte Körper fällt): EXIT_TIME Zeitlupe (pace, nur an einem Gerät; online Nachricht
##   „abgang“ ohne Zeitlupe), Lichtblitz, Tokens regnen (nur Bild, die echte Beute fällt wie bisher); Abgangsansage und
##   Ablauf danach (Feierabendrunde) wie bisher.
## Ruhige Darstellung (GlitchRule.level_setting „sanft“ oder „aus“, im Browser auch prefers-reduced-motion): Schritte
## ohne Wackeln, Beben schwächer, Blitz gedämpft.

## Auftritt: Dauer, Schwenk hin und zurück, Abdunkeln, Ein- und Ausblenden von Banner und Dunkel
const INTRO_TIME := 2.5
const PAN_IN := 0.6
const PAN_OUT := 0.5
const DIM := 0.5
const FADE := 0.25
## Beben beim Auftritt (Game.shake, Sekunden), ruhig weniger
const QUAKE := 0.8
const QUAKE_CALM := 0.25
## Die Horde weicht zurück: bis zu dieser Entfernung vom Boss, so weit
const HORDE_REACH := 170.0
const HORDE_PUSH := 16.0
## Schwere Schritte: alle so viele Pixel Weg ein kurzes Wackeln (nur im Bild)
const STEP_EVERY := 26.0
const STEP_SHAKE := 0.05
## Abgang: Zeitlupe (Anteil der Spielzeit je echter Sekunde), Blitz, Regen
const EXIT_TIME := 1.0
const EXIT_PACE := 0.3
const FLASH := Color(1.0, 0.97, 0.85, 0.8)
const FLASH_CALM := Color(1.0, 0.97, 0.85, 0.2)
const RAIN_COUNT := 36
const RAIN_TIME := 1.6
const RAIN_FALL := 150.0
## Schatten: Breite im Verhältnis zum Bild, flach
const SHADOW_WIDTH := 0.8
const SHADOW_FLAT := 0.32
const SHADOW_COLOR := Color(0.02, 0.02, 0.05, 0.12)

var game: Game
## Auftritte zeigen (Fotowerkzeuge können ihn abschalten)
var intros := true
## Schon ein Auftritt in dieser Runde (auch übersprungen)?
var introduced := false
## Restzeit des Auftritts (0: keiner) und ob das Spiel dabei steht (an einem Gerät; online nur Banner)
var intro_left := 0.0
var intro_total := INTRO_TIME
var intro_hold := false
var intro_slot := -1
var intro_at := Vector2.ZERO
## Abgang: Restzeit der Zeitlupe, Ort
var exit_left := 0.0
var exit_at := Vector2.ZERO
## Regen: je Token [x, y, Fallgeschwindigkeit, Alter, Verzögerung]
var rain: Array = []
## Ruhige Darstellung (einmal je Runde gelesen)
var calm := false
## Schritte: Platz → [Nummer (Enemies.serial), letzte Stelle, Weg seither]
var _strides := {}
## Verschobene Bilder der Horde während des Auftritts (Platz → Verschiebung)
var _pushed := {}
var _top: Node2D
var _layer: CanvasLayer
var _dim: ColorRect
var _band: ColorRect
var _title: Label
var _sub: Label
var _rng := RandomNumberGenerator.new()


func setup(game_: Game) -> void:
	game = game_
	z_as_relative = false
	z_index = -6
	_rng.seed = 4711
	if not (game.with_hud or game.replica):
		return
	calm = GlitchRule.level_setting() != GlitchRule.FULL
	# Regen über der Welt, Schatten darunter (dieser Knoten)
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 6
	_top.draw.connect(_draw_rain)
	add_child(_top)
	# Unter dem Hud (10), über Dunkelheit und Koffer-Pfeil
	_layer = CanvasLayer.new()
	_layer.layer = 9
	add_child(_layer)
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.color = Color(0.0, 0.0, 0.02, 0.0)
	_layer.add_child(_dim)
	_band = ColorRect.new()
	_band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	_band.offset_top = 40.0
	_band.offset_bottom = 104.0
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.color = Color(0.04, 0.03, 0.08, 0.85)
	_layer.add_child(_band)
	_title = UiTheme.label("", 26, UiTheme.GOLD, true, 6)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 6.0
	_title.offset_bottom = 38.0
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_band.add_child(_title)
	_sub = UiTheme.label("", 13, UiTheme.INK, false, 4)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub.offset_top = 38.0
	_sub.offset_bottom = 58.0
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_band.add_child(_sub)
	_show_overlay(0.0)


## Steht das Spiel gerade für einen Auftritt (Game._process)?
func holding() -> bool:
	return intro_left > 0.0 and intro_hold


## Tempo der Spielzeit je echter Sekunde (Game._process): in der Zeitlupe des Abgangs weniger.
func pace() -> float:
	return EXIT_PACE if exit_left > 0.0 else 1.0


## Ein Körper wurde Endboss des Orts (Bosses.crown): beim ersten der Runde der Auftritt. Auf dem Koop-Server geht er als
## Nachricht an die Browser; ohne Bildschirm sonst nichts.
func arrive(slot: int) -> void:
	if introduced:
		return
	introduced = true
	var e := game.enemies
	var key := Bosses.finale_key(e.kind[slot])
	var at := Vector2(e.px[slot], e.py[slot])
	if game.recorder != null:
		game.recorder.message({"t": "auftritt", "key": key, "slot": slot, "x": at.x, "y": at.y})
	if not game.with_hud or not intros:
		return
	_begin(key, slot, at, not game.nonstop)


## Im Browser (KoopClient, Nachricht „auftritt“): Banner, Abdunkeln und Beben, die Runde läuft weiter.
func arrive_replica(key: String, slot: int, at: Vector2) -> void:
	introduced = true
	if _layer != null and intros:
		_begin(key, slot, at, false)


## Der letzte Körper des Endbosses fiel (Game._check_duty, Game.on_kill): Zeitlupe, Blitz, Regen.
func depart(at: Vector2) -> void:
	if game.recorder != null:
		game.recorder.message({"t": "abgang", "x": at.x, "y": at.y})
	if not game.with_hud:
		return
	_finale_down(at, not game.nonstop)


## Im Browser (Nachricht „abgang“): Blitz und Regen ohne Zeitlupe.
func depart_replica(at: Vector2) -> void:
	if _layer != null:
		_finale_down(at, false)


## Auftritt überspringen (Taste, Tippen): gleich zu Ende, Kamera zurück.
func skip() -> void:
	if intro_left > 0.0:
		intro_left = 0.0
		_end_intro()


func _begin(key: String, slot: int, at: Vector2, hold: bool) -> void:
	var info := Bosses.finale_info(key)
	var kind := int(info.get("kind", -1))
	if kind < 0:
		if slot < 0 or slot >= Enemies.CAP:
			return
		kind = game.enemies.kind[slot]
	intro_slot = slot
	intro_at = at
	intro_hold = hold
	intro_total = float(info.get("intro", INTRO_TIME))
	intro_left = intro_total
	game.shake = maxf(game.shake, QUAKE_CALM if calm else QUAKE)
	if _title != null:
		_title.text = Lang.t(str(EnemyTypes.TYPES[kind]["name"]))
		_sub.text = Lang.t(str(info.get("sub", "")))
		_sub.visible = _sub.text != ""
	if hold:
		Sfx.duck(-8.0)


func _finale_down(at: Vector2, slow: bool) -> void:
	exit_at = at
	exit_left = EXIT_TIME if slow else 0.0
	if game.hud != null:
		game.hud.flash(FLASH_CALM if calm else FLASH)
	game.shake = maxf(game.shake, 0.2 if calm else 0.5)
	rain.clear()
	for k in RAIN_COUNT:
		var x := at.x + _rng.randf_range(-90.0, 90.0)
		var y := at.y - _rng.randf_range(60.0, 140.0)
		rain.append([x, y, RAIN_FALL * _rng.randf_range(0.7, 1.3), 0.0, _rng.randf_range(0.0, 0.5)])


## Je Bild (Game._process, echte Zeit): Auftritt, Zeitlupe, Regen, Schritte, Schatten.
func frame(delta: float) -> void:
	if intro_left > 0.0:
		intro_left = maxf(intro_left - delta, 0.0)
		if intro_left <= 0.0:
			_end_intro()
		else:
			_play_intro()
	if exit_left > 0.0:
		exit_left = maxf(exit_left - delta, 0.0)
	if not rain.is_empty():
		_fall(delta)
	_steps()
	queue_redraw()


func _play_intro() -> void:
	var t := intro_total - intro_left
	var fade := minf(clampf(t / FADE, 0.0, 1.0), clampf(intro_left / FADE, 0.0, 1.0))
	_show_overlay(fade)
	if not intro_hold:
		return
	# Schwenk zum Boss und zurück, dazwischen auf ihm
	var there := clampf(t / PAN_IN, 0.0, 1.0)
	var back := clampf(intro_left / PAN_OUT, 0.0, 1.0)
	var u := smoothstep(0.0, 1.0, minf(there, back))
	game.view_pan = (intro_at - game.focus) * u
	_push_horde(minf(clampf(t / 0.3, 0.0, 1.0), back))


## Wird die Runde mitten im Auftritt verlassen (Pause, zum Titel), bleibt die Musik nicht leiser (Befund von Codex; wie
## ChestShow._exit_tree).
func _exit_tree() -> void:
	if intro_hold:
		Sfx.duck(0.0)
		intro_hold = false


func _end_intro() -> void:
	_show_overlay(0.0)
	game.view_pan = Vector2.ZERO
	_push_horde(0.0)
	if intro_hold:
		Sfx.duck(0.0)
	intro_hold = false


func _show_overlay(fade: float) -> void:
	if _layer == null:
		return
	_layer.visible = fade > 0.0
	_dim.color.a = DIM * fade
	_band.modulate.a = fade


## Die Horde im Bild vom Boss weg schieben (k 0 bis 1); nur die Bilder, das Spiel steht (enemies.update setzt sie danach
## wieder an ihre Stelle).
func _push_horde(k: float) -> void:
	var e := game.enemies
	if k <= 0.0:
		for slot in _pushed:
			if e.sprites[slot] != null:
				e.sprites[slot].position = Vector2(e.px[slot], e.py[slot] - e.lift[slot])
		_pushed.clear()
		return
	for i in e.high:
		if e.state[i] != Enemies.ALIVE or e.flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_PROP | EnemyTypes.F_GADGET):
			continue
		var off := Vector2(e.px[i], e.py[i]) - intro_at
		var d := off.length()
		if d > HORDE_REACH or d < 0.01 or e.sprites[i] == null:
			continue
		var push := off / d * HORDE_PUSH * (1.0 - d / HORDE_REACH) * k
		e.sprites[i].position = Vector2(e.px[i], e.py[i] - e.lift[i]) + push
		_pushed[i] = true


func _fall(delta: float) -> void:
	var left := false
	for drop in rain:
		drop[3] = float(drop[3]) + delta
		var t := float(drop[3]) - float(drop[4])
		if t <= 0.0:
			left = true
			continue
		drop[1] = float(drop[1]) + float(drop[2]) * delta
		if t < RAIN_TIME:
			left = true
	if not left:
		rain.clear()
	if _top != null:
		_top.queue_redraw()


## Schwere Schritte: Wer als Endboss des Orts im Bild läuft, lässt es alle STEP_EVERY Pixel kurz wackeln (ruhig nie).
func _steps() -> void:
	var e := game.enemies
	if e == null:
		return
	if e.kings.is_empty():
		return
	var view := game.view_rect().grow(48.0)
	for i in e.kings:
		if e.crowned[i] == 0 or e.state[i] != Enemies.ALIVE:
			_strides.erase(i)
			continue
		var at := Vector2(e.px[i], e.py[i])
		var entry: Array = _strides.get(i, [])
		if entry.is_empty() or int(entry[0]) != e.serial[i]:
			_strides[i] = [e.serial[i], at, 0.0]
			continue
		var walked := float(entry[2]) + at.distance_to(entry[1])
		entry[1] = at
		if walked >= STEP_EVERY:
			walked = fmod(walked, STEP_EVERY)
			if not calm and view.has_point(at) and not (e.flags[i] & EnemyTypes.F_FLOAT):
				game.shake = maxf(game.shake, STEP_SHAKE)
		entry[2] = walked


## Weicher Schatten unter jedem Endboss des Orts (mehrere flache Kreise übereinander, außen heller).
func _draw() -> void:
	var e := game.enemies
	if e == null or not (game.with_hud or game.replica):
		return
	if e.kings.is_empty():
		return
	var view := game.view_rect().grow(96.0)
	for i in e.kings:
		if e.crowned[i] == 0 or e.state[i] == Enemies.FREE:
			continue
		var sprite := e.sprites[i]
		if sprite == null or sprite.texture == null or not view.has_point(Vector2(e.px[i], e.py[i])):
			continue
		var frame_w := sprite.texture.get_width() / float(maxi(sprite.hframes, 1))
		var frame_h := sprite.texture.get_height() / float(maxi(sprite.vframes, 1))
		var width := frame_w * sprite.scale.x * SHADOW_WIDTH
		var foot := (frame_h * 0.5 + sprite.offset.y) * sprite.scale.y - 4.0
		var fade := clampf(e.life[i] / Enemies.DIE_TIME, 0.0, 1.0) if e.state[i] == Enemies.DYING else 1.0
		draw_set_transform(Vector2(e.px[i], e.py[i] + foot), 0.0, Vector2(1.0, SHADOW_FLAT))
		for ring in 4:
			draw_circle(Vector2.ZERO, width * 0.5 * (1.0 - ring * 0.18), Color(SHADOW_COLOR, SHADOW_COLOR.a * fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rain() -> void:
	if rain.is_empty():
		return
	var rects: Array[Rect2] = game.pickups.token_rects
	if rects.size() < 6:
		return
	for drop in rain:
		var t := float(drop[3]) - float(drop[4])
		if t <= 0.0 or t >= RAIN_TIME:
			continue
		var alpha := clampf((RAIN_TIME - t) / 0.4, 0.0, 1.0)
		var shimmer := int(t * 6.0 + float(drop[2])) & 1
		var at := Vector2(float(drop[0]), float(drop[1]))
		_top.draw_texture_rect_region(Art.ITEMS, Rect2(at - Vector2(8, 8), Vector2(16, 16)), rects[4 + shimmer],
			Color(1, 1, 1, alpha))


## Überspringen mit Leertaste, Enter, Tippen, Klick oder A; nur solange das Spiel steht. Vor dem Hud abgefangen, damit
## das Tippen nicht den Daumenstick startet.
func _input(event: InputEvent) -> void:
	if not holding():
		return
	var pressed := false
	if event is InputEventKey:
		pressed = event.pressed and not event.echo and event.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		pressed = event.pressed
	elif event is InputEventJoypadButton:
		pressed = event.pressed and event.button_index == JOY_BUTTON_A
	if pressed:
		skip()
		get_viewport().set_input_as_handled()
