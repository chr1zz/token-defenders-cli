class_name Modifiers
## Modifier für Runden (seit 0.29, Idee von chrizz 21.10.2026, Vorschlag 24.11.2026 in docs/ideen.md): Wer einen Ort auf
## max geschafft hat (Liste „siege“ mit „<Ort>_max“), kann dort in der Kartenwahl Modifier zuschalten, die die Runde
## schwerer machen und dafür mehr Token-Cache bringen (Game.cache_parts). Gewählt wird je Firma (Einstellung „modifier“),
## gelten tun sie nur auf freigeschalteten Orten (active_for). Runden mit Modifier kommen nicht in die Bestenliste
## (EndPanel.board_refusal), Erfolge und Bestleistungen zählen wie sonst; die Rundenstatistik nennt sie („modifier“).
## Tagesauftrag, Online-Koop, Bots und Zuschauen haben keine. Bisher gebaut: Stromausfall; die anderen fünf Vorschläge
## (Falsches Tastaturlayout, Wiedervorlage, Crunchtime, Legacy-System, Rate Limit) kommen hinten an LIST.

const SETTING := "modifier"
## bonus: Zuschlag auf den Token-Cache (zusammengezählt); item: Bild aus den Kleinteilen (items.png)
const LIST := [
	{"id": "stromausfall", "name": "Stromausfall", "item": "notaus", "bonus": 0.15,
		"text": "Nur ein kleiner Lichtkreis um die Figur, der Rest liegt im Dunkeln."},
]


static var _icons := {}


static func get_modifier(id: String) -> Dictionary:
	for entry in LIST:
		if entry["id"] == id:
			return entry
	return {}


## Bild eines Modifiers für den Schalter in der Kartenwahl (Stromausfall: der Not-Aus-Knopf), einmal angelegt.
static func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var texture := AtlasTexture.new()
		texture.atlas = Art.ITEMS
		texture.region = Art.item_rect(str(get_modifier(id).get("item", "notaus")))
		_icons[id] = texture
	return _icons[id]


## Auf diesem Ort frei: dort auf max Feierabend gemacht (mit „Alles entsperren“ überall).
static func unlocked(map_id: String) -> bool:
	return Unlocks.all_open() or ("%s_max" % map_id) in Achievements.lists.get("siege", [])


## Zugeschaltet (je Firma), nur Kennungen, die es gibt, in der Reihenfolge von LIST.
static func chosen() -> Array:
	var stored: Variant = Settings.read(SETTING, [])
	var ids: Array = stored if stored is Array else []
	var result: Array = []
	for entry in LIST:
		if entry["id"] in ids:
			result.append(entry["id"])
	return result


static func set_chosen(id: String, on: bool) -> void:
	var ids := chosen()
	if on and not id in ids and not get_modifier(id).is_empty():
		ids.append(id)
	elif not on:
		ids.erase(id)
	Settings.write(SETTING, ids)


## Was in einer Runde auf diesem Ort gilt: die zugeschalteten, wenn der Ort frei ist, sonst keine.
static func active_for(map_id: String) -> Array:
	return chosen() if unlocked(map_id) else []


## Die Karte mit den Modifiern, als Kopie (wie Daily.map_for): Stromausfall macht jeden Ort dunkler als die gewohnte
## Notbeleuchtung, mit kleinem Lichtkreis (Darkness „blackout“; die Notbeleuchtung allein ist auf hellen Orten nur ein
## milder Rand, Sichtprobe 24.11.2026).
static func apply(map: Dictionary, ids: Array) -> Dictionary:
	var result := map.duplicate(true)
	if "stromausfall" in ids:
		result["dark"] = true
		result["blackout"] = true
	return result


## Zuschlag auf den Token-Cache, zusammengezählt (0,15 heißt +15 %).
static func bonus(ids: Array) -> float:
	var total := 0.0
	for id in ids:
		total += float(get_modifier(str(id)).get("bonus", 0.0))
	return total
