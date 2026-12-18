class_name SteamBoards
extends Node
## Steams Bestenlisten für alle Leaderboard-Knoten: eine Warteschlange, die die Runden überlebt (shared, hängt an der
## Wurzel des Baums, nicht am Endfenster). Wer mit „Nochmal“ oder „Zum Titel“ das Endfenster samt Leaderboard freigibt,
## verliert so keinen Eintrag mehr: Hochladen läuft weiter, nur die Antwort fällt weg (Auftraggeber als WeakRef, owner),
## und Abrufe, auf die niemand mehr wartet, entfallen. Ein Auftrag nach dem anderen: GodotSteam hält je Art nur einen
## offenen Aufruf (ein zweiter überschriebe den ersten), und Steam erlaubt beim Hochladen nur einen zugleich.
##
## Steam begrenzt das Hochladen (UploadLeaderboardScore) laut Steamworks-Doku auf UPLOAD_LIMIT je Spieler in
## UPLOAD_WINDOW_MS. Gezählt wird hier, was dieses Spiel seit dem Start hochlud (_uploads). Ist das Fenster voll, wartet
## ein Eintrag (nichts geht verloren), Abrufe laufen derweil weiter; wartet er länger als LATER_MS, hört sein Auftraggeber
## das einmal (Leaderboard.delayed), statt minutenlang nichts. Die Monatslisten (Leaderboard.entry_for → month)
## gehen nicht in die Schlange: hold_month merkt je Liste nur den besten noch nicht hochgeladenen Wert (_months), der
## hochgeht, sobald nichts anderes wartet und im Fenster noch UPLOAD_RESERVE Plätze für die normalen Listen frei bleiben;
## was Steam schon bestätigt hat (_best), lädt keiner noch einmal hoch (Steam behält ohnehin den besten). Lehnt Steam
## einen Monatswert ab (oder antwortet nicht), kommt er erst nach MONTH_PAUSE_MS wieder dran, je Versuch länger: Steams
## Grenze oder ein kurzer Ausfall gehen so vorbei, ohne dass derselbe Wert gleich wieder Plätze im Fenster belegt.
## Die gemerkten Monatswerte stehen zudem in den Einstellungen (SETTING): Wer das Spiel beendet, bevor sie hochgingen,
## bekommt sie beim nächsten Start nachgereicht, solange noch derselbe Monat ist (restore). Auch ein nach MONTH_TRIES
## Versuchen aufgegebener Wert bleibt dort (_given_up), diese Sitzung versucht ihn aber nicht mehr. Gemerkt wird je
## Steam-Konto (setting_key): Startet danach ein anderes Konto am selben Benutzer, lädt es die Werte nicht unter seinem
## Namen hoch (Review PR #71). Liefert getSteamID beim Start noch 0 (SteamBridge.account_unknown), wartet das Merken: Die
## Schlange liest und schreibt keine Monatswerte und lädt keine hoch, bis SteamBridge das Konto kennt (resolved); was die
## Sitzung bis dahin verdient, bleibt im Speicher und kommt dann zu den Werten unter dem richtigen Schlüssel (Codex PR #71,
## 8. Durchgang).

const UPLOAD_LIMIT := 10
const UPLOAD_WINDOW_MS := 600000
## So viele Uploads im Fenster bleiben den normalen Listen vorbehalten (Monatswerte nur darunter)
const UPLOAD_RESERVE := 4
## So oft versucht es ein Monatswert, wenn Steam das Hochladen ablehnt
const MONTH_TRIES := 3
## Pause nach einem abgelehnten Monatswert (Millisekunden), mal der Zahl der Versuche
const MONTH_PAUSE_MS := 60000
## So oft schaut die Schlange nach, ob ein wartender Eintrag jetzt darf (Millisekunden)
const RETRY_MS := 1000
## So lange darf ein Eintrag warten, bis sein Auftraggeber hört, dass er später hochgeht (Millisekunden)
const LATER_MS := 15000
## Schlüssel in Settings (user://einstellungen.cfg): Liste → {score, details} der noch nicht bestätigten Monatswerte; mit
## Steam-ID dahinter je Konto (setting_key). Ohne ID stehen sie nur ohne getSteamID (ältere GodotSteam, Tests) und in
## Spielständen von vor der Trennung; die gehören dem gemerkten Konto (SteamBridge.ACCOUNT_SETTING) und ziehen beim
## nächsten Start mit ihm unter seinen Schlüssel um, solange keins gemerkt ist, bleiben sie liegen.
const SETTING := "steam_monate"

## Die Schlange aller Leaderboard-Knoten (get_shared)
static var shared: SteamBoards

## Liste (ohne Präfix) → Handle bei Steam, der laufende Auftrag und die wartenden
var _handles := {}
var _job := {}
var _jobs: Array = []
## Zeitpunkte (Time.get_ticks_msec) der Uploads im Fenster
var _uploads: Array = []
## Monatslisten: Liste → {score, details, tries, after (Time.get_ticks_msec, vorher nicht)} noch hochzuladen;
## Liste → bester Wert, den Steam bestätigt hat
var _months := {}
var _best := {}
## Monatslisten, deren Wert diese Sitzung nach MONTH_TRIES aufgegeben hat: Liste → {score, details}; bleiben in den
## Einstellungen für den nächsten Start, hoch gehen sie erst mit einem besseren Wert (hold_month)
var _given_up := {}
var _retry_at := 0
## Nur die gemeinsame Schlange unter Steam (get_shared) schreibt die Monatswerte in die Einstellungen; ohne Steam entsteht
## nichts (Schlangen in Tests nur, wenn sie es setzen)
var keep := false
## Konto noch unbekannt (getSteamID 0): Monatswerte weder lesen noch schreiben noch hochladen (resolved)
var _waiting_id := false


## Die gemeinsame Schlange; beim ersten Mal angelegt, an Steams Signale gehängt und an die Wurzel des Baums gesetzt (dort
## überlebt sie Main._clear).
static func get_shared() -> SteamBoards:
	if shared == null or not is_instance_valid(shared):
		shared = SteamBoards.new()
		shared.keep = true
		shared.hook(SteamBridge.steam)
		shared.restore()
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null and tree.root != null:
			tree.root.add_child.call_deferred(shared)
	return shared


## Hängt die Schlange an Steams Signale (nur mit echtem GodotSteam; Attrappen in Tests rufen die Antworten selbst auf).
func hook(steam: Object) -> void:
	if steam == null or not steam.has_signal("leaderboard_find_result"):
		return
	# Sonst liefert GodotSteam die Details (Figur, Stufe, Feierabend) beim Herunterladen nicht mit
	if steam.has_method("set_leaderboard_details_max"):
		steam.call("set_leaderboard_details_max", 3)
	steam.connect("leaderboard_find_result", _on_found)
	steam.connect("leaderboard_score_uploaded", _on_uploaded)
	steam.connect("leaderboard_scores_downloaded", _on_downloaded)


## Ein Auftrag (siehe Leaderboard.submit, fetch): do „eintragen“ oder „liste“, map, kind, …; owner ist der Leaderboard-Knoten,
## der die Antwort bekommt. Im Presse-Modus kein Eintragen, nur Abrufe.
func add(job: Dictionary, owner: Leaderboard) -> void:
	if job["do"] == "eintragen" and Presse.aktiv():
		return
	job["owner"] = weakref(owner)
	job["added"] = Time.get_ticks_msec()
	_jobs.append(job)
	_next()


## Merkt einen Wert für eine Monatsliste (ohne Präfix): nur, wenn er besser ist als der schon gemerkte und als der, den
## Steam schon hat.
func hold_month(board: String, score: int, details: PackedInt32Array) -> void:
	# Presse-Modus: nichts hochladen (Leaderboard.submit lässt es schon)
	if Presse.aktiv():
		return
	if _best.has(board) and score <= int(_best[board]):
		return
	# Derselbe oder ein besserer Wert der Liste geht gerade hoch: nicht noch einmal merken (sonst ginge er nach der
	# Bestätigung ein zweites Mal hoch, und nach dem Aufgeben sofort wieder; Review PR #71)
	if bool(_job.get("upload_only", false)) and str(_job["map"]) == board and score <= int(_job["score"]):
		return
	if _given_up.has(board):
		if score <= int(_given_up[board]["score"]):
			return
		_given_up.erase(board)
	var held: Dictionary = _months.get(board, {})
	if held.is_empty() or score > int(held["score"]):
		# Ein besserer Wert beginnt mit frischen Versuchen; eine laufende Pause der Liste bleibt
		_months[board] = {"score": score, "details": details, "tries": 0, "after": int(held.get("after", 0))}
		_save()
	_next()


## Beim Start (get_shared): Monatswerte, die beim letzten Mal nicht mehr hochgingen, wieder merken, aber nur die des
## laufenden Monats (Liste endet auf _JJJJMM, this_month); ältere fallen weg. Hoch gehen sie wie sonst über _process.
## Nur die des angemeldeten Kontos (setting_key); die ohne ID nur, wenn es das gemerkte ist (dann ziehen sie um, adopt).
func restore() -> void:
	# Presse-Modus: nichts hochladen, auch keine gemerkten Monatswerte (vor allem anderen, auch vor dem Konto)
	if Presse.aktiv():
		return
	if SteamBridge.account_unknown():
		_waiting_id = true
		return
	_take(Settings.read(setting_key(), {}))
	_save()
	adopt()


## Alte Werte ohne Steam-ID (SETTING) übernehmen, wenn das angemeldete Konto das gemerkte ist: Sie ziehen unter seinen
## Schlüssel um. Beim ersten Start nach dem Update ist beim restore noch keins gemerkt; dann holt bound es nach, sobald
## SteamBridge das erste Konto gemerkt hat (Review PR #71). Nur mit gespeicherter Bindung (SteamBridge.binding_saved): Steht
## die Steam-ID nur im Speicher, könnte beim nächsten Start ein anderes Konto dieselben Werte übernehmen (Review PR #71). In
## einer unsicheren Sitzung (SteamBridge.unsafe) nie: Die gelesene Bindung kann aus einer .neu stammen, die der nächste Start
## nicht liest (Codex PR #71, 11. Durchgang).
func adopt() -> void:
	if _waiting_id or Presse.aktiv():
		return
	var key := setting_key()
	var legacy: Variant = Settings.read(SETTING, {}) if key != SETTING else {}
	if not (legacy is Dictionary) or legacy.is_empty() or not SteamBridge.binding_saved() \
			or str(Settings.read(SteamBridge.ACCOUNT_SETTING, "")) != SteamBridge.session_id():
		return
	_take(legacy)
	_save()
	Settings.write(SETTING, {})


## SteamBridge hat eben das erste Konto gemerkt: die gemeinsame Schlange, falls es sie schon gibt, übernimmt die alten Werte.
static func bound() -> void:
	if shared != null and is_instance_valid(shared):
		shared.adopt()


## SteamBridge kennt das Konto jetzt (es war beim Start unbekannt): die gemeinsame Schlange holt nach, was restore ausließ.
static func resolved() -> void:
	if shared != null and is_instance_valid(shared):
		shared.account_known()


func account_known() -> void:
	if not _waiting_id or Presse.aktiv():
		return
	_waiting_id = false
	_take(Settings.read(setting_key(), {}))
	_save()
	adopt()
	_next()


## Gemerkte Werte aus den Einstellungen in _months, nur die des laufenden Monats (Liste endet auf _JJJJMM).
func _take(stored: Variant) -> void:
	if not (stored is Dictionary):
		return
	var suffix := "_" + Leaderboard.this_month()
	for board: Variant in stored:
		var held: Variant = stored[board]
		if not (held is Dictionary) or not str(board).ends_with(suffix):
			continue
		var score := int(held.get("score", 0))
		var known: Dictionary = _months.get(str(board), {})
		if known.is_empty() or score > int(known["score"]):
			_months[str(board)] = {"score": score, "details": PackedInt32Array(held.get("details", PackedInt32Array())),
				"tries": 0, "after": 0}


## Schlüssel der Monatswerte des angemeldeten Steam-Kontos (ohne Steam-ID: SETTING).
static func setting_key() -> String:
	# Das Konto der Sitzung: Fällt getSteamID später vorübergehend auf 0, nicht unter den alten Schlüssel ohne ID (Codex
	# PR #71, 9. Durchgang)
	var id := SteamBridge.session_id()
	return SETTING if id == "" else SETTING + "_" + id


## Schreibt die noch nicht bestätigten Monatswerte (gemerkte und der laufende Upload) in die Einstellungen (nur keep).
func _save() -> void:
	if not keep or _waiting_id:
		return
	var out := {}
	for board: String in _given_up:
		out[board] = {"score": int(_given_up[board]["score"]), "details": _given_up[board]["details"]}
	for board: String in _months:
		if not out.has(board) or int(out[board]["score"]) < int(_months[board]["score"]):
			out[board] = {"score": int(_months[board]["score"]), "details": _months[board]["details"]}
	if bool(_job.get("upload_only", false)):
		var board := str(_job["map"])
		if not out.has(board) or int(out[board]["score"]) < int(_job["score"]):
			out[board] = {"score": int(_job["score"]), "details": _job["details"]}
	# Nichts gemerkt und nie etwas gemerkt: keinen leeren Eintrag anlegen
	var key := setting_key()
	if out.is_empty():
		var stored: Variant = Settings.read(key, {})
		if not (stored is Dictionary) or stored.is_empty():
			return
	Settings.write(key, out)


## Uploads in den letzten UPLOAD_WINDOW_MS.
func uploads_in_window() -> int:
	var now := Time.get_ticks_msec()
	while not _uploads.is_empty() and now - int(_uploads[0]) >= UPLOAD_WINDOW_MS:
		_uploads.pop_front()
	return _uploads.size()


func _owner(job: Dictionary) -> Leaderboard:
	var ref: WeakRef = job.get("owner")
	return ref.get_ref() as Leaderboard if ref != null else null


func _next() -> void:
	if not _job.is_empty():
		return
	var used := uploads_in_window()
	var k := 0
	while k < _jobs.size():
		var job: Dictionary = _jobs[k]
		# Abruf, auf den niemand mehr wartet (das Fenster ist zu)
		if job["do"] == "liste" and _owner(job) == null:
			_jobs.remove_at(k)
			continue
		# Eintrag bei vollem Fenster: wartet, Abrufe dahinter laufen weiter
		if job["do"] == "eintragen" and used >= UPLOAD_LIMIT:
			k += 1
			continue
		_jobs.remove_at(k)
		_start(job)
		return
	if not _jobs.is_empty() or used >= UPLOAD_LIMIT - UPLOAD_RESERVE or _waiting_id:
		return
	var now := Time.get_ticks_msec()
	for board: String in _months.keys():
		var held: Dictionary = _months[board]
		# Nach einer Ablehnung erst nach der Pause
		if now < int(held.get("after", 0)):
			continue
		_months.erase(board)
		_start({"do": "eintragen", "map": board, "score": int(held["score"]), "details": held["details"], "long": false,
			"base": 0.0, "kind": "karte", "quiet": true, "upload_only": true, "tries": int(held["tries"]) + 1})
		return


func _start(job: Dictionary) -> void:
	_job = job
	_job["since"] = Time.get_ticks_msec()
	var handle := int(_handles.get(_job["map"], 0))
	if handle == 0:
		# Angelegt wird eine Liste nur beim Eintragen: Wer bloß schaut, legte sonst etwa für jeden Tag eine Liste des
		# Tagesauftrags an
		var board := Leaderboard.STEAM_PREFIX + str(_job["map"]).to_upper()
		if _job["do"] == "eintragen":
			SteamBridge.steam.call("findOrCreateLeaderboard", board, Leaderboard.STEAM_DESCENDING, Leaderboard.STEAM_NUMERIC)
		else:
			SteamBridge.steam.call("findLeaderboard", board)
	else:
		_go(handle)


func _go(handle: int) -> void:
	_job["handle"] = handle
	if _job["do"] == "eintragen":
		_uploads.append(Time.get_ticks_msec())
		SteamBridge.steam.call("uploadLeaderboardScore", int(_job["score"]), true, _job["details"], handle)
	else:
		SteamBridge.steam.call("downloadLeaderboardEntries", 1, Leaderboard.STEAM_TOP, Leaderboard.STEAM_GLOBAL, handle)


func _done() -> void:
	# Ein bestätigter Monatswert fällt so aus den Einstellungen, ein abgelehnter steht wieder in _months, ein aufgegebener
	# in _given_up
	var month := bool(_job.get("upload_only", false))
	_job = {}
	if month:
		_save()
	_next()


## Der laufende Auftrag ist gescheitert: melden (außer still), ein Monatswert kommt zurück zu den gemerkten (höchstens
## MONTH_TRIES Versuche, erst nach der Pause; danach bleibt er nur für den nächsten Start gemerkt), dann der nächste.
func _failed() -> void:
	var owner := _owner(_job)
	if not bool(_job.get("quiet", false)) and owner != null:
		owner.failed.emit(Lang.t("Bestenliste nicht erreichbar."), str(_job.get("kind", "karte")), int(_job.get("request", 0)))
	if bool(_job.get("upload_only", false)):
		var board := str(_job["map"])
		var tries := int(_job.get("tries", 1))
		var after := Time.get_ticks_msec() + MONTH_PAUSE_MS * tries
		var held: Dictionary = _months.get(board, {})
		if not held.is_empty() and int(held["score"]) > int(_job["score"]):
			# Inzwischen ein besserer Wert: der bleibt, wartet aber auch die Pause ab
			held["after"] = maxi(int(held.get("after", 0)), after)
		elif tries < MONTH_TRIES:
			_months[board] = {"score": int(_job["score"]), "details": _job["details"], "tries": tries, "after": after}
		else:
			_given_up[board] = {"score": int(_job["score"]), "details": _job["details"]}
			# Ein gleich hoher oder schlechterer, der inzwischen wartet, ist mit aufgegeben (Review PR #71)
			_months.erase(board)
	_done()


## Zeitablauf des laufenden Auftrags (Steam meldet bei Netzfehlern nichts); jede RETRY_MS: wartende Einträge melden
## (_tell_waiting) und nachschauen, ob etwas Wartendes jetzt darf.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if not _job.is_empty() and now - int(_job["since"]) > Leaderboard.STEAM_TIMEOUT_MS:
		_failed()
	if now < _retry_at:
		return
	_retry_at = now + RETRY_MS
	_tell_waiting(now)
	if _job.is_empty() and (not _jobs.is_empty() or (not _months.is_empty() and not _waiting_id)):
		_next()


## Einträge, die schon LATER_MS warten (volles Fenster oder lange Schlange): dem Auftraggeber einmal melden, dass sie
## später hochgehen (außer still); die Antwort (listed, failed) kommt danach noch.
func _tell_waiting(now: int) -> void:
	for job: Dictionary in _jobs:
		if job["do"] != "eintragen" or bool(job.get("quiet", false)) or bool(job.get("told", false)):
			continue
		if now - int(job.get("added", now)) < LATER_MS:
			continue
		job["told"] = true
		var owner := _owner(job)
		if owner != null:
			owner.delayed.emit(str(job.get("kind", "karte")), int(job.get("request", 0)))


## Die Signale von Steam gehen an alle: nur die Antwort auf den laufenden Auftrag zählt.
func _mine(handle: int) -> bool:
	return not _job.is_empty() and int(_job.get("handle", 0)) == handle


func _on_found(handle: int, found: int) -> void:
	if _job.is_empty() or _job.has("handle"):
		return
	if handle != 0 and str(SteamBridge.steam.call("getLeaderboardName", handle)) != Leaderboard.STEAM_PREFIX + str(_job["map"]).to_upper():
		return
	if found == 0 or handle == 0:
		# Noch nie eingetragen (nur gesucht, nicht angelegt): eine leere Liste, kein Fehler
		if _job["do"] == "liste" and not _job.has("place"):
			var owner := _owner(_job)
			if owner != null:
				owner.listed.emit([], 0, 0, str(_job.get("kind", "karte")), 0, int(_job.get("request", 0)))
			_done()
		else:
			_failed()
		return
	_handles[_job["map"]] = handle
	_go(handle)


func _on_uploaded(success: bool, handle: int, score: Dictionary) -> void:
	if not _mine(handle):
		return
	if not success:
		_failed()
		return
	if bool(_job.get("upload_only", false)):
		var board := str(_job["map"])
		_best[board] = maxi(int(_best.get(board, -1)), int(_job["score"]))
		_done()
		return
	# Weiter mit der Liste fürs Endfenster, aber nur, wenn noch jemand darauf wartet
	if _owner(_job) == null:
		_done()
		return
	_job["place"] = int(score.get("global_rank_new", 0))
	_job["do"] = "liste"
	_go(handle)


func _on_downloaded(_message: String, handle: int, entries: Array) -> void:
	if not _mine(handle) or _job["do"] != "liste":
		return
	var owner := _owner(_job)
	if owner == null:
		_done()
		return
	var steam := SteamBridge.steam
	var out: Array = []
	for entry in entries:
		var score := int(entry.get("score", 0))
		var details: PackedInt32Array = entry.get("details", PackedInt32Array())
		var player_name := str(steam.call("getFriendPersonaName", int(entry.get("steam_id", 0))))
		Art.need_cjk(player_name, owner)
		if _job.get("long", false):
			out.append(Leaderboard.long_entry(score, details, player_name, float(_job.get("base", 0.0))))
		elif _job.get("duty", false):
			out.append(Leaderboard.duty_entry(score, details, player_name))
		else:
			out.append(Leaderboard.steam_entry(score, details, player_name))
	var job := _job
	var total := int(steam.call("getLeaderboardEntryCount", handle))
	_done()
	owner.listed.emit(out, int(job.get("place", 0)), total, str(job.get("kind", "karte")), 0, int(job.get("request", 0)))
