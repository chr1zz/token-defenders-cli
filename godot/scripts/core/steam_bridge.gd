class_name SteamBridge
extends Node
## Steam über GodotSteam, falls es im Spiel steckt (nur in einer Desktop-Fassung mit App-ID; im Browser
## nie): Erfolge freischalten, Statistiken setzen, beim Start den Stand von Steam übernehmen und was nur
## hier freigeschaltet ist nachtragen. Ohne Steam tut nichts davon etwas, im Presse-Modus (Presse) auch nicht.
## Erfolge und Statistiken müssen vorher in Steamworks angelegt sein, mit denselben Kennungen (steam/, von
## tools/steam_export.gd; Anleitung in steam/README.md).
##
## Abgleich: Stand von Steam übernehmen und nachtragen, was nur hier steht. Seit Steamworks 1.61 lädt der Steam-Client
## Stand und Erfolge des Spielers schon vor dem Start; Lesen und Schreiben (getAchievement, setAchievement, storeStats)
## brauchen kein user_stats_received mehr (Valve, ISteamUserStats). GodotSteam 4.x hat requestCurrentStats deshalb nicht
## mehr und meldet user_stats_received nur noch als Antwort auf requestUserStats, nie von selbst: Der Abgleich läuft dort
## gleich nach steamInitEx, ohne auf ein Signal zu warten (bis 14.12. wartete er vergeblich, Steam bekam nichts), aber nur,
## wenn das Lesen klappt (_readable: mindestens ein getAchievement mit ret). Sonst fragt die Brücke über requestUserStats
## wie bei älteren Fassungen nach, bis es klappt; ein leerer Stand ist gelesen, ein gescheitertes Lesen nicht (Codex PR #71).
## Ältere Fassungen (mit requestCurrentStats) gleichen ab, sobald die Antwort da ist, auch mit k_EResultFail (so meldet
## Steam einen Spieler ohne jeden Stand); bleibt sie aus oder kommt ein anderer Fehler (k_EResultNoConnection …), fragen
## sie mit wachsendem Abstand nach (höchstens REQUEST_TRIES Anfragen) und gleichen nach dem letzten Versuch ohne bestätigten
## Stand ab: Erfolge setzen (idempotent), Statistiken nicht (store nur mit confirmed), die einmalige Übernahme in die erste
## Firma (Achievements.merge_steam) bleibt offen. Danach zählt eine späte Antwort noch, und neuere Fassungen sehen im letzten
## Abstand weiter nach, ob sich der Stand lesen lässt (Codex PR #74, PR #71 6. Durchgang). Bis dahin merkt sich das Spiel
## alles (Achievements.global_unlocked, TARGET_SETTING) und trägt es dann nach; so lange zeigt AchievementToast die Erfolge
## selbst.

## k_EResultOK
const RESULT_OK := 1
## k_EResultFail: so meldet Steam einen Spieler ganz ohne Stand, auch das ist ein gelesener Stand
const RESULT_FAIL := 2
## App-ID bei Steam. Jede exportierte Desktop-Fassung, die nicht über Steam gestartet wurde, startet über
## Steam neu (restartAppIfNecessary), auch die aus dem GitHub-Release (chrizz 15.11.2026). Aus dem
## Projekt gestartet (Werkzeuge, Bots, Trailer) nie. Zum Ausprobieren ohne Steam-Start:
## steam_appid.txt neben das Programm legen (480 für Spacewar oder diese ID).
const APP_ID := 5630540
## Nur ältere Fassungen (requestCurrentStats): Anfragen nach dem Stand (die erste beim Start eingeschlossen); nach der
## letzten und ihrem Abstand wird ohne Antwort abgeglichen
const REQUEST_TRIES := 6
## Abstand nach der ersten Anfrage (Sekunden); danach jeweils doppelt so lang (5, 10, 20, 40, 80, 160)
const REQUEST_GAP := 5.0

## Steam-Overlay auf oder zu (main hält dabei eine Runde allein an und zeichnet voll, ohne Leerlauf)
signal overlay_changed(active: bool)

static var steam: Object = null
static var running := false
## Abgeglichen, Schreiben geht
static var synced := false
## Der Stand von Steam ist bestätigt gelesen (nicht nur nach Fehlern oder ohne Antwort abgeglichen)
static var confirmed := false
## Bisherige Anfragen nach dem Stand (nur ältere Fassungen) und Zeit seit der letzten
var requests := 0
var _since_request := 0.0
## Nach der letzten Anfrage ohne Bestätigung abgeglichen (_sync(false))
var _gave_up := false
## getSteamID lieferte 0 (_resolve): sobald die ID gilt, ohne Wartezeit weiter
var _id_wait := false
## Schlüssel in Settings (Datei des Geräts, nicht der Firma): das Steam-Konto (Steam-ID als Text), mit dem dieser Spielstand
## zuerst gestartet wurde (begin). user:// hängt nicht an der Steam-ID: Meldet sich am selben Benutzer des Betriebssystems ein
## anderes Konto an, bekäme es sonst alle Erfolge und Statistiken des Spielstands, unwiderruflich (Prüfung 14.12.2026).
const ACCOUNT_SETTING := "steam_konto"
## Ein anderes Konto als das gemerkte ist angemeldet: Steam bekommt nur, was in dieser Sitzung neu dazukommt
static var foreign := false
## Warum foreign gilt (_account_check): FOREIGN wirklich fremd, LOCKED Sitzung unsicher (unsafe: Gerätedatei gesperrt,
## nicht lesbar oder eine .neu nicht an ihrem Platz), UNSAVED Bindung nicht gespeichert; leer, wenn nicht
static var foreign_reason := ""
const FOREIGN := "fremd"
const LOCKED := "gesperrt"
const UNSAVED := "nicht_gespeichert"
## getSteamID liefert (noch) 0: Konto unbekannt. Kein Abgleich, keine Bindung, nichts je Konto gemerkt, bis die ID gilt
## (_resolve); dann wird wie beim Sitzungsbeginn geprüft (Codex PR #71, 7. Durchgang). Fehlt getSteamID ganz (GodotSteam vor
## 4.x), gilt dagegen das alte Verhalten ohne Kontoprüfung.
const UNKNOWN := "unbekannt"
## Statistiken von Steam (_seen, nur mit gelesenem Stand), angehoben auf noch nicht gesehene Ziele (_targets_before) plus
## Zuwachs von vorher (_gain_before); store schickt sie einem fremden Konto plus Zuwachs (_gain)
static var _steam_base := {}
static var _seen := {}
## Zuwachs der Statistiken in dieser Sitzung, gezählt, wo er erspielt wird (Achievements._add, count), ab begin. Nicht die
## Differenz zum Sitzungsbeginn: Ein Firmenwechsel kann global_stats über merge_global anheben, ohne dass etwas erspielt
## wurde (Review PR #71).
static var _gain := {}
## Bis zum Abgleich (synced): ob begin lief und was seitdem neu verdient wurde (unlock). Kommt der Stand von Steam spät und
## ist das Konto fremd, bekommt es beides nachgetragen, sonst gingen ihm die Fortschritte bis dahin verloren (Review PR #71).
static var _begun := false
static var _early: Array = []
## Ergebnis von _account_check beim Sitzungsbeginn (begin): Gebunden wird schon dort, nicht erst, wenn Steams Stand kommt.
## Sonst bliebe eine Sitzung ohne Abgleich ungebunden, und das nächste Konto mit Abgleich gälte als erstes (Review PR #71).
static var _begin_reason := ""
## Ausstehendes je Konto (Steam-ID) in Settings: was ein Konto bekommen soll, aber noch nicht bei Steam gesehen wurde. Die
## Firma hat es schon, verdient es also nicht neu (Review PR #71). Ein Modell für alle Konten (Codex PR #71, 5. und 6.
## Durchgang; tests/test_achievements.gd test_steam_table prüft es über alle Fälle):
## - Statistiken gehen nur mit gelesenem Stand an Steam (store mit confirmed), bei jedem Konto. Was davor erspielt wird, steht
##   als Zuwachs hier, auch beim gebundenen Konto (dessen Spielstand trägt ihn zwar auch, kann aber hinter Steam liegen, und
##   max(Steam, Spielstand) verlöre ihn dann). Ein fremdes Konto bekommt Stand plus Zuwachs (_sendable), ein gebundenes
##   dasselbe, mindestens aber den Spielstand ohne den Zuwachs, der noch in der Datei steht.
## - Gelesen wird es bei jedem Sitzungsbeginn (begin), auch für ein gebundenes Konto: Seine Bindung kann erst nach einer
##   Sitzung ohne vollen Abgleich gespeichert worden sein (UNSAVED, später ein gelungenes Speichern der Datei).
## - Gelöscht wird nur, was ein Abgleich mit gelesenem Stand bei Steam sieht: storeStats nimmt nur die Anfrage an, und ob
##   Steam speichert, meldet es erst später (user_stats_stored).
## - Absolut (Erfolge, Ziele) ist nur, was gegen einen gelesenen Stand gerechnet wurde; das wird bei jedem Abgleich
##   nachgetragen und ist idempotent (alte Sicherung, gesperrte Datei, Absturz vor dem Löschen schreiben nichts doppelt gut).
##   Was ohne gelesenen Stand erspielt wurde, steht als Zuwachs und wird erst beim nächsten gelesenen Stand darauf addiert
##   (_read_base); ältere GodotSteam liefern vorher bei getStatInt 0, ein Ziel daraus wäre zu klein.
## - Erst speichern, dann senden (_save_targets vor jedem setStatInt): Steam bekommt nie einen Zuwachs, der noch als Zuwachs
##   in dem Stand steht, den der nächste Start liest. Den kennt SafeConfig (on_disk: die Datei selbst, die auch Steam
##   Auto-Cloud mitnimmt), nicht Rückgabewerte oder Zähler (_check_disk). Lieber später senden als doppelt zählen. Scheitert
##   das Speichern, bekommt Steam den Rest, der Zuwachs kommt mit der Datei beim nächsten Start, und jeder spätere Abgleich
##   (auch store beim gebundenen Konto) versucht die Umwandlung erneut.
## - Harte Regel (unsafe, Codex PR #71, 11. Durchgang): Weiß SafeConfig nicht sicher, was der nächste Start liest (Gerätedatei
##   beim Start oder später gesperrt oder nicht lesbar, eine fertige .neu ließ sich nicht an ihren Platz bringen, eine
##   beschädigte Datei nicht ersetzen), ist die Sitzung für Steam unsicher, bis zu ihrem Ende: keine Statistiken (weder
##   Zuwachs noch Spielstand), keine Erfolge aus dem Spielstand, keine Bindung, keine Übernahme in die erste Firma, keine
##   alten Monatswerte (binding_saved). Nur Erfolge, die in der Sitzung selbst verdient wurden (unlock), gehen an das
##   angemeldete Konto: setAchievement ist idempotent, ein zweites Setzen zählt nichts. Ausstehendes wird weiter gemerkt
##   (es ging ja nicht an Steam), alles andere wartet auf einen späteren sicheren Start. Lieber gar nichts als doppelt.
## Bekannte Grenzen (bewusst, nicht lösbar ohne eigenen Zähler je Gerät bei Steam):
## - Verloren ist, was weder in der Datei noch bei Steam ankam (Speichern und Hochladen gescheitert, oder Speichern
##   gescheitert und nie ein gelesener Stand).
## - Eine unsichere Sitzung (unsafe) bringt Steam nur ihre eigenen Erfolge. Kann sie nichts speichern (gesperrte Datei),
##   ist ihr Fortschritt auch im Spielstand verloren; ein fremdes Konto verliert Zuwachs, der nur in einer .neu stand, die
##   ein anderes Gerät nie bekommt.
## - Holt SafeConfig eine kaputte Datei aus einer Sicherung, die einen schon angewandten Zuwachs trägt (nicht gesperrt, also
##   gespeichert), zählt er noch einmal.
## - Spielt dasselbe Konto auf zwei Geräten mit getrennten Spielständen, führt das gebundene Konto Spielstand und Steam mit
##   max zusammen; was nur ein Spielstand ohne Zuwachs-Eintrag kennt, kann darin aufgehen (Steam Cloud hält sie gleich).
## - Ohne getSteamID (GodotSteam vor 4.x) gibt es kein Ausstehendes; dort gilt nur max(Steam, Spielstand).
## - Liefert getSteamID die ganze Sitzung 0 (UNKNOWN), gleicht sie nicht ab; ihr Zuwachs steht beim gemerkten Konto (dem der
##   Spielstand gehört), ein fremdes, das in Wahrheit spielte, verliert ihn. Ist noch keins gemerkt, bleibt nur der
##   Spielstand, und der kann im max mit Steam aufgehen. Monatswerte dieser Sitzung (SteamBoards) gehen dann weder hoch noch
##   in die Datei. Wird die ID spät gültig, bekommt das angemeldete Konto Zuwachs und Erfolge der ganzen Sitzung, das
##   gemerkte behält, was bis dahin bei ihm gemerkt wurde (es gehört zum Spielstand).
## EARLY_SETTING: Erfolge (Liste der Kennungen), gesetzt, aber noch nicht bei Steam gesehen.
const EARLY_SETTING := "steam_offen"
## TARGET_SETTING: Statistiken, {TARGETS: {Statistik: Ziel}, GAINS: {Statistik: Zuwachs}}, leere Teile fehlen. Ziel: der
## Stand, den Steam mindestens haben soll (ein Abgleich nimmt das Größere); Zuwachs: noch nie gegen einen gelesenen Stand
## gerechnet. Spielt das Konto anderswo weiter, bevor Steam ein Ziel gespeichert hat, kann ein Zuwachs fehlen.
const TARGET_SETTING := "steam_ziele"
const TARGETS := "ziele"
const GAINS := "zuwachs"
## Beim Sitzungsbeginn gelesen (TARGET_SETTING): Ziele und Zuwachs aus früheren Sitzungen
static var _targets_before := {}
static var _gain_before := {}
## Eine Quelle der Wahrheit für „gespeichert“: was der nächste Start liest (SafeConfig.on_disk, nur in einer sicheren
## Sitzung). Der Zuwachs darin geht noch nicht an Steam (_sendable): lieber später als doppelt. _mem ist der Wert, der dort
## stehen soll, _stored, ob er dort steht.
static var _gain_on_disk := {}
static var _mem: Dictionary = {}
static var _stored := true
## Konto unbekannt (UNKNOWN): Ausstehendes wird beim gemerkten Konto geführt (_pending_id), bis die ID gilt
static var _stand_in := ""
## Beim Sitzungsbeginn oder der Auflösung bestätigtes Konto und die Steam-Instanz dazu (session_id)
static var _confirmed_id := ""
static var _confirmed_for := 0
## In dieser Sitzung vor dem Abgleich verdiente Erfolge, getrennt von den gelesenen (_early hat beide): Wird das Konto erst
## später bekannt und ist ein anderes, gehören ihm nur diese (_resolve; Codex PR #71, 8. Durchgang)
static var _early_session: Array = []
## _steam_base und _seen gelten (gelesener Stand in dieser Sitzung); vorher wird nur Zuwachs gemerkt
static var _based := false
## Das Merken des ersten Kontos ließ sich in dieser Sitzung nicht speichern (UNSAVED): Die Steam-ID steht nur im Speicher,
## SteamBoards.adopt übernimmt dann keine alten Monatswerte (binding_saved; Review PR #71)
static var _binding_unsaved := false
## Steam schon gestartet (start)
static var _started := false
## Ohne Steam gestartet, Steam startet das Spiel neu (restartAppIfNecessary): Diese Sitzung endet gleich und fasst keinen
## Spielstand mehr an (main._ready bricht ab)
static var restarting := false


func _ready() -> void:
	if not start():
		return
	if steam.has_signal("overlay_toggled"):
		steam.connect("overlay_toggled", func(active: bool, _user: bool, _app: int) -> void: overlay_changed.emit(active))
	# Presse-Modus (Steam-Branch press): keine Kontobindung, kein Abgleich mit dem Konto, keine Erfolge, keine Statistiken
	if Presse.aktiv():
		return
	begin()
	for name in ["user_stats_received", "current_stats_received"]:
		if steam.has_signal(name):
			steam.connect(name, _on_stats_received)
	if not _older() and _readable() and _resolve():
		_sync(true)
	else:
		# Ältere Fassung, das Lesen scheitert (getAchievement ohne ret) oder das Konto ist noch unbekannt: nachfragen
		_request()


## Sitzung beginnt (nach steamInitEx; Settings.migrate, Companies.ensure und Achievements.load_cached sind schon gelaufen):
## Konto prüfen und, ist noch keins gemerkt, gleich binden; Zuwachs für ein fremdes Konto ab hier zählen.
static func begin() -> void:
	# Presse-Modus: kein Konto binden, nichts Ausstehendes lesen oder schreiben (_ready ruft begin dort gar nicht)
	if Presse.aktiv():
		return
	_gain = {}
	_begun = true
	_early = []
	_binding_unsaved = false
	_clear_pending()
	_begin_reason = _account_check()
	_confirm_id()
	# Konto unbekannt: Ausstehendes des gemerkten Kontos führen. Der Spielstand gehört ihm, es bekommt alles darin ohnehin
	# (merge_steam); so geht nichts im max mit Steam auf, falls die ID die ganze Sitzung 0 bleibt.
	_stand_in = str(Settings.read(ACCOUNT_SETTING, "")) if _begin_reason == UNKNOWN else ""
	_load_pending()


## Konto jetzt bekannt (UNKNOWN beim Sitzungsbeginn, die ID gilt inzwischen): prüfen wie beim Sitzungsbeginn, ohne den
## Zuwachs und die Erfolge dieser Sitzung zu verlieren. Liefert, ob das Konto feststeht.
static func _resolve() -> bool:
	if _begin_reason != UNKNOWN:
		return true
	if _id_pending():
		return false
	var before := _pending_id()
	_begin_reason = _account_check()
	_confirm_id()
	_stand_in = ""
	# Die Bestenlisten-Schlange wartet mit den Monatswerten auf das Konto
	SteamBoards.resolved()
	if account_id() == before:
		return true
	# Anderes Konto als das gemerkte (oder keins gemerkt): dessen Ausstehendes lesen und gleich unter ihm speichern, was
	# diese Sitzung verdient hat (Erfolge und Zuwachs), auch wenn danach nichts mehr kommt; was beim gemerkten aussteht,
	# gehört nicht dazu (Codex PR #71, 8. Durchgang)
	_early = _early_session.duplicate()
	_load_pending()
	if not _early_session.is_empty():
		Settings.write(_early_key(), _early)
	if not _gain.is_empty():
		_save_targets()
	return true


## Was dieses Konto noch nicht bei Steam hat (EARLY_SETTING, TARGET_SETTING), auch ein gebundenes: Der volle Abgleich
## rechnet es ein, gelöscht wird es erst, wenn ein Abgleich es bei Steam sieht (Codex PR #71, 5. Durchgang).
static func _load_pending() -> void:
	_mem = {}
	_stored = true
	_targets_before = {}
	_gain_before = {}
	_gain_on_disk = {}
	if _pending_id() == "":
		return
	var stored: Variant = Settings.read(_early_key(), [])
	if stored is Array:
		for id: Variant in stored:
			if not str(id) in _early:
				_early.append(str(id))
	var pending: Variant = Settings.read(_targets_key(), {})
	if not (pending is Dictionary):
		return
	_mem = pending
	_targets_before = _numbers(pending.get(TARGETS, {}))
	# Steht in der Datei, geht also erst an Steam, wenn er dort als Ziel steht
	_gain_before = _numbers(pending.get(GAINS, {}))
	_check_disk()


## Kein Ausstehendes gelesen, kein Stand von Steam
static func _clear_pending() -> void:
	_targets_before = {}
	_gain_before = {}
	_gain_on_disk = {}
	_mem = {}
	_stored = true
	_stand_in = ""
	_early_session = []
	_steam_base = {}
	_seen = {}
	_based = false


## {Statistik: Zahl} aus Settings, nur positive Zahlen
static func _numbers(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for stat: Variant in value:
			if (value[stat] is int or value[stat] is float) and int(value[stat]) > 0:
				result[str(stat)] = int(value[stat])
	return result


## a plus b je Statistik
static func _sum(a: Dictionary, b: Dictionary) -> Dictionary:
	var result := a.duplicate()
	for stat: String in b:
		result[stat] = int(result.get(stat, 0)) + int(b[stat])
	return result


## Was Steam für stat bekommen darf (nur mit gelesenem Stand): Stand, Ziele, Zuwachs von vorher und dieser Sitzung, ohne was
## noch als Zuwachs in der Datei steht; nie unter dem gelesenen Stand.
static func _sendable(stat: String) -> int:
	var value := int(_steam_base.get(stat, 0)) + int(_gain.get(stat, 0)) - int(_gain_on_disk.get(stat, 0))
	return maxi(value, int(_seen.get(stat, 0)))


static func _early_key() -> String:
	return EARLY_SETTING + "_" + _pending_id()


static func _targets_key() -> String:
	return TARGET_SETTING + "_" + _pending_id()


## Ausstehende Erfolge (EARLY_SETTING): nur noch left (ohne: keine; der volle Abgleich bringt alle).
static func _early_done(left: Array = []) -> void:
	if _pending_id() == "":
		return
	var stored: Variant = Settings.read(_early_key(), [])
	if not (stored is Array) or stored != left:
		Settings.write(_early_key(), left)


## Ein fremdes Konto hat nach dem Abgleich einen Erfolg bekommen: gemerkt, bis ein Abgleich ihn bei Steam sieht (_send_early).
static func _note_early(id: String) -> void:
	if _pending_id() == "":
		return
	var stored: Variant = Settings.read(_early_key(), [])
	var ids: Array = stored if stored is Array else []
	if not id in ids:
		ids.append(id)
		Settings.write(_early_key(), ids)


## Abgleich eines fremden Kontos: Erfolge, die Steam schon hat, sind erledigt; die anderen setzen und gemerkt lassen, bis ein
## späterer Abgleich sie bei Steam sieht.
static func _send_early(ids: Array) -> void:
	var left: Array = []
	for id: Variant in ids:
		if str(id) in left or not Achievements.is_shown(str(id)):
			continue
		var state: Variant = steam.call("getAchievement", str(id))
		if state is Dictionary and state.get("achieved", false):
			continue
		steam.call("setAchievement", str(id))
		left.append(str(id))
	if not left.is_empty():
		steam.call("storeStats")
	_early_done(left)


## Nur mit gelesenem Stand (_sync mit read): Stand von Steam lesen (_seen), auf die Ziele vom
## Sitzungsbeginn anheben und den Zuwachs aus Sitzungen ohne gelesenen Stand dazu (_steam_base).
static func _read_base() -> void:
	_seen = {}
	_steam_base = {}
	for stat in Achievements.STATS:
		var value := int(steam.call("getStatInt", stat)) if steam.has_method("getStatInt") else 0
		_seen[stat] = value
		_steam_base[stat] = maxi(value, int(_targets_before.get(stat, 0))) + int(_gain_before.get(stat, 0))
	_based = true


## Ausstehende Statistiken (TARGET_SETTING) in einem Schreibzugriff. Mit gelesenem Stand (_based): nur Ziele, je Statistik
## Stand plus aller Zuwachs, solange das mehr ist, als Steam zeigte (_seen); beim gebundenen Konto mindestens der Spielstand,
## denn den bekommt es (store), und ein Abbruch vor dem Speichern des Spielstands verlöre ihn sonst (Codex PR #71,
## 10. Durchgang). Ohne: die Ziele vom Sitzungsbeginn, dazu aller Zuwachs als Zuwachs. Gespeichert wird auch, wenn Settings
## den Wert schon im Speicher hat (ein früheres Speichern kann gescheitert sein); ob er dort steht, sagt _check_disk, nicht
## was Settings.write meldet.
static func _save_targets() -> void:
	if _pending_id() == "":
		return
	var targets := {}
	var gains := {}
	if _based:
		for stat: String in _steam_base:
			var want := int(_steam_base[stat]) + int(_gain.get(stat, 0))
			if not foreign:
				want = maxi(want, int(Achievements.global_stats.get(stat, 0)))
			if want > int(_seen.get(stat, 0)):
				targets[stat] = want
	else:
		targets = _targets_before
		gains = _sum(_gain_before, _gain)
	var pending := {}
	if not targets.is_empty():
		pending[TARGETS] = targets
	if not gains.is_empty():
		pending[GAINS] = gains
	_check_disk()
	if _mem == pending and _stored:
		return
	_mem = pending
	Settings.write(_targets_key(), pending, true)
	_check_disk()


## Was der nächste Start liest (SafeConfig.on_disk): _gain_on_disk und ob _mem dort steht (_stored). In einer unsicheren
## Sitzung weiß es niemand, dort geht aber auch nichts an Steam (unsafe).
static func _check_disk() -> void:
	var disk := SafeConfig.on_disk(Settings.PATH)
	_gain_on_disk = {}
	_stored = disk == null and _mem.is_empty()
	if disk == null:
		return
	var value: Variant = disk.get_value("spiel", _targets_key(), {})
	if value is Dictionary:
		_gain_on_disk = _numbers(value.get(GAINS, {}))
		_stored = _same(value, _mem)


## Unsichere Sitzung (Kopf oben): SafeConfig weiß nicht sicher, was der nächste Start von der Gerätedatei liest. Bleibt so
## bis zum Ende der Sitzung.
static func unsafe() -> bool:
	return not SafeConfig.sure(Settings.PATH)


## Gleicher Wert wie in Settings (Zahlen als int verglichen)
static func _same(a: Dictionary, b: Dictionary) -> bool:
	for part in [TARGETS, GAINS]:
		if _numbers(a.get(part, {})) != _numbers(b.get(part, {})):
			return false
	return true


static func _forget_session() -> void:
	_begun = false
	_early = []
	_early_session = []


## Ältere GodotSteam-Fassung (Steamworks vor 1.61): Der Stand kommt erst auf requestCurrentStats.
static func _older() -> bool:
	return steam.has_method("requestCurrentStats")


## Lässt sich der Stand lesen? Mindestens ein getAchievement mit ret: Ein leerer Stand (nichts erreicht) ist gelesen, ein
## gescheitertes Lesen (alle ohne ret, Stand nicht geladen) nicht. Nicht alle: Fehlt einer in Steamworks, gilt nur er nicht.
static func _readable() -> bool:
	for entry in Achievements.shown():
		var state: Variant = steam.call("getAchievement", entry["id"])
		if state is Dictionary and state.get("ret", false):
			return true
	return false


## Statistik stat ist eben um amount gewachsen (Achievements._add).
static func count(stat: String, amount: int) -> void:
	if running and amount > 0 and not Presse.aktiv():
		_gain[stat] = int(_gain.get(stat, 0)) + amount


func _process(delta: float) -> void:
	if not running:
		return
	steam.call("run_callbacks")
	# Ohne lesbaren Stand: mit wachsendem Abstand nachfragen (höchstens REQUEST_TRIES Anfragen), nach der letzten ohne
	# Bestätigung abgleichen. Neuere Fassungen sehen danach weiter im letzten Abstand nach, ob sich der Stand lesen lässt
	# (ohne neue Anfrage), ältere warten auf eine späte Antwort (Codex PR #71, 6. Durchgang).
	if confirmed or requests <= 0:
		return
	# Konto noch unbekannt (getSteamID 0): warten, ohne Versuche zu verbrauchen, dann gleich weiter
	if not _resolve():
		_id_wait = true
		return
	if _id_wait:
		_id_wait = false
		_since_request = REQUEST_GAP * pow(2.0, requests - 1)
	_since_request += delta
	if _since_request < REQUEST_GAP * pow(2.0, requests - 1):
		return
	if not _older() and _readable():
		_sync(true)
	elif requests < REQUEST_TRIES:
		_request()
	else:
		_since_request = 0.0
		if not _gave_up:
			_gave_up = true
			print("Steam hat nach %d Anfragen keinen Stand geschickt: gleiche mit dem geladenen ab" % requests)
			_sync(false)


## Den eigenen Stand bei Steam anfragen: ältere Fassungen mit requestCurrentStats, neuere mit requestUserStats (wenn das
## Lesen beim Start scheiterte)
func _request() -> void:
	if synced or Presse.aktiv():
		return
	requests += 1
	_since_request = 0.0
	if _older():
		steam.call("requestCurrentStats")
	elif steam.has_method("requestUserStats") and session_id() != "":
		steam.call("requestUserStats", int(session_id()))


## Antwort auf requestCurrentStats (ältere Fassungen) oder requestUserStats: k_EResultOK und k_EResultFail (Spieler ganz
## ohne Stand, etwa ein frischer Käufer) sind ein gelesener Stand, bei neueren Fassungen nur, wenn sich jetzt auch lesen
## lässt (_readable). Andere Fehler (k_EResultNoConnection …) nicht: weiter nachfragen (_process), nach dem letzten Versuch
## ohne bestätigten Stand abgleichen. Auch danach zählt eine Antwort noch.
func _on_stats_received(_game: int, result: int, user: int) -> void:
	# Kommt auch für andere Spieler, wenn deren Stand angefordert wurde; im Presse-Modus kein Abgleich
	if confirmed or Presse.aktiv() or (steam.has_method("getSteamID") and user != 0 and str(user) != session_id()):
		return
	if result != RESULT_OK and result != RESULT_FAIL:
		print("Steam hat den Stand mit %d geschickt: frage weiter nach" % result)
		return
	if not _older() and not _readable():
		print("Steam hat den Stand geschickt, lesen lässt er sich nicht: frage weiter nach")
		return
	_sync(true)


## Stand von Steam übernehmen (Erfolge vereinigen, bei Zahlen die größere), dann alles zurückschreiben,
## was hier mehr ist. Seit den Firmen (0.28) in die globale Ebene von Achievements: Eine neu gegründete Firma erbt die
## Steam-Erfolge nicht (Achievements.merge_steam), Steam bekommt die Vereinigung aller Firmen. Ohne bestätigten Stand
## (read false) bleibt die einmalige Übernahme in die erste Firma offen, und ein späterer bestätigter Abgleich läuft noch.
func _sync(read: bool) -> void:
	# Presse-Modus: kein Abgleich (weder Stand von Steam übernehmen noch etwas hinschicken)
	if confirmed or (synced and not read) or Presse.aktiv():
		return
	# Konto unbekannt (ID 0): erst abgleichen, wenn es feststeht, auch nicht nach dem letzten Versuch, sonst bekäme womöglich
	# ein fremdes alles (Codex PR #71, 7. Durchgang)
	if (_begun and not _resolve()) or (not _begun and _id_pending()):
		return
	if unsafe():
		_sync_unsafe(read)
		return
	# Entschieden beim Sitzungsbeginn; ohne begin (Tests) jetzt; beim zweiten Abgleich (nach einem ohne Bestätigung) wie beim ersten
	var reason := foreign_reason if synced else (_begin_reason if _begun else _account_check())
	# Ohne begin (Tests): nichts Ausstehendes gelesen, Zuwachs ab dem Abgleich
	if not _begun and not synced:
		_gain = {}
		_clear_pending()
	if reason != "":
		# Fremdes Konto nur mit gelesenem Stand: Ohne ihn kann getStatInt 0 liefern, und sein Stand würde überschrieben. Bis
		# dahin bleibt alles gemerkt (unlock, store), eine spätere Antwort gleicht ab, sonst der nächste Start (Review PR #71)
		if not read:
			return
		# Nichts vom Spielstand an dieses Konto und nichts von ihm in den Spielstand (sonst bekäme das gemerkte Konto beim
		# nächsten Mal dessen Erfolge); nur was in dieser Sitzung neu verdient wird (unlock, store mit Zuwachs), auch was
		# vor dem Abgleich kam
		foreign = true
		foreign_reason = reason
		# Stand von Steam, angehoben auf Ziele, die er noch nicht zeigt, plus Zuwachs von vorher; Zuwachs dieser Sitzung ab
		# ihrem Beginn. Erst als Ziele festhalten (_save_targets), dann schreiben: Ein Absturz dazwischen zählt nichts doppelt.
		_read_base()
		_save_targets()
		if unsafe():
			_sync_unsafe(read)
			return
		synced = true
		confirmed = true
		var early := _early
		_forget_session()
		_send_early(early)
		# Zuwachs seit Beginn der Sitzung und offene Ziele nachtragen (sonst bleibt sein Stand unberührt)
		if Achievements.STATS.any(func(stat: String) -> bool: return _sendable(stat) > int(_seen[stat])):
			store(Achievements.global_stats)
		print(foreign_note(reason))
		return
	var known: Array = []
	# Ausgeblendete (Achievements.ONLINE_ONLY) sind in Steamworks gelöscht: nicht fragen, nicht setzen
	for entry in Achievements.shown():
		var state: Variant = steam.call("getAchievement", entry["id"])
		if state is Dictionary and state.get("achieved", false):
			known.append(entry["id"])
	var numbers := {}
	if read:
		# Dasselbe wie ein fremdes Konto (Ausstehendes aus Sitzungen ohne gelesenen Stand, auch mit nicht gespeicherter
		# Bindung, und Zuwachs dieser Sitzung vor dem gelesenen Stand), vorher als Ziel festgehalten; merge_steam nimmt dazu
		# das Größere mit dem Spielstand. Nur max(Steam, Spielstand) verlöre Zuwachs, wenn der Spielstand hinter Steam liegt
		# (Speichern gescheitert, Spielstand von vor der Bindung; Codex PR #71, 5. und 6. Durchgang).
		_read_base()
		_save_targets()
		if unsafe():
			_sync_unsafe(read)
			return
		# Spielstand und Firma bekommen den vollen Stand, auch wenn Steam ihn noch nicht bekommt (Umwandlung nicht gespeichert,
		# _sendable zieht den Zuwachs in der Datei ab): Die Übernahme in die erste Firma gibt es nur einmal (Codex PR #71,
		# 9. Durchgang)
		for stat in Achievements.STATS:
			numbers[stat] = maxi(int(_steam_base.get(stat, 0)) + int(_gain.get(stat, 0)), _sendable(stat))
	else:
		for stat in Achievements.STATS:
			numbers[stat] = int(steam.call("getStatInt", stat))
	Achievements.merge_steam({"frei": known, "zahlen": numbers}, read)
	Achievements.save_cached()
	# Das Speichern des Spielstands ließ eine .neu liegen: von hier an nichts mehr aus dem Spielstand an Steam
	if unsafe():
		_sync_unsafe(read)
		return
	# Beim Start (main.gd) gibt es das Profil erst gleich danach: dann dem Server erst nach diesem Bild Bescheid geben
	if Profile.main != null:
		Profile.main.sync_achievements()
	else:
		(func() -> void:
			if Profile.main != null:
				Profile.main.sync_achievements()).call_deferred()
	synced = true
	confirmed = read
	foreign_reason = ""
	var early := _early
	# Ohne gelesenen Stand bleibt die Sitzung offen: Ein späterer bestätigter Abgleich prüft dieselben ausstehenden Erfolge
	if read:
		_forget_session()
	# Was Steam schon hat, nicht noch einmal setzen (auch nicht beim zweiten Abgleich nach einem ohne Bestätigung)
	var sent: Array = []
	for id in Achievements.global_unlocked.keys() + early:
		if Achievements.is_shown(str(id)) and not str(id) in known and not str(id) in sent:
			steam.call("setAchievement", str(id))
			sent.append(str(id))
	# Ausstehende Erfolge: erledigt, was der gelesene Stand zeigt; ohne gelesenen Stand bleibt alles stehen, die gesetzten
	# Erfolge speichert storeStats trotzdem (store schreibt ohne gelesenen Stand keine Statistiken; Codex PR #71, 7. Durchgang)
	if read:
		_early_done(early.filter(func(id: Variant) -> bool: return str(id) in sent))
	elif not sent.is_empty():
		steam.call("storeStats")
	store(Achievements.global_stats)


## Abgleich einer unsicheren Sitzung (unsafe): Das angemeldete Konto bekommt nur die Erfolge, die in dieser Sitzung verdient
## wurden (idempotent); Statistiken, Erfolge aus dem Spielstand, Übernahme und Bindung warten auf einen sicheren Start. Danach
## setzt unlock jeden neuen Erfolg gleich und merkt ihn (foreign), bis ein Abgleich ihn bei Steam sieht.
static func _sync_unsafe(read: bool) -> void:
	synced = true
	confirmed = read
	foreign = true
	foreign_reason = LOCKED
	var live := _early_session.duplicate()
	# Ohne gelesenen Stand bleibt die Sitzung offen wie beim gewöhnlichen Abgleich
	if read:
		_forget_session()
	var sent := false
	for id: Variant in live:
		if Achievements.is_shown(str(id)):
			steam.call("setAchievement", str(id))
			sent = true
	if sent:
		steam.call("storeStats")
	print(foreign_note(LOCKED))


## Ist ein anderes Steam-Konto angemeldet als das gemerkte (ACCOUNT_SETTING)? Ist noch keins gemerkt (erster Abgleich,
## Spielstände aus der Testphase), wird das angemeldete gemerkt; solange ein fremdes läuft, bleibt das gemerkte.
## Ohne getSteamID (ältere GodotSteam) wie vor der Prüfung.
## In einer unsicheren Sitzung (unsafe) gilt keine Bindung und es wird keine gemerkt (LOCKED): Die gelesene kann aus einer
## Sicherung oder einer .neu stammen, die der nächste Start nicht liest (Codex PR #71, 11. Durchgang). Beim nächsten sicheren
## Start klärt es sich. Wie fremd gilt es auch, wenn das Merken nicht gespeichert wurde (volle Platte): Sonst könnte beim nächsten Start ein
## anderes Konto ebenfalls als erstes gelten. Im Speicher bleibt das Konto gemerkt; gelingt ein späteres Speichern der
## Datei, ist es gebunden und bekommt beim nächsten Start den vollen Abgleich (Review PR #71).
static func _foreign_account() -> bool:
	return _account_check() != ""


## Steht die Bindung an das angemeldete Konto in der Datei? Nein, wenn ihr Speichern in dieser Sitzung scheiterte (UNSAVED);
## gelingt später ein Speichern der Datei, gilt sie erst ab dem nächsten Start. In einer unsicheren Sitzung (unsafe) nie.
static func binding_saved() -> bool:
	return not _binding_unsaved and not unsafe()


## Wie _foreign_account, liefert aber den Grund (FOREIGN, LOCKED, UNSAVED) oder leer.
static func _account_check() -> String:
	if _id_pending():
		return UNKNOWN
	var id := account_id()
	if id == "":
		return ""
	if unsafe():
		return LOCKED
	var known := str(Settings.read(ACCOUNT_SETTING, ""))
	if known == "":
		_binding_unsaved = Settings.write(ACCOUNT_SETTING, id) != OK
		if _binding_unsaved:
			return UNSAVED
		SteamBoards.bound()
		return ""
	return FOREIGN if known != id else ""


## Zeile fürs Log, je Grund eine eigene: Gesperrt und nicht gespeichert kann auch das eigene Konto sein (Review PR #71).
static func foreign_note(reason: String) -> String:
	match reason:
		LOCKED:
			return ("Steam: einstellungen.cfg ließ sich nicht sicher lesen oder speichern. Steam bekommt in dieser Sitzung nur "
				+ "die hier verdienten Erfolge; alles andere folgt beim nächsten Start mit lesbarer Datei.")
		UNSAVED:
			return ("Steam: Das Konto ließ sich nicht als Besitzer des Spielstands speichern. Es bekommt vorerst nur, was in "
				+ "dieser Sitzung neu dazukommt; beim nächsten Start wird es wieder versucht.")
	return ("Steam: anderes Konto angemeldet als beim ersten Start mit diesem Spielstand. Es bekommt dessen Erfolge und "
		+ "Statistiken nicht, nur was in dieser Sitzung neu dazukommt.")


## Konto, dessen Ausstehendes diese Sitzung führt: das angemeldete, bei unbekanntem (UNKNOWN) das gemerkte (_stand_in)
static func _pending_id() -> String:
	return _stand_in if _begin_reason == UNKNOWN else session_id()


## Konto dieser Sitzung: das angemeldete; liefert getSteamID nach dem Sitzungsbeginn oder der Auflösung (_resolve) wieder
## vorübergehend 0, das dort bestätigte (Codex PR #71, 9. Durchgang). Leer ohne getSteamID und solange es unbekannt ist.
static func session_id() -> String:
	var id := account_id()
	if id == "" and steam != null and steam.get_instance_id() == _confirmed_for:
		return _confirmed_id
	return id


## Beim Sitzungsbeginn oder der Auflösung: dieses Konto gilt für die Sitzung (session_id)
static func _confirm_id() -> void:
	_confirmed_id = account_id()
	_confirmed_for = steam.get_instance_id() if steam != null else 0


## Konto (noch) unbekannt: beim Sitzungsbeginn getSteamID 0 und noch nicht aufgelöst (_resolve); ohne begin (Tests) jetzt
static func account_unknown() -> bool:
	if session_id() != "":
		return false
	return _begin_reason == UNKNOWN if _begun else _id_pending()


## getSteamID gibt es, liefert aber 0 (noch nicht angemeldet, vorübergehend ungültig)
static func _id_pending() -> bool:
	return steam != null and steam.has_method("getSteamID") and int(steam.call("getSteamID")) == 0


## Steam-ID des angemeldeten Kontos als Text; leer ohne Steam, ohne getSteamID (ältere GodotSteam) oder bei 0.
static func account_id() -> String:
	if steam == null or not steam.has_method("getSteamID"):
		return ""
	var id := str(int(steam.call("getSteamID")))
	return "" if id == "0" else id


## Steam starten, einmal je Sitzung; liefert running. main.gd ruft das über Presse.erkennen vor allem anderen auf, damit
## der Presse-Modus feststeht, bevor ein Spielstand gelesen wird; _ready nimmt danach nur das Ergebnis.
static func start() -> bool:
	if _started:
		return running
	_started = true
	if not Engine.has_singleton("Steam"):
		return false
	steam = Engine.get_singleton("Steam")
	if APP_ID > 0 and OS.has_feature("template") and steam.has_method("restartAppIfNecessary") and steam.call("restartAppIfNecessary", APP_ID):
		restarting = true
		(Engine.get_main_loop() as SceneTree).quit()
		return false
	var result: Variant = steam.call("steamInitEx") if steam.has_method("steamInitEx") else null
	running = result is Dictionary and int(result.get("status", -1)) == 0
	if not running:
		push_warning("Steam läuft nicht: %s" % str(result))
	return running


## Läuft das Spiel auf einem Steam Deck? SteamOS setzt SteamDeck=1, Steam weiß es auch selbst.
static func on_deck() -> bool:
	if OS.get_environment("SteamDeck") == "1":
		return true
	return running and steam.has_method("isSteamRunningOnSteamDeck") and bool(steam.call("isSteamRunningOnSteamDeck"))


## Bis zum bestätigten Abgleich (confirmed) gemerkt (_early, _early_session), auch wenn ein Abgleich ohne Bestätigung ihn
## schon setzt: Ältere Fassungen lehnen das Setzen vor ihrer Antwort ab, und der bestätigte Abgleich setzt dann alle
## gemerkten noch einmal (idempotent; Codex PR #71, 12. Durchgang). Danach gesetzt; bei einem fremden Konto auch dann
## gemerkt, bis ein Abgleich ihn bei Steam sieht (_note_early, _send_early; Review PR #71).
static func unlock(id: String) -> void:
	# Presse-Modus: keine Erfolge an Steam, auch nichts für später gemerkt
	if Presse.aktiv():
		return
	if _begun:
		_resolve()
	if running and not confirmed:
		if not id in _early_session:
			_early_session.append(id)
		if not id in _early:
			_early.append(id)
			if _pending_id() != "":
				Settings.write(_early_key(), _early)
	if synced and Achievements.is_shown(id):
		steam.call("setAchievement", id)
		steam.call("storeStats")
		if foreign:
			_note_early(id)


## Statistiken setzen (Steam zeigt damit den Fortschritt bei Erfolgen mit Ziel) und alles speichern, nur mit gelesenem
## Stand (confirmed). Bei einem fremden Konto (foreign) nur dessen Stand plus Zuwachs (_sendable).
static func store(values: Dictionary) -> void:
	# Presse-Modus: keine Statistiken an Steam, auch nichts für später gemerkt
	if Presse.aktiv():
		return
	if _begun:
		_resolve()
	if not confirmed:
		# Ohne gelesenen Stand gehen keine Statistiken an Steam, bei keinem Konto: Steam nimmt dann nichts an, und was es doch
		# nähme, zählte der spätere Abgleich noch einmal. Bis dahin als Zuwachs gemerkt (TARGET_SETTING), auch beim gebundenen
		# Konto: Der gelesene Stand bekommt ihn dazu, ein Spielstand hinter Steam verlöre ihn sonst im max.
		if _begun:
			_save_targets()
		return
	# Erst als Ziel merken, bis ein Abgleich es bei Steam sieht (TARGET_SETTING; beim gebundenen Konto erneut, falls es beim
	# Abgleich scheiterte, Codex PR #71, 7. Durchgang), dann senden. In einer unsicheren Sitzung nur merken (unsafe); storeStats
	# kommt trotzdem, für schon gesetzte Erfolge (der Abgleich verlässt sich darauf; Codex PR #71, 12. Durchgang).
	_save_targets()
	if unsafe():
		steam.call("storeStats")
		return
	if foreign:
		# Fremdes Konto: sein Stand von Steam plus Zuwachs, jede Statistik (auch eine, die im Spielstand noch fehlt, etwa nach
		# einem Abbruch vor save_cached)
		for stat in Achievements.STATS:
			if values.has(stat) or _sendable(stat) > int(_seen.get(stat, 0)):
				steam.call("setStatInt", stat, _sendable(stat))
	else:
		# Gebundenes Konto: der Spielstand, aber ohne was noch als Zuwachs in der Datei steht (der Spielstand trägt ihn auch, und
		# der nächste Start schickte ihn sonst noch einmal), mindestens was dem Konto zusteht (_sendable); das nimmt auch der
		# Spielstand
		var raised := {}
		for stat in Achievements.STATS:
			var local := int(values.get(stat, 0))
			var value := maxi(local - int(_gain_on_disk.get(stat, 0)), _sendable(stat)) if _based else local
			if value > int(Achievements.global_stats.get(stat, 0)):
				raised[stat] = value
			if values.has(stat) or value > int(_seen.get(stat, 0)):
				steam.call("setStatInt", stat, value)
		if not raised.is_empty():
			Achievements.merge_global({"zahlen": raised})
	steam.call("storeStats")


## Was Freunde in Steam sehen: steam_display ist ein Token aus steam/rich_presence_*.vdf, values füllen
## dessen Platzhalter (etwa karte für {#Map_%karte%}).
static func presence(status: String, values: Dictionary = {}) -> void:
	if not running:
		return
	for key in values:
		steam.call("setRichPresence", key, str(values[key]))
	steam.call("setRichPresence", "steam_display", status)


## Gruppe in der Freundesliste (alle in derselben Lobby); leer nimmt sie weg.
static func group(lobby: int, size: int) -> void:
	if not running:
		return
	steam.call("setRichPresence", "steam_player_group", str(lobby) if lobby != 0 else "")
	steam.call("setRichPresence", "steam_player_group_size", str(size) if lobby != 0 else "")
