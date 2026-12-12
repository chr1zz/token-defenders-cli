extends HumanPilot
## Pilot der Token Defenders CLI (tools/cli/td_cli.gd, docs/token-defenders-cli.md): läuft wie das Spielermodell auf Profi mit Gamepad, aber
## jede Wahl beim Aufstieg und jedes Neuwürfeln entscheidet das Sprachmodell über CliRun.offer. Nur
## Angebote aus lauter Extras nimmt er selbst, wie das Spiel es für Menschen tut (Game._offer, _pick_extra). Die
## Stellschrauben der Taktik (CliRun.TACTICS) setzt CliRun in traits; Reaktion, Takt, Sicht und Aussetzer bleiben
## die des Profis.

## CliRun dieser Runde (ohne Typ: das Skript liegt unter tools/ und hat keinen class_name)
var run: RefCounted
## Wahl, die das Modell schon in wants_reroll getroffen hat (−1: keine)
var _pending := -1


func _init(game_: Game, run_: RefCounted) -> void:
	super(game_, 0, "profi", "gamepad", 100)
	run = run_


func wants_reroll(options: Array[Dictionary]) -> bool:
	_pending = -1
	if _only_extras(options):
		return false
	var reply: Dictionary = run.offer(options, true)
	if reply.get("reroll", false):
		return true
	_pending = int(reply.get("pick", 0))
	return false


func choose(options: Array[Dictionary]) -> int:
	if _pending >= 0:
		var picked := _pending
		_pending = -1
		return clampi(picked, 0, options.size() - 1)
	if _only_extras(options):
		return super(options)
	var reply: Dictionary = run.offer(options, false)
	return clampi(int(reply.get("pick", 0)), 0, options.size() - 1)


static func _only_extras(options: Array[Dictionary]) -> bool:
	return options.all(func(option: Dictionary) -> bool: return option["type"] == "extra")
