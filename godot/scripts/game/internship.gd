class_name Internship
extends Node
## Die Praktikanten einer Runde (seit 0.32, docs/konzept-praktikanten.md): der wartende weit draußen (Game.intern_id,
## intern_spot, von InternSpot gesetzt) und die mitlaufenden (Game.interns_with). Game.step ruft update: einmal auf
## REVEAL heran, zeigen Karte und Minimap das „?“; hat eine Figur ihn erreicht, steht um ihn der Kreis (InternRing, ring):
## 90 Sekunden darin, dann ist er gefunden (Game.find_intern). Die Mitlaufenden gehen der Figur auf ihrem Weg hinterher wie
## eine Schlange, ihre Auren wirken (InternAura) um jede Figur, um jede liegen ihre Kreise.
##
## Bilder: der Wartende und die Mitlaufenden stehen in Game.world (nach y sortiert wie die Figur), die Kreise, der Ring und
## der Schein unter dem Wartenden in Game.under, das „?“ (mit Ring: die Restsekunden) über ihm in Game.over.
##
## Im Abbild des Online-Koops (Game.replica) rechnet niemand: Der Spielstand trägt den Kreis, die Zeit darin und wer
## schon mitläuft (KoopSnapshot), replicate setzt es ein, replica_frame lässt die Bilder laufen.

## Ab hier zeigen Karte und Minimap das „?“: Bei bis zu 10.000 Pixeln Abstand (InternSpot.FAR) und höchstens 8 Grad Abweichung
## der Stelle von der Himmelsrichtung (InternSpot.JITTER) bleibt, wer die Richtung hält, auf rund 1.400 Pixel dran; dazu
## Reserve für ein paar Grad Abweichung unterwegs. Bis 0.35 (3.000 bis 4.000 Pixel) waren es 1.500.
const REVEAL := 2500.0
## Ab hier zeigt ein Pfeil am Bildrand zu ihm (ChestPointer), wie weit der der Koffer (REACH 1.400) nicht ganz: etwa
## 15 Sekunden Fußweg, das Gegenstück zu den 700 Pixeln bei 3.000 bis 4.000
const POINT := 1200.0
## Abstand der Mitlaufenden auf dem Weg der Figur (Pixel) und wie viel Weg gemerkt wird
const GAP := 18.0
const TRAIL_STEP := 4.0
const TRAIL_MAX := 64
## Der Ring des Kreises: Breite der Linie, Farbe der Restzeit (läuft sie) und der Zeit, die steht (niemand im Kreis)
const RING_WIDTH := 4.0
const RING_HOT := Color(1.0, 0.86, 0.35)
const RING_HALTED := Color(1.0, 0.4, 0.35)

var game: Game
var aura := InternAura.new()
## Der Kreis um den Wartenden, sobald jemand ihn erreicht hat
var ring: InternRing
## Die unveränderlichen Teile seines Bildes (Kante und die zwölf Striche): ein eigener Knoten unter den Kreisen, einmal
## gezeichnet und nur ein- und ausgeblendet, statt sie jedes Bild neu zu rechnen (der Webexport rechnet auf einem Faden,
## docs/leistung-review.md)
var ring_base: Node2D
var rings: Node2D
var marks: Node2D
var waiting: Sprite2D
## Kennung → Sprite2D, in der Reihenfolge von Game.interns_with
var buddies := {}
## Weg der Figur, neueste Stelle vorn
var trail := PackedVector2Array()
var _anim := {}
var _clock := 0.0


func setup(game_: Game) -> void:
	game = game_
	aura.game = game
	ring = InternRing.new(game)
	# Vor den Kreisen, damit der Ring der Restzeit über der Kante liegt
	ring_base = Node2D.new()
	ring_base.visible = false
	ring_base.draw.connect(_draw_ring_base)
	game.under.add_child(ring_base)
	rings = Node2D.new()
	rings.draw.connect(_draw_rings)
	game.under.add_child(rings)
	marks = Node2D.new()
	marks.draw.connect(_draw_marks)
	game.over.add_child(marks)
	if game.intern_id != "":
		waiting = _sprite(game.intern_id)
		waiting.position = game.intern_spot
		game.world.add_child(waiting)
		# Zu seinen Füßen (zwölf Pixel unter der Körpermitte, in der die Rechnung liegt, wie bei den Figuren)
		ring_base.position = game.intern_spot + Vector2(0, 12)
	for id in game.interns_with:
		join(str(id))


## Ein Praktikant läuft ab jetzt mit: der Wartende von seiner Stelle aus, sonst gleich hinter der Figur.
func join(id: String) -> void:
	if buddies.has(id):
		return
	var sprite: Sprite2D
	if waiting != null and waiting.has_meta("id") and str(waiting.get_meta("id")) == id:
		sprite = waiting
		waiting = null
	else:
		sprite = _sprite(id)
		sprite.position = game.players[0].position if not game.players.is_empty() else Vector2.ZERO
		game.world.add_child(sprite)
	buddies[id] = sprite
	_anim[id] = 0.0


func update(delta: float) -> void:
	if game.players.is_empty():
		return
	_clock += delta
	if game.intern_id != "" and game.intern_spot != Vector2.INF:
		# Jede Figur zählt: schon die nächste, die nah genug kommt, zeigt das „?“
		var near := game.nearest_player(game.intern_spot)
		if not game.intern_revealed and near.position.distance_to(game.intern_spot) < REVEAL:
			game.intern_revealed = true
			game.announce(Lang.t("Ein Praktikant ist nicht mehr weit!"))
		ring.update(delta)
	ring_base.visible = ring.active()
	_follow(game.players[0], delta)
	aura.apply_to(game.players)
	rings.queue_redraw()
	marks.queue_redraw()


## Im Abbild des Online-Koops (KoopClient.frame): nichts rechnen, die Bilder laufen weiter.
func replica_frame(delta: float) -> void:
	if game.players.is_empty():
		return
	_clock += delta
	ring_base.visible = ring.active()
	_follow(game.players[0], delta)
	rings.queue_redraw()
	marks.queue_redraw()


## Im Abbild: was der Server vom Praktikanten weiß (KoopSnapshot.apply): ob das „?“ schon gezeigt wird, ob der Kreis steht,
## wie viel Zeit darin verging, wer darin steht (Bit je Figur) und wer inzwischen mitläuft. Wer neu dazukommt, läuft hier mit,
## wirkt auf die Werte der Figuren (Inventory.recompute), und dieses Gerät merkt sich den Fund (Interns.find; der Server tut es
## nie, Game.find_intern). Wartet er nicht mehr (der Server hat ihn gefunden), ist er hier auch weg.
func replicate(waiting_now: bool, revealed: bool, started: bool, elapsed: float, mask: int, with: Array) -> void:
	game.intern_revealed = revealed and waiting_now
	ring.started = started and waiting_now
	ring.elapsed = elapsed
	ring.mask = mask if ring.started else 0
	var found := ""
	for id in with:
		if not str(id) in game.interns_with:
			game.interns_with.append(str(id))
			found = str(id)
			join(str(id))
			if not game.cheated and game.daily.is_empty():
				Interns.find(str(id))
	if not waiting_now and game.intern_id != "":
		game.intern_id = ""
		game.intern_spot = Vector2.INF
		ring.reset()
		# Hat der Server keinen Wartenden und keinen neuen Mitlaufenden gemeldet (join hat den Wartenden sonst schon zum
		# Begleiter gemacht), bleibt kein „?“ und kein Schein draußen stehen
		if waiting != null:
			waiting.queue_free()
			waiting = null
	if found != "":
		game.intern_found = found
		game.intern_found_at = game.time
		for figure in game.players:
			figure.inventory.recompute()


func _follow(figure: Player, delta: float) -> void:
	if trail.is_empty() or trail[0].distance_to(figure.position) >= TRAIL_STEP:
		trail.insert(0, figure.position)
		if trail.size() > TRAIL_MAX:
			trail.resize(TRAIL_MAX)
	var k := 0
	for id in buddies:
		k += 1
		var sprite: Sprite2D = buddies[id]
		var target := _behind(GAP * k)
		var before := sprite.position
		sprite.position = before.lerp(target, minf(1.0, delta * 10.0))
		var step := sprite.position - before
		var moving := step.length() > 12.0 * delta
		if absf(step.x) > 0.05:
			sprite.flip_h = step.x < 0.0
		_anim[id] = float(_anim[id]) + delta * (9.0 if moving else 2.0)
		sprite.frame = 2 + (int(_anim[id]) & 3) if moving else (int(_anim[id]) & 1)
	if waiting != null:
		waiting.frame = int(_clock * 2.0) & 1


## Die Stelle so weit hinter der Figur auf ihrem Weg (am Ende des gemerkten Wegs, wenn er kürzer ist).
func _behind(distance: float) -> Vector2:
	var left := distance
	for k in range(1, trail.size()):
		var piece := trail[k - 1].distance_to(trail[k])
		if piece >= left:
			return trail[k - 1].move_toward(trail[k], left)
		left -= piece
	return trail[trail.size() - 1]


func _sprite(id: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.set_meta("id", id)
	var texture := Interns.texture(id)
	if texture == null:
		# Noch ohne Bild: ein Platzhalter in der Farbe der Aura
		var image := Image.create(144, 32, false, Image.FORMAT_RGBA8)
		image.fill_rect(Rect2i(0, 0, 144, 32), Color(0, 0, 0, 0))
		for frame in 6:
			image.fill_rect(Rect2i(frame * 24 + 7, 8, 10, 22), Interns.get_intern(id).get("color", Color.WHITE))
		texture = ImageTexture.create_from_image(image)
	sprite.texture = texture
	sprite.hframes = 6
	# Wie die Figur: Körpermitte 12 Pixel über den Füßen, die Füße 2 Pixel über dem unteren Bildrand
	var height := texture.get_height()
	sprite.offset = Vector2(0, height * 0.5 - (height - 14))
	return sprite


func _draw_rings() -> void:
	if game.players.is_empty():
		return
	var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
	for figure in game.players:
		if figure.downed:
			continue
		for id in buddies:
			var entry := Interns.get_intern(str(id))
			var color: Color = entry.get("color", Color.WHITE)
			var radius := float(entry.get("radius", 48.0))
			# Kurz nach einem Schreck oder Schub leuchtet der Kreis auf
			var flare := clampf(1.0 - (game.time - float(aura.pulsed.get(id, -9.0))) / 0.35, 0.0, 1.0)
			rings.draw_circle(figure.position, radius, Color(color, 0.05 + 0.03 * pulse + 0.12 * flare))
			rings.draw_arc(figure.position, radius * (1.0 + 0.12 * flare), 0.0, TAU, 48, Color(color, 0.35 + 0.15 * pulse + 0.4 * flare), 1.0)
	if waiting != null:
		var color: Color = Interns.get_intern(str(waiting.get_meta("id"))).get("color", Color.WHITE)
		rings.draw_circle(waiting.position + Vector2(0, 12), 10.0 + 3.0 * pulse, Color(color, 0.18 + 0.12 * pulse))
		rings.draw_arc(waiting.position + Vector2(0, 12), 14.0 + 4.0 * pulse, 0.0, TAU, 32, Color(color, 0.5), 1.0)
	_draw_ring()


## Der Kreis um den Wartenden (InternRing), solange er steht: eine blasse Fläche und eine Kante in der Farbe des
## Praktikanten zeigen, wo man stehen muss; darauf der Ring, der die Restzeit zeigt: Er beginnt oben und verbraucht sich im
## Uhrzeigersinn wie ein Zeiger, der Rest leuchtet (Gold; rot und pulsierend, solange niemand im Kreis steht und die Zeit
## deshalb steht), ein weißer Zeiger sitzt an der Stelle, bis zu der es gekommen ist. Kante und zwölf Striche außen (einer je
## 7,5 Sekunden) ändern sich nie und stehen in _draw_ring_base. Alles liegt zu den Füßen des Praktikanten (zwölf Pixel unter
## der Körpermitte, in der die Rechnung liegt, wie bei den Figuren). Nichts pulsiert schneller als 3 Hz.
func _draw_ring() -> void:
	if not ring.active():
		return
	var color: Color = Interns.get_intern(game.intern_id).get("color", Color.WHITE)
	var at := game.intern_spot + Vector2(0, 12)
	var radius := InternRing.RADIUS
	var running := ring.running()
	var pulse := 0.5 + 0.5 * sin(_clock * (2.5 if running else 5.0))
	rings.draw_circle(at, radius, Color(color, 0.08 + (0.04 * pulse if running else 0.0)))
	var top := -PI / 2.0
	var from := top + TAU * ring.share()
	var hot := RING_HOT if running else Color(RING_HALTED, 0.6 + 0.4 * pulse)
	if from < top + TAU - 0.02:
		rings.draw_arc(at, radius, from, top + TAU, maxi(8, int(96.0 * (1.0 - ring.share()))), hot, RING_WIDTH)
	var hand := Vector2.from_angle(from)
	rings.draw_line(at + hand * (radius - 11.0), at + hand * (radius + 7.0), Color.WHITE, 2.0)
	rings.draw_circle(at + hand * radius, 3.5, Color.WHITE)


## Kante des Kreises und zwölf Striche außen, einer je 7,5 Sekunden (ring_base, einmal gezeichnet): Der Knoten sitzt zu den
## Füßen des Praktikanten, gezeichnet wird um den Ursprung.
func _draw_ring_base() -> void:
	var color: Color = Interns.get_intern(game.intern_id).get("color", Color.WHITE)
	ring_base.draw_arc(Vector2.ZERO, InternRing.RADIUS, 0.0, TAU, 96, Color(color, 0.65), 2.0)
	var ticks := PackedVector2Array()
	for k in 12:
		var tick := Vector2.from_angle(-PI / 2.0 + TAU * k / 12.0)
		ticks.append(tick * (InternRing.RADIUS + 6.0))
		ticks.append(tick * (InternRing.RADIUS + 10.0))
	ring_base.draw_multiline(ticks, Color(color, 0.85), 2.0)


func _draw_marks() -> void:
	if waiting == null:
		return
	var at := waiting.position + Vector2(0, -22.0 + 2.0 * sin(_clock * 4.0))
	if ring.active():
		# Mit Kreis steht die Restzeit über dem Kopf: Sekunden, klein; rot, solange sie steht
		var running := ring.running()
		var text := str(ceili(ring.remaining()))
		var font := Art.bold()
		var size := Art.size(13)
		var where := at + Vector2(-font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 4.0)
		var back := Color(0.05, 0.04, 0.08, 0.95)
		for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			marks.draw_string(font, where + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, back)
		marks.draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, UiTheme.GOLD if running else RING_HALTED)
		return
	# Ein „?“ über dem Kopf, das sacht wippt
	marks.draw_circle(at, 6.0, Color(0.1, 0.12, 0.2, 0.85))
	marks.draw_string(ThemeDB.fallback_font, at + Vector2(-3.5, 4.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.GOLD)
