class_name Effects
extends Node2D
## Schadenszahlen, Funken, Rauch, Kaffeespritzer und Sprechblasen der Finance Bros. Liegt über
## allem. Ringpuffer: Neues überschreibt das Älteste. Gezeichnet wird nach Textur sortiert (erst alle Funken, Spritzer
## und Zettel, dann der Rauch, erst alle Umrisse der Zahlen, dann ihre Füllung), damit Godot alles in wenigen
## Aufrufen zusammenfasst; jede Zahl wird nur einmal gesetzt (TextLine), nicht in jedem Bild neu.

const NUMBERS := 64
const PARTS := 320
const NUMBER_TIME := 0.55
const BUBBLE_TIME := 2.4
const MAX_BUBBLES := 3
const SPARK := 0
const POOF := 1
const DROP := 2
const PAPER := 3

var game: Game
var num_x := PackedFloat32Array()
var num_y := PackedFloat32Array()
var num_t := PackedFloat32Array()
var num_text := PackedStringArray()
var num_color := PackedColorArray()
## Gesetzter Text je Zahl (beim Entstehen einmal, Godot formt den Text sonst in jedem Bild neu)
var num_line: Array[TextLine] = []
var num_next := 0
## Geformte Zeilen je Text (Schadenszahlen wiederholen sich ständig): Jeder Treffer formte sonst neu, bei Flächenwaffen
## 50 bis 150 je Tick, auch wenn der Ring sie im selben Schritt wieder überschrieb (docs/leistung-review.md B2)
const LINES_MAX := 512
var lines := {}
var lines_size := 0
## Treffer außerhalb des Bildes (mit Rand fürs Aufsteigen) zeigen keine Zahl; Ausschnitt einmal je Schritt
var number_view := Rect2(-1e9, -1e9, 2e9, 2e9)
var part_x := PackedFloat32Array()
var part_y := PackedFloat32Array()
var part_vx := PackedFloat32Array()
var part_vy := PackedFloat32Array()
var part_t := PackedFloat32Array()
var part_life := PackedFloat32Array()
var part_kind := PackedByteArray()
var part_next := 0
## Sprechblasen: [Gegnerplatz, Text, Alter]
var bubbles: Array = []
var font: Font
var spark_rect: Rect2
var drop_rect: Rect2
var paper_rect: Rect2


func setup(game_: Game) -> void:
	game = game_
	font = Art.bold()
	num_x.resize(NUMBERS)
	num_y.resize(NUMBERS)
	num_t.resize(NUMBERS)
	num_t.fill(99.0)
	num_text.resize(NUMBERS)
	num_color.resize(NUMBERS)
	for k in NUMBERS:
		var line := TextLine.new()
		line.width = 60.0
		line.alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_line.append(line)
	for array_name in ["part_x", "part_y", "part_vx", "part_vy", "part_t", "part_life"]:
		var floats := PackedFloat32Array()
		floats.resize(PARTS)
		set(array_name, floats)
	part_t.fill(99.0)
	part_life.fill(1.0)
	part_kind.resize(PARTS)
	spark_rect = Art.item_rect("spark")
	drop_rect = Art.item_rect("drop")
	paper_rect = Art.item_rect("paper")


func number(x: float, y: float, amount: float, color: Color = Color.WHITE) -> void:
	if game.recorder != null:
		game.recorder.hit(x, y, amount)
	# Der Zufall wird auch ohne Bildschirm gezogen, sonst liefen Runden mit gleichem Startwert dort anders
	var jitter := game.rng.randf_range(-4.0, 4.0)
	if not game.with_hud or not number_view.has_point(Vector2(x, y)):
		return
	var i := num_next
	num_next = (num_next + 1) % NUMBERS
	num_x[i] = x + jitter
	num_y[i] = y
	num_t[i] = 0.0
	num_text[i] = str(int(roundf(amount))) if amount >= 1.0 else Fmt.num(amount, 1)
	num_color[i] = color
	_set_line(i)


func text(x: float, y: float, words: String, color: Color) -> void:
	if game.recorder != null:
		game.recorder.message({"t": "text", "x": x, "y": y, "text": words, "farbe": color.to_html()})
	if not game.with_hud:
		return
	var i := num_next
	num_next = (num_next + 1) % NUMBERS
	num_x[i] = x
	num_y[i] = y
	num_t[i] = 0.0
	num_text[i] = words
	num_color[i] = color
	_set_line(i)


func _set_line(i: int) -> void:
	var size := Art.text_size()
	if size != lines_size or lines.size() >= LINES_MAX:
		lines.clear()
		lines_size = size
	var words := num_text[i]
	var line: TextLine = lines.get(words)
	if line == null:
		line = TextLine.new()
		line.alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Breite nach dem Text (mindestens 60 wie bei den Zahlen): Mit fester Breite 60 schnitt TextLine längere Sprüche
		# der Figuren ab („Ich kli…“)
		line.add_string(words, font, size)
		line.width = maxf(60.0, ceilf(line.get_size().x))
		lines[words] = line
	num_line[i] = line


func _part(kind: int, x: float, y: float, vx: float, vy: float, seconds: float) -> void:
	var i := part_next
	part_next = (part_next + 1) % PARTS
	part_kind[i] = kind
	part_x[i] = x
	part_y[i] = y
	part_vx[i] = vx
	part_vy[i] = vy
	part_t[i] = 0.0
	part_life[i] = seconds


func spark(x: float, y: float) -> void:
	_part(SPARK, x, y, 0.0, 0.0, 0.12)


func poof(x: float, y: float) -> void:
	_part(POOF, x, y, 0.0, -8.0, 0.32)
	for k in 2:
		_part(PAPER, x, y - 6.0, game.rng.randf_range(-50.0, 50.0), game.rng.randf_range(-110.0, -60.0), 0.7)


## Nur die Staubwolke, ohne Papierfetzen und ohne game.rng: für Effekte, die Gast und Server verschieden sehen (Stressball
## an der eigenen Bildkante), sonst verschöbe die Kamera den Spielzufall (11. Codex-Durchgang).
func puff(x: float, y: float) -> void:
	_part(POOF, x, y, 0.0, -8.0, 0.32)


func drop(x: float, y: float) -> void:
	_part(DROP, x, y, game.rng.randf_range(-15.0, 15.0), game.rng.randf_range(-20.0, 10.0), 0.45)


## Sprechblase über einem Gegner; höchstens drei gleichzeitig. Mit force ersetzt sie die eigene
## Blase oder verdrängt die älteste (Bosse in besonderen Lagen).
func say(slot: int, words: String, force: bool = false) -> void:
	if game.recorder != null:
		game.recorder.message({"t": "spruch", "slot": slot, "text": words, "force": force})
	for bubble in bubbles:
		if bubble[0] == slot:
			if force:
				bubble[1] = words
				bubble[2] = 0.0
			return
	if bubbles.size() >= MAX_BUBBLES:
		if not force:
			return
		bubbles.remove_at(0)
	bubbles.append([slot, words, 0.0])


## Keine Ränder (WrapRule.apply, nur beim Zellwechsel): Zahlen und Funken in ihr Abbild nächst der Bildmitte (cx, cy) einer
## Welt aus w × h; Sprechblasen hängen an ihrem Gegner.
func wrap(cx: float, cy: float, w: float, h: float) -> void:
	for i in NUMBERS:
		num_x[i] += -w * floorf((num_x[i] - cx) / w + 0.5)
		num_y[i] += -h * floorf((num_y[i] - cy) / h + 0.5)
	for i in PARTS:
		part_x[i] += -w * floorf((part_x[i] - cx) / w + 0.5)
		part_y[i] += -h * floorf((part_y[i] - cy) / h + 0.5)


func update(dt: float) -> void:
	if game.with_hud:
		number_view = game.view_rect().grow(48.0)
	for i in NUMBERS:
		if num_t[i] < NUMBER_TIME:
			num_t[i] += dt
			num_y[i] -= dt * 22.0
	for i in PARTS:
		if part_t[i] >= part_life[i]:
			continue
		part_t[i] += dt
		if part_kind[i] == DROP or part_kind[i] == PAPER:
			part_vy[i] += 260.0 * dt
		part_x[i] += part_vx[i] * dt
		part_y[i] += part_vy[i] * dt
	var k := 0
	while k < bubbles.size():
		bubbles[k][2] += dt
		if bubbles[k][2] > BUBBLE_TIME or not game.enemies.is_alive(bubbles[k][0]):
			bubbles.remove_at(k)
		else:
			k += 1
	queue_redraw()


func clear() -> void:
	num_t.fill(99.0)
	part_t.fill(99.0)
	bubbles.clear()


func _draw() -> void:
	var items := Art.ITEMS
	# Erst alles aus dem Bild der Gegenstände, dann der Rauch (eigenes Bild)
	for i in PARTS:
		var t := part_t[i]
		var life := part_life[i]
		if t >= life or part_kind[i] == POOF:
			continue
		var at := Vector2(part_x[i], part_y[i])
		var fade := 1.0 - t / life
		match part_kind[i]:
			SPARK:
				draw_texture_rect_region(items, Rect2(at - Vector2(8, 8), Vector2(16, 16)), spark_rect)
			DROP:
				draw_texture_rect_region(items, Rect2(at - Vector2(8, 8), Vector2(16, 16)), drop_rect, Color(1, 1, 1, fade))
			PAPER:
				draw_texture_rect_region(items, Rect2(at - Vector2(8, 8), Vector2(16, 16)), paper_rect, Color(1, 1, 1, fade))
	for i in PARTS:
		var t := part_t[i]
		var life := part_life[i]
		if t >= life or part_kind[i] != POOF:
			continue
		var frame := mini(3, int(t / life * 4.0))
		draw_texture_rect_region(Art.POOF, Rect2(Vector2(part_x[i] - 8.0, part_y[i] - 12.0), Vector2(16, 16)), Rect2(frame * 16, 0, 16, 16))
	# Zahlen: erst alle Umrisse, dann alle Füllungen; die Lage ist die Grundlinie wie bei draw_string
	var canvas := get_canvas_item()
	for pass_ in 2:
		for i in NUMBERS:
			var t := num_t[i]
			if t >= NUMBER_TIME:
				continue
			var fade := clampf((NUMBER_TIME - t) / 0.2, 0.0, 1.0)
			var line := num_line[i]
			var at := Vector2(num_x[i] - line.width * 0.5, num_y[i] - line.get_line_ascent())
			if pass_ == 0:
				line.draw_outline(canvas, at, 4, Color(0.05, 0.04, 0.08, fade))
			else:
				var color := num_color[i]
				color.a = fade
				line.draw(canvas, at, color)
	for bubble in bubbles:
		_draw_bubble(bubble[0], bubble[1], bubble[2])


func _draw_bubble(slot: int, words: String, age: float) -> void:
	var enemies := game.enemies
	var lift := enemies.head(slot)
	# Auf ganze Pixel: Rand und Schrift runden sonst verschieden, der Text wackelt in der Blase
	var tip := Vector2(enemies.px[slot], enemies.py[slot] - enemies.lift[slot] - lift).round()
	var size := Art.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size())
	var box := Rect2(tip.x - floorf(size.x * 0.5) - 4.0, tip.y - 22.0, size.x + 8.0, 17.0)
	# Ganz im Bild halten (die Spitze bleibt über dem Gegner)
	if game != null:
		var view := game.view_rect()
		box.position.x = clampf(box.position.x, ceilf(view.position.x) + 2.0, maxf(ceilf(view.position.x) + 2.0, floorf(view.end.x) - box.size.x - 2.0))
	var fade := clampf((BUBBLE_TIME - age) / 0.3, 0.0, 1.0) * clampf(age / 0.1, 0.0, 1.0)
	draw_rect(box.grow(1.0), Color(0.09, 0.07, 0.12, fade))
	draw_rect(box, Color(1, 1, 1, fade))
	var tail := PackedVector2Array([tip + Vector2(-4, -6), tip + Vector2(4, -6), tip + Vector2(0, -1)])
	draw_colored_polygon(tail, Color(1, 1, 1, fade))
	draw_string(Art.font(), Vector2(box.position.x + 4.0, box.end.y - 4.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), Color(0.1, 0.1, 0.16, fade))
