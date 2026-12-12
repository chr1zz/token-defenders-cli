class_name Licenses
## Was das Spiel an Lizenzen mitliefern muss, für das Menü Lizenzen: die eigene Angabe, die Schrift
## Pixel Operator (CC0; der Text liegt in assets/fonts/LICENSE.txt und wird mit exportiert), die Schrift für Chinesisch
## Fusion Pixel (SIL OFL 1.1 samt ihren Bestandteilen, assets/fonts/FusionPixel-LICENSE.txt, ebenso), die Pinyin-Lesungen
## der Bildschirmtastatur (PinyinData aus Han-Latin von Unicode CLDR/ICU, Unicode License v3: Text wie bei ICU unten),
## Godot (MIT) und die Bestandteile, die in genau dieser Godot-Fassung stecken (Engine.get_copyright_info,
## je Plattform anders), samt ihren Lizenztexten. Grafik, Töne und Musik sind eigene Arbeit aus den
## Skripten in tools/.

const FONT_LICENSE := "res://assets/fonts/LICENSE.txt"
const CJK_LICENSE := "res://assets/fonts/FusionPixel-LICENSE.txt"
## Nur in der Desktop-Fassung mit Steam (scripts/godotsteam.sh, Desktop-Export nimmt die Datei mit)
const STEAM_LICENSE := "res://addons/godotsteam/license.md"
## Herkunft der Pinyin-Daten (tools/pinyin.py); der Lizenztext „Unicode“ steht mit Godots Texten unten
const PINYIN := "Unicode CLDR / ICU (Han-Latin), Copyright © 1991-2026 Unicode, Inc.\nUnicode License v3"


## Abschnitte zum Anzeigen, je [Überschrift, Text].
static func sections() -> Array:
	var result: Array = []
	result.append(["Token Defenders", Lang.t("Copyright 2026 chrizz. Grafik, Töne und Musik sind eigene Arbeit, erzeugt von Skripten im Projekt.")])
	result.append([Lang.t("Schrift: Pixel Operator"), FileAccess.get_file_as_string(FONT_LICENSE).strip_edges()])
	result.append([Lang.t("Schrift für Chinesisch und Japanisch: Fusion Pixel"), FileAccess.get_file_as_string(CJK_LICENSE).strip_edges()])
	result.append([Lang.t("Pinyin der Bildschirmtastatur"), PINYIN])
	result.append([Lang.t("Godot Engine (MIT-Lizenz)"), Engine.get_license_text().strip_edges()])
	var parts := PackedStringArray()
	for entry in Engine.get_copyright_info():
		for part in entry["parts"]:
			parts.append("%s: %s (%s)" % [entry["name"], "; ".join(PackedStringArray(part["copyright"])), part["license"]])
	result.append([Lang.t("In Godot enthaltene Bestandteile"), "\n".join(parts)])
	if FileAccess.file_exists(STEAM_LICENSE):
		result.append([Lang.t("GodotSteam (MIT-Lizenz)"), FileAccess.get_file_as_string(STEAM_LICENSE).strip_edges()])
	if OS.has_feature("web"):
		# Die Webfassung bringt in index.js die Laufzeit von Emscripten mit (MIT), Godot nennt sie nicht eigens
		result.append(["Emscripten", "Copyright (c) 2010-2014 Emscripten authors, see AUTHORS file. " + Lang.t("Lizenz: MIT (Expat), Text siehe unten.")])
	var texts := Engine.get_license_info()
	for name in texts:
		result.append([Lang.t("Lizenztext: %s") % name, str(texts[name]).strip_edges()])
	return result


## Nennungen der Fremdinhalte für den Abspann (CreditsShow), je [Überschrift, Zeile]: dieselben Abschnitte wie sections(),
## aber nur die erste Zeile mit Namen und Lizenz, die Bestandteile von Godot nur mit Namen.
static func credits() -> Array:
	var result: Array = []
	result.append([Lang.t("Schrift: Pixel Operator"), _first_line(FileAccess.get_file_as_string(FONT_LICENSE), "")])
	var cjk := FileAccess.get_file_as_string(CJK_LICENSE)
	result.append([Lang.t("Schrift für Chinesisch und Japanisch: Fusion Pixel"), _first_line(cjk, "Copyright") + "\n" + _first_line(cjk, "Enthält")
		+ "\nSIL Open Font License 1.1"])
	result.append([Lang.t("Pinyin der Bildschirmtastatur"), PINYIN.get_slice("\n", 0)])
	result.append([Lang.t("Godot Engine (MIT-Lizenz)"), _first_line(Engine.get_license_text(), "Copyright")])
	# Die lange Liste steht im Menü Lizenzen, im Abspann nur der Verweis
	result.append([Lang.t("In Godot enthaltene Bestandteile"), Lang.t("Alle mit ihren Lizenzen unter Einstellungen → Lizenzen.")])
	if FileAccess.file_exists(STEAM_LICENSE):
		result.append([Lang.t("GodotSteam (MIT-Lizenz)"), _first_line(FileAccess.get_file_as_string(STEAM_LICENSE), "Copyright")])
	if OS.has_feature("web"):
		result.append(["Emscripten", "Copyright (c) 2010-2014 Emscripten authors"])
	return result


## Erste Zeile, die mit start beginnt (leer: die erste nicht leere).
static func _first_line(text: String, start: String) -> String:
	for line in text.split("\n"):
		var clean := line.strip_edges()
		if clean != "" and clean.begins_with(start):
			return clean
	return ""
