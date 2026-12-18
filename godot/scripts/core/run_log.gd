class_name RunLog
extends Node
## Rundenstatistik für die Abstimmung: Am Ende jeder Runde ein kompakter Datensatz (Ergebnis, Figuren, Karte,
## Effort, Weiterbildung, Stufe und wenigstes Leben je Minute, Ausrüstung, Verhalten aus BehaviorLog, Schaden,
## Ausweichen und Sammeln aus ReactionLog) mit einer zufälligen Kennung
## (Einstellung „messkennung“), ohne Namen und ohne Charakter-Code. Im Browser geht er an deploy/runden.php
## neben dem Spiel (hinter der Passwortseite; der Server speichert keine IP-Adresse), sonst bleibt er nur
## lokal. Die letzten 200 liegen in user://runden.jsonl. Was nicht ankam, geht beim nächsten Mal mit
## (höchstens 20, Einstellung „runden_offen“). Seit 0.17.16 ohne Frage (Wunsch von chrizz, 21.10.2026): Die Statistik
## ist an, das Titelbild fragt nicht mehr (von 0.16 bis 0.17.15 fragte es einmal, Einstellung „statistik_frage“). Wer
## damals Nein sagte, bleibt aus; abschalten geht weiter über den Knopf in der Bestenliste und löscht Kennung,
## Wartendes und die lokale Ablage. Vor dem öffentlichen Start den Datenschutz neu prüfen (§ 25 TDDDG).
## Seit 0.27.3 sendet auch die Steam-Fassung (an APP_URL, Plattform „steam“), aber nur mit ausdrücklicher Einwilligung:
## Sie fragt einmal im Titelbild (TitleScreen._build_consent), gemerkt in „statistik_frage_steam“, damit ein früheres
## Ja von selbst (switch_on_unasked) dort nicht zählt. Ohne Antwort misst, speichert und sendet sie nichts
## (needs_consent, Wunsch chrizz 22.11.2026: Rundendaten der Steam-Spieler für das Spielermodell).
## Ausgewertet wird mit tools/runden.py, geholt mit scripts/runden_holen.py.
##
## Überstunden: Der Datensatz einer Runde geht gleich am Ende los, nach einem Feierabend also mit dem Stand von 17 Uhr,
## ohne zu warten, ob noch Überstunden kommen (bis Schema 5 wartete er darauf; wer dann den Tab schloss, lieferte den
## Sieg erst beim nächsten Start oder nie). Am Ende der Überstunden folgt ein kleiner Nachtrag (amend, addendum).

## 2: dazu „verhalten“ (BehaviorLog: Stillstand, Stopps, Richtungswechsel, Kreisen, Abstand zur Horde, Zeit je
## Aufstiegswahl), seit 0.15.3. 3: Richtungswechsel zählen schon ab 30 statt 45 Grad (wechsel_min,
## kleine_wechsel), sonst gleich. 4: dazu „ueberstunden“ (Sekunden nach dem Feierabend, Stufe, Erledigte, Token-Cache und
## Verlauf je Minute; zeit, stufe, erledigt, tokens, verlauf und cache bleiben die vom Feierabend, Ebene 1 um 17 Uhr,
## ab Ebene 2 nach dem Pflichttermin; Felder siehe overtime_fields) und
## „tagesauftrag“ (Tag und Besonderheit), seit Überstunden und Tagesauftrag. 5: für das Spielermodell v3 (geeicht an
## unseren Spielern) dazu aus ReactionLog „schaden“ (verlorenes Leben je Quelle, ganze Punkte, nur Quellen mit Schaden),
## „tod“ (Quelle des letzten Treffers, bevor die eigene Figur zu Boden ging; fehlt sonst), „ausweichen“ (je Art der
## angekündigten Gefahr und „alle“: [bedroht, ausgewichen, Median der Reaktionszeit in s oder −1]), „sammeln“ (Token-
## Erfahrung fallen, eingesammelt, gefressen; Aktenkoffer koffer gefallen, geoeffnet, koffer_zeit vom ersten Sehen bis
## zum Aufheben, Median in s oder −1) und aus BehaviorLog „phasen“ (dieselben Kennzahlen wie „verhalten“ für die
## Spielminuten 0–3, 3–8 und 8–15 als Listen in der Reihenfolge von BehaviorLog.KEYS, leer ohne 20 s Daten). Alles
## bis 17 Uhr, für die eigene Figur; online rechnet es der Koop-Server und schickt es mit dem Ergebnis. 6: Der Datensatz
## wartet nach einem Feierabend nicht mehr auf die Überstunden; sie kommen als eigener Nachtrag {v, nachtrag:
## „ueberstunden“, id, spieler, ich, ueberstunden} (addendum), den runden.php als eigene Zeile speichert und live.php und
## tools/runden.py über id, ich und spieler in die Runde mischen. In „ueberstunden“ dazu „ende“ (tod, feierabend,
## abbruch) und bei „tod“ die Quelle des letzten Treffers „tod“ (overtime_fields). Seit 0.17.16 ohne neue Nummer dazu
## „alles_offen“ (true, sonst fehlt es): gespielt mit dem Testknopf „Alles entsperren“ (Unlocks.all_open). Mit
## Turbo ohne neue Nummer dazu „tempo“: {"ab": Spielsekunden seit 9 Uhr, als er begann, ganzzahlig, "faktor": 1.5}
## (sonst fehlt es), im Datensatz, wenn er bis zu dessen Ende begann, im Nachtrag der Überstunden unter „ueberstunden“,
## wenn er in den Überstunden lief (dort kann ab auch vor 900 liegen). Ab „ab“ misst die Runde nichts mehr
## (Game.recording): verhalten, phasen, schaden, ausweichen und sammeln enden dort, „tod“ fehlt. Zeiten bleiben
## Spielzeit, auswerten also getrennt (tools/runden.py, koennen.py, die Statistikseite). 7 (seit dem Zweig feedback,
## 29.10.2026): Urteil über die Runde und das Angebot von Effort niedrig (EffortOffer) als eigener Nachtrag {v, nachtrag:
## „urteil“, id, spieler, ich, teil, urteil, tipp_niedrig} (judge, verdict_addendum). teil: „tag“ (der Arbeitstag bis zum
## Feierabend, auch nach einer Niederlage) oder „ueberstunden“ (eigenes Urteil am Ende der Überstunden); urteil:
## „leicht“, „passt“, „schwer“ oder null (zu leicht, ausgewogen, zu schwer, VerdictRow); tipp_niedrig: „gezeigt“ (auch
## nach „Nein, danke“), „angenommen“ oder null, beim Teil „ueberstunden“ immer null. Gesendet, wenn das Fenster am Ende
## verlassen wird (EndPanel._send_verdict: Nochmal, Zum Titel, Überstunden, Fenster zu, Seite geschlossen oder im
## Hintergrund), je Runde und Teil höchstens einmal und nur, wenn urteil oder tipp_niedrig nicht null ist; online jeder für
## sich (ich). runden.php speichert ihn als eigene Zeile, tools/runden.py mischt ihn über id, ich und spieler in die
## Runde (unter „urteile“ je Teil, so steht er auch lokal in user://runden.jsonl). Der Datensatz der Runde ist derselbe
## wie bei 6.
const SCHEMA := 7
const LOCAL := "user://runden.jsonl"
const KEEP := 200
const PENDING_MAX := 20
## Bis Schema 5: Kennung des Datensatzes, der nach einem Feierabend auf die Überstunden wartete; heute nur noch geleert
const OLD_HOLD := "runden_halten"
## Ab Schema 7, Nachtrag „urteil“: Teile der Runde, Urteile (zu leicht, ausgewogen, zu schwer), Angebot von Effort niedrig
const PARTS := ["tag", "ueberstunden"]
## Einstellung: Einwilligung in der Steam-Fassung gegeben oder abgelehnt (needs_consent)
const CONSENT_KEY := "statistik_frage_steam"
const VERDICTS := ["leicht", "passt", "schwer"]
const TIPS := ["gezeigt", "angenommen"]

static var main: RunLog
## Für Tests: die Warteschlange „runden_offen“ auch außerhalb des Browsers füllen (gesendet wird trotzdem nur dort)
static var queue_everywhere := false
var _request: HTTPRequest
var _busy := false
## Der Datensatz, der gerade unterwegs ist, als Text: _on_completed nimmt genau ihn aus der Warteschlange, nicht blind
## den vordersten (den kürzt _queue inzwischen vielleicht heraus; Befund von Codex)
var _sent := ""


func _ready() -> void:
	main = self
	_request = HTTPRequest.new()
	_request.timeout = 15.0
	add_child(_request)
	_request.request_completed.connect(_on_completed)
	# Was beim letzten Mal nicht ankam; ein Feierabend, den eine ältere Fassung für die Überstunden zurückhielt, wartet
	# nicht mehr (_flush achtet nicht mehr darauf, die Einstellung kommt nur weg)
	if str(Settings.read(OLD_HOLD, "")) != "":
		Settings.write(OLD_HOLD, "")
	switch_on_unasked()
	_flush.call_deferred()


## Wer nie gefragt wurde, ist jetzt dabei; wie bei der ersten Antwort mit neuer Kennung, ohne Altes aus der Zeit vor
## 0.16 (set_enabled). Ein Nein von früher bleibt.
static func switch_on_unasked() -> void:
	if not asked() and not needs_consent():
		set_enabled(true)


## Braucht diese Fassung eine ausdrückliche Einwilligung, bevor sie misst und sendet? Die Steam-Fassung (öffentlich
## verkauft), seit 0.27.3; Browser und iPhone-App liegen hinter Passwort bzw. TestFlight und bleiben ohne Frage.
static func needs_consent() -> bool:
	return (SteamBridge.running and not Presse.aktiv()) or ask_in_tests


## Für Tests: so tun, als bräuchte diese Fassung die Einwilligung (ohne Steam-Schnittstelle)
static var ask_in_tests := false


## Schon entschieden (Ja oder Nein, seit 0.17.16 sonst von selbst Ja)? Vorher sendet und speichert das Spiel nichts.
static func asked() -> bool:
	if needs_consent():
		return bool(Settings.read(CONSENT_KEY, false))
	return bool(Settings.read("statistik_frage", false))


## Im Presse-Modus nie: nichts messen, ablegen oder senden.
static func enabled() -> bool:
	return not Presse.aktiv() and asked() and bool(Settings.read("statistik", false))


## Knopf in der Bestenliste (bis 0.17.15 auch die Frage im Titelbild). Nein heißt auch: keine Kennung mehr auf
## dem Gerät, nichts Wartendes senden, die lokale Ablage löschen. Im Presse-Modus nichts davon. Bei der ersten Antwort überhaupt ebenso, auch
## bei Ja: Was bis 0.15 ohne Frage gesammelt wurde, geht nie raus, die Statistik beginnt mit neuer Kennung.
static func set_enabled(value: bool) -> void:
	# Presse-Modus: keine Statistik, und die normale Ablage (LOCAL liegt nicht im Presse-Ordner) bleibt, wie sie ist
	if Presse.aktiv():
		return
	var first := not asked()
	Settings.write("statistik_frage", true)
	if needs_consent():
		Settings.write(CONSENT_KEY, true)
	Settings.write("statistik", value)
	if not value or first:
		Settings.write("messkennung", "")
		Settings.write("runden_offen", [])
		if FileAccess.file_exists(LOCAL):
			DirAccess.remove_absolute(LOCAL)


## Zufällige Kennung dieses Geräts, nur für die Statistik (16 Hexziffern), beim ersten Mal erzeugt.
static func player_id() -> String:
	var id := str(Settings.read("messkennung", ""))
	if id.length() == 16 and id.is_valid_hex_number():
		return id
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	id = "%08x%08x" % [rng.randi(), rng.randi()]
	Settings.write("messkennung", id)
	return id


## Der Datensatz aus der Zusammenfassung der Runde (Game.summary) und dem, was das Ende verbucht hat
## (EndPanel.commit: Token-Cache). Online zählen Waffen und Gegenstände der eigenen Figur.
static func build(result: Dictionary, booked: Dictionary) -> Dictionary:
	var team: Array = result.get("team", [])
	var me := _me(result)
	var mine: Dictionary = team[me] if me < team.size() else {}
	var weapons: Array = []
	var total := 0.0
	for weapon in mine.get("weapons", []):
		total += float(weapon.get("damage", 0.0))
	for weapon in mine.get("weapons", []):
		weapons.append([str(weapon.get("icon", "")), int(weapon.get("level", 0)), bool(weapon.get("evolved", false)),
			bool(weapon.get("fusion", false)), roundi(100.0 * float(weapon.get("damage", 0.0)) / maxf(1.0, total))])
	var heroes: Array = []
	var training: Array = []
	for member in team:
		heroes.append(str(member.get("hero", "")))
		training.append(int(member.get("skills_total", 0)))
	var open := [0, 0, 0]
	for hero in Characters.playable():
		if Unlocks.hero_open(hero["id"]):
			open[0] += 1
	for map in Maps.LIST:
		if Unlocks.map_open(map["id"]):
			open[1] += 1
	for effort in Efforts.LIST:
		if Unlocks.effort_open(effort["id"]):
			open[2] += 1
	var record := {"v": SCHEMA, "id": str(result.get("run_id", "")), "spieler": player_id(), "version": Changelog.current(),
		"plattform": platform(), "eingabe": str(result.get("input", "")), "online": bool(result.get("online", false)),
		"ich": me, "koop": maxi(1, team.size()), "figuren": heroes, "karte": str(result.get("map", "buero")),
		"effort": str(result.get("effort", Efforts.DEFAULT)), "weiterbildung": training, "sieg": bool(result.get("won", false)),
		"zeit": roundi(float(result.get("time", 0.0))), "stufe": int(result.get("level", 1)), "erledigt": int(result.get("kills", 0)),
		"tokens": roundi(float(result.get("tokens", 0.0))), "cache": int(booked.get("earned", 0)), "verlauf": result.get("trail", []),
		"entwicklung": roundi(float(result.get("first_evolution", -1.0))), "waffen": weapons,
		"gegenstaende": mine.get("passives", {}), "zaehler": result.get("counters", {}), "bosse": result.get("downed", {}),
		"runde": int(Achievements.stats.get("RUNS", 0)), "offen": open, "erfolge": Achievements.count(),
		"verhalten": mine.get("behavior", {})}
	# Schema 5: woran die Runde scheiterte, Ausweichen, Sammeln und Bewegung je Phase (nur wenn gemessen wurde)
	var reactions: Dictionary = mine.get("reactions", {})
	if not reactions.is_empty():
		record.merge(reactions)
		record["phasen"] = mine.get("phases", [])
	var day: Dictionary = result.get("daily", {})
	if not day.is_empty():
		record["tagesauftrag"] = {"tag": str(day.get("key", "")), "besonderheit": str(day.get("rule", ""))}
	# Geschlossene Testphase: mit „Alles entsperren“ sind „offen“ und die Waffen nicht der echte Stand
	if Unlocks.all_open():
		record["alles_offen"] = true
	# Seit 0.28: Firma (Spielstand, sonst sähe die Auswertung bei zwei Firmen springende Rundenzahlen) und, wenn nicht die
	# eigene der Figur, die Startwaffe vom Charakterbildschirm
	record["firma"] = Settings.slot()
	# Seit 0.29: Modifier der Runde (Modifiers), nur wenn welche galten
	if not (result.get("modifiers", []) as Array).is_empty():
		record["modifier"] = (result["modifiers"] as Array).duplicate()
	var start := str(mine.get("start_weapon", ""))
	if start != "" and start != str(Characters.get_hero(str(mine.get("hero", "")))["weapon"]):
		record["startwaffe"] = start
	# Seit 0.32: Praktikanten (Interns), nur wenn welche mitkamen oder einer gefunden wurde
	var interns: Dictionary = result.get("interns", {})
	var brought: Array = interns.get("dabei", [])
	var found := str(interns.get("gefunden", ""))
	if not brought.is_empty() or found != "":
		var entry := {}
		if not brought.is_empty():
			entry["dabei"] = brought.duplicate()
		if found != "":
			entry["gefunden"] = found
			entry["zeit"] = int(interns.get("zeit", 0))
		record["praktikanten"] = entry
	record.merge(_tempo(result))
	return record


## Turbo (Game.turbo_from, pace): {"tempo": {"ab", "faktor"}}, ohne ihn leer.
static func _tempo(result: Dictionary) -> Dictionary:
	var from := float(result.get("turbo_from", -1.0))
	if from < 0.0:
		return {}
	return {"tempo": {"ab": roundi(from), "faktor": float(result.get("pace", Game.TURBO_PACE))}}


## Nummer der eigenen Figur im Team (online result.me, sonst die erste).
static func _me(result: Dictionary) -> int:
	var team: Array = result.get("team", [])
	return clampi(int(result.get("me", 0)), 0, maxi(0, team.size() - 1))


## Was Überstunden zum Datensatz der Runde beitragen (amend), unter „ueberstunden“. Zwei Arten von Werten:
## - nur die Überstunden: sekunden (nach dem Feierabend, Ebene 1: 17 Uhr), cache (ihr Token-Cache, gutgeschrieben unter
##   Game.overtime_id; der des Arbeitstags steht oben in cache), verlauf (je Minute danach [Stufe, wenigstes Leben in
##   Prozent])
## - Stand am Ende, seit 9 Uhr gezählt: stufe und erledigt (die Erledigten der Überstunden sind erledigt hier minus
##   erledigt oben, das bis zum Feierabend gilt)
## Seit Schema 6 dazu ende: „tod“ (alle am Boden), „feierabend“ (aus der Pause, online für sich) oder „abbruch“ (online
## die Verbindung weg; Game.overtime_end), bei „tod“ auch tod: Quelle des letzten Treffers der eigenen Figur
## (ReactionLog.SOURCES, nur wenn gemessen wurde). Lief der Turbo in den Überstunden, auch tempo wie im Datensatz.
static func overtime_fields(result: Dictionary, earned: int) -> Dictionary:
	var trail: Array = result.get("trail", [])
	var from := mini(int(result.get("closing", {}).get("trail", trail.size())), trail.size())
	var part := {"sekunden": roundi(float(result.get("overtime", 0.0))), "stufe": int(result.get("level", 1)),
		"erledigt": int(result.get("kills", 0)), "cache": earned, "verlauf": trail.slice(from)}
	var how := str(result.get("overtime_end", ""))
	if how != "":
		part["ende"] = how
	var team: Array = result.get("team", [])
	var me := _me(result)
	if how == "tod" and me < team.size():
		var mine: Dictionary = team[me]
		var cause := str(mine.get("reactions", {}).get("tod", ""))
		if cause != "":
			part["tod"] = cause
	part.merge(_tempo(result))
	return {"ueberstunden": part}


## Der Nachtrag der Überstunden für runden.php: nur, woran sich die Runde wiederfinden lässt (id, spieler, ich), und
## ihre Felder (overtime_fields).
static func addendum(result: Dictionary, fields: Dictionary) -> Dictionary:
	var record := {"v": SCHEMA, "nachtrag": "ueberstunden", "id": str(result.get("run_id", "")), "spieler": player_id(),
		"ich": _me(result)}
	record.merge(fields)
	return record


## Wo gespielt wird: Browser (am Handy „mobil“), Steam, sonst Desktop.
static func platform() -> String:
	if OS.has_feature("web"):
		return "mobil" if OS.has_feature("web_android") or OS.has_feature("web_ios") else "web"
	if SteamBridge.running:
		return "steam"
	if OS.get_name() == "iOS":
		return "ios"
	if OS.has_feature("ios") or OS.has_feature("android"):
		return "mobil"
	return "desktop"


## Am Ende einer Runde (EndPanel.commit): lokal ablegen und im Browser gleich senden, wenn die Statistik an ist, nach
## einem Feierabend mit dem Stand von 17 Uhr (Überstunden kommen als Nachtrag, amend). Runden mit Testtasten zählen
## nicht.
static func submit(result: Dictionary, booked: Dictionary) -> void:
	if not enabled() or result.get("cheated", false):
		return
	var record := build(result, booked)
	_keep_local(record)
	_queue(record)


## Ende der Überstunden (EndPanel.commit_overtime): ihre Felder (overtime_fields) lokal an den Datensatz der Runde
## hängen und im Browser als Nachtrag senden (addendum; hinter dem Datensatz in der Warteschlange, falls der noch nicht
## ankam). Mit Testtasten nichts, auch wenn sie erst in den Überstunden gedrückt wurden.
static func amend(result: Dictionary, earned: int) -> void:
	var run_id := str(result.get("run_id", ""))
	if not enabled() or run_id == "" or result.get("cheated", false):
		return
	var fields := overtime_fields(result, earned)
	_amend_local(run_id, fields)
	_queue(addendum(result, fields))


## Der Nachtrag mit dem Urteil über einen Teil der Runde (Schema 7): woran sich die Runde wiederfinden lässt (id,
## spieler, ich wie beim Nachtrag der Überstunden), teil, urteil, tipp_niedrig (null, wenn es nichts gibt).
static func verdict_addendum(result: Dictionary, part: String, verdict: Variant, tip: Variant) -> Dictionary:
	return {"v": SCHEMA, "nachtrag": "urteil", "id": str(result.get("run_id", "")), "spieler": player_id(), "ich": _me(result),
		"teil": part, "urteil": verdict, "tipp_niedrig": tip}


## Urteil über einen Teil der Runde und was aus dem Angebot von Effort niedrig wurde (EndPanel._send_verdict, wenn das
## Fenster am Ende verlassen wird): lokal an den Datensatz der Runde hängen (unter „urteile“ je Teil) und im Browser als
## Nachtrag senden, hinter der Runde in der Warteschlange. Unbekannte Werte zählen als null; ist beides null, geht nichts.
## Nicht abgeschaltet, nicht mit Testtasten (die Runde zählt dann nicht und ging nie raus). closing: Die Seite geht
## gerade zu oder in den Hintergrund; dann sendet navigator.sendBeacon, das auch beim Schließen noch ankommt (_beacon).
## Liefert, ob etwas abgelegt oder gesendet wurde.
static func judge(result: Dictionary, part: String, verdict: Variant, tip: Variant, closing: bool = false) -> bool:
	var run_id := str(result.get("run_id", ""))
	if not enabled() or run_id == "" or result.get("cheated", false) or not part in PARTS:
		return false
	var value: Variant = str(verdict) if verdict != null and str(verdict) in VERDICTS else null
	var offered: Variant = str(tip) if tip != null and str(tip) in TIPS and part == "tag" else null
	if value == null and offered == null:
		return false
	var record := verdict_addendum(result, part, value, offered)
	_edit_local(run_id, func(saved: Dictionary) -> void:
		var verdicts: Dictionary = saved["urteile"] if saved.get("urteile") is Dictionary else {}
		verdicts[part] = {"urteil": value, "tipp_niedrig": offered}
		saved["urteile"] = verdicts)
	# Je Runde und Teil höchstens einmal, auch wenn er schon wartet
	for waiting in Settings.read("runden_offen", []):
		if waiting is Dictionary and waiting.get("nachtrag", "") == "urteil" and waiting.get("id", "") == run_id \
				and int(waiting.get("ich", -1)) == int(record["ich"]) and waiting.get("teil", "") == part:
			return true
	if closing and _beacon(record):
		return true
	_queue(record)
	return true


## Beim Verlassen der Seite: navigator.sendBeacon schickt den Nachtrag auch dann noch los (eine HTTPRequest nicht mehr).
## Nur wenn nichts mehr wartet oder unterwegs ist, sonst käme er vor seiner Runde an; dann bleibt er in der Warteschlange
## (_queue) und geht beim nächsten Start mit, sofern der Browser die Einstellung noch speichern konnte.
static func _beacon(record: Dictionary) -> bool:
	if not OS.has_feature("web") or not enabled() or (main != null and main._busy) \
			or not (Settings.read("runden_offen", []) as Array).is_empty():
		return false
	# Zweimal: einmal JSON, dann als Zeichenkette für JavaScript
	var body := JSON.stringify(JSON.stringify(record))
	return bool(JavaScriptBridge.eval("navigator.sendBeacon(new URL('runden.php', location.href).href, %s)" % body, true))


## Wohin die iPhone-App sendet: öffentliche Subdomain ohne Passwortseite (Wunsch chrizz 04.11.2026, Bewegung für die
## Eichung des Spielermodells), dort nur runden.php (scripts/data_einrichten.py, scripts/data_deploy.sh)
const APP_URL := "https://data.tokendefenders.com/runden.php"
## Datenschutzerklärung, öffentlich neben der Annahme (scripts/data_deploy.sh), in der Einwilligungstafel genannt
const PRIVACY_URL := "data.tokendefenders.com/datenschutz.html"


## Sendet diese Fassung? Der Browser (an runden.php neben dem Spiel), die iPhone-App und seit 0.27.3 die Steam-Fassung
## (beide an APP_URL); sonst lokal. Unter Steam nur nach Einwilligung (needs_consent, enabled).
static func sends() -> bool:
	return OS.has_feature("web") or OS.get_name() == "iOS" or SteamBridge.running


## In die Warteschlange „runden_offen“ (die neuesten PENDING_MAX) und senden, wo sends() gilt; sonst bleibt alles lokal.
static func _queue(record: Dictionary) -> void:
	if not sends() and not queue_everywhere:
		return
	var pending: Array = Settings.read("runden_offen", [])
	pending.append(record)
	Settings.write("runden_offen", pending.slice(maxi(0, pending.size() - PENDING_MAX)))
	if main != null:
		main._flush()


## Den letzten Datensatz dieser Runde in user://runden.jsonl ergänzen.
static func _amend_local(run_id: String, fields: Dictionary) -> void:
	_edit_local(run_id, func(record: Dictionary) -> void: record.merge(fields, true))


## Den letzten Datensatz dieser Runde in user://runden.jsonl ändern (edit bekommt ihn als Wörterbuch); ohne ihn bleibt
## die Datei, wie sie ist.
static func _edit_local(run_id: String, edit: Callable) -> void:
	if not FileAccess.file_exists(LOCAL):
		return
	var lines := Array(FileAccess.get_file_as_string(LOCAL).split("\n", false))
	for k in range(lines.size() - 1, -1, -1):
		var record: Variant = JSON.parse_string(lines[k])
		if record is Dictionary and str(record.get("id", "")) == run_id:
			edit.call(record)
			lines[k] = JSON.stringify(record)
			var file := FileAccess.open(LOCAL, FileAccess.WRITE)
			if file != null:
				file.store_string("\n".join(PackedStringArray(lines)) + "\n")
			return


## Die letzten KEEP Runden als Zeilen in user://runden.jsonl.
static func _keep_local(record: Dictionary) -> void:
	var lines: Array = []
	if FileAccess.file_exists(LOCAL):
		var text := FileAccess.get_file_as_string(LOCAL)
		lines = Array(text.split("\n", false))
	lines.append(JSON.stringify(record))
	var file := FileAccess.open(LOCAL, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(PackedStringArray(lines.slice(maxi(0, lines.size() - KEEP)))) + "\n")


## Hat runden.php den Datensatz gespeichert? Nur dann antwortet es mit {"ok": true}.
static func arrived(code: int, text: String) -> bool:
	# JSON.new statt JSON.parse_string: Die Passwortseite ist HTML, das soll keinen Fehler melden
	var json := JSON.new()
	if code != 200 or json.parse(text) != OK:
		return false
	return json.data is Dictionary and json.data.get("ok", false) == true


## Ältesten wartenden Datensatz senden; die nächsten folgen, wenn er angekommen ist (so kommt ein Nachtrag nie vor
## seiner Runde an).
func _flush() -> void:
	# Abgeschaltet nichts senden, auch nichts, was aus der Zeit vor 0.16 noch wartet
	if _busy or not sends() or not enabled():
		return
	var pending: Array = Settings.read("runden_offen", [])
	if pending.is_empty():
		return
	var url := str(JavaScriptBridge.eval("new URL('runden.php', location.href).href", true)) if OS.has_feature("web") \
		else APP_URL
	_busy = true
	_sent = JSON.stringify(pending[0])
	if _request.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, _sent) != OK:
		_busy = false
		_sent = ""


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	# Angekommen (oder vom Server als unbrauchbar abgelehnt, dann hilft auch kein zweiter Versuch). Die
	# Passwortseite antwortet ebenfalls mit 200, ohne gültiges Cookie bleibt der Datensatz also liegen.
	if result == HTTPRequest.RESULT_SUCCESS and (arrived(code, body.get_string_from_utf8()) or code == 400):
		# Den gesendeten Eintrag entfernen, nicht den Kopf: Ist die Schlange während der Anfrage voll geworden, hat
		# _queue den gesendeten vorn herausgekürzt, und der Kopf wäre ein anderer, noch ungesendeter Datensatz
		var pending: Array = Settings.read("runden_offen", [])
		for k in pending.size():
			if JSON.stringify(pending[k]) == _sent:
				pending.remove_at(k)
				Settings.write("runden_offen", pending)
				break
		_sent = ""
		_flush()
