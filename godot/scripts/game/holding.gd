class_name Holding
extends RefCounted
## Die Holding, Endboss der Steueroase um 17 Uhr (Kartenbaum, Ebene 2; docs/konzept-steueroase.md): ein Kampf in
## Schachteln wie eine Matrjoschka, drei Körper nacheinander (BODIES), jeder ein eigener Gegner mit eigenem Leben. Platzt
## einer, meldet er den nächsten mit Bosses.hold_duty an, der springt BURST_TIME später heraus und kommt mit
## Bosses.join_duty in den Pflichttermin; Feierabend ist erst, wenn der dritte fällt (nur er zählt als erledigt, Game.on_kill
## über „downed_as“). Gehört zu Bosses (holding) wie Whale und CeoLeder; Bosses verteilt nur.
##
## 1. Die Holding: ein großer Tresor auf Rädern (nimmt selbst keinen Schaden) spielt Hütchenspiel mit einem Geldsack
##    zwischen BOXES Briefkästen (Sorte MAILBOX, Geräte: zählen nicht, berühren nicht). Getroffen wird nur der Kasten mit
##    dem Sack: Sein Schaden geht an die Holding (update), die anderen sagen „Leer!“. Geldwäsche (BossPhases „launder“):
##    Der Sack wandert sichtbar zu einem anderen Kasten, die Bahn steht LAUNDER_WARN vorher grün gestrichelt am Boden; wer
##    darin steht, wenn der Sack vorbeikommt, verliert Tokens (LAUNDER_SHARE der nächsten Stufe) und etwas Leben
##    (Game.Hurt.LAUNDER). Der Tresor rollt derweil zum Ziel, sonst langsam auf die Figur zu.
## 2. Die Briefkastenfirma (wenn die Holding platzt): kleiner, teleportiert zwischen den Briefkästen (BossPhases
##    „teleport“: das Ziel ist vorher markiert, Bosses.MARK_STRIKE schlägt dort ein, wenn sie ankommt), wirft Kontoauszüge
##    im Fächer (Hazards.STATEMENT, Game.Hurt.SHOT wie die Kurszettel) und ruft Strohmänner.
## 3. Der wirtschaftlich Berechtigte: ein kleiner, schneller Mann mit Zigarre, der flieht (bleibt im Bild, macht ab und
##    zu eine Zigarrenpause); wer ihn berührt, stellt ihn (CATCH_DAMAGE). Entkommt er nicht in GIVE_UP Sekunden, gibt er
##    auf (Selbstanzeige: Er fällt mit Beute, die Runde läuft sich nicht tot).
## Betriebsprüfung (alle Phasen): AUDIT_FIRST nach dem Auftritt und dann alle AUDIT_EVERY Sekunden steht eine
## Steuerfahnderin neben dem Boss und markiert ihn AUDIT_TIME lang (grüner Ring, Prüfsiegel, Hud grün): In dieser Zeit
## nimmt er AUDIT_DAMAGE-fachen Schaden. Gezählt wird, wie viel des Schadens an der Holding in Prüfungen fiel (Zähler
## „audit_share“ in Prozent, Erfolg „Betriebsprüfung bestanden“). Abgang: „Wir sind nur ein Briefkasten. Fragen Sie die
## Muttergesellschaft.“
##
## Altlast im Handelssaal (Ebene 3, Maps.LEGACY_BODY): Dort kommt um 16 Uhr gleich die Briefkastenfirma, allein („alone“):
## Sie stellt beim ersten Schritt eigene Briefkästen auf (für den Teleport, ohne Sack), fällt beim tödlichen Treffer wirklich
## (kein Platzen, kein Berechtigter) und räumt dann die Kästen ab; als „Die Holding“ zählt sie nicht.
##
## Bots: target (über Bosses.duty_target) zum Kasten mit dem Sack, zur Briefkastenfirma, dem Fliehenden hinterher;
## blocks und danger zeigen die Bahn der Geldwäsche (Einschläge und Würfe kennen sie schon). Online gehen Kästen, Sack,
## Bahn, Prüfung und Teleportziele mit dem Spielstand (encode/decode); die Rundenstatistik sieht die Bahn über threats.

## Die drei Schachteln in ihrer Reihenfolge
const BODIES := [EnemyTypes.HOLDING, EnemyTypes.SHELL_CO, EnemyTypes.OWNER]
## So lange nach dem Platzen springt die nächste Schachtel heraus; so viele Tokens fliegen dabei heraus und ihr Wert
const BURST_TIME := 1.6
const BURST_TOKENS := 10
const BURST_VALUE := 12.0
## Briefkästen: Zahl, Abstand zur Mitte (halbe Breite und Höhe des Rechtecks), Platz um Hindernisse
const BOXES := 4
const BOX_SPREAD := Vector2(130.0, 78.0)
const BOX_CLEAR := 16.0
## So weit diesseits der Flutlinie stehen sie (Steueroase); entfernt sich die Figur weiter als RELOCATE_FAR von ihrer
## Mitte, ziehen sie nach RELOCATE_TIME zu ihr um („Sitzverlegung“, sonst zöge sich der Kampf ohne Ende hin)
const BOX_DRY := 24.0
const RELOCATE_FAR := 260.0
const RELOCATE_TIME := 3.0
## Abschreibung (Waffe): Anteil am vollen Leben der Schachteln, von dem sie ihren Anteil nimmt (wie beim Krypto-Wal; die
## Schachteln haben wenig Leben, damit der Kampf auch ohne Abschreibung zu schaffen ist, mit ihr aber nicht zu kurz wird)
const WRITE_OFF := 0.2
## Geldwäsche: Ankündigung, Tempo des Sacks, halbe Breite der Bahn, Anteil der nächsten Stufe, der verloren geht,
## Schaden (mal Spawner.power_scale)
const LAUNDER_WARN := 1.2
const LAUNDER_SPEED := 150.0
const LAUNDER_WIDTH := 12.0
const LAUNDER_SHARE := 0.2
const LAUNDER_DAMAGE := 6.0
## So oft höchstens „Leer!“ über einem Kasten ohne Sack
const EMPTY_NOTE := 1.4
## Briefkastenfirma: Schaden beim Ankommen (mal Phase und power_scale), Würfe im Fächer (Zahl, Öffnung, Tempo, Flugzeit,
## Schaden, Ausholen), Strohmänner je Ruf (höchstens Offshore.STRAW_MAX im Feld), so nahe an der Figur landet sie nicht
const HOP_DAMAGE := 16.0
const HOP_NEAR := 60.0
const FAN := 5
const FAN_SPREAD := 0.55
const FAN_SPEED := 115.0
const FAN_LIFE := 2.4
const FAN_DAMAGE := 9.0
const THROW_WARN := 0.5
const STRAW := 3
## Der wirtschaftlich Berechtigte: Fluchttempo, Rand zum Bild, wie weit weg er sich Zeit lässt, Pausen (alle, so lange),
## Aufgabe nach so vielen Sekunden, Stellen (Anteil am vollen Leben je Berührung, Abstand der Treffer)
const FLEE_SPEED := 72.0
const FLEE_EDGE := 44.0
const FLEE_FAR := 210.0
const REST_EVERY := 9.0
const REST_TIME := 2.2
const GIVE_UP := 60.0
const CATCH_DAMAGE := 0.05
const CATCH_GAP := 0.6
## Betriebsprüfung: erste nach dem Auftritt, dann alle, so lange, so viel mehr Schaden
const AUDIT_FIRST := 15.0
const AUDIT_EVERY := 40.0
const AUDIT_TIME := 6.0
const AUDIT_DAMAGE := 2.0
## Bots: Rand um die Bahn, Gefahr in danger, so nahe gehen sie an den Kasten mit dem Sack
const BOT_MARGIN := 8.0
const LAUNDER_DANGER := 7.0
const BOX_NEAR := 70.0
## Zeile der Steuerfahnderin im Gegner-Atlas (tools/sprites.py, FAHNDERIN; sie ist kein Gegner, nur ein Bild)
const AUDITOR_ROW := 22
## Spielstand
const NOBODY := 0xFFFF
## Der wirtschaftlich Berechtigte im Gedränge (Wunsch von chrizz, 27.10.2026; rein optisch): kräftiges Pink für Umriss,
## Ring am Boden, Pfeil über dem Kopf, Pfeil am Bildrand und Punkt auf der Minimap. Alles pulsiert langsam (OWNER_PULSE Hz,
## unter 3 Hz), nichts flackert hart. Der Pfeil am Rand steht so weit innen, wenn er außerhalb des Bildes ist.
const OWNER_MARK := Color("#ff3fd4")
const OWNER_PULSE := 1.5
const EDGE_INSET := 30.0
## Umriss um das Bild des Berechtigten (Shader auf seinem Sprite; Enemies._dress nimmt ihn beim nächsten Gegner wieder ab)
const OUTLINE_SHADER := """
shader_type canvas_item;
uniform vec4 mark : source_color;
void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float near = 0.0;
	float far = 0.0;
	vec2 px = TEXTURE_PIXEL_SIZE;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			near = max(near, texture(TEXTURE, UV + vec2(float(x), float(y)) * px).a);
		}
	}
	far = max(max(texture(TEXTURE, UV + vec2(2.0, 0.0) * px).a, texture(TEXTURE, UV - vec2(2.0, 0.0) * px).a),
		max(texture(TEXTURE, UV + vec2(0.0, 2.0) * px).a, texture(TEXTURE, UV - vec2(0.0, 2.0) * px).a));
	float beat = 0.75 + 0.25 * sin(TIME * 6.2831853 * 1.5);
	vec4 ring = vec4(mark.rgb, max(near, far * 0.55) * beat);
	COLOR = own.a > 0.5 ? own * COLOR : ring;
}
"""
static var _outline: ShaderMaterial

var bosses: Bosses
var game: Game
## Briefkästen als [Platz, Nummer (Enemies.serial)]
var boxes: Array = []
## In welchem Kasten der Sack steckt (−1: unterwegs oder ohne)
var bag := -1
## Wie lange die Figuren schon weit weg von den Briefkästen sind
var far_time := 0.0
## Geldwäsche unterwegs: [von, nach (Kästen), Alter, getroffene Figuren, Nummer]; leer ohne
var move: Array = []
## Nächste Schachtel: [Restzeit, Sorte, x, y, Leben (Faktor)]
var pending: Array = []
## Sekunden seit dem Auftritt der Holding (−1: kein Kampf), Takt der Prüfung, Restzeit der laufenden Prüfung, wen sie
## markiert (Platz), wo die Steuerfahnderin steht
var fight := -1.0
var audit_clock := 0.0
var audit_left := 0.0
var audit_slot := -1
var audit_at := Vector2.ZERO
## Schaden an der Holding (alle Schachteln), davon in Prüfungen; Leben des laufenden Körpers im letzten Schritt
var damage_total := 0.0
var damage_audit := 0.0
var _last_slot := -1
var _last_hp := 0.0
## Laufende Nummer für die Gefahren der Rundenstatistik
var serial := 0
## Leben der Schachteln (Faktor wie Spawner.boss_scale × DUTY_HP), von der ersten übernommen
var scale := 1.0
## Wann zuletzt „Leer!“ kam
var _empty_note := 0.0
## Einmal je Kampf die Hinweise
var told_bag := false
var told_audit := false
## Im Abbild vom Server
var replica := {}


func _init(bosses_: Bosses) -> void:
	bosses = bosses_
	game = bosses_.game


## Eine Schachtel oder ein Briefkasten kommt (Bosses.register; die Phasen startet Bosses über „plan“).
func register(slot: int, info: Dictionary) -> void:
	var kind := int(info["kind"])
	if kind == EnemyTypes.MAILBOX:
		info["box"] = true
		info["home"] = Vector2(game.enemies.px[slot], game.enemies.py[slot])
		return
	info["holding"] = BODIES.find(kind)
	match kind:
		EnemyTypes.HOLDING:
			info["placed"] = false
			scale = game.enemies.hp_max[slot] / maxf(1.0, float(EnemyTypes.TYPES[kind]["hp"]) * game.toughness)
			if fight < 0.0:
				fight = 0.0
				audit_clock = AUDIT_FIRST
				damage_total = 0.0
				damage_audit = 0.0
		EnemyTypes.SHELL_CO:
			info["throw"] = 0.0
			info["hop"] = []
			# Kommt sie ohne laufenden Kampf, ist sie eine Altlast der Ebene 3 (Handelssaal): allein, eigene Kästen
			if fight < 0.0:
				info["alone"] = true
				info["placed"] = false
				scale = game.enemies.hp_max[slot] / maxf(1.0, float(EnemyTypes.TYPES[kind]["hp"]) * game.toughness)
				fight = 0.0
				audit_clock = AUDIT_FIRST
				damage_total = 0.0
				damage_audit = 0.0
		EnemyTypes.OWNER:
			info["since"] = 0.0
			info["rest"] = REST_EVERY
			info["resting"] = 0.0
			info["catch"] = 0.0
			info["told"] = false


## Index der Schachtel (0 bis 2) auf diesem Platz, −1 für alles andere.
func body_index(slot: int) -> int:
	if slot < 0 or slot >= Enemies.CAP:
		return -1
	return BODIES.find(game.enemies.kind[slot])


## Gehört der Platz zur Holding (Schachtel oder Briefkasten)?
func owns(slot: int) -> bool:
	var kind := game.enemies.kind[slot]
	return kind in BODIES or kind == EnemyTypes.MAILBOX


# ---------------------------------------------------------------------------
# Die drei Schachteln

## Die Holding: stellt beim ersten Schritt die Briefkästen auf, rollt bei der Geldwäsche zum Ziel, sonst langsam heran.
func step_safe(slot: int, info: Dictionary, _dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if not bool(info["placed"]):
		# Erst aufgestellt, wenn Briefkästen stehen: Ist das Gegnerfeld voll, gibt es sonst nie ein verwundbares Ziel (der
		# Tresor nimmt selbst keinen Schaden); so versucht es der nächste Schritt noch einmal (Befund von Codex)
		_place_boxes(game.nearest_player(at).position)
		info["placed"] = not boxes.is_empty()
	if not move.is_empty():
		var to := _box_at(int(move[1]))
		bosses.walk(slot, to + Vector2(0.0, 26.0), e.speed[slot] * 1.6)
		return
	bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


## Vier Briefkästen im Rechteck um center, nicht in Hindernissen; der Sack steckt im ersten.
func _place_boxes(center: Vector2) -> void:
	var e := game.enemies
	for entry in boxes:
		if e.is_alive(int(entry[0])) and e.serial[int(entry[0])] == int(entry[1]):
			game.effects.poof(e.px[int(entry[0])], e.py[int(entry[0])])
			e.remove(int(entry[0]))
			bosses.state.erase(int(entry[0]))
	boxes.clear()
	move.clear()
	far_time = 0.0
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for k in BOXES:
		var spot: Vector2 = center + corners[k] * BOX_SPREAD
		var found := false
		# An Land, das auch bei Flut trocken bleibt (sonst meiden die Bots den Kasten und Menschen ertrinken fast), und
		# nicht in Hindernissen; notfalls ein Stück zur Inselmitte
		for inward in [0.0, 0.3, 0.6]:
			for stretch in [1.0, 0.8, 1.2, 0.6]:
				var probe: Vector2 = center + corners[k] * BOX_SPREAD * stretch
				if game.tide != null:
					probe = probe.lerp(TideRule.island_of(probe), inward)
					if TideRule.shore(probe.x, probe.y, game.tide.octagon) > -(TideRule.DEPTH + BOX_DRY):
						continue
				if not (game.obstacles.active() and game.obstacles.blocked(probe.x, probe.y, BOX_CLEAR)):
					spot = probe
					found = true
					break
			if found:
				break
		var slot := e.spawn(EnemyTypes.MAILBOX, spot.x, spot.y, 1.0)
		if slot >= 0:
			boxes.append([slot, e.serial[slot]])
			game.effects.poof(e.px[slot], e.py[slot])
	# Kein Sack für die Briefkastenfirma als Altlast (sie braucht die Kästen nur zum Springen)
	var body := current()
	var with_bag := body < 0 or not (bosses.state.get(body, BossPhases.NONE) as Dictionary).has("alone")
	bag = 0 if not boxes.is_empty() and with_bag else -1
	if boxes.is_empty():
		return
	Sfx.play("teleport", 0.8)
	if with_bag and not told_bag:
		told_bag = true
		game.announce(Lang.t("Hütchenspiel! Nur der Briefkasten mit dem Geldsack nimmt Schaden."))


## Ein Briefkasten steht fest: Was ihn im Gedränge verschoben hat, wird zurückgesetzt.
func pin_box(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var home: Vector2 = info["home"]
	e.px[slot] = home.x
	e.py[slot] = home.y
	e.kx[slot] = 0.0
	e.ky[slot] = 0.0
	e.steer_x[slot] = 0.0
	e.steer_y[slot] = 0.0


## Briefkastenfirma: läuft heran; beim Ausholen steht sie und wirft danach; ein angekündigter Teleport kommt pünktlich an.
func step_shell(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	if info.has("alone") and not bool(info["placed"]):
		# Altlast: eigene Briefkästen für den Teleport, ohne Sack (sie nimmt selbst Schaden)
		_place_boxes(game.nearest_player(at).position)
		info["placed"] = not boxes.is_empty()
	var hop: Array = info["hop"]
	if not hop.is_empty():
		hop[1] = float(hop[1]) + dt
		bosses.walk(slot, at, 0.0)
		if float(hop[1]) >= Bosses.STRIKE_WARN:
			info["hop"] = []
			_teleport(slot, int(hop[0]), _hop_target(hop))
		return
	if float(info["throw"]) > 0.0:
		info["throw"] = float(info["throw"]) - dt
		bosses.walk(slot, at, 0.0)
		if float(info["throw"]) <= 0.0:
			e.act[slot] = Tactics.CHASE
			_fan(slot, info)
		return
	bosses.walk(slot, game.nearest_player(at).position, e.speed[slot])


## Der wirtschaftlich Berechtigte: flieht vor der nächsten Figur, bleibt im Bild (am Rand entlang statt hinaus), ruht ab
## und zu; wer ihn berührt, stellt ihn; nach GIVE_UP Sekunden gibt er auf.
func step_owner(slot: int, info: Dictionary, dt: float) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	info["since"] = float(info["since"]) + dt
	if not bool(info["told"]):
		info["told"] = true
		game.announce(Lang.t("Der wirtschaftlich Berechtigte flieht: Stell ihn! In %d s gibt er auf.") % roundi(GIVE_UP))
	if float(info["since"]) >= GIVE_UP:
		_surrender(slot)
		return
	var prey := game.nearest_player(at)
	# Gestellt: Berührung kostet ihn einen Anteil seines Lebens
	info["catch"] = maxf(0.0, float(info["catch"]) - dt)
	if float(info["catch"]) <= 0.0:
		for figure in game.players:
			if not figure.downed and figure.position.distance_to(at) <= e.radius[slot] + Player.RADIUS + 4.0:
				info["catch"] = CATCH_GAP
				game.effects.text(at.x - 22.0, at.y - 40.0, Lang.t("Gestellt!"), Color("#8fe8a0"))
				e.hit(slot, e.hp_max[slot] * CATCH_DAMAGE, Game.SPECIAL_SOURCE, figure.position.x, figure.position.y, 0.0, 0.0)
				if not e.is_alive(slot):
					return
				break
	if float(info["resting"]) > 0.0:
		info["resting"] = float(info["resting"]) - dt
		bosses.walk(slot, at, 0.0)
		return
	info["rest"] = float(info["rest"]) - dt
	if float(info["rest"]) <= 0.0:
		info["rest"] = REST_EVERY
		info["resting"] = REST_TIME
		bosses.say(slot, "owner_rest")
		return
	var away := at - prey.position
	var dir := away.normalized() if away.length() > 1.0 else Vector2.RIGHT
	var seen := game.seen_rect().grow(-FLEE_EDGE)
	if not seen.has_point(at + dir * 40.0):
		# Am Rand: seitlich weiter, in die Richtung, die im Bild bleibt und am meisten Abstand bringt; sonst zur Mitte
		var best := (seen.get_center() - at).normalized()
		var best_score := -INF
		for side in [dir.orthogonal(), -dir.orthogonal(), (dir.orthogonal() + dir).normalized(), (dir - dir.orthogonal()).normalized()]:
			var ahead: Vector2 = at + side * 40.0
			if seen.has_point(ahead):
				var score: float = ahead.distance_to(prey.position)
				if score > best_score:
					best_score = score
					best = side
		dir = best
	var speed := e.speed[slot] * (0.55 if away.length() > FLEE_FAR else 1.0)
	bosses.walk(slot, at + dir * 60.0, speed)


## Er gibt auf (Selbstanzeige): fällt mit allem, was dazugehört.
func _surrender(slot: int) -> void:
	var e := game.enemies
	game.announce(Lang.t("Selbstanzeige! Der wirtschaftlich Berechtigte gibt auf."), true)
	game.counters["surrendered"] = 1
	e.hp[slot] = 0.0
	e.kill(slot)


## Platzt eine Schachtel (Leben bei 0, über spare oder den Schaden am Kasten): Sie geht ohne Beute vom Feld, ein paar
## Tokens fliegen heraus, und die nächste kommt BURST_TIME später an derselben Stelle (vorher angemeldet).
func _burst(slot: int) -> void:
	var e := game.enemies
	var index := body_index(slot)
	if index < 0 or index + 1 >= BODIES.size():
		return
	var at := Vector2(e.px[slot], e.py[slot])
	_count_rest(slot)
	bosses.hold_duty()
	pending.append([BURST_TIME, int(BODIES[index + 1]), at.x, at.y])
	for k in BURST_TOKENS:
		game.pickups.spawn_token(at.x + game.rng.randf_range(-30.0, 30.0), at.y + game.rng.randf_range(-24.0, 24.0), BURST_VALUE)
	game.effects.poof(at.x, at.y)
	game.effects.poof(at.x - 14.0, at.y + 6.0)
	game.effects.poof(at.x + 14.0, at.y - 6.0)
	bosses.marks.append([at.x, at.y, 0.0, Bosses.MARK_BURST])
	game.shake = maxf(game.shake, 0.45)
	game.flash(Color(1.0, 0.85, 0.4, 0.35))
	Sfx.play("tresor")
	if index == 0:
		game.announce(Lang.t("Die Holding platzt! Heraus springt die Briefkastenfirma."), true)
		move.clear()
		bag = -1
	else:
		game.announce(Lang.t("Die Briefkastenfirma ist leer! Darin: der wirtschaftlich Berechtigte."), true)
		_clear_boxes()
	e.remove(slot)
	bosses.state.erase(slot)


## Was eine Schachtel beim Fallen noch an Leben hatte (seit dem letzten Schritt), zählt als Schaden an der Holding.
func _count_rest(slot: int) -> void:
	if _last_slot != slot:
		return
	damage_total += maxf(0.0, _last_hp)
	if audit_left > 0.0:
		damage_audit += maxf(0.0, _last_hp)
	_last_slot = -1


## Die Briefkästen verschwinden (dritte Schachtel, Feierabend).
func _clear_boxes() -> void:
	var e := game.enemies
	for entry in boxes:
		var slot := int(entry[0])
		if e.is_alive(slot) and e.serial[slot] == int(entry[1]):
			game.effects.poof(e.px[slot], e.py[slot])
			e.remove(slot)
			bosses.state.erase(slot)
	boxes.clear()
	bag = -1
	move.clear()


## Ein tödlicher Treffer (Bosses.spare): die ersten beiden Schachteln platzen, die letzte fällt.
func spare(slot: int) -> bool:
	var index := body_index(slot)
	if index < 0 or index + 1 >= BODIES.size() or (bosses.state.get(slot, BossPhases.NONE) as Dictionary).has("alone"):
		return false
	_burst(slot)
	return true


# ---------------------------------------------------------------------------
# Angriffe (BossPhases über Bosses.attack_<id>)

## Geldwäsche: Der Sack wandert zu einem anderen Kasten, die Bahn steht vorher am Boden.
func launder(_slot: int, _info: Dictionary) -> void:
	if not move.is_empty() or bag < 0 or _alive_boxes() < 2:
		return
	var choices: Array = []
	for k in boxes.size():
		if k != bag and _box_alive(k):
			choices.append(k)
	if choices.is_empty():
		return
	var to := int(choices[game.rng.randi_range(0, choices.size() - 1)])
	serial += 1
	move = [bag, to, 0.0, [], serial]
	Sfx.play("windup", 0.7)
	if game.rng.randf() < 0.4:
		bosses.say(_slot, "holding_launder")


## Teleport der Briefkastenfirma: zu einem Kasten in der Nähe der Figur (nicht direkt neben ihr), Einschlag dort.
func teleport(slot: int, info: Dictionary) -> void:
	if not (info["hop"] as Array).is_empty() or boxes.is_empty():
		return
	var e := game.enemies
	var prey := game.nearest_player(Vector2(e.px[slot], e.py[slot]))
	var best := -1
	var best_d := INF
	for k in boxes.size():
		if not _box_alive(k):
			continue
		var spot := _box_at(k)
		var d := spot.distance_to(prey.position)
		if d >= HOP_NEAR and d < best_d and spot.distance_to(Vector2(e.px[slot], e.py[slot])) > 40.0:
			best_d = d
			best = k
	if best < 0:
		return
	# Auch die Koordinate merken, nicht nur den Kasten: Zieht der Kampf in der Sekunde der Ankündigung um (Sitzverlegung,
	# _place_boxes), steht der Kasten sonst woanders und die Briefkastenfirma landet fern der Einschlagsmarke (Befund von
	# Codex); die Leser (Zeichnen, Spielstand) nehmen nur Index 0 und 1
	var to := _hop_spot(best)
	info["hop"] = [best, 0.0, to]
	var run: Dictionary = info["plan"]
	var power := float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])
	bosses.marks.append([to.x, to.y, 0.0, Bosses.MARK_STRIKE, HOP_DAMAGE * power])
	Sfx.play("windup", 1.1)
	if game.rng.randf() < 0.4:
		bosses.say(slot, "holding_hop")


## Wo die Briefkastenfirma neben Kasten k ankommt.
func _hop_spot(k: int) -> Vector2:
	return _box_at(k) + Vector2(0.0, 18.0)


## Wohin ein angekündigter Teleport (info["hop"]) führt: die gemerkte Stelle, sonst die neben dem Kasten.
func _hop_target(hop: Array) -> Vector2:
	if hop.size() > 2:
		return hop[2]
	return _hop_spot(int(hop[0]))


## Die Briefkastenfirma landet an der Stelle, die als Einschlag markiert war (to), solange der Kasten k noch steht.
func _teleport(slot: int, k: int, to: Vector2) -> void:
	var e := game.enemies
	if not _box_alive(k):
		return
	game.effects.poof(e.px[slot], e.py[slot])
	e.px[slot] = to.x
	e.py[slot] = to.y
	e.kx[slot] = 0.0
	e.ky[slot] = 0.0
	game.effects.poof(to.x, to.y)
	Sfx.play("teleport")


## Kontoauszüge (BossPhases „statements“): erst ausholen (Warndreieck), dann der Fächer.
func statements(slot: int, info: Dictionary) -> void:
	if not (info["hop"] as Array).is_empty() or float(info["throw"]) > 0.0:
		return
	info["throw"] = THROW_WARN
	game.enemies.act[slot] = Tactics.WINDUP
	Sfx.play("windup", 1.3)


func _fan(slot: int, info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot] - 8.0)
	var prey := game.nearest_player(at)
	var aim := (prey.position - at).normalized() if prey.position.distance_to(at) > 1.0 else Vector2.RIGHT
	var run: Dictionary = info["plan"]
	var power := float(BossPhases.PLANS[run["id"]]["phases"][int(run["phase"])]["power"])
	for k in FAN:
		var way := aim.rotated(FAN_SPREAD * (k - (FAN - 1) * 0.5) / ((FAN - 1) * 0.5))
		game.hazards.shoot(Hazards.STATEMENT, at.x + way.x * 10.0, at.y + way.y * 10.0, way * FAN_SPEED, FAN_LIFE,
			FAN_DAMAGE * power * game.spawner.power_scale())
	Sfx.play("throw", 0.9)
	if game.rng.randf() < 0.3:
		bosses.say(slot, "holding_statements")


## Strohmänner (BossPhases „straw“): um sie herum, höchstens Offshore.STRAW_MAX im Feld.
func straw(slot: int, _info: Dictionary) -> void:
	var e := game.enemies
	var at := Vector2(e.px[slot], e.py[slot])
	var alive := 0
	for i in e.high:
		if e.is_alive(i) and e.kind[i] == EnemyTypes.STROHMANN:
			alive += 1
	var count := mini(STRAW, Offshore.STRAW_MAX - alive)
	for k in count:
		var spot := at + Vector2.from_angle(TAU * k / maxf(1.0, count) + game.rng.randf() * 0.6) * 40.0
		e.spawn(EnemyTypes.STROHMANN, spot.x, spot.y, game.spawner.hp_scale())
	if count > 0:
		game.effects.poof(at.x, at.y)
		Sfx.play("puff", 0.8)
		bosses.say(slot, "holding_straw")


# ---------------------------------------------------------------------------
# Je Schritt

## Nach dem Verhalten (Bosses.update): nächste Schachtel, Schaden der Kästen an die Holding, Geldwäsche, Prüfung.
func update(dt: float) -> void:
	if fight < 0.0 and pending.is_empty() and boxes.is_empty():
		return
	var e := game.enemies
	# Nur die Einträge, die zu Beginn da waren: Findet _hatch keinen Platz, hängt es einen neuen an (nach 0,2 s noch einmal).
	# Der wartet bis zum nächsten Schritt, statt im selben abgearbeitet zu werden; bei einem Schritt von mindestens
	# 0,2 s wäre er sonst sofort wieder fällig, und die Schleife liefe endlos (Befund von Codex)
	var due := pending.size()
	var k := 0
	while due > 0:
		due -= 1
		var entry: Array = pending[k]
		entry[0] = float(entry[0]) - dt
		if float(entry[0]) > 0.0:
			k += 1
			continue
		pending.remove_at(k)
		_hatch(int(entry[1]), Vector2(entry[2], entry[3]))
	var body := current()
	if body < 0 and pending.is_empty():
		if fight >= 0.0:
			_end_fight()
		return
	fight += dt
	_relocate(dt, body)
	_transfer(body)
	_update_move(dt)
	_update_audit(dt, body)
	# Schaden an der Holding: am Leben des laufenden Körpers gemessen (die Briefkästen geben ihren schon weiter)
	if body >= 0:
		if body != _last_slot:
			_last_slot = body
			_last_hp = e.hp[body]
		var lost := maxf(0.0, _last_hp - e.hp[body])
		_last_hp = e.hp[body]
		damage_total += lost
		if audit_left > 0.0:
			damage_audit += lost


## Sitzverlegung: Sind die Figuren lange weit weg von den Briefkästen, ziehen diese zu ihnen um (die Schachtel bleibt).
func _relocate(dt: float, body: int) -> void:
	if body < 0 or boxes.is_empty() or game.enemies.kind[body] == EnemyTypes.OWNER:
		far_time = 0.0
		return
	var middle := Vector2.ZERO
	for k in boxes.size():
		middle += _box_at(k)
	middle /= boxes.size()
	var prey := game.nearest_player(middle).position
	if prey.distance_to(middle) <= RELOCATE_FAR:
		far_time = 0.0
		return
	far_time += dt
	if far_time < RELOCATE_TIME:
		return
	_place_boxes(prey)
	game.announce(Lang.t("Sitzverlegung! Die Briefkästen ziehen um."))


## Die nächste Schachtel springt heraus und gehört zum Pflichttermin.
func _hatch(kind: int, at: Vector2) -> void:
	var e := game.enemies
	if e.free_slots.is_empty():
		var far := -1
		var best := -1.0
		for i in e.high:
			if e.state[i] == Enemies.ALIVE and not (e.flags[i] & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_PROP | EnemyTypes.F_STEERED)):
				var d := Vector2(e.px[i], e.py[i]).distance_squared_to(game.focus)
				if d > best:
					best = d
					far = i
		if far >= 0:
			e.remove(far)
	var slot := e.spawn(kind, at.x, at.y, scale)
	if slot < 0:
		# Kein Platz: gleich noch einmal versuchen (angemeldet bleibt er)
		pending.append([0.2, kind, at.x, at.y])
		return
	bosses.join_duty(slot)
	game.effects.poof(at.x, at.y)
	bosses.say(slot, "owner_come" if kind == EnemyTypes.OWNER else "shell_come")


## Schaden der Briefkästen: Wer den Kasten mit dem Sack trifft, trifft die Holding (der Faktor ist schon drin, damage_factor);
## die Kästen selbst bleiben heil.
func _transfer(body: int) -> void:
	var e := game.enemies
	var safe := body if body >= 0 and e.kind[body] == EnemyTypes.HOLDING else -1
	for k in boxes.size():
		var slot := int(boxes[k][0])
		if not _box_alive(k):
			continue
		var lost := e.hp_max[slot] - e.hp[slot]
		if lost <= 0.0:
			continue
		e.hp[slot] = e.hp_max[slot]
		if safe >= 0 and k == bag and move.is_empty():
			e.hp[safe] -= lost
			e.flash[safe] = 0.1
			if e.hp[safe] <= 0.0:
				_burst(safe)
				return


## Der Sack wandert: nach der Ankündigung mit LAUNDER_SPEED; wer ihm in den Weg kommt, wird gewaschen (einmal je Fahrt).
func _update_move(dt: float) -> void:
	if move.is_empty():
		return
	if not (_box_alive(int(move[0])) and _box_alive(int(move[1]))):
		move.clear()
		return
	var before := float(move[2])
	move[2] = before + dt
	if before < LAUNDER_WARN and float(move[2]) >= LAUNDER_WARN:
		Sfx.play("waesche")
	var at := bag_position()
	var u := _move_share()
	if u >= 1.0:
		bag = int(move[1])
		move.clear()
		Sfx.play("kasse", 1.3)
		return
	if float(move[2]) < LAUNDER_WARN:
		return
	var struck: Array = move[3]
	for figure in game.players:
		if figure.downed or figure.index in struck:
			continue
		if figure.position.distance_to(at) <= LAUNDER_WIDTH + Player.RADIUS:
			struck.append(figure.index)
			_wash(figure)


## Wie weit der Sack unterwegs ist (0 bis 1, vor dem Start 0).
func _move_share() -> float:
	if move.is_empty():
		return 0.0
	var length := _box_at(int(move[0])).distance_to(_box_at(int(move[1])))
	return clampf((float(move[2]) - LAUNDER_WARN) * LAUNDER_SPEED / maxf(1.0, length), 0.0, 1.0)


## Gewaschen: Die Figur verliert Tokens (einen Anteil der nächsten Stufe, nie eine Stufe) und etwas Leben.
func _wash(figure: Player) -> void:
	if figure.safe_time > 0.0 or game.debug_god:
		return
	var loss := game.xp_next * LAUNDER_SHARE
	game.xp = maxf(0.0, game.xp - loss)
	game.hurt_player(LAUNDER_DAMAGE * game.spawner.power_scale(), figure, Game.Hurt.LAUNDER)
	game.effects.text(figure.position.x - 30.0, figure.position.y - 34.0, Lang.t("Gewaschen! Tokens weg"), Color("#7ee08a"))
	Sfx.play("kasse", 0.7)


## Betriebsprüfung: im Takt kommt die Steuerfahnderin zum Boss (im Bild) und markiert ihn.
func _update_audit(dt: float, body: int) -> void:
	if audit_left > 0.0:
		audit_left = maxf(0.0, audit_left - dt)
		audit_slot = _audit_target(body)
		if audit_slot >= 0:
			audit_at = Vector2(game.enemies.px[audit_slot], game.enemies.py[audit_slot]) + Vector2(-26.0, 6.0)
		if audit_left <= 0.0:
			game.effects.poof(audit_at.x, audit_at.y)
		return
	if body < 0:
		return
	audit_clock -= dt
	if audit_clock > 0.0:
		return
	var target := _audit_target(body)
	if target < 0 or not game.seen_rect().has_point(Vector2(game.enemies.px[target], game.enemies.py[target])):
		audit_clock = 0.0
		return
	audit_clock = AUDIT_EVERY
	audit_left = AUDIT_TIME
	audit_slot = target
	audit_at = Vector2(game.enemies.px[target], game.enemies.py[target]) + Vector2(-26.0, 6.0)
	game.effects.poof(audit_at.x, audit_at.y)
	Sfx.play("pruefung")
	game.flash(Color(0.4, 1.0, 0.6, 0.25))
	game.announce(Lang.t("Betriebsprüfung! %d s doppelter Schaden.") % roundi(AUDIT_TIME), true)
	if not told_audit:
		told_audit = true
		game.announce(Lang.t("Die Steuerfahndung hilft: Jetzt zuschlagen!"))


## Wen die Prüfung markiert: in der ersten Schachtel den Kasten mit dem Sack (dort geht der Schaden hin), sonst den Körper.
func _audit_target(body: int) -> int:
	if body < 0:
		return -1
	if game.enemies.kind[body] == EnemyTypes.HOLDING and bag >= 0 and _box_alive(bag):
		return int(boxes[bag][0])
	return body


## Läuft gerade eine Prüfung (im Abbild vom Server)?
func audited() -> bool:
	return audit_left > 0.0


## Kampf vorbei (letzte Schachtel gefallen oder vom Feld): Kästen weg, Anteil der Prüfung für den Erfolg.
func _end_fight() -> void:
	fight = -1.0
	audit_left = 0.0
	_clear_boxes()


## Schaden, den ein gelenkter Körper der Holding nimmt (Bosses.damage_factor): Der Tresor gar keinen, ein Kasten nur mit
## dem Sack (sonst „Leer!“), in der Prüfung doppelt.
func damage_factor(slot: int, info: Dictionary) -> float:
	var audit := AUDIT_DAMAGE if audit_left > 0.0 else 1.0
	if info.has("box"):
		var k := _box_index(slot)
		if k >= 0 and k == bag and move.is_empty() and current() >= 0 and game.enemies.kind[current()] == EnemyTypes.HOLDING:
			return audit
		if game.time >= _empty_note:
			_empty_note = game.time + EMPTY_NOTE
			var e := game.enemies
			game.effects.text(e.px[slot] - 12.0, e.py[slot] - 34.0, Lang.t("Leer!"), Color("#c9ccd6"))
		return 0.0
	if int(info.get("holding", -1)) == 0:
		return 0.0
	return audit


## Gefallen (Game.on_kill über Bosses.on_down): die letzte Schachtel. Abgang, Anteil der Prüfung, Kästen weg.
func on_down(slot: int, info: Dictionary) -> void:
	if info.has("alone"):
		# Altlast (Handelssaal): Kästen weg, keine Zähler der Holding
		_count_rest(slot)
		_end_fight()
		return
	if int(info.get("holding", -1)) != BODIES.size() - 1:
		return
	var e := game.enemies
	_count_rest(slot)
	game.counters["audit_share"] = roundi(100.0 * damage_audit / maxf(1.0, damage_total))
	game.effects.text(e.px[slot] - 90.0, e.py[slot] - 50.0, Lang.t("Wir sind nur ein Briefkasten. Fragen Sie die Muttergesellschaft."),
		Color("#ffd35a"))
	bosses.say(slot, "owner_down")
	_end_fight()


# ---------------------------------------------------------------------------
# Hilfen

## Platz der Schachtel, die gerade steht (die erste lebende des Pflichttermins, sonst irgendeine), −1 ohne.
func current() -> int:
	var e := game.enemies
	if game.replica:
		for slot in replica.get("bodies", []):
			if e.is_alive(int(slot)):
				return int(slot)
		return -1
	for slot in bosses.state:
		if (bosses.state[slot] as Dictionary).has("holding") and e.is_alive(slot):
			return slot
	return -1


func _box_alive(k: int) -> bool:
	if k < 0 or k >= boxes.size():
		return false
	var slot := int(boxes[k][0])
	return game.enemies.is_alive(slot) and (game.replica or game.enemies.serial[slot] == int(boxes[k][1]))


func _alive_boxes() -> int:
	var count := 0
	for k in boxes.size():
		if _box_alive(k):
			count += 1
	return count


func _box_at(k: int) -> Vector2:
	if k < 0 or k >= boxes.size():
		return Vector2.ZERO
	var slot := int(boxes[k][0])
	return Vector2(game.enemies.px[slot], game.enemies.py[slot])


func _box_index(slot: int) -> int:
	for k in boxes.size():
		if int(boxes[k][0]) == slot:
			return k
	return -1


## Wo der Sack gerade ist (über dem Kasten oder unterwegs); Vector2.INF ohne Sack.
func bag_position() -> Vector2:
	if not move.is_empty():
		return _box_at(int(move[0])).lerp(_box_at(int(move[1])), _move_share())
	if bag >= 0 and _box_alive(bag):
		return _box_at(bag)
	return Vector2.INF


## Gibt es gerade etwas von der Holding (für die Bots)?
func active() -> bool:
	return fight >= 0.0 or not boxes.is_empty() or not move.is_empty() or not replica.is_empty()


## Phase der Matrjoschka für Hud und Spielstand: (Schachtel, 3), (0, 0) für alles andere.
func phase_of(slot: int) -> Vector2i:
	var index := body_index(slot)
	return Vector2i(index, BODIES.size()) if index >= 0 else Vector2i.ZERO


## Sekunden, bis der wirtschaftlich Berechtigte aufgibt (Hud), −1 für alle anderen.
func give_up_in(slot: int) -> int:
	if slot < 0 or game.enemies.kind[slot] != EnemyTypes.OWNER:
		return -1
	if game.replica:
		return int(replica.get("give_up", -1))
	var info: Dictionary = bosses.state.get(slot, BossPhases.NONE)
	return maxi(0, ceili(GIVE_UP - float(info.get("since", 0.0))))


## Für die Bots: in der ersten Schachtel zum Kasten mit dem Sack (bis BOX_NEAR), in der zweiten zur Briefkastenfirma, dem
## Fliehenden dicht hinterher; null, wenn nah genug.
func target(p: Vector2, near: float) -> Vector2:
	var body := current()
	if body < 0:
		return Vector2.ZERO
	var e := game.enemies
	var goal := Vector2(e.px[body], e.py[body])
	var reach := near
	match e.kind[body]:
		EnemyTypes.HOLDING:
			var k := int(move[1]) if not move.is_empty() else bag
			if k < 0 or not _box_alive(k):
				return Vector2.ZERO
			goal = _box_at(k)
			reach = minf(near, BOX_NEAR)
		EnemyTypes.OWNER:
			reach = minf(near, 20.0)
	var off := goal - p
	return off.normalized() if off.length() > reach else Vector2.ZERO


## Für den Autopiloten: Liegt p auf der Bahn der Geldwäsche (angekündigt oder unterwegs, nur das Stück vor dem Sack)?
func blocks(p: Vector2) -> bool:
	if move.is_empty():
		return false
	return _on_lane(p, LAUNDER_WIDTH + Player.RADIUS + BOT_MARGIN)


func _on_lane(p: Vector2, width: float) -> bool:
	var from := bag_position()
	var to := _box_at(int(move[1]))
	return Geometry2D.get_closest_point_to_segment(p, from, to).distance_to(p) < width


## Für das Spielermodell: Gefahr auf der Bahn, solange der Sack noch kommt.
func danger(p: Vector2, _at: float) -> float:
	if move.is_empty():
		return 0.0
	return LAUNDER_DANGER if _on_lane(p, LAUNDER_WIDTH + Player.RADIUS) else 0.0


## Für die Rundenstatistik (ReactionLog, wie Whale.threats): die Bahn der Geldwäsche als Linie.
func threats(out: Array) -> void:
	if move.is_empty() or game.replica:
		return
	var from := _box_at(int(move[0]))
	var to := _box_at(int(move[1]))
	var age := float(move[2])
	var left := maxf(0.0, LAUNDER_WARN - age) + from.distance_to(to) * (1.0 - _move_share()) / LAUNDER_SPEED
	out.append([int(move[4]), ReactionLog.K_LAUNDER, age, left, Game.Hurt.LAUNDER, Whale.SHAPE_LINE,
		PackedVector2Array([from, to]), LAUNDER_WIDTH])


# ---------------------------------------------------------------------------
# Zeichnen

## Am Boden: Ring um den Kasten mit dem Sack, die Bahn der Geldwäsche (grün gestrichelt mit €, im Lauf dahinter blass),
## das Ziel des Teleports (lila Ring mit Linie), die Prüfung (grüner Ring unter dem Markierten).
func draw_ground(canvas: CanvasItem) -> void:
	if not active():
		return
	var t := game.time
	var e := game.enemies
	var pulse := 0.55 + 0.35 * absf(sin(t * 4.0))
	if bag >= 0 and move.is_empty() and _box_alive(bag):
		var at := _box_at(bag) + Vector2(0.0, Hazards.FLOOR + 4.0)
		canvas.draw_circle(at, 22.0, Color(1.0, 0.82, 0.3, 0.16))
		canvas.draw_arc(at, 22.0, 0.0, TAU, 28, Color(1.0, 0.85, 0.35, pulse), 2.0)
	if not move.is_empty():
		var from := _box_at(int(move[0])) + Vector2(0.0, Hazards.FLOOR)
		var to := _box_at(int(move[1])) + Vector2(0.0, Hazards.FLOOR)
		var warn := float(move[2]) < LAUNDER_WARN
		var dir := (to - from).normalized() if from.distance_to(to) > 1.0 else Vector2.RIGHT
		var side := dir.orthogonal() * LAUNDER_WIDTH
		var start := from.lerp(to, _move_share())
		var glow := 0.45 + 0.4 * absf(sin(t * 6.0)) if warn else 0.5
		canvas.draw_colored_polygon(PackedVector2Array([start + side, to + side, to - side, start - side]),
			Color(0.3, 0.85, 0.45, 0.16 + (0.1 if warn else 0.0)))
		var length := start.distance_to(to)
		var dash := 10.0
		var k := 0.0
		while k < length:
			var a := start + dir * k
			var b := start + dir * minf(length, k + dash * 0.6)
			canvas.draw_line(a + side, b + side, Color(0.35, 1.0, 0.5, glow), 2.0)
			canvas.draw_line(a - side, b - side, Color(0.35, 1.0, 0.5, glow), 2.0)
			k += dash
		# Pfeilspitze am Ziel
		canvas.draw_colored_polygon(PackedVector2Array([to + dir * 6.0, to - dir * 6.0 + side * 0.8, to - dir * 6.0 - side * 0.8]),
			Color(0.35, 1.0, 0.5, glow))
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if not info.has("hop") or (info["hop"] as Array).is_empty() or not e.is_alive(slot):
			continue
		_draw_hop(canvas, slot, int(info["hop"][0]), float(info["hop"][1]), _hop_target(info["hop"]))
	if game.replica:
		for slot in replica.get("hops", {}):
			if e.is_alive(int(slot)):
				var hop: Array = replica["hops"][slot]
				_draw_hop(canvas, int(slot), int(hop[0]), float(hop[1]))
	var body := current()
	if body >= 0 and e.kind[body] == EnemyTypes.OWNER:
		var at := Vector2(e.px[body], e.py[body] + Hazards.FLOOR + 2.0)
		var beat := owner_beat(t)
		canvas.draw_circle(at, 20.0, Color(OWNER_MARK, 0.22))
		canvas.draw_arc(at, 20.0, 0.0, TAU, 28, Color(0.1, 0.02, 0.08, 0.7), 5.0)
		canvas.draw_arc(at, 20.0, 0.0, TAU, 28, Color(OWNER_MARK, beat), 3.0)
		canvas.draw_arc(at, 27.0 + 3.0 * beat, 0.0, TAU, 32, Color(OWNER_MARK, 0.35 * beat), 2.0)
	if audit_left > 0.0 and audit_slot >= 0 and e.is_alive(audit_slot):
		var at := Vector2(e.px[audit_slot], e.py[audit_slot] + Hazards.FLOOR + 2.0)
		var r := 20.0 + e.radius[audit_slot]
		canvas.draw_circle(at, r, Color(0.3, 1.0, 0.5, 0.14))
		canvas.draw_arc(at, r, 0.0, TAU, 32, Color(0.4, 1.0, 0.55, pulse + 0.1), 3.0)


## Ziel des Teleports am Boden; spot ist die gemerkte Stelle (im Abbild kennt man nur den Kasten, dann daneben).
func _draw_hop(canvas: CanvasItem, slot: int, k: int, age: float, spot: Vector2 = Vector2.INF) -> void:
	if not _box_alive(k):
		return
	var e := game.enemies
	var to := (spot if spot.is_finite() else _hop_spot(k)) + Vector2(0.0, Hazards.FLOOR)
	var from := Vector2(e.px[slot], e.py[slot] + Hazards.FLOOR)
	var u := clampf(age / Bosses.STRIKE_WARN, 0.0, 1.0)
	var spin := game.time * 4.0
	for n in 3:
		canvas.draw_arc(to, 26.0, spin + TAU * n / 3.0, spin + TAU * n / 3.0 + 1.3, 8, Color(0.75, 0.45, 1.0, 0.6 + 0.4 * u), 3.0)
	var dir := (to - from).normalized() if from.distance_to(to) > 1.0 else Vector2.RIGHT
	var length := from.distance_to(to)
	var dot := 0.0
	while dot < length:
		canvas.draw_circle(from + dir * dot, 1.5, Color(0.8, 0.55, 1.0, 0.7))
		dot += 9.0


## Über der Welt: der Geldsack (über seinem Kasten oder unterwegs, mit Münzspur), die Steuerfahnderin mit Klemmbrett
## neben dem Markierten, darüber das Prüfsiegel und „×2“.
func draw(canvas: CanvasItem) -> void:
	if not active():
		return
	var t := game.time
	var e := game.enemies
	var pulse := 0.6 + 0.35 * absf(sin(t * 5.0))
	# Die Bahn der Geldwäsche noch einmal über dem Gedränge (am Boden verdeckt es sie): dunkler Rand, grün gestrichelt,
	# in der Ankündigung laufen Münzen zum Ziel
	if not move.is_empty():
		var from := bag_position()
		var to := _box_at(int(move[1]))
		var warn := float(move[2]) < LAUNDER_WARN
		var dir := (to - from).normalized() if from.distance_to(to) > 1.0 else Vector2.RIGHT
		var side := dir.orthogonal() * LAUNDER_WIDTH
		canvas.draw_line(from + side, to + side, Color(0.02, 0.15, 0.05, 0.6), 4.0)
		canvas.draw_line(from - side, to - side, Color(0.02, 0.15, 0.05, 0.6), 4.0)
		var length := from.distance_to(to)
		var k := fposmod(t * 40.0, 12.0)
		while k < length:
			var a := from + dir * k
			var b := from + dir * minf(length, k + 7.0)
			canvas.draw_line(a + side, b + side, Color(0.4, 1.0, 0.5, pulse), 2.0)
			canvas.draw_line(a - side, b - side, Color(0.4, 1.0, 0.5, pulse), 2.0)
			k += 12.0
		if warn:
			for n in 3:
				var u := fposmod(t * 0.9 + n / 3.0, 1.0)
				canvas.draw_texture_rect_region(Art.ITEMS, Rect2(from.lerp(to, u) - Vector2(5, 5), Vector2(10, 10)), Art.item_rect("coin"),
					Color(1, 1, 1, 0.85))
	# Der Geldsack: groß über seinem Kasten, darüber ein Pfeil „hier treffen“; unterwegs mit Münzspur
	var sack := bag_position()
	if sack != Vector2.INF:
		var bob := sin(t * 3.0) * 1.5
		var top := sack + Vector2(0.0, -44.0 + bob)
		var travelling := not move.is_empty() and float(move[2]) >= LAUNDER_WARN
		if travelling:
			top = sack + Vector2(0.0, -16.0)
			for n in 3:
				var back := (_box_at(int(move[0])) - _box_at(int(move[1]))).normalized() * (10.0 + n * 8.0)
				canvas.draw_texture_rect_region(Art.ITEMS, Rect2(top + back - Vector2(5, 5), Vector2(10, 10)), Art.item_rect("coin"),
					Color(1, 1, 1, 0.8 - n * 0.2))
		canvas.draw_circle(top, 18.0, Color(1.0, 0.82, 0.3, 0.18 + 0.12 * pulse))
		canvas.draw_circle(top, 13.0, Color(0.1, 0.07, 0.03, 0.55))
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(top - Vector2(14, 14), Vector2(28, 28)), Hazards.pic(Hazards.PIC_SACK))
		if not travelling and move.is_empty():
			var tip := sack + Vector2(0.0, -22.0 + bob)
			canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-6, -7), tip + Vector2(6, -7)]), Color(1.0, 0.85, 0.3, pulse))
	# Ziel des Teleports über dem Gedränge: lila Ring mit Pfeil
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("hop") and not (info["hop"] as Array).is_empty() and e.is_alive(slot):
			_draw_target(canvas, int(info["hop"][0]), t, _hop_target(info["hop"]))
	if game.replica:
		for slot in replica.get("hops", {}):
			_draw_target(canvas, int(replica["hops"][slot][0]), t)
	# Der wirtschaftlich Berechtigte: pinker Umriss, großer Pfeil über dem Kopf, außerhalb des Bildes ein Pfeil am Rand
	var body := current()
	if body >= 0 and e.kind[body] == EnemyTypes.OWNER:
		_draw_owner(canvas, body, t)
	if audit_left > 0.0 and audit_slot >= 0 and e.is_alive(audit_slot):
		# Die Steuerfahnderin (Zeile im Gegner-Atlas), schaut zum Markierten
		var frame := int(t * 2.0) % 2 * 2
		var src := Rect2(frame * 24, AUDITOR_ROW * 32, 24, 32)
		canvas.draw_texture_rect_region(Art.ENEMIES, Rect2(audit_at - Vector2(15, 26), Vector2(30, 40)), src)
		var size: float = e.sprites[audit_slot].scale.y if e.sprites[audit_slot] != null else 1.0
		var head := Vector2(e.px[audit_slot], e.py[audit_slot] - e.lift[audit_slot] - 20.0 * size - 22.0)
		var beat := 0.75 + 0.25 * sin(t * TAU * 1.2)
		canvas.draw_circle(head, 15.0, Color(0.05, 0.2, 0.08, 0.6))
		canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(head - Vector2(12, 12), Vector2(24, 24)), Hazards.pic(Hazards.PIC_AUDIT),
			Color(1, 1, 1, beat))
		var font := Art.bold()
		var label := "×2"
		canvas.draw_string(font, head + Vector2(15.0, 7.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), Color(0.05, 0.2, 0.08))
		canvas.draw_string(font, head + Vector2(14.0, 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, Art.text_size(), Color(0.55, 1.0, 0.6))


## Helligkeit der Markierung des Berechtigten (0,6 bis 1, OWNER_PULSE Hz).
static func owner_beat(t: float) -> float:
	return 0.8 + 0.2 * sin(t * TAU * OWNER_PULSE)


## Der wirtschaftlich Berechtigte über dem Gedränge: Umriss am Bild (Shader), großer pinker Pfeil mit dunklem Rand über
## dem Kopf; ist er außerhalb des Bildes, zeigt ein großer Pfeil am Bildrand zu ihm.
func _draw_owner(canvas: CanvasItem, body: int, t: float) -> void:
	var e := game.enemies
	var sprite: Sprite2D = e.sprites[body]
	if sprite != null:
		if _outline == null:
			var shader := Shader.new()
			shader.code = OUTLINE_SHADER
			_outline = ShaderMaterial.new()
			_outline.shader = shader
			_outline.set_shader_parameter("mark", OWNER_MARK)
		if sprite.material != _outline:
			sprite.material = _outline
	var beat := owner_beat(t)
	var at := Vector2(e.px[body], e.py[body] - e.lift[body])
	var tip := at + Vector2(0.0, -e.head(body) - 8.0 + sin(t * TAU * 0.8) * 2.5)
	_arrow(canvas, tip, Vector2.DOWN, 14.0, beat)
	var view := game.view_rect()
	if not view.grow(-8.0).has_point(at):
		var inner := view.grow(-EDGE_INSET)
		var center := inner.get_center()
		var dir := (at - center).normalized() if at.distance_to(center) > 1.0 else Vector2.RIGHT
		# Schnitt der Linie von der Mitte zum Berechtigten mit dem inneren Rahmen
		var reach := INF
		if absf(dir.x) > 0.001:
			reach = minf(reach, inner.size.x * 0.5 / absf(dir.x))
		if absf(dir.y) > 0.001:
			reach = minf(reach, inner.size.y * 0.5 / absf(dir.y))
		var spot := center + dir * reach
		canvas.draw_circle(spot - dir * 4.0, 15.0, Color(0.1, 0.02, 0.08, 0.55))
		_arrow(canvas, spot + dir * 12.0, dir, 18.0, beat)


## Pfeil mit dunklem Rand: Spitze bei tip, zeigt in Richtung dir, so lang.
func _arrow(canvas: CanvasItem, tip: Vector2, dir: Vector2, length: float, beat: float) -> void:
	var side := dir.orthogonal()
	var back := tip - dir * length
	var stem := back - dir * length * 0.45
	var dark := Color(0.1, 0.02, 0.08, 0.85)
	canvas.draw_line(back + dir * 2.0, stem, dark, length * 0.45)
	canvas.draw_colored_polygon(PackedVector2Array([tip + dir * 2.5, back + side * (length * 0.75 + 2.5) - dir * 1.5,
		back - side * (length * 0.75 + 2.5) - dir * 1.5]), dark)
	var fill := Color(OWNER_MARK.lightened(0.15 * beat), 0.75 + 0.25 * beat)
	canvas.draw_line(back + dir, stem + dir * 1.5, fill, length * 0.25)
	canvas.draw_colored_polygon(PackedVector2Array([tip, back + side * length * 0.75, back - side * length * 0.75]), fill)


## Ziel eines Teleports über allem: lila Ring, der sich zuzieht, und ein Pfeil nach unten.
func _draw_target(canvas: CanvasItem, k: int, t: float, spot: Vector2 = Vector2.INF) -> void:
	if not _box_alive(k):
		return
	var at := spot if spot.is_finite() else _hop_spot(k)
	var spin := t * 4.0
	for n in 3:
		canvas.draw_arc(at, 24.0, spin + TAU * n / 3.0, spin + TAU * n / 3.0 + 1.3, 8, Color(0.85, 0.55, 1.0, 0.9), 2.0)
	var tip := at + Vector2(0.0, -30.0 + sin(t * 6.0) * 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-7, -9), tip + Vector2(7, -9)]), Color(0.85, 0.55, 1.0, 0.95))


# ---------------------------------------------------------------------------
# Spielstand (Online-Koop)

## Kästen (Plätze), Sack, Geldwäsche (von, nach, Alter), Prüfung (Restzeit, Platz), Schachteln (Plätze), Aufgabe in
## Sekunden, Teleportziele (Platz, Kasten, Alter).
func encode(b: StreamPeerBuffer, _center: Vector2) -> void:
	var e := game.enemies
	var alive: Array = []
	for k in boxes.size():
		alive.append(int(boxes[k][0]) if _box_alive(k) else NOBODY)
	b.put_u8(alive.size())
	for slot in alive:
		b.put_u16(int(slot))
	b.put_u8(bag if bag >= 0 else 255)
	b.put_u8(1 if not move.is_empty() else 0)
	if not move.is_empty():
		b.put_u8(int(move[0]))
		b.put_u8(int(move[1]))
		b.put_u16(clampi(roundi(float(move[2]) * 100.0), 0, 65535))
	b.put_u8(clampi(roundi(audit_left * 10.0), 0, 255))
	b.put_u16(audit_slot if audit_slot >= 0 else NOBODY)
	var bodies: Array = []
	var hops: Array = []
	var give_up := -1
	for slot in bosses.state:
		var info: Dictionary = bosses.state[slot]
		if info.has("holding") and e.is_alive(slot):
			bodies.append(slot)
			if e.kind[slot] == EnemyTypes.OWNER:
				give_up = give_up_in(slot)
			if info.has("hop") and not (info["hop"] as Array).is_empty():
				hops.append([slot, int(info["hop"][0]), float(info["hop"][1])])
	b.put_u8(bodies.size())
	for slot in bodies:
		b.put_u16(int(slot))
	b.put_u8(clampi(give_up, -1, 254) + 1)
	b.put_u8(hops.size())
	for entry in hops:
		b.put_u16(int(entry[0]))
		b.put_u8(int(entry[1]))
		b.put_u8(clampi(roundi(float(entry[2]) * 100.0), 0, 255))


func decode(b: StreamPeerBuffer, _center: Vector2) -> void:
	boxes.clear()
	for k in b.get_u8():
		boxes.append([b.get_u16(), 0])
	var sack := b.get_u8()
	bag = -1 if sack == 255 else sack
	move.clear()
	if b.get_u8() == 1:
		var from := b.get_u8()
		var to := b.get_u8()
		move = [from, to, b.get_u16() / 100.0, [], 0]
	audit_left = b.get_u8() / 10.0
	var marked := b.get_u16()
	audit_slot = -1 if marked == NOBODY else marked
	var bodies: Array = []
	for k in b.get_u8():
		bodies.append(b.get_u16())
	replica["bodies"] = bodies
	replica["give_up"] = b.get_u8() - 1
	var hops := {}
	for k in b.get_u8():
		var slot := b.get_u16()
		var box := b.get_u8()
		hops[slot] = [box, b.get_u8() / 100.0]
	replica["hops"] = hops
	if bodies.is_empty() and boxes.is_empty():
		replica.clear()


## Im Abbild je Bild: Geldwäsche, Prüfung und Teleportziele laufen weiter, die Steuerfahnderin folgt.
func replica_frame(dt: float) -> void:
	if not move.is_empty():
		move[2] = float(move[2]) + dt
	if audit_left > 0.0:
		audit_left = maxf(0.0, audit_left - dt)
		if audit_slot >= 0 and game.enemies.is_alive(audit_slot):
			audit_at = Vector2(game.enemies.px[audit_slot], game.enemies.py[audit_slot]) + Vector2(-26.0, 6.0)
	for slot in replica.get("hops", {}):
		var hop: Array = replica["hops"][slot]
		hop[1] = float(hop[1]) + dt


## Feierabend (Bosses.clear) und neue Runde.
func clear() -> void:
	boxes.clear()
	bag = -1
	far_time = 0.0
	move.clear()
	pending.clear()
	fight = -1.0
	audit_left = 0.0
	audit_slot = -1
	audit_clock = 0.0
	_last_slot = -1
	replica.clear()
	told_bag = false
	told_audit = false
