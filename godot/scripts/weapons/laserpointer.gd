class_name Laserpointer
extends Weapon
## Laserpointer (Jule, Projektmanagerin): ein Dauerstrahl in Blickrichtung, der langsam mitdreht. Der Strahl zeigt immer
## dorthin, wohin Jule zuletzt gelaufen ist (Player.facing), dreht sich aber höchstens mit TURN (mal Tempo) dorthin: Wer
## umkehrt, zieht ihn im Halbkreis durch alles, was neben ihr steht. Er brennt die ersten Finance Bros auf seinem Weg
## (Durchschlag pierce, in der Reihenfolge entlang des Strahls), jeden höchstens einmal je Takt (tick, nie schneller als
## TICK_MIN: Getroffene blitzen höchstens gut dreimal je Sekunde auf); dahinter ist der Strahl verdeckt und endet am letzten,
## den er trifft. Stufen: Schaden, Durchschlag, Länge (Fläche, auch das RAM-Upgrade), Tempo des Mitdrehens, Takt;
## Gegenstände wie sonst (Zweiter Monitor ein Strahl mehr im schmalen Fächer, Admin-Rechte Schaden, Tastatur Takt).
##
## Mit dem Zweiten Monitor wird daraus der Präsentationsmodus: drei Strahlen im weiten Fächer (FAN_WIDE), länger, heißer,
## in Grün.
##
## Gerechnet je Bild über Weapon.swept_hits (eine Abfrage je Strahl, Treffer entlang der Strecke, keine Allokation je
## Bild); gezeichnet je Strahl ein gestrecktes Bild aus items.png (ein Zeichenbefehl je Strahl, bündelt mit dem Punkt am
## Ende), nicht je Gegner.
##
## Online-Koop: Gäste rechnen den Strahl nur fürs Auge (Enemies.hit trifft dort nicht). Die Blickrichtung anderer Figuren
## steht nicht im Spielstand (nur links oder rechts), das Abbild nimmt deshalb die Richtung, in die sich die Figur zuletzt
## bewegt hat (Weapon.look_dir). Kein Zufall aus game.rng, nur Jules Sprüche (_chat).

## Erste Messung (NUC, 02.11.2026): mit Schaden 8 (Stufe 8: 19, Präsentationsmodus 20) 43 % Feierabend, knapp unter Leonie
## (48) und Hendrik (45), der Strahl nur 31 % von Jules Schaden; deshalb etwas mehr Schaden. Das änderte nichts (42 %, der
## Strahl 35 %): Er trifft nach vorn, und wer kreist, hat die Horde oft neben sich. Deshalb in der zweiten Runde ein längerer
## Strahl (170 statt 150 px) und Jule mit 100 statt 95 Leben (docs/balancing.md, „Jule und Svenja“)
const BASE := {"damage": 9.0, "tick": 0.4, "amount": 1, "pierce": 3, "area": 1.0, "speed": 1.0}
const UPGRADES := [{"damage": 4.0}, {"pierce": 2}, {"area": 0.2}, {"damage": 3.0, "speed": 0.3}, {"tick": -0.05, "pierce": 1},
	{"area": 0.2}, {"damage": 6.0, "pierce": 2}]
const EVOLVED := {"damage": 23.0, "tick": 0.3, "amount": 3, "pierce": 10, "area": 1.6, "speed": 1.8}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Strahl", "Strahlen", "beam", "beams", "haz", "haces", "道光束", "道光束", "feixe", "feixes", "光線", "光線"]
## Länge des Strahls (Pixel, mal Fläche) und Trefferradius (halbe Breite, mal Wurzel der Fläche)
const LENGTH := 170.0
const WIDTH := 3.0
## Höchstes Tempo des Mitdrehens (Bogenmaß je Sekunde, mal Tempo): eine Kehrtwende dauert auf Stufe 1 gut 1,5 s
const TURN := 2.0
## Schnellster Takt je Gegner (Sekunden): so oft blitzt ein Getroffener höchstens auf
const TICK_MIN := 0.3
## Abstand der Strahlen im Fächer (Bogenmaß): schmal mit Zweitem Monitor, weit im Präsentationsmodus (rund 30 Grad)
const FAN := 0.16
const FAN_WIDE := 0.52
## Der Strahl beginnt so weit vor der Figur (in der Hand)
const HAND := 7.0
## Was Jule ab und zu sagt
const LINES := ["Kurzer Statusbericht.", "Das ist kritischer Pfad.", "Wir sind voll im Zeitplan.",
	"Ich teile mal kurz meinen Bildschirm."]
## Strahl und Punkt am Ende in items.png (je eine ganze Zelle, 1:1): Höhe des Strahls, halbe Breite des Punkts
const BEAM_HEIGHT := 16.0
const DOT := 8.0

## Richtung des Strahls (der mittlere im Fächer)
var aim := Vector2.RIGHT
## Je Strahl: Anfang und Ende, so wie sie zuletzt gerechnet wurden (verdeckt am letzten Getroffenen)
var starts := PackedVector2Array()
var ends := PackedVector2Array()
var talk := 30.0


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


func _changed() -> void:
	if holder != null and holder.facing.length() > 0.01:
		aim = holder.facing.normalized()


## Wie weit der Strahl reicht (Pixel).
func length() -> float:
	return LENGTH * area()


## Takt je Gegner (Sekunden).
func tick() -> float:
	return maxf(TICK_MIN, float(stats.get("tick", 0.4)) * holder.cooldown)


## Wie schnell er mitdreht (Bogenmaß je Sekunde).
func turn_rate() -> float:
	return TURN * speed()


## Richtung des Strahls k von count (mittig um aim).
func beam_dir(k: int, count: int) -> Vector2:
	var spread := FAN_WIDE if evolved else FAN
	return aim.rotated(spread * (k - (count - 1) * 0.5))


func update(dt: float) -> void:
	# Mitdrehen, höchstens turn_rate
	var want := look_dir()
	var turn := turn_rate() * dt
	aim = aim.rotated(clampf(aim.angle_to(want), -turn, turn)).normalized()
	_burn()
	_chat(dt)
	queue_redraw()


## Je Strahl die ersten pierce Gegner entlang der Strecke treffen (jeden höchstens einmal je Takt über die Sperrzeit von
## Enemies.hit); der Strahl endet am letzten davon, sonst bei voller Länge.
func _burn() -> void:
	var enemies := game.enemies
	var count := maxi(1, amount())
	if starts.size() != count:
		starts.resize(count)
		ends.resize(count)
	var reach := length()
	var radius := WIDTH * sqrt(maxf(0.25, area()))
	var hit_damage := damage()
	# Die Sperrzeit rechnet mit game.time: Rechenzeit aus Rack 42 hier eigens (nie unter TICK_MIN, Codex-Review PR #79)
	var lock := tick()
	if holder.rack_pace and game.overtime_from < 0.0:
		lock = maxf(TICK_MIN, lock / Rack42.PACE)
	var limit := pierce()
	var p := holder.position
	var walls := game.walls
	var walled := walls != null and walls.active()
	for k in count:
		var dir := beam_dir(k, count)
		var from := p + dir * HAND
		var to := from + dir * reach
		# Mauern: Der Strahl endet an Wänden und Blöcken, durch Glas und Gitter geht Licht (Walls.SIGHT)
		if walled:
			var stop := walls.shot_stop(from, to, Walls.SIGHT)
			if stop <= 1.0:
				to = from.lerp(to, stop)
		var found := swept_hits(from, to, radius)
		var end := to
		var used := 0
		for n in found:
			var slot := swept_slots[n]
			# Snackautomaten brennen mit, verdecken aber nicht
			if not (enemies.flags[slot] & EnemyTypes.F_PROP):
				used += 1
			enemies.hit(slot, hit_damage, source, p.x, p.y, 0.0, lock)
			if used >= limit:
				end = from.lerp(to, swept_t[n]) + dir * enemies.radius[slot]
				break
		starts[k] = from
		ends[k] = end


## Ab und zu ein Spruch über Jule. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(35.0, 55.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(1.0, 0.7, 0.72))


func _draw() -> void:
	if starts.is_empty():
		return
	var items := Art.ITEMS
	# Präsentationsmodus in Grün (wie die hellen Präsentationslaser), sonst rot
	var beam := Art.item_rect("laser_g" if evolved else "laser")
	var dot := Art.item_rect("laserdot_g" if evolved else "laserdot")
	for k in starts.size():
		var from := starts[k]
		var span := ends[k] - from
		draw_set_transform(from, span.angle(), Vector2.ONE)
		draw_texture_rect_region(items, Rect2(0.0, -BEAM_HEIGHT * 0.5, span.length(), BEAM_HEIGHT), beam)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for k in starts.size():
		var end := ends[k]
		draw_texture_rect_region(items, Rect2(end.x - DOT, end.y - DOT, DOT * 2.0, DOT * 2.0), dot)
