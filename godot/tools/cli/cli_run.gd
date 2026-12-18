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
	"respect": [0.0, 60.0],
	"snacks": [0.0, 2.0],
	"space": [0.0, 30.0],
}
## Raster der Taktikwerte: Jeder Wert wird darauf gerundet und übersteht so den Weg durch JSON verlustfrei (Codex-Review
## 14.12.2026: patience 1e-70 wirkte in der Runde, die Aufzeichnung schrieb 0.0, das Nachspielen lief anders)
const TACTIC_STEP := 0.001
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
	"respect": "extra distance in px the hero keeps from bosses and minibosses",
	"snacks": "appetite for smashing vending machines and other crates (pizza, magnet, emergency stop inside)",
	"space": "extra padding in px around every enemy when judging danger (higher = keeps more room, hits less)",
}
## Standard: die Wertung „Singularität auf hoch, so früh wie möglich Feierabend“
## Karten für neue Läufe (chrizz 17.12.2026: „erstmal nur singularity anbieten als durchlauf, der rest erstmal nicht“);
## Nachspielen (verify) nimmt jede Karte, Tests schalten mit any_map alle frei
const OPEN_MAPS := ["singularitaet"]
static var any_map := false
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
func setup(given: Dictionary, every_map := false) -> String:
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
	# Von der Kommandozeile kommt Text, aus JSON eine Kommazahl: beides nur als ganze Zahl, sonst wäre „abc“ still 0
	var checkin: Variant = settings["checkin"]
	if checkin is String and (checkin as String).is_valid_int():
		checkin = (checkin as String).to_int()
	if not (checkin is int or checkin is float) or float(checkin) != floorf(float(checkin)) \
			or absf(float(checkin)) > MAX_SEED:
		return "checkin must be a whole number of seconds"
	settings["checkin"] = maxi(0, int(checkin))
	for key in ["map", "hero", "effort", "training"]:
		if not settings[key] is String:
			return "%s must be a text" % key
	if not Maps.LIST.any(func(map: Dictionary) -> bool: return map["id"] == settings["map"]):
		return "unknown map: %s" % settings["map"]
	if not (any_map or every_map) and settings["map"] not in OPEN_MAPS:
		return "map %s is not open for the CLI yet (open: %s)" % [settings["map"], ", ".join(OPEN_MAPS)]
	if not Characters.playable().any(func(hero: Dictionary) -> bool: return hero["id"] == settings["hero"]):
		return "unknown hero: %s" % settings["hero"]
	if not Efforts.LIST.any(func(effort: Dictionary) -> bool: return effort["id"] == settings["effort"]):
		return "unknown effort: %s" % settings["effort"]
	if settings["training"] not in TRAININGS:
		return "training must be one of %s" % [TRAININGS]
	return ""


## Was das Modell vor der Wahl wissen muss: Karten, Figuren mit Werten und Text, alle Waffen, Passive, Sets, Entwicklungen
## und Fusionen (aus der Enzyklopädie, ohne Geheimes), Efforts, Stellschrauben samt Profi-Werten, Version.
static func info() -> Dictionary:
	var maps: Array = []
	for map in Maps.LIST:
		if not any_map and map["id"] not in OPEN_MAPS:
			continue
		# Ebene ab 1 wie im Spiel (Kartenbaum): Maps.tier ist ein Wörterbuch mit Faktoren und nullbasiertem level
		# (Codex-Review 17.12.2026: vorher stand das Wörterbuch als tier in den Regeln)
		maps.append({"id": map["id"], "name": Lang.t(map["name"]), "tier": Maps.tree_level(map["id"]) + 1,
			"duty": Maps.has_duty(map["id"])})
	# Figuren, Waffen, Entwicklungen, Fusionen, Passive und Sets ganz wie in der Enzyklopädie (Wunsch von chrizz
	# 17.12.2026: „die CLI ist ziemlich dumm“, sie kannte nur Name und Startwaffe); ohne Bilder und ohne Geheimes
	var book := Encyclopedia.collect()
	var heroes: Array = []
	for hero in book["heroes"]:
		heroes.append({"id": hero["id"], "name": Lang.t(hero["name"]), "role": hero["role"], "hp": hero["hp"],
			"speed": hero["speed"], "weapon": hero["weapon"], "weapon_id": hero["weapon_id"], "perks": hero["perks"],
			"text": hero["text"]})
	var weapons: Array = []
	for weapon in book["weapons"]:
		if weapon.get("secret", false):
			continue
		# Pool wie Inventory.in_pool mit dem Arsenal „alle“ der CLI: späte Waffen nur als Startwaffe ihrer Figur
		var pool := "any hero"
		if weapon["id"] in Items.LATE_WEAPONS:
			var owners: Array = Characters.playable().filter(func(hero: Dictionary) -> bool:
				return hero.get("weapon", "") == weapon["id"]).map(func(hero: Dictionary) -> String: return hero["id"])
			pool = "only as start weapon of " + ", ".join(owners)
		weapons.append({"id": weapon["id"], "name": weapon["name"], "text": weapon["text"], "pool": pool,
			"partner": weapon["partner"], "partner_id": weapon["partner_id"], "evolution": weapon["evolution"],
			"fusion": weapon["fusion"]})
	var passives: Array = []
	for passive in book["passives"]:
		if not passive.get("secret", false):
			# Alle Waffen, die es entwickelt (RAM-Upgrade: Kaffeetasse, Risikomatrix, …); die Enzyklopädie nennt nur die
			# erste (Codex-Review 17.12.2026), die geheime bleibt draußen
			var partners: Array = []
			for weapon in Items.passive_partners_of(passive["id"]):
				if weapon not in Items.SECRET:
					partners.append(Lang.t(Items.WEAPONS[weapon]["name"]))
			passives.append({"id": passive["id"], "name": passive["name"], "text": passive["text"], "max": passive["max"],
				"partner_of": partners, "set": passive["set"]})
	var sets: Array = []
	for entry in book["sets"]:
		sets.append({"id": entry["id"], "name": entry["name"], "text": entry["text"], "parts": entry["parts"]})
	var efforts: Array = []
	for effort in Efforts.LIST:
		efforts.append(effort["id"])
	var tactics := {}
	var probe := HumanPilot.new(Game.new(1, false, ["marius"]), 0, "profi", "gamepad", 100)
	for key in TACTICS:
		tactics[key] = {"min": TACTICS[key][0], "max": TACTICS[key][1], "default": snappedf(probe.traits[key], 0.001),
			"help": TACTICS_HELP[key]}
	probe.game.free()
	# Wer mit wem: die Karten nennen den Partner nur bei einer neuen Passivkarte zu einer vorhandenen Waffe (Test mit
	# Claude und Codex 17.12.2026, Codex-Review Runde 8); die geheime Waffe bleibt draußen
	var evolutions: Array = []
	for entry in book["evolutions"]:
		if not entry.get("secret", false):
			evolutions.append({"weapon": entry["from"], "partner": entry["partner"], "evolution": entry["name"],
				"text": entry["text"]})
	var fusions: Array = []
	for entry in book["fusions"]:
		fusions.append({"from": entry["from"], "fusion": entry["name"], "text": entry["text"]})
	return {"type": "info", "version": Changelog.current(), "format": FORMAT, "maps": maps, "heroes": heroes,
		"efforts": efforts, "trainings": TRAININGS, "tactics": tactics, "defaults": DEFAULTS,
		"weapons": weapons, "passives": passives, "sets": sets, "evolutions": evolutions, "fusions": fusions,
		"platform": platform()}


## Plattform der Engine wie „windows-arm64“, „macos-arm64“, „linux-x86_64“: Aufzeichnungen spielen nur auf derselben
## Plattform gleich nach (Fließkomma je CPU und Compiler, docs/token-defenders-cli.md, „Windows“). Steht in jeder
## Aufzeichnung (verify übergeht sie) und in --info für den Prüfer (tools/cli_laeufe.py).
static func platform() -> String:
	var system: String = {"Windows": "windows", "macOS": "macos", "Linux": "linux"}.get(OS.get_name(), "")
	var machine: String = Engine.get_architecture_name()
	if system == "" or not machine in ["x86_64", "arm64"]:
		return ""
	return "%s-%s" % [system, machine]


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
			"decisions": decisions.duplicate(true), "result": result, "platform": platform()}}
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
## Nach einem Abbruch fragt sie nicht mehr: Mehrere Aufstiege im selben Schritt öffnet Game.choose gleich
## nacheinander, die übrigen nehmen dann still die Standardwahl, bis run() die Runde beendet.
func ask(event: Dictionary, kind: String) -> Dictionary:
	if aborted != "":
		return {}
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
			tactics[key] = tactic_value(key, float(value))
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


## Taktikwert, wie Pilot und Aufzeichnung ihn bekommen: begrenzt, auf TACTIC_STEP gerundet und einmal durch JSON
## gegangen. So hat der Pilot genau den Wert, den das Nachspielen aus der Aufzeichnung liest (JSON.stringify schreibt
## höchstens 14 Stellen, sehr kleine Werte als 0.0); nochmals angewandt ändert sich nichts.
static func tactic_value(key: String, value: float) -> float:
	var bounded := clampf(snappedf(value, TACTIC_STEP), TACTICS[key][0], TACTICS[key][1])
	return float(JSON.parse_string(JSON.stringify(bounded)))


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
	# Beim Aufstieg die Stufe dieser Wahl wie Game._offer: Mehrere Aufstiege in einem Schritt zeigten sonst alle schon die
	# letzte (Codex-Review 17.12.2026)
	var level := game.level - game.pending_levels + 1 if kind == "levelup" and game.pending_levels > 0 else game.level
	return {"type": kind, "t": snappedf(game.time, 0.01), "clock": Fmt.clock(game.time), "level": level,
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
	# Nach dem Fingerabdruck (alte Aufzeichnungen prüfen weiter): beides folgt aus Einstellungen und Antworten
	result["lowest"] = snappedf(game.player.lowest, 0.01)  # Hundertstel wie _same (Codex-Review 17.12.2026)
	result["duty_down"] = snappedf(game.duty_down_at, 0.01) if game.duty and game.duty_down_at >= 0.0 else -1.0
	result["trail"] = trail_of(game, result)
	if aborted != "":
		return result  # Abgebrochen: kein Score, wie der Ergebnistext („Score: none“)
	var scored := score_of(result, settings)
	result["score"] = scored["score"]
	result["score_parts"] = scored["parts"]
	return result


## Score zum Vergleichen (Wunsch chrizz 17.12.2026: „belohnt Schnelligkeit, Effizienz“). Vier Teile, auf den
## Standardeinstellungen zusammen höchstens 10.000, dann mal Schwierigkeit:
##   Feierabend 5.000; verloren 4.000 mal der Anteil des Arbeitstags bis 17 Uhr (wer länger durchhält, mehr)
##   Tempo bis 2.000, nur mit Feierabend: halbiert sich je SPEED_HALF Sekunden nach 17 Uhr (Pflichttermin schnell erledigt)
##   Effizienz bis 2.000: Erledigte je Spielminute, kpm / (kpm + RATE_HALF) (sättigt, Ausreißer zählen nicht doppelt)
##   Gesundheit bis 1.000: das knappste Leben der Runde (ohne Beinahe-Tod mehr)
## Stufe, Tokens und Erledigte gesamt zählen nicht eigens: sie folgen aus Zeit und Erledigten, und lange Bosskämpfe
## brächten sonst mehr als schnelle. Faktor: Token-Cache des Efforts gegen hoch (wie das Spiel selbst ihn belohnt) und
## weniger Upskilling. Messung 17.12.2026 (Standard, zufällige Wahl, 4 Läufe): Niederlagen 3.600 bis 4.500, Sieg 21:23
## Uhr 6.900; ein Sprachmodell mit Feierabend 17:36 Uhr und 1.660 Erledigten je Minute etwa 8.000 bis 8.900.
const SCORE_WIN := 5000.0
const SCORE_SURVIVE := 4000.0
const SCORE_SPEED := 2000.0
const SPEED_HALF := 225.0
const SCORE_RATE := 2000.0
const RATE_HALF := 1000.0
const SCORE_HEALTH := 1000.0
const SCORE_TRAINING := {"ohne": 1.3, "halb": 1.15, "voll": 1.0}


static func score_of(result: Dictionary, run_settings: Dictionary) -> Dictionary:
	var seconds := float(result["time"])
	var won := bool(result["won"])
	var clock_out := SCORE_WIN if won else SCORE_SURVIVE * clampf(seconds / Game.RUN_LENGTH, 0.0, 1.0)
	var speed := SCORE_SPEED * pow(0.5, maxf(0.0, seconds - Game.RUN_LENGTH) / SPEED_HALF) if won else 0.0
	var kpm := float(result["kills"]) * 60.0 / maxf(seconds, 1.0)
	var efficiency := SCORE_RATE * kpm / (kpm + RATE_HALF)
	var health := SCORE_HEALTH * clampf(float(result.get("lowest", 0.0)), 0.0, 1.0)
	var factor := float(Efforts.get_effort(str(run_settings.get("effort", "")))["cache"]) \
		/ float(Efforts.get_effort("hoch")["cache"]) * float(SCORE_TRAINING.get(run_settings.get("training", ""), 1.0))
	factor = snappedf(factor, 0.01)
	var parts := {"clock_out": roundi(clock_out), "speed": roundi(speed), "efficiency": roundi(efficiency),
		"health": roundi(health), "factor": factor, "kills_per_minute": roundi(kpm)}
	# Aus den ausgewiesenen Teilen, damit die Gleichung im Ergebnistext aufgeht (Codex-Review 17.12.2026)
	var total: int = parts["clock_out"] + parts["speed"] + parts["efficiency"] + parts["health"]
	return {"score": roundi(total * factor), "parts": parts}


## Spielt eine Aufzeichnung nach und vergleicht das Ergebnis: {"type": "verify", "ok": …, "result": …, "reason": …}.
static func verify(replay: Dictionary) -> Dictionary:
	var format: Variant = replay.get("format")
	if not (format is int or format is float) or float(format) != FORMAT:
		return {"type": "verify", "ok": false, "reason": "format %s, expected %d" % [replay.get("format"), FORMAT]}
	if str(replay.get("version", "")) != Changelog.current():
		return {"type": "verify", "ok": false,
			"reason": "recorded with version %s, this is %s" % [replay.get("version"), Changelog.current()]}
	var broken := _broken(replay)
	if broken != "":
		return {"type": "verify", "ok": false, "reason": broken}
	var run_ := new()
	var error := run_.setup(replay["settings"], true)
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
		if not (decisions[k] as Dictionary).get("e", "") is String:
			return "decisions[%d].e must be a text" % k
	return ""


## Weicht das gemeldete Ergebnis vom nachgespielten ab? Feldname mit Grund oder "". Ganze Zahlen exakt, Kommazahlen
## (die Zeit) in Hundertsteln, wie _result sie rundet; aus JSON kommen ganze Zahlen als Kommazahlen zurück.
static func _differs(claimed: Dictionary, result: Dictionary) -> String:
	for key in result:
		# Seit 17.12.2026 dazugekommen und ganz aus dem Nachgespielten berechnet: ältere Aufzeichnungen haben sie nicht
		if key in DERIVED and not claimed.has(key):
			continue
		if not claimed.has(key) or not _same(claimed[key], result[key]):
			return "result differs: %s" % key
	return ""


const DERIVED := ["lowest", "duty_down", "score", "score_parts", "trail"]


## Verlauf je Spielminute für das Diagramm der Lauf-Seite (chrizz 17.12.2026: „kann es hier auch einen chart geben“):
## [Stufe, wenigstes Leben in Prozent, Erledigte bis dahin], ein Eintrag je angefangene Minute der gewerteten Zeit
## (result.time; die Feierabendrunde kann länger laufen, als gewertet wird), der letzte immer mit Stufe und Erledigten
## des Ergebnisses (auch wenn die Runde Sekundenbruchteile nach einer vollen Minute endet; Codex-Review 17.12.2026).
## Folgt wie lowest ganz aus Einstellungen und Antworten, --verify prüft ihn mit.
static func trail_of(game: Game, result: Dictionary) -> Array:
	var count := maxi(1, ceili(float(result["time"]) / 60.0))
	var rows: Array = game.trail
	var out := []
	for k in count - 1:
		out.append([int(rows[k][0]), int(rows[k][1]), int(game.kill_marks[k])])
	var low := roundi(game.trail_low * 100.0)
	if count - 1 < rows.size():
		low = mini(low, int(rows[count - 1][1]))
	out.append([int(result["level"]), low, int(result["kills"])])
	return out


static func _same(a: Variant, b: Variant) -> bool:
	if b is Dictionary:
		if not a is Dictionary or (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for key in b:
			if not (a as Dictionary).has(key) or not _same(a[key], b[key]):
				return false
		return true
	if b is Array:
		# Aus JSON kommen Listen mit Kommazahlen zurück; je Eintrag vergleichen wie oben (der Verlauf, trail)
		if not a is Array or (a as Array).size() != (b as Array).size():
			return false
		for k in (b as Array).size():
			if not _same(a[k], b[k]):
				return false
		return true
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
