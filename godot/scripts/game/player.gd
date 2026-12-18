class_name Player
extends Node2D
## Eine Spielfigur: läuft, hat Leben und trägt die Werte aus Figur und Gegenständen. Lage ist die
## Körpermitte, der Lebensbalken sitzt unter den Füßen. Im Koop hat jede Figur eine Nummer und eine
## Farbe; wer umfällt, liegt am Boden, bis ein Kollege lange genug danebensteht.

const BASE_SPEED := 80.0
const RADIUS := 7.0
const BASE_MAGNET := 40.0
const BASE_HP := 100.0
## Endspurt (Characters „sprint“, Rosa): unter diesem Anteil des Lebens läuft die Figur um ihren Wert schneller
const SPRINT_AT := 0.3
## Farben der Figuren im Koop: gold, cyan, rosa, grün
const COLORS := [Color("#ffd35a"), Color("#5fd3ff"), Color("#ff7ad0"), Color("#6fe08a")]

var game: Game
## Nummer der Figur (0 bis 3), ihre Figur aus Characters.LIST und ihre Ausrüstung
var index := 0
var hero: Dictionary
var inventory: Inventory
## Am Boden: läuft und kämpft nicht, bis rescue die Rettungszeit erreicht
var downed := false
var rescue := 0.0
## Kurz unverwundbar nach dem Wiederaufstehen (und nach dem Stop-Loss, InternAura.stop_loss)
var safe_time := 0.0
## Stop-Loss (Ronja): ab dieser Spielzeit kann er wieder auslösen
var stop_loss_ready := 0.0
var rerolls := 2
var sprite: Sprite2D
var hp := BASE_HP
var max_hp := BASE_HP
var recovery := 0.0
var armor := 0.0
var move_mult := 1.0
var might := 1.0
var area := 1.0
var proj_speed := 1.0
var duration := 1.0
var amount := 0
var cooldown := 1.0
var luck := 1.0
var growth := 1.0
var magnet := BASE_MAGNET
## Wie oft die Figur noch wieder aufsteht (Dana, Betriebsrat)
var revivals := 0
## Weiterbildung dieser Figur (Skills, Kennung → Stufe) und Extras aus dieser Runde (Kennung → wie oft)
var skills := {}
var extras := {}
## Welches Extra das Spiel als Nächstes ohne Fenster nimmt (Game.EXTRA_TURN)
var extra_turn := 0
## Wie oft die Figur in dieser Runde wieder aufgestanden ist (Dana, Betriebsrat), für die Erfolge
var revived := 0
## Gemerkte Merge-Requests (MergeFund): eingesammelt, aber noch ohne Paar zum Verschmelzen; höchstens einer je Runde, im Hud ein
## kleines Zeichen neben den Waffen. Online im Abbild aus dem Spielstand (KoopSnapshot).
var merges := 0
## Rechenzeit aus Rack 42 (Rack42.PACE): Die Waffen feuern bis Feierabend schneller (Game.weapon_pace)
var rack_pace := false
## Für die Erfolge: Spielzeit des letzten Treffers (−1: noch keiner) und wenigstes Leben als Anteil
var last_hit := -1.0
var lowest := 1.0
## Wann das wenigste Leben war (Spielzeit, −1: nie getroffen), für den Rückblick am Ende (RecapShow)
var lowest_at := -1.0
## Letzte Laufrichtung (Länge 1) und ob Marius nach links oder rechts schaut
var facing := Vector2.RIGHT
var facing_x := 1.0
var velocity := Vector2.ZERO
var moving := false
var anim := 0.0
var hurt_time := 0.0
var heal_time := 0.0
## Online (im Abbild, aus dem Spielstand): Der Spieler wählt gerade ein Upgrade oder hat das Menü offen; solange
## steuert der Autopilot. Über dem Kopf steht dann eine Sprechblase mit „…“ bzw. dem Pausenzeichen.
var choosing := false
var away := false


func setup(game_: Game, hero_id: String = "marius", index_: int = 0) -> void:
	game = game_
	index = index_
	hero = Characters.get_hero(hero_id)
	sprite = Sprite2D.new()
	sprite.texture = Characters.texture(hero["id"])
	sprite.hframes = 6
	# Körpermitte 12 Pixel über den Füßen; die Füße stehen 2 Pixel über dem unteren Bildrand
	var height := sprite.texture.get_height()
	sprite.offset = Vector2(0, height * 0.5 - (height - 14))
	add_child(sprite)


func update(dt: float, input: Vector2) -> void:
	if downed:
		input = Vector2.ZERO
	if input.length() > 1.0:
		input = input.normalized()
	moving = input.length() > 0.15
	velocity = input * BASE_SPEED * speed_mult() * _drag(position)
	position = moved(position, dt, input)
	if moving:
		facing = input.normalized()
		if absf(input.x) > 0.15:
			facing_x = signf(input.x)
		anim += dt * 9.0
	else:
		anim += dt * 2.0
	if recovery > 0.0 and hp < max_hp and not downed:
		hp = minf(max_hp, hp + recovery * dt)
	hurt_time -= dt
	heal_time -= dt
	safe_time -= dt
	_show()


## Wohin die Figur von from aus mit dieser Eingabe kommt, samt Hindernissen, Meetings (bremsen) und der Leine des
## Vendor Lock-in (Hyperscaler.tether). Online rechnet der Browser damit die eigene Figur voraus und spielt Eingaben
## nach dem Abgleich erneut ab.
func moved(from: Vector2, dt: float, input: Vector2) -> Vector2:
	if downed:
		return from
	if input.length() > 1.0:
		input = input.normalized()
	var to := from + input * BASE_SPEED * speed_mult() * _drag(from) * dt
	if game.bosses != null and game.bosses.hyper != null:
		to = game.bosses.hyper.tether(index, to)
		to = game.bosses.hft.fence(to)
		to = game.bosses.frontier.fence(to)
	# Rack 42: drinnen bleibt die Figur im Raum
	if game.rack != null:
		to = game.rack.fence(to)
		# Sog des Hausmeisters (Singularität, Überstunden)
		to = game.bosses.janitor.pull(to, dt)
	return game.obstacles.push_out(to.x, to.y, RADIUS)


## Tempo samt Endspurt (Characters „sprint“: unter SPRINT_AT Leben schneller; online rechnet das Abbild mit dem Leben aus
## dem Spielstand gleich).
func speed_mult() -> float:
	if hp < max_hp * SPRINT_AT and hero.has("sprint"):
		return move_mult * (1.0 + float(hero["sprint"]))
	return move_mult


## In einem Meeting (Unternehmensberater) läuft die Figur langsamer, ab Ebene 2 auch nach den Kartenregeln (Wasser).
func _drag(at: Vector2) -> float:
	if game.hazards == null:
		return 1.0
	var drag := game.hazards.drag(at)
	if not game.map_rules.is_empty():
		drag *= game.map_drag(at)
	# Ortskundig (Characters „steady“, Ben): nur dieser Anteil der Bremse wirkt; schneller macht es nie
	if drag < 1.0 and hero.has("steady"):
		drag = 1.0 - (1.0 - drag) * (1.0 - float(hero["steady"]))
	return drag


## Im Abbild für Mitspieler: nur Laufbilder und Farben, die Lage kommt vom Server.
func animate(dt: float) -> void:
	anim += dt * (9.0 if moving else 2.0)
	hurt_time -= dt
	heal_time -= dt
	safe_time -= dt
	_show()


func _show() -> void:
	sprite.flip_h = facing_x < 0.0
	sprite.frame = 2 + (int(anim) & 3) if moving else (int(anim) & 1)
	# Am Boden liegt die Figur auf der Seite und ist blass
	sprite.rotation = -PI * 0.5 if downed else 0.0
	if downed:
		sprite.modulate = Color(0.55, 0.55, 0.65, 0.85)
	elif safe_time > 0.0:
		sprite.modulate = Color(1, 1, 1, 0.5 + 0.5 * float(int(safe_time * 10.0) & 1))
	elif hurt_time > 0.0:
		sprite.modulate = Color(1.0, 0.35, 0.35)
	elif heal_time > 0.0:
		sprite.modulate = Color(0.7, 1.4, 0.7)
	else:
		sprite.modulate = Color.WHITE
	queue_redraw()


func _draw() -> void:
	var width := 18.0
	if downed:
		# Fortschritt der Rettung als Ring
		draw_arc(Vector2(0, 2), 15.0, 0.0, TAU, 28, Color(0.05, 0.04, 0.08, 0.6), 3.0)
		draw_arc(Vector2(0, 2), 15.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(rescue / Game.RESCUE_TIME, 0.0, 1.0), 28, color(), 2.0)
		return
	var share := clampf(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(-width * 0.5 - 1.0, 13.0, width + 2.0, 4.0), Color(0.05, 0.04, 0.08))
	var bar := Color("#e0403c") if share < 0.35 else Color("#6fe08a")
	draw_rect(Rect2(-width * 0.5, 14.0, width * share, 2.0), bar)
	# Im Koop ein Dreieck in der Farbe der Figur über dem Kopf
	var top := -float(sprite.texture.get_height()) * 0.5 - 6.0
	if game.players.size() > 1:
		draw_colored_polygon(PackedVector2Array([Vector2(-4, top - 4), Vector2(4, top - 4), Vector2(0, top + 1)]), color())
		draw_polyline(PackedVector2Array([Vector2(-4, top - 4), Vector2(4, top - 4), Vector2(0, top + 1), Vector2(-4, top - 4)]), Color(0.05, 0.04, 0.08), 1.0)
	if choosing or away:
		_draw_bubble(top - 8.0)


## Sprechblase über dem Kopf (online), Pixel für Pixel: beim Wählen drei Punkte, die nacheinander dunkel werden wie
## beim Tippen, im Menü das Pausenzeichen. bottom ist die Unterkante der Blase, das Spitzchen zeigt auf die Figur.
func _draw_bubble(bottom: float) -> void:
	var ink := Color(0.05, 0.04, 0.08)
	var paper := Color("#e8ecf4")
	var box := Rect2(-8.0, bottom - 9.0, 16.0, 9.0)
	draw_rect(box.grow(1.0), ink)
	draw_rect(box, paper)
	for row in 3:
		draw_rect(Rect2(-4.0, bottom + row, 5.0 - row, 1.0), ink)
		draw_rect(Rect2(-3.0, bottom + row, 3.0 - row, 1.0), paper)
	draw_rect(Rect2(-4.0, bottom + 3.0, 2.0, 1.0), ink)
	if away:
		draw_rect(Rect2(-3.0, bottom - 7.0, 2.0, 5.0), ink)
		draw_rect(Rect2(1.0, bottom - 7.0, 2.0, 5.0), ink)
		return
	var lit := (Time.get_ticks_msec() / 260) % 3
	for k in 3:
		draw_rect(Rect2(-6.0 + k * 5.0, bottom - 5.0, 2.0, 2.0), ink if k == lit else UiTheme.MUTED)


func color() -> Color:
	return COLORS[index % COLORS.size()]


## Name der Figur für Anzeigen.
func label() -> String:
	return str(hero.get("name", "Marius"))
