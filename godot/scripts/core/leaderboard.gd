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
##
## Monatslisten (nur Steam, seit 0.43.2): Was in die normale Liste einer Karte geht (auch der Feierabend nach Überstunden,
## mit dessen Werten und im Monat des Feierabends, Game.closing „month“), geht dazu still in BESTENLISTE_M_<KARTE>_<JJJJMM>
## (Monat in UTC wie auf der Infoseite, this_month; gleiche Punkte und Details, Steam behält je Spieler den besten Wert).
## Nur hochladen, keine Antwort ans Spiel; die Infoseite zeigt sie (deploy/seite/steam-bestenliste.php). Überstunden und
## Tagesauftrag haben keine Monatsliste.
##
## Unter Steam laufen alle Aufträge über eine gemeinsame Schlange, die das Endfenster überlebt (SteamBoards): Wer gleich neu
## startet, verliert keinen Eintrag. Sie achtet auf Steams Grenze für das Hochladen und schickt Monatswerte nur mit Luft.

## Antwort: Einträge, eigener Platz und Zahl der Runden der Liste kind; nach dem Eintragen von Überstunden map_place, der
## Platz derselben Runde in der normalen Liste der Karte (dort mit den Werten von 17 Uhr; bestenliste.php platz_karte),
## sonst 0.
## Alle drei Signale nennen request, die Nummer der Anfrage, die submit, fetch, fetch_overtime und fetch_daily
## zurückgeben (je Knoten fortlaufend ab 1): Wer nur die zuletzt gestellte Anfrage zeigt, übergeht ältere Antworten
## (Endfenster nach Überstunden, schnelles Umschalten der Liste; Codex-Review zu #75). Fehler, die schon beim Stellen
## feststehen, kommen erst danach (deferred), wenn die Nummer beim Aufrufer angekommen ist.
signal listed(entries: Array, place: int, total: int, kind: String, map_place: int, request: int)
signal failed(reason: String, kind: String, request: int)
## Unter Steam: Der Eintrag für die Liste kind wartet schon länger (Steams Grenze für das Hochladen, SteamBoards.LATER_MS)
## und geht später hoch; listed oder failed kommen danach noch.
signal delayed(kind: String, request: int)

const NAME_LENGTH := 16
## Was bestenliste.php als Fehler schicken kann, damit es übersetzt wird (test_lang prüft die Einträge, server_pruefen.py
## und test_lang, dass jeder Fehlertext der PHP-Datei hier steht)
const SERVER_MESSAGES := ["Liste nicht lesbar", "Kein Platz für die Liste", "Liste gerade belegt", "Angaben unvollständig",
	"Angaben unplausibel", "Liste nicht gespeichert", "Unbekannte Karte", "Unbekannter Tagesauftrag", "Nur GET und POST",
	"Kein JSON", "Zu viele Einträge, später noch einmal", "Überstunden unplausibel"]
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
## Für welche Liste die laufende Anfrage im Browser ist und welche Nummer sie hat; wartende Anfragen als [Methode, Inhalt,
## Abfrage, Liste, Nummer]
var _sent_kind := ""
var _sent_request := 0
## Zuletzt vergebene Nummer einer Anfrage (_ask)
var _requests := 0
var _waiting: Array = []


func _ready() -> void:
	_request = HTTPRequest.new()
	_request.timeout = 15.0
	add_child(_request)
	_request.request_completed.connect(_on_completed)
	if on_steam():
		SteamBoards.get_shared()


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


## Neue Nummer für eine Anfrage (siehe Signale).
func _ask() -> int:
	_requests += 1
	return _requests


## Die besten Runden einer Karte; gibt die Nummer der Anfrage zurück.
func fetch(map_id: String = "buero") -> int:
	var request := _ask()
	if on_steam():
		_steam({"do": "liste", "map": map_id, "kind": "karte", "duty": Maps.has_duty(map_id), "request": request})
		return request
	_send(HTTPClient.METHOD_GET, "", "karte=" + map_id.uri_encode(), "karte", request)
	return request


## Die längsten Überstunden einer Karte; je Eintrag „zeit“ als Uhrzeit am Ende (Feierabend plus Überstunden), „stufe“ und
## „erledigt“ am Ende.
func fetch_overtime(map_id: String) -> int:
	var request := _ask()
	if on_steam():
		_steam({"do": "liste", "map": "ue_" + map_id, "long": true, "base": Game.RUN_LENGTH, "kind": "ueberstunden",
			"request": request})
		return request
	_send(HTTPClient.METHOD_GET, "", "karte=%s&liste=ueberstunden" % map_id.uri_encode(), "ueberstunden", request)
	return request


## Die Tagesliste eines Auftrags (Daily.for_day).
func fetch_daily(day: Dictionary) -> int:
	var request := _ask()
	if on_steam():
		_steam({"do": "liste", "map": daily_board(day), "long": true, "base": 0.0, "kind": "tag", "request": request})
		return request
	_send(HTTPClient.METHOD_GET, "", "tag=%s&auftrag=%s" % [str(day["key"]).uri_encode(), Daily.signature(day).uri_encode()],
		"tag", request)
	return request


## Trägt eine Runde ein, wie bestenliste.php sie erwartet; die Antwort gilt für ihre Liste (kind_for: Karte,
## Überstunden der Karte oder Tagesauftrag). Unter Steam mit dem Namen aus Steam, player_name zählt dann nicht. Gibt die
## Nummer der Anfrage zurück (unter Steam nach Überstunden auch die des stillen Feierabends, Liste „karte“), im
## Presse-Modus 0 ohne Eintrag.
func submit(result: Dictionary, player_name: String) -> int:
	# Presse-Modus: nie in eine Bestenliste (das Endfenster sagt es, EndPanel.board_refusal)
	if Presse.aktiv():
		return 0
	var plan := entry_for(result, player_name)
	var request := _ask()
	if on_steam():
		# Nach Überstunden zuerst noch einmal der Feierabend um 17 Uhr in die normale Liste, wie bestenliste.php es mit
		# demselben Eintrag tut: Ging der Eintrag um 17 Uhr schief, fehlte er dort sonst. Stand er schon da, ändert sich
		# nichts (Steam behält den besten Wert); ein Fehler dabei bleibt still, gemeldet hat ihn schon der erste Versuch.
		var jobs: Array = []
		var closing: Dictionary = plan.get("closing", {})
		if not closing.is_empty():
			jobs.append({"do": "eintragen", "map": str(closing["board"]), "score": int(closing["score"]), "details": closing["details"],
				"long": false, "base": 0.0, "kind": "karte", "quiet": true, "duty": bool(plan.get("duty", false)), "request": request})
		jobs.append({"do": "eintragen", "map": str(plan["board"]), "score": int(plan["score"]), "details": plan["details"],
			"long": bool(plan["long"]), "base": float(plan.get("base", 0.0)), "kind": str(plan["kind"]),
			"duty": bool(plan.get("duty", false)) and str(plan["kind"]) == "karte", "request": request})
		for job in jobs:
			_steam(job)
		# Still auch in die Liste des Monats (nur hochladen: keine Antwort, kein Fehler fürs Endfenster); die gemeinsame
		# Schlange merkt den besten Wert und schickt ihn, wenn Steams Grenze für das Hochladen es zulässt
		var month: Dictionary = plan.get("month", {})
		if not month.is_empty():
			SteamBoards.get_shared().hold_month(str(month["board"]), int(month["score"]), month["details"])
		return request
	_send(HTTPClient.METHOD_POST, JSON.stringify(plan["entry"]), str(plan["query"]), str(plan["kind"]), request)
	return request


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
## auftrag und der ganzen Zeit samt Überstunden, nur in der Tagesliste. Außer im Tagesauftrag für Steam auch month (board,
## score und details wie in der normalen Liste, für die Liste des Monats; month: JJJJMM, sonst nach Überstunden der Monat
## des Feierabends aus closing, sonst dieser Monat in UTC).
static func entry_for(result: Dictionary, player_name: String, month: String = "") -> Dictionary:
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
	if kind != "tag":
		# Die Werte der normalen Liste (nach Überstunden die vom Feierabend, wie closing)
		var shown: Dictionary = plan.get("closing", plan)
		# Nach Überstunden der Monat des Feierabends: Er stand schon um 17 Uhr in dessen Liste, ein Monatswechsel in den
		# Überstunden brächte ihn sonst ein zweites Mal in eine zweite
		var closed_in := str(result.get("closing", {}).get("month", ""))
		var chosen := month if month != "" else closed_in if closed_in != "" else this_month()
		plan["month"] = {"board": month_board(map_id, chosen), "score": shown["score"], "details": shown["details"]}
	return plan


## Monat als JJJJMM aus einem Datum wie Time.get_date_dict_from_system(): „202612“.
static func month_key(date: Dictionary) -> String:
	return "%04d%02d" % [int(date["year"]), int(date["month"])]


## Dieser Monat in UTC, wie steam-bestenliste.php ihn für „Diesen Monat“ und „Letzter Monat“ rechnet (in Ortszeit stünde
## eine Runde kurz nach Mitternacht am Monatsersten östlich von UTC in einer Liste, die die Seite noch nicht anbietet).
static func this_month() -> String:
	if clock_month != "":
		return clock_month
	return month_key(Time.get_datetime_dict_from_system(true))


## Nur für Tests: die Uhr auf diesen Monat (JJJJMM) gestellt, leer heißt die Systemuhr
static var clock_month := ""


## Name der Steam-Liste einer Karte in einem Monat (ohne Präfix): „m_buero_202612“, bei Steam BESTENLISTE_M_BUERO_202612.
static func month_board(map_id: String, month: String) -> String:
	return "m_%s_%s" % [map_id, month]


## Name der Steam-Bestenliste eines Tagesauftrags (ohne Präfix): „tag_20261019“.
static func daily_board(day: Dictionary) -> String:
	return "tag_" + str(day["key"]).replace("-", "")


func _send(method: HTTPClient.Method, body: String, query: String, kind: String, request: int) -> void:
	if not available():
		failed.emit.call_deferred(Lang.t("Die Bestenliste gibt es nur im Browser und unter Steam."), kind, request)
		return
	if _busy:
		_waiting.append([method, body, query, kind, request])
		return
	var url: Variant = JavaScriptBridge.eval("new URL('bestenliste.php', location.href).href", true)
	_busy = true
	_sent_kind = kind
	_sent_request = request
	var error := _request.request(str(url) + "?" + query, ["Content-Type: application/json"], method, body)
	if error != OK:
		_busy = false
		failed.emit.call_deferred(Lang.t("Bestenliste nicht erreichbar."), kind, request)


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	var kind := _sent_kind
	var request := _sent_request
	var data: Variant = null
	var json := JSON.new()
	if result == HTTPRequest.RESULT_SUCCESS and json.parse(body.get_string_from_utf8()) == OK:
		data = json.data
	if code == 200 and data is Dictionary and data.get("liste") is Array:
		for entry: Variant in data["liste"]:
			if entry is Dictionary:
				Art.need_cjk(str(entry.get("name", "")), self)
		listed.emit(data["liste"], int(data.get("platz", 0)), int(data.get("anzahl", 0)), kind, int(data.get("platz_karte", 0)),
			request)
	elif data is Dictionary and data.get("fehler") is String:
		failed.emit(Lang.t("Bestenliste: %s") % server_message(data["fehler"]), kind, request)
	else:
		failed.emit(Lang.t("Bestenliste nicht erreichbar."), kind, request)
	if not _waiting.is_empty():
		var next: Array = _waiting.pop_front()
		_send(next[0], next[1], next[2], next[3], next[4])


## Fehlertext des Servers in der eingestellten Sprache; unbekannte (etwa von einer neueren bestenliste.php) bleiben, wie sie sind.
static func server_message(text: String) -> String:
	return Lang.t(text) if text in SERVER_MESSAGES else text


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


## Unter Steam über die gemeinsame Schlange (SteamBoards); die Antwort kommt als listed oder failed hierher, solange es
## diesen Knoten noch gibt.
func _steam(job: Dictionary) -> void:
	SteamBoards.get_shared().add(job, self)
