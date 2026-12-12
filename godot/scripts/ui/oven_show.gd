class_name OvenShow
extends ChestShow
## Backofen-Show: Beim ersten Sieg über den CEO in Leather Jacket lässt er statt des Koffers einen Backofen fallen
## (Game.oven_due, Pickups.OVEN), und statt der Koffer-Show läuft diese (Hud.show_chest mit oven). Eine Parodie auf eine
## berühmte Keynote aus der Küche, ohne Namen, Logo oder Markenfarben: Der CEO steht in Ofenhandschuhen neben einem
## Einbau-Backofen, die Uhr macht „Ding“, er öffnet die Tür (Dampf, warmes Licht), greift hinein, zieht Die Grafikkarte
## heraus und zeigt sie vor der Brust; dann Blitz, und die glühende Karte steigt über allen auf: „Frisch aus dem Ofen!“,
## darunter, dass sie ab jetzt in der Beschaffung liegt. Danach steigt aus dem Ofen, was sonst im Koffer war (derselbe
## Inhalt, rewards ohne die Karte), dann das ChestPanel wie bei der Koffer-Show. Zeitplan, Überspringen, Schutzzeit,
## Namen, Funken und Token-Cache erbt sie von ChestShow; Bilder aus ofen_show.png (AtlasIndex.OVEN), Töne ding und
## ofentuer, dazu choir und reveal.

## Zeitplan in Sekunden ab dem Aufheben: Ding, Tür auf (in zwei Stufen), Hineingreifen, Herausziehen, Vorzeigen, die
## Karte steigt auf (Aufdecken). Der Chor endet beim Aufdecken wie in der Koffer-Show.
const T_DING := 0.75
const T_OPEN := 1.2
const DOOR_STEP := 0.12
const T_REACH := 1.9
const T_PULL := 2.6
const T_HOLD := 3.2
const T_SHOW := 3.8
## Nach der Karte steigen die anderen Sachen aus dem Ofen auf
const AFTER_CARD := 0.9
## Figur (mit Platz für den langen Arm) und Ofen in Bildpunkten
const FIG := Vector2(80, 76)
const OVEN_SIZE := Vector2(56, 68)
const CARD := Vector2(28, 13)
## Die Karte steht in rewards an erster Stelle (ihr Platz ist oben in der Mitte, die anderen links und rechts im Bogen)
const CARD_SLOT := 0
## Bogen der anderen Sachen: Winkel von der Senkrechten, links und rechts neben der Karte
const SIDE_FROM := 40.0
const SIDE_TO := 90.0
const STEAM := 40
const STEAM_COLOR := Color(0.92, 0.9, 0.88)
const OVEN_LIGHT := Color(1.0, 0.55, 0.2)

var oven_at := Vector2.ZERO
## Was das Panel danach zeigt: der Inhalt des Koffers, ohne die Karte
var contents: Array[Dictionary] = []
var steam_x := PackedFloat32Array()
var steam_y := PackedFloat32Array()
var steam_vx := PackedFloat32Array()
var steam_vy := PackedFloat32Array()
var steam_age := PackedFloat32Array()
var steam_life := PackedFloat32Array()
var steam_next := 0
var steam_emit := 0.0


func _ready() -> void:
	super._ready()
	for array_name in ["steam_x", "steam_y", "steam_vx", "steam_vy", "steam_age", "steam_life"]:
		var floats := PackedFloat32Array()
		floats.resize(STEAM)
		set(array_name, floats)


## Die Karte vorn dazu, der Rest wie beim Koffer.
func play(rewards_: Array[Dictionary], who_: Player = null, cache_: int = 0) -> void:
	contents = rewards_
	var shown: Array[Dictionary] = [card_reward()]
	shown.append_array(rewards_)
	steam_age.fill(1.0)
	steam_life.fill(0.0)
	steam_emit = 0.0
	super.play(shown, who_, cache_)


## Die Grafikkarte als Gegenstand der Show (nicht im Panel: Sie liegt in der Beschaffung, nicht in der Ausrüstung).
static func card_reward() -> Dictionary:
	return {"type": "secret", "id": Items.SECRET[0], "icon": Items.SECRET[0], "name": Lang.t(Items.WEAPONS[Items.SECRET[0]]["name"]),
		"text": "", "badge": Lang.t("Ab jetzt in der Beschaffung!")}


func _panel_rewards() -> Array[Dictionary]:
	return contents


func _schedule() -> void:
	item_times.clear()
	var count := rewards.size() - 1
	var gap := clampf(1.2 / maxf(1.0, count), 0.3, 0.55)
	var at := T_SHOW + AFTER_CARD
	var last_land := T_SHOW + RISE
	item_times.append(T_SHOW)
	for k in range(1, rewards.size()):
		item_times.append(at)
		last_land = at + RISE
		at += gap + (0.25 if _special(k) else 0.0)
	var count_at := last_land
	end_time = maxf(last_land + HOLD, (count_at + CACHE_TIME + 0.45) if cache > 0 else 0.0)
	events = [
		[0.2, func() -> void: Sfx.duck(-10.0)],
		[T_DING, _ding],
		[T_OPEN, _open_door],
		[T_SHOW - CHOIR, func() -> void: Sfx.play("choir")],
		[T_REACH, func() -> void: Sfx.play("whip", 1.3)],
		[T_PULL, _pull],
		[T_HOLD, func() -> void: Sfx.play("pickup", 0.8)],
		[T_SHOW, _reveal],
		[T_SHOW + 0.7, func() -> void: Sfx.duck(0.0)],
		[end_time, _finish],
	]
	for k in rewards.size():
		events.append([item_times[k] + RISE, _land.bind(k)])
	if cache > 0:
		events.append([count_at, func() -> void: cache_from = time])


## Unter der Karte steht, dass sie ab jetzt in der Beschaffung liegt, auch wenn die anderen Sachen ohne Zeile bleiben.
func _make_labels() -> void:
	super._make_labels()
	badges[CARD_SLOT].text = str(rewards[CARD_SLOT]["badge"])
	badges[CARD_SLOT].add_theme_color_override("font_color", UiTheme.GOLD)
	badges[CARD_SLOT].reset_size()


# ---------------------------------------------------------------------------
# Ereignisse

func _ding() -> void:
	Sfx.play("ding")
	bump = 0.07


func _open_door() -> void:
	Sfx.play("ofentuer")
	shake = maxf(shake, 0.3)
	flash = maxf(flash, 0.15)
	# Ein Schwall Dampf aus der Tür
	var room := _cavity()
	for n in 16:
		_puff(Vector2(rng.randf_range(room.position.x, room.end.x), room.position.y + rng.randf_range(0.0, 4.0) * px),
			Vector2(rng.randf_range(-20.0, 20.0), rng.randf_range(-90.0, -40.0)) * px / 3.0, rng.randf_range(0.9, 1.6))


func _pull() -> void:
	Sfx.play("latch", 0.7)
	shake = maxf(shake, 0.2)


func _reveal() -> void:
	Sfx.play("reveal")
	flash = 0.75
	shake = 1.0
	title.text = Lang.t("Frisch aus dem Ofen!")
	title_time = time
	var center := _item_start(CARD_SLOT)
	var unit := px / 3.0
	for k in 72:
		var angle := rng.randf_range(-PI, PI)
		_spark(center, Vector2.from_angle(angle) * rng.randf_range(110.0, 320.0) * unit, rng.randf_range(0.8, 1.5), 200.0 * unit)


## Die Karte landet mit Fanfare, die anderen wie beim Koffer.
func _land(k: int) -> void:
	if k != CARD_SLOT:
		super._land(k)
		return
	Sfx.play("levelup")
	Sfx.play("klimper")
	shake = maxf(shake, 0.7)
	flash = maxf(flash, 0.45)
	var unit := px / 3.0
	for n in 26:
		_spark(targets[k], Vector2.from_angle(TAU * n / 26.0) * rng.randf_range(80.0, 190.0) * unit, rng.randf_range(0.4, 0.8), 140.0 * unit)


# ---------------------------------------------------------------------------
# Zustand je Zeitpunkt

func _special(k: int) -> bool:
	return k == CARD_SLOT or super._special(k)


## Die Karte etwas kleiner als eine Entwicklung (sie ist fast doppelt so breit wie ein Bildzeichen).
func _item_px(k: int) -> int:
	if k == CARD_SLOT:
		return px + 1 - (1 if size.y < 350.0 else 0)
	return super._item_px(k)


func _inner() -> Vector2:
	return oven_at + _at("ofen_innen") * px


## Die Karte steigt aus seinen Handschuhen auf, alles andere aus dem Ofen.
func _item_start(k: int) -> Vector2:
	if k == CARD_SLOT:
		return figure_at + _at("karte_zeigen") * px
	return _inner()


func _at(part: String) -> Vector2:
	var at: Array = AtlasIndex.OVEN[part]
	return Vector2(at[0], at[1])


## Der offene Innenraum im Bild.
func _cavity() -> Rect2:
	var room: Array = AtlasIndex.OVEN["ofen_raum"]
	return Rect2(oven_at + Vector2(room[0], room[1]) * px, Vector2(room[2] - room[0] + 1, room[3] - room[1] + 1) * px)


func pose() -> String:
	if time < T_REACH:
		return "warten"
	if time < T_PULL:
		return "greifen"
	if time < T_HOLD:
		return "ziehen"
	if time < T_SHOW:
		return "zeigen"
	return "tada"


func door() -> String:
	if time < T_OPEN:
		return "ofen_zu"
	if time < T_OPEN + DOOR_STEP:
		return "ofen_halb"
	return "ofen_auf"


## Wie offen die Tür ist: 0 zu, 1 ganz auf.
func _door_open() -> float:
	return clampf((time - T_OPEN) / DOOR_STEP, 0.0, 1.0)


## Wie heiß die Karte glüht: im Ofen voll, in seinen Händen und beim Aufsteigen kühlt sie ab.
func _heat() -> float:
	if time < T_PULL:
		return 1.0
	return clampf(1.0 - (time - T_PULL) / (T_SHOW + RISE + 0.8 - T_PULL), 0.0, 1.0) * (0.85 + 0.15 * sin(time * 11.0))


## Wo die Karte vor dem Aufsteigen ist (Mitte) und ob man sie sieht: im Ofen ab ganz offener Tür, dann in seinen Händen.
func _card_held() -> Array:
	if time < T_OPEN + DOOR_STEP or time >= T_SHOW:
		return [false, Vector2.ZERO]
	if time < T_PULL:
		return [true, oven_at + _at("ofen_rost") * px]
	return [true, figure_at + _at("karte_ziehen" if time < T_HOLD else "karte_zeigen") * px]


func _layout() -> void:
	px = clampi(int((size.y + 40.0) / 120.0), 2, 6)
	if not folded:
		stage_mid = size.x * 0.5
		stage_wide = size.x
	var rise := 1.0 - _ease_out(clampf(time / T_IN, 0.0, 1.0))
	var rest := size.y - (FIG.y - CROP) * px
	var lage := _at("ofen_lage")
	var group := lage.x + OVEN_SIZE.x
	figure_at = Vector2(roundf(stage_mid - group * px * 0.5), roundf(rest + rise * size.y * 0.8))
	oven_at = figure_at + lage * px - Vector2(0.0, px if bump > 0.0 else 0.0)
	case_at = oven_at
	# Die Karte oben in der Mitte, unter dem Titel; die anderen Sachen im Bogen links und rechts daneben
	targets.resize(rewards.size())
	var card_px := _item_px(CARD_SLOT)
	var top := maxf(44.0 + 7.0 * card_px, rest - 24.0 * px)
	targets[CARD_SLOT] = Vector2(roundf(stage_mid), roundf(top))
	var middle := rest + 30.0 * px
	var radius := Vector2(clampf(stage_wide * 0.5 - 16.0 * px - 30.0, 120.0, 90.0 * px), middle - top)
	var others := rewards.size() - 1
	var left := (others + 1) / 2
	for n in others:
		var on_left := n < left
		var count := left if on_left else others - left
		var index := n if on_left else n - left
		var share := 0.5 if count == 1 else float(index) / float(count - 1)
		# Links von außen nach innen, rechts von innen nach außen: in der Reihenfolge des Panels von links nach rechts
		var degrees := lerpf(SIDE_TO, SIDE_FROM, share) if on_left else lerpf(SIDE_FROM, SIDE_TO, share)
		var angle := deg_to_rad(degrees) * (-1.0 if on_left else 1.0)
		targets[n + 1] = Vector2(roundf(stage_mid + radius.x * sin(angle)), roundf(middle - radius.y * cos(angle)))
	var wobble := shake * px
	stage.position = Vector2(roundf(sin(time * 73.0) * wobble), roundf(cos(time * 61.0) * wobble))
	stage.scale = Vector2.ONE
	if time >= T_OPEN and time < T_SHOW:
		# In der Spannung leicht heranzoomen, auf Ofen und Hände; der Blitz beim Aufdecken verdeckt den Sprung zurück
		stage.pivot_offset = figure_at + Vector2(60.0, 40.0) * px
		stage.scale = Vector2.ONE * (1.0 + 0.05 * _ease_out(clampf((time - T_OPEN) / (T_SHOW - T_OPEN), 0.0, 1.0)))


# ---------------------------------------------------------------------------
# Dampf und Funken

func _puff(at: Vector2, velocity: Vector2, life: float) -> void:
	var i := steam_next
	steam_next = (steam_next + 1) % STEAM
	steam_x[i] = at.x
	steam_y[i] = at.y
	steam_vx[i] = velocity.x
	steam_vy[i] = velocity.y
	steam_age[i] = 0.0
	steam_life[i] = life
	spark_until = maxf(spark_until, time + life)


## Aus dem offenen Ofen steigen Dampf und Glut, aus der heißen Karte in seinen Händen auch etwas Dampf.
func _emit_sparks(delta: float) -> void:
	var open := _door_open()
	if open > 0.0 and time < T_SHOW + 1.0:
		var room := _cavity()
		var unit := px / 3.0
		steam_emit += delta * (9.0 if time < T_SHOW else 4.0)
		emit += delta * 14.0
		while steam_emit >= 1.0:
			steam_emit -= 1.0
			var from := Vector2(rng.randf_range(room.position.x, room.end.x), room.position.y + px)
			var held: Array = _card_held()
			if held[0] and time >= T_PULL and rng.randf() < 0.6:
				from = held[1] + Vector2(rng.randf_range(-10.0, 10.0), -4.0) * px
			_puff(from, Vector2(rng.randf_range(-12.0, 12.0), rng.randf_range(-60.0, -30.0)) * unit, rng.randf_range(1.0, 1.8))
		while emit >= 1.0:
			emit -= 1.0
			var at := Vector2(rng.randf_range(room.position.x, room.end.x), rng.randf_range(room.position.y, room.end.y))
			_spark(at, Vector2(rng.randf_range(-15.0, 15.0), rng.randf_range(-90.0, -40.0)) * unit, rng.randf_range(0.4, 0.9), -20.0 * unit)
	if time > spark_until + delta:
		return
	var drag := 1.0 - minf(1.2 * delta, 1.0)
	for i in STEAM:
		if steam_age[i] >= steam_life[i]:
			continue
		steam_age[i] += delta
		steam_vx[i] *= drag
		steam_x[i] += steam_vx[i] * delta
		steam_y[i] += steam_vy[i] * delta


# ---------------------------------------------------------------------------
# Zeichnen

## Abdunkeln und Vignette wie beim Koffer, mit dem Zeitplan des Ofens.
func _draw_back() -> void:
	var dim := _ease_out(clampf(time / T_IN, 0.0, 1.0))
	back.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.05, 0.85 * dim))
	var tight := clampf((time - T_OPEN) / 1.5, 0.0, 1.0)
	if time >= T_SHOW:
		tight = maxf(0.2, 1.0 - (time - T_SHOW) * 2.5)
	var grow := size * (0.3 - 0.24 * tight)
	back.draw_texture_rect(_vignette_texture(), Rect2(-grow, size + grow * 2.0), false, Color(1, 1, 1, dim))


## Hinter allem: warmer Schein um den offenen Ofen; nach dem Aufdecken kreisende Strahlen hinter der Karte.
func _draw_rays() -> void:
	var open := _door_open()
	if open > 0.0:
		var room := _cavity()
		_glow_at(rays, room.get_center(), 50.0 * px, Color(OVEN_LIGHT, 0.3 * open * (0.9 + 0.1 * sin(time * 7.0))))
	if time < T_SHOW:
		return
	var center: Vector2 = _item_pose(CARD_SLOT)[1]
	var strength := clampf((time - T_SHOW) / 0.12, 0.0, 1.0) * (0.8 + 0.2 * sin(time * 5.0))
	var reach := size.length()
	for k in 18:
		var angle := time * 0.5 + TAU * k / 18.0
		var half := 0.065 if k % 2 == 0 else 0.035
		rays.draw_polygon(PackedVector2Array([center, center + Vector2.from_angle(angle - half) * reach,
			center + Vector2.from_angle(angle + half) * reach]),
			PackedColorArray([Color(1.0, 0.8, 0.45, 0.38 * strength), Color(1.0, 0.6, 0.3, 0.0), Color(1.0, 0.6, 0.3, 0.0)]))
	_glow_at(rays, center, (60.0 + 8.0 * sin(time * 6.0)) * px, Color(1.0, 0.75, 0.4, 0.5 * strength))


## Ofen, die Karte auf dem Rost (hinter seinem Arm), dann der CEO.
func _draw_body() -> void:
	var texture := Art.OVEN_SHOW
	body.draw_texture_rect_region(texture, Rect2(oven_at, OVEN_SIZE * px), Art.oven_rect(door()))
	var held: Array = _card_held()
	if held[0] and time < T_PULL:
		_draw_card(body, held[1], px, _heat())
	body.draw_texture_rect_region(texture, Rect2(figure_at, FIG * px), Art.oven_rect("ceo_" + pose()))


## Licht: Glühen im Innenraum, warmer Schein auf seiner Seite zum Ofen, Ding an der Uhr, Dampf.
func _draw_beams() -> void:
	var open := _door_open()
	if open > 0.0:
		var room := _cavity()
		var power := open * (0.85 + 0.15 * sin(time * 13.0) * sin(time * 4.1))
		_glow_at(beams, room.get_center(), room.size.x * 0.6, Color(1.0, 0.6, 0.25, 0.45 * power))
		_glow_at(beams, figure_at + Vector2(38.0, 20.0) * px, 18.0 * px, Color(1.0, 0.6, 0.3, 0.25 * power))
	var since := time - T_DING
	if since >= 0.0 and time < T_OPEN + 0.3:
		# Die Uhr blinkt zum Ding
		var display := oven_at + _at("ofen_anzeige") * px
		var blink := 1.0 if int(since * 6.0) % 2 == 0 else 0.35
		_glow_at(beams, display, (8.0 + 6.0 * exp(-4.0 * since)) * px, Color(1.0, 0.65, 0.25, 0.7 * blink))
	if time > spark_until:
		return
	for i in STEAM:
		var age := steam_age[i]
		var life := steam_life[i]
		if age >= life:
			continue
		var share := age / life
		var radius := (4.0 + 10.0 * share) * px
		_glow_at(beams, Vector2(steam_x[i], steam_y[i]), radius, Color(STEAM_COLOR, 0.32 * (1.0 - share) * minf(1.0, share * 8.0)))


## Die Karte in seinen Händen, darüber die Handschuhe.
func _draw_case() -> void:
	var held: Array = _card_held()
	if held[0] and time >= T_PULL:
		_draw_card(case_layer, held[1], px, _heat())
	case_layer.draw_texture_rect_region(Art.OVEN_SHOW, Rect2(figure_at, FIG * px), Art.oven_rect("handschuhe_" + pose()))


## Vorn, additiv: Glut um die Karte vor dem Aufdecken, Ring beim Aufdecken, Schein hinter den Gegenständen, Funken.
func _draw_front() -> void:
	var held: Array = _card_held()
	if held[0]:
		_glow_at(front, held[1], 20.0 * px, Color(1.0, 0.6, 0.25, 0.35 * _heat()))
	if time >= T_SHOW:
		var since := time - T_SHOW
		if since < 0.6:
			var share := since / 0.6
			front.draw_arc(_item_start(CARD_SLOT), share * size.x * 0.7, 0.0, TAU, 64, Color(1.0, 0.85, 0.6, (1.0 - share) * 0.8),
				(1.0 - share) * 4.0 * px + 1.0)
	_draw_item_glows()
	_draw_sparks()


## Die Karte steigt groß auf; die anderen Sachen als Bildzeichen.
func _draw_reward(k: int, pose_: Array) -> void:
	if k != CARD_SLOT:
		super._draw_reward(k, pose_)
		return
	var since := time - item_times[k]
	var scale := lerpf(float(px), float(_item_px(k)), _ease_out(clampf(since / RISE, 0.0, 1.0)))
	if since >= RISE:
		scale = float(_item_px(k)) * float(pose_[2])
	_draw_card(items, pose_[1], scale, _heat())


## Die Karte mit der Mitte at in Bildpunkten zu scale, darüber das Glühen (heat 0 bis 1).
func _draw_card(layer: Control, at: Vector2, scale: float, heat: float) -> void:
	var side := CARD * scale
	var rect := Rect2((at - side * 0.5).round(), side.round())
	layer.draw_texture_rect_region(Art.OVEN_SHOW, rect, Art.oven_rect("karte"))
	if heat > 0.0:
		layer.draw_texture_rect_region(Art.OVEN_SHOW, rect, Art.oven_rect("karte_glut"), Color(1, 1, 1, heat))
