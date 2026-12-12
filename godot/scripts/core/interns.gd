class_name Interns
## Praktikanten (seit 0.32, Wunsch von chrizz 26.11.2026, docs/konzept-praktikanten.md): Je Ort sitzt einer weit draußen,
## jede Runde an anderer Stelle (InternSpot). Wer hinläuft, findet ihn: Er läuft für den Rest der Runde mit, seine Aura
## wirkt (InternAura), und danach steht er der Firma im Charakterbildschirm (Platz „Kollege“) zur Wahl.
##
## Gefunden wird je Firma, in der Erfolgsliste „praktikanten“ (geht mit dem Charakter-Code mit). Mit „Alles entsperren“
## sind alle wählbar, sitzen aber trotzdem auf den Karten, damit man das Finden ausprobieren kann; gespeichert wird dann
## nichts.

const LIST_NAME := "praktikanten"
## Orte, die (noch) keinen Praktikanten haben: Interns.for_map ist dort leer, InternSpot setzt dann keinen. Seit der
## Handelssaal Ronja bekam (03.12.2026, chrizz) nur noch die Singularität, bis ihr Praktikant gebaut ist.
const NOT_YET: Array = ["singularitaet"]
## Gewählt für den Platz „Kollege“, je Firma (Settings.COMPANY)
const SETTING := "praktikant"

## map: Fundort (Maps.LIST); aura: Art der Aura (InternAura), radius: Kreis um die Figur (Pixel; bei Werten für die Figur
## nur fürs Auge), value: Stärke (slow: Anteil langsamer, cooldown: Anteil schneller, push: Pixel je Sekunde, luck:
## Anteil mehr Glück, magnet: Anteil mehr Sammelradius, burn: Schaden je Sekunde mal Kraft, heal: Leben je Sekunde, speed:
## Anteil schneller, stoploss: Sekunden unverwundbar, wenn ein Treffer das Leben unter InternAura.STOP_LOSS_AT drückt;
## slow bremst wie das gelbe Feld der Risikomatrix auf Enemies.SLOW_PACE, push ist der Rückstoß des Schrecks alle
## InternAura.SCARE Sekunden); color: Farbe des Kreises
const LIST := [
	{"id": "pfi", "name": "PFI", "title": "Pimply Faced Intern", "map": "buero",
		"aura": "slow", "aura_name": "Stolperfalle", "radius": 72.0, "value": 0.5, "color": Color("#7fd0ff"),
		"text": "Finance Bros im Kreis stolpern über Kabel und laufen halb so schnell."},
	{"id": "nils", "name": "Nils", "title": "Werkstudent in der Nachtschicht", "map": "rechenzentrum",
		"aura": "cooldown", "aura_name": "Kaltgang", "radius": 48.0, "value": 0.1, "color": Color("#9fe7ff"),
		"text": "Kalte Luft aus dem Doppelboden: Waffen laden 10 % schneller."},
	{"id": "greta", "name": "Greta", "title": "Praktikantin, beim Verkauf vergessen", "map": "fabrik",
		"aura": "push", "aura_name": "Spukgestalt", "radius": 72.0, "value": 220.0, "color": Color("#c7b8ff"),
		"text": "Alle paar Sekunden ein Schreck: Finance Bros im Kreis weichen zurück."},
	{"id": "konstantin", "name": "Konstantin", "title": "Trainee aus dem Controlling", "map": "zentrale",
		"aura": "luck", "aura_name": "Vitamin B", "radius": 48.0, "value": 0.2, "color": Color("#ffd35a"),
		"text": "Kennt jeden im Haus: 20 % mehr Glück."},
	{"id": "mia", "name": "Mia", "title": "Duale Studentin", "map": "campus",
		"aura": "magnet", "aura_name": "Cloud-Sync", "radius": 48.0, "value": 0.5, "color": Color("#8fe3b0"),
		"text": "Sammelt Tokens aus 50 % mehr Entfernung ein."},
	{"id": "dennis", "name": "Dennis", "title": "Krypto-Praktikant", "map": "halle",
		"aura": "burn", "aura_name": "Abwärme", "radius": 72.0, "value": 6.0, "color": Color("#ff8a4c"),
		"text": "Die Rigs heizen: Finance Bros im Kreis nehmen laufend Schaden."},
	{"id": "lou", "name": "Lou", "title": "Sommerpraktikant", "map": "oase",
		"aura": "heal", "aura_name": "Urlaubsgefühl", "radius": 48.0, "value": 0.5, "color": Color("#ffb3d1"),
		"text": "Ganz entspannt: heilt 0,5 Leben pro Sekunde."},
	{"id": "yuki", "name": "Yuki", "title": "Avatar-Azubi", "map": "metaverse",
		"aura": "speed", "aura_name": "Low Latency", "radius": 48.0, "value": 0.1, "color": Color("#ff6ad5"),
		"text": "Kein Lag: 10 % schneller unterwegs."},
	{"id": "ronja", "name": "Ronja", "title": "Praktikantin im Risikomanagement", "map": "handelssaal",
		"aura": "stoploss", "aura_name": "Stop-Loss", "radius": 48.0, "value": 2.0, "color": Color("#b6f03c"),
		"text": "Zieht rechtzeitig die Reißleine: Fällt das Leben unter 30 %, 2 Sekunden unverwundbar, einmal pro Minute."},
]


static func get_intern(id: String) -> Dictionary:
	for entry in LIST:
		if entry["id"] == id:
			return entry
	return {}


## Platz in LIST, −1 für Unbekanntes: so geht ein Praktikant online über die Leitung (KoopSnapshot). Neue nur hinten
## anhängen.
static func index_of(id: String) -> int:
	for k in LIST.size():
		if LIST[k]["id"] == id:
			return k
	return -1


## Die Kennung zum Platz in LIST, "" für Unbekanntes.
static func id_at(index: int) -> String:
	return str(LIST[index]["id"]) if index >= 0 and index < LIST.size() else ""


## Der Praktikant dieses Orts, {} wenn es dort keinen gibt.
static func for_map(map_id: String) -> Dictionary:
	for entry in LIST:
		if entry["map"] == map_id:
			return entry
	return {}


## Von der Firma gefunden (ohne „Alles entsperren“).
static func really_found(id: String) -> bool:
	return id in Achievements.lists.get(LIST_NAME, [])


## Wählbar im Charakterbildschirm: gefunden, mit „Alles entsperren“ alle.
static func is_found(id: String) -> bool:
	return Unlocks.all_open() or really_found(id)


## Die wählbaren Kennungen in der Reihenfolge von LIST.
static func found() -> Array:
	var result: Array = []
	for entry in LIST:
		if is_found(entry["id"]):
			result.append(entry["id"])
	return result


## Sitzt auf diesem Ort einer, den die Firma noch nicht hat? Mit „Alles entsperren“ immer (zum Ausprobieren).
static func waiting_on(map_id: String) -> Dictionary:
	var entry := for_map(map_id)
	if entry.is_empty() or (really_found(entry["id"]) and not Unlocks.all_open()):
		return {}
	return entry


## Gewählt für den Platz „Kollege“ (je Firma), "" für keinen oder einen, der nicht (mehr) wählbar ist.
static func chosen() -> String:
	var id := str(Settings.read(SETTING, ""))
	return id if not get_intern(id).is_empty() and is_found(id) else ""


static func set_chosen(id: String) -> void:
	Settings.write(SETTING, id if not get_intern(id).is_empty() else "")


## Gefunden: in die Liste der Firma, speichern und abgleichen. Mit „Alles entsperren“ nichts (Testkonto). Gibt zurück, ob
## er neu ist.
static func find(id: String) -> bool:
	if get_intern(id).is_empty() or really_found(id) or Unlocks.all_open():
		return false
	Achievements.remember(LIST_NAME, id)
	Achievements.save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	return true


## Bild (Laufbild-Streifen wie bei den Figuren, sechs Bilder) aus assets/sprites/praktikant_<id>.png; fehlt es noch,
## null.
static func texture(id: String) -> Texture2D:
	var path := "res://assets/sprites/praktikant_%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null
