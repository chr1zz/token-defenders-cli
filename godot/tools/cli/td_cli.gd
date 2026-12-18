extends SceneTree
## Token Defenders CLI für Sprachmodelle (docs/token-defenders-cli.md). Eine Zeile JSON je Ereignis auf stdout,
## eine Zeile JSON je Antwort auf stdin. Eigene Ausgaben anderer Teile des Spiels gehen nicht durch: Jede Zeile des
## Protokolls beginnt mit „@td “, alles andere ist zu übergehen (tools/td_cli_mcp.py tut das).
##   godot --headless --path godot -s tools/cli/td_cli.gd -- --info
##   godot --headless --path godot -s tools/cli/td_cli.gd -- [--map=singularitaet] [--hero=marius] [--effort=hoch]
##       [--seed=1] [--training=voll] [--checkin=60]
##   godot --headless --path godot -s tools/cli/td_cli.gd -- --verify=<Aufzeichnung.json>
## Mit eigenem XDG_DATA_HOME starten wie tools/bots.gd, sonst legt das Spiel Einstellungen auf diesem Rechner an.

const CliRun := preload("res://tools/cli/cli_run.gd")
const PREFIX := "@td "


func _initialize() -> void:
	var options := parse_args(OS.get_cmdline_user_args())
	# Vorerst nur Englisch (Wunsch chrizz 12.12.2026): Namen und Texte der Karten immer englisch, keine Sprachwahl.
	Lang.use("en")
	if options.has("info"):
		_say(CliRun.info())
		quit()
		return
	if options.has("verify"):
		var text := FileAccess.get_file_as_string(options["verify"])
		var replay: Variant = JSON.parse_string(text)
		if not replay is Dictionary:
			_say({"type": "verify", "ok": false, "reason": "not a replay file: %s" % options["verify"]})
			quit(1)
			return
		var outcome: Dictionary = CliRun.verify(replay)
		# Ein Skriptfehler im Nachspielen gibt ein leeres Ergebnis: als Fehlschlag melden und beenden, nie hängen
		if not outcome.get("ok") is bool:
			outcome = {"type": "verify", "ok": false, "reason": "replay could not be checked"}
		_say(outcome)
		quit(0 if outcome["ok"] else 1)
		return
	var run_ := CliRun.new()
	var error: String = run_.setup(options)
	if error != "":
		_say({"type": "error", "error": error})
		quit(1)
		return
	run_.oracle = _ask
	var end: Dictionary = run_.run()
	if end.get("type") != "end":
		_say({"type": "error", "error": "the run stopped with an internal error"})
		quit(1)
		return
	_say(end)
	quit(0 if run_.aborted == "" else 1)


## Schalter --name=Wert (getrennt nur am ersten „=“, Pfade dürfen eins enthalten) oder --name (Wert "1").
static func parse_args(args: PackedStringArray) -> Dictionary:
	var options := {}
	for arg in args:
		if arg.begins_with("--"):
			var parts := arg.substr(2).split("=", true, 1)
			options[parts[0]] = parts[1] if parts.size() > 1 else "1"
	return options


func _say(event: Dictionary) -> void:
	print(PREFIX + JSON.stringify(event))


## Ereignis ausgeben, eine Zeile lesen; null am Ende der Eingabe.
func _ask(event: Dictionary) -> Variant:
	_say(event)
	while true:
		var line: Variant = _read_line()
		if line == null:
			return null
		var text: String = (line as String).strip_edges()
		if text == "":
			continue
		var reply: Variant = JSON.parse_string(text)
		return reply if reply != null else "unparsable"
	return null


## Eine Zeile von stdin, Byte für Byte (read_string_from_stdin wartet an einer Pipe, bis der Puffer voll ist).
func _read_line() -> Variant:
	var bytes := PackedByteArray()
	while true:
		var b := OS.read_buffer_from_stdin(1)
		if b.is_empty():
			return null if bytes.is_empty() else bytes.get_string_from_utf8()
		if b[0] == 10:
			return bytes.get_string_from_utf8()
		bytes.append(b[0])
	return null
