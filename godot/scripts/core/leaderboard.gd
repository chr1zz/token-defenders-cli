class_name Leaderboard
extends Node
## Die Bestenliste: die besten Runden je Karte holen und die eigene eintragen. Im Browser auf dem Server
## (deploy/bestenliste.php neben dem Spiel; die Anfrage geht an dieselbe Adresse wie das Spiel und trägt
## so das Zugangs-Cookie der Passwortseite mit), unter Steam in Steams Bestenlisten (je Karte eine,
## BESTENLISTE_<KARTE>, entstehen beim ersten Abruf). Punkte unter Steam: volle Sekunden mal 1.000.000
## plus Erledigte, so sortiert Steam wie bestenliste.php nach Zeit, dann nach Erledigten; Details sind
## Figur (Nummer in Characters.LIST), Stufe und Feierabend. Kommt eine Anfrage, während noch eine läuft,
## wartet sie.
##
## Dazu eigene Listen für Überstunden (je Karte, nach der Zeit nach dem Feierabend, Ebene 1: 17 Uhr; ?liste=ueberstunden,
## unter Steam BESTENLISTE_UE_<KARTE>) und den Tagesauftrag (je Tag und Auftrag; ?tag=…&auftrag=…, unter Steam
## BESTENLISTE_TAG_<JJJJMMTT>). Eine Runde mit Überstunden steht in der normalen Liste mit den Werten vom Feierabend
## (als Feierabend), Runden im Tagesauftrag nur in dessen Liste (entry_for). Jede Anfrage merkt sich, für welche Liste
## sie ist (kind: „karte“, „ueberstunden“, „tag“), und ihre Antwort nennt sie mit: Kommt die Antwort auf den Eintrag am
## Feierabend erst nach dem Ende der Überstunden, gilt sie trotzdem der normalen Liste.
##
## Ab Ebene 2 (Pflichttermin, Maps.has_duty): „zeit“ ist wie überall die Uhr am Ende der Runde in Spielsekunden seit 9 Uhr,
## dort also bis RUN_LENGTH + Game.DUTY_SPAN; der Feierabend ist der Fall des Endbosses samt fester Feierabendrunde
## (Game.won_at, DUTY_LAP: der Rang hängt nicht daran, wie lange danach noch Beute flog). Gereiht wird
## nach duty_rank (wie rang() in bestenliste.php): Feierabend vor allem anderen, früherer Feierabend vor späterem, sonst
## länger durchgehalten. Unter Steam steht der Rang in den Punkten (mal LONG_FACTOR plus Erledigte). Bekannte Grenze:
## Steams Listen der Überstunden zeigen dort 17 Uhr als Beginn, die Bestenliste im Browser rechnet genau.

## Antwort: Einträge, eigener Platz und Zahl der Runden der Liste kind; nach dem Eintragen von Überstunden map_place, der
## Platz derselben Runde in der normalen Liste der Karte (dort mit den Werten von 17 Uhr; bestenliste.php platz_karte),
## sonst 0.
signal listed(entries: Array, place: int, total: int, kind: String, map_place: int)
signal failed(reason: String)

const NAME_LENGTH := 16
const STEAM_PREFIX := "BESTENLISTE_"
const STEAM_TOP := 10
## Steam: k_ELeaderboardSortMethodDescending, k_ELeaderboardDisplayTypeNumeric, k_ELeaderboardDataRequestGlobal
const STEAM_DESCENDING := 2
const STEAM_NUMERIC := 1
const STEAM_GLOBAL := 0
const SCORE_FACTOR := 1000000
## So lange auf Steam warten; bei Netzfehlern meldet GodotSteam gar nichts zurück
const STEAM_TIMEOUT_MS := 15000
## Überstunden und Tagesauftrag unter Steam: volle Sekunden mal 100.000 plus Erledigte (so passen gut fünf Stunden in
## die 32 Bit der Punkte)
const LONG_FACTOR := 100000
const LONG_SECONDS := 21000
## Ab Ebene 2: Rang eines Feierabends (duty_rank), über jeder Niederlage; dieselbe Zahl in bestenliste.php
## (FEIERABEND_RANG)
const DUTY_WON := 10000

var _request: HTTPRequest
var _busy := false
## Für welche Liste die laufende Anfrage im Browser ist; wartende Anfragen als [Methode, Inhalt, Abfrage, Liste]
var _sent_kind := ""
var _waiting: Array = []
## Unter Steam: Karte → Handle der Bestenliste, der laufende Auftrag und die wartenden
var _handles := {}
var _job := {}
var _jobs: Array = []


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.timeout = 15.0
	add_child(_request)
	_request.request_completed.connect(_on_completed)
	if on_steam():
		var steam := SteamBridge.steam
		# Sonst liefert GodotSteam die Details (Figur, Stufe, Feierabend) beim Herunterladen nicht mit
		if steam.has_method("set_leaderboard_details_max"):
			steam.call("set_leaderboard_details_max", 3)
		steam.connect("leaderboard_find_result", _on_steam_found)
		steam.connect("leaderboard_score_uploaded", _on_steam_uploaded)
		steam.connect("leaderboard_scores_downloaded", _on_steam_downloaded)


static func available() -> bool:
	return OS.has_feature("web") or on_steam()


## Steam-Fassung: Bestenliste bei Steam, Name aus Steam (kein Spitzname nötig).
static func on_steam() -> bool:
	return SteamBridge.running and not OS.has_feature("web")


## Spitzname ohne Steuerzeichen und doppelte Leerzeichen, höchstens 16 Zeichen.
static func clean_name(text: String) -> String:
	var parts := text.strip_edges().split(" ", false)
	var joined := " ".join(parts)
	var out := ""
	for character in joined:
		if character.unicode_at(0) >= 32:
			out += character
	return out.left(NAME_LENGTH)


static func nickname() -> String:
	return clean_name(str(Settings.read("spitzname", "")))


## Die besten Runden einer Karte.
func fetch(map_id: String = "buero") -> void:
	if on_steam():
		_steam({"do": "liste", "map": map_id, "kind": "karte", "duty": Maps.has_duty(map_id)})
		return
	_send(HTTPClient.METHOD_GET, "", "karte=" + map_id.uri_encode(), "karte")


## Die längsten Überstunden einer Karte; je Eintrag „zeit“ als Uhrzeit am Ende (Feierabend plus Überstunden), „stufe“ und
## „erledigt“ am Ende.
func fetch_overtime(map_id: String) -> void:
	if on_steam():
		_steam({"do": "liste", "map": "ue_" + map_id, "long": true, "base": Game.RUN_LENGTH, "kind": "ueberstunden"})
		return
	_send(HTTPClient.METHOD_GET, "", "karte=%s&liste=ueberstunden" % map_id.uri_encode(), "ueberstunden")


## Die Tagesliste eines Auftrags (Daily.for_day).
func fetch_daily(day: Dictionary) -> void:
	if on_steam():
		_steam({"do": "liste", "map": daily_board(day), "long": true, "base": 0.0, "kind": "tag"})
		return
	_send(HTTPClient.METHOD_GET, "", "tag=%s&auftrag=%s" % [str(day["key"]).uri_encode(), Daily.signature(day).uri_encode()], "tag")


## Trägt eine Runde ein, wie bestenliste.php sie erwartet; die Antwort gilt für ihre Liste (kind_for: Karte,
## Überstunden der Karte oder Tagesauftrag). Unter Steam mit dem Namen aus Steam, player_name zählt dann nicht.
func submit(result: Dictionary, player_name: String) -> void:
	var plan := entry_for(result, player_name)
	if on_steam():
		# Nach Überstunden zuerst noch einmal der Feierabend um 17 Uhr in die normale Liste, wie bestenliste.php es mit
		# demselben Eintrag tut: Ging der Eintrag um 17 Uhr schief, fehlte er dort sonst. Stand er schon da, ändert sich
		# nichts (Steam behält den besten Wert); ein Fehler dabei bleibt still, gemeldet hat ihn schon der erste Versuch.
		var closing: Dictionary = plan.get("closing", {})
		if not closing.is_empty():
			_steam({"do": "eintragen", "map": str(closing["board"]), "score": int(closing["score"]), "details": closing["details"],
				"long": false, "base": 0.0, "kind": "karte", "quiet": true, "duty": bool(plan.get("duty", false))})
		_steam({"do": "eintragen", "map": str(plan["board"]), "score": int(plan["score"]), "details": plan["details"],
			"long": bool(plan["long"]), "base": float(plan.get("base", 0.0)), "kind": str(plan["kind"]),
			"duty": bool(plan.get("duty", false)) and str(plan["kind"]) == "karte"})
		return
	_send(HTTPClient.METHOD_POST, JSON.stringify(plan["entry"]), str(plan["query"]), str(plan["kind"]))


## In welche Liste eine Runde gehört: „tag“ (Tagesauftrag), „ueberstunden“ (mindestens eine volle Sekunde nach dem
## Feierabend; in der normalen Liste steht sie dabei mit den Werten vom Feierabend) oder „karte“.
static func kind_for(result: Dictionary) -> String:
	var day: Dictionary = result.get("daily", {})
	if not day.is_empty():
		return "tag"
	return "ueberstunden" if int(float(result.get("overtime", 0.0))) >= 1 else "karte"


## Was eine Runde einträgt: kind (kind_for), entry (Felder für bestenliste.php), query (welche Liste antwortet), für
## Steam board, score, details und long. Nach Überstunden stehen in der normalen Liste die Werte vom Feierabend (Ebene 1
## um 17 Uhr; ein Feierabend wie jeder andere), dazu ueberstunden (Sekunden nach dem Feierabend), ue_stufe und
## ue_erledigt am Ende; für Steam dann closing (board, score und details des Feierabends in der normalen Liste). Weniger als eine Sekunde
## Überstunden trägt nur den Feierabend ein (bestenliste.php verlangt mindestens eine). Im Tagesauftrag mit tag und
## auftrag und der ganzen Zeit samt Überstunden, nur in der Tagesliste.
static func entry_for(result: Dictionary, player_name: String) -> Dictionary:
	var map_id := str(result.get("map", "buero"))
	var kind := kind_for(result)
	var entry := {"id": result["run_id"], "name": clean_name(player_name), "figur": result["hero"], "karte": map_id,
		"zeit": int(result["time"]), "feierabend": bool(result["won"]), "stufe": int(result["level"]),
		"erledigt": int(result["kills"]), "tokens": int(result["tokens"]), "version": Changelog.current()}
	var plan := {"kind": kind, "entry": entry, "query": "karte=" + map_id.uri_encode(), "board": map_id, "score": steam_score(result),
		"details": steam_details(result), "long": false, "duty": Maps.has_duty(map_id)}
	var day: Dictionary = result.get("daily", {})
	if kind == "tag":
		entry["tag"] = str(day["key"])
		entry["auftrag"] = Daily.signature(day)
		plan["query"] = "tag=%s&auftrag=%s" % [str(day["key"]).uri_encode(), str(entry["auftrag"]).uri_encode()]
		plan["board"] = daily_board(day)
		plan["score"] = long_score(float(result["time"]), int(result["kills"]))
		plan["long"] = true
	elif result.has("overtime"):
		# Der Feierabend (Ebene 1 um 17 Uhr, ab Ebene 2 nach dem Pflichttermin), wie er in der normalen Liste steht
		var closing: Dictionary = result.get("closing", {})
		var closed_at := float(closing.get("time", Game.RUN_LENGTH))
		var at_five := {"hero": result["hero"], "time": closed_at, "won": true, "level": int(closing.get("level", result["level"])),
			"kills": int(closing.get("kills", result["kills"])), "map": map_id}
		entry["zeit"] = int(closed_at)
		entry["feierabend"] = true
		entry["stufe"] = int(at_five["level"])
		entry["erledigt"] = int(at_five["kills"])
		entry["tokens"] = int(closing.get("tokens", entry["tokens"]))
		plan["score"] = steam_score(at_five)
		plan["details"] = steam_details(at_five)
		if kind == "ueberstunden":
			var overtime := float(result["overtime"])
			entry["ueberstunden"] = int(overtime)
			entry["ue_stufe"] = int(result["level"])
			entry["ue_erledigt"] = int(result["kills"])
			plan["closing"] = {"board": map_id, "score": plan["score"], "details": plan["details"]}
			plan["query"] += "&liste=ueberstunden"
			plan["board"] = "ue_" + map_id
			plan["score"] = long_score(overtime, int(result["kills"]))
			plan["details"] = steam_details(result)
			plan["long"] = true
			plan["base"] = closed_at
	return plan


## Name der Steam-Bestenliste eines Tagesauftrags (ohne Präfix): „tag_20261019“.
static func daily_board(day: Dictionary) -> String:
	return "tag_" + str(day["key"]).replace("-", "")


func _send(method: HTTPClient.Method, body: String, query: String, kind: String) -> void:
	if not available():
		failed.emit(Lang.t("Die Bestenliste gibt es nur im Browser."))
		return
	if _busy:
		_waiting.append([method, body, query, kind])
		return
	var url: Variant = JavaScriptBridge.eval("new URL('bestenliste.php', location.href).href", true)
	_busy = true
	_sent_kind = kind
	var error := _request.request(str(url) + "?" + query, ["Content-Type: application/json"], method, body)
	if error != OK:
		_busy = false
		failed.emit(Lang.t("Bestenliste nicht erreichbar."))


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	var kind := _sent_kind
	var data: Variant = null
	var json := JSON.new()
	if result == HTTPRequest.RESULT_SUCCESS and json.parse(body.get_string_from_utf8()) == OK:
		data = json.data
	if code == 200 and data is Dictionary and data.get("liste") is Array:
		for entry: Variant in data["liste"]:
			if entry is Dictionary:
				Art.need_cjk(str(entry.get("name", "")), self)
		listed.emit(data["liste"], int(data.get("platz", 0)), int(data.get("anzahl", 0)), kind, int(data.get("platz_karte", 0)))
	elif data is Dictionary and data.get("fehler") is String:
		failed.emit(Lang.t("Bestenliste: %s") % data["fehler"])
	else:
		failed.emit(Lang.t("Bestenliste nicht erreichbar."))
	if not _waiting.is_empty():
		var next: Array = _waiting.pop_front()
		_send(next[0], next[1], next[2], next[3])


## Punkte für Überstunden und Tagesauftrag unter Steam: volle Sekunden mal 100.000 plus Erledigte.
static func long_score(seconds: float, kills: int) -> int:
	return clampi(int(seconds), 0, LONG_SECONDS) * LONG_FACTOR + clampi(kills, 0, LONG_FACTOR - 1)


## Ein Eintrag aus einer Steam-Liste für Überstunden (base: Uhr des Feierabends, beim Abruf 900; „zeit“ als Uhr am Ende)
## oder Tagesauftrag (base 0).
static func long_entry(score: int, details: PackedInt32Array, player_name: String, base: float) -> Dictionary:
	var entry := steam_entry(0, details, player_name)
	entry["zeit"] = base + float(score / LONG_FACTOR)
	entry["erledigt"] = score % LONG_FACTOR
	return entry


## Punkte für Steam: volle Sekunden (höchstens ein Arbeitstag) mal 1.000.000 plus Erledigte; ab Ebene 2 der Rang
## (duty_rank) mal LONG_FACTOR plus Erledigte.
static func steam_score(result: Dictionary) -> int:
	if Maps.has_duty(str(result.get("map", ""))):
		return duty_rank(float(result.get("time", 0.0)), bool(result.get("won", false))) * LONG_FACTOR \
			+ clampi(int(result.get("kills", 0)), 0, LONG_FACTOR - 1)
	var seconds := clampi(int(result.get("time", 0)), 0, int(Game.RUN_LENGTH))
	return seconds * SCORE_FACTOR + clampi(int(result.get("kills", 0)), 0, SCORE_FACTOR - 1)


## Rang einer Runde mit Pflichttermin (ab Ebene 2), wie rang() in bestenliste.php: Feierabend vor allem anderen,
## früherer vor späterem; sonst nach der Zeit (länger durchgehalten). Höchstens DUTY_WON + RUN_LENGTH + DUTY_SPAN.
static func duty_rank(seconds: float, won: bool) -> int:
	var limit := int(Game.RUN_LENGTH) + Game.DUTY_SPAN
	var at := clampi(int(seconds), 0, limit)
	return DUTY_WON + limit - at if won else at


## Ein Eintrag aus einer Steam-Liste eines Models mit Pflichttermin (Punkte aus steam_score).
static func duty_entry(score: int, details: PackedInt32Array, player_name: String) -> Dictionary:
	var entry := steam_entry(0, details, player_name)
	var rank := score / LONG_FACTOR
	var won := rank >= DUTY_WON
	entry["zeit"] = DUTY_WON + int(Game.RUN_LENGTH) + Game.DUTY_SPAN - rank if won else rank
	entry["feierabend"] = won
	entry["erledigt"] = score % LONG_FACTOR
	return entry


static func steam_details(result: Dictionary) -> PackedInt32Array:
	var hero := 0
	for k in Characters.LIST.size():
		if Characters.LIST[k]["id"] == str(result.get("hero", "marius")):
			hero = k
	return PackedInt32Array([hero, int(result.get("level", 1)), 1 if result.get("won", false) else 0])


## Ein Eintrag von Steam so, wie die Bestenliste ihn zeigt (gleiche Felder wie bestenliste.php).
static func steam_entry(score: int, details: PackedInt32Array, player_name: String) -> Dictionary:
	var hero: Dictionary = Characters.LIST[clampi(details[0] if details.size() > 0 else 0, 0, Characters.LIST.size() - 1)]
	return {"name": player_name, "figur": hero["id"], "zeit": score / SCORE_FACTOR, "erledigt": score % SCORE_FACTOR,
		"stufe": details[1] if details.size() > 1 else 1, "feierabend": details.size() > 2 and details[2] == 1}


func _steam(job: Dictionary) -> void:
	_jobs.append(job)
	_steam_next()


func _steam_next() -> void:
	if not _job.is_empty() or _jobs.is_empty():
		return
	_job = _jobs.pop_front()
	_job["since"] = Time.get_ticks_msec()
	var handle := int(_handles.get(_job["map"], 0))
	if handle == 0:
		# Angelegt wird eine Liste nur beim Eintragen: Wer bloß schaut, legte sonst etwa für jeden Tag eine Liste des
		# Tagesauftrags an
		var board := STEAM_PREFIX + str(_job["map"]).to_upper()
		if _job["do"] == "eintragen":
			SteamBridge.steam.call("findOrCreateLeaderboard", board, STEAM_DESCENDING, STEAM_NUMERIC)
		else:
			SteamBridge.steam.call("findLeaderboard", board)
	else:
		_steam_go(handle)


func _steam_go(handle: int) -> void:
	_job["handle"] = handle
	if _job["do"] == "eintragen":
		SteamBridge.steam.call("uploadLeaderboardScore", int(_job["score"]), true, _job["details"], handle)
	else:
		SteamBridge.steam.call("downloadLeaderboardEntries", 1, STEAM_TOP, STEAM_GLOBAL, handle)


func _steam_done() -> void:
	_job = {}
	_steam_next()


## Der laufende Steam-Auftrag ist gescheitert: melden (außer still, siehe submit), dann der nächste.
func _steam_failed() -> void:
	if not bool(_job.get("quiet", false)):
		failed.emit(Lang.t("Bestenliste nicht erreichbar."))
	_steam_done()


func _process(_delta: float) -> void:
	if not _job.is_empty() and Time.get_ticks_msec() - int(_job["since"]) > STEAM_TIMEOUT_MS:
		_steam_failed()


## Die Signale von Steam gehen an alle Bestenlisten: nur die Antwort auf den eigenen Auftrag zählt.
func _mine(handle: int) -> bool:
	return not _job.is_empty() and int(_job.get("handle", 0)) == handle


func _on_steam_found(handle: int, found: int) -> void:
	if _job.is_empty() or _job.has("handle"):
		return
	if handle != 0 and str(SteamBridge.steam.call("getLeaderboardName", handle)) != STEAM_PREFIX + str(_job["map"]).to_upper():
		return
	if found == 0 or handle == 0:
		# Noch nie eingetragen (nur gesucht, nicht angelegt): eine leere Liste, kein Fehler
		if _job["do"] == "liste" and not _job.has("place"):
			listed.emit([], 0, 0, str(_job.get("kind", "karte")), 0)
			_steam_done()
		else:
			_steam_failed()
		return
	_handles[_job["map"]] = handle
	_steam_go(handle)


func _on_steam_uploaded(success: bool, handle: int, score: Dictionary) -> void:
	if not _mine(handle):
		return
	if not success:
		_steam_failed()
		return
	_job["place"] = int(score.get("global_rank_new", 0))
	_job["do"] = "liste"
	_steam_go(handle)


func _on_steam_downloaded(_message: String, handle: int, entries: Array) -> void:
	if not _mine(handle) or _job["do"] != "liste":
		return
	var steam := SteamBridge.steam
	var out: Array = []
	for entry in entries:
		var score := int(entry.get("score", 0))
		var details: PackedInt32Array = entry.get("details", PackedInt32Array())
		var player_name := str(steam.call("getFriendPersonaName", int(entry.get("steam_id", 0))))
		Art.need_cjk(player_name, self)
		if _job.get("long", false):
			out.append(long_entry(score, details, player_name, float(_job.get("base", 0.0))))
		elif _job.get("duty", false):
			out.append(duty_entry(score, details, player_name))
		else:
			out.append(steam_entry(score, details, player_name))
	listed.emit(out, int(_job.get("place", 0)), int(steam.call("getLeaderboardEntryCount", handle)), str(_job.get("kind", "karte")),
		0)
	_steam_done()
