class_name Records
## Bestleistungen im Browser bzw. im Benutzerordner, je Karte: längste Zeit, höchste Stufe, meiste
## Finance Bros, Zahl der Runden und der geschafften Feierabende, längste Überstunden. Das Großraumbüro steht im Abschnitt
## „best“ wie vor den Karten, die anderen in „best_<Karte>“; umbenannte Karten (Maps.RENAMED) ziehen
## beim Lesen unter die neue Kennung um.
##
## Bestwerte (Zeit, Stufe, Erledigte, Tokens, Überstunden) gibt es nur allein an einem Gerät (submit, submit_overtime);
## Koop an einem Gerät und online, auch allein in einem Raum, zählen nur als Runde und Feierabend (tally), so wie sie
## auch für die Freischaltungen zählen. Der Tagesauftrag und Runden mit Testtasten zählen hier gar nicht.
##
## Ab Ebene 2 (Pflichttermin, Maps.has_duty) läuft die Uhr über 17 Uhr hinaus, bis der Endboss fällt. Die beste „time“
## ist dort die mit dem höchsten Rang wie in der Bestenliste (Leaderboard.duty_rank): Feierabend vor jeder Niederlage,
## früherer Feierabend vor späterem, sonst länger durchgehalten; „closed“ sagt, ob sie ein Feierabend war. Auf Ebene 1
## bleibt es bei „länger ist besser“, dort gibt es „closed“ nicht.

## Firma 1 (und der Spielstand vor den Firmen); Firma 2 und 3 haben eigene Dateien (path)
const PATH := "user://bestleistung.cfg"
const KEYS := ["time", "level", "kills", "tokens"]


## Bestleistungen einer Firma, ohne Angabe der aktiven (Companies, Settings.slot)
static func path(n: int = Settings.slot()) -> String:
	return PATH if n == 1 else "user://bestleistung%d.cfg" % n


static func _section(map_id: String) -> String:
	return "best" if map_id == "buero" or map_id == "" else "best_" + map_id


static func load_best(map_id: String = "buero") -> Dictionary:
	var file := ConfigFile.new()
	var best := {"time": 0.0, "level": 0, "kills": 0, "tokens": 0.0, "runs": 0, "wins": 0, "overtime": 0.0}
	if Maps.has_duty(map_id):
		best["closed"] = false
	# Auch bei einer beschädigten Datei ohne Sicherung gilt, was sich lesen ließ (SafeConfig hebt die Datei auf)
	if SafeConfig.load_into(file, path()) != ERR_FILE_NOT_FOUND:
		if migrate(file):
			SafeConfig.save(file, path())
		for key in best:
			best[key] = file.get_value(_section(map_id), key, best[key])
	return best


## Abschnitte umbenannter Karten unter die neue Kennung holen (gibt es dort schon etwas, bleibt das);
## true, wenn sich etwas geändert hat.
static func migrate(file: ConfigFile) -> bool:
	var changed := false
	for old in Maps.RENAMED:
		var from := _section(old)
		if not file.has_section(from):
			continue
		var to := _section(Maps.RENAMED[old])
		if not file.has_section(to):
			for key in file.get_section_keys(from):
				file.set_value(to, key, file.get_value(from, key))
		file.erase_section(from)
		changed = true
	return changed


## Trägt eine Runde auf ihrer Karte ein und liefert die Werte, die dabei neue Bestleistung wurden.
static func submit(result: Dictionary) -> Array[String]:
	var map_id := str(result.get("map", "buero"))
	var best := load_best(map_id)
	var improved: Array[String] = []
	var duty := Maps.has_duty(map_id)
	for key in KEYS:
		if key == "time" and duty:
			# Mit Pflichttermin nach dem Rang wie in der Bestenliste
			var won := bool(result.get("won", false))
			if Leaderboard.duty_rank(float(result.get("time", 0.0)), won) \
					> Leaderboard.duty_rank(float(best["time"]), bool(best["closed"])):
				best["time"] = result["time"]
				best["closed"] = won
				improved.append(key)
			continue
		if float(result.get(key, 0)) > float(best[key]):
			best[key] = result[key]
			improved.append(key)
	best["runs"] = int(best["runs"]) + 1
	if result.get("won", false):
		best["wins"] = int(best["wins"]) + 1
	var file := ConfigFile.new()
	SafeConfig.load_into(file, path())
	for key in best:
		file.set_value(_section(map_id), key, best[key])
	SafeConfig.save(file, path())
	return improved


## Runde ohne Bestwerte zählen (Koop an einem Gerät, online): eine Runde mehr, bei einem Feierabend auch ein Feierabend
## mehr („× Feierabend“ im Titelbild und in der Kartenwahl).
static func tally(map_id: String, won: bool) -> void:
	var best := load_best(map_id)
	var file := ConfigFile.new()
	SafeConfig.load_into(file, path())
	file.set_value(_section(map_id), "runs", int(best["runs"]) + 1)
	if won:
		file.set_value(_section(map_id), "wins", int(best["wins"]) + 1)
	SafeConfig.save(file, path())


## Überstunden auf einer Karte (Sekunden nach dem Feierabend, Ebene 1: 17 Uhr; Schlüssel „overtime“): true, wenn es die
## längsten bisher waren. Der Feierabend selbst ist da schon mit submit eingetragen (Werte vom Feierabend).
static func submit_overtime(map_id: String, seconds: float) -> bool:
	if seconds <= float(load_best(map_id)["overtime"]):
		return false
	var file := ConfigFile.new()
	SafeConfig.load_into(file, path())
	file.set_value(_section(map_id), "overtime", seconds)
	SafeConfig.save(file, path())
	return true


## Bestleistung im Hauptmenü (zuletzt gewählte Karte). Mit Überstunden stehen statt der Uhrzeit (nach einem Feierabend
## immer 17 Uhr) die längsten Überstunden da; Stufe und Erledigte bleiben die Bestwerte bis 17 Uhr. Nur im Koop oder
## online gespielt: noch keine Bestleistung, aber die Feierabende. Ab Ebene 2 der früheste Feierabend („Feierabend um“),
## ohne einen die längste Runde („bis“).
static func menu_line(map: Dictionary) -> String:
	var best := load_best(str(map["id"]))
	if int(best["runs"]) == 0:
		return Lang.t("Noch keine Runde gespielt.")
	if float(best["time"]) <= 0.0:
		return Lang.t("Bestleistung (%s): noch keine allein · %d× Feierabend") % [Maps.place(map), int(best["wins"])]
	if float(best["overtime"]) > 0.0:
		return Lang.t("Bestleistung (%s): %s Überstunden · Stufe %d · %s Finance Bros · %d× Feierabend") % [Maps.place(map),
			Fmt.overtime(float(best["overtime"])), int(best["level"]), Fmt.integer(float(best["kills"])), int(best["wins"])]
	if bool(best.get("closed", false)):
		return Lang.t("Bestleistung (%s): Feierabend um %s Uhr · Stufe %d · %s Finance Bros · %d× Feierabend") % [
			Maps.place(map), Fmt.clock(float(best["time"])), int(best["level"]), Fmt.integer(float(best["kills"])),
			int(best["wins"])]
	return Lang.t("Bestleistung (%s): bis %s Uhr · Stufe %d · %s Finance Bros · %d× Feierabend") % [Maps.place(map),
		Fmt.clock(float(best["time"])), int(best["level"]), Fmt.integer(float(best["kills"])), int(best["wins"])]


## Bestleistung in der Tafel der Kartenwahl, wie menu_line ohne Ort und Erledigte; Uhrzeit und Überstunden
## unteilbar (geschütztes Leerzeichen).
static func detail_line(map_id: String) -> String:
	var best := load_best(map_id)
	if int(best["runs"]) == 0:
		return Lang.t("Hier noch keine Runde gespielt.")
	if float(best["time"]) <= 0.0:
		return Lang.t("Deine Bestleistung hier: noch keine allein · %d× Feierabend") % int(best["wins"])
	var nbsp := char(0xA0)
	if float(best["overtime"]) > 0.0:
		return Lang.t("Deine Bestleistung hier: %s Überstunden · Stufe %d · %d× Feierabend") % [
			Fmt.overtime(float(best["overtime"])).replace(" ", nbsp), int(best["level"]), int(best["wins"])]
	if bool(best.get("closed", false)):
		return Lang.t("Deine Bestleistung hier: Feierabend um %s Uhr · Stufe %d · %d× Feierabend") % [
			Fmt.clock(float(best["time"])).replace(" ", nbsp), int(best["level"]), int(best["wins"])]
	return Lang.t("Deine Bestleistung hier: bis %s Uhr · Stufe %d · %d× Feierabend") % [
		Fmt.clock(float(best["time"])).replace(" ", nbsp), int(best["level"]), int(best["wins"])]
