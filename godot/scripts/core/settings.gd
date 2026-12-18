class_name Settings
## Einstellungen im Browser bzw. Benutzerordner: Sprache, Spitzname für die Bestenliste, zuletzt
## gewählte Figur und Karte, ob der Ton aus ist und welche Musik läuft.

const PATH := "user://einstellungen.cfg"
## Bis 0.10.1 hieß das Spiel so. Godot legt user:// unter dem Projektnamen ab, im Browser in IndexedDB
## unter /userfs/godot/app_userdata/<Name>.
const OLD_NAME := "Token Survivors"


## Inhalt der Datei im Speicher, beim ersten Zugriff geladen: Lesen kostet so keinen Dateizugriff (im Browser
## IndexedDB) und kein Parsen; die Datei trägt auch Erfolge, Profil und wartende Rundendatensätze. Schreiben setzt den
## Wert und speichert sofort.
static var _file: ConfigFile

## Firmen (Spielstände, seit 0.28, docs/konzept-firmen.md): Diese Schlüssel sind Fortschritt der aktiven Firma (Platz in
## „firma“). Firma 1 hält sie wie vor den Firmen hier (bestehende Spielstände und Steam Cloud bleiben, wie sie sind),
## Firma 2 und 3 in eigenen Dateien (company_path); read und write leiten selbst weiter.
const COMPANY := {"erfolge": true, "charakter": true, "gesehen": true, "gesehen_regeln": true, "tagesauftrag": true,
	"effort": true, "karte": true, "figur": true, "figur2": true, "figur3": true, "figur4": true, "pech": true,
	"frueh_in_folge": true, "niedrig_angeboten": true, "niedrig_nein": true, "weiterbildung": true, "startwaffen": true,
	"modifier": true, "praktikant": true, "turbo_gezeigt": true, "abspann_gezeigt": true}
static var _company_file: ConfigFile
static var _company_slot := 0


static func _data() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		# Beschädigte Datei: aus der Sicherung, nie den lesbaren Rest darüber speichern (SafeConfig)
		SafeConfig.load_into(_file, PATH)
	return _file


## Platz der aktiven Firma (1 bis Companies.MAX)
static func slot() -> int:
	return clampi(int(_data().get_value("spiel", "firma", 1)), 1, Companies.MAX)


static func company_path(n: int) -> String:
	return PATH if n == 1 else "user://firma%d.cfg" % n


static func _file_for(key: String) -> ConfigFile:
	if not COMPANY.has(key):
		return _data()
	var n := slot()
	if n == 1:
		return _data()
	if _company_file == null or _company_slot != n:
		_company_file = ConfigFile.new()
		SafeConfig.load_into(_company_file, company_path(n))
		_company_slot = n
	return _company_file


## Fortschritt einer Firma löschen (Companies.remove, Neugründung auf dem Platz): Firma 1 nur ihre Schlüssel hier, die
## anderen ihre Datei.
static func erase_company(n: int) -> void:
	if n == 1:
		var data := _data()
		for key in COMPANY:
			if data.has_section_key("spiel", key):
				data.erase_section_key("spiel", key)
		SafeConfig.save(data, PATH)
	else:
		SafeConfig.remove(company_path(n))
		if _company_slot == n:
			_company_file = null


static func read(key: String, fallback: Variant = "") -> Variant:
	var value: Variant = _file_for(key).get_value("spiel", key, fallback)
	# Listen und Tabellen als Kopie, damit niemand den Speicher unbemerkt ändert
	if value is Array or value is Dictionary:
		return value.duplicate(true)
	return value


## Liefert, ob das Speichern klappte (SafeConfig.save; OK auch, wenn sich nichts änderte). Im Speicher steht der Wert so
## oder so. force speichert auch Unverändertes: Ein früheres Speichern desselben Werts kann gescheitert sein (SteamBridge).
static func write(key: String, value: Variant, force: bool = false) -> Error:
	var data := _file_for(key)
	# Unverändert: nicht speichern. Die Datei trägt auch Erfolge und wartende Rundendatensätze, und im Browser ist jedes
	# Speichern ein Schreibzugriff auf IndexedDB.
	if not force and data.has_section_key("spiel", key):
		var old: Variant = data.get_value("spiel", key)
		if typeof(old) == typeof(value) and old == value:
			return OK
	data.set_value("spiel", key, value.duplicate(true) if value is Array or value is Dictionary else value)
	return SafeConfig.save(data, PATH if data == _file else company_path(_company_slot))


## Speichert diese Sitzung einen Spielstand nie, den sie braucht (SafeConfig.locked): Datei des Geräts, aktive Firma, ihre
## Bestleistungen. Andere Firmen nicht, die liest Companies nur für die Übersicht (Review PR #71).
static func locked() -> bool:
	return SafeConfig.locked([PATH, company_path(slot()), Records.path()])


## Die Datei wurde von außen geändert (Tests): beim nächsten Zugriff neu laden.
static func forget() -> void:
	_file = null
	_company_file = null
	SafeConfig.forget()


## Einmalig nach der Umbenennung: Gibt es unter dem neuen Namen noch keine Einstellungen, kommen
## Einstellungen und Bestleistung aus dem Ordner des alten Namens herüber (der bleibt liegen). Läuft in
## main.gd vor allem anderen, also auch vor SafeConfig.load_into. Liefert die übernommenen Dateien. Eine `.neu`
## (SafeConfig.NEW) zählt als vorhandener Spielstand (Windows: Ziel gelöscht, Umbenennen nicht mehr geschafft; Codex-Review
## PR #65), und was im neuen Ordner schon liegt, wird nie ersetzt.
static func migrate() -> Array:
	# Presse-Modus: eigener Spielstand, der normale Ordner bleibt unberührt
	if Presse.aktiv():
		return []
	var here := OS.get_user_data_dir()
	return carry_over(here.get_base_dir().path_join(OLD_NAME), here)


static func carry_over(old_dir: String, new_dir: String) -> Array:
	var copied: Array = []
	if old_dir == new_dir or _present(new_dir.path_join(PATH.get_file())):
		return copied
	DirAccess.make_dir_recursive_absolute(new_dir)
	for name in [PATH.get_file(), Records.PATH.get_file()]:
		var source := old_dir.path_join(name)
		var target := new_dir.path_join(name)
		if FileAccess.file_exists(source) and not _present(target) and DirAccess.copy_absolute(source, target) == OK:
			copied.append(name)
	return copied


## Liegt dort ein Spielstand, auch nur als fertige oder gesperrte Zwischendatei von SafeConfig?
static func _present(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + SafeConfig.NEW)
