extends RefCounted
## Eine Runde in der Token Defenders CLI (docs/token-defenders-cli.md): Das Spielermodell auf Profi bewegt die Figur, ein Sprachmodell
## entscheidet Figur, Karte, Effort, jede Wahl beim Aufstieg, Neuwürfeln und die Taktik (TACTICS). Gefragt wird über
## oracle: eine Funktion Ereignis → Antwort (Dictionary, null bricht ab). Die Kommandozeile (tools/cli/td_cli.gd) fragt über
## stdin/stdout, das Nachspielen aus der Aufzeichnung, Tests mit festen Antworten. Gleicher Startwert und gleiche
## Antworten ergeben dieselbe Runde: Die Aufzeichnung (replay) ist Startwert, Einstellungen und Antworten, der
## Fingerabdruck fasst das Ergebnis zusammen; nachgespielt muss er gleich herauskommen (verify).

const CliPilot := preload("res://tools/cli/cli_pilot.gd")

const DT := 1.0 / 30.0
## Aufbau der Aufzeichnung; erhöhen, wenn sich ihre Bedeutung ändert (2: Startwert nie negativ, reine Extras nach
## Game._pick_extra)
const FORMAT := 2
## Größter Startwert: übersteht den Weg durch JSON (Kommazahl) ohne Verlust. Negative Startwerte würfelt Game.build()
## jedes Mal neu, sie wären nicht nachzuspielen.
const MAX_SEED := 9007199254740991
## Stellschrauben, die das Modell drehen darf, mit kleinstem und größtem Wert (HumanPilot.RANGES erklärt sie). Nur Taktik:
## Reaktion, Takt, Sicht, Vorausdenken und Aussetzer bleiben beim Profi, sonst gewänne ein übermenschlicher Pilot.
const TACTICS := {
	"engage": [5.0, 250.0],
	"caution": [0.05, 3.0],
	"margin": [0.5, 12.0],
	"greed": [0.5, 2.0],
	"kite": [0.0, 4.0],
	"commit": [0.0, 1.5],
	"composure": [0.3, 3.0],
	"patience": [0.0, 1.0],
	"stand_safe": [0.0, 3.0],
}
## Was die Stellschrauben bewirken, für das Modell (englisch: Sprachmodelle verstehen es am besten)
const TACTICS_HELP := {
	"engage": "distance in px the hero lets the horde approach so weapons hit (lower = closer, riskier)",
	"caution": "weight of danger versus loot (higher = more careful)",
	"margin": "distance in px below which enemies feel uncomfortably close (danger falls off exponentially beyond)",
	"greed": "appetite for tokens and loot",
	"kite": "how strongly the hero circles the horde instead of running straight away",
	"commit": "how much better another direction must be before turning (higher = steadier)",
	"composure": "at low health: above 1 more careful, below 1 more erratic",
	"patience": "bonus for standing still when nothing presses (0 = never stands)",
	"stand_safe": "only stand still if no enemy can arrive sooner than this many seconds",
}
## Standard: die Wertung „Singularität auf hoch, so früh wie möglich Feierabend“
const DEFAULTS := {"map": "singularitaet", "hero": "marius", "effort": "hoch", "seed": 1, "training": "voll",
	"checkin": 60}
const TRAININGS := ["ohne", "halb", "voll"]
## So oft darf eine Antwort ungültig sein, bevor die Runde abbricht
const MAX_TRIES := 5

var settings := {}
## Ereignis → Antwort (Dictionary) oder null (abbrechen)
var oracle: Callable
## Die gültigen Antworten in ihrer Reihenfolge, bereinigt (die Aufzeichnung)
var decisions: Array = []
## Warum die Runde vorzeitig endete ("" nicht)
var aborted := ""
var game: Game
var pilot: HumanPilot


## Einstellungen prüfen und vervollständigen; Fehlertext oder "".
func setup(given: Dictionary) -> String:
	settings = DEFAULTS.duplicate()
	for key in given:
		if not settings.has(key):
			return "unknown setting: %s" % key
		settings[key] = given[key]
	var given_seed: Variant = settings["seed"]
	if given_seed is String and (given_seed as String).is_valid_int():
		given_seed = (given_seed as String).to_int()
	var number := float(given_seed) if given_seed is int or given_seed is float else -1.0
	if number != floorf(number) or number < 0.0 or number > MAX_SEED:
		return "seed must be a whole number from 0 to %d" % MAX_SEED
	settings["seed"] = int(given_seed)
	settings["checkin"] = maxi(0, int(settings["checkin"]))
	if not Maps.LIST.any(func(map: Dictionary) -> bool: return map["id"] == settings["map"]):
		return "unknown map: %s" % settings["map"]
	if not Characters.playable().any(func(hero: Dictionary) -> bool: return hero["id"] == settings["hero"]):
		return "unknown hero: %s" % settings["hero"]
	if not Efforts.LIST.any(func(effort: Dictionary) -> bool: return effort["id"] == settings["effort"]):
		return "unknown effort: %s" % settings["effort"]
	if settings["training"] not in TRAININGS:
		return "training must be one of %s" % [TRAININGS]
	return ""


## Was das Modell vor der Wahl wissen muss: Karten, Figuren, Efforts, Stellschrauben samt Profi-Werten, Version.
static func info() -> Dictionary:
	var maps: Array = []
	for map in Maps.LIST:
		maps.append({"id": map["id"], "name": Lang.t(map["name"]), "tier": Maps.tier(map["id"]),
			"duty": Maps.has_duty(map["id"])})
	var heroes: Array = []
	for hero in Characters.playable():
		var weapon: String = hero.get("weapon", "")
		heroes.append({"id": hero["id"], "name": Lang.t(hero["name"]),
			"weapon": Lang.t(Items.WEAPONS[weapon]["name"]) if Items.WEAPONS.has(weapon) else ""})
	var efforts: Array = []
	for effort in Efforts.LIST:
		efforts.append(effort["id"])
	var tactics := {}
	var probe := HumanPilot.new(Game.new(1, false, ["marius"]), 0, "profi", "gamepad", 100)
	for key in TACTICS:
		tactics[key] = {"min": TACTICS[key][0], "max": TACTICS[key][1], "default": snappedf(probe.traits[key], 0.001),
			"help": TACTICS_HELP[key]}
	probe.game.free()
	return {"type": "info", "version": Changelog.current(), "format": FORMAT, "maps": maps, "heroes": heroes,
		"efforts": efforts, "trainings": TRAININGS, "tactics": tactics, "defaults": DEFAULTS}


## Die Runde spielen bis zum Ende; gibt das Endereignis samt Aufzeichnung zurück.
func run() -> Dictionary:
	game = Game.new(settings["seed"], false, [settings["hero"]], settings["map"], settings["effort"])
	game.skills.append(_training(settings["training"]))
	game.set_arsenal("alle")
	pilot = CliPilot.new(game, self)
	game.autopilot = pilot
	game.build()
	var event := _state("start")
	event["settings"] = settings.duplicate()
	ask(event, "start")
	var every := float(settings["checkin"])
	var next_checkin := every
	while game.state != Game.State.OVER and aborted == "":
		if every > 0.0 and game.time >= next_checkin:
			next_checkin += every
			ask(_state("status"), "status")
			if aborted != "":
				break
		game.step(DT)
	var result := _result()
	var end := {"type": "end", "aborted": aborted, "result": result,
		"replay": {"format": FORMAT, "version": Changelog.current(), "settings": settings.duplicate(),
			"decisions": decisions.duplicate(true), "result": result}}
	game.free()
	game = null
	return end


## Angebot beim Aufstieg an das Modell (aus CliPilot): Antwort mit "pick" oder "reroll".
func offer(options: Array[Dictionary], may_reroll: bool) -> Dictionary:
	var me := game.player
	var shown: Array = []
	for k in options.size():
		var card := me.inventory.describe(options[k].duplicate())
		shown.append({"i": k, "type": card["type"], "id": card["id"], "level": int(card.get("level", 0)),
			"name": str(card.get("name", "")), "badge": str(card.get("badge", "")), "text": str(card.get("text", "")),
			"hallucinated": bool(card.get("dream", false))})
	var event := _state("levelup")
	event["options"] = shown
	event["rerolls"] = me.rerolls if may_reroll else 0
	var reply := ask(event, "levelup")
	if reply.is_empty():
		return {"pick": 0}
	return reply


## Fragt das Modell, bis die Antwort gilt (höchstens MAX_TRIES), wendet Taktik an und zeichnet sie auf.
func ask(event: Dictionary, kind: String) -> Dictionary:
	for attempt in MAX_TRIES:
		var raw: Variant = oracle.call(event)
		if raw == null:
			aborted = "no answer"
			return {}
		var clean := {}
		var error := _check(raw, event, kind, clean)
		if error == "":
			for key in clean.get("tactics", {}):
				pilot.traits[key] = clean["tactics"][key]
			clean["e"] = kind
			decisions.append(clean)
			return clean
		event["error"] = error
	aborted = "invalid answers"
	return {}


## Prüft eine Antwort und legt die bereinigte Fassung in clean; Fehlertext oder "".
func _check(raw: Variant, event: Dictionary, kind: String, clean: Dictionary) -> String:
	if not raw is Dictionary:
		return "answer must be a JSON object"
	var reply: Dictionary = raw
	for key in reply:
		if key not in ["pick", "reroll", "tactics", "e"]:
			return "unknown field: %s" % key
	if reply.has("tactics"):
		if not reply["tactics"] is Dictionary:
			return "tactics must be an object"
		var tactics := {}
		for key in reply["tactics"]:
			if not TACTICS.has(key):
				return "unknown tactic: %s (allowed: %s)" % [key, ", ".join(TACTICS.keys())]
			var value: Variant = reply["tactics"][key]
			if not (value is float or value is int):
				return "tactic %s must be a number" % key
			tactics[key] = clampf(float(value), TACTICS[key][0], TACTICS[key][1])
		if not tactics.is_empty():
			clean["tactics"] = tactics
	if kind != "levelup":
		if reply.has("pick") or reply.has("reroll"):
			return "nothing to pick here, answer {} or {\"tactics\": {...}}"
		return ""
	if reply.has("reroll") and not reply["reroll"] is bool:
		return "reroll must be true or false"
	if reply.get("reroll", false):
		if int(event.get("rerolls", 0)) <= 0:
			return "no reroll available here, pick an option"
		clean["reroll"] = true
		return ""
	if not reply.has("pick"):
		return "answer {\"pick\": <i>} or {\"reroll\": true}"
	var pick: Variant = reply["pick"]
	if not (pick is float or pick is int) or float(pick) != floorf(float(pick)):
		return "pick must be a whole number"
	if int(pick) < 0 or int(pick) >= (event["options"] as Array).size():
		return "pick out of range"
	clean["pick"] = int(pick)
	return ""


## Was das Modell je Ereignis sieht: Uhr, Leben, Stufe, Ausrüstung, Taktik.
func _state(kind: String) -> Dictionary:
	var me := game.player
	var weapons: Array = []
	for weapon in me.inventory.weapons:
		weapons.append({"id": weapon.id, "name": weapon.display_name(), "level": weapon.level, "evolved": weapon.evolved,
			"fusion": weapon is Fusion})
	var passives := {}
	for id in me.inventory.passives:
		passives[id] = int(me.inventory.passives[id])
	var tactics := {}
	for key in TACTICS:
		tactics[key] = snappedf(float(pilot.traits[key]), 0.001)
	return {"type": kind, "t": snappedf(game.time, 0.01), "clock": Fmt.clock(game.time), "level": game.level,
		"hp": roundi(me.hp), "max_hp": roundi(me.max_hp), "kills": game.kills, "weapons": weapons, "passives": passives,
		"tactics": tactics}


## Ergebnis samt Fingerabdruck. rank wie die Bestenliste mit Pflichttermin (Leaderboard.duty_rank): höher ist besser,
## Feierabend vor Niederlage, früher vor später; ohne Pflichttermin zählt die Zeit (Feierabend ist 17 Uhr).
func _result() -> Dictionary:
	var summary := game.summary()
	var seconds: float = summary["time"]
	var won: bool = summary["won"]
	var rank := Leaderboard.duty_rank(seconds, won) if game.duty else int(seconds) + (1000000 if won else 0)
	var result := {"won": won, "time": snappedf(seconds, 0.01), "clock": Fmt.clock(seconds),
		"level": int(summary["level"]), "kills": int(summary["kills"]), "tokens": roundi(summary["tokens"]), "rank": rank}
	var trace := [Changelog.current(), settings, decisions, result, snappedf(game.player.position.x, 0.01),
		snappedf(game.player.position.y, 0.01), roundi(game.player.hp)]
	result["fingerprint"] = JSON.stringify(trace).sha256_text()
	return result


## Spielt eine Aufzeichnung nach und vergleicht das Ergebnis: {"type": "verify", "ok": …, "result": …, "reason": …}.
static func verify(replay: Dictionary) -> Dictionary:
	if int(replay.get("format", 0)) != FORMAT:
		return {"type": "verify", "ok": false, "reason": "format %s, expected %d" % [replay.get("format"), FORMAT]}
	if str(replay.get("version", "")) != Changelog.current():
		return {"type": "verify", "ok": false,
			"reason": "recorded with version %s, this is %s" % [replay.get("version"), Changelog.current()]}
	var broken := _broken(replay)
	if broken != "":
		return {"type": "verify", "ok": false, "reason": broken}
	var run_ := new()
	var error := run_.setup(replay["settings"])
	if error != "":
		return {"type": "verify", "ok": false, "reason": error}
	var queue: Array = (replay["decisions"] as Array).duplicate(true)
	var mismatch := [""]
	run_.oracle = func(event: Dictionary) -> Variant:
		# Im Nachspielen gilt jeder Eintrag für genau ein Ereignis: Eine ungültige Antwort wird nicht wiederholt gefragt
		if event.has("error"):
			mismatch[0] = "invalid decision at %s: %s" % [event["type"], event["error"]]
			return null
		if queue.is_empty():
			mismatch[0] = "decisions ran out at %s" % event["type"]
			return null
		var next: Dictionary = queue.pop_front()
		if next.get("e", "") != event["type"]:
			mismatch[0] = "expected %s, recording has %s" % [event["type"], next.get("e", "")]
			return null
		return next
	var end := run_.run()
	var result: Dictionary = end["result"]
	var reason: String = mismatch[0]
	if reason == "" and end["aborted"] != "":
		reason = end["aborted"]
	if reason == "" and not queue.is_empty():
		reason = "%d decisions left over" % queue.size()
	if reason == "":
		reason = _differs(replay["result"], result)
	return {"type": "verify", "ok": reason == "", "reason": reason, "result": result}


## Aufbau einer Aufzeichnung prüfen, bevor sie nachgespielt wird; Fehlertext mit dem Feld oder "".
static func _broken(replay: Dictionary) -> String:
	for key in ["settings", "result"]:
		if not replay.get(key) is Dictionary:
			return "%s must be an object" % key
	if not replay.get("decisions") is Array:
		return "decisions must be a list"
	var decisions: Array = replay["decisions"]
	for k in decisions.size():
		if not decisions[k] is Dictionary:
			return "decisions[%d] must be an object" % k
	return ""


## Weicht das gemeldete Ergebnis vom nachgespielten ab? Feldname mit Grund oder "". Ganze Zahlen exakt, Kommazahlen
## (die Zeit) in Hundertsteln, wie _result sie rundet; aus JSON kommen ganze Zahlen als Kommazahlen zurück.
static func _differs(claimed: Dictionary, result: Dictionary) -> String:
	for key in result:
		if not claimed.has(key) or not _same(claimed[key], result[key]):
			return "result differs: %s" % key
	return ""


static func _same(a: Variant, b: Variant) -> bool:
	if typeof(b) == TYPE_INT:
		return (a is int or a is float) and float(a) == floorf(float(a)) and int(a) == b
	if typeof(b) == TYPE_FLOAT:
		return (a is int or a is float) and roundi(float(a) * 100.0) == roundi(float(b) * 100.0)
	return typeof(a) == typeof(b) and a == b


## Upskilling: ohne, halb (jede Fähigkeit zur Hälfte, aufgerundet) oder voll, wie tools/bots.gd.
static func _training(spec: String) -> Dictionary:
	match spec:
		"voll":
			return Skills.all_max()
		"halb":
			var half := {}
			for skill in Skills.LIST:
				half[skill["id"]] = ceili(int(skill["max"]) / 2.0)
			return half
	return {}
