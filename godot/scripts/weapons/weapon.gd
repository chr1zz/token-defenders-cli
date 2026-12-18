class_name Weapon
extends Node2D
## Grundlage aller Waffen: Stufe, Werte je Stufe aus BASE und UPGRADES (UPGRADES[0] gilt ab Stufe
## 2), die Entwicklung mit eigenen Werten, Abklingzeit und die Werte samt Gegenständen der Figur,
## die sie trägt (holder). Jede Waffe ist ein Knoten in Weltkoordinaten, zeichnet sich selbst; Game
## ruft update(dt) auf.

## Teil einer Fusion: mehr Schaden, kürzere Abklingzeit
const FUSION_DAMAGE := 1.25
const FUSION_COOLDOWN := 0.9
## Richtungen beim Zielen auf eine Gruppe (crowd_direction)
const AIM_SECTORS := 16
## Abbild: so weit (Pixel) muss sich eine Figur bewegt haben, damit look_dir ihre neue Richtung nimmt
const LOOK_MOVED := 0.3

## Am Boden unter den Figuren (Firewall, Zwangsupdate) statt darüber
var ground := false
## Steckt in einer Fusion (Fusion)
var fused := false
var game: Game
## Die Figur, die die Waffe trägt
var holder: Player
var id := ""
var level := 1
var source := 0
var evolved := false
var stats := {}
var timer := 0.0
## Ergebnis von swept_hits: belegt sind die ersten swept_count Einträge (Gegnerplatz, Anteil der Strecke beim ersten
## Kontakt). Die Puffer wachsen nur, sie werden nicht je Schritt neu angelegt
var swept_slots := PackedInt32Array()
var swept_t := PackedFloat32Array()
var swept_count := 0
## Für look_dir im Abbild: wo die Figur zuletzt stand und wohin sie sich zuletzt bewegt hat
var _seen_at := Vector2.INF
var _seen_dir := Vector2.RIGHT


func get_base() -> Dictionary:
	return {}


func get_upgrades() -> Array:
	return []


func get_evolved() -> Dictionary:
	return {}


func max_level() -> int:
	return get_upgrades().size() + 1


func setup(game_: Game, id_: String, source_: int, holder_: Player) -> void:
	game = game_
	holder = holder_
	id = id_
	source = source_
	stats = stats_at(1)
	_changed()


func stats_at(at_level: int) -> Dictionary:
	var result := get_base().duplicate()
	var ups := get_upgrades()
	for k in mini(at_level - 1, ups.size()):
		var delta: Dictionary = ups[k]
		for key in delta:
			result[key] = result.get(key, 0) + delta[key]
	return result


func level_up() -> void:
	level += 1
	stats = stats_at(level)
	_changed()


func evolve() -> void:
	evolved = true
	stats = get_evolved().duplicate()
	_changed()


func display_id() -> String:
	return Items.WEAPONS[id]["evolution"] if evolved else id


func display_name() -> String:
	return Lang.t(Items.EVOLUTIONS[display_id()]["name"] if evolved else Items.WEAPONS[id]["name"])


func icon_name() -> String:
	return display_id()


## Schaden, den die Waffe in dieser Runde gemacht hat.
func total_damage() -> float:
	return game.damage_by[source] if source >= 0 else 0.0


## Ausgebaut: höchste Stufe oder entwickelt.
func complete() -> bool:
	return evolved or level >= max_level()


## Wird nach Aufbau, Stufe und Entwicklung aufgerufen
func _changed() -> void:
	pass


func update(_dt: float) -> void:
	pass


# Werte samt Gegenständen der Figur

func damage() -> float:
	return float(stats["damage"]) * holder.might * (FUSION_DAMAGE if fused else 1.0)


func cooldown() -> float:
	return maxf(0.05, float(stats.get("cooldown", 1.0)) * holder.cooldown * (FUSION_COOLDOWN if fused else 1.0))


func area() -> float:
	return float(stats.get("area", 1.0)) * holder.area


func amount() -> int:
	return int(stats.get("amount", 1)) + holder.amount


func duration() -> float:
	return float(stats.get("duration", 1.0)) * holder.duration


func speed() -> float:
	return float(stats.get("speed", 1.0)) * holder.proj_speed


func knock() -> float:
	return float(stats.get("knock", 0.0))


func pierce() -> int:
	return int(stats.get("pierce", 1))


## Richtung zur dichtesten Gruppe Finance Bros im Umkreis reach um die Figur (Snackautomaten zählen nicht), für Waffen,
## die am Handy ohne Zielen treffen sollen (Namensschild, Tacker): Jeder Gegner zählt in seiner Richtung (AIM_SECTORS)
## mit 1 + near × (1 − Abstand / reach), nähere also mehr; die beiden Nachbarrichtungen zählen halb mit. Die Richtung
## mit dem höchsten Wert zeigt auf den Schwerpunkt der Gegner darin und daneben. Ohne Gegner im Umkreis Vector2.ZERO.
## Über das Raster der Gegner (gibt es auch im Abbild, Enemies.replica_frame) und ohne Zufall: Online zielen Server und
## Gast mit denselben Regeln, und der Zufall der Runde bleibt, wie er ist. Mit Mauern zählt nur, wer frei zu treffen ist
## (die Würfe enden an Wänden, Walls.SHOT). Mit shifted zählen beim Reality Shift (Metaverse) nur Gegner der eigenen Ebene
## (Stechuhr: die anderen friert und trifft der Stempel nicht, Review PR #63).
func crowd_direction(reach: float, near: float, shifted: bool = false) -> Vector2:
	var enemies := game.enemies
	var p := holder.position
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer() if shifted else -1
	# Auch über das Raster der Gegner hinaus (breite Fenster, Enemies.query_circle_wide)
	var found := enemies.query_circle_wide(p.x, p.y, reach, false)
	if found.is_empty():
		return Vector2.ZERO
	var weight := PackedFloat32Array()
	var sum_x := PackedFloat32Array()
	var sum_y := PackedFloat32Array()
	weight.resize(AIM_SECTORS)
	sum_x.resize(AIM_SECTORS)
	sum_y.resize(AIM_SECTORS)
	weight.fill(0.0)
	sum_x.fill(0.0)
	sum_y.fill(0.0)
	for slot in found:
		var ox := enemies.px[slot] - p.x
		var oy := enemies.py[slot] - p.y
		var d := sqrt(ox * ox + oy * oy)
		# Steht einer genau auf der Figur, hat er keine Richtung
		if d < 0.5 or (layer >= 0 and enemies.phased(slot, layer)):
			continue
		if walled and not walls.clear(p, Vector2(enemies.px[slot], enemies.py[slot]), Walls.SHOT):
			continue
		var w := 1.0 + near * (1.0 - minf(1.0, d / reach))
		var s := posmod(roundi(atan2(oy, ox) / TAU * AIM_SECTORS), AIM_SECTORS)
		weight[s] += w
		sum_x[s] += ox / d * w
		sum_y[s] += oy / d * w
	var best := -1
	var best_score := 0.0
	for s in AIM_SECTORS:
		var score := weight[s] + 0.5 * (weight[(s + 1) % AIM_SECTORS] + weight[(s + AIM_SECTORS - 1) % AIM_SECTORS])
		if score > best_score:
			best_score = score
			best = s
	if best < 0:
		return Vector2.ZERO
	var left := (best + AIM_SECTORS - 1) % AIM_SECTORS
	var right := (best + 1) % AIM_SECTORS
	var toward := Vector2(sum_x[best] + 0.5 * (sum_x[left] + sum_x[right]), sum_y[best] + 0.5 * (sum_y[left] + sum_y[right]))
	if toward.length() < 0.001:
		return Vector2.from_angle(TAU * best / AIM_SECTORS)
	return toward.normalized()


## Metaverse (WrapRule, Torus): das Abbild von p, das der Bildmitte am nächsten liegt; dort stehen die Gegner
## (WrapRule.apply), und dort wird gezeichnet. Für Lagen, die eine Waffe sich merkt (Ursprung, Köpfe, Spur): Läuft die Figur
## durchs Portal, springt die Bildmitte, die gemerkte Lage aber nicht. Ohne Torus p selbst; in und um Rack 42 auch (Game.fold).
func near_view(p: Vector2) -> Vector2:
	return p if game.wrap == null else game.fold(p, game.view_center())


## Blickrichtung der Figur (Player.facing, wohin sie zuletzt gelaufen ist) für Waffen, die nach ihr zeigen (Laserpointer,
## Reihen des Kanban-Boards). Im Abbild (Online-Koop) steht die Blickrichtung anderer Figuren nicht im Spielstand (nur links
## oder rechts): dort die Richtung, in die sich die Figur zuletzt um mehr als LOOK_MOVED bewegt hat. Jedes Bild aufrufen,
## sonst verpasst das Abbild Bewegungen.
func look_dir() -> Vector2:
	if not game.replica:
		return holder.facing.normalized() if holder.facing.length() > 0.01 else Vector2.RIGHT
	var p := holder.position
	if _seen_at != Vector2.INF and p.distance_to(_seen_at) > LOOK_MOVED:
		_seen_dir = (p - _seen_at).normalized()
		_seen_at = p
	elif _seen_at == Vector2.INF:
		_seen_at = p
	return _seen_dir


## Gegner (auch Snackautomaten, wie bei Projectiles), deren Körper ein Geschoss mit Radius r auf seiner Strecke von from nach
## to berührt, in der Reihenfolge des ersten Kontakts. So überspringt ein schnelles Geschoss niemanden, der zwischen zwei
## Schritten lag (Namensschild, Tacker). Eine Abfrage je Strecke (Kreis um ihre Mitte), dann der erste Punkt der Strecke im
## um r erweiterten Körper (Anteil der Strecke, 0, wenn es schon am Anfang berührt). Liefert die Zahl der Treffer; Plätze und
## Anteile stehen in swept_slots und swept_t (gelten bis zum nächsten Aufruf). Mit wide auch über das Raster der Gegner
## hinaus (Enemies.query_circle_wide), für Geschosse, die bis an die Kante eines breiten Bilds fliegen (Stressball).
func swept_hits(from: Vector2, to: Vector2, r: float, wide: bool = false) -> int:
	var enemies := game.enemies
	var path := to - from
	var length2 := path.length_squared()
	var mid := (from + to) * 0.5
	var reach := sqrt(length2) * 0.5 + r
	var found := enemies.query_circle_wide(mid.x, mid.y, reach) if wide else enemies.query_circle(mid.x, mid.y, reach)
	swept_count = 0
	for slot in found:
		var fx := from.x - enemies.px[slot]
		var fy := from.y - enemies.py[slot]
		var touch := r + enemies.radius[slot]
		var outside := fx * fx + fy * fy - touch * touch
		var t := 0.0
		if outside > 0.0:
			# Erster Schnitt der Strecke mit dem Kreis: |f + path·t|² = touch², kleinere Lösung in [0, 1]
			if length2 < 0.0001:
				continue
			var half_b := fx * path.x + fy * path.y
			var disc := half_b * half_b - length2 * outside
			if disc < 0.0:
				continue
			t = (-half_b - sqrt(disc)) / length2
			if t < 0.0 or t > 1.0:
				continue
		if swept_count == swept_slots.size():
			swept_slots.resize(swept_count + 8)
			swept_t.resize(swept_count + 8)
		# Einsortieren nach t (meist nur eine Handvoll)
		var at := swept_count
		while at > 0 and swept_t[at - 1] > t:
			swept_t[at] = swept_t[at - 1]
			swept_slots[at] = swept_slots[at - 1]
			at -= 1
		swept_t[at] = t
		swept_slots[at] = slot
		swept_count += 1
	return swept_count


## Für Waffen, bei denen duration ein Faktor ist (Grund 1.0, wie lange etwas wirkt, Stechuhr und Toner-Spur): dieselben
## Änderungen, die Wirkdauer aber als Anteil („+25 % Wirkdauer“) statt in Sekunden.
static func duration_as_share(delta: Dictionary) -> Dictionary:
	var result := {}
	for key in delta:
		result["linger" if key == "duration" else key] = delta[key]
	return result


## Text für einen Stufenaufstieg aus den Änderungen, etwa „+1 Hieb, +5 Schaden“ (Trenner aus Lang.list_separator). words sind
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch, Chinesisch (dort meist dasselbe Wort), Portugiesisch und Japanisch.
static func describe_delta(delta: Dictionary, words: Array) -> String:
	var parts: PackedStringArray = []
	for key in delta:
		var value: float = delta[key]
		match key:
			"damage":
				parts.append(Lang.t("+%s Schaden") % Fmt.num(value))
			"area":
				parts.append(Lang.t("+%d %% Fläche") % roundi(value * 100.0))
			"amount":
				var offset: int = {"en": 2, "es": 4, "zh": 6, "pt": 8, "ja": 10}.get(Lang.current, 0)
				var word: String = words[offset] if int(value) == 1 else words[offset + 1]
				# Japanisch wie alle anderen Werte dort: erst das Wort, dann die Zahl („光線+1“, wie „貫通+1“)
				parts.append("%s+%d" % [word, int(value)] if Lang.current == "ja" else "+%d %s" % [int(value), word])
			"pierce":
				parts.append(Lang.t("+%d Durchschlag") % int(value))
			"cooldown":
				parts.append(Lang.t("−%s s Abklingzeit") % Fmt.num(-value))
			"speed":
				parts.append(Lang.t("+%d %% Tempo") % roundi(value * 100.0))
			"duration":
				parts.append(Lang.t("+%s s Dauer") % Fmt.num(value))
			"linger":
				parts.append(Lang.t("+%d %% Wirkdauer") % roundi(value * 100.0))
			"tick":
				parts.append(Lang.t("%s s schnellerer Takt") % Fmt.num(-value))
			"knock":
				parts.append(Lang.t("mehr Rückstoß"))
			"share":
				parts.append(Lang.t("+%d %% vom Wert je Takt") % roundi(value * 100.0))
			"bonus":
				parts.append(Lang.t("+%d %% Schaden gegen Kompromittierte") % roundi(value * 100.0))
			"hype":
				parts.append(Lang.t("−%d Erledigte je Waggon") % roundi(-value))
			"cap":
				parts.append(Lang.t("+%d gleichzeitig abgeworben") % roundi(value))
	return Lang.list_separator().join(parts)
