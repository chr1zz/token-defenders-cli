class_name TurboScene
extends Control
## Turbo-Szene (seit 0.33 in „Turbo frei!“, TurboFreePanel; auch in der Warnung vor dem Turbo, TurboPanel,
## Wunsch von chrizz 03.12.2026): ein beiges PC-Gehäuse aus den Neunzigern, eine Hand drückt seinen TURBO-Knopf (so, wie
## der Knopf im Hud aussieht, TurboPanel.dress), der blinkt rot, die Taktanzeige springt von 44 auf 66 (1,5-mal), und das
## Gehäuse spielt verrückt. Gehäuse, Hand, Rauch und Funken, alles aus Rechtecken (ein Pixel der Szene ist ein Pixel der
## Oberfläche, wie bei den Figuren). elapsed zählt ab restart; gezeichnet wird das Bild von FPS je Sekunde, in dem elapsed
## liegt, also zu jeder Zeit dasselbe (Bildschirmfotos, Tests), und nur, wenn ein neues dran ist. Weiter geht es nur über
## advance: Die Tafel ruft es, solange sie zu sehen ist. Ablauf: Die Hand kommt (HAND_IN), drückt (PRESS), der Turbo geht
## an (ON: Knopf wie im Hud an, Leuchte blinkt rot, Anzeige zählt auf 66), die Hand geht, das Gehäuse spielt verrückt
## (bis CALM: wackelt, hüpft, raucht, funkt, flackert) und brummt danach weiter (wackelt leicht, hüpft und raucht ab und
## zu), solange das Fenster offen ist. Töne nur einmal: Klick, Turbo (wie in der Runde, Game.start_turbo), Puff beim
## ersten Sprung, Funken beim zweiten; still (quiet) keine, in der Warnung soll nichts klingen, als liefe er schon.

const SIZE := Vector2(152, 136)
const FPS := 20.0
const HAND_IN := 0.5
const PRESS := 1.3
const ON := 1.45
const HAND_OUT := 2.1
const CALM := 4.4
## Sprünge, solange es verrückt spielt: [Beginn, Dauer, Höhe]; danach CALM_HOP alle CALM_EVERY Sekunden
const HOPS := [[1.9, 0.35, 9.0], [2.6, 0.3, 6.0], [3.25, 0.35, 10.0], [3.9, 0.3, 5.0]]
const CALM_HOP := [0.3, 3.0]
const CALM_EVERY := 3.2
## [Zeit, Ton, Tonhöhe, Lautstärke]
const SOUNDS := [[PRESS, "latch", 1.0, 0.0], [ON, "levelup", 1.5, 0.0], [1.9, "puff", 1.0, -3.0],
	[2.6, "zap", 1.4, -8.0]]
const SMOKE_LIFE := 1.2
const WILD_SMOKE := 0.18
const CALM_SMOKE := 1.3
const SPARK_LIFE := 0.5
const DUST_LIFE := 0.3
## Gehäuse: Größe und Lage (links oben), der Boden darunter
const CASE := Rect2(26, 26, 72, 100)
const FLOOR := 129.0
const BUTTON_HEIGHT := 18.0
const OUTLINE := Color("#3a2f24")
const BEIGE := Color("#d9cdae")
const LIGHT := Color("#f3ead3")
const SHADE := Color("#b0a17f")
const DEEP := Color("#8c7e60")
const BAY := Color("#cdbf9e")
const SLOT := Color("#2a2520")
const WALL := Color("#1a1f33")
const GROUND := Color("#252b45")
const GROUND_EDGE := Color("#333c60")
const DIGIT_ON := Color("#ff5a40")
const DIGIT_OFF := Color("#43160f")
const DISPLAY := Color("#1c0b09")
const POWER_ON := Color("#6fe08a")
const POWER_DIM := Color("#2f6b3e")
const DISK_ON := Color("#ffb53a")
const DISK_OFF := Color("#4d3612")
const TURBO_RED := Color("#ff4a3a")
const TURBO_RED_SHINE := Color("#ffd2c8")
const TURBO_RED_OFF := Color("#4a1a14")
const SKIN := Color("#f2c497")
const SKIN_SHADE := Color("#d39a6c")
const HAND_EDGE := Color("#5b3a26")
const CUFF := Color("#e8ecf4")
const SLEEVE := Color("#3f6fb6")
const SLEEVE_LIGHT := Color("#5c8bd2")
const SLEEVE_DARK := Color("#2b4f86")
const CUFFLINK := Color("#ffd35a")
const SMOKE := Color("#aab1bd")
const SMOKE_LIGHT := Color("#dfe3ea")
const SPARKS := [Color("#fff4a8"), Color("#ffb53a"), Color("#ffffff")]
## Sieben Segmente je Ziffer: oben, oben links, oben rechts, Mitte, unten links, unten rechts, unten
const SEGMENTS := {"0": [1, 1, 1, 0, 1, 1, 1], "1": [0, 0, 1, 0, 0, 1, 0], "2": [1, 0, 1, 1, 1, 0, 1],
	"3": [1, 0, 1, 1, 0, 1, 1], "4": [0, 1, 1, 1, 0, 1, 0], "5": [1, 1, 0, 1, 0, 1, 1], "6": [1, 1, 0, 1, 1, 1, 1],
	"7": [1, 0, 1, 0, 0, 1, 0], "8": [1, 1, 1, 1, 1, 1, 1], "9": [1, 1, 1, 1, 0, 1, 1], "-": [0, 0, 0, 1, 0, 0, 0]}

var elapsed := 0.0
var frame := -1
var played := 0
## Ohne Töne (Warnung vor dem Turbo): Er läuft ja noch nicht
var quiet := false
## Rahmen der Bühne und der Knopf, wenn er an ist (einmal gebaut)
var frame_style := UiTheme.box(Color(0, 0, 0, 0), UiTheme.EDGE, 2, 0)
var on_style := UiTheme.box(TurboPanel.ON_FILL, UiTheme.GOLD, 2, 6)
var red_style := UiTheme.box(TurboPanel.ON_FILL, TURBO_RED, 2, 6)

func _init() -> void:
	custom_minimum_size = SIZE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func restart() -> void:
	elapsed = 0.0
	frame = -1
	played = 0
	advance(0.0)

## Weiter um delta Sekunden: Töne, deren Zeit gekommen ist, und ein neues Bild, wenn eins dran ist.
func advance(delta: float) -> void:
	elapsed += delta
	while played < SOUNDS.size() and elapsed >= float(SOUNDS[played][0]):
		if not quiet:
			Sfx.play(SOUNDS[played][1], SOUNDS[played][2], SOUNDS[played][3])
		played += 1
	var now := int(elapsed * FPS)
	if now != frame:
		frame = now
		queue_redraw()

## Zufall, der für dasselbe Bild immer gleich ausfällt (0 bis 1)
static func noise(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0)

func _draw() -> void:
	var t := maxf(0.0, float(frame) / FPS)
	var hop := _hop(t)
	var at := CASE.position + Vector2(_shake(t), -hop)
	# Bühne: Wand, Boden, Rahmen
	draw_rect(Rect2(Vector2.ZERO, SIZE), WALL)
	draw_rect(Rect2(0, FLOOR - 4.0, SIZE.x, SIZE.y - FLOOR + 4.0), GROUND)
	draw_rect(Rect2(0, FLOOR - 4.0, SIZE.x, 1), GROUND_EDGE)
	var inset := floorf(hop * 0.6)
	draw_rect(Rect2(CASE.position.x + 2.0 + inset, FLOOR - 1.0, CASE.size.x - 4.0 - inset * 2.0, 3),
		Color(0, 0, 0, 0.4 - hop * 0.02))
	_dust(t)
	_case(at, t)
	_wobble(t, at)
	_smoke(t)
	_sparks(t)
	_hand(t)
	# Goldblitz, wenn der Turbo angeht (wie in der Runde, Game._tell_turbo)
	if t >= ON and t < ON + 0.1:
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(1.0, 0.85, 0.35, 0.3))
	draw_style_box(frame_style, Rect2(Vector2.ZERO, SIZE))

# --- Ablauf

func _wild(t: float) -> bool:
	return t >= ON and t < CALM

## Wackeln nach links und rechts: verrückt bis zu 2 Pixel, danach ein leichtes Brummen
func _shake(t: float) -> float:
	if t < ON:
		return 0.0
	if t < CALM:
		var steps := [0, 2, -1, 1, -2, 1, -1, 2, 0, -2]
		return float(steps[frame % steps.size()])
	return float([0, 1, 0, -1][frame % 4]) if frame % 8 < 4 else 0.0

func _hop(t: float) -> float:
	for spec: Array in HOPS:
		var u := (t - float(spec[0])) / float(spec[1])
		if u >= 0.0 and u < 1.0:
			return roundf(sin(u * PI) * float(spec[2]))
	if t >= CALM + 1.0:
		var u := fposmod(t - CALM - 1.0, CALM_EVERY) / float(CALM_HOP[0])
		if u < 1.0:
			return roundf(sin(u * PI) * float(CALM_HOP[1]))
	return 0.0

# --- Gehäuse

func _case(at: Vector2, t: float) -> void:
	var x := at.x
	var y := at.y
	var w := CASE.size.x
	var h := CASE.size.y
	# Füße, Körper mit hellem Rand oben und links, dunklem unten und rechts
	draw_rect(Rect2(x + 4, y + h, 10, 3), OUTLINE)
	draw_rect(Rect2(x + w - 14, y + h, 10, 3), OUTLINE)
	draw_rect(Rect2(x, y, w, h), OUTLINE)
	draw_rect(Rect2(x + 1, y + 1, w - 2, h - 2), BEIGE)
	draw_rect(Rect2(x + 1, y + 1, w - 2, 1), LIGHT)
	draw_rect(Rect2(x + 1, y + 1, 1, h - 2), LIGHT)
	draw_rect(Rect2(x + 1, y + h - 2, w - 2, 1), SHADE)
	draw_rect(Rect2(x + w - 2, y + 2, 1, h - 3), SHADE)
	# Zwei Schächte für 5,25 Zoll: CD-Laufwerk mit Schublade und Taste, darunter eine Blende
	_bay(Rect2(x + 6, y + 6, w - 12, 10))
	draw_rect(Rect2(x + 10, y + 10, w - 30, 2), SLOT)
	draw_rect(Rect2(x + w - 17, y + 12, 6, 2), SHADE)
	var spinning := t >= ON and noise(frame, 3) < 0.5
	draw_rect(Rect2(x + w - 17, y + 9, 2, 1), DISK_ON if spinning else DISK_OFF)
	_bay(Rect2(x + 6, y + 19, w - 12, 8))
	draw_rect(Rect2(x + 9, y + 23, w - 18, 1), SHADE)
	# Diskettenlaufwerk 3,5 Zoll mit grüner Leuchte
	_bay(Rect2(x + 16, y + 30, w - 32, 9))
	draw_rect(Rect2(x + 20, y + 33, w - 46, 2), SLOT)
	draw_rect(Rect2(x + w - 24, y + 36, 4, 2), SHADE)
	var floppy := _wild(t) and noise(frame, 5) < 0.35
	draw_rect(Rect2(x + w - 23, y + 32, 2, 1), POWER_ON if floppy else POWER_DIM)
	# Taktanzeige (MHz), daneben Leuchten für Strom und Platte, dann Reset
	draw_rect(Rect2(x + 7, y + 43, 22, 14), OUTLINE)
	draw_rect(Rect2(x + 8, y + 44, 20, 12), DISPLAY)
	var shown := _clock(t)
	_digit(Vector2(x + 10, y + 46), shown[0])
	_digit(Vector2(x + 18, y + 46), shown[1])
	var power := not _wild(t) or noise(frame, 7) < 0.75
	_led(Vector2(x + 34, y + 45), POWER_ON if power else POWER_DIM)
	var disk_chance := 0.2 if t < ON else (0.65 if _wild(t) else 0.4)
	_led(Vector2(x + 34, y + 51), DISK_ON if noise(frame, 11) < disk_chance else DISK_OFF)
	draw_rect(Rect2(x + 39, y + 46, 4, 1), SHADE)
	draw_rect(Rect2(x + 39, y + 52, 4, 1), SHADE)
	draw_rect(Rect2(x + w - 20, y + 45, 12, 9), OUTLINE)
	draw_rect(Rect2(x + w - 19, y + 46, 10, 7), BAY)
	draw_rect(Rect2(x + w - 19, y + 52, 10, 1), SHADE)
	# Der TURBO-Knopf wie im Hud
	_button(_button_rect(at), t)
	# Lüftungsschlitze, Netzschalter, Plakette
	for k in 4:
		draw_rect(Rect2(x + 8, y + 82 + k * 3, 30, 1), SHADE)
	draw_rect(Rect2(x + w - 24, y + 81, 16, 14), OUTLINE)
	draw_rect(Rect2(x + w - 23, y + 82, 14, 12), BAY)
	draw_rect(Rect2(x + w - 23, y + 82, 14, 1), LIGHT)
	draw_rect(Rect2(x + w - 18, y + 85, 4, 6), SHADE)
	draw_rect(Rect2(x + 8, y + 94, 14, 3), Color("#3a5f9e"))
	draw_rect(Rect2(x + 8, y + 94, 5, 3), Color("#c9483a"))

func _bay(rect: Rect2) -> void:
	draw_rect(rect, DEEP)
	draw_rect(rect.grow(-1), BAY)
	draw_rect(Rect2(rect.position + Vector2(1, 1), Vector2(rect.size.x - 2, 1)), LIGHT)

## Leuchte 4 × 3 mit dunklem Rand
func _led(at: Vector2, color: Color) -> void:
	draw_rect(Rect2(at, Vector2(4, 3)), OUTLINE)
	draw_rect(Rect2(at + Vector2(1, 1), Vector2(2, 1)), color)

## Was die Taktanzeige zeigt: 44, nach dem Druck schnell hoch auf 66, verrückt ab und zu Unsinn
func _clock(t: float) -> String:
	if t < ON:
		return "44"
	var u := (t - ON) / 0.35
	if u < 1.0:
		return str(44 + int(u * 11.0) * 2)
	if _wild(t) and noise(frame, 13) < 0.15:
		return ["99", "88", "--"][int(noise(frame, 17) * 3.0) % 3]
	return "66"

## Ziffer aus sieben Segmenten, 5 × 9
func _digit(at: Vector2, character: String) -> void:
	var on: Array = SEGMENTS.get(character, SEGMENTS["-"])
	var parts := [Rect2(1, 0, 3, 1), Rect2(0, 1, 1, 3), Rect2(4, 1, 1, 3), Rect2(1, 4, 3, 1), Rect2(0, 5, 1, 3),
		Rect2(4, 5, 1, 3), Rect2(1, 8, 3, 1)]
	for k in parts.size():
		var part: Rect2 = parts[k]
		draw_rect(Rect2(at + part.position, part.size), DIGIT_ON if int(on[k]) == 1 else DIGIT_OFF)

# --- Der Knopf

func _button_text() -> String:
	return Lang.t("Turbo").to_upper()

## Knopf mittig vorn auf dem Gehäuse, so breit wie Leuchte und Schrift
func _button_rect(at: Vector2) -> Rect2:
	var text_width := Art.font().get_string_size(_button_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size()).x
	var width := ceilf(4.0 + TurboPanel.LED_SIZE + 4.0 + text_width + 5.0)
	return Rect2(at.x + floorf((CASE.size.x - width) * 0.5), at.y + 61.0, width, BUTTON_HEIGHT)

## Bereit wie im Hud (Leuchte aus), gedrückt dunkler und einen Pixel tiefer, an mit goldenem Rahmen und roter Leuchte,
## die blinkt
func _button(rect: Rect2, t: float) -> void:
	var pressed := t >= PRESS and t < ON
	var on := t >= ON
	var lit := on and frame % 6 < 3
	var style: StyleBox = (red_style if lit else on_style) if on \
		else UiTheme.make().get_stylebox("pressed" if pressed else "normal", "Button")
	draw_style_box(style, rect)
	var down := 1.0 if pressed else 0.0
	var led := rect.position + Vector2(5, floorf((rect.size.y - TurboPanel.LED_SIZE) * 0.5) + down)
	draw_rect(Rect2(led, Vector2(TurboPanel.LED_SIZE, TurboPanel.LED_SIZE)), UiTheme.SHADOW)
	var core: Color = TurboPanel.LED_COLORS[TurboPanel.Look.READY]
	if on:
		core = TURBO_RED if lit else TURBO_RED_OFF
	draw_rect(Rect2(led + Vector2(1, 1), Vector2(TurboPanel.LED_SIZE - 2, TurboPanel.LED_SIZE - 2)), core)
	if lit:
		draw_rect(Rect2(led + Vector2(2, 2), Vector2(1, 1)), TURBO_RED_SHINE)
	var font := Art.font()
	var size := Art.text_size()
	var baseline := rect.position.y + floorf((rect.size.y - font.get_height(size)) * 0.5) + font.get_ascent(size) + down
	draw_string(font, Vector2(led.x + TurboPanel.LED_SIZE + 4.0, baseline), _button_text(), HORIZONTAL_ALIGNMENT_LEFT, -1,
		size, UiTheme.GOLD if on or pressed else UiTheme.INK)

# --- Hand

## Fingerspitze: kommt von rechts zum Knopf, drückt zwei Pixel tief, geht nach dem Druck wieder
func _hand(t: float) -> void:
	if t < HAND_IN or t >= HAND_OUT:
		return
	var button := _button_rect(CASE.position)
	var target := Vector2(button.position.x + floorf(button.size.x * 0.62), button.position.y + 8.0)
	var start := Vector2(SIZE.x + 6.0, target.y + 16.0)
	var tip := target
	if t < PRESS:
		var u := (t - HAND_IN) / (PRESS - HAND_IN)
		tip = start.lerp(target, 1.0 - pow(1.0 - u, 3.0))
	elif t < ON:
		tip = target + Vector2(-2, 1)
	else:
		var u := (t - ON) / (HAND_OUT - ON)
		tip = target.lerp(start + Vector2(0, -10), u * u)
	_draw_hand(Vector2(roundf(tip.x), roundf(tip.y)))
	# Klick: drei Striche um die Fingerspitze
	if t >= PRESS and t < PRESS + 0.1:
		for line: Rect2 in [Rect2(-5, -6, 2, 1), Rect2(-7, 0, 3, 1), Rect2(-5, 6, 2, 1)]:
			draw_rect(Rect2(tip + Vector2(-2, 1) + line.position, line.size), Color.WHITE)

## Zeigende Hand nach links, Fingerspitze bei tip (Mitte der Fingerkuppe), dahinter Manschette und Ärmel
func _draw_hand(tip: Vector2) -> void:
	var x := tip.x
	var y := tip.y - 1.0
	# Ärmel bis über den Rand der Bühne (oben Licht, unten Schatten, eine Falte), Manschette mit goldenem Knopf
	draw_rect(Rect2(x + 25, y - 5, 60, 16), HAND_EDGE)
	draw_rect(Rect2(x + 26, y - 4, 60, 14), SLEEVE)
	draw_rect(Rect2(x + 26, y - 4, 60, 2), SLEEVE_LIGHT)
	draw_rect(Rect2(x + 26, y + 7, 60, 3), SLEEVE_DARK)
	draw_rect(Rect2(x + 36, y - 1, 1, 6), SLEEVE_DARK)
	draw_rect(Rect2(x + 21, y - 4, 5, 14), HAND_EDGE)
	draw_rect(Rect2(x + 22, y - 3, 3, 12), CUFF)
	draw_rect(Rect2(x + 23, y + 2, 1, 2), CUFFLINK)
	# Faust mit eingerollten Fingern
	draw_rect(Rect2(x + 9, y - 2, 13, 12), HAND_EDGE)
	draw_rect(Rect2(x + 10, y - 1, 11, 10), SKIN)
	draw_rect(Rect2(x + 10, y + 7, 11, 2), SKIN_SHADE)
	draw_rect(Rect2(x + 11, y + 3, 6, 1), SKIN_SHADE)
	draw_rect(Rect2(x + 11, y + 6, 6, 1), SKIN_SHADE)
	# Daumen unter dem Zeigefinger
	draw_rect(Rect2(x + 5, y + 2, 6, 4), HAND_EDGE)
	draw_rect(Rect2(x + 6, y + 3, 5, 2), SKIN)
	# Zeigefinger mit runder Kuppe
	draw_rect(Rect2(x + 1, y - 1, 11, 4), HAND_EDGE)
	draw_rect(Rect2(x, y, 1, 2), HAND_EDGE)
	draw_rect(Rect2(x + 1, y, 11, 2), SKIN)
	draw_rect(Rect2(x + 1, y + 1, 10, 1), SKIN_SHADE)
	draw_rect(Rect2(x + 3, y, 1, 1), Color("#ffe3c8"))

# --- Rauch, Funken, Tempo

## Rauchwolken steigen hinten oben auf: verrückt alle WILD_SMOKE Sekunden, danach alle CALM_SMOKE
func _smoke(t: float) -> void:
	for puff: Array in smoke_puffs(t):
		var index: int = puff[1]
		var u := (t - float(puff[0])) / SMOKE_LIFE
		var origin := Vector2(CASE.position.x + 42.0 + noise(index, 1) * 24.0, CASE.position.y - 1.0)
		var drift := (noise(index, 2) - 0.3) * 16.0
		var center := origin + Vector2(drift * u, -u * 28.0)
		var radius := roundf(3.0 + u * 5.0)
		var alpha := 0.9 * (1.0 - u * u)
		center = Vector2(roundf(center.x), roundf(center.y))
		draw_circle(center, radius, Color(SMOKE, alpha), true, -1.0, false)
		draw_circle(center + Vector2(-1, -1), maxf(1.0, radius - 2.0), Color(SMOKE_LIGHT, alpha), true, -1.0, false)

## Die Rauchwolken, die zur Zeit t zu sehen sind, als [geboren, Nummer]: nur die lebenden, auch wenn das Fenster lange
## offen ist (die Arbeit je Bild wächst nicht mit der Zeit)
static func smoke_puffs(t: float) -> Array:
	var puffs: Array = []
	var wild := ceili((CALM - ON - 0.3) / WILD_SMOKE)
	for k in wild:
		var born := ON + 0.3 + k * WILD_SMOKE
		if t >= born and t < born + SMOKE_LIFE:
			puffs.append([born, k])
	if t >= CALM:
		for k in range(maxi(0, ceili((t - SMOKE_LIFE - CALM) / CALM_SMOKE)), floori((t - CALM) / CALM_SMOKE) + 1):
			var born := CALM + k * CALM_SMOKE
			if t < born + SMOKE_LIFE:
				puffs.append([born, wild + k])
	return puffs

## Funken bei jeder Landung und ab und zu zwischendurch, aus den Lüftungsschlitzen und hinten oben
func _sparks(t: float) -> void:
	var bursts: Array[float] = []
	for spec: Array in HOPS:
		bursts.append(float(spec[0]) + float(spec[1]))
	bursts.append_array([ON + 0.05, 2.3, 3.6])
	for b in bursts.size():
		var age := t - bursts[b]
		if age < 0.0 or age >= SPARK_LIFE:
			continue
		for s in 9:
			var from_top := s % 3 != 2
			var origin := Vector2(CASE.position.x + (58.0 if from_top else 22.0), CASE.position.y + (2.0 if from_top else 86.0))
			var angle := -PI * (0.1 + noise(b * 11 + s, 3) * 0.8)
			var speed := 40.0 + noise(b * 11 + s, 4) * 45.0
			var spot := origin + Vector2(cos(angle), sin(angle)) * speed * age + Vector2(0, 150.0 * age * age)
			var color: Color = SPARKS[(b + s) % SPARKS.size()]
			var big := s % 3 == 0 and age < SPARK_LIFE * 0.6
			draw_rect(Rect2(Vector2(roundf(spot.x), roundf(spot.y)), Vector2(2, 2) if big else Vector2(1, 1)), color)

## Wackelstriche wie im Comic links und rechts vom Gehäuse, solange es verrückt spielt (abwechselnd je Bild)
func _wobble(t: float, at: Vector2) -> void:
	if not _wild(t):
		return
	var color := Color(UiTheme.INK, 0.8)
	var left := frame % 2 == 0
	for k in 2:
		var y := at.y + 18.0 + k * 50.0 + (4.0 if left else 0.0)
		if left:
			draw_rect(Rect2(at.x - 5.0, y, 1, 5), color)
			draw_rect(Rect2(at.x - 8.0, y + 1.0, 1, 3), color)
		else:
			draw_rect(Rect2(at.x + CASE.size.x + 4.0, y, 1, 5), color)
			draw_rect(Rect2(at.x + CASE.size.x + 7.0, y + 1.0, 1, 3), color)

## Staub an den Füßen bei jeder Landung
func _dust(t: float) -> void:
	var landings: Array[float] = []
	for spec: Array in HOPS:
		landings.append(float(spec[0]) + float(spec[1]))
	for landing in landings:
		var u := (t - landing) / DUST_LIFE
		if u < 0.0 or u >= 1.0:
			continue
		var color := Color(SMOKE, 0.7 * (1.0 - u))
		var radius := roundf(1.0 + u * 3.0)
		var spread := roundf(4.0 + u * 8.0)
		draw_circle(Vector2(CASE.position.x - spread + 6.0, FLOOR - 2.0), radius, color, true, -1.0, false)
		draw_circle(Vector2(CASE.end.x + spread - 6.0, FLOOR - 2.0), radius, color, true, -1.0, false)
