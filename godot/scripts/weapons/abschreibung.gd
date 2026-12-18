class_name Abschreibung
extends Weapon
## Abschreibung (Ricarda): schreibt die nächsten Finance Bros ab. Wer abgeschrieben ist, verliert im
## halben Sekundentakt Leben, linear wie in der Buchhaltung: einen festen Betrag (damage) und einen Anteil
## seines Werts (share, vom vollen Leben; bei Elite und Bossen ein Zehntel davon), und trägt so lange einen
## roten Strich. Mit dem Noise-Cancelling wird daraus die Sonderabschreibung: mehr, höher und länger, und wer
## nur noch wenig wert ist (keine Elite, kein Boss), ist auf einen Schlag ganz abgeschrieben.
##
## Gäste im Online-Koop rechnen nichts aus (Enemies.hit trifft dort nicht), sie zeichnen nur Striche:
## Ziele werden deshalb über enemies.high gesucht, nicht über das Raster, das es bei Gästen nicht gibt.

const BASE := {"damage": 3.0, "share": 0.03, "cooldown": 1.6, "amount": 2, "duration": 3.0}
const UPGRADES := [{"amount": 1}, {"share": 0.01}, {"duration": 1.0}, {"amount": 1}, {"damage": 3.0, "share": 0.01},
	{"cooldown": -0.3}, {"amount": 1, "share": 0.01}]
const EVOLVED := {"damage": 12.0, "share": 0.08, "cooldown": 1.0, "amount": 7, "duration": 4.0}
## Einzahl und Mehrzahl, deutsch und englisch
const WORDS := ["Abschreibung", "Abschreibungen", "write-off", "write-offs", "amortización", "amortizaciones", "笔核销", "笔核销", "depreciação", "depreciações", "減価償却", "減価償却"]
## Takt der Abschreibung und Reichweite beim Aussuchen
const TICK := 0.5
const RANGE := 190.0
## Sonderabschreibung: Wer weniger als diesen Anteil seines Lebens hat, ist sofort weg
const WRITE_DOWN := 0.3
## Elite und Bosse verlieren nur diesen Bruchteil vom Anteil am Wert
const TOUGH_SHARE := 0.1
const FLICK := 0.18
const RED := Color(0.88, 0.16, 0.18)
## Was Ricarda ab und zu sagt
const LINES := ["Ohne Beleg keine Buchung!", "Das ist nicht abzugsfähig!", "Wer hat das falsch kontiert?",
	"Linear abgeschrieben!"]

## Abgeschriebene Gegner: Platz -> [Seriennummer (Enemies.serial), Takte übrig, Zeit bis zum nächsten Takt]
var marks := {}
## Federstriche von Ricarda zum Ziel: [x, y, Alter]
var flicks: Array = []
var talk := 20.0


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


func update(dt: float) -> void:
	var enemies := game.enemies
	timer -= dt
	if timer <= 0.0:
		timer = cooldown()
		var targets := _targets(amount())
		# Wirkdauer der Figur verlängert die Abschreibung um ganze Takte
		var ticks := maxi(1, roundi(duration() / TICK))
		for slot: int in targets:
			marks[slot] = [enemies.serial[slot], ticks, 0.0]
			flicks.append([enemies.px[slot], enemies.py[slot] - enemies.lift[slot], 0.0])
		if not targets.is_empty():
			Sfx.play("throw", game.rng.randf_range(1.25, 1.4))
	for slot: int in marks.keys():
		var mark: Array = marks[slot]
		if enemies.state[slot] != Enemies.ALIVE or enemies.serial[slot] != mark[0]:
			marks.erase(slot)
			continue
		mark[2] -= dt
		if mark[2] <= 0.0:
			mark[2] += TICK
			mark[1] -= 1
			_book(slot)
			if mark[1] <= 0:
				marks.erase(slot)
	var k := 0
	while k < flicks.size():
		flicks[k][2] += dt
		if flicks[k][2] > FLICK:
			flicks.remove_at(k)
		else:
			k += 1
	_chat(dt)
	queue_redraw()


## Die nächsten count Finance Bros in Reichweite, die gerade nicht abgeschrieben werden.
func _targets(count: int) -> Array:
	var enemies := game.enemies
	var x := holder.position.x
	var y := holder.position.y
	var found: Array = []
	for i in enemies.high:
		# Abgeworbene (Abwerben) gehören zum Team
		if enemies.state[i] != Enemies.ALIVE or enemies.flags[i] & EnemyTypes.F_PROP or enemies.is_turned(i):
			continue
		if marks.has(i) and marks[i][0] == enemies.serial[i]:
			continue
		var ox := enemies.px[i] - x
		var oy := enemies.py[i] - y
		var d2 := ox * ox + oy * oy
		if d2 <= RANGE * RANGE:
			found.append([d2, i])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	return found.slice(0, count).map(func(pair: Array) -> int: return pair[1])


## Ein Takt: Leben abschreiben. Bei der Sonderabschreibung ist ein fast wertloser Finance Bro gleich ganz
## weg; über hit(), damit der Schaden der Waffe gutgeschrieben wird.
func _book(slot: int) -> void:
	var enemies := game.enemies
	var protected := EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_PROP
	var tough := (enemies.flags[slot] & protected) != 0
	var amount_now := tick_amount(game.bosses.write_off_base(slot), tough)
	if evolved and not tough and enemies.hp[slot] <= enemies.hp_max[slot] * WRITE_DOWN:
		amount_now = enemies.hp[slot] + 0.01
	enemies.hit(slot, amount_now, source, holder.position.x, holder.position.y, 0.0, 0.0)


## Schaden je Takt bei einem Gegner mit diesem vollen Leben: fester Betrag plus Anteil am Wert, beides mit
## dem Schaden der Figur (und der Fusion).
func tick_amount(full_hp: float, tough: bool) -> float:
	var share := float(stats.get("share", 0.0)) * (TOUGH_SHARE if tough else 1.0)
	return (float(stats["damage"]) + share * full_hp) * holder.might * (FUSION_DAMAGE if fused else 1.0)


## Ab und zu ein Spruch über Ricarda, solange sie abschreibt. Nur im Spiel selbst: Gäste bekommen
## den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica or marks.is_empty():
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(30.0, 50.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, RED.lightened(0.45))


func _draw() -> void:
	var enemies := game.enemies
	for slot: int in marks:
		if enemies.state[slot] != Enemies.ALIVE:
			continue
		var x := enemies.px[slot]
		var y := enemies.py[slot] - enemies.lift[slot]
		var r := enemies.radius[slot] + 2.0
		var a := 0.6 + 0.3 * sin(game.time * 9.0 + float(slot))
		# Rot durchgestrichen wie eine Buchung, die Sonderabschreibung doppelt
		draw_line(Vector2(x - r, y + 3.0), Vector2(x + r, y - 3.0), Color(RED, a), 2.0)
		if evolved:
			draw_line(Vector2(x - r, y + 7.0), Vector2(x + r, y + 1.0), Color(RED, a), 2.0)
	var from := holder.position + Vector2(0.0, -10.0)
	for flick in flicks:
		var u: float = flick[2] / FLICK
		var to := Vector2(flick[0], flick[1])
		draw_line(from, from.lerp(to, minf(1.0, u * 2.0)), Color(RED, 1.0 - u), 1.0)
