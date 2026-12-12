class_name ModelFoes
extends RefCounted
## Gegner der Singularität mit eigenem Verhalten: der Agent (EnemyTypes.AGENT; docs/konzept-singularitaet.md). Er kopiert
## die Fähigkeit des nächsten Gegners in REACH und wechselt dafür seinen Stil (Tactics): Sprung (LUNGE), Ansturm (CHARGE),
## Rutschen (GLIDE), Folie und Meeting (KEEP). Was er gerade kann, zeigt ein Zeichen über seinem Kopf (Hazards); seine
## Fähigkeiten kündigt Tactics an wie beim Original, die Bots sehen sie wie jede andere Gefahr.
##
## Nur auf dem Server bzw. am Gerät (TemperatureRule.update ruft update), online geht der Stil im Zusatzbyte des
## Spielstands mit (KoopSnapshot, Enemies.replicate). Eigener Zufall (TemperatureRule.rng), der Rundenzufall bleibt unberührt.

## Fähigkeiten, die ein Agent kopiert; ein halluzinierter nur die ohne eigene Gefahr (TemperatureRule.DREAM_STYLES)
const COPY := [EnemyTypes.Style.LUNGE, EnemyTypes.Style.CHARGE, EnemyTypes.Style.GLIDE, EnemyTypes.Style.KEEP]
const REACH := 120.0
## So oft sieht sich jeder Agent um (Sekunden), nur während er jagt
const EVERY := 1.0
## Pause nach dem Kopieren, bevor er die neue Fähigkeit zum ersten Mal einsetzt (so sieht man erst das Zeichen)
const FIRST := Vector2(1.5, 2.5)
## So lange behält er eine kopierte Fähigkeit mindestens (sonst wechselte das Zeichen im Gedränge jede Sekunde)
const HOLD := 5.0

var game: Game
## Wie oft kopiert wurde (Tests, balance.gd)
var copies := 0
var _clock := 0.0
## Platz → [Nummer des Gegners auf dem Platz (Enemies.serial), bis wann er behält]
var _held := {}


func _init(game_: Game) -> void:
	game = game_


func update(dt: float) -> void:
	_clock -= dt
	if _clock > 0.0:
		return
	_clock = EVERY
	var e := game.enemies
	var reach2 := REACH * REACH
	for i in e.high:
		if e.state[i] != Enemies.ALIVE or e.kind[i] != EnemyTypes.AGENT or e.act[i] != Tactics.CHASE:
			continue
		var held: Array = _held.get(i, [])
		if not held.is_empty() and int(held[0]) == e.serial[i] and float(held[1]) > game.time:
			continue
		var dreamt := e.flags[i] & EnemyTypes.F_DREAM != 0
		var best := -1
		var best_d2 := reach2
		for j in e.high:
			if j == i or e.state[j] != Enemies.ALIVE or e.kind[j] == EnemyTypes.AGENT:
				continue
			if e.flags[j] & (EnemyTypes.F_DREAM | EnemyTypes.F_BOSS | EnemyTypes.F_PROP | EnemyTypes.F_GADGET | EnemyTypes.F_RING):
				continue
			var st := e.style[j]
			if not COPY.has(st) or (dreamt and not TemperatureRule.DREAM_STYLES.has(st)):
				continue
			var d2 := (e.px[j] - e.px[i]) * (e.px[j] - e.px[i]) + (e.py[j] - e.py[i]) * (e.py[j] - e.py[i])
			if d2 < best_d2:
				best_d2 = d2
				best = j
		if best >= 0 and e.style[best] != e.style[i]:
			copy(i, e.style[best])


## Agent i übernimmt diesen Stil: frisch ansetzen, erste Pause, Funken und kurzer Spruch.
func copy(i: int, st: int) -> void:
	var e := game.enemies
	e.style[i] = st
	e.ax[i] = 0.0
	e.ay[i] = 0.0
	e.act_time[i] = 0.0
	e.turn[i] = 0
	var rng := game.temperature.rng if game.temperature != null else game.rng
	e.cool[i] = rng.randf_range(FIRST.x, FIRST.y)
	copies += 1
	_held[i] = [e.serial[i], game.time + HOLD]
	game.effects.spark(e.px[i], e.py[i] - e.radius[i])
	if rng.randf() < 0.3:
		game.effects.say(i, Lang.t("Kopiert."))
