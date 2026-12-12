class_name Profile
extends Node
## Der eigene Stand für die Weiterbildung: Charakter-Code, Token-Cache und Stufen der Fähigkeiten
## (Skills), seit 0.17 auch die beschafften Waffen („waffe_<Waffe>“ bei den Fähigkeiten), seit 0.18.4 gekaufte
## Vibes („vibe_<Stück>“). Er liegt auf dem
## Server (deploy/charakter.php neben dem Spiel, hinter der Passwortseite) und zur Sicherheit in den
## Einstellungen. Den Code vergibt der Server zufällig beim ersten Bedarf; mit ihm lädt man seinen Stand auf
## einem anderen Gerät. Token-Cache einer Runde, den der Server noch nicht bestätigt hat, warten in `pending`
## und gehen beim nächsten Mal mit (er zählt jede Runde nur einmal). Käufe rechnet der Server. Ohne Browser
## (Tests, Desktop) bleibt alles hier.

signal changed
signal failed(text: String)

const SETTING := "charakter"
## Was charakter.php als Fehler schicken kann, damit es übersetzt wird
const SERVER_MESSAGES := ["Nicht genug Token-Cache", "Schon ganz ausgebaut", "Unbekannter Code", "Angaben unvollständig",
	"Gerade belegt", "Nicht gespeichert", "Kein Platz für Charaktere", "Keine Codes mehr frei", "Unbekannte Aktion",
	"Nur GET und POST", "Kein JSON"]
const LENGTH := 8
## Testkonto der geschlossenen Testphase (Wunsch von chrizz, 21.10.2026): Mit „Alles entsperren“ (Unlocks.all_open)
## bekommt es die eigenen Stufen und so viel Token-Cache zum Ausprobieren der Weiterbildung. Solange entsperrt ist,
## kauft und spielt man damit, Runden schreiben ihren Token-Cache dort gut; das echte Konto (Server, die Erfolge auf
## Token-Cache und Weiterbildung) bleibt unberührt. Liegt nur auf diesem Gerät (Einstellung „testkonto“) und beginnt
## bei jedem Entsperren neu.
const TEST_CACHE := 10000
const TEST_SETTING := "testkonto"
## Ohne 0, O, 1, I und L, wie in charakter.php
const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"

static var main: Profile
static var code := ""
## Token-Cache laut Server (ohne den, der noch unterwegs ist) und alles, was je verdient wurde
static var cache := 0
static var total := 0
static var skills := {}
## Runden, deren Token-Cache der Server noch nicht bestätigt hat: [{id, cache}]
static var pending: Array = []
## Testkonto (TEST_CACHE): Token-Cache und Stufen
static var test_cache := 0
static var test_skills := {}
## Der Stand vom Server ist in dieser Sitzung einmal angekommen (für Unlocks: erst dann zählen die alten Regeln
## als übernommen)
static var loaded := false

var _request: HTTPRequest
## Was noch zum Server muss, der Reihe nach: {aktion, …}; der Code kommt erst beim Senden dazu
var _queue: Array = []
var _current := {}


func _ready() -> void:
	main = self
	_request = HTTPRequest.new()
	_request.timeout = 20.0
	add_child(_request)
	_request.request_completed.connect(_on_completed)
	load_cached()
	if online() and code != "":
		refresh()
		_flush()


## Fähigkeiten für die nächste Runde: die gekauften, außer der Schalter in der Weiterbildung steht auf aus
## (Einstellung „weiterbildung“), dann ohne jede (für den Erfolg Autodidakt und als Herausforderung). Sonderfähigkeiten
## nie: Sie wirken nicht in der Runde (den Turbo fragt main.gd über Unlocks.turbo_open).
static func active_skills() -> Dictionary:
	return Skills.clean(own_skills(), false) if training_on() else {}


## Turbo gekauft, bis 0.32 im Upskilling (im echten Konto; das Testkonto zählt nicht, mit „Alles entsperren“ ist er
## ohnehin frei)? Wer ihn hat, behält ihn ohne Erstattung; seit 0.33 ist er nach dem ersten Feierabend frei
## (Unlocks.turbo_open).
static func turbo_owned() -> bool:
	return real_level(Skills.TURBO) >= 1


## Die Stufen, die gerade gelten: entsperrt die des Testkontos, sonst die echten.
static func own_skills() -> Dictionary:
	return test_skills if Unlocks.all_open() else skills


## Testkonto anlegen (beim Entsperren): die eigenen Stufen und TEST_CACHE Token-Cache.
static func start_test() -> void:
	test_cache = TEST_CACHE
	test_skills = skills.duplicate()
	_save_test()
	if main != null:
		main.changed.emit()


## Testkonto weg (beim Sperren); das echte Konto gilt wieder.
static func end_test() -> void:
	test_cache = 0
	test_skills = {}
	Settings.write(TEST_SETTING, null)
	if main != null:
		main.changed.emit()


static func _save_test() -> void:
	Settings.write(TEST_SETTING, {"cache": test_cache, "faehigkeiten": test_skills})


static func training_on() -> bool:
	return bool(Settings.read("weiterbildung", true))


## Ist bekannt, was der Server über den eigenen Stand weiß? Ohne Browser oder Code gibt es nichts nachzuladen.
static func state_known() -> bool:
	return not online() or code == "" or loaded


static func online() -> bool:
	return OS.has_feature("web")


static func load_cached() -> void:
	var data: Variant = Settings.read(SETTING, {})
	if not data is Dictionary:
		data = {}
	code = clean_code(str(data.get("code", "")))
	# Bis 0.8 hieß der Token-Cache „taler“
	cache = maxi(0, int(data.get("cache", data.get("taler", 0))))
	total = maxi(0, int(data.get("gesamt", 0)))
	skills = Skills.clean(data.get("faehigkeiten", {}))
	pending = []
	for entry in data.get("offen", []):
		if entry is Dictionary and str(entry.get("id", "")) != "":
			pending.append({"id": str(entry["id"]), "cache": int(entry.get("cache", entry.get("taler", 0)))})
	var test: Variant = Settings.read(TEST_SETTING, {})
	if not test is Dictionary:
		test = {}
	test_cache = maxi(0, int(test.get("cache", 0)))
	test_skills = Skills.clean(test.get("faehigkeiten", {}))


static func save_cached() -> void:
	Settings.write(SETTING, {"code": code, "cache": cache, "gesamt": total, "faehigkeiten": skills, "offen": pending})


## Code aus dem, was jemand eintippt: Bindestriche, Leerzeichen und Kleinbuchstaben sind erlaubt;
## sonst leer.
static func clean_code(text: String) -> String:
	var result := ""
	for character in text.to_upper():
		if ALPHABET.contains(character):
			result += character
		elif character != "-" and character != " ":
			return ""
	return result if result.length() == LENGTH else ""


## Zum Lesen: ABCD-2345.
static func pretty(value: String = code) -> String:
	return value.left(4) + "-" + value.substr(4) if value.length() == LENGTH else value


## Token-Cache zum Ausgeben: was der Server hat plus was noch unterwegs ist.
static func balance() -> int:
	if Unlocks.all_open():
		return test_cache
	var sum := cache
	for entry in pending:
		sum += int(entry["cache"])
	return sum


## Alles je verdiente Token-Cache, auch der noch unterwegs ist.
static func earned_total() -> int:
	var sum := total
	for entry in pending:
		sum += int(entry["cache"])
	return sum


static func level(id: String) -> int:
	return int(own_skills().get(id, 0))


## Stufe im echten Konto, auch wenn gerade das Testkonto gilt (für die Erfolge auf die Weiterbildung).
static func real_level(id: String) -> int:
	return int(skills.get(id, 0))


## Token-Cache, den der Server schon bestätigt hat (entsperrt der des Testkontos): für den grünen Knopf und den Tipp.
static func spendable() -> int:
	return test_cache if Unlocks.all_open() else cache


## Waffe beschafft (gekauft) oder von Anfang an offen? Gilt fürs Konto, auch wenn der Schalter in der Weiterbildung
## gerade aus ist (dann spielt die Runde nur mit den offenen).
static func has_weapon(weapon: String) -> bool:
	# Alles offen (Testphase): jede Waffe wie gekauft
	return Unlocks.all_open() or Skills.in_arsenal(weapon, own_skills())


## Was das Billigste kostet, das man gerade kaufen könnte: die nächste Stufe einer Fähigkeit oder eine Waffe, deren
## Bedingung erfüllt ist (Unlocks.weapon_ready); 0, wenn es nichts mehr gibt. Für den grünen Knopf im Menü und den
## Tipp nach einer Pechsträhne. Sonderfähigkeiten nicht: Der Turbo ist seit 0.33 nicht mehr zu kaufen.
static func cheapest() -> int:
	var lowest := 0
	for skill in Skills.LIST + Skills.WEAPONS:
		var id: String = skill["id"]
		var weapon := Skills.weapon_of(id)
		if weapon != "" and not Unlocks.weapon_ready(weapon):
			continue
		var price := Skills.price(id, level(id))
		if price > 0 and (lowest == 0 or price < lowest):
			lowest = price
	return lowest


## Was eine Runde einbringt: der Token-Cache der Runde plus Spesenkonto. Das Spesenkonto ist ein Bonus des Kontos, kein
## Wert in der Runde: Es gilt immer, auch mit dem Schalter „ohne Upskilling“ (der nimmt nur, was in der Runde wirkt,
## active_skills), im Tagesauftrag und auf die Überstunden; darum alle gekauften Stufen (skills).
static func with_expenses(amount: int) -> int:
	return roundi(amount * (1.0 + Skills.bonus(own_skills(), "greed")))


## Token-Cache einer Runde gutschreiben (mit Spesenkonto); liefert den Betrag.
func credit(run_id: String, amount: int) -> int:
	var earned := with_expenses(amount)
	if earned <= 0:
		return 0
	# Entsperrt: ins Testkonto, das echte bleibt, wie es war
	if Unlocks.all_open():
		test_cache += earned
		_save_test()
		changed.emit()
		return earned
	if not online():
		cache += earned
		total += earned
		save_cached()
		changed.emit()
		return earned
	for entry in pending:
		if entry["id"] == run_id:
			return earned
	pending.append({"id": run_id, "cache": earned})
	save_cached()
	changed.emit()
	_flush()
	return earned


## Nächste Stufe einer Fähigkeit kaufen, eine Waffe der Beschaffung („waffe_<Waffe>“) oder ein Stück der Vibes
## („vibe_<Stück>“); false, wenn sie ausgebaut oder schon gekauft ist, bei einer Waffe die Bedingung fehlt, ein Stück
## schon offen ist oder der Token-Cache nicht reicht. Sonderfähigkeiten (der Turbo) sind seit 0.33 nicht mehr zu kaufen
## (Skills.price ist 0).
func buy(id: String) -> bool:
	var cost := Skills.price(id, level(id))
	if cost <= 0 or balance() < cost:
		return false
	var weapon := Skills.weapon_of(id)
	if weapon != "" and not Unlocks.weapon_ready(weapon):
		return false
	var vibe := Skills.vibe_of(id)
	if vibe != "" and Unlocks.vibe_open(vibe):
		return false
	# Entsperrt: im Testkonto, ohne Server
	if Unlocks.all_open():
		test_cache -= cost
		test_skills[id] = level(id) + 1
		_save_test()
		changed.emit()
		return true
	if not online():
		cache -= cost
		skills[id] = level(id) + 1
		save_cached()
		changed.emit()
		return true
	_flush()
	_queue.append({"aktion": "kaufen", "faehigkeit": id})
	_next()
	return true


## Wartet ein Kauf (buy) noch beim Server, aufgereiht oder unterwegs? Dann steht das Konto noch auf dem alten Stand.
func buying() -> bool:
	return _queued("kaufen")


## Erfolge, Statistiken und Listen zum Server (er vereinigt sie mit seinem Stand). Ohne Code warten
## sie, bis es einen gibt. Geprüft wird nur die Warteschlange, nicht die laufende Anfrage: Deren Körper steht schon fest,
## ein Fund während ihrer Laufzeit würde sonst erst beim nächsten Abgleich gemeldet (Befund von Codex).
func sync_achievements() -> void:
	if online() and code != "" and not _queue.any(func(item: Dictionary) -> bool: return item.get("aktion") == "erfolge"):
		_queue.append({"aktion": "erfolge"})
		_next()


## Stand neu vom Server holen.
func refresh() -> void:
	if online() and code != "":
		_queue.append({"aktion": "laden", "code": code})
		_next()


## Einen anderen Code laden; gelingt es, gilt ab jetzt dieser Stand (auch für noch offene Runden).
func use_code(text: String) -> bool:
	var wanted := clean_code(text)
	if wanted == "":
		failed.emit(Lang.t("So sieht kein Charakter-Code aus."))
		return false
	if not online():
		failed.emit(Lang.t("Charakter-Codes gibt es nur im Browser."))
		return false
	_queue.append({"aktion": "laden", "code": wanted, "wechsel": true})
	_next()
	return true


## Andere Firma (Companies.reload): Wartendes der bisherigen verwerfen (ihre offenen Runden bleiben in ihrem Stand gemerkt
## und gehen mit, wenn sie wieder aktiv ist), den Stand der neuen laden und im Browser mit Code vom Server holen.
func switch_company() -> void:
	_request.cancel_request()
	_queue.clear()
	_current = {}
	loaded = false
	load_cached()
	changed.emit()
	if online() and code != "":
		refresh()
		_flush()


## Offene Runden zum Server; ohne Code holt er erst einen.
func _flush() -> void:
	if not online() or pending.is_empty():
		return
	if code == "" and not _queued("neu"):
		_queue.append({"aktion": "neu"})
	for entry in pending:
		if not _queued("runde", entry["id"]):
			_queue.append({"aktion": "runde", "id": entry["id"], "cache": entry["cache"]})
	_next()


func _queued(action: String, id: String = "") -> bool:
	for item in _queue + ([_current] if not _current.is_empty() else []):
		if item.get("aktion") == action and (id == "" or item.get("id") == id):
			return true
	return false


func _next() -> void:
	if not _current.is_empty() or _queue.is_empty():
		return
	_current = _queue.pop_front()
	var action: String = _current["aktion"]
	if action != "neu" and action != "laden" and code == "":
		# Ohne Code geht nur „neu“; erst den holen, dann weiter
		_queue.push_front(_current)
		_current = {"aktion": "neu"}
		action = "neu"
	var url := str(JavaScriptBridge.eval("new URL('charakter.php', location.href).href", true))
	var error: Error
	if action == "laden":
		error = _request.request(url + "?code=" + str(_current["code"]))
	else:
		var body := {"aktion": action}
		match action:
			"runde":
				body.merge({"code": code, "id": _current["id"], "cache": int(_current["cache"])})
			"kaufen":
				body.merge({"code": code, "faehigkeit": _current["faehigkeit"]})
			"erfolge":
				body.merge({"code": code})
				body.merge(Achievements.to_dict())
		error = _request.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if error != OK:
		_give_up(Lang.t("Server fürs Upskilling nicht erreichbar."))


func _on_completed(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var data: Variant = null
	var json := JSON.new()
	if result == HTTPRequest.RESULT_SUCCESS and json.parse(body.get_string_from_utf8()) == OK:
		data = json.data
	var done := _current
	_current = {}
	if status == 200 and data is Dictionary and data.has("code"):
		code = clean_code(str(data["code"]))
		cache = int(data.get("cache", 0))
		total = int(data.get("gesamt", 0))
		skills = Skills.clean(data.get("faehigkeiten", {}))
		if data.get("erfolge") is Dictionary and not Achievements.merge(data["erfolge"]).is_empty():
			Achievements.save_cached()
		# Geladen oder neu vergeben: Jetzt ist bekannt, was der Server weiß. Ein anderer Code bringt einen anderen
		# Stand mit, was nach den alten Regeln damit offen war, kommt noch einmal dazu.
		if done.get("aktion") == "laden" or done.get("aktion") == "neu":
			loaded = true
			if done.get("wechsel", false):
				Settings.write("gesehen_regeln", 0)
			Unlocks.seen_list = null
		if done.get("aktion") == "neu":
			sync_achievements()
		if done.get("aktion") == "runde":
			pending = pending.filter(func(entry: Dictionary) -> bool: return entry["id"] != done["id"])
		save_cached()
		changed.emit()
		_next()
		return
	var reason := str(data.get("fehler", "")) if data is Dictionary else ""
	if result != HTTPRequest.RESULT_SUCCESS or status == 0 or status >= 500:
		_give_up(Lang.t("Server fürs Upskilling nicht erreichbar."))
		return
	if done.get("aktion") == "runde":
		# Abgelehnt (etwa unplausibel): nicht immer wieder schicken
		pending = pending.filter(func(entry: Dictionary) -> bool: return entry["id"] != done["id"])
		save_cached()
	failed.emit(Lang.t(reason) if reason != "" else Lang.t("Server fürs Upskilling nicht erreichbar."))
	if done.get("aktion") == "kaufen":
		refresh()
	_next()


## Netz weg: alles Wartende verwerfen, offene Runden bleiben gemerkt und gehen beim nächsten Mal mit.
func _give_up(text: String) -> void:
	_queue.clear()
	_current = {}
	failed.emit(text)
