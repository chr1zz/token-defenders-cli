class_name SafeConfig
## Spielstände als ConfigFile (einstellungen.cfg, firma2/3.cfg, bestleistung*.cfg) laden und speichern, ohne dass eine
## beschädigte Datei den Rest überschreibt (Startprüfung 13.12.2026). Godots `ConfigFile.save` schreibt nicht atomar:
## Absturz, Stromausfall oder volle Platte mitten im Speichern hinterlassen eine abgeschnittene oder leere Datei, und
## Steam Cloud verteilt sie weiter.
##
## - Speichern ist atomar: erst nach `<datei>.neu`, zurücklesen und vergleichen, dann über die Datei umbenennen (unter
##   Linux, macOS, iOS und im Browser in einem Schritt; Godot unter Windows löscht erst das Ziel und benennt dann um).
##   Jede so geschriebene Datei endet mit der Zeile END (ein Kommentar, ConfigFile und ältere Fassungen überlesen ihn):
##   Daran erkennt load_into eine vollständige Datei, auch mit `\r\n` oder ohne letzten Zeilenumbruch (Editor). Klappt
##   das Umbenennen nicht, schreibt save wie früher direkt (mit Warnung) und liest zurück; scheitert auch das, bleibt die
##   geprüfte `.neu` liegen.
## - Eine fertige `.neu` (mit END und lesbar) ist der Stand, wenn die Datei fehlt (Windows: Ziel gelöscht, Umbenennen
##   nicht mehr geschafft) oder nicht vollständig ist (direktes Schreiben abgebrochen): Die Datei bleibt dann als
##   `.kaputt` liegen, die `.neu` kommt an ihren Platz. Gelingt das nicht (Ordner schreibgeschützt), spielt die Sitzung
##   mit dem Stand der `.neu`, und save holt das Umbenennen vor jedem Speichern nach, statt die `.neu` zu überschreiben.
##   Lässt sich die `.neu` nicht lesen, ist das kein neuer Spielstand, sondern wie eine nicht lesbare Datei (unten).
## - Neben einer vollständigen Datei gilt eine fertige `.neu`, wenn sie nicht älter ist (Änderungszeit, Review Fable P2):
##   Dann scheiterte das Ersetzen bei heiler Datei (gesperrt; unter Windows scheitern Umbenennen und Schreiben aus
##   demselben Grund) oder die Sitzung endete vor dem Umbenennen, und sie ist der neuere Stand. Sie kommt an ihren Platz,
##   die ältere Datei bleibt als `.kaputt` liegen. Ist sie älter (die Datei kam danach, etwa über Steam Cloud, die nur
##   `*.cfg` abgleicht), gilt die Datei, und die `.neu` bleibt als `.kaputt` liegen, bevor save sie überschreibt; klappt
##   das Aufheben nicht, speichert die Sitzung nicht über sie, bis es klappt. Eine neuere, nicht lesbare `.neu` sperrt die
##   Datei für die Sitzung (wie unten). Eine geprüfte `.neu` wird so nie weggeworfen; eine halbe gilt nie.
## - Nach dem ersten Laden je Sitzung liegt eine Kopie als `<datei>.bak` daneben (über `<datei>.bak.neu`; Records liest
##   seine Datei bei jeder Anzeige neu, deshalb nur einmal je Sitzung), und zwar genau der Inhalt, der gelesen und
##   geprüft wurde, aber nur aus einer vollständigen Datei (mit END) oder wenn es noch keine brauchbare Sicherung gibt:
##   Eine Datei ohne END (ältere Fassung, etwa über Steam Cloud von einem anderen Rechner, oder abgeschnitten) ersetzt
##   nie eine Sicherung. Fehlte die Datei beim Laden, sichert das erste Speichern über eine vorhandene nach derselben
##   Regel. Scheitert das Sichern (volle Platte), versucht es das nächste Laden oder Speichern wieder.
## - Nicht lesbar ist nicht beschädigt: Lässt sich die Datei nicht öffnen oder nicht ganz lesen (gesperrt, etwa unter
##   Windows von Virenscanner oder Sicherungsprogramm), versucht load_into es TRIES-mal (zusammen höchstens TRIES - 1
##   Wartezeiten je Aufruf, im Browser keine: dort steht sonst das ganze Spiel, und IndexedDB sperrt keine Dateien).
##   Klappt es nie, spielt die Sitzung mit dem Stand der Sicherung (oder leer) und speichert bis zum Ende nie über diese
##   Datei, auch wenn sie inzwischen wieder lesbar ist: Sie kann neuer sein als alles, was die Sitzung hat. Ebenso,
##   wenn eine Datei ohne END mit der Sicherung verglichen werden müsste und die sich nicht lesen lässt.
## - Beschädigt ist eine Datei, die sich ganz lesen, aber nicht verstehen lässt, die leer ist, obwohl die Sicherung etwas
##   enthält, oder die ohne END aussieht wie abgeschnitten (an einer Stelle, an der ConfigFile noch lesen kann): Ihr
##   fehlen die letzten Schlüssel der Sicherung, in deren Reihenfolge, und nur die, oder sie endet mitten in einer Zeile
##   (Schnitt in der letzten Zahl; jede gespeicherte Datei endet mit einem Zeilenumbruch), die kein Anfang der Endzeile
##   ist (ein Schnitt in END lässt alle Werte ganz). Eine beschädigte Datei bleibt als `<datei>.kaputt` liegen
##   (`.kaputt2` … bei weiteren, dieselbe Fassung nur einmal) und der Stand kommt aus der Sicherung zurück. Ohne
##   brauchbare Sicherung gilt, was sich lesen ließ; die Datei selbst ist ja aufgehoben. Eine Datei ohne END, der
##   Schlüssel mittendrin oder schon der erste fehlen, gilt, wie sie ist. Ein älterer Stand desselben Spielstands ohne
##   END (von Hand zurückkopiert; von einer Fassung vor END nach dem Löschen der Firma 1, wenn deren Schlüssel hinten
##   stehen) sieht dagegen aus wie abgeschnitten: Wer ihn zurückspielen will, löscht die `.bak` und eine `.neu` mit
##   (steam/README.md); sonst liegt er als `.kaputt` daneben.
## - Ließ sie sich nicht einmal aufheben (etwa volle Platte), bleibt sie unverändert liegen, und die Sitzung speichert
##   nicht über sie: save versucht das Aufheben jedes Mal neu, meldet jeden gescheiterten Versuch als Fehler im Log
##   und speichert wieder, sobald es klappt.
## - Fehlt die Datei (und eine fertige `.neu`), ist das ein neuer Spielstand (frische Firma, gelöschte Firma): nie aus
##   der Sicherung holen.
##
## Steam Cloud nimmt nur `*.cfg` mit (steam/README.md), `.bak`, `.neu`, `.bak.neu` und `.kaputt` bleiben auf dem Gerät.
## Im Presse-Modus liegt jeder Spielstand von user:// im Unterordner `Presse.ORDNER` (load_into, save, remove, die
## Prüfungen locked, sure und on_disk und jede .neu über _new_path und _drop_new leiten über Presse.pfad dorthin; Steam
## Cloud nimmt ihn nicht mit), der normale bleibt unberührt.
## Im Browser liegt user:// in IndexedDB; Godot gleicht nach dem Schließen einer geschriebenen Datei im nächsten Bild
## ab, also nach dem Umbenennen.

const BACKUP := ".bak"
const BROKEN := ".kaputt"
## Zwischendatei beim Speichern (beim Erneuern der Sicherung `.bak.neu`, damit eine liegengebliebene nie als Spielstand
## gilt)
const NEW := ".neu"
## Letzte Zeile jeder vollständig gespeicherten Datei
const END := "; ende\n"
## So viele kaputte Fassungen je Datei bleiben höchstens liegen (danach wird die letzte ersetzt)
const BROKEN_MAX := 9
## So oft versucht load_into, eine nicht lesbare Datei zu lesen, mit TRY_MS Millisekunden dazwischen (je Sitzung nur,
## bis sie gesperrt ist; je Aufruf zusammen höchstens TRIES - 1 Wartezeiten, im Browser keine)
const TRIES := 5
const TRY_MS := 100

## Ergebnis von _read
enum {READ_OK, READ_BROKEN, READ_FAILED, READ_MISSING}

## Pfade, deren Sicherung in dieser Sitzung erledigt ist (true: erneuert, false: bewusst nicht; gescheitert steht
## nicht hier, dann versucht es das nächste Laden oder Speichern wieder)
static var _backed_up := {}
## Pfade, über die diese Sitzung nicht speichern darf (kaputt und nicht aufzuheben)
static var _blocked := {}
## Pfade, über die diese Sitzung nie speichert (Datei oder nötige Sicherung beim Laden nicht lesbar)
static var _locked := {}
## Pfade, deren Schaden diese Sitzung schon gemeldet hat (Records lädt bei jeder Anzeige)
static var _reported := {}
## Pfade, deren fertige .neu noch an ihren Platz muss (Inhalt der .neu): save holt das nach, bevor es selbst schreibt,
## und überschreibt sie bis dahin nie
static var _pending := {}
## Pfade, deren ältere fertige .neu noch als .kaputt aufzuheben ist: save holt das nach, bevor es die .neu überschreibt
static var _stale := {}
## Pfade, deren nächster Stand diese Sitzung nicht sicher kennt (bleibt bis zum Ende): gesperrt, eine fertige .neu ließ
## sich nicht an ihren Platz bringen, eine beschädigte Datei ließ sich nicht ersetzen, die Datei ließ sich nicht lesen
## (sure, on_disk; Codex PR #71, 11. Durchgang)
static var _unsure := {}
## Pfade, deren gescheiterte Sicherung schon im Log steht
static var _backup_failed := {}
## Fehler und Inhalt des letzten _read
static var _read_error := OK
static var _read_bytes := PackedByteArray()
## So viele Wartezeiten bleiben dem laufenden load_into oder save
static var _waits := 0
## So oft wurde zwischen Leseversuchen gewartet (zählt nur hoch; Tests zählen damit statt mit der Uhr)
static var waited := 0

## Probeläufe (Tests): Aufheben als .kaputt, Schreiben der .neu (halb geschrieben), ihr Zurücklesen, das Umbenennen,
## das direkte Schreiben danach (halb geschrieben) bzw. das Sichern scheitert wie bei voller Platte oder gesperrter
## Datei; probe_unreadable: Pfad → so viele Leseversuche scheitern noch, als ließe sich die Datei nicht öffnen;
## probe_before_backup läuft mit dem Pfad, kurz bevor die Sicherung geschrieben wird (ein anderer Schreiber);
## probe_modified: Pfad → Änderungszeit statt der echten (Sekunden). forget setzt sie nicht zurück.
static var probe_keep_fails := false
static var probe_write_fails := false
## Probelauf: Beim Speichern scheitern Umbenennen und direktes Schreiben, die fertige .neu bleibt als Stand liegen (Fehler
## für den Aufrufer, der nächste Start lädt sie); das nächste Speichern bringt sie an ihren Platz
static var probe_keeps_new := false
## Probelauf: Speichern scheitert, ohne etwas anzufassen (auch eine liegengebliebene .neu bleibt, wo sie ist)
static var probe_stuck := false
## Probelauf: Eine .neu, die SafeConfig loswerden will, lässt sich nicht löschen (Windows-Sperre; _drop_new)
static var probe_drop_fails := false
static var probe_readback_fails := false
static var probe_rename_fails := false
static var probe_overwrite_fails := false
static var probe_backup_fails := false
static var probe_unreadable := {}
static var probe_before_backup := Callable()
static var probe_modified := {}


## path nach file laden (file wird vorher geleert). OK, wenn ein brauchbarer Stand da ist (auch aus der Sicherung oder
## der .neu); ERR_FILE_NOT_FOUND bei neuem Spielstand; sonst der Fehler, file hält dann, was sich lesen ließ.
static func load_into(file: ConfigFile, path: String) -> Error:
	# Presse-Modus: eigener Spielstand im Unterordner (Presse.pfad)
	path = Presse.pfad(path)
	file.clear()
	_waits = _wait_budget()
	var temp := _new_path(path)
	# Diese Sitzung wartet schon auf die .neu (Records lädt vor jedem Speichern neu): sie ist neuer als die Datei, auch
	# wenn die noch vollständig ist
	if _pending.has(path):
		var neu: Variant = _bytes(temp)
		if neu is PackedByteArray and neu == _pending[path]:
			return _take_pending(file, path, neu)
		_pending.erase(path)
		_lock(path, "wartete auf die fertige %s, die sich inzwischen geändert hat oder nicht lesen lässt" % NEW)
	if not FileAccess.file_exists(path):
		if not FileAccess.file_exists(temp):
			return ERR_FILE_NOT_FOUND
		# Windows: Ziel gelöscht, Umbenennen nicht mehr geschafft
		var pending_state := _read(file, temp)
		if pending_state == READ_FAILED:
			# Vielleicht gerade gesperrt (Virenscanner prüft die frische Datei): kein neuer Spielstand
			return _unreadable(file, path, "fehlt, und die %s daneben ließ sich nicht lesen (Fehler %d)" % [NEW, _read_error])
		if pending_state != READ_OK or not _marked(_read_bytes):
			# Halb geschrieben: das Ziel fehlte schon vorher (Godot löscht es erst beim Umbenennen der fertigen .neu)
			file.clear()
			return ERR_FILE_NOT_FOUND
		push_warning("Spielstand %s fehlt, nehme die fertig geschriebene %s" % [path, temp])
		return _take_pending(file, path, _read_bytes)
	var state := _read(file, path)
	var err := _read_error
	var bytes := _read_bytes
	var backup := path + BACKUP
	var saved := ConfigFile.new()
	if state == READ_FAILED:
		# Nicht lesbar ist nicht kaputt: nichts aufheben, nichts zurückschreiben
		return _unreadable(file, path, "ließ sich nicht lesen (Fehler %d)" % err)
	var complete := state == READ_OK and _marked(bytes)
	if complete and FileAccess.file_exists(temp):
		if _modified(temp) >= _modified(path):
			# Nicht älter als die heile Datei (gleiche Sekunde zählt: wir schreiben die .neu immer nach der Datei, die sie
			# ersetzen soll): Ersetzen gescheitert oder Sitzung vor dem Umbenennen beendet, die .neu ist der neuere Stand
			var pending := ConfigFile.new()
			var pending_state := _read(pending, temp, true)
			if pending_state == READ_FAILED:
				_lock(path, "hat eine neuere %s daneben, die sich nicht lesen ließ (Fehler %d): spiele mit der Datei" % [NEW, _read_error])
			elif pending_state == READ_OK and _read_bytes != bytes:
				push_warning("Spielstand %s: die fertig geschriebene %s ist neuer, nehme sie" % [path, temp])
				if not _keep_broken(path):
					push_warning("Spielstand %s: die ältere Datei ließ sich nicht als %s aufheben" % [path, BROKEN])
				return _take_pending(file, path, _read_bytes)
			# Sonst halb geschrieben (gilt nie) oder derselbe Inhalt wie die Datei: save überschreibt sie
		elif not _stale.has(path) and not _keep_stale(path):
			_stale[path] = true
			push_warning("Spielstand %s: die ältere %s daneben ließ sich nicht als %s aufheben, gespeichert wird erst, wenn das klappt" % [path, NEW, BROKEN])
	if not complete and FileAccess.file_exists(temp):
		var pending := ConfigFile.new()
		var pending_state := _read(pending, temp)
		if pending_state == READ_FAILED:
			_lock(path, "ist nicht vollständig, und die %s daneben ließ sich nicht lesen (Fehler %d)" % [NEW, _read_error])
		elif pending_state == READ_OK and _marked(_read_bytes):
			# Direktes Schreiben nach gescheitertem Umbenennen abgebrochen: die geprüfte .neu ist der letzte Stand
			push_warning("Spielstand %s ist nicht vollständig, nehme die fertig geschriebene %s" % [path, temp])
			return _take_pending(file, path, _read_bytes)
	var damaged := state == READ_BROKEN
	# Die Sicherung nur lesen, wenn die Datei nicht vollständig ist (Records lädt bei jeder Anzeige)
	var backup_state := READ_MISSING
	if not complete and FileAccess.file_exists(backup):
		backup_state = _read(saved, backup)
	if backup_state == READ_FAILED:
		_lock(path, "ist nicht vollständig, und die Sicherung ließ sich nicht lesen (Fehler %d): nehme, was sich lesen ließ" % _read_error)
		return OK if state == READ_OK else err
	var usable := backup_state == READ_OK and not saved.get_sections().is_empty()
	if state == READ_OK and not complete and usable:
		damaged = _cut_off(file, saved, _open_end(bytes))
	if not damaged:
		_renew_backup(path, complete or not usable, bytes)
		return OK
	if not _reported.has(path):
		_reported[path] = true
		push_warning("Spielstand %s %s, %s" % [path,
			"beschädigt (Fehler %d)" % err if err != OK else "sieht abgeschnitten aus (einen älteren Stand von Hand zurückspielen: die %s mit löschen)" % BACKUP,
			"hole ihn aus der Sicherung" if usable else "keine Sicherung"])
	# Die kaputte Datei nie als Sicherung nehmen (save sichert sonst vor dem ersten Speichern)
	_backed_up[path] = false
	var kept := _keep_broken(path)
	if kept:
		_blocked.erase(path)
	elif not _blocked.has(path):
		_blocked[path] = true
		_unsure[path] = true
		push_error("Spielstand %s beschädigt und nicht als %s aufzuheben: bleibt unverändert, gespeichert wird erst, wenn das Aufheben klappt" % [path, BROKEN])
	if usable:
		file.clear()
		file.parse(saved.encode_to_text())
		# Nur zurückgeschrieben ist sicher, was der nächste Start liest
		if not kept or _locked.has(path) or _store(saved.encode_to_text() + END, path) != OK:
			_unsure[path] = true
		return OK
	_unsure[path] = true
	return err if err != OK else ERR_FILE_CORRUPT


## file nach path speichern (atomar, siehe oben). Darf die Sitzung dort nicht speichern, erst noch einmal versuchen, die
## kaputte Datei aufzuheben bzw. die fertige .neu an ihren Platz zu bringen; ließ sich die Datei beim Laden nicht lesen,
## nie.
static func save(file: ConfigFile, path: String) -> Error:
	path = Presse.pfad(path)
	_waits = _wait_budget()
	if _locked.has(path):
		push_error("Spielstand %s nicht gespeichert: er ließ sich beim Laden nicht lesen, diese Sitzung überschreibt ihn nicht" % path)
		return ERR_LOCKED
	if probe_stuck:
		return ERR_FILE_CANT_WRITE
	if _pending.has(path):
		var neu: Variant = _bytes(_new_path(path))
		if not (neu is PackedByteArray and neu == _pending[path]):
			_pending.erase(path)
			_lock(path, "wartete auf die fertige %s, die sich inzwischen geändert hat oder nicht lesen lässt" % NEW)
			return ERR_LOCKED
		if not _recover(path, neu):
			push_error("Spielstand %s nicht gespeichert: die fertige %s ließ sich wieder nicht an ihren Platz bringen" % [path, NEW])
			return ERR_FILE_CANT_WRITE
		push_warning("Spielstand %s: fertige %s jetzt an ihrem Platz, speichere wieder" % [path, NEW])
		_pending.erase(path)
	if _stale.has(path):
		if not _keep_stale(path):
			push_error("Spielstand %s nicht gespeichert: die ältere %s ließ sich wieder nicht als %s aufheben" % [path, NEW, BROKEN])
			return ERR_FILE_CANT_WRITE
		_stale.erase(path)
	if _blocked.has(path):
		if not _keep_broken(path):
			push_error("Spielstand %s nicht gespeichert: die beschädigte Datei ließ sich wieder nicht als %s aufheben" % [path, BROKEN])
			return ERR_FILE_CANT_WRITE
		push_warning("Spielstand %s: beschädigte Datei jetzt aufgehoben, speichere wieder" % path)
		_blocked.erase(path)
	# Noch keine Sicherung in dieser Sitzung (die Datei fehlte beim Laden, etwa beim ersten Start, oder das Sichern
	# scheiterte): den Stand vor dem Speichern sichern, wenn er vollständig ist. Lässt er sich gerade nicht lesen, beim
	# nächsten Mal.
	if not _backed_up.has(path) and FileAccess.file_exists(path):
		var bytes: Variant = _bytes(path)
		if bytes is PackedByteArray:
			_renew_backup(path, _complete(bytes) or _replaceable(path + BACKUP), bytes)
	return _store(file.encode_to_text() + END, path)


## Spielstand löschen (Firma gelöscht oder neu gegründet) samt Sicherung, damit die nie in eine neue Firma wandert;
## kaputte Fassungen bleiben.
static func remove(path: String) -> void:
	path = Presse.pfad(path)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + BACKUP)
	DirAccess.remove_absolute(_new_path(path))
	DirAccess.remove_absolute(path + BACKUP + NEW)
	_backed_up.erase(path)
	_blocked.erase(path)
	_reported.erase(path)
	_pending.erase(path)
	_stale.erase(path)
	_backup_failed.erase(path)
	# Gesperrt bleibt, was sich nicht löschen ließ
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(_new_path(path)):
		_locked.erase(path)
		_unsure.erase(path)


## Speichert diese Sitzung einen dieser Spielstände nie (beim Laden nicht lesbar, _lock)? save meldet das nur mit
## ERR_LOCKED und im Log; das Titelbild zeigt dann einen Hinweis (Settings.locked, Prüfung 14.12.2026).
static func locked(paths: Array) -> bool:
	return paths.any(func(path: Variant) -> bool: return _locked.has(Presse.pfad(str(path))))


## Weiß diese Sitzung sicher, was der nächste Start von path liest? Nein, sobald die Datei gesperrt oder nicht lesbar war,
## eine fertige .neu sich nicht an ihren Platz bringen ließ oder eine beschädigte Datei nicht ersetzt wurde, und dann bis
## zum Ende der Sitzung. Sonst liest er genau die Datei: Jedes Speichern ersetzt sie ganz oder lässt sie unberührt.
## SteamBridge sendet nur dann (Codex PR #71, 11. Durchgang: eine harte Regel statt Einzelfällen).
static func sure(path: String) -> bool:
	# Presse-Modus: die Datei im Unterordner (Presse.pfad), wie load_into und save
	path = Presse.pfad(path)
	return not _unsure.has(path) and not _locked.has(path)


## Was der nächste Start von path liest (leer ohne Datei), null, wenn diese Sitzung es nicht sicher weiß (sure). Lässt
## sich die Datei gerade nicht lesen, ist das so bis zum Ende der Sitzung.
static func on_disk(path: String) -> ConfigFile:
	path = Presse.pfad(path)
	if not sure(path):
		return null
	var file := ConfigFile.new()
	if not FileAccess.file_exists(path):
		return file
	var bytes: Variant = _bytes(path)
	if not (bytes is PackedByteArray) or probe_unreadable.get(path, 0) > 0 \
			or file.parse((bytes as PackedByteArray).get_string_from_utf8()) != OK:
		_unsure[path] = true
		return null
	return file


## Neu anfangen (Tests, Settings.forget)
static func forget() -> void:
	_backed_up.clear()
	_blocked.clear()
	_locked.clear()
	_reported.clear()
	_pending.clear()
	_stale.clear()
	_backup_failed.clear()
	_unsure.clear()


## Änderungszeit in Sekunden (Probelauf: probe_modified)
static func _modified(path: String) -> int:
	return probe_modified.get(path, FileAccess.get_modified_time(path))


## Ältere fertige .neu neben einer vollständigen Datei als .kaputt aufheben und dann entfernen (save darf sie danach
## überschreiben). Eine halbe .neu ist kein Stand, eine mit dem Inhalt der Datei geht nicht verloren: nichts aufzuheben.
static func _keep_stale(path: String) -> bool:
	var temp := _new_path(path)
	if not FileAccess.file_exists(temp):
		return true
	var neu: Variant = _bytes(temp)
	if not neu is PackedByteArray:
		return false
	if not _complete(neu):
		return true
	if neu != _bytes(path) and not _keep_broken(path, temp):
		return false
	_drop_new(path)
	return true


## Wartezeiten zwischen Leseversuchen für einen Aufruf: im Browser keine (einfädig, IndexedDB sperrt nichts)
static func _wait_budget() -> int:
	return 0 if OS.has_feature("web") else TRIES - 1


## Diese Sitzung speichert nie über path (einmal im Log)
static func _lock(path: String, why: String) -> void:
	_backed_up[path] = false
	_unsure[path] = true
	if not _locked.has(path):
		_locked[path] = true
		push_error("Spielstand %s %s; diese Sitzung speichert ihn nicht, die Datei bleibt, wie sie ist" % [path, why])


## path (oder seine .neu) ließ sich nicht lesen: mit dem Stand der Sicherung spielen (sonst leer) und nie speichern
static func _unreadable(file: ConfigFile, path: String, why: String) -> Error:
	var err := _read_error
	var saved := ConfigFile.new()
	var backup := path + BACKUP
	var from_backup := FileAccess.file_exists(backup) and _read(saved, backup) == READ_OK \
		and not saved.get_sections().is_empty()
	_lock(path, "%s, spiele mit %s" % [why, "dem Stand der Sicherung" if from_backup else "leerem Stand"])
	file.clear()
	if from_backup:
		file.parse(saved.encode_to_text())
		return OK
	return err


## Die fertige .neu (bytes) ist der Stand: nach file, und an ihren Platz bringen; klappt das nicht, holt save es nach.
static func _take_pending(file: ConfigFile, path: String, bytes: PackedByteArray) -> Error:
	file.clear()
	file.parse(bytes.get_string_from_utf8())
	if _recover(path, bytes):
		_pending.erase(path)
		_renew_backup(path, true, bytes)
		return OK
	if not _pending.has(path):
		push_error("Spielstand %s: die fertige %s ließ sich nicht an ihren Platz bringen; spiele mit ihrem Stand, gespeichert wird erst, wenn das klappt" % [path, NEW])
	_pending[path] = bytes
	_unsure[path] = true
	return OK


## Die fertige .neu (bytes) an die Stelle von path bringen. Eine Datei dort, die nicht vollständig ist, bleibt vorher
## als .kaputt liegen; die .neu bleibt, bis der Ersatz zurückgelesen ist.
static func _recover(path: String, bytes: PackedByteArray) -> bool:
	var existed := FileAccess.file_exists(path)
	if existed:
		var old: Variant = _bytes(path)
		if not (old is PackedByteArray and _complete(old)) and not _keep_broken(path):
			return false
	var temp := _new_path(path)
	var err := ERR_FILE_CANT_WRITE if probe_rename_fails else DirAccess.rename_absolute(temp, path)
	if err == OK:
		return true
	return _overwrite(path, temp, bytes.get_string_from_utf8(), existed and FileAccess.file_exists(path)) == OK


## path (oder eine Sicherung) lesen: READ_OK, READ_BROKEN (ganz gelesen, aber nicht zu verstehen; file hält, was sich
## lesen ließ; mit need_end auch ohne Endzeile, dann nicht verstanden und ohne Meldung des Parsers) oder READ_FAILED
## (nicht zu öffnen oder nicht ganz zu lesen, nach TRIES Versuchen; bei gesperrtem Pfad, dessen Sicherung und .neu nach
## einem, Records lädt bei jeder Anzeige). Verstanden wird genau der gelesene Inhalt. Fehler und Inhalt in _read_error
## und _read_bytes.
static func _read(file: ConfigFile, path: String, need_end: bool = false) -> int:
	_read_error = ERR_FILE_CANT_OPEN
	_read_bytes = PackedByteArray()
	var locked := _locked.has(path.trim_suffix(NEW).trim_suffix(BACKUP))
	for attempt in (1 if locked else TRIES):
		if attempt > 0:
			if _waits <= 0:
				break
			_waits -= 1
			waited += 1
			OS.delay_msec(TRY_MS)
		file.clear()
		if probe_unreadable.get(path, 0) > 0:
			probe_unreadable[path] -= 1
			_read_error = ERR_FILE_CANT_OPEN
			continue
		# Ein Fehler beim Öffnen oder Lesen heißt hier: gerade gesperrt, nicht kaputt
		var bytes: Variant = _bytes(path)
		if not bytes is PackedByteArray:
			continue
		_read_bytes = bytes
		if need_end and not _marked(_read_bytes):
			_read_error = ERR_FILE_CORRUPT
			return READ_BROKEN
		_read_error = file.parse(_read_bytes.get_string_from_utf8())
		return READ_OK if _read_error == OK else READ_BROKEN
	file.clear()
	return READ_FAILED


## Ganzer Inhalt; null, wenn sich die Datei nicht öffnen oder nicht ganz lesen lässt (Fehler in _read_error)
static func _bytes(path: String) -> Variant:
	var input := FileAccess.open(path, FileAccess.READ)
	if input == null:
		_read_error = FileAccess.get_open_error()
		return null
	var length := input.get_length()
	var data := input.get_buffer(length)
	if data.size() != length or input.get_error() != OK:
		_read_error = ERR_FILE_CANT_READ
		return null
	return data


## text über .neu nach path: zurücklesen, dann umbenennen; die alte Datei bleibt, wenn etwas davor scheitert, die
## geprüfte .neu, wenn danach auch das direkte Schreiben scheitert.
static func _store(text: String, path: String) -> Error:
	var temp := _new_path(path)
	var err := OK
	if probe_write_fails:
		_write(temp, text.substr(0, text.length() / 2))
		err = ERR_FILE_CANT_WRITE
	else:
		err = _write(temp, text)
	if err == OK and (probe_readback_fails or FileAccess.get_file_as_string(temp) != text):
		err = ERR_FILE_CORRUPT
	if err != OK:
		_drop_new(path)
		push_error("Spielstand %s nicht gespeichert (Fehler %d), die bisherige Datei bleibt" % [path, err])
		return err
	if probe_keeps_new:
		_pending[path] = text.to_utf8_buffer()
		_unsure[path] = true
		return ERR_FILE_CANT_WRITE
	err = ERR_FILE_CANT_WRITE if probe_rename_fails else DirAccess.rename_absolute(temp, path)
	if err == OK:
		return OK
	err = _overwrite(path, temp, text, FileAccess.file_exists(path))
	if err != OK:
		# Die .neu ist jetzt der Stand: das nächste Speichern bringt sie erst an ihren Platz
		_pending[path] = text.to_utf8_buffer()
		_unsure[path] = true
	return err


## Ersatz nach gescheitertem Umbenennen (wie vor dem atomaren Speichern: lieber direkt schreiben als gar nicht). Die
## geprüfte temp verschwindet erst, wenn path zurückgelesen genau text hält; eine eigene halbe Datei (existed false)
## kommt wieder weg.
static func _overwrite(path: String, temp: String, text: String, existed: bool) -> Error:
	push_warning("Spielstand %s: Umbenennen gescheitert, schreibe direkt" % path)
	var err := OK
	if probe_overwrite_fails:
		_write(path, text.substr(0, text.length() / 2))
		err = ERR_FILE_CANT_WRITE
	else:
		err = _write(path, text)
	if err == OK and FileAccess.get_file_as_string(path) != text:
		err = ERR_FILE_CORRUPT
	if err != OK:
		if not existed:
			DirAccess.remove_absolute(path)
		push_error("Spielstand %s nicht gespeichert (Fehler %d), die fertige %s bleibt liegen" % [path, err, temp])
		return err
	_drop_new(path)
	return OK


## Die Zwischendatei von path (NEW). Jeder Pfad dorthin geht über diese Funktion, im Presse-Modus in den Unterordner
## (Presse.pfad; ein schon umgeleiteter Pfad bleibt, wie er ist).
static func _new_path(path: String) -> String:
	return Presse.pfad(path) + NEW


## Die .neu von path löschen. Bleibt sie liegen (gesperrt), kann sie ein fertiger Stand sein, den der nächste Start nimmt:
## Dann weiß die Sitzung nicht mehr sicher, was er liest (sure; Codex PR #71, 12. Durchgang). Eine Regel für jede .neu, die
## weg soll, statt Fall für Fall zu prüfen, ob sie vollständig ist.
static func _drop_new(path: String) -> void:
	var temp := _new_path(path)
	if not probe_drop_fails:
		DirAccess.remove_absolute(temp)
	if FileAccess.file_exists(temp):
		_unsure[Presse.pfad(path)] = true


static func _write(path: String, text: String) -> Error:
	return _write_bytes(path, text.to_utf8_buffer())


static func _write_bytes(path: String, data: PackedByteArray) -> Error:
	var out := FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_buffer(data)
	var err := out.get_error()
	out.close()
	return err


## Sicherung einmal je Sitzung erneuern, wenn allowed, und zwar mit genau den geprüften bytes (über .bak.neu, damit nie
## eine halbe Sicherung liegt und eine liegengebliebene Zwischendatei nie als Spielstand gilt). Gescheitert: nicht
## erledigt, das nächste Laden oder Speichern versucht es wieder.
static func _renew_backup(path: String, allowed: bool, bytes: PackedByteArray) -> void:
	if _backed_up.has(path):
		return
	if not allowed:
		_backed_up[path] = false
		return
	if probe_before_backup.is_valid():
		probe_before_backup.call(path)
	var temp := path + BACKUP + NEW
	var copy: Variant = null
	if not probe_backup_fails and _write_bytes(temp, bytes) == OK:
		copy = _bytes(temp)
	if copy is PackedByteArray and copy == bytes and DirAccess.rename_absolute(temp, path + BACKUP) == OK:
		_backed_up[path] = true
		_backup_failed.erase(path)
		return
	DirAccess.remove_absolute(temp)
	if not _backup_failed.has(path):
		_backup_failed[path] = true
		push_warning("Spielstand %s: Sicherung gescheitert, versuche es beim nächsten Laden oder Speichern wieder" % path)


## Endet der Inhalt mit der Zeile END? Auch mit \r\n, Leerzeichen dahinter oder ohne letzten Zeilenumbruch (Editor).
static func _marked(bytes: PackedByteArray) -> bool:
	var end := bytes.size()
	while end > 0 and bytes[end - 1] in [9, 10, 13, 32]:
		end -= 1
	var line := END.strip_edges().to_utf8_buffer()
	if end < line.size() or bytes.slice(end - line.size(), end) != line:
		return false
	# Eine eigene Zeile: am Anfang der Datei oder nach einem Zeilenumbruch
	return end == line.size() or bytes[end - line.size() - 1] == 10


## Endet der Inhalt mitten in einer Zeile? Nicht, wenn diese Zeile der Anfang von END ist (Schnitt in der Endzeile:
## alle Werte stehen ganz davor).
static func _open_end(bytes: PackedByteArray) -> bool:
	if bytes.is_empty() or bytes[bytes.size() - 1] == 10:
		return false
	var tail := bytes.slice(bytes.rfind(10) + 1).get_string_from_utf8().strip_edges()
	return not tail.is_empty() and not END.strip_edges().begins_with(tail)


## Vollständig gespeichert: mit END und zu verstehen
static func _complete(bytes: PackedByteArray) -> bool:
	return _marked(bytes) and ConfigFile.new().parse(bytes.get_string_from_utf8()) == OK


## Darf eine Sicherung ersetzt werden, ohne dass etwas verloren geht? Ja, wenn sie fehlt, sich ganz lesen, aber nicht
## verstehen lässt oder leer ist; nicht, wenn sie sich nicht lesen lässt.
static func _replaceable(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var saved := ConfigFile.new()
	var state := _read(saved, path)
	return state == READ_BROKEN or (state == READ_OK and saved.get_sections().is_empty())


## Sieht file aus wie saved oder ein neuerer Stand davon, hinten abgeschnitten? Dann fehlen ihr Schlüssel von saved,
## und zwar nur die letzten (ConfigFile hält die Reihenfolge der Datei, neue Schlüssel kommen ans Ende ihres Abschnitts,
## neue Abschnitte ans Ende), oder sie endet mitten in einer Zeile (open_end, _open_end; ConfigFile schreibt nach jedem
## Wert einen Zeilenumbruch, so bleibt nur ein Schnitt in der letzten Zahl lesbar). Auch eine leere Datei sieht so aus;
## eine mit Inhalt, aber ohne den ersten Schlüssel von saved nicht (ein ganz anderer Stand).
static func _cut_off(file: ConfigFile, saved: ConfigFile, open_end: bool) -> bool:
	var missing := false
	var shared := false
	for section in saved.get_sections():
		for key in saved.get_section_keys(section):
			if not file.has_section_key(section, key):
				missing = true
			elif missing:
				return false
			else:
				shared = true
	return (missing and (shared or file.get_sections().is_empty())) or (open_end and shared)


## Kaputte Datei (oder source statt path, etwa eine ältere .neu) als path.kaputt (.kaputt2 …) aufheben; liegt dieselbe
## Fassung schon dort, genügt das.
static func _keep_broken(path: String, source: String = "") -> bool:
	if probe_keep_fails:
		return false
	if source.is_empty():
		source = path
	# Inzwischen weg (von Hand gelöscht): nichts mehr aufzuheben
	if not FileAccess.file_exists(source):
		return true
	var bytes: Variant = _bytes(source)
	if not bytes is PackedByteArray:
		return false
	var target := ""
	for n in range(1, BROKEN_MAX + 1):
		target = path + BROKEN + ("" if n == 1 else str(n))
		if not FileAccess.file_exists(target):
			break
		var other: Variant = _bytes(target)
		if other is PackedByteArray and other == bytes:
			return true
	if DirAccess.copy_absolute(source, target) != OK:
		return false
	var copy: Variant = _bytes(target)
	return copy is PackedByteArray and copy == bytes
