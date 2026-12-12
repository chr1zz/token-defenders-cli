class_name InternAura
extends RefCounted
## Auren der Praktikanten (seit 0.32, Interns): eine je Praktikant, solange er mitläuft (Game.interns_with). Werte der
## Figur (cooldown, luck, magnet, heal, speed) rechnet Inventory.recompute mit (bonus), für jede Figur des Teams; was im
## Kreis um die Figur wirkt (slow, push, burn), macht apply_to in jedem Spielschritt (Internship.update, nicht im Abbild)
## um jede stehende Figur, im Koop also um jede ihren eigenen Kreis (Schreck und Abwärme im selben Takt für alle). Der
## Stop-Loss (Ronja, Handelssaal) greift beim Treffer (stop_loss aus Game.hurt_player), je Figur mit eigener Sperrzeit.

## Eigene Trefferquelle für die Abwärme (Waffen: 0 bis 47, Game.SPECIAL_SOURCE 63)
const SOURCE := Enemies.SOURCES - 2
## Spukgestalt: ein Schreck alle so viele Sekunden. Ein Dauerschub hätte Nahkämpfer ganz vom Leib gehalten.
const SCARE := 2.5
## Abwärme: Schaden in Schüben so vieler Sekunden; Stolperfalle: so lange bremst es nach, wenn einer den Kreis verlässt
const BURN_TICK := 0.5
const SLOW_HOLD := 0.3
## Stop-Loss: Drückt ein Treffer das Leben unter diesen Anteil (und nicht auf null: eine Kurslücke fängt keine Order ab),
## ist die Figur so viele Sekunden unverwundbar, wie der Praktikant als value hat (Player.safe_time, blinkt wie nach dem
## Aufstehen). Danach je Figur STOP_LOSS_EVERY Sekunden Sperre.
const STOP_LOSS_AT := 0.3
const STOP_LOSS_EVERY := 60.0

var game: Game
## Wann der letzte Schreck oder Schub war (Spielzeit je Kennung), fürs Bild des Kreises (Internship)
var pulsed := {}
var _next := {}


## Summe der Werte aller mitlaufenden Praktikanten mit dieser Aura (0 ohne).
static func bonus(game_: Game, kind: String) -> float:
	var total := 0.0
	if game_ == null:
		return total
	for id in game_.interns_with:
		var entry := Interns.get_intern(str(id))
		if entry.get("aura", "") == kind:
			total += float(entry["value"])
	return total


## Stop-Loss nach einem Treffer an who (Game.hurt_player, nur wo gerechnet wird): unter STOP_LOSS_AT des vollen Lebens,
## noch stehend und ohne Sperre Schutzzeit, Ansage über der Figur, der Kreis leuchtet auf. Liefert, ob er auslöste.
func stop_loss(who: Player) -> bool:
	if who.downed or who.hp <= 0.0 or who.hp >= who.max_hp * STOP_LOSS_AT or game.time < who.stop_loss_ready:
		return false
	var seconds := bonus(game, "stoploss")
	if seconds <= 0.0:
		return false
	who.safe_time = maxf(who.safe_time, seconds)
	who.stop_loss_ready = game.time + STOP_LOSS_EVERY
	var color := Color.WHITE
	for id in game.interns_with:
		var entry := Interns.get_intern(str(id))
		if entry.get("aura", "") == "stoploss":
			pulsed[id] = game.time
			color = entry["color"]
	game.effects.text(who.position.x - 26.0, who.position.y - 30.0, Lang.t("Stop-Loss!"), color)
	Sfx.play("schild")
	return true


## Die Aura um eine Figur (allein spielt sie so).
func apply(figure: Player) -> void:
	apply_to([figure])


## Die Auren um alle stehenden Figuren aus figures. Der Takt (Schreck, Abwärme) gilt je Praktikant für alle Kreise zugleich.
## Jeden Spielschritt gerufen: Ohne Mitlaufende oder ohne stehende Figur kehrt es gleich zurück, ohne etwas anzulegen.
func apply_to(figures: Array) -> void:
	if game.replica or game.interns_with.is_empty() or not _any_standing(figures):
		return
	var e := game.enemies
	for id in game.interns_with:
		var entry := Interns.get_intern(str(id))
		var radius := float(entry.get("radius", 0.0))
		match str(entry.get("aura", "")):
			"slow":
				# Wie das gelbe Feld der Risikomatrix: aus eigener Kraft auf Enemies.SLOW_PACE
				var until := game.time + SLOW_HOLD
				for figure: Player in figures:
					if figure.downed:
						continue
					for slot in e.query_circle(figure.position.x, figure.position.y, radius, false):
						e.slowed[slot] = maxf(e.slowed[slot], until)
			"push":
				if game.time < float(_next.get(id, 0.0)):
					continue
				_next[id] = game.time + SCARE
				pulsed[id] = game.time
				var push := float(entry["value"])
				for figure: Player in figures:
					if figure.downed:
						continue
					for slot in e.query_circle(figure.position.x, figure.position.y, radius, false):
						if e.resist[slot] >= 1.0:
							continue
						var away := Vector2(e.px[slot], e.py[slot]) - figure.position
						if away.length() < 0.01:
							away = Vector2.RIGHT
						var kick := away.normalized() * push * (1.0 - e.resist[slot])
						e.kx[slot] += kick.x
						e.ky[slot] += kick.y
			"burn":
				if game.time < float(_next.get(id, 0.0)):
					continue
				_next[id] = game.time + BURN_TICK
				pulsed[id] = game.time
				for figure: Player in figures:
					if figure.downed:
						continue
					var amount := float(entry["value"]) * BURN_TICK * figure.might
					for slot in e.query_circle(figure.position.x, figure.position.y, radius, false):
						e.hit(slot, amount, SOURCE, figure.position.x, figure.position.y, 0.0, BURN_TICK * 0.9)


## Steht von diesen Figuren mindestens eine (nicht am Boden)?
static func _any_standing(figures: Array) -> bool:
	for figure: Player in figures:
		if not figure.downed:
			return true
	return false
