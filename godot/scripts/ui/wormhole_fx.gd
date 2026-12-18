class_name WormholeFx
extends CanvasLayer
## Übergang nach Rack 42 und zurück, angelehnt an einen Wurmloch-Durchgang (Wunsch von chrizz, 16.12.2026: „so ein wenig wie
## stargate wurmloch transition“): ein Blitz, dann ein blau-weißer Tunnel aus Ringen, die auf den Betrachter zurasen, mit
## wirbelnden Lichtstreifen; er öffnet sich von der Mitte her, dahinter steht man schon am Ziel (Rack42._enter/_leave setzen die
## Figuren sofort um, der Tunnel verdeckt den Sprung). Nur ein heller Blitz am Anfang, kein Flackern; mit der Einstellung
## „glitches“ auf sanft oder aus nur ein kurzer blauer Schleier ohne Bewegung. Läuft nach der Uhr der Oberfläche weiter, auch
## wenn die Runde für einen Aufstieg anhält.

## Dauer (Sekunden), voll und sanft
const DURATION := 1.3
const DURATION_SOFT := 0.5
## Ringe im Tunnel, Lichtstreifen, Umdrehungen der Streifen über die ganze Dauer
const RINGS := 16
const STREAKS := 40
const SWIRL := 1.2
## Farben: tiefes Blau außen, Cyan, weißer Kern (wie das Leuchten der Tür, Rack42.GLOW)
const DEEP := Color(0.02, 0.06, 0.22)
const MID := Color(0.2, 0.6, 1.0)
const CORE := Color(0.85, 0.97, 1.0)

var t := -1.0
var duration := DURATION
var soft := false
var _canvas: Control


func _ready() -> void:
	layer = 9
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_tunnel)
	_canvas.visible = false
	add_child(_canvas)
	process_mode = Node.PROCESS_MODE_ALWAYS


## Startet den Durchgang (einmal je Sprung).
func play() -> void:
	# Gespeicherte Wahl, sonst „weniger Bewegung“ des Browsers (GlitchRule.level_setting, Codex-Review PR #79)
	soft = GlitchRule.level_setting() != GlitchRule.FULL
	duration = DURATION_SOFT if soft else DURATION
	t = 0.0
	if _canvas != null:
		_canvas.visible = true
		_canvas.queue_redraw()


func running() -> bool:
	return t >= 0.0


func _process(delta: float) -> void:
	if t < 0.0:
		return
	t += delta / duration
	if t >= 1.0:
		t = -1.0
		_canvas.visible = false
		return
	_canvas.queue_redraw()


func _draw_tunnel() -> void:
	if t < 0.0:
		return
	var size := _canvas.size
	var mid := size * 0.5
	var reach := size.length() * 0.6
	if soft:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(DEEP, 0.9 * (1.0 - t)))
		return
	# Hintergrund: tiefes Blau, das sich von innen her öffnet (Ende: nur noch ein Rand)
	var cover := 1.0 - smoothstep(0.35, 1.0, t)
	var hole := reach * smoothstep(0.3, 1.0, t)
	_ring(mid, hole, reach + 4.0, Color(DEEP, 0.95 * cover))
	# Ringe rasen nach außen und werden dabei breiter und heller
	for i in RINGS:
		var phase := fposmod(float(i) / RINGS + t * 1.8, 1.0)
		var r := pow(phase, 2.0) * reach
		if r < hole:
			continue
		var tint := MID.lerp(CORE, phase * 0.6)
		var alpha := sin(phase * PI) * 0.55 * cover
		_canvas.draw_arc(mid, r, 0.0, TAU, 64, Color(tint, alpha), 2.0 + phase * 14.0)
	# Wirbelnde Lichtstreifen
	var spin := t * SWIRL * TAU
	var streaks := PackedVector2Array()
	for k in STREAKS:
		var a := float(k) / STREAKS * TAU + spin + sin(float(k) * 1.7) * 0.3
		var inner := maxf(hole, reach * (0.12 + 0.1 * fposmod(float(k) * 0.37 + t * 2.0, 1.0)))
		var outer := inner + reach * (0.15 + 0.1 * fposmod(float(k) * 0.61, 1.0))
		var dir := Vector2.from_angle(a)
		streaks.append(mid + dir * inner)
		streaks.append(mid + dir * outer)
	# alle in einem Aufruf (Codex-Review PR #79)
	_canvas.draw_multiline(streaks, Color(CORE, 0.35 * cover), 2.0)
	# Weißer Kern, der zusammenfällt, und der eine Blitz am Anfang
	var core_r := reach * 0.18 * (1.0 - t)
	if core_r > 1.0 and hole < core_r:
		_canvas.draw_circle(mid, core_r, Color(CORE, 0.6 * cover))
	var flash := clampf(1.0 - t * 6.0, 0.0, 1.0)
	if flash > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(CORE, 0.9 * flash))


## Ein Ring zwischen den Radien from und to als dicker Bogen (draw_arc zeichnet die Breite um den Radius herum).
func _ring(mid: Vector2, from: float, to: float, color: Color) -> void:
	if to <= from or color.a <= 0.0:
		return
	_canvas.draw_arc(mid, (from + to) * 0.5, 0.0, TAU, 96, color, to - from)
