class_name Loadout
## Charakterbildschirm (seit 0.28, docs/konzept-firmen.md): je Figur die Startwaffe, gemerkt je Firma (Einstellung
## „startwaffen“, Figur → Waffe, nur wenn es nicht die eigene ist). Zur Wahl stehen die eigene Waffe der Figur, was die
## Runde auch im Aufstieg anbieten würde (die offenen von Anfang an und die beschafften; ohne Upskilling nur die offenen,
## wie Game.set_arsenal und Profile.active_skills in main.gd) und die eigenen Waffen aller freigeschalteten Figuren (mit
## der Figur wird ihre Waffe frei, Wunsch von chrizz 24.11.2026; nur als Startwaffe, in den Pool kommt sie weiter über die
## Beschaffung). Die eigene startet auf der Stufe der Figur (Characters, weapon_level), jede andere auf Stufe 1
## (Game.build). Bots, Tagesauftrag, Zuschauen und Koop nehmen die eigene. Darunter ist Platz für einen Kollegen (später
## Praktikanten als Begleiter), noch gesperrt.

const SETTING := "startwaffen"


## Wählbare Startwaffen der Figur: ihre eigene zuerst, dann die offenen, die beschafften und die der freigeschalteten
## Figuren in der Reihenfolge der Beschaffung, Waffen späterer Figuren ohne Beschaffung dahinter; mit „Alles entsperren“
## sind alle Figuren offen, also auch ihre Waffen.
static func choices(hero_id: String) -> Array:
	var own := own_weapon(hero_id)
	var list: Array = [own]
	var levels := Profile.active_skills()
	var arsenal := "alle" if Unlocks.all_open() else "beschafft"
	var freed: Array = []
	for hero in Characters.playable():
		if Unlocks.hero_open(hero["id"]):
			freed.append(str(hero["weapon"]))
	for weapon in Skills.OPEN_WEAPONS + Skills.WEAPONS.map(func(entry: Dictionary) -> String: return entry["weapon"]) + freed:
		if not weapon in list and (weapon in freed or Skills.in_arsenal(weapon, levels, arsenal)):
			list.append(weapon)
	return list


static func own_weapon(hero_id: String) -> String:
	return str(Characters.get_hero(hero_id)["weapon"])


## Die gemerkte Startwaffe, solange sie zur Wahl steht (andere Firma, Upskilling aus, Testphase vorbei), sonst die eigene.
static func weapon(hero_id: String) -> String:
	var stored: Variant = Settings.read(SETTING, {})
	var wanted := str(stored.get(hero_id, "")) if stored is Dictionary else ""
	return wanted if wanted != "" and wanted in choices(hero_id) else own_weapon(hero_id)


static func choose(hero_id: String, weapon_id: String) -> void:
	var stored: Variant = Settings.read(SETTING, {})
	var picked: Dictionary = stored if stored is Dictionary else {}
	if weapon_id == own_weapon(hero_id):
		picked.erase(hero_id)
	else:
		picked[hero_id] = weapon_id
	Settings.write(SETTING, picked)
