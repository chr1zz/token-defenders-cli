class_name HeatRule
extends MapRule
## Kartenregel der Mining-Halle: Hitze (Kartenbaum, Ebene 2; docs/konzept-mining-halle.md). Die Mining-Rigs und
## Heizlüfter in den Reihen (Obstacles, Art „rigs“) und die Rigs, die Miner aufbauen (Mining), heizen ihre Umgebung.
## Jede Figur hat eine eigene Hitze von 0 bis FULL, als Balken unter dem Lebensbalken und als ruhiges Flimmern am
## Bildrand (die eigene Figur).
##
## Strenger als im ersten Entwurf (Entscheidung chrizz, 26.10.2026): Sie steigt, solange die Figur höchstens REACH vom
## Fuß eines Rigs entfernt ist und langsamer läuft als SLOW ihres vollen Tempos, schon beim langsamen Laufen, am
## stärksten im Stand (RISE je Sekunde). Sonst fällt sie, und zwar umso langsamer, je später es ist: Die Halle wird
## über den Tag wärmer (COOL_MORNING um 9 Uhr bis COOL_EVENING um 17 Uhr). Bei FULL ist die Figur überhitzt und
## verliert alle TICK Sekunden BURN × TICK ihres vollen Lebens (Rüstung zählt nicht), bis die Hitze unter RECOVER
## gefallen ist. Bei WARN_AT kommt einmal ein Warnton (wieder scharf unter WARN_RESET).
##
## Aufstiegs- und Kofferfenster halten sie an (dann rechnet Game.step nicht), online auch für Figuren, deren Spieler
## gerade wählt oder im Menü ist (dann läuft für sie der Autopilot). Wer am Boden liegt, kühlt sofort ab. Nichts blinkt
## schneller als 3 Hz (Lichtempfindlichkeit): Das Flimmern am Rand und das Thermometer über einer überhitzten Figur
## pulsieren mit PULSE.
##
## Bots: Rig-Nähe zählt als Gefahr, wenn die Hitze der nächsten Figur über BOT_HOT liegt (blocks für den Autopiloten,
## danger für das Spielermodell, wie die Latenzfelder auf dem Cloud-Campus). Online geht die Hitze je Figur mit dem
## Spielstand (encode/decode).

## Reichweite der Rigs (vom Rand ihrer Grundfläche bis zu den Füßen) und Tempo, unter dem es heizt (Anteil des vollen)
const REACH := 90.0
const SLOW := 0.7
## Anstieg je Sekunde im Stand neben einem Rig (bei SLOW null), Abkühlen je Sekunde um 9 und um 17 Uhr
const RISE := 30.0
const COOL_MORNING := 30.0
const COOL_EVENING := 14.0
## Voll, überhitzt bis unter RECOVER; Schaden je Sekunde als Anteil des vollen Lebens, in Takten
const FULL := 100.0
const RECOVER := 75.0
const BURN := 0.05
const TICK := 0.5
## Warnton
const WARN_AT := 70.0
const WARN_RESET := 50.0
## Bots: ab dieser Hitze meiden sie die Rigs, so viel Gefahr zählt das Spielermodell (mal Hitze / FULL)
const BOT_HOT := 50.0
const DANGER := 4.0
const BOT_MARGIN := 10.0
## Pulsieren von Rand und Thermometer (Hz, höchstens 3)
const PULSE := 0.8
## Balken unter dem Lebensbalken (Player._draw: 13 bis 17)
const BAR_TOP := 18.0
const BAR_WIDTH := 18.0
## Ab dieser Hitze flimmert der Rand
const EDGE_FROM := 35.0

const EDGE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
uniform float pulse = 0.8;
void fragment() {
	vec2 uv = SCREEN_UV;
	float edge = min(min(uv.x, 1.0 - uv.x) * 1.6, min(uv.y, 1.0 - uv.y));
	float wave = 0.5 + 0.5 * sin(uv.y * 26.0 + uv.x * 9.0 + TIME * 1.3);
	float glow = smoothstep(0.16, 0.0, edge) * (0.75 + 0.25 * wave);
	float beat = 0.82 + 0.18 * sin(TIME * 6.2831853 * pulse);
	COLOR = vec4(1.0, 0.42, 0.12, glow * strength * beat);
}
"""

## Je Figur: Hitze, überhitzt (1/0), Zeit bis zum nächsten Schadenstakt, Warnung schon gegeben
var heat := PackedFloat32Array()
var hot := PackedByteArray()
var burn_left := PackedFloat32Array()
var warned := PackedByteArray()
## Einmal je Runde der Hinweis, was gegen Überhitzen hilft
var told := false
## Höchste Hitze dieser Runde je Figur (Tests, Rundenstatistik später)
var peak := PackedFloat32Array()
## Zeichnet Balken und Thermometer über der Welt; Rand als eigene Ebene über der Notbeleuchtung
var overlay: Node2D
var edge: CanvasLayer
var _edge_material: ShaderMaterial


func setup(game_: Game) -> void:
	super(game_)
	_fit()
	if game.with_hud or game.replica:
		overlay = Node2D.new()
		overlay.z_as_relative = false
		overlay.z_index = 4
		game.add_child(overlay)
		overlay.draw.connect(_draw_over.bind(overlay))
		edge = CanvasLayer.new()
		edge.layer = 2
		var cover := ColorRect.new()
		cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader := Shader.new()
		shader.code = EDGE_SHADER
		_edge_material = ShaderMaterial.new()
		_edge_material.shader = shader
		_edge_material.set_shader_parameter("pulse", PULSE)
		cover.material = _edge_material
		edge.add_child(cover)
		game.add_child(edge)


func _fit() -> void:
	var count := game.players.size()
	if heat.size() != count:
		heat.resize(count)
		heat.fill(0.0)
		hot.resize(count)
		hot.fill(0)
		burn_left.resize(count)
		burn_left.fill(TICK)
		warned.resize(count)
		warned.fill(0)
		peak.resize(count)
		peak.fill(0.0)


## Abkühlen je Sekunde zur Uhrzeit: um 9 Uhr COOL_MORNING, bis 17 Uhr gleichmäßig auf COOL_EVENING, danach so.
func cooling() -> float:
	return lerpf(COOL_MORNING, COOL_EVENING, clampf(game.time / Game.RUN_LENGTH, 0.0, 1.0))


## Abstand der Füße (12 Pixel unter der Körpermitte p) zur nächsten Wärmequelle: Rigs und Heizlüfter der Reihen, dazu
## die aufgebauten Rigs der Miner. INF ohne.
func gap(p: Vector2) -> float:
	var feet := p + Vector2(0.0, Obstacles.FEET)
	return minf(game.obstacles.heat_gap(feet.x, feet.y), game.bosses.mine.rig_gap(feet.x, feet.y))


## Steht p in Reichweite einer Wärmequelle?
func near_rig(p: Vector2, margin: float = 0.0) -> bool:
	return gap(p) < REACH + margin


## Wie schnell die Figur gerade läuft, als Anteil ihres vollen Tempos (0 im Stand).
static func pace_of(figure: Player) -> float:
	var full := Player.BASE_SPEED * figure.move_mult
	return figure.velocity.length() / full if full > 0.0 else 0.0


func update(dt: float) -> void:
	_fit()
	if dt <= 0.0:
		return
	var cool := cooling()
	for k in game.players.size():
		var figure := game.players[k]
		if figure.downed:
			heat[k] = 0.0
			hot[k] = 0
			burn_left[k] = TICK
			continue
		# Online: Wer gerade wählt oder im Menü ist, für den läuft der Autopilot; seine Hitze ruht so lange
		if game.nonstop and game.steered(k):
			continue
		var value := heat[k]
		var ratio := pace_of(figure)
		if ratio < SLOW and near_rig(figure.position):
			value += RISE * (1.0 - ratio / SLOW) * dt
		else:
			value -= cool * dt
		value = clampf(value, 0.0, FULL)
		heat[k] = value
		peak[k] = maxf(peak[k], value)
		if value >= WARN_AT and warned[k] == 0:
			warned[k] = 1
			if k == 0:
				Sfx.play("overheat")
		elif value < WARN_RESET:
			warned[k] = 0
		if value >= FULL:
			if hot[k] == 0:
				hot[k] = 1
				burn_left[k] = 0.0
				if not told:
					told = true
					# Im Metaverse heizen die Render-Server statt der Rigs
					if game.glitch != null:
						game.announce(Lang.t("Überhitzt! Weg von den Render-Servern und laufen."))
					else:
						game.announce(Lang.t("Überhitzt! Weg von den Rigs und laufen."))
		elif value < RECOVER:
			hot[k] = 0
		if hot[k] == 1:
			burn_left[k] -= dt
			if burn_left[k] <= 0.0:
				burn_left[k] += TICK
				# Anteil des vollen Lebens, Rüstung zählt nicht (hurt_player zieht sie ab, also dazurechnen)
				game.hurt_player(BURN * TICK * figure.max_hp + figure.armor, figure, Game.Hurt.HEAT)
	if overlay != null:
		overlay.queue_redraw()
		_edge()


## Ist die Figur gerade überhitzt?
func overheated(figure: Player) -> bool:
	return figure.index < hot.size() and hot[figure.index] == 1


func heat_of(figure: Player) -> float:
	return heat[figure.index] if figure.index < heat.size() else 0.0


## Hitze der Figur, die p am nächsten ist (für die Bots: Sie fragen nach Stellen, nicht nach Figuren).
func _nearest_heat(p: Vector2) -> float:
	if heat.is_empty():
		return 0.0
	return heat_of(game.nearest_player(p))


func blocks(p: Vector2) -> bool:
	return _nearest_heat(p) > BOT_HOT and near_rig(p, BOT_MARGIN)


func danger(p: Vector2, _at: float) -> float:
	var value := _nearest_heat(p)
	if value <= BOT_HOT or not near_rig(p):
		return 0.0
	return DANGER * value / FULL


func replica_frame(_dt: float) -> void:
	if overlay != null:
		overlay.queue_redraw()
		_edge()


## Rand: ruhiges Flimmern nach der Hitze der eigenen Figur (am Gerät die erste, online die eigene).
func _edge() -> void:
	if _edge_material == null:
		return
	var own := game.players[game.me] if game.replica and game.me < game.players.size() else game.player
	var value := heat_of(own) if own != null and not own.downed else 0.0
	var strength := clampf((value - EDGE_FROM) / (FULL - EDGE_FROM), 0.0, 1.0) * 0.45
	if game.rules_live() == false:
		strength = 0.0
	_edge_material.set_shader_parameter("strength", strength)
	edge.visible = strength > 0.0


## Über der Welt: je Figur mit Hitze ein Balken unter dem Lebensbalken (gelb, orange, rot), überhitzt das Thermometer
## über dem Kopf, das mit PULSE pulsiert.
func _draw_over(canvas: Node2D) -> void:
	if not game.rules_live():
		return
	var t := game.time
	for figure in game.players:
		if figure.downed:
			continue
		var value := heat_of(figure)
		if value < 1.0:
			continue
		var at := figure.position + Vector2(-BAR_WIDTH * 0.5, BAR_TOP)
		canvas.draw_rect(Rect2(at - Vector2(1, 1), Vector2(BAR_WIDTH + 2.0, 4.0)), Color(0.05, 0.04, 0.08, 0.9))
		var share := value / FULL
		var color := Color("#f7d04a").lerp(Color("#ff9a2b"), clampf(share * 2.0, 0.0, 1.0))
		if share >= 0.7:
			color = Color("#ff9a2b").lerp(Color("#e0403c"), clampf((share - 0.7) / 0.3, 0.0, 1.0))
		canvas.draw_rect(Rect2(at, Vector2(BAR_WIDTH * share, 2.0)), color)
		if overheated(figure):
			var beat := 0.65 + 0.35 * sin(t * TAU * PULSE)
			var top := figure.position + Vector2(-8.0, -float(figure.sprite.texture.get_height()) * 0.5 - 22.0)
			canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(top, Vector2(16, 16)), Hazards.pic(Hazards.PIC_HEAT),
				Color(1, 1, 1, beat))


## Je Figur: Hitze (Byte), überhitzt (Byte).
func encode(_center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(heat.size())
	for k in heat.size():
		b.put_u8(clampi(roundi(heat[k] / FULL * 255.0), 0, 255))
		b.put_u8(hot[k])
	return b.data_array


func decode(data: PackedByteArray, _center: Vector2) -> void:
	if data.is_empty():
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	var count := b.get_u8()
	_fit()
	for k in count:
		var value := b.get_u8() / 255.0 * FULL
		var flag := b.get_u8()
		if k < heat.size():
			heat[k] = value
			hot[k] = flag


## Rack 42: Der Hitzerand geht aus (rules_live ist drinnen falsch), der Hitzestand bleibt für die Rückkehr (Codex volle Runde
## 16.12.2026: vorher blieb der Rand die ganze Verteidigung sichtbar, weil update drinnen nicht läuft).
func rack_switched() -> void:
	if overlay != null:
		overlay.queue_redraw()
		_edge()


func clear() -> void:
	heat.fill(0.0)
	hot.fill(0)
	burn_left.fill(TICK)
	warned.fill(0)
	if overlay != null:
		overlay.queue_redraw()
		_edge()
