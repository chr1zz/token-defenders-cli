class_name ChestShow
extends Control
## Aktenkoffer-Show: Bevor das ChestPanel zeigt, was im Koffer war, läuft sechs bis acht Sekunden eine
## Zwischensequenz. Ein Mann im schwarzen Anzug (eine Hommage an einen berühmten Filmauftritt mit
## Aktenkoffer) hält den Koffer vor sich. Die Schlösser schnappen auf, der Deckel geht zu ihm hin auf, so
## dass man nur seine Rückseite sieht; goldenes Licht scheint heraus, Funken steigen auf, sein staunendes
## Gesicht leuchtet golden, ein Chor schwillt an. Dann dreht sich der Koffer um: Blitz, Strahlen,
## Funkenregen, ein Schwall Münzen, aus dem Koffer sprudelt kurz Gold, und die Gegenstände steigen heraus
## und ploppen mit Geklimper im Bogen über ihm auf, mit dem Namen in Gold darunter; Entwicklungen und
## Fusionen bekommen den größten Auftritt. Zum Schluss zählt der Token-Cache hoch, dann kommt das
## ChestPanel, schon aufgedeckt. Seit 0.17.3 länger und lauter (Wunsch von chrizz: „mehr Dopamin-Geklimper“).
##
## Leertaste, Enter, A an jedem Gamepad (Koop an einem Gerät: jede Figur), Esc, B oder ein Klick
## überspringen gleich ins Panel; dessen Schutzzeit (ChestPanel.GUARD_MS) beginnt dann neu, derselbe Druck
## schließt es also nicht wieder. Alles hängt an time: echte Zeit über _process, Tests rufen advance
## direkt; die Runde steht derweil (Game.State.CHEST). Bilder aus chest_show.png (tools/sprites.py),
## Lagen in AtlasIndex.SHOW; Töne latch, choir, reveal und klimper aus tools/sounds.py. Die Backofen-Show (OvenShow) erbt
## von hier: Zeitplan (_schedule), Lage (_layout), Herkunft der Gegenstände (_inner, _item_start) und Bilder sind dort
## eigene, Überspringen, Namen, Funken, Token-Cache und Panel dieselben.
##
## Koffer-Jackpot (seit 29.10.2026, Game.drop_chest, Stufe in jackpot, vor play setzen wie Hud.show_chest): Hat ein
## gewöhnlicher Koffer drei Sachen, trägt der Kofferöffner von Anfang an episch lila Haare und das Licht aus dem Koffer ist
## lila statt golden; bei fünf Sachen (noch seltener) Gold-Lila: goldene Locken im lila Haar, goldenes und lila Licht im
## Wechsel. Man sieht den Jackpot also, bevor der Koffer aufgeht. Eigene Fassungen der Figur im Atlas (FRAMES, keine
## Tönung je Knoten), das Licht über die Farbe der Zeichenaufrufe (_hue). Der Chor singt tiefer und damit länger
## (CHOIR_PITCH: Er beginnt weiter mit dem Deckel und endet beim Aufdecken, die Spannung dauert also etwas länger), beim
## Aufdecken ein eigener, fetterer Ton (REVEAL_SOUNDS) und der Titel „Jackpot!“ oder „Mega-Jackpot!“, dann steigen die
## Sachen in festem Abstand nacheinander im Bogen auf (ITEM_GAP). Alles, was pulsiert, bleibt unter 3 Hz.

## Zeitplan in Sekunden ab dem Aufheben: Abdunkeln und Hochgleiten, zwei Schlösser, Deckel in drei
## Stufen, Goldlicht im Gesicht, Umdrehen, Aufdecken
const T_IN := 0.45
const T_LATCH := [0.95, 1.2]
const T_LID := 1.45
const LID_STEP := 0.09
const T_GLOW := 1.5
const T_TURN := 3.7
const TURN := 0.3
const T_REVEAL := T_TURN + TURN
## Länge des Chors (tools/sounds.py): Er endet genau beim Aufdecken
const CHOIR := 2.55
## So lange steigt ein Gegenstand aus dem Koffer an seinen Platz, so lange zählt der Token-Cache hoch,
## so lange bleibt am Ende alles stehen, so lange blendet die Show über dem Panel aus
const RISE := 0.5
const CACHE_TIME := 0.8
const HOLD := 1.2
const FADE := 0.25
## So lange sprudelt nach dem Aufdecken Gold aus dem Koffer (wird dabei schwächer)
const FOUNTAIN := 1.3
## Die ersten Augenblicke zählen keine Eingaben: Wer gerade etwas drückt, überspringt nicht aus Versehen
const SKIP_GUARD := 0.25
## Figur und Koffer in Bildpunkten; unten ragt die Figur so viele Zeilen aus dem Bild
const FIGURE := Vector2(64, 76)
const CASE := Vector2(56, 44)
const CROP := 4
const CASE_FRAMES := ["koffer_zu", "koffer_halb", "koffer_auf", "deckel_1", "deckel_2", "deckel_3"]
## Breite der Namen unter den Gegenständen
const NAME_WIDTH := 144.0
const SPARKS := 256
const WHITE_GOLD := Color(1.0, 0.95, 0.75)
const EMBER := Color(1.0, 0.62, 0.2)
const COIN := Color(1.0, 0.78, 0.16)
const COIN_RIM := Color(0.36, 0.2, 0.02)
## Koffer-Jackpot je Stufe (0 gewöhnlich, 1 lila mit drei Sachen, 2 Gold-Lila mit fünf): Tonhöhe des Chors (tiefer ist
## länger: die Spannung wächst um CHOIR / Tonhöhe − CHOIR), Ton beim Aufdecken, Abstand der aufsteigenden Gegenstände
## (0: wie bisher nach ihrer Zahl) und die Bilder der Figur: ernst, staunend, im Licht, Hände im Licht (die Hände ohne
## Licht sind in allen Stufen dieselben). Der Titel beim Aufdecken steht in Game.JACKPOT_TITLES.
const CHOIR_PITCH := [1.0, 0.82, 0.72]
const REVEAL_SOUNDS := ["reveal", "jackpot3", "jackpot5"]
const ITEM_GAP := [0.0, 0.45, 0.38]
const FRAMES := [["mann", "staunen", "gold", "haende_gold"],
	["mann_lila", "staunen_lila", "gold_lila", "haende_lila"],
	["mann_goldlila", "staunen_goldlila", "gold_goldlila", "haende_gold"]]
## Schrift des Titels beim Jackpot: lila, bei Gold-Lila golden mit lila Kontur
const LILA := Color("#d08cff")
const LILA_DARK := Color("#4a1670")
## Funken je Stufe beim Aufdecken
const REVEAL_SPARKS := [72, 110, 150]
## Glitzern am lila Haar vor dem Aufdecken: Punkte in Bildpunkten der Figur, Takt (Hz, unter 3)
const HAIR_GLINTS := [Vector2(20, 4), Vector2(44, 6), Vector2(14, 20), Vector2(50, 22)]
const GLINT_HZ := 1.4

static var _glow: GradientTexture2D
static var _vignette: GradientTexture2D

var panel: ChestPanel
## In dieser Runde mit dem Daumenstick gespielt: Dann heißt der Hinweis „Tippen“
var touch := false
## Stufe des Koffer-Jackpots (0 bis 2) für die nächste Show: vor play setzen (Hud.show_chest), play übernimmt sie in
## tier. Die Backofen- und die Schließfach-Show haben immer 0.
var jackpot := 0
var tier := 0
## Umdrehen und Aufdecken der laufenden Show: beim Jackpot später (der tiefere Chor ist länger), sonst T_TURN, T_REVEAL
var t_turn := T_TURN
var t_reveal := T_REVEAL
var rewards: Array[Dictionary] = []
var who: Player
var cache := 0
var time := 0.0
var playing := false
## Nach dem Ende blendet die Show so lange noch über dem Panel aus
var fading := 0.0
var end_time := 0.0
## Wann jeder Gegenstand aus dem Koffer steigt
var item_times: Array[float] = []
## [Zeit, Callable], nach Zeit geordnet
var events: Array = []
var next_event := 0
var shake := 0.0
var flash := 0.0
## Der Koffer ruckt kurz, wenn ein Schloss aufschnappt
var bump := 0.0
var emit := 0.0
var title_time := 0.0
var cache_from := -1.0
var cache_shown := -1
var rng := RandomNumberGenerator.new()
# Funken als Felder (Ringpuffer)
var spark_x := PackedFloat32Array()
var spark_y := PackedFloat32Array()
var spark_vx := PackedFloat32Array()
var spark_vy := PackedFloat32Array()
var spark_fall := PackedFloat32Array()
var spark_age := PackedFloat32Array()
var spark_life := PackedFloat32Array()
## 1: Münze aus dem Springbrunnen (dreht sich, mit dunklem Rand über dem Licht), 0: Funke
var spark_coin := PackedByteArray()
var spark_next := 0
## Bis wann der letzte Funke glüht: danach überspringen Bewegen und Zeichnen die 256 Plätze
var spark_until := -1.0
# Lage, jedes Bild neu: Größe eines Bildpunkts, Figur und Koffer oben links, Plätze der Gegenstände
var px := 3
## Bild der Figur (Mann und Hände; die Schließfach-Show nimmt den Yacht-Investor in derselben Lage, VaultShow)
var figure_sheet: Texture2D = Art.CHEST_SHOW
var figure_at := Vector2.ZERO
var case_at := Vector2.ZERO
## Bühne neben der Faltzone (_fit_regions): Mitte und Breite; ohne Faltzone (folded false) die ganze Fläche
var folded := false
var stage_mid := 0.0
var stage_wide := 0.0
var targets: Array[Vector2] = []
# Ebenen von hinten nach vorn; die mit Licht mischen additiv
var back: Control
var stage: Control
var rays: Control
var body: Control
var beams: Control
var case_layer: Control
var front: Control
var items: Control
var words: Control
var flash_rect: ColorRect
var title: Label
var cache_label: Label
var hint: Label
var names: Array[Label] = []
var badges: Array[Label] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	back = _layer(self, false)
	back.draw.connect(_draw_back)
	stage = Control.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	rays = _layer(stage, true)
	rays.draw.connect(_draw_rays)
	body = _layer(stage, false)
	body.draw.connect(_draw_body)
	beams = _layer(stage, true)
	beams.draw.connect(_draw_beams)
	case_layer = _layer(stage, false)
	case_layer.draw.connect(_draw_case)
	front = _layer(stage, true)
	front.draw.connect(_draw_front)
	items = _layer(stage, false)
	items.draw.connect(_draw_items)
	words = _layer(stage, false)
	cache_label = UiTheme.label("", 13, UiTheme.CYAN, false, 4)
	cache_label.visible = false
	words.add_child(cache_label)
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(1, 1, 1, 0)
	add_child(flash_rect)
	title = UiTheme.label("", 26, UiTheme.GOLD, true, 6)
	title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	title.offset_top = 6.0
	title.offset_bottom = 40.0
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	hint = UiTheme.shadow(UiTheme.label("", 13, UiTheme.MUTED))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -260.0
	hint.offset_right = -6.0
	hint.offset_top = -20.0
	hint.offset_bottom = -4.0
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(hint)
	spark_x.resize(SPARKS)
	spark_y.resize(SPARKS)
	spark_vx.resize(SPARKS)
	spark_vy.resize(SPARKS)
	spark_fall.resize(SPARKS)
	spark_age.resize(SPARKS)
	spark_life.resize(SPARKS)
	spark_coin.resize(SPARKS)
	visible = false
	set_process(false)
	ScreenRegions.watch(self, _fit_regions)
	InputPrompts.watch(_label_hint)
	_label_hint()


func _layer(parent: Control, additive: bool) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if additive:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = material
		# Licht darf weich sein, die Bilder bleiben scharf
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(layer)
	return layer


## Show für einen Koffer starten; who und cache wie bei ChestPanel.open. Läuft schon eine, fängt sie neu an.
func play(rewards_: Array[Dictionary], who_: Player = null, cache_: int = 0) -> void:
	stop()
	rewards = rewards_
	who = who_
	cache = cache_
	tier = clampi(jackpot, 0, FRAMES.size() - 1)
	t_turn = T_TURN + CHOIR / float(CHOIR_PITCH[tier]) - CHOIR
	t_reveal = t_turn + TURN
	_paint_title(UiTheme.GOLD)
	time = 0.0
	shake = 0.0
	flash = 0.0
	bump = 0.0
	emit = 0.0
	cache_from = -1.0
	cache_shown = -1
	rng.seed = 4711
	spark_age.fill(1.0)
	spark_life.fill(0.0)
	spark_until = -1.0
	_schedule()
	events.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	next_event = 0
	_make_labels()
	modulate = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = true
	playing = true
	_label_hint()
	set_process(true)
	advance(0.0)


## Zeitplan: wann jeder Gegenstand aufsteigt (item_times), wann alles endet (end_time), Ereignisse (events, ungeordnet).
func _schedule() -> void:
	# Gegenstände nacheinander, bei vielen dichter; Entwicklungen und Fusionen bekommen mehr Zeit. Der
	# Token-Cache zählt hoch, während der letzte ankommt.
	item_times.clear()
	# Beim Jackpot in festem Abstand, damit man jede Sache einzeln ankommen sieht
	var gap := float(ITEM_GAP[tier]) if tier > 0 else clampf(1.2 / maxf(1.0, rewards.size()), 0.3, 0.55)
	var at := t_reveal + 0.4
	var last_land := t_reveal
	for k in rewards.size():
		item_times.append(at)
		last_land = at + RISE
		at += gap + (0.25 if _special(k) else 0.0)
	var count_at := last_land
	end_time = maxf(last_land + HOLD, (count_at + CACHE_TIME + 0.45) if cache > 0 else 0.0)
	var pitch := float(CHOIR_PITCH[tier])
	events = [
		[0.2, func() -> void: Sfx.duck(-13.0 if tier > 0 else -10.0)],
		[T_LATCH[0], _latch.bind(0)],
		[T_LATCH[1], _latch.bind(1)],
		[t_reveal - CHOIR / pitch, func() -> void: Sfx.play("choir", pitch)],
		[T_LID, _open_lid],
		[t_turn, func() -> void: Sfx.play("whip", 0.7)],
		[t_turn + TURN * 0.5, _swap],
		[t_reveal, _reveal],
		[t_reveal + (1.6 if tier > 0 else 0.7), func() -> void: Sfx.duck(0.0)],
		[end_time, _finish],
	]
	for k in rewards.size():
		events.append([item_times[k] + RISE, _land.bind(k)])
	if cache > 0:
		events.append([count_at, func() -> void: cache_from = time])


## Sofort ins Panel, alles aufgedeckt (Leertaste, Klick).
func skip() -> void:
	if not playing:
		return
	var shown := _panel_rewards()
	var picker := who
	var amount := cache
	var won := tier
	stop()
	if panel != null:
		panel.open(shown, picker, amount, true, won)


## Aufräumen ohne Panel (Hud.hide_panels: nächster Koffer, Rundenende, Titelbild).
func stop() -> void:
	if playing:
		Sfx.stop("choir")
	if playing or fading > 0.0:
		Sfx.duck(0.0)
	playing = false
	fading = 0.0
	visible = false
	set_process(false)
	events.clear()
	next_event = 0
	_free_labels()
	if title != null:
		title.text = ""
		cache_label.visible = false


func _exit_tree() -> void:
	if playing:
		Sfx.stop("choir")
		Sfx.duck(0.0)


func _process(delta: float) -> void:
	advance(delta)


## Zeit weiter: Ereignisse auslösen, Funken bewegen, neu zeichnen.
func advance(delta: float) -> void:
	if fading > 0.0:
		fading = maxf(0.0, fading - delta)
		modulate.a = fading / FADE
		if fading <= 0.0:
			visible = false
			set_process(false)
			_free_labels()
		return
	if not playing:
		return
	time += delta
	while playing and next_event < events.size() and float(events[next_event][0]) <= time:
		var callback: Callable = events[next_event][1]
		next_event += 1
		callback.call()
	if not playing:
		return
	shake = maxf(0.0, shake - delta * 2.2)
	flash = maxf(0.0, flash - delta * 4.5)
	bump = maxf(0.0, bump - delta)
	# In der Spannung bebt das Bild immer stärker
	if time > T_GLOW and time < t_turn:
		shake = maxf(shake, 0.1 + 0.3 * (time - T_GLOW) / (t_turn - T_GLOW))
	_layout()
	_emit_sparks(delta)
	_move_sparks(delta)
	_update_words()
	flash_rect.color = _hue(Color(1.0, 0.95, 0.8, flash * 0.65))
	flash_rect.visible = flash > 0.0
	hint.modulate.a = clampf((time - SKIP_GUARD) / 0.3, 0.0, 1.0) * 0.85
	for layer in [back, rays, body, beams, case_layer, front, items]:
		layer.queue_redraw()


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
	if time >= SKIP_GUARD:
		skip()


## Hinweis unten rechts: Tastatur, Gamepad oder Tippen.
func _label_hint() -> void:
	if hint == null:
		return
	if touch and not InputPrompts.pad:
		hint.text = Lang.t("Tippen zum Überspringen")
	else:
		hint.text = Lang.t("Überspringen") + "  " + InputPrompts.key(Lang.t("Leertaste"), "A")


# ---------------------------------------------------------------------------
# Ereignisse

func _latch(k: int) -> void:
	Sfx.play("latch", 1.0 + 0.14 * k)
	bump = 0.07
	shake = maxf(shake, 0.12)


func _open_lid() -> void:
	shake = maxf(shake, 0.25)
	flash = maxf(flash, 0.1)


## Mitten im Umdrehen: weißgoldener Blitz, dann sieht man hinein.
func _swap() -> void:
	flash = 0.4
	shake = maxf(shake, 0.3)


func _reveal() -> void:
	Sfx.play(REVEAL_SOUNDS[tier])
	flash = 0.75 if tier == 0 else 0.9
	shake = 1.0 + 0.2 * tier
	# Beim Jackpot steht er gleich groß da: „Jackpot!“ in Lila, „Mega-Jackpot!“ in Gold mit lila Kontur
	if tier > 0:
		title.text = Lang.t(Game.JACKPOT_TITLES[tier])
		title_time = time
		_paint_title(LILA if tier == 1 else UiTheme.GOLD, LILA_DARK)
	var center := _inner()
	var unit := px / 3.0
	for k in REVEAL_SPARKS[tier]:
		var angle := rng.randf_range(-PI * 0.93, -PI * 0.07)
		var speed := rng.randf_range(110.0, 340.0 + 60.0 * tier) * unit
		_spark(center + Vector2(rng.randf_range(-14.0, 14.0) * unit, 0.0), Vector2.from_angle(angle) * speed,
			rng.randf_range(0.9, 1.7), 320.0 * unit)


## Ein Gegenstand kommt an seinem Platz an: Plopp, Münzen, Funken, bei Entwicklung oder Fusion der große Moment.
func _land(k: int) -> void:
	var special := _special(k)
	Sfx.play("levelup" if special else "pickup", 1.0 if special else 1.0 + 0.08 * k)
	Sfx.play("klimper", 1.0 + 0.06 * k)
	shake = maxf(shake, 0.7 if special else 0.25)
	if special:
		flash = maxf(flash, 0.45)
		title.text = Lang.t("Entwicklung!") if rewards[k]["type"] == "evolution" else Lang.t("Fusion!")
		title_time = time
		_paint_title(UiTheme.GOLD)
	var unit := px / 3.0
	for n in (26 if special else 14):
		var angle := TAU * n / (26.0 if special else 14.0) + rng.randf_range(-0.2, 0.2)
		_spark(targets[k], Vector2.from_angle(angle) * rng.randf_range(70.0, 170.0) * unit, rng.randf_range(0.4, 0.75), 140.0 * unit)


func _finish() -> void:
	var shown := _panel_rewards()
	var picker := who
	var amount := cache
	Sfx.duck(0.0)
	playing = false
	events.clear()
	set_process(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fading = FADE
	if panel != null:
		panel.open(shown, picker, amount, true, tier)


## Farbe des großen Titels (Jackpot lila, sonst Gold) und seiner Kontur (ohne: die des Themes).
func _paint_title(color: Color, outline: Color = Color.TRANSPARENT) -> void:
	if title == null:
		return
	title.add_theme_color_override("font_color", color)
	if outline.a > 0.0:
		title.add_theme_color_override("font_outline_color", outline)
	else:
		title.remove_theme_color_override("font_outline_color")


## Farbe eines Lichts in der Stufe des Jackpots: golden wie bisher, lila (die Kanäle des Golds getauscht: aus Gold wird
## Violett, aus Weißgold Flieder, aus Glut tiefes Lila) oder bei Gold-Lila im Wechsel nach part (Strahl, Funke, Schein).
func _hue(color: Color, part: int = 0) -> Color:
	if tier == 0 or (tier == 2 and part % 2 == 0):
		return color
	return Color(color.g, color.b, color.r, color.a)


# ---------------------------------------------------------------------------
# Zustand je Zeitpunkt

## Was das Panel danach zeigt (die Backofen-Show hat dazu die Grafikkarte in rewards, die nicht ins Panel gehört).
func _panel_rewards() -> Array[Dictionary]:
	return rewards


## Mitte des Inneren: Von dort steigen die Gegenstände auf, dort sprudelt Gold und zählt der Token-Cache.
func _inner() -> Vector2:
	return case_at + _point("innen") * px


## Wo Gegenstand k aufsteigt.
func _item_start(_k: int) -> Vector2:
	return _inner()


func _special(k: int) -> bool:
	return rewards[k]["type"] in ["evolution", "fusion"]


## Größe eines Bildpunkts der Gegenstände: größer als die Figur, Entwicklungen und Fusionen noch größer;
## auf sehr flachen Bildschirmen eine Stufe kleiner, damit über dem Kopf Platz bleibt.
func _item_px(k: int) -> int:
	return px + (2 if _special(k) else 1) - (1 if size.y < 350.0 else 0)


func _point(part: String) -> Vector2:
	var at: Array = AtlasIndex.SHOW[part]
	return Vector2(at[0], at[1])


func _case_frame() -> String:
	if time >= t_turn + TURN * 0.5:
		return "koffer_offen"
	for k in [2, 1, 0]:
		if time >= T_LID + LID_STEP * k:
			return "deckel_%d" % (k + 1)
	if time >= T_LATCH[1]:
		return "koffer_auf"
	if time >= T_LATCH[0]:
		return "koffer_halb"
	return "koffer_zu"


## Wie viel Licht aus dem Spalt kommt: 0 zu, 1 ganz offen; beim Umdrehen geht es zurück.
func _open() -> float:
	if time < T_LID or time >= t_turn + TURN * 0.5:
		return 0.0
	var open := _ease_out(clampf((time - T_LID) / (LID_STEP * 3.0), 0.0, 1.0))
	if time > t_turn:
		open *= 1.0 - (time - t_turn) / (TURN * 0.5)
	return open


## Wie golden sein Gesicht leuchtet (pulsiert).
func _lit() -> float:
	if time < T_GLOW:
		return 0.0
	return clampf((time - T_GLOW) / 0.3, 0.0, 1.0) * (0.86 + 0.14 * sin(time * 9.0))


## Breite des Koffers beim Umdrehen: 1 normal, 0 hochkant zum Betrachter.
func _squash() -> float:
	if time < t_turn or time >= t_reveal:
		return 1.0
	return absf(cos((time - t_turn) / TURN * PI))


## Ein Gegenstand: [sichtbar, Lage, Größe, frischer Plopp 0 bis 1].
func _item_pose(k: int) -> Array:
	var since := time - item_times[k]
	if since < 0.0:
		return [false, Vector2.ZERO, 0.0, 0.0]
	var start := _item_start(k)
	var u := clampf(since / RISE, 0.0, 1.0)
	var eased := _ease_out(u)
	var at := start.lerp(targets[k], eased) + Vector2(0.0, -sin(u * PI) * 14.0 * px)
	if since < RISE:
		return [true, at, lerpf(0.3, 1.0, eased), 0.0]
	var landed := since - RISE
	return [true, at, 1.0 + 0.5 * exp(-6.5 * landed) * cos(12.0 * landed), exp(-6.0 * landed)]


static func _ease_out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


## Bühne mit Faltzone (iPhone Duo halb geöffnet, ScreenRegions): Figur, Koffer und Inhalt in einer Hälfte, der Titel
## darüber; das Abdunkeln bleibt über allem. Ohne Faltzone die ganze Breite.
func _fit_regions() -> void:
	var side := ScreenRegions.side_in(self)
	folded = ScreenRegions.fold_in(self).has_area()
	stage_mid = side.get_center().x
	stage_wide = side.size.x
	title.offset_left = side.position.x if folded else 0.0
	title.offset_right = side.end.x - size.x if folded else 0.0


func _layout() -> void:
	px = clampi(int((size.y + 40.0) / 120.0), 2, 6)
	if not folded:
		stage_mid = size.x * 0.5
		stage_wide = size.x
	var rise := 1.0 - _ease_out(clampf(time / T_IN, 0.0, 1.0))
	var rest := size.y - (FIGURE.y - CROP) * px
	figure_at = Vector2(roundf(stage_mid - FIGURE.x * px * 0.5), roundf(rest + rise * size.y * 0.8))
	case_at = figure_at + _point("koffer_lage") * px - Vector2(0.0, px if bump > 0.0 else 0.0)
	# Plätze der Gegenstände im Bogen über ihm, der mittlere über dem Kopf
	targets.resize(rewards.size())
	# Der oberste Gegenstand bleibt unter dem Titel (Entwicklung!) und so weit über dem Kopf, dass sein Name passt
	var top := maxf(44.0 + 8.0 * (px + (1 if size.y >= 350.0 else 0)), rest - 24.0 * px)
	var middle := rest + 30.0 * px
	var radius := Vector2(clampf(stage_wide * 0.5 - 16.0 * px - 30.0, 120.0, 90.0 * px), middle - top)
	var span := deg_to_rad(minf(150.0, 37.5 * (rewards.size() - 1)))
	for k in rewards.size():
		var angle := 0.0 if rewards.size() == 1 else -span * 0.5 + span * k / (rewards.size() - 1)
		targets[k] = Vector2(roundf(stage_mid + radius.x * sin(angle)), roundf(middle - radius.y * cos(angle)))
	var wobble := shake * px
	stage.position = Vector2(roundf(sin(time * 73.0) * wobble), roundf(cos(time * 61.0) * wobble))
	# In der Spannung leicht heranzoomen, um den Spalt mit dem Licht; der Blitz beim Umdrehen verdeckt den Sprung zurück
	var zoom := 0.0
	if time >= T_GLOW and time < t_turn + TURN * 0.5:
		zoom = 0.06 * _ease_out(clampf((time - T_GLOW) / (t_turn - T_GLOW), 0.0, 1.0))
	stage.pivot_offset = case_at + Vector2(CASE.x * 0.5, float(AtlasIndex.SHOW["kante"][5])) * px
	stage.scale = Vector2.ONE * (1.0 + zoom)


# ---------------------------------------------------------------------------
# Funken

func _spark(at: Vector2, velocity: Vector2, life: float, fall: float, coin := false) -> void:
	var i := spark_next
	spark_next = (spark_next + 1) % SPARKS
	spark_x[i] = at.x
	spark_y[i] = at.y
	spark_vx[i] = velocity.x
	spark_vy[i] = velocity.y
	spark_fall[i] = fall
	spark_age[i] = 0.0
	spark_life[i] = life
	spark_coin[i] = 1 if coin else 0
	spark_until = maxf(spark_until, time + life)


## Solange der Deckel offen steht, steigen Funken hinter ihm auf; nach dem Aufdecken sprudelt Gold heraus.
func _emit_sparks(delta: float) -> void:
	var since := time - t_reveal
	if since >= 0.0 and since < FOUNTAIN:
		_fountain(delta, 1.0 - since / FOUNTAIN)
		return
	var open := _open()
	if open <= 0.0:
		return
	emit += delta * 50.0 * open
	var unit := px / 3.0
	var edge := case_at.y + float(AtlasIndex.SHOW["kante"][CASE_FRAMES.find(_case_frame())]) * px
	var rim: Array = AtlasIndex.SHOW["koffer_rand"]
	while emit >= 1.0:
		emit -= 1.0
		var at := Vector2(case_at.x + rng.randf_range(rim[0] + 3, rim[1] - 3) * px, edge - rng.randf_range(0.0, 2.0) * px)
		_spark(at, Vector2(rng.randf_range(-25.0, 25.0), rng.randf_range(-140.0, -60.0)) * unit, rng.randf_range(0.5, 1.0), -30.0 * unit)


## Springbrunnen aus Gold über dem offenen Koffer: Münzen und Funken steil hinauf, sie fallen zurück, er versiegt
## mit strength.
func _fountain(delta: float, strength: float) -> void:
	emit += delta * 100.0 * strength
	var unit := px / 3.0
	var center := _inner()
	while emit >= 1.0:
		emit -= 1.0
		var velocity := Vector2.from_angle(rng.randf_range(-PI * 0.7, -PI * 0.3)) * rng.randf_range(260.0, 460.0) * unit
		_spark(center + Vector2(rng.randf_range(-10.0, 10.0) * unit, 0.0), velocity, rng.randf_range(1.0, 1.7), 400.0 * unit,
			rng.randf() < 0.6)


func _move_sparks(delta: float) -> void:
	if time > spark_until + delta:
		return
	var drag := 1.0 - minf(0.8 * delta, 1.0)
	for i in SPARKS:
		if spark_age[i] >= spark_life[i]:
			continue
		spark_age[i] += delta
		spark_vy[i] += spark_fall[i] * delta
		spark_vx[i] *= drag
		spark_x[i] += spark_vx[i] * delta
		spark_y[i] += spark_vy[i] * delta


func _live_sparks() -> int:
	var count := 0
	for i in SPARKS:
		if spark_age[i] < spark_life[i]:
			count += 1
	return count


# ---------------------------------------------------------------------------
# Schrift: Namen, Stufe, Titel, Token-Cache

func _make_labels() -> void:
	for k in rewards.size():
		# Fett wie in ChestPanel und den Aufstiegskarten, mit einem Pixel Schatten statt Kontur (die füllte bei 16 Pixeln die
		# Buchstaben)
		var label := UiTheme.shadow(UiTheme.label(str(rewards[k]["name"]), 13, UiTheme.GOLD, true))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(NAME_WIDTH, 0.0)
		label.visible = false
		words.add_child(label)
		label.reset_size()
		names.append(label)
		# Bei vielen Sachen nur die Namen, sonst wird es eng
		var badge := UiTheme.shadow(UiTheme.label(str(rewards[k].get("badge", "")) if rewards.size() <= 4 else "", 13, UiTheme.INK))
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.custom_minimum_size = Vector2(NAME_WIDTH, 0.0)
		badge.visible = false
		words.add_child(badge)
		badge.reset_size()
		badges.append(badge)


func _free_labels() -> void:
	for label in names + badges:
		if is_instance_valid(label):
			label.get_parent().remove_child(label)
			label.queue_free()
	names.clear()
	badges.clear()


func _update_words() -> void:
	for k in names.size():
		var landed := time - item_times[k] - RISE
		var arrived := landed >= 0.0
		names[k].visible = arrived
		badges[k].visible = arrived and badges[k].text != ""
		if not arrived:
			continue
		var below := targets[k] + Vector2(0.0, 8.0 * _item_px(k) + 1.0)
		var alpha := clampf(landed / 0.15, 0.0, 1.0)
		names[k].position = (below - Vector2(names[k].size.x * 0.5, 0.0)).round()
		names[k].modulate.a = alpha
		badges[k].position = (below + Vector2(-badges[k].size.x * 0.5, names[k].size.y)).round()
		badges[k].modulate.a = alpha
	if title.text != "":
		var since := time - title_time
		title.pivot_offset = title.size * 0.5
		title.scale = Vector2.ONE * (1.0 + 0.6 * exp(-6.0 * since) * cos(11.0 * since))
		title.modulate.a = clampf(since / 0.06, 0.0, 1.0)
	if cache > 0 and cache_from >= 0.0:
		var since := time - cache_from
		var share := clampf(since / (CACHE_TIME * 0.8), 0.0, 1.0)
		var value := roundi(cache * _ease_out(share))
		if value != cache_shown:
			cache_shown = value
			cache_label.text = Lang.t("+%d Token-Cache") % value
			cache_label.reset_size()
			if value > 0:
				Sfx.play("token", 1.0 + 0.6 * share)
		cache_label.visible = true
		var center := _inner()
		var lift := 10.0 * px * _ease_out(clampf(since / 0.3, 0.0, 1.0))
		cache_label.position = (center - Vector2(cache_label.size.x * 0.5, lift + cache_label.size.y)).round()
		cache_label.modulate.a = clampf(since / 0.12, 0.0, 1.0)


# ---------------------------------------------------------------------------
# Zeichnen

static func _glow_texture() -> GradientTexture2D:
	if _glow == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_glow = GradientTexture2D.new()
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 64
		_glow.height = 64
	return _glow


static func _vignette_texture() -> GradientTexture2D:
	if _vignette == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.2), Color(0, 0, 0, 0.9)])
		_vignette = GradientTexture2D.new()
		_vignette.gradient = gradient
		_vignette.fill = GradientTexture2D.FILL_RADIAL
		_vignette.fill_from = Vector2(0.5, 0.5)
		_vignette.fill_to = Vector2(1.0, 0.5)
		_vignette.width = 64
		_vignette.height = 64
	return _vignette


func _glow_at(layer: Control, center: Vector2, radius: float, color: Color) -> void:
	layer.draw_texture_rect(_glow_texture(), Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)


## Vierzackiger Stern (Lichtblitz an einem Schloss).
func _star(layer: Control, center: Vector2, reach: float, color: Color) -> void:
	var thin := maxf(1.0, px * 0.7)
	layer.draw_colored_polygon(PackedVector2Array([center + Vector2(-reach, 0), center + Vector2(0, -thin),
		center + Vector2(reach, 0), center + Vector2(0, thin)]), color)
	layer.draw_colored_polygon(PackedVector2Array([center + Vector2(0, -reach), center + Vector2(thin, 0),
		center + Vector2(0, reach), center + Vector2(-thin, 0)]), color)


## Glitzern am lila Haar beim Jackpot, bis der Koffer aufgeht: kleine Sterne, die reihum mit GLINT_HZ aufleuchten (unter
## 3 Hz), lila, bei Gold-Lila abwechselnd golden.
func _draw_hair_glints() -> void:
	if tier == 0 or time >= t_reveal:
		return
	var appear := clampf((time - T_IN) / 0.3, 0.0, 1.0)
	for n in HAIR_GLINTS.size():
		var wave := sin(TAU * (GLINT_HZ * time - n * 0.27))
		if wave <= 0.3:
			continue
		var power := (wave - 0.3) / 0.7 * appear
		_star(front, figure_at + HAIR_GLINTS[n] * px, (2.0 + 3.0 * power) * px, _hue(Color(1.0, 0.95, 0.7, 0.9 * power), n + 1))


## Abdunkeln und Vignette; in der Spannung zieht sich die Vignette zusammen, beim Aufdecken geht sie auf.
func _draw_back() -> void:
	var dim := _ease_out(clampf(time / T_IN, 0.0, 1.0))
	back.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.85 * dim))
	var tight := clampf((time - T_GLOW) / 1.2, 0.0, 1.0)
	if time >= t_reveal:
		tight = maxf(0.2, 1.0 - (time - t_reveal) * 2.5)
	var grow := size * (0.3 - 0.24 * tight)
	back.draw_texture_rect(_vignette_texture(), Rect2(-grow, size + grow * 2.0), false, Color(1, 1, 1, dim))


## Hinter der Figur: warmer Schein, sobald das Licht kommt; nach dem Aufdecken kreisende Strahlen.
func _draw_rays() -> void:
	if time < t_reveal:
		var lit := _lit()
		if lit > 0.0:
			_glow_at(rays, figure_at + Vector2(32, 26) * px, 44.0 * px, _hue(Color(1.0, 0.7, 0.3, 0.3 * lit), 1))
		return
	var center := _inner()
	var strength := clampf((time - t_reveal) / 0.12, 0.0, 1.0) * (0.8 + 0.2 * sin(time * 5.0))
	var reach := size.length()
	for k in 18:
		var angle := time * 0.5 + TAU * k / 18.0
		var half := 0.065 if k % 2 == 0 else 0.035
		rays.draw_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle - half) * reach,
			center + Vector2.from_angle(angle + half) * reach]),
			PackedColorArray([_hue(Color(1.0, 0.85, 0.45, 0.38 * strength), k), _hue(Color(1.0, 0.75, 0.3, 0.0), k),
				_hue(Color(1.0, 0.75, 0.3, 0.0), k)]))
	_glow_at(rays, center, (70.0 + 8.0 * sin(time * 6.0)) * px, _hue(Color(1.0, 0.8, 0.4, 0.5 * strength), 1))


## Die Figur in der Fassung der Stufe (FRAMES): ernst, ab dem Licht staunend, darüber das Licht im Gesicht.
func _draw_body() -> void:
	var dest := Rect2(figure_at, FIGURE * px)
	var frames: Array = FRAMES[tier]
	body.draw_texture_rect_region(figure_sheet, dest, Art.show_rect(frames[1] if time >= T_GLOW else frames[0]))
	var lit := _lit()
	if lit > 0.0:
		body.draw_texture_rect_region(figure_sheet, dest, Art.show_rect(frames[2]), Color(1, 1, 1, lit))


## Licht aus dem offenen Koffer: Strahlen über der Deckelkante, heller Spalt, Schein im Gesicht und an
## den Seiten. Liegt zwischen Figur und Koffer, der Deckel verdeckt also, wo es herkommt.
func _draw_beams() -> void:
	var open := _open()
	if open <= 0.0:
		return
	var edge := case_at.y + float(AtlasIndex.SHOW["kante"][CASE_FRAMES.find(_case_frame())]) * px
	var rim: Array = AtlasIndex.SHOW["koffer_rand"]
	var left := case_at.x + (float(rim[0]) + 3.0) * px
	var right := case_at.x + (float(rim[1]) - 2.0) * px
	# Flackern des Lichts unter 3 Hz (11 und 5,3 je Sekunde ergeben 0,9 und 2,6 Hz)
	var power := open * (0.85 + 0.15 * sin(time * 11.0) * sin(time * 5.3))
	var width := (right - left) / 7.0
	for k in 7:
		var share := (k + 0.5) / 7.0
		var x := lerpf(left, right, share)
		var height := (34.0 + 12.0 * sin(time * 3.0 + k * 1.9)) * px * open
		var top_x := x + (share - 0.5) * 2.0 * height * 0.45
		var half := width * 0.32
		beams.draw_polygon(PackedVector2Array([Vector2(x - half, edge), Vector2(x + half, edge),
			Vector2(top_x + half * 2.4, edge - height), Vector2(top_x - half * 2.4, edge - height)]),
			PackedColorArray([_hue(Color(1.0, 0.85, 0.4, 0.55 * power), k), _hue(Color(1.0, 0.85, 0.4, 0.55 * power), k),
				_hue(Color(1.0, 0.7, 0.25, 0.0), k), _hue(Color(1.0, 0.7, 0.25, 0.0), k)]))
	_glow_at(beams, Vector2((left + right) * 0.5, edge), (right - left) * 0.55, _hue(Color(1.0, 0.8, 0.35, 0.5 * power), 1))
	beams.draw_rect(Rect2(left - px, edge - px, right - left + 2 * px, px), _hue(Color(1.0, 0.92, 0.6, 0.9 * power)))
	_glow_at(beams, figure_at + Vector2(32, 21) * px, 16.0 * px, _hue(Color(1.0, 0.75, 0.3, 0.22 * power), 1))
	var seam := case_at.y + float(AtlasIndex.SHOW["naht"][0]) * px
	for side in rim:
		_glow_at(beams, Vector2(case_at.x + (side + 0.5) * px, (edge + seam) * 0.5), (seam - edge) * 0.6,
			_hue(Color(1.0, 0.8, 0.35, 0.35 * power), 1))


## Koffer (beim Umdrehen gestaucht) und die Hände, die ihn halten.
func _draw_case() -> void:
	var full := CASE.x * px
	var width := maxf(1.0, roundf(full * _squash()))
	var dest := Rect2(Vector2(roundf(case_at.x + (full - width) * 0.5), case_at.y), Vector2(width, CASE.y * px))
	case_layer.draw_texture_rect_region(Art.CHEST_SHOW, dest, Art.show_rect(_case_frame()))
	var hands := Rect2(figure_at - Vector2(0.0, px if bump > 0.0 else 0.0), FIGURE * px)
	case_layer.draw_texture_rect_region(figure_sheet, hands, Art.show_rect("haende"))
	var lit := _lit()
	if lit > 0.0:
		case_layer.draw_texture_rect_region(figure_sheet, hands, Art.show_rect(FRAMES[tier][3]), Color(1, 1, 1, lit))


## Vorn und additiv: Blitze an den Schlössern, das glühende Innere, Schein und Strahlen hinter den
## Gegenständen, Funken.
func _draw_front() -> void:
	for k in 2:
		var since := time - float(T_LATCH[k])
		if since < 0.0 or time >= T_LID + LID_STEP:
			continue
		var at := case_at + Vector2(float(AtlasIndex.SHOW["schloesser"][k]), float(AtlasIndex.SHOW["kante"][0]) - 2.0) * px
		var pop := clampf(1.0 - since / 0.35, 0.0, 1.0)
		_star(front, at, (4.0 + 9.0 * pop) * px, _hue(Color(1.0, 0.95, 0.7, 0.4 + 0.6 * pop)))
		_glow_at(front, at, (7.0 + 5.0 * pop) * px, _hue(Color(1.0, 0.8, 0.35, 0.35 + 0.1 * sin(time * 18.0)), 1))
	var open := _open()
	if open > 0.0:
		# Die obere Kante des Deckels fängt Licht von hinten
		var edge := case_at.y + float(AtlasIndex.SHOW["kante"][CASE_FRAMES.find(_case_frame())]) * px
		var rim: Array = AtlasIndex.SHOW["koffer_rand"]
		front.draw_rect(Rect2(case_at.x + (float(rim[0]) + 1.0) * px, edge, (float(rim[1]) - float(rim[0]) - 1.0) * px, px),
			_hue(Color(1.0, 0.8, 0.4, 0.35 * open), 1))
	if time >= t_reveal:
		var since := time - t_reveal
		var center := _inner()
		_glow_at(front, center, (26.0 + 3.0 * sin(time * 8.0)) * px, _hue(Color(1.0, 0.9, 0.55, 0.75)))
		if since < 0.6:
			var share := since / 0.6
			front.draw_arc(center, share * size.x * 0.7, 0.0, TAU, 64, _hue(Color(1.0, 0.9, 0.6, (1.0 - share) * 0.8), 1),
				(1.0 - share) * 4.0 * px + 1.0)
	_draw_hair_glints()
	_draw_item_glows()
	_draw_sparks()


## Schein und kreisende Strahlen hinter den Gegenständen (vorn, additiv).
func _draw_item_glows() -> void:
	for k in rewards.size():
		var pose := _item_pose(k)
		if not pose[0]:
			continue
		var at: Vector2 = pose[1]
		var pop: float = pose[3]
		var landed := time - item_times[k] >= RISE
		var item_px := _item_px(k)
		var strength := (0.45 + 0.55 * pop) if landed else 0.35
		_glow_at(front, at, (15.0 + 6.0 * pop) * item_px, _hue(Color(1.0, 0.8, 0.35, 0.55 * strength), k))
		if not landed:
			continue
		var count := 12 if _special(k) else 8
		for r in count:
			var angle := time * 1.1 + TAU * r / count
			var reach := (20.0 if r % 2 == 0 else 14.0) * item_px * (1.0 + 0.5 * pop)
			front.draw_polygon(PackedVector2Array([at, at + Vector2.from_angle(angle - 0.12) * reach,
				at + Vector2.from_angle(angle + 0.12) * reach]),
				PackedColorArray([_hue(Color(1.0, 0.88, 0.5, 0.5 * strength), k + r), _hue(Color(1.0, 0.8, 0.3, 0.0), k + r),
					_hue(Color(1.0, 0.8, 0.3, 0.0), k + r)]))


## Funken (vorn, additiv; Münzen zeichnet _draw_items).
func _draw_sparks() -> void:
	if time > spark_until:
		return
	for i in SPARKS:
		var age := spark_age[i]
		var life := spark_life[i]
		if age >= life or spark_coin[i] == 1:
			continue
		var color := _hue(WHITE_GOLD.lerp(EMBER, age / life), i)
		color.a = (1.0 - age / life) * (0.65 + 0.35 * sin(age * 18.0 + i))
		var side := float(px) if i % 3 != 0 else maxf(1.0, px - 1.0)
		front.draw_rect(Rect2(Vector2(roundf(spark_x[i]), roundf(spark_y[i])), Vector2(side, side)), color)


## Die Gegenstände selbst, mit Federeffekt beim Ankommen; dahinter die Münzen aus dem Springbrunnen, die sich
## drehen (mal breit, mal schmal) und blitzen, wenn sie ganz zum Betrachter stehen.
func _draw_items() -> void:
	for i in SPARKS if time <= spark_until else 0:
		if spark_coin[i] == 0 or spark_age[i] >= spark_life[i]:
			continue
		var fade := clampf((1.0 - spark_age[i] / spark_life[i]) * 2.0, 0.0, 1.0)
		var turn := absf(sin(spark_age[i] * 9.0 + i))
		var coin := Vector2(maxf(1.0, roundf(2.0 * px * turn)), 2.0 * px)
		var at := Vector2(roundf(spark_x[i] - coin.x * 0.5), roundf(spark_y[i] - px))
		items.draw_rect(Rect2(at - Vector2.ONE, coin + Vector2(2.0, 2.0)), Color(COIN_RIM, 0.85 * fade))
		var shine := COIN.lerp(WHITE_GOLD, 0.8 if turn > 0.92 else 0.0)
		items.draw_rect(Rect2(at, coin), Color(shine, fade))
	for k in rewards.size():
		var pose := _item_pose(k)
		if pose[0]:
			_draw_reward(k, pose)


## Gegenstand k in seiner Lage ([sichtbar, Lage, Größe, Plopp], _item_pose) als Bildzeichen.
func _draw_reward(k: int, pose: Array) -> void:
	var side := 16.0 * float(_item_px(k)) * float(pose[2])
	var corner: Vector2 = pose[1] - Vector2(side, side) * 0.5
	items.draw_texture_rect(Art.icon(str(rewards[k]["icon"])), Rect2(corner.round(), Vector2(side, side).round()), false)
