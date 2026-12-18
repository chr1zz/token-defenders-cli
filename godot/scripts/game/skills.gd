class_name Skills
## Weiterbildung: Grundfähigkeiten für alle Figuren, gekauft im Hauptmenü mit Token-Cache und
## gespeichert unter dem Charakter-Code (Profile). Je Stufe ein fester Zuschlag auf einen Wert der
## Figur (stat, per), den Inventory.recompute dazurechnet; Neuwürfeln und Wiederaufstehen zählt
## Game.build. Stufe n kostet Grundpreis mal 1+2+…+n (seit 0.13, davor Grundpreis mal n), alles zusammen
## 28.050 Token-Cache. Höchststufe und Grundpreis stehen
## genauso in deploy/charakter.php, test_skills.gd vergleicht beides.
##
## Seit 0.17 gehören auch Waffen dazu (Wunsch von chrizz: „Es sollten auch nicht alle Waffen von Anfang an
## unlocked sein, sondern mit Progress. Training sollte auch Waffen umfassen.“): Im Pool sind zu Anfang nur
## OPEN_WEAPONS, jede andere Waffe hat eine Bedingung (Unlocks.WEAPONS) und wird danach in der Beschaffung einmal
## gekauft (WEAPONS, Kennung „waffe_<Waffe>“, Höchststufe 1). Gekaufte Waffen stehen in denselben Stufen wie die
## Fähigkeiten, damit Kauf, Preis auf dem Server, Charakter-Code, Online-Koop und der Schalter „ohne Weiterbildung“
## dieselben Wege nehmen; sie wirken auf keinen Wert, nur darauf, was der Aufstieg anbietet (Inventory.in_pool).

const LIST := [
	{"id": "kraft", "name": "Kraftraining", "stat": "might", "per": 0.05, "max": 5, "cost": 200, "icon": "admin_rechte",
		"text": "+5 % Schaden je Stufe"},
	{"id": "sport", "name": "Betriebssport", "stat": "max_hp", "per": 0.1, "max": 3, "cost": 150, "icon": "ergo_stuhl",
		"text": "+10 % max. Leben je Stufe"},
	{"id": "schlaf", "name": "Mittagsschlaf", "stat": "recovery", "per": 0.2, "max": 3, "cost": 150, "icon": "kaffeemaschine",
		"text": "+0,2 Erholung je Sekunde und Stufe"},
	{"id": "schutz", "name": "Arbeitsschutz", "stat": "armor", "per": 1.0, "max": 3, "cost": 250, "icon": "kopfhoerer",
		"text": "+1 Rüstung je Stufe"},
	{"id": "zeit", "name": "Zeitmanagement", "stat": "cooldown", "per": 0.03, "max": 3, "cost": 250, "icon": "tastatur",
		"text": "−3 % Abklingzeit je Stufe"},
	{"id": "denken", "name": "Großraumdenken", "stat": "area", "per": 0.05, "max": 2, "cost": 150, "icon": "ram",
		"text": "+5 % Fläche je Stufe"},
	{"id": "treppe", "name": "Treppensteigen", "stat": "move", "per": 0.05, "max": 2, "cost": 150, "icon": "mate",
		"text": "+5 % Lauftempo je Stufe"},
	{"id": "netzwerk", "name": "Networking", "stat": "magnet", "per": 0.2, "max": 2, "cost": 100, "icon": "wlan_repeater",
		"text": "+20 % Sammelradius je Stufe"},
	{"id": "glueck", "name": "Glückskeks", "stat": "luck", "per": 0.1, "max": 3, "cost": 150, "icon": "quietscheente",
		"text": "+10 % Glück je Stufe"},
	{"id": "kurs", "name": "Prompt-Kurs", "stat": "growth", "per": 0.05, "max": 3, "cost": 200, "icon": "prompt",
		"text": "+5 % Tokens je Stufe"},
	{"id": "spesen", "name": "Spesenkonto", "stat": "greed", "per": 0.1, "max": 5, "cost": 150, "icon": "cache",
		"text": "+10 % Token-Cache je Stufe"},
	{"id": "zweitmeinung", "name": "Zweitmeinung", "stat": "rerolls", "per": 1.0, "max": 2, "cost": 300, "icon": "wuerfel",
		"text": "+1 Neuwürfeln je Stufe"},
	{"id": "betriebsrat", "name": "Betriebsrat", "stat": "revivals", "per": 1.0, "max": 1, "cost": 1500, "icon": "betriebsrat",
		"text": "Einmal je Runde wieder aufstehen"},
]

## Von Anfang an im Pool, ohne Kauf: die Startwaffen der drei ersten Figuren und die Funkmaus (zusammen zwei
## Fusionen, Kabelsalat und Honeypot)
const OPEN_WEAPONS := ["lan_kabel", "funkmaus", "ping", "firewall"]
## Beschaffung: die anderen Waffen in der Reihenfolge, in der sie meist frei werden, je einmal zu kaufen. Preise im
## Verhältnis zum Token-Cache einer Runde (Niederlage auf mittel um 140, Feierabend 500 bis 700, auf hoch die Hälfte
## mehr): die erste nach etwa zwei Runden, die späten nach zwei bis drei guten Runden. Ohne die Waffen später spielbar
## gewordener Figuren (Items.LATE_WEAPONS: Risikomatrix, Namensschild, Tacker, Laserpointer, Haftnotiz-Minen, Phishing-Mail,
## Daily Stand-up, Deadline, Saugroboter, Hype-Train, Stechuhr, Abwerben, Toner-Spur, Sprinkleranlage, Feueralarm, Stressball;
## ihre Figuren starten ohnehin damit, für alle anderen sind sie eine Zugabe) zusammen 5.950, gut ein Fünftel der
## Fähigkeiten, mit ihnen 25.975 (die späten zählen für keine Grenze, chrizz 04.11.2026). Bedingungen in Unlocks.WEAPONS.
const WEAPONS := [
	{"id": "waffe_aktenordner", "weapon": "aktenordner", "max": 1, "cost": 250},
	{"id": "waffe_kaffeetasse", "weapon": "kaffeetasse", "max": 1, "cost": 350},
	{"id": "waffe_shell_skript", "weapon": "shell_skript", "max": 1, "cost": 500},
	{"id": "waffe_zwangsupdate", "weapon": "zwangsupdate", "max": 1, "cost": 600},
	# Seit 0.21 (Johns Startwaffe, Items.LATE_WEAPONS): John kommt mit Feierabend im Rechenzentrum, also etwa hier
	{"id": "waffe_risikomatrix", "weapon": "risikomatrix", "max": 1, "cost": 700},
	{"id": "waffe_disketten", "weapon": "disketten", "max": 1, "cost": 800},
	# Ilses Startwaffe (Items.LATE_WEAPONS): Ilse kommt nach Anouk (Synergie-Zwillinge im Rechenzentrum, frühestens nach 18
	# Runden)
	{"id": "waffe_standup", "weapon": "standup", "max": 1, "cost": 850},
	# Leonies und Hendriks Startwaffen (Items.LATE_WEAPONS): beide kommen erst mit der Konzernzentrale, Leonie mit dem
	# Feierabend dort (etwa mit Dana), Hendrik mit 20 Koffern dort (etwa vor Ricarda)
	{"id": "waffe_namensschild", "weapon": "namensschild", "max": 1, "cost": 900},
	# Jules Startwaffe (Items.LATE_WEAPONS): Jule kommt wie Naomi mit dem CEO in der Geisterfabrik, nach Leonie
	{"id": "waffe_laserpointer", "weapon": "laserpointer", "max": 1, "cost": 950},
	# Domirs Startwaffe (Items.LATE_WEAPONS): Domir kommt nach Jule (Feierabend im Rechenzentrum, frühestens nach 28 Runden)
	{"id": "waffe_phishing", "weapon": "phishing", "max": 1, "cost": 975},
	{"id": "waffe_bluescreen", "weapon": "bluescreen", "max": 1, "cost": 1000},
	# Bens Startwaffe (Items.LATE_WEAPONS): Ben kommt nach Dana (Feierabend in der Geisterfabrik, frühestens nach 32 Runden)
	{"id": "waffe_saugroboter", "weapon": "saugroboter", "max": 1, "cost": 1050},
	{"id": "waffe_tacker", "weapon": "tacker", "max": 1, "cost": 1100},
	{"id": "waffe_abschreibung", "weapon": "abschreibung", "max": 1, "cost": 1200},
	# Geheim: erst nach dem ersten Sieg über den CEO in Leather Jacket zu kaufen (Items.SECRET)
	{"id": "waffe_grafikkarte", "weapon": "grafikkarte", "max": 1, "cost": 1250},
	# Svenjas Startwaffe (Items.LATE_WEAPONS): Svenja kommt als letzte (Hyperscaler auf hoch, Cloud-Campus)
	{"id": "waffe_haftnotizen", "weapon": "haftnotizen", "max": 1, "cost": 1300},
	# Rosas Startwaffe (Items.LATE_WEAPONS): Rosa kommt nach Svenja (Avatar-CEO auf hoch im Metaverse, frühestens nach 50
	# Runden)
	{"id": "waffe_deadline", "weapon": "deadline", "max": 1, "cost": 1350},
	# Hennos Startwaffe (Items.LATE_WEAPONS): Henno kommt nach Rosa (Kündigungswelle in der Konzernzentrale, frühestens nach
	# 55 Runden)
	{"id": "waffe_hypetrain", "weapon": "hypetrain", "max": 1, "cost": 1400},
	# Startwaffen von Yusuf, Jannik und Malte (Items.LATE_WEAPONS): Sie kommen nach Henno (frühestens nach 58, 63 und 66 Runden)
	{"id": "waffe_stechuhr", "weapon": "stechuhr", "max": 1, "cost": 1450},
	{"id": "waffe_abwerben", "weapon": "abwerben", "max": 1, "cost": 1500},
	{"id": "waffe_tonerspur", "weapon": "tonerspur", "max": 1, "cost": 1550},
	# Startwaffen von Okan, Greta und Mia (Items.LATE_WEAPONS): nach Malte (frühestens nach 69, 72 und 75 Runden)
	{"id": "waffe_sprinkleranlage", "weapon": "sprinkleranlage", "max": 1, "cost": 1600},
	{"id": "waffe_feueralarm", "weapon": "feueralarm", "max": 1, "cost": 1650},
	{"id": "waffe_stressball", "weapon": "stressball", "max": 1, "cost": 1700},
]
## Welche Waffen eine Runde anbietet (Game.arsenal): „beschafft“ die offenen und die gekauften jeder Figur (echte
## Runden), „start“ nur die offenen (neue Spieler, Messreihen mit bots.py --waffen start), „alle“ alle (Tests, Bots,
## Abstimmung und der Tagesauftrag: für alle gleich, auch wer noch nichts beschafft hat)
const ARSENALS := ["beschafft", "start", "alle"]
## Sonderfähigkeiten: wirken auf keinen Wert der Figur; im Upskilling stehen sie hinter den Fähigkeiten. Turbo (Wunsch
## von chrizz, 21.10.2026: „neuer unlockable skill, das game auf 1.5x speed laufen lassen können mit einem button neben
## der minimap. für OP characters die alles killen auf dauer“; der Name ist eine „anspielung auf den turbo button alter
## x86 pcs“, der Knopf im Hud sieht aus wie einer am Gehäuse): Wer ihn hat, kann eine Runde einmal und unwiderruflich
## mit Game.TURBO_PACE laufen lassen. Kein Vorteil in der Runde, sondern eine Einstellung des Kontos wie das
## Spesenkonto: Er zählt nicht als Upskilling (Profile.active_skills und Game.build lassen ihn weg, so bleibt der Erfolg
## Autodidakt erreichbar und der Koop-Server sieht ihn nie), gilt auch mit dem Schalter „ohne Upskilling“ und im
## Tagesauftrag. Bis 0.32 gab es ihn nach einer Bedingung für 1.000 Token-Cache; seit 0.33 ist er nach dem ersten
## Feierabend frei (Unlocks.turbo_open) und nicht mehr zu kaufen (price ist 0, die Karte im Upskilling zeigt nur, ob er
## frei ist). Wer ihn gekauft hat, behält die Stufe im Konto (clean kennt sie). Höchststufe und Preis stehen deshalb
## weiter in deploy/charakter.php (test_skills vergleicht cost); als Stufe des Upskillings zählt er auch auf der
## Statistikseite nicht (KEINE_STUFEN in deploy/stats/live.php, Namen in stats.js).
const SPECIALS := [
	{"id": "turbo", "name": "Turbo", "max": 1, "cost": 1000, "icon": "turbo",
		"text": "Wie der Turbo-Knopf am alten PC macht ein Knopf neben der Minimap den Rest der Runde 1,5-mal so schnell. Ohne Zurück, nur offline."},
]
## Kennung des Turbos
const TURBO := "turbo"
## Vibes zum Kaufen (Wunsch von chrizz, 22.10.2026: „songs sollen auch mit token caches unlockbar sein, 200, damit
## jeder seine lieblings musik auswählen kann“): Jedes gesperrte Stück aus Unlocks.VIBES lässt sich statt über seine
## Bedingung auch einmal kaufen (Kennung „vibe_<Stück>“), danach ist es offen (Unlocks.vibe_open). Gekauft wird in den
## Vibes im Titelbild. Wie der Turbo eine Sache des Kontos, kein Upskilling: clean lässt sie ohne specials weg (Runde,
## Koop-Server, „trained“, Autodidakt), Profile.cheapest übergeht sie, auf der Statistikseite zählen sie nicht als
## Stufen. Preis 200, ein Drittel eines Feierabends auf mittel; auch in deploy/charakter.php.
const VIBES := [
	{"id": "vibe_trance", "vibe": "trance", "max": 1, "cost": 200},
	{"id": "vibe_lounge", "vibe": "lounge", "max": 1, "cost": 200},
	{"id": "vibe_hiphop", "vibe": "hiphop", "max": 1, "cost": 200},
	{"id": "vibe_metal", "vibe": "metal", "max": 1, "cost": 200},
	{"id": "vibe_blasmusik", "vibe": "blasmusik", "max": 1, "cost": 200},
	{"id": "vibe_dnb", "vibe": "dnb", "max": 1, "cost": 200},
	{"id": "vibe_punk", "vibe": "punk", "max": 1, "cost": 200},
	{"id": "vibe_polka", "vibe": "polka", "max": 1, "cost": 200},
	{"id": "vibe_bigbeat", "vibe": "bigbeat", "max": 1, "cost": 200},
	{"id": "vibe_hardbop", "vibe": "hardbop", "max": 1, "cost": 200},
	{"id": "vibe_hardstyle", "vibe": "hardstyle", "max": 1, "cost": 200},
	{"id": "vibe_singularitaet", "vibe": "singularitaet", "max": 1, "cost": 200},
]


## Eine Fähigkeit, eine Waffe der Beschaffung (Kennung „waffe_<Waffe>“), eine Sonderfähigkeit oder ein Stück der Vibes
## („vibe_<Stück>“), sonst leer.
static func get_skill(id: String) -> Dictionary:
	for skill in LIST + WEAPONS + SPECIALS + VIBES:
		if skill["id"] == id:
			return skill
	return {}


## Eine Sonderfähigkeit (SPECIALS)?
static func is_special(id: String) -> bool:
	return SPECIALS.any(func(skill: Dictionary) -> bool: return skill["id"] == id)


## Kennung, unter der eine Waffe der Beschaffung gekauft wird.
static func weapon_key(weapon: String) -> String:
	return "waffe_" + weapon


## Kennung, unter der ein Stück der Vibes gekauft wird.
static func vibe_key(vibe: String) -> String:
	return "vibe_" + vibe


## Das Stück hinter einer Kennung der Vibes, sonst leer.
static func vibe_of(id: String) -> String:
	for entry in VIBES:
		if entry["id"] == id:
			return entry["vibe"]
	return ""


## Die Waffe hinter einer Kennung der Beschaffung, sonst leer (auch für Fähigkeiten).
static func weapon_of(id: String) -> String:
	for entry in WEAPONS:
		if entry["id"] == id:
			return entry["weapon"]
	return ""


## Steht die Waffe bei diesen Stufen im Pool? arsenal wie Game.arsenal; die Startwaffe der Figur prüft Inventory.
static func in_arsenal(weapon: String, levels: Dictionary, arsenal: String = "beschafft") -> bool:
	# Geheime und später dazugekommene Waffen (Items.LATE_WEAPONS) nur gekauft, auch nicht in „alle“ (Tests, Bots,
	# Tagesauftrag bleiben so wie vorher); als Startwaffe ihrer Figur nimmt sie Inventory.in_pool
	if weapon in Items.SECRET or weapon in Items.LATE_WEAPONS:
		return arsenal != "start" and int(levels.get(weapon_key(weapon), 0)) >= 1
	if arsenal == "alle" or weapon in OPEN_WEAPONS:
		return true
	return arsenal != "start" and int(levels.get(weapon_key(weapon), 0)) >= 1


## Preis der nächsten Stufe, wenn die Fähigkeit auf level steht; 0, wenn sie ausgebaut ist oder nicht zu kaufen (die
## Sonderfähigkeiten seit 0.33).
static func price(id: String, level: int) -> int:
	var skill := get_skill(id)
	if skill.is_empty() or level >= int(skill["max"]) or is_special(id):
		return 0
	# Dreieckig: Stufe n kostet Grundpreis mal 1+2+…+n, die erste bleibt beim Grundpreis
	return int(skill["cost"]) * (level + 1) * (level + 2) / 2


## Zuschlag auf einen Wert aus allen Fähigkeiten: Summe aus Zuschlag je Stufe mal Stufe.
static func bonus(levels: Dictionary, stat: String) -> float:
	var total := 0.0
	for skill in LIST:
		if skill["stat"] == stat:
			total += float(skill["per"]) * int(levels.get(skill["id"], 0))
	return total


## Nur bekannte Fähigkeiten und Waffen, Stufen als ganze Zahlen zwischen 0 und Höchststufe (vom Server, aus
## dem Speicher oder von Mitspielern im Online-Koop). Sonderfähigkeiten und gekaufte Vibes nur mit specials (das Konto);
## in einer Runde (Game.build) wirken sie nicht.
static func clean(levels: Variant, specials: bool = true) -> Dictionary:
	var result := {}
	if not levels is Dictionary:
		return result
	for skill in LIST + WEAPONS + (SPECIALS + VIBES if specials else []):
		var value: Variant = levels.get(skill["id"], 0)
		if value is int or value is float:
			var level := clampi(int(value), 0, int(skill["max"]))
			if level > 0:
				result[skill["id"]] = level
	return result


## Alle Fähigkeiten auf höchster Stufe (Tests und Abstimmung).
static func all_max() -> Dictionary:
	var result := {}
	for skill in LIST:
		result[skill["id"]] = int(skill["max"])
	return result
