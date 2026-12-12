class_name CreditsShow
extends Control
## Abspann nach dem Sieg über das Frontier-Modell (Singularität, docs/konzept-singularitaet.md), bevor das Endfenster mit
## dem Angebot „Nach der Singularität“ aufgeht (Hud.show_credits, Game._process). Ruhig, ohne Blitze: Auf dunklem Grund
## ziehen langsam Knoten vorbei, dazu spielt das Stück „Singularität“ (Sfx.lend, danach give_back). LENGTH lang wie
## das Stück:
##
## 1. Feierabend: Das IT-Team der Runde (die Figuren der Spielenden) geht nach Hause, nach rechts aus dem Bild.
## 2. Alle spielbaren Figuren laufen in einer Reihe durchs Bild.
## 3. Von unten rollen alle Bosse mit Namen herauf (geheime, die man noch nicht getroffen hat, als Schatten mit „???“),
##    danach die Mitwirkenden: „Ein Spiel von chrizz“, die eigene Angabe und die Fremdinhalte aus Licenses.credits.
## 4. Zum Schluss „Danke fürs Spielen!“, dann blendet alles aus.
##
## Beim ersten Mal je Firma läuft er ganz (Merker SHOWN in Settings.COMPANY, gesetzt beim Start), danach lässt er sich
## von Anfang an überspringen: Leertaste, Enter, Esc, A oder B an jedem Gamepad, Klick oder Tippen (nach SKIP_GUARD).
## Alles hängt an time: echte Zeit über _process, Tests rufen advance direkt. Nie online, nie für Bots, nie ohne Bild
## (Game.credits_due).

signal finished

const SHOWN := "abspann_gezeigt"
## Länge wie das Stück „Singularität“ (MusicIndex), Ein- und Ausblenden
const LENGTH := 80.0
const FADE_IN := 1.5
const FADE_OUT := 2.5
const SKIP_GUARD := 0.25
## Zeitplan: Feierabend des Teams, Reihe aller Figuren, Bosse und Mitwirkende rollen herauf bis ROLL_END
const T_TEAM := 1.0
const T_PARADE := 13.0
const T_ROLL := 33.0
const ROLL_END := 74.0
## Laufbilder je Sekunde (Schritte, kein Blinken)
const WALK_FPS := 6.0
const FIGURE := Vector2(24, 32)
## Größe der Bilder der Bosse im Abspann (Höhe in Bildpunkten vor der Vergrößerung)
const BOSS_HEIGHT := 40.0
const NIGHT := Color("#070a16")
const NODE := Color("#5fd3ff")

var result: Dictionary = {}
## Figuren der Spielenden (Kennungen) und alle spielbaren
var team: Array = []
var heroes: Array = []
## In dieser Runde mit dem Daumenstick gespielt: Dann heißt der Hinweis „Tippen“
var touch := false
var skippable := false
var playing := false
## Läuft gerade ein Abspann (AchievementToast hält Meldungen bis danach zurück)
static var rolling := false
var time := 0.0
var px := 3.0
var back: Control
var stage: Control
var roll: VBoxContainer
var title: Label
var subtitle: Label
var hint: Label
var _nodes: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	back = Control.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.draw.connect(_draw_back)
	add_child(back)
	stage = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.draw.connect(_draw_stage)
	add_child(stage)
	roll = VBoxContainer.new()
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	roll.alignment = BoxContainer.ALIGNMENT_BEGIN
	roll.add_theme_constant_override("separation", 6)
	add_child(roll)
	title = UiTheme.label("", 26, UiTheme.GOLD, true, 6)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 40.0
	title.offset_bottom = 76.0
	add_child(title)
	subtitle = UiTheme.shadow(UiTheme.label("", 16, UiTheme.INK))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	subtitle.offset_top = 80.0
	subtitle.offset_bottom = 100.0
	add_child(subtitle)
	hint = UiTheme.shadow(UiTheme.label("", 13, UiTheme.MUTED))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -260.0
	hint.offset_right = -6.0
	hint.offset_top = -20.0
	hint.offset_bottom = -4.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	InputPrompts.watch(_label_hint)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4720
	for k in 46:
		_nodes.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0)))


## Abspann starten. Beim ersten Mal je Firma ganz, danach überspringbar; der Merker gilt ab hier.
func play(end_result: Dictionary, players: Array) -> void:
	result = end_result
	team = players
	heroes = Characters.playable().map(func(hero: Dictionary) -> String: return str(hero["id"]))
	skippable = bool(Settings.read(SHOWN, false))
	Settings.write(SHOWN, true)
	time = 0.0
	playing = true
	rolling = true
	visible = true
	modulate.a = 0.0
	_build_roll()
	_label_hint()
	hint.visible = skippable
	title.text = Lang.t("Feierabend.")
	subtitle.text = Lang.t("Das IT-Team geht nach Hause.")
	Sfx.lend("singularitaet")
	set_process(true)


## Hart beenden ohne Signal (Hud.hide_panels, neue Runde).
func stop() -> void:
	if not playing:
		return
	playing = false
	rolling = false
	visible = false
	set_process(false)
	Sfx.give_back()


## Überspringen oder Ende: Musik zurück, dann das Endfenster (finished).
func finish() -> void:
	if not playing:
		return
	stop()
	finished.emit()


func _process(delta: float) -> void:
	advance(delta)


## Zeit weiter: Blenden, Text der Abschnitte, die Rolle, neu zeichnen.
func advance(delta: float) -> void:
	if not playing:
		return
	time += delta
	if time >= LENGTH:
		finish()
		return
	modulate.a = minf(clampf(time / FADE_IN, 0.0, 1.0), clampf((LENGTH - time) / FADE_OUT, 0.0, 1.0))
	px = maxf(1.0, floorf(maxf(size.y, 1.0) / 110.0))
	if time >= T_PARADE and time < T_ROLL:
		title.text = Lang.t("Alle Figuren")
		subtitle.text = ""
	var words := 1.0
	if time < T_ROLL:
		# Überschriften blenden zwischen den Abschnitten weich aus und ein
		var edge := minf(absf(time - T_PARADE), absf(time - T_ROLL))
		words = clampf(edge / 0.6, 0.0, 1.0)
	else:
		words = 0.0
	title.modulate.a = words
	subtitle.modulate.a = words
	hint.modulate.a = clampf((time - SKIP_GUARD) / 0.3, 0.0, 1.0) * 0.85
	_place_roll()
	back.queue_redraw()
	stage.queue_redraw()


func _input(event: InputEvent) -> void:
	if not playing:
		return
	var pressed := false
	if event is InputEventMouseButton:
		pressed = event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
	elif event is InputEventScreenTouch:
		pressed = event.pressed
	else:
		pressed = event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")
	if not pressed:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	press()


## Ein Druck (Taste, Knopf, Klick, Tippen): überspringt, wenn der Abspann schon einmal lief.
func press() -> void:
	if playing and skippable and time >= SKIP_GUARD:
		finish()


func _label_hint() -> void:
	if hint == null:
		return
	if touch and not InputPrompts.pad:
		hint.text = Lang.t("Tippen zum Überspringen")
	else:
		hint.text = Lang.t("Überspringen") + "  " + InputPrompts.key(Lang.t("Leertaste"), "A")


# ---------------------------------------------------------------------------
# Rolle: Bosse, Mitwirkende, Dank

## Alle Bosse mit Namen in der Reihenfolge der Sorten, ohne Rohbauten, jeder Name einmal; geheime, die man noch nicht
## getroffen hat, als Schatten (secret).
static func boss_list() -> Array:
	var out: Array = []
	var names := {}
	for kind in EnemyTypes.TYPES.size():
		var type: Dictionary = EnemyTypes.TYPES[kind]
		var flags := int(type.get("flags", 0))
		if not flags & EnemyTypes.F_BOSS or flags & EnemyTypes.F_DRAFT or names.has(type["name"]):
			continue
		names[type["name"]] = true
		var hidden := false
		match kind:
			EnemyTypes.CEO_LEDER:
				hidden = not Unlocks.boss_seen(Unlocks.SECRET_SEEN)
			EnemyTypes.YACHT_INVESTOR:
				hidden = not Unlocks.boss_seen(Unlocks.SECRET_YACHT)
			EnemyTypes.HAUSMEISTER:
				hidden = not Unlocks.boss_seen(Unlocks.SECRET_HAUSMEISTER)
		out.append({"kind": kind, "name": str(type["name"]), "secret": hidden})
	return out


func _build_roll() -> void:
	for child in roll.get_children():
		child.queue_free()
	roll.add_child(_line(Lang.t("Die Bosse"), 26, UiTheme.GOLD, true))
	roll.add_child(_gap(10.0))
	for boss in boss_list():
		var look := Encyclopedia.picture(int(boss["kind"]))
		var atlas := AtlasTexture.new()
		atlas.atlas = look[0]
		atlas.region = look[1]
		var picture := TextureRect.new()
		picture.texture = atlas
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var region: Rect2 = look[1]
		var scale := BOSS_HEIGHT / maxf(region.size.y, 1.0) * 2.0
		picture.custom_minimum_size = region.size * scale
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if boss["secret"]:
			picture.modulate = Color(0.0, 0.0, 0.0, 0.85)
		roll.add_child(picture)
		roll.add_child(_line("???" if boss["secret"] else Lang.t(boss["name"]), 16, UiTheme.INK, false))
		roll.add_child(_gap(14.0))
	roll.add_child(_gap(30.0))
	roll.add_child(_line(Lang.t("Ein Spiel von chrizz"), 26, UiTheme.GOLD, true))
	roll.add_child(_line(Lang.t("Copyright 2026 chrizz. Grafik, Töne und Musik sind eigene Arbeit, erzeugt von Skripten im Projekt."), 13, UiTheme.MUTED, false))
	roll.add_child(_gap(24.0))
	roll.add_child(_line(Lang.t("Fremdinhalte"), 16, UiTheme.CYAN, true))
	for entry in Licenses.credits():
		roll.add_child(_gap(6.0))
		roll.add_child(_line(str(entry[0]), 13, UiTheme.INK, true))
		roll.add_child(_line(str(entry[1]), 13, UiTheme.MUTED, false))
	roll.add_child(_gap(60.0))
	roll.add_child(_line(Lang.t("Danke fürs Spielen!"), 26, UiTheme.GOLD, true))


func _line(text: String, font_size: int, color: Color, bold: bool) -> Label:
	var label := UiTheme.shadow(UiTheme.label(text, font_size, color, bold))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(minf(560.0, maxf(size.x - 40.0, 200.0)), 0.0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return label


func _gap(height: float) -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(1.0, height)
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


## Die Rolle zieht von unten herauf: ab T_ROLL, bis „Danke fürs Spielen!“ zu ROLL_END in der Mitte steht.
func _place_roll() -> void:
	var height := roll.get_combined_minimum_size().y
	var width := minf(580.0, maxf(size.x - 20.0, 220.0))
	roll.size = Vector2(width, height)
	var u := clampf((time - T_ROLL) / (ROLL_END - T_ROLL), 0.0, 1.0)
	var start := size.y
	var stop := size.y * 0.5 - height + 18.0
	roll.position = Vector2((size.x - width) * 0.5, lerpf(start, stop, u))
	roll.visible = time >= T_ROLL - 0.1


# ---------------------------------------------------------------------------
# Zeichnen

## Nachtgrund mit langsam ziehenden Knoten und Linien (eine Bildbreite in rund 100 Sekunden).
func _draw_back() -> void:
	var area := Rect2(Vector2.ZERO, size)
	back.draw_rect(area, NIGHT)
	var drift := time * 0.01
	var points: Array = []
	for node in _nodes:
		var at := Vector2(fposmod(node.x - drift * node.z, 1.0) * size.x, node.y * size.y)
		points.append(at)
	for k in points.size():
		var a: Vector2 = points[k]
		var b: Vector2 = points[(k * 7 + 3) % points.size()]
		if a.distance_to(b) < size.x * 0.22:
			back.draw_line(a, b, Color(NODE, 0.08), 1.0)
	for k in points.size():
		var node: Vector3 = _nodes[k]
		back.draw_circle(points[k], 1.0 + node.z * 1.5, Color(NODE, 0.18 + 0.25 * node.z))


## Boden und laufende Figuren: erst das Team nach rechts hinaus, dann die Reihe aller Figuren.
func _draw_stage() -> void:
	if time >= T_ROLL:
		return
	var floor_y := size.y * 0.78
	var fade := clampf((T_ROLL - time) / 1.0, 0.0, 1.0)
	stage.draw_line(Vector2(0.0, floor_y), Vector2(size.x, floor_y), Color(NODE, 0.25 * fade), 1.0)
	var frame := int(time * WALK_FPS) % 4
	var w := FIGURE.x * px
	if time < T_PARADE:
		# Das Team: aus der Mitte gemütlich nach rechts aus dem Bild
		var u := clampf((time - T_TEAM) / (T_PARADE - T_TEAM - 1.0), 0.0, 1.0)
		var lead := lerpf(size.x * 0.42, size.x + w * (team.size() + 1), u)
		for k in team.size():
			_figure(str(team[k]), Vector2(lead - k * w * 1.3, floor_y), frame if u > 0.0 and u < 1.0 else 0, 1.0)
		return
	# Alle Figuren in einer Reihe von links nach rechts
	var span := (heroes.size() + 1) * w * 1.25 + size.x
	var u := clampf((time - T_PARADE) / (T_ROLL - T_PARADE - 0.5), 0.0, 1.0)
	var head := -w + u * span
	for k in heroes.size():
		var x := head - k * w * 1.25
		if x > -w and x < size.x + w:
			_figure(str(heroes[k]), Vector2(x, floor_y), (frame + k) % 4, fade)


func _figure(id: String, foot: Vector2, frame: int, alpha: float) -> void:
	var texture := Characters.texture(id)
	var rect := Rect2(foot - Vector2(FIGURE.x * px * 0.5, FIGURE.y * px), FIGURE * px)
	stage.draw_texture_rect_region(texture, rect, Rect2(Vector2(frame * FIGURE.x, 0.0), FIGURE), Color(1, 1, 1, alpha))
