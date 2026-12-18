class_name Efforts
## Effort: wie viel Rechenleistung die Finance Bros heute bekommen, wie der Effort bei KI-Modellen.
## Faktoren auf das Leben (auch der Bosse), den Schaden bei Berührung, die Zahl der Gegner, die Tokens
## (xp, derzeit überall 1: mehr Tokens auf hoch machten die Runde in Probeläufen sogar leichter als mittel,
## weil schnelleres Aufsteigen alles andere überwiegt) und den Token-Cache am Ende der Runde (ohne
## Feierabend zählt vom Zuschlag nur die Hälfte, Game.cache_parts). Seit 0.15 mehr Schaden, max auch mehr
## Leben und Gegner: Atempause, Koffer und ruhigerer Vormittag helfen starken Teams am meisten. Seit 0.26 sind niedrig, hoch und max leichter (Abstimmung mit dem Spielermodell, docs/balancing.md, „Balance 0.26“). Seit 0.33 sind alle vier schwerer (Wunsch von chrizz): etwa 6 % mehr Leben, 5 % mehr Schaden und 2 % mehr Gegner, dazu kommt ab 13 Uhr der Fast-Track-Trainee. Der erste Schritt mit dem Doppelten war zusammen mit dem Trainee viel zu schwer (Bots auf hoch 2,5 % Siege statt 21 %); Messung in docs/balancing.md („Efforts 0.33“). „niedrig“ zählt nicht für die Bestenliste. Was offen ist, regelt
## Unlocks: höhere Stufen schaltet ein Feierabend auf der Stufe darunter frei. Im Online-Koop wählt der
## Gastgeber (Raum des Koop-Servers). „color“ ist die Farbe des Rahmens, den eine Figur nach ihrem ersten Feierabend auf
## dieser Stufe in der Figurenwahl trägt (HeroCard, Achievements.frame_effort): wie Seltenheit, grün, blau, lila,
## rot-orange; Gold ist der Fokusrahmen der Kärtchen.

const DEFAULT := "mittel"
const LIST := [
	{"id": "niedrig", "name": "niedrig", "text": "Weniger und schwächere Finance Bros, dafür weniger Token-Cache und keine Bestenliste.",
		"hp": 0.5, "power": 0.55, "crowd": 0.76, "xp": 1.0, "cache": 0.7, "color": Color("#6fe08a")},
	{"id": "mittel", "name": "mittel", "text": "Wie gewohnt.",
		"hp": 1.06, "power": 1.05, "crowd": 1.02, "xp": 1.0, "cache": 1.0, "color": Color("#4f8cff")},
	{"id": "hoch", "name": "hoch", "text": "Stärkere, zähere und mehr Finance Bros, dafür 50 % mehr Token-Cache.",
		"hp": 1.35, "power": 1.24, "crowd": 1.11, "xp": 1.0, "cache": 1.5, "color": Color("#b46cff")},
	{"id": "max", "name": "max", "text": "Volle Rechenleistung: viel stärkere, zähere und mehr Finance Bros, doppelter Token-Cache.",
		"hp": 2.28, "power": 1.68, "crowd": 1.43, "xp": 1.0, "cache": 2.0, "color": Color("#ff7a33")},
]


static func get_effort(id: String) -> Dictionary:
	for effort in LIST:
		if effort["id"] == id:
			return effort
	return get_effort(DEFAULT)


## Farbe des Rahmens zu dieser Stufe (unbekannte Kennung: die der voreingestellten).
static func color(id: String) -> Color:
	return get_effort(id)["color"]


static func index_of(id: String) -> int:
	for k in LIST.size():
		if LIST[k]["id"] == id:
			return k
	return index_of(DEFAULT)


## Gewählter Effort (Einstellung „effort“), solange er freigeschaltet ist, sonst der voreingestellte; ohne Wahl preset.
static func chosen() -> String:
	var id := clean(Settings.read("effort", preset()))
	return id if Unlocks.effort_open(id) else DEFAULT


## Effort, solange in der Firma keiner gewählt ist (Entscheidung von chrizz, 07.12.2026, Messung „Touch gegen Tastatur“ in
## docs/balancing.md): Neue Spieler am Touchgerät (noch keine Runde in dieser Firma) beginnen auf niedrig, sonst mittel.
## Nur die Vorauswahl, jeder kann in der Kartenwahl umstellen; die Werte der Stufen sind dieselben. Mit Charakter-Code im
## Browser erst, wenn der Stand vom Server da ist (Profile.state_known, auch nicht während ein Code übernommen wird,
## Profile.switching): Die Firma kann anderswo schon Runden haben. Ändert sich das, zeigt die Kartenwahl es gleich
## (TitleScreen._on_effort_account), damit die Runde mit dem angezeigten Effort startet.
static func preset() -> String:
	if int(Achievements.stats.get("RUNS", 0)) == 0 and Profile.state_known() and not Profile.switching() \
			and touch_device():
		return "niedrig"
	return DEFAULT


## Touchgerät für die Vorauswahl: dieselbe Erkennung wie die Touch-Hinweise und die Größe der Touch-Knöpfe
## (InputPrompts.touch, ScreenFit.touch_scale: iPhone und iPad, im Browser ein grober Zeiger, also Handy und Tablet, nicht
## der Laptop mit Touchscreen und Maus), aber ohne den Merker „zuletzt Gamepad“: Der wechselt mit jeder Eingabe, und die
## Kartenwahl zeigte sonst einen anderen Effort, als die Runde dann nimmt. Nie das Steam Deck (Touchscreen, gespielt mit
## Gamepad; SteamBridge.on_deck).
static func touch_device() -> bool:
	if SteamBridge.on_deck():
		return false
	return InputPrompts.simulated_touch or OS.has_feature("mobile") or ScreenFit.coarse_pointer()


## Vor jeder Runde (main.gd: lokal, online, Tagesauftrag): Gilt noch die Voreinstellung niedrig, wird sie zur Wahl der
## Firma, damit sie nach der ersten Runde (RUNS > 0) bleibt. Eine gespeicherte Wahl bleibt, wie sie ist; mittel wird nicht
## geschrieben (wie bisher).
static func settle() -> void:
	if str(Settings.read("effort", "")) == "" and preset() != DEFAULT:
		Settings.write("effort", preset())


## Kennung, wenn es sie gibt, sonst die voreingestellte (gegen Unsinn aus Einstellungen und vom Netz).
static func clean(id: Variant) -> String:
	var text := str(id)
	return text if LIST.any(func(effort: Dictionary) -> bool: return effort["id"] == text) else DEFAULT
