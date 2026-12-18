class_name Presse
## Presse-Modus für Steam-Kuratoren (docs/projektwissen.md, „Presse-Modus“): Über Curator Connect bekommen sie den
## Default-Branch, dazu in der Nachricht einen Beta-Code für den passwortgeschützten Steam-Branch BRANCH. Läuft das Spiel
## auf diesem Branch, gilt der Presse-Modus (derselbe Build wie auf Default und intern):
## - Alles frei wie mit dem Testknopf „Alles entsperren“ (Unlocks.all_open): Figuren, Orte, Efforts, Waffen, Vibes,
##   Praktikanten, Turbo, Modifier; neue Figuren und Orte gelten von selbst. Das Upskilling kauft man selbst mit dem Konto
##   von Profile (TEST_SETTING), das hier einmal mit startguthaben() beginnt.
## - Eigener Spielstand im Unterordner ORDNER: SafeConfig.load_into, save und remove leiten jede Datei von user:// dorthin
##   (pfad), also Einstellungen, Firmen und Bestleistungen. Den normalen Spielstand liest und schreibt der Modus nie (auch
##   Settings.migrate nicht); Steam Cloud nimmt den Unterordner nicht mit (Muster ohne Unterordner, steam/README.md).
## - Nichts Öffentliches: keine Bestenlisten (EndPanel.board_refusal, Leaderboard.submit, SteamBoards.add und hold_month),
##   keine Steam-Erfolge und -Statistiken und kein Abgleich mit dem Konto (SteamBridge), keine Rundenstatistik
##   (RunLog.enabled). Bestenlisten ansehen geht weiter.
## Nur unter Steam (erkennen); Web, iOS und Android nie. Tests, Werkzeuge und der Autopilot erzwingen ihn über erzwungen.
## Den Beta-Code legt chrizz in Steamworks fest; er gehört nie ins Repo.

## Name des Steam-Branches (in Steamworks so anlegen, mit Passwort)
const BRANCH := "press"
## Eigener Spielstand: alle Dateien von user:// hier hinein
const ORDNER := "user://presse"

## Tests, Werkzeuge, Autopilot: Presse-Modus ohne Steam
static var erzwungen := false
## Ergebnis von erkennen: das Spiel läuft auf dem Branch BRANCH
static var _branch := false


## Gilt der Presse-Modus?
static func aktiv() -> bool:
	return erzwungen or _branch


## Beim Start (main.gd) vor allem anderen, bevor ein Spielstand gelesen wird: Steam starten (SteamBridge.start) und den
## Branch fragen. Im Presse-Modus danach einrichten.
static func erkennen() -> void:
	_branch = false
	# Aus dem Projekt gestartet (nie im exportierten Spiel) mit `-- --presse`: zum Ansehen ohne Steam
	if not OS.has_feature("template") and "--presse" in OS.get_cmdline_user_args():
		erzwungen = true
	if not OS.has_feature("web") and not OS.has_feature("mobile") and SteamBridge.start():
		_branch = ist_branch(SteamBridge.steam.call("getCurrentBetaName"))
	if aktiv():
		einrichten()


## Ist das der Branch BRANCH? GodotSteam 4.23.1 liefert bei getCurrentBetaName einen String: den Namen des Branches, leer
## auf Default (Steam meldet dort keinen) und wenn SteamApps fehlt. Andere Fassungen der Doku nennen ein Wörterbuch
## {ret, name}; das gilt hier auch.
static func ist_branch(antwort: Variant) -> bool:
	var name: Variant = antwort
	if antwort is Dictionary:
		if not bool(antwort.get("ret", true)):
			return false
		name = antwort.get("name", "")
	return (name is String or name is StringName) and str(name) == BRANCH


## Ordner anlegen und beim ersten Start das Konto fürs Upskilling füllen (danach bleibt es, wie es ist: Gekauftes und
## Verdientes zählen dort weiter).
static func einrichten() -> void:
	DirAccess.make_dir_recursive_absolute(ORDNER)
	var konto: Variant = Settings.read(Profile.TEST_SETTING, {})
	if not konto is Dictionary or konto.is_empty():
		Settings.write(Profile.TEST_SETTING, {"cache": startguthaben(), "faehigkeiten": {}})


## Token-Cache zu Beginn: was alle Stufen aller Fähigkeiten des Upskillings zusammen kosten (Skills.LIST, Skills.price),
## also genug, um alles selbst zu kaufen. Waffen und Vibes sind ohnehin frei.
static func startguthaben() -> int:
	var summe := 0
	for skill in Skills.LIST:
		for stufe in int(skill["max"]):
			summe += Skills.price(str(skill["id"]), stufe)
	return summe


## Wo eine Datei von user:// im Presse-Modus liegt (im Unterordner ORDNER); sonst, und für alles außerhalb von user://,
## path selbst.
static func pfad(path: String) -> String:
	if not aktiv() or not path.begins_with("user://") or path.begins_with(ORDNER + "/"):
		return path
	if not DirAccess.dir_exists_absolute(ORDNER):
		DirAccess.make_dir_recursive_absolute(ORDNER)
	return ORDNER.path_join(path.trim_prefix("user://"))
