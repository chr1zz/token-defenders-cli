class_name Abwerben
extends Weapon
## Abwerben (Jannik, Headhunter): Im Takt der Abklingzeit wirft Jannik Visitenkarten (amount je Salve) zu den nächsten
## gewöhnlichen Finance Bros im Umkreis SEEK. Wen eine Karte trifft (Weapon.swept_hits, die erste Berührung), der wechselt
## die Seite (Enemies.recruit): Er kämpft TURN Sekunden (mal Wirkdauer) für das Team, ist dann aber wieder Gegner. Abgeworben
## werden nie Elite, Bosse, Gelenkte, Formationen, Schwärme, Geräte, Automaten (Enemies.TURN_SKIP); höchstens cap()
## gleichzeitig je Jannik (Stufen und Entwicklung, nie mehr als MAX_ALLIES). Ist die Grenze erreicht oder trifft die Karte
## einen, der nicht wechseln kann, macht sie nur Schaden.
##
## Die Abgeworbenen sind dieselben Gegner wie vorher (Bild, Leben, Tempo), nur auf der anderen Seite: Für Waffen, Bots und
## Bosse sind sie keine Gegner mehr (Enemies.query_circle und hit übergehen sie), sie berühren keine Figur. Sie laufen
## (über steer_x/steer_y, mindestens ALLY_SPEED) zum nächsten Gegner um sich, sonst neben Jannik her, und schlagen im Takt
## ALLY_HIT mit dem Schaden der Waffe zu (über 1/3 s, Getroffene blitzen höchstens knapp 3-mal je Sekunde). Gegner, die sie
## berühren (nach denselben Regeln wie bei einer Figur, Enemies.touch_harmless), setzen ihnen zu (ALLY_HURT ihrer Wucht je
## HURT_CHECK); beim Wechsel bekommen sie doppeltes Leben (ALLY_HP).
## Fällt einer, ist er erledigt wie jeder andere (Tokens, Erledigte). Läuft seine Zeit ab, ist er wieder Gegner, mit
## höchstens seinem vollen Leben. Das wiederverwendet die Verbündeten des Frontier-Modells (grüner Ring, Abzeichen
## „verbuendet“, Ziel suchen wie Frontier._ally_fight), nur mit echten Gegnern statt eigener Figuren.
##
## Mauern: Karten enden an Wänden und fliegen nur zu Zielen mit freier Schusslinie (Walls.SHOT). Abgeworbene gehen nur Ziele
## mit freier Bahn an, laufen um Wände herum zu Jannik zurück (Walls.route) und stehen gleich wieder neben ihm, wenn er
## weiter als LEASH hinter einer Wand ist oder (auch ohne Wände) weiter als FAR weg (wie der Saugroboter).
##
## Ohne Finance Bro im Umkreis geht die Karte an ein Gerät (Briefkasten der Holding, Anker des Lock-in): Schaden ja,
## Abwerben nie. Beim Reality Shift (Metaverse) fliegt sie durch Gegner der anderen Ebene hindurch.
##
## Mit der Quietscheente wird daraus die Übernahme: mehr Karten, mehr Abgeworbene, und sie bleiben bis zu ihrem Ende.
##
## Kein Zufall aus game.rng außer Janniks Sprüchen. Online-Koop: Der Server wirbt ab und lenkt; wer abgeworben ist, kommt
## mit dem Spielstand (Bit 128 im Zusatzbyte, KoopProtocol.REVISION 26), Gäste werfen Karten nur fürs Auge, zu denselben
## Zielen wie der Server (belegte Plätze im Spielstand, REVISION 27; Schwarm und Kreis im Zusatzbyte, REVISION 29).

## Werte nach Waffenlabor und Bots (docs/balancing.md, „Yusuf, Jannik und Malte“)
const BASE := {"damage": 10.0, "cooldown": 2.0, "amount": 1, "speed": 1.0, "cap": 3, "duration": 1.0}
const UPGRADES := [{"cap": 1}, {"damage": 4.0}, {"amount": 1}, {"cap": 1}, {"damage": 5.0}, {"cooldown": -0.3},
	{"cap": 1, "damage": 5.0}]
const EVOLVED := {"damage": 26.0, "cooldown": 1.4, "amount": 2, "speed": 1.2, "cap": 8, "duration": 1.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch, Chinesisch, Portugiesisch und Japanisch
const WORDS := ["Visitenkarte", "Visitenkarten", "card", "cards", "tarjeta", "tarjetas", "张名片", "张名片", "cartão", "cartões",
	"名刺", "名刺"]
## Abgeworben so lange (Sekunden, mal Wirkdauer); mit der Übernahme bis zum Ende
const TURN := 8.0
## Karten: Tempo (Pixel je Sekunde, mal Tempo), Flugzeit, Körperradius, Suchradius für Ziele, Platz für so viele zugleich,
## neuer Versuch ohne Gegner (nur, solange die Salve noch keine Karte geworfen hat), Abstand zwischen zwei Karten einer Salve
## (Sekunden)
const CARD_SPEED := 240.0
const CARD_LIFE := 1.0
const CARD_R := 4.0
const SEEK := 180.0
const MAX_CARDS := 16
const RETRY := 0.4
const GAP := 0.12
## Höchstens so viele Abgeworbene je Jannik (Leistung: je einer eine Abfrage je Zielsuche und Prüfung)
const MAX_ALLIES := 12
## Abgeworbene: Suchradius um sich, Reichweite des Schlags (Pixel über die Körper hinaus), Takt, Mindesttempo, Abstand neben
## Jannik, ab hier zurück zu ihm, Anteil der Wucht berührender Gegner je Prüfung, Takt der Prüfung, Leben beim Wechsel
## (mal dem vollen), Rückstoß ihres Schlags
const ALLY_SEEK := 150.0
const ALLY_REACH := 6.0
const ALLY_HIT := 0.6
const ALLY_SPEED := 95.0
const ESCORT := 34.0
const LEASH := 240.0
const ALLY_HURT := 0.5
const HURT_CHECK := 1.0
const ALLY_HP := 2.0
const ALLY_KNOCK := 30.0
## Weiter weg als FAR (Pixel), auch ohne Wand dazwischen, steht ein Abgeworbener gleich wieder neben Jannik (Jannik ist mit
## Tempo schneller als ALLY_SPEED, sonst hinge er weit außerhalb des Bildes und hielte seinen Platz in cap() besetzt)
const FAR := 360.0
## Findet ein Abgeworbener kein freies Ziel, sucht er erst nach SEEK_PAUSE wieder (gestaffelt um SEEK_STAGGER je Platz),
## statt in jedem Schritt das Raster im Umkreis ALLY_SEEK abzulaufen (Review PR #63, Leistung im Browser)
const SEEK_PAUSE := 0.2
const SEEK_STAGGER := 0.03
## Farben: Grün der Verbündeten, Karte
const GREEN := Color(0.45, 0.95, 0.55)
## Was Jannik ab und zu sagt (der erste Spruch einer Runde ist START, entwickelt TAKEOVER_START); ein Abgeworbener sagt
## TURN_LINE, einer, dessen Zeit abläuft, BACK_LINE (beides ohne Zufall)
const START := "Ich hätte da ein Angebot für Sie."
const TAKEOVER_START := "Willkommen im Team!"
const LINES := ["Wie zufrieden sind Sie gerade?", "Bei uns gibt es Obstkorb und Kicker.", "Darf ich kurz stören?",
	"Ihr Profil hat mich sofort angesprochen."]
const TURN_LINE := "Ich bin dabei!"
const BACK_LINE := "Doch nicht."

## Karten als Ringpuffer: Lage, Richtung, Alter (99: frei), Ziel beim Wurf (Platz)
var card_x := PackedFloat32Array()
var card_y := PackedFloat32Array()
var card_dx := PackedFloat32Array()
var card_dy := PackedFloat32Array()
var card_t := PackedFloat32Array()
var card_aim := PackedInt32Array()
var card_aim_serial := PackedInt32Array()
var card_next := 0
## Noch zu werfende Karten der laufenden Salve, Zeit bis zur nächsten, schon geworfene dieser Salve
var volley := 0
var volley_timer := 0.0
var volley_thrown := 0
## Abgeworbene: Platz, Kennung (Enemies.serial, falls der Platz neu vergeben wurde), Nummer der Anwerbung (Enemies.turn_mark,
## falls er inzwischen von einem anderen neu angeworben wurde), Ziel, Takt des Schlags, Takt der Prüfung, Zeit bis zur
## nächsten Zielsuche
var ally_slot := PackedInt32Array()
var ally_serial := PackedInt32Array()
var ally_mark := PackedInt32Array()
var ally_target := PackedInt32Array()
var ally_target_serial := PackedInt32Array()
var ally_clock := PackedFloat32Array()
var ally_hurt := PackedFloat32Array()
var ally_wait := PackedFloat32Array()
var allies := 0
## Im Abbild (Online-Koop): belegte Plätze laut Spielstand (KoopSnapshot._decode_recruiters); dort bleibt allies 0
var held := 0
## Tests und Figurenfoto: geworfene Karten, Abgeworbene, Schläge der Abgeworbenen, gefallene, zurückgekehrte (wieder Gegner),
## hinter einer Wand oder von weit weg zurückgeholte in dieser Runde und Zielsuchen der Abgeworbenen
var thrown := 0
var recruits := 0
var ally_hits := 0
var fallen := 0
var returned := 0
var fetched := 0
var seeks := 0
var talk := 4.0
var said_start := false
## Ziele der laufenden Salve, bis die nächste beginnt: Trifft die erste Karte vor GAP, flöge die nächste sonst wieder auf
## denselben (an seiner Treffersperre wirkungslos, Review PR #63). Ziele fliegender Karten früherer Salven stehen in card_aim;
## eine gemeinsame Liste bis zur letzten Landung hielte bei sich überlappenden Salven alte Ziele gesperrt (Review PR #68)
## (Platz und Kennung, fest angelegt, _taken_count gilt)
var _taken := PackedInt32Array()
var _taken_serial := PackedInt32Array()
var _taken_count := 0


func _init() -> void:
	for buffer in [card_x, card_y, card_dx, card_dy, card_t]:
		buffer.resize(MAX_CARDS)
	card_t.fill(99.0)
	card_aim.resize(MAX_CARDS)
	_taken.resize(MAX_CARDS)
	_taken_serial.resize(MAX_CARDS)
	card_aim_serial.resize(MAX_CARDS)
	for buffer in [ally_slot, ally_serial, ally_mark, ally_target, ally_target_serial]:
		buffer.resize(MAX_ALLIES)
	ally_clock.resize(MAX_ALLIES)
	ally_hurt.resize(MAX_ALLIES)
	ally_wait.resize(MAX_ALLIES)


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Höchstens so viele Abgeworbene gleichzeitig.
func cap() -> int:
	return clampi(int(stats.get("cap", 3)), 1, MAX_ALLIES)


## Bis wann ein jetzt Abgeworbener für das Team kämpft (Übernahme: bis zu seinem Ende).
func turn_until() -> float:
	return INF if evolved else game.time + TURN * duration()


func update(dt: float) -> void:
	if not game.replica:
		_keep_allies(dt)
	timer -= dt
	# Die nächste Salve erst, wenn die laufende geworfen ist: Bei kurzer Abklingzeit und vielen Karten verwarf sie sonst die
	# letzten (Review PR #68)
	if timer <= 0.0 and volley == 0:
		volley = amount()
		volley_timer = 0.0
		volley_thrown = 0
		timer = cooldown()
		_taken_count = 0
	if volley > 0:
		volley_timer -= dt
		if volley_timer <= 0.0:
			if _throw():
				volley -= 1
				volley_thrown += 1
				# Mit dem Überschuss: im Mittel genau GAP, nicht auf ganze Schritte aufgerundet
				volley_timer += GAP
			else:
				# Kein Ziel mehr (keiner im Umkreis, oder alle haben schon eine Karte): Salve aus. Bald neu versuchen nur, wenn
				# noch keine Karte flog; sonst gilt die Abklingzeit der Salve (Review PR #63)
				volley = 0
				if volley_thrown == 0:
					timer = minf(timer, RETRY)
	_fly(dt)
	if not game.replica:
		_chat(dt)
	queue_redraw()


## Eine Karte zum nächsten, der noch keine bekommen hat: lieber einen, der abgeworben werden kann (solange Platz ist). Mit
## Mauern nur, wer frei zu treffen ist (Würfe enden an Wänden, Walls.SHOT, wie Weapon.crowd_direction). Geräte (Briefkästen
## der Holding, Anker des Lock-in) nur, wenn sonst keiner da ist: Schaden ja, Abwerben nie (Review PR #63). Gegner der anderen
## Ebene (Reality Shift) nie.
func _throw() -> bool:
	var enemies := game.enemies
	var p := holder.position
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer()
	# Im Abbild zählen die belegten Plätze des Servers, sonst wählte der Gast bei voller Grenze andere Ziele (Review PR #63)
	var room := (held if game.replica else allies) + _cards_in_air() < cap()
	var best := -1
	var best_d2 := INF
	var best_any := -1
	var best_any_d2 := INF
	var best_gadget := -1
	var best_gadget_d2 := INF
	for slot in enemies.query_circle_wide(p.x, p.y, SEEK, false):
		if _in_volley(slot) or _aimed_at(slot) or (layer >= 0 and enemies.phased(slot, layer)):
			continue
		var ox := enemies.px[slot] - p.x
		var oy := enemies.py[slot] - p.y
		var d2 := ox * ox + oy * oy
		if enemies.flags[slot] & EnemyTypes.F_GADGET:
			if d2 < best_gadget_d2 and (not walled or walls.clear(p, Vector2(enemies.px[slot], enemies.py[slot]), Walls.SHOT)):
				best_gadget_d2 = d2
				best_gadget = slot
			continue
		var nearer := d2 < best_any_d2
		var nearer_turn := room and d2 < best_d2 and enemies.can_turn(slot)
		if not (nearer or nearer_turn):
			continue
		if walled and not walls.clear(p, Vector2(enemies.px[slot], enemies.py[slot]), Walls.SHOT):
			continue
		if nearer:
			best_any_d2 = d2
			best_any = slot
		if nearer_turn:
			best_d2 = d2
			best = slot
	if best < 0:
		best = best_any
	if best < 0:
		best = best_gadget
	if best < 0:
		return false
	var dir := Vector2(enemies.px[best] - p.x, enemies.py[best] - p.y).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var k := card_next
	card_next = (card_next + 1) % MAX_CARDS
	card_x[k] = p.x
	card_y[k] = p.y
	card_dx[k] = dir.x
	card_dy[k] = dir.y
	card_t[k] = 0.0
	card_aim[k] = best
	card_aim_serial[k] = enemies.serial[best]
	if _taken_count < MAX_CARDS:
		_taken[_taken_count] = best
		_taken_serial[_taken_count] = enemies.serial[best]
		_taken_count += 1
	thrown += 1
	Sfx.play("throw", 1.6, -12.0)
	return true


## Hat er in dieser Salve schon eine Karte bekommen (Platz und Kennung)?
func _in_volley(slot: int) -> bool:
	var tag := game.enemies.serial[slot]
	for n in _taken_count:
		if _taken[n] == slot and _taken_serial[n] == tag:
			return true
	return false


## Fliegt eine Karte auf diesen Gegner zu (Platz und Kennung)?
func _aimed_at(slot: int) -> bool:
	var tag := game.enemies.serial[slot]
	for k in MAX_CARDS:
		if card_t[k] < CARD_LIFE and card_aim[k] == slot and card_aim_serial[k] == tag:
			return true
	return false


## Karten in der Luft (zählen für die Grenze schon mit, sonst flögen mehr los, als Platz ist).
func _cards_in_air() -> int:
	var count := 0
	for k in MAX_CARDS:
		if card_t[k] < CARD_LIFE:
			count += 1
	return count


## Karten fliegen geradeaus; die erste Berührung wirbt ab (Platz frei, gewöhnlicher Finance Bro) oder trifft. An einer Wand
## endet die Karte, getroffen wird nur, wer davor steht (Walls.shot_stop wie beim Tacker). Gegner der anderen Ebene (Reality
## Shift, Enemies.phased) zählen nicht als Berührung: Die Karte fliegt bis zum ersten, der zu treffen ist (Review PR #63).
func _fly(dt: float) -> void:
	var enemies := game.enemies
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer()
	var pace := CARD_SPEED * speed()
	for k in MAX_CARDS:
		if card_t[k] >= CARD_LIFE:
			continue
		card_t[k] += dt
		# Im Abbild nächst der Bildmitte (Metaverse): Nach einem Portalwechsel liegen die Gegner dort (WrapRule.apply), die
		# Karte flöge sonst im alten Abbild weiter und verfehlte ihr Ziel (Review PR #68)
		var from := near_view(Vector2(card_x[k], card_y[k]))
		var to := from + Vector2(card_dx[k], card_dy[k]) * pace * dt
		var walled_off := false
		if walled:
			var stop := walls.shot_stop(from, to)
			if stop <= 1.0:
				to = from.lerp(to, stop)
				walled_off = true
		card_x[k] = to.x
		card_y[k] = to.y
		var count := swept_hits(from, to, CARD_R, true)
		var slot := -1
		for n in count:
			if layer < 0 or not enemies.phased(swept_slots[n], layer):
				slot = swept_slots[n]
				break
		if slot < 0:
			if walled_off:
				card_t[k] = 99.0
			continue
		card_t[k] = 99.0
		if game.replica:
			continue
		if allies < cap() and enemies.can_turn(slot):
			_recruit(slot)
		else:
			# Ohne Sperrzeit: Jede Karte trifft nur einmal und ist dann weg; eine Sperre verwarf sonst die nächste Karte einer
			# Salve auf denselben Boss (GAP) und die Schläge der Abgeworbenen (Review PR #68)
			enemies.hit(slot, damage(), source, from.x, from.y, 20.0, 0.0)


## Wechselt die Seite: doppeltes Leben, ein grüner Ruf, kämpft ab jetzt für das Team.
func _recruit(slot: int) -> void:
	var enemies := game.enemies
	if not enemies.recruit(slot, turn_until()):
		return
	enemies.hp[slot] = enemies.hp_max[slot] * ALLY_HP
	var k := allies
	ally_slot[k] = slot
	ally_serial[k] = enemies.serial[slot]
	ally_mark[k] = enemies.turn_mark[slot]
	ally_target[k] = -1
	ally_clock[k] = ALLY_HIT * 0.5
	ally_hurt[k] = HURT_CHECK
	ally_wait[k] = 0.0
	allies += 1
	recruits += 1
	Sfx.play("kasse", 1.4, -10.0)
	game.effects.text(enemies.px[slot] - 20.0, enemies.py[slot] - 28.0, Lang.t(TURN_LINE), GREEN)


## Abgeworbene führen: wer fiel oder wessen Zeit ablief, geht aus der Liste; die anderen suchen sich Gegner, laufen, schlagen
## zu und nehmen Schaden von denen, die sie berühren. Den Ablauf wickelt meist schon Enemies.update ab (Enemies.turn_back,
## auch solange diese Waffe still steht); wer inzwischen neu angeworben wurde (andere Nummer), gehört nicht mehr hierher.
func _keep_allies(dt: float) -> void:
	var enemies := game.enemies
	var now := game.time
	var k := 0
	while k < allies:
		var slot := ally_slot[k]
		var alive := enemies.state[slot] == Enemies.ALIVE and enemies.serial[slot] == ally_serial[k]
		var ours := alive and enemies.turn_mark[slot] == ally_mark[k]
		if not ours or enemies.turned[slot] <= now:
			if ours:
				# Zeit abgelaufen: wieder Gegner, mit höchstens vollem Leben
				if enemies.turned[slot] > 0.0:
					enemies.turn_back(slot)
				returned += 1
			elif not alive:
				fallen += 1
			_drop(k)
			continue
		if _ally_step(k, dt):
			_drop(k)
			continue
		k += 1


## Einen aus der Liste nehmen (der letzte rückt auf seinen Platz).
func _drop(k: int) -> void:
	allies -= 1
	ally_slot[k] = ally_slot[allies]
	ally_serial[k] = ally_serial[allies]
	ally_mark[k] = ally_mark[allies]
	ally_target[k] = ally_target[allies]
	ally_target_serial[k] = ally_target_serial[allies]
	ally_clock[k] = ally_clock[allies]
	ally_hurt[k] = ally_hurt[allies]
	ally_wait[k] = ally_wait[allies]


## Ein Abgeworbener für einen Schritt; liefert true, wenn er dabei fiel. Mit Mauern: Ziele nur mit freier Bahn (Walls.WALK,
## keine Schläge durch Wände), zurück zu Jannik um die Wände herum (Walls.route, ein Weg für alle zu Janniks Platz). Ist er
## weiter als die Leine und eine Wand dazwischen (Jannik lief weiter) oder weiter als FAR, steht er gleich wieder neben Jannik
## (_fetch, wie der Saugroboter): Sonst hinge er für den Rest der Runde zurück und hielte seinen Platz in cap() besetzt.
## Reality Shift: Gegner der anderen Ebene (Enemies.phased) geht er nicht an und nimmt von ihnen keinen Schaden, wie eine
## Figur (Enemies._touch_player); nach einem Ebenenwechsel sucht er gleich ein neues Ziel (Review PR #63).
func _ally_step(k: int, dt: float) -> bool:
	var enemies := game.enemies
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer()
	var slot := ally_slot[k]
	var at := Vector2(enemies.px[slot], enemies.py[slot])
	# Metaverse: Jannik und Ziel im Abbild nächst dem Abgeworbenen (kürzester Weg über den Torus). Nach einem Portalwechsel
	# legt WrapRule.apply ihn sonst eine Weltbreite weg, und die Leine holte ihn mitten aus dem Kampf (Review PR #68)
	var guard := _near(holder.position, at)
	var gap := at.distance_to(guard)
	var far := gap > LEASH
	if far and (gap > FAR or walled and not walls.clear(at, guard, Walls.WALK)):
		at = _fetch(k)
		far = false
	var target := ally_target[k]
	# Mit Kennung: Fiel das Ziel und wurde sein Platz neu vergeben (etwa in einer Waffenpause), ist das ein anderer
	if target >= 0 and (enemies.serial[target] != ally_target_serial[k] or not enemies.is_alive(target) \
			or enemies.is_turned(target) \
			or layer >= 0 and enemies.phased(target, layer) \
			or _near(Vector2(enemies.px[target], enemies.py[target]), at).distance_to(at) > ALLY_SEEK * 1.3 \
			or walled and not walls.clear(at, Vector2(enemies.px[target], enemies.py[target]), Walls.WALK)):
		target = -1
	ally_wait[k] -= dt
	if far:
		target = -1
	elif target < 0 and ally_wait[k] <= 0.0:
		target = _seek(k, at)
		if target < 0:
			ally_wait[k] = SEEK_PAUSE + SEEK_STAGGER * (k % 4)
	ally_target[k] = target
	if target >= 0:
		ally_target_serial[k] = enemies.serial[target]
	# Laufen: zum Ziel, sonst neben Jannik (je einer auf seinem Platz im Kreis; liegt der hinter einer Wand, zu Jannik selbst)
	var goal := guard + Vector2.from_angle(TAU * k / maxf(1.0, allies)) * ESCORT
	var reach := 8.0
	if target >= 0:
		goal = _near(Vector2(enemies.px[target], enemies.py[target]), at)
		reach = enemies.radius[target] + enemies.radius[slot] + ALLY_REACH
	elif walled and not walls.clear(guard, goal, Walls.WALK):
		goal = guard
		reach = ESCORT
	var off := goal - at
	var d := off.length()
	var pace := maxf(enemies.speed[slot], ALLY_SPEED)
	if d > reach:
		var way := off / d
		if walled and target < 0 and not walls.clear(at, goal, Walls.WALK):
			var around := walls.route(at, guard)
			if around != Vector2.ZERO:
				way = around
		var go := way * minf(pace, (d - reach) / maxf(dt, 0.001))
		enemies.steer_x[slot] = go.x
		enemies.steer_y[slot] = go.y
	else:
		enemies.steer_x[slot] = 0.0
		enemies.steer_y[slot] = 0.0
	# Zuschlagen
	ally_clock[k] -= dt
	if target >= 0 and d <= reach + 2.0 and ally_clock[k] <= 0.0:
		# Ohne Sperrzeit (die Uhr gibt den Takt vor): Karten und Abgeworbene teilen die Quelle und verwarfen sonst
		# gegenseitig ihre Treffer, etwa wenn nur noch ein Boss in Reichweite steht. Die Uhr läuft erst nach einem Treffer
		# neu, ein abgelehnter wird im nächsten Schritt nachgeholt (Review PR #68)
		if enemies.hit(target, damage(), source, at.x, at.y, ALLY_KNOCK, 0.0):
			ally_clock[k] = ALLY_HIT
			ally_hits += 1
			game.effects.spark(goal.x - off.x / maxf(d, 1.0) * enemies.radius[target],
				goal.y - off.y / maxf(d, 1.0) * enemies.radius[target])
	# Wer ihn berührt, setzt ihm zu (wie einer Figur: höchstens einmal je HURT_CHECK)
	ally_hurt[k] -= dt
	if ally_hurt[k] <= 0.0:
		ally_hurt[k] = HURT_CHECK
		var blow := 0.0
		for other in enemies.query_circle_wide(at.x, at.y, enemies.radius[slot], false):
			# Dieselben Kontaktregeln wie bei einer Figur (Enemies.touch_harmless: wer springt, Jetskis außerhalb des Rammens,
			# Handelsstopp; Review PR #68)
			if not (enemies.flags[other] & (EnemyTypes.F_GADGET | EnemyTypes.F_DREAM | EnemyTypes.F_HOLLOW)) \
					and not (layer >= 0 and enemies.phased(other, layer)) and not enemies.touch_harmless(other):
				blow += enemies.power[other]
		if blow > 0.0:
			enemies.hp[slot] -= blow * ALLY_HURT
			enemies.flash[slot] = 0.1
			if enemies.hp[slot] <= 0.0:
				enemies.kill(slot)
				fallen += 1
				return true
	return false


## Im Metaverse das Abbild von p nächst at (kürzester Weg über den Torus), sonst p; Rack 42 faltet nicht (Game.fold).
func _near(p: Vector2, at: Vector2) -> Vector2:
	return p if game.wrap == null else game.fold(p, at)


## Nächster Gegner um den Abgeworbenen, den noch keiner der anderen angeht (nie Geräte, Automaten, Halluzinierte, nie Gegner
## der anderen Ebene beim Reality Shift; mit Mauern nur mit freier Bahn).
func _seek(k: int, at: Vector2) -> int:
	var enemies := game.enemies
	var walls := game.walls
	var walled := walls != null and walls.active()
	var layer := game.bosses.shift_layer()
	var best := -1
	var best_d2 := INF
	seeks += 1
	for slot in enemies.query_circle_wide(at.x, at.y, ALLY_SEEK, false):
		if enemies.flags[slot] & (EnemyTypes.F_GADGET | EnemyTypes.F_DREAM | EnemyTypes.F_HOLLOW) \
				or layer >= 0 and enemies.phased(slot, layer):
			continue
		var ox := enemies.px[slot] - at.x
		var oy := enemies.py[slot] - at.y
		var d2 := ox * ox + oy * oy
		if d2 >= best_d2:
			continue
		var taken := false
		for n in allies:
			if n != k and ally_target[n] == slot:
				taken = true
				break
		if taken:
			continue
		if walled and not walls.clear(at, Vector2(enemies.px[slot], enemies.py[slot]), Walls.WALK):
			continue
		best_d2 = d2
		best = slot
	return best


## Abgeworbenen k neben Jannik stellen (auf seinen Platz im Kreis; liegt der hinter einer Wand, auf Janniks Platz, von dem
## ihn das Hinausschieben freistellt), ohne Schwung, Ziel neu. Liefert die neue Lage.
func _fetch(k: int) -> Vector2:
	var enemies := game.enemies
	var slot := ally_slot[k]
	var guard := holder.position
	var at := guard + Vector2.from_angle(TAU * k / maxf(1.0, allies)) * ESCORT
	var walls := game.walls
	if walls != null and walls.active() and not walls.clear(guard, at, Walls.WALK):
		at = guard
	if game.obstacles != null:
		at = game.obstacles.push_out(at.x, at.y, enemies.radius[slot])
	enemies.px[slot] = at.x
	enemies.py[slot] = at.y
	enemies.last_x[slot] = at.x
	enemies.last_y[slot] = at.y
	enemies.kx[slot] = 0.0
	enemies.ky[slot] = 0.0
	ally_target[k] = -1
	fetched += 1
	return at


## Ab und zu ein Spruch über Jannik. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	talk -= dt
	if talk <= 0.0:
		var words := TAKEOVER_START if evolved else START
		if said_start:
			words = LINES[game.rng.randi() % LINES.size()]
		said_start = true
		talk = game.rng.randf_range(35.0, 55.0)
		game.effects.text(holder.position.x, holder.position.y - 30.0, Lang.t(words), GREEN.lightened(0.3))


func evolve() -> void:
	super.evolve()
	said_start = false
	talk = minf(talk, 1.0)
	# Die schon Abgeworbenen bleiben jetzt auch: nur, wer noch lebt, noch abgeworben ist und noch zu dieser Anwerbung gehört.
	# Stand die Waffe still (Investitionsstopp, Jannik am Boden), kann die Liste veraltet sein: Der Platz eines Gefallenen
	# gehört womöglich schon einem neuen Gegner, der sonst für immer unverwundbar bliebe (Review PR #63)
	var enemies := game.enemies
	var now := game.time
	for k in allies:
		var slot := ally_slot[k]
		if enemies.state[slot] == Enemies.ALIVE and enemies.serial[slot] == ally_serial[k] \
				and enemies.turn_mark[slot] == ally_mark[k] and enemies.turned[slot] > now:
			enemies.turned[slot] = INF
			enemies.turn_live = INF


## Die Karten (kleine Visitenkarten aus items.png, entwickelt mit grünem Rand).
func _draw() -> void:
	var items := Art.ITEMS
	var pic := Art.item_rect("visitenkarte_gold" if evolved else "visitenkarte")
	for k in MAX_CARDS:
		if card_t[k] >= CARD_LIFE:
			continue
		var spot := near_view(Vector2(card_x[k], card_y[k]))
		draw_texture_rect_region(items, Rect2(spot.x - 8.0, spot.y - 8.0, 16.0, 16.0), pic)
