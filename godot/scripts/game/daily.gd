class_name Daily
## Tagesauftrag: jeden Tag eine feste Runde für alle. Startwert, Figur, Karte (Model), Effort und eine Besonderheit
## folgen allein aus dem Datum (for_day, deterministisch, ohne Server): Wer am selben Tag spielt, spielt dieselbe
## Runde, egal was er schon freigeschaltet hat (gesperrte Figuren und Karten gibt es hier als Gastauftritt). Ohne
## Weiterbildung, damit alle gleich starten. Das Spesenkonto gilt trotzdem: Es wirkt nicht in der Runde, sondern ist ein
## Bonus des Kontos auf jede Gutschrift (Profile.with_expenses), immer, auch mit dem Schalter „ohne Upskilling“ und auf
## die Überstunden.
##
## Ein Angebot, kein Termin: keine Serien, keine Belohnung fürs tägliche Spielen, nichts, was man verpassen kann. So
## oft man will, Überstunden eingeschlossen. Es gibt Token-Cache wie in jeder Runde, aber keine Erfolge der Runde,
## keine Statistik über alle Runden (auch nicht aus den Überstunden), keine Bestleistung und keinen Eintrag in der
## normalen Bestenliste (sonst brächte ein Gastauftritt Erfolge vor der Freischaltung); dafür eine eigene Tagesliste
## (deploy/bestenliste.php, Tag und Auftrag als Schlüssel) und das eigene Beste des Tages an diesem Gerät. Nur die
## Erfolge des Kontos („Gut gecacht“, „Cache-Hit“: Token-Cache insgesamt) können auch hier fallen, weil sie am Konto
## hängen und nicht an der Runde (check_meta prüft das Konto bei jeder Gutschrift).

## Karten des Tagesauftrags: die vier Orte der Ebene 1 (Maps.TREE[0]), in dieser Reihenfolge. Der Auftrag ist für alle
## derselbe; ein Ort aus dem Kartenbaum wäre für die meisten gesperrt bzw. ein Spoiler, und die Tagesliste bleibt
## vergleichbar. Die Rechnung ist dieselbe wie früher mit Maps.LIST (vier Karten): Kein Tag würfelt etwas anderes, als er
## vor dem Cloud-Campus gewürfelt hat. map_for und make_game können trotzdem jede gebaute Karte.
const MAP_POOL := ["buero", "rechenzentrum", "fabrik", "zentrale"]
## Besonderheiten: Kennung, Name und Text (deutsch, Englisch in Lang.EN). Sie wirken über eine Kopie der Karte
## (map_for: Gewichte, Ereignisse, Notbeleuchtung, Leben, Tokens, Kisten) oder über Game.rule (Inventory, Pickups).
const RULES := [
	{"id": "eine_waffe", "name": "Nur eine Waffe", "text": "Keine weiteren Waffen: nur die Startwaffe, dazu Gegenstände."},
	{"id": "krypto", "name": "Krypto-Hype", "text": "Doppelt so viele Krypto-Bros."},
	{"id": "keine_pizza", "name": "Diät", "text": "Keine Pizza, weder aus Automaten noch beim Aufstieg."},
	{"id": "dunkel", "name": "Notbeleuchtung", "text": "Notbeleuchtung überall."},
	{"id": "hedgefonds", "name": "Bonussaison", "text": "Viel mehr Hedgefonds-Manager, also mehr Aktenkoffer."},
	{"id": "zaeh", "name": "Effizienzprogramm", "text": "Finance Bros halten 40 % mehr aus, dafür 30 % mehr Tokens."},
	{"id": "berater", "name": "Meeting-Marathon", "text": "Dreimal so viele Unternehmensberater."},
	{"id": "snacks", "name": "Snack-Tag", "text": "Doppelt so viele Automaten und Kisten zum Kaputthauen."},
]
## Figuren, die erst später spielbar wurden, kommen erst ab diesem Tag dran (Kennung wie key_for). Die Aufträge der Tage
## davor bleiben so, wie sie gewürfelt waren (Fairness, Tagesliste): bis dahin würfelt for_day nur unter den zehn
## bisherigen (Characters.STAFF). John ab dem 30.10.2026, dem ersten ganzen Tag nach 0.21 (29.10.2026), Leonie und Hendrik
## ab dem 31.10.2026 (nach ihrem Update), Jule und Svenja vorläufig ab dem 03.11.2026 (Tag nach ihrem Update), Domir
## vorläufig ab dem 05.11.2026 (chrizz), Ilse, Rosa, Ben und Henno vorläufig ab dem 09.12.2026 (der 07. und 08.12. waren schon gespielt),
## Yusuf, Jannik, Malte, Okan, Greta und Mia ab dem 18.12.2026, dem ersten ganzen Tag nach dem Start am 17.12. (Review
## PR #68: vorher 14. und 15.12., das änderte schon vergebene Aufträge gegenüber main); verschiebt sich die Fassung, rückt
## das Datum mit, nie in die Vergangenheit. Eine spielbare Figur ohne Eintrag hier kommt nie dran.
const HERO_SINCE := {"john": "2026-10-30", "leonie": "2026-10-31", "hendrik": "2026-10-31", "jule": "2026-11-03",
	"svenja": "2026-11-03", "domir": "2026-11-05", "ilse": "2026-12-09", "rosa": "2026-12-09",
	"ben": "2026-12-09", "henno": "2026-12-09", "yusuf": "2026-12-18", "jannik": "2026-12-18", "malte": "2026-12-18",
	"okan": "2026-12-18", "greta": "2026-12-18", "mia": "2026-12-18"}
## Wie oft ein Effort drankommt (von 9): meist mittel oder hoch, selten niedrig oder max
const EFFORT_WEIGHTS := {"niedrig": 1, "mittel": 4, "hoch": 3, "max": 1}
## Bonussaison: so oft kommt zusätzlich ein Hedgefonds-Manager (Spielsekunden, von bis)
const ELITE_EVERY := 70.0
## Krypto-Hype: jeder Schwarm kommt so viele Sekunden später noch einmal
const SWARM_ECHO := 6.0
## Das eigene Beste des Tages (nur heute, ältere Tage fallen weg)
const SETTING := "tagesauftrag"
const WEEKDAYS := ["Sonntag", "Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag"]
const MONTHS_EN := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## Kennung eines Tages: „2026-10-19“.
static func key_for(date: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(date["year"]), int(date["month"]), int(date["day"])]


## Heute nach der Uhr dieses Geräts (Ortszeit; der Auftrag wechselt um Mitternacht).
static func today_key() -> String:
	return key_for(Time.get_date_dict_from_system())


## Der Auftrag eines Tages: Kennung, Startwert, Figur, Karte, Effort und Besonderheit, allein aus dem Datum.
static func for_day(key: String) -> Dictionary:
	var heroes := heroes_for(key)
	var hero: Dictionary = heroes[_hash(key + "/figur") % heroes.size()]
	var map: Dictionary = Maps.get_map(MAP_POOL[_hash(key + "/karte") % MAP_POOL.size()])
	return {"key": key, "seed": _hash(key) & 0x7fffffff, "hero": str(hero["id"]), "map": str(map["id"]),
		"effort": _effort(_hash(key + "/effort")), "rule": _rule(_hash(key + "/besonderheit"), map)}


## Unter welchen Figuren der Tag würfelt: die zehn bisherigen (Characters.STAFF) und später spielbar gewordene ab ihrem Tag
## (HERO_SINCE), in der Reihenfolge von Characters.LIST; geplante nie. So bleiben die Aufträge vergangener Tage gleich.
static func heroes_for(key: String) -> Array:
	return Characters.playable().filter(func(hero: Dictionary) -> bool:
		return hero["id"] in Characters.STAFF or (HERO_SINCE.has(hero["id"]) and key >= str(HERO_SINCE[hero["id"]])))


## Der Auftrag von heute.
static func today() -> Dictionary:
	return for_day(today_key())


## Was den Auftrag ausmacht, als Text: Figur, Karte, Effort, Besonderheit (für die Tagesliste: nur gleiche Aufträge
## stehen in einer Liste, auch wenn eine ältere Fassung am selben Tag etwas anderes auswürfelt).
static func signature(day: Dictionary) -> String:
	return "%s/%s/%s/%s" % [day["hero"], day["map"], day["effort"], day["rule"]]


static func get_rule(id: String) -> Dictionary:
	for rule in RULES:
		if rule["id"] == id:
			return rule
	return RULES[0]


## FNV-1a über die Bytes des Textes, 32 Bit: auf jedem Gerät und in jeder Godot-Fassung gleich.
static func _hash(text: String) -> int:
	var value := 2166136261
	for byte in text.to_utf8_buffer():
		value = ((value ^ byte) * 16777619) & 0xffffffff
	return value


static func _effort(roll: int) -> String:
	var total := 0
	for id in EFFORT_WEIGHTS:
		total += int(EFFORT_WEIGHTS[id])
	var left := roll % total
	for effort in Efforts.LIST:
		left -= int(EFFORT_WEIGHTS.get(effort["id"], 0))
		if left < 0:
			return str(effort["id"])
	return Efforts.DEFAULT


## Besonderheit; Notbeleuchtung nicht auf einer Karte, die ohnehin nur Notbeleuchtung hat.
static func _rule(roll: int, map: Dictionary) -> String:
	var possible := RULES.filter(func(rule: Dictionary) -> bool: return not (rule["id"] == "dunkel" and map.get("dark", false)))
	return str(possible[roll % possible.size()]["id"])


## Die Karte des Tages samt Besonderheit: eine Kopie, die Spawner, Darkness und Inventory lesen wie jede Karte.
static func map_for(day: Dictionary) -> Dictionary:
	var map: Dictionary = Maps.get_map(str(day["map"])).duplicate(true)
	var weights: Dictionary = map.get("weights", {})
	var events: Array = map.get("events", [])
	match str(day["rule"]):
		"krypto":
			weights[EnemyTypes.KRYPTO] = float(weights.get(EnemyTypes.KRYPTO, 1.0)) * 2.0
			# Jeder Schwarm, auch die der Karte, kommt kurz danach ein zweites Mal
			var swarms: Array = []
			for event in Spawner.EVENTS + events:
				if event[1] == "swarm":
					swarms.append([float(event[0]) + SWARM_ECHO, "swarm", event[2], ""])
			events.append_array(swarms)
		"dunkel":
			map["dark"] = true
		"hedgefonds":
			var at := 120.0
			while at < Game.RUN_LENGTH - 60.0:
				events.append([at, "elite", 1, ""])
				at += ELITE_EVERY
		"zaeh":
			map["hp"] = float(map.get("hp", 1.0)) * 1.4
			map["growth"] = float(map.get("growth", 0.0)) + 0.3
		"berater":
			weights[EnemyTypes.BERATER] = float(weights.get(EnemyTypes.BERATER, 1.0)) * 3.0
		"snacks":
			map["props"] = int(map.get("props", Spawner.PROPS)) * 2
	map["weights"] = weights
	map["events"] = events
	return map


## Eine Runde des Auftrags (noch ohne build): fester Startwert, Karte mit Besonderheit, ohne Upskilling und mit allen
## Waffen (Game.arsenal bleibt „alle“): für alle gleich, auch wer noch nichts beschafft hat.
static func make_game(day: Dictionary, with_hud: bool = true) -> Game:
	var game := Game.new(int(day["seed"]), with_hud, str(day["hero"]), str(day["map"]), Efforts.clean(day["effort"]))
	game.daily = day.duplicate()
	# Über use_map wie jede Karte: Leben, Ebene und Pflichttermin passen dann zusammen
	game.use_map(map_for(day))
	return game


## Datum zum Anzeigen: „Montag, 19.10.“ bzw. „Monday, Oct 19“.
static func date_label(key: String) -> String:
	var parts := key.split("-")
	if parts.size() != 3:
		return key
	var info := Time.get_datetime_dict_from_datetime_string(key + "T12:00:00", true)
	var weekday := Lang.t(WEEKDAYS[int(info.get("weekday", 0)) % 7])
	if Lang.english:
		return "%s, %s %d" % [weekday, MONTHS_EN[clampi(int(parts[1]) - 1, 0, 11)], int(parts[2])]
	if Lang.current == "es" or Lang.current == "pt":
		return "%s, %d/%d" % [weekday, int(parts[2]), int(parts[1])]
	if Lang.cjk():
		return "%d月%d日 %s" % [int(parts[1]), int(parts[2]), weekday]
	return "%s, %d.%d." % [weekday, int(parts[2]), int(parts[1])]


## Das eigene Beste an diesem Tag: {tag, zeit, stufe, erledigt, feierabend}, leer ohne Runde an diesem Tag.
static func best(key: String) -> Dictionary:
	var stored: Variant = Settings.read(SETTING, {})
	if stored is Dictionary and str(stored.get("tag", "")) == key:
		return stored
	return {}


## Eine Runde des Auftrags merken, wenn sie heute die beste war (länger durchgehalten, dann mehr erledigt);
## true, wenn sie es war.
static func remember(key: String, result: Dictionary) -> bool:
	var before := best(key)
	var time := float(result.get("time", 0.0))
	var kills := int(result.get("kills", 0))
	if not before.is_empty():
		var old_time := float(before.get("zeit", 0.0))
		if old_time > time or (is_equal_approx(old_time, time) and int(before.get("erledigt", 0)) >= kills):
			return false
	Settings.write(SETTING, {"tag": key, "zeit": time, "stufe": int(result.get("level", 1)), "erledigt": kills,
		"feierabend": bool(result.get("won", false))})
	return true
