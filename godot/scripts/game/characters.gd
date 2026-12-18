class_name Characters
## Die Spielfiguren mit Bild, Startwaffe und Startwerten. Die Werte gelten zusätzlich zu den
## Gegenständen (Inventory.recompute): hp Leben, move Lauftempo, might Schaden, armor Rüstung,
## recovery Erholung je Sekunde, growth Tokens, magnet Sammelradius, cooldown weniger Abklingzeit,
## duration Wirkdauer, luck Glück, area Fläche (Anteile), amount Geschosse mehr, revivals wie oft die
## Figur wieder aufsteht, offers wie viele Angebote ein Stufenaufstieg mindestens hat; weapon_level ist
## die Stufe der Startwaffe. group: „it“ für die echte IT, „schatten“ für die Schatten-IT (alle anderen, auch die
## geplanten Figuren). cache: Skonto, mehr Token-Cache am Ende der Runde für das
## ganze Team (Game.earned_cache).
##
## Geplante Figuren ("planned": true, Wunsch von chrizz, 27.10.2026: „füge die neuen charactere in die character list
## aber locked. erstelle nur avatare, noch keine waffen. waffen bleiben ein konzept“): Name, Rolle, Gruppe, Text und Bild,
## aber keine Waffe und keine Werte; „idea“ ist nur die geplante Waffe aus docs/ideen.md (nirgends angezeigt). Sie stehen
## gesperrt in der Figurenwahl („Bald“), auch mit „Alles entsperren“, und kommen sonst nirgends vor: Spiel, Koop,
## Tagesauftrag, Zufall, Bots, Enzyklopädie und Erfolge nehmen playable(). get_hero kennt sie nicht (gibt die erste
## Figur), any_hero schon. Spielbar machen: siehe docs/projektwissen.md, „Geplante Figur spielbar machen“. Als erste
## wurde John spielbar (0.21, Risikomatrix), danach Leonie (Namensschild) und Hendrik (Tacker), dann Jule (Laserpointer)
## und Svenja (Haftnotiz-Minen); was nur für die zehn bisherigen gilt, steht in STAFF. Domir (Phishing-Mail, Wunsch von
## chrizz, 03.11.2026) war nie geplant: die erste ganz neue Figur, gleich spielbar, hinten angehängt. Danach Ilse (Daily
## Stand-up, Zweig ilse-ben-rosa, 05.12.2026), Rosa (Deadline) und Ben (Saugroboter, beide ebenda), vorher geplant, auf
## ihrem Platz. Henno (Hype-Train, ebenda, 05.12.2026) ist wie Domir ganz neu: hinten angehängt. Danach Yusuf (Stechuhr),
## Jannik (Abwerben) und Malte (Toner-Spur), Zweig figuren-yjm, 13.12.2026, vorher geplant, auf ihrem Platz. Danach Okan
## (Sprinkleranlage), Greta (Feueralarm) und Mia (Stressball), Zweig figuren-ogm, 13.12.2026, vorher geplant, auf ihrem Platz.
##
## aware: weniger Schaden durch Würfe und Geschosse der Gegner (Game.THROWN; Domir, „Erkennt Angriffe“).
## sprint: so viel schneller unter Player.SPRINT_AT Leben (Player.speed_mult; Rosa, „Endspurt“).
## steady: so viel weniger gebremst von Meetings und Gelände (Player._drag, Anteil der Bremse; Ben, „Ortskundig“).
## slowmode: Ein Treffer kostet beim Hype-Train erst nach so viel längerer Pause wieder einen Waggon (Hypetrain.derail_lock;
## Henno, „Slow-Mode“).

## Frühere Kennungen umbenannter Figuren und die neue: Gespeicherte Erfolge und die zuletzt gewählte
## Figur gelten damit weiter (für die Bestenliste steht dasselbe in FIGUR_UMBENANNT von
## deploy/bestenliste.php).
## Anzeigenamen der Gruppen (in der Figurenwahl in der Tafel, durch Lang.t)
## chrizz, 27.10.2026: Consulting IT und Ehren-IT sind aufgelöst, alle außer der echten IT gehören zur Schatten-IT.
const GROUP_NAMES := {"it": "Die echte IT", "schatten": "Die Schatten-IT"}
const RENAMED := {"markus": "marius", "fran": "frank", "nicolas": "niklas", "annika": "anouk", "tobi": "timo",
	"max": "mats", "noemi": "naomi", "jana": "dana"}
## Die zehn Figuren bis 0.20 (die „Stammbelegschaft“). An sie bleiben gebunden (chrizz, 28.10.2026: später spielbar
## gewordene wie John, Leonie, Hendrik, Jule und Svenja zählen dort nicht, nichts wird leichter oder schwerer): die Erfolge „mit allen zehn Figuren“ (Die
## ganze Abteilung, Führungsteam, Vorstand) und Hausmarke (Achievements), der Tagesauftrag der Tage vor Daily.HERO_SINCE
## und die Bots mit --figur alle (tools/bots.gd, so bleiben Grundmessung und Regressionssatz vergleichbar).
const STAFF := ["marius", "frank", "chris", "niklas", "anouk", "timo", "mats", "naomi", "dana", "ricarda"]

const LIST := [
	{"id": "marius", "name": "Marius", "role": "IT-Admin", "group": "it", "weapon": "lan_kabel", "weapon_level": 2,
		"hp": 100.0, "move": 1.0, "might": 0.1,
		"perks": ["+10 % Schaden", "Kabel peitscht nach vorn und hinten"],
		"text": "Allrounder mit Vokuhila und schneller Brille. Haut mit dem LAN-Kabel drauf."},
	{"id": "frank", "name": "Frank", "role": "Rechenzentrum", "group": "it", "weapon": "firewall",
		"hp": 120.0, "move": 0.9, "armor": 1.0,
		"perks": ["+1 Rüstung"],
		"text": "Kräftig und gemütlich. Lässt die Finance Bros an seiner Firewall verbrennen."},
	{"id": "chris", "name": "Chris", "role": "Team Lead", "group": "it", "weapon": "ping",
		"hp": 90.0, "move": 1.15, "growth": 0.2, "magnet": 0.25,
		"perks": ["+20 % Tokens", "+25 % Sammelradius"],
		"text": "Lang, schnell und führt ein Team, hält aber wenig aus."},
	{"id": "niklas", "name": "Niklas", "role": "Head of IT", "group": "it", "weapon": "zwangsupdate",
		"hp": 100.0, "move": 0.95, "amount": 1, "might": -0.3,
		"perks": ["+1 Geschoss für alle Waffen", "−30 % Schaden"],
		"text": "Der Chef von Chris. Ordnet Zwangsupdates an und delegiert: Jede Waffe feuert eins mehr."},
	{"id": "anouk", "name": "Anouk", "role": "Sysadmin", "group": "it", "weapon": "disketten", "weapon_level": 2,
		"hp": 130.0, "move": 1.0, "cooldown": 0.1, "duration": 0.2,
		"perks": ["−10 % Abklingzeit", "+20 % Wirkdauer", "Zwei Disketten von Anfang an"],
		"text": "Hält Ordnung: sortierte Backups, beschriftete Kabel, schnellere Abläufe."},
	{"id": "timo", "name": "Timo", "role": "Berater mit IT-Skills", "group": "schatten", "weapon": "shell_skript",
		"hp": 95.0, "move": 1.05, "offers": 4, "might": 0.45,
		"perks": ["Immer vier Angebote beim Aufstieg", "+45 % Schaden"],
		"text": "Berät gut und kann das meiste selbst: Sein Shell-Skript springt von Finance Bro zu Finance Bro."},
	{"id": "mats", "name": "Mats", "role": "Berater, Muskelprotz", "group": "schatten", "weapon": "aktenordner",
		"hp": 115.0, "move": 0.88,
		"perks": ["Langsamer, aber zäh"],
		"text": "Stemmt Aktenordner wie andere Kaffeetassen. Was er trifft, fliegt weit."},
	{"id": "naomi", "name": "Naomi", "role": "Executive Assistant", "group": "schatten", "weapon": "kaffeetasse",
		"hp": 100.0, "move": 1.1, "luck": 0.2, "area": 0.1,
		"perks": ["+20 % Glück", "+10 % Fläche"],
		"text": "Hat jeden Termin im Griff und wirft Kaffee, statt ihn zu servieren."},
	{"id": "dana", "name": "Dana", "role": "HR", "group": "schatten", "weapon": "bluescreen",
		"hp": 100.0, "move": 1.05, "revivals": 1,
		"perks": ["Wird einmal wieder eingestellt"],
		"text": "Aus der Personalabteilung. Verteilt Bluescreens wie Abmahnungen und steht einmal wieder auf."},
	# Neue Figuren immer hinten anhängen: Die Steam-Bestenliste speichert die Figur als Platz in dieser Liste
	{"id": "ricarda", "name": "Ricarda", "role": "Accounting", "group": "schatten", "weapon": "abschreibung",
		"hp": 95.0, "move": 1.0, "duration": 0.2, "cache": 0.15,
		"perks": ["+20 % Wirkdauer", "Skonto: +15 % Token-Cache"],
		"text": "Aus dem Accounting und kennt die Finance Bros von innen. Schreibt sie ab, linear und gründlich, und handelt fürs ganze Team Skonto heraus."},	# Geplante Figuren (noch nicht spielbar, siehe oben): Bild und Text, Waffe nur als Idee. Ebenfalls hinten anhängen
	# und nie umsortieren, die Steam-Bestenliste speichert die Figur als Platz in dieser Liste.
	# Spielbar nach Leonie und Hendrik (vorher geplant), Platz in der Liste unverändert: flink, behält den Überblick (weiter
	# Strahl)
	{"id": "jule", "name": "Jule", "role": "Projektmanagerin", "group": "schatten", "weapon": "laserpointer",
		"hp": 100.0, "move": 1.1, "area": 0.1,
		"perks": ["+10 % Fläche", "+10 % Lauftempo"],
		"text": "Hat jeden Meilenstein im Blick und zeigt mit dem Laserpointer, wo es langgeht."},
	# Spielbar nach Ilse und Rosa (vorher geplant), Platz in der Liste unverändert: robust, kennt jeden Weg im Haus
	{"id": "ben", "name": "Ben", "role": "Facility-Manager", "group": "schatten", "weapon": "saugroboter",
		"hp": 130.0, "move": 0.95, "steady": 0.5,
		"perks": ["Ortskundig: Meetings und Gelände bremsen nur halb so stark"],
		"text": "Kennt jeden Schlüssel und jeden Kabelschacht im Haus. Ohne ihn bleibt das Licht aus."},
	# Spielbar seit dem Update nach 0.22 (vorher geplant), Platz in der Liste unverändert: flink, lernt schnell, hält wenig aus
	{"id": "leonie", "name": "Leonie", "role": "Werkstudentin", "group": "schatten", "weapon": "namensschild",
		"hp": 90.0, "move": 1.1, "growth": 0.15,
		"perks": ["+15 % Tokens", "+10 % Lauftempo"],
		"text": "Zwanzig Stunden die Woche, hundert Prozent Einsatz. Ihr Namensschild kennt jede Tür."},
	# Spielbar nach Malte (vorher geplant, Zweig figuren-ogm), Platz in der Liste unverändert: zäh im Blaumann (Rüstung) und
	# mit größerem Regenkreis, dafür etwas langsamer
	{"id": "okan", "name": "Okan", "role": "Haustechnik", "group": "schatten", "weapon": "sprinkleranlage",
		"hp": 110.0, "move": 0.95, "armor": 1.0, "area": 0.1,
		"perks": ["Blaumann: +1 Rüstung", "+10 % Fläche"],
		"text": "Repariert alles, was tropft, brummt oder klemmt, und weiß, wo die Sprinkler sitzen."},
	# Ebenso, nach Okan (nicht die Praktikantin Greta, die Spukgestalt der Fabrik: eigene Liste Interns): Ersthelferin
	# (Erholung) mit Warnweste (Rüstung)
	{"id": "greta", "name": "Greta", "role": "Sicherheitsbeauftragte", "group": "schatten", "weapon": "feueralarm",
		"hp": 100.0, "move": 1.0, "recovery": 0.25, "armor": 1.0,
		"perks": ["Ersthelferin: +0,25 Gesundheit je Sekunde", "Warnweste: +1 Rüstung"],
		"text": "Probt den Feueralarm öfter als nötig. Wenn sie ruft, räumt sich das Büro von selbst."},
	# Spielbar nach Henno (vorher geplant, Zweig figuren-yjm), Platz in der Liste unverändert: pünktlich (Wirkdauer, länger
	# eingefroren) und mit Glück beim Abrechnen
	{"id": "yusuf", "name": "Yusuf", "role": "Controller", "group": "schatten", "weapon": "stechuhr",
		"hp": 100.0, "move": 1.0, "duration": 0.15, "luck": 0.1,
		"perks": ["Pünktlich: +15 % Wirkdauer", "+10 % Glück"],
		"text": "Zählt jede Minute und jede Überstunde. An seiner Stechuhr kommt keiner vorbei."},
	# Ebenso, nach Greta: flink, und was in ihrer Reichweite liegt, sammelt sie ein
	{"id": "mia", "name": "Mia", "role": "Social Media", "group": "schatten", "weapon": "stressball",
		"hp": 90.0, "move": 1.1, "magnet": 0.25,
		"perks": ["Reichweite: +25 % Sammelradius", "+10 % Lauftempo"], "text": "Postet schneller, als die Finance Bros löschen können. Ihr Stressball ist längst viral."},
	# Ebenso, mit Leonie: zäh und gemütlich, geht nahe heran, und die Hauspost findet er überall
	{"id": "hendrik", "name": "Hendrik", "role": "Poststelle", "group": "schatten", "weapon": "tacker",
		"hp": 110.0, "move": 0.95, "armor": 1.0, "magnet": 0.25,
		"perks": ["+1 Rüstung", "+25 % Sammelradius"],
		"text": "Seit dreißig Jahren im Haus und hat schon jede Umlaufmappe getackert."},
	# Ebenso, mit Jule: hält das Büro zusammen, ihre Zettel kleben länger, und sie findet alles wieder
	{"id": "svenja", "name": "Svenja", "role": "Office-Managerin", "group": "schatten", "weapon": "haftnotizen",
		"hp": 105.0, "move": 1.0, "duration": 0.2, "magnet": 0.25,
		"perks": ["+20 % Wirkdauer", "+25 % Sammelradius"],
		"text": "Hält das Büro zusammen, mit Haftnotizen an jeder Ecke. Wer drauftritt, merkt es."},
	{"id": "kemal", "name": "Kemal", "role": "Data Analyst", "group": "schatten", "planned": true, "idea": "Formel runterziehen",
		"perks": [], "text": "Zieht Formeln schneller herunter, als andere scrollen. Sieht Muster, wo andere nur Zahlen sehen."},
	{"id": "paula", "name": "Paula", "role": "Vertrieb", "group": "schatten", "planned": true, "idea": "Megafon",
		"perks": [], "text": "Lauter als jeder Pitch und immer kurz vor dem Abschluss. Ihr Megafon hört man bis in die Chefetage."},
	{"id": "lars", "name": "Lars", "role": "Teamassistent", "group": "schatten", "planned": true, "idea": "Bürostuhl",
		"perks": [], "text": "Organisiert Termine, Räume und Rollwagen. Rollt schneller durch den Flur als jeder Bote."},
	# Spielbar nach Domir (vorher geplant), Platz in der Liste unverändert: hält die Timebox (Abklingzeit) und bleibt gelassen
	{"id": "ilse", "name": "Ilse", "role": "Agile Coach", "group": "schatten", "weapon": "standup",
		"hp": 100.0, "move": 1.0, "cooldown": 0.1, "recovery": 0.2,
		"perks": ["Timeboxing: −10 % Abklingzeit", "Achtsam: +0,2 Leben je Sekunde"],
		"text": "Moderiert das Daily, auch wenn keiner will. Nach fünfzehn Minuten ist Schluss, mit Knall."},
	# Ebenso, mit Yusuf: flink und gut vernetzt (mehr Tokens), hält aber wenig aus
	{"id": "jannik", "name": "Jannik", "role": "Headhunter", "group": "schatten", "weapon": "abwerben",
		"hp": 95.0, "move": 1.1, "growth": 0.1,
		"perks": ["Netzwerker: +10 % Tokens", "+10 % Lauftempo"],
		"text": "Ruft dreimal am Tag an und hat für jeden ein besseres Angebot, sogar für Finance Bros."},
	{"id": "deniz", "name": "Deniz", "role": "Pressestelle", "group": "schatten", "planned": true, "idea": "Out-of-Office-Schild",
		"perks": [], "text": "Hat für alles eine Stellungnahme und für den Rest ein Abwesenheitsschild."},
	{"id": "fiona", "name": "Fiona", "role": "Einkauf", "group": "schatten", "planned": true, "idea": "Firmenkreditkarte",
		"perks": [], "text": "Verhandelt hart und zahlt mit der Firmenkarte. Je mehr Tokens, desto größer das Budget."},
	{"id": "tobias", "name": "Tobias", "role": "Schulungsleiter", "group": "schatten", "planned": true, "idea": "Teleskop-Zeigestock",
		"perks": [], "text": "Hält jede Schulung, ob Brandschutz oder Datenschutz, mit Zeigestock und vielen Folien."},
	{"id": "elif", "name": "Elif", "role": "Logistik", "group": "schatten", "planned": true, "idea": "Lieferdrohne",
		"perks": [], "text": "Weiß immer, wo ein Paket gerade ist. Ihre Lieferungen kommen pünktlich, auch von oben."},
	# Ebenso, mit Yusuf: Großformat (breitere Spur), langsamer, aber zäh
	{"id": "malte", "name": "Malte", "role": "Druckerbeauftragter", "group": "schatten", "weapon": "tonerspur",
		"hp": 115.0, "move": 0.95, "area": 0.15,
		"perks": ["Großformat: +15 % Fläche", "Langsamer, aber zäh"],
		"text": "Der Einzige, der mit dem Drucker im dritten Stock reden kann. Hinterlässt überall Tonerspuren."},
	# Spielbar nach Ilse (vorher geplant), Platz in der Liste unverändert: wenig Leben (Risiko-Waffe), Endspurt unter 30 %
	{"id": "rosa", "name": "Rosa", "role": "Product Owner", "group": "schatten", "weapon": "deadline",
		"hp": 95.0, "move": 1.0, "sprint": 0.15,
		"perks": ["Endspurt: +15 % Lauftempo unter 30 % Leben"],
		"text": "Priorisiert das Backlog und hält jede Deadline. Je enger es wird, desto besser wird sie."},
	# Seit 0.21 spielbar (vorher geplant): Platz in der Liste bleibt, wie bei allen anderen
	{"id": "john", "name": "John", "role": "Cybersecurity-Berater", "group": "schatten", "weapon": "risikomatrix",
		"hp": 100.0, "move": 1.0, "recovery": 0.3, "luck": 0.1,
		"perks": ["+0,3 Leben je Sekunde", "+10 % Glück"],
		"text": "Findet in jedem System eine Lücke und in jedem Meeting ein rotes Feld. Lächelt trotzdem."},
	# Ganz neu (Wunsch von chrizz, 03.11.2026), nie geplant, gleich spielbar: Ruderer-Kreuz, blond mit Bart, erkennt
	# Angriffe, bevor sie einschlagen
	{"id": "domir", "name": "Domir", "role": "Information Security Consultant", "group": "schatten", "weapon": "phishing",
		"hp": 95.0, "move": 1.05, "aware": 0.15,
		"perks": ["Erkennt Angriffe: −15 % Schaden durch Würfe", "+5 % Lauftempo"],
		"text": "Rudert morgens, prüft tagsüber Absender und schickt den Finance Bros Mails, auf die sie besser nicht klicken sollten."},
	# Ganz neu wie Domir (chrizz, 05.12.2026), gleich spielbar, hinten angehängt: Headset mit Mikro, Hoodie, Ringlicht; sein
	# Chat moderiert mit (Slow-Mode)
	{"id": "henno", "name": "Henno", "role": "Streamer", "group": "schatten", "weapon": "hypetrain",
		"hp": 110.0, "move": 1.05, "slowmode": 1.0,
		"perks": ["Slow-Mode: Treffer kosten höchstens alle 2 s einen Waggon", "+5 % Lauftempo"],
		"text": "Streamt den ganzen Arbeitstag live, mit Ringlicht und Headset. Sein Chat feiert jeden Erledigten und koppelt Waggons an den Hype-Train."},
]


## Spielbare Figur zu einer Kennung (auch alten, RENAMED); unbekannte und geplante geben die erste Figur.
static func get_hero(id: String) -> Dictionary:
	var hero := any_hero(id)
	return LIST[0] if hero.get("planned", false) else hero


## Figur zu einer Kennung, auch geplante (Figurenwahl); unbekannte geben die erste Figur.
static func any_hero(id: String) -> Dictionary:
	id = RENAMED.get(id, id)
	for hero in LIST:
		if hero["id"] == id:
			return hero
	return LIST[0]


## Noch nicht spielbar ("planned": true)?
static func is_planned(id: String) -> bool:
	id = RENAMED.get(id, id)
	for hero in LIST:
		if hero["id"] == id:
			return hero.get("planned", false)
	return false


## Die spielbaren Figuren in der Reihenfolge von LIST: für Spiel, Koop, Tagesauftrag, Zufall, Bots, Enzyklopädie und
## Erfolge. LIST selbst nur, wo der Platz zählt (Steam-Bestenliste) oder wo auch die geplanten hingehören (Figurenwahl).
static func playable() -> Array:
	return LIST.filter(func(hero: Dictionary) -> bool: return not hero.get("planned", false))


## Die geplanten Figuren in der Reihenfolge von LIST.
static func planned() -> Array:
	return LIST.filter(func(hero: Dictionary) -> bool: return hero.get("planned", false))


static func texture(id: String) -> Texture2D:
	match RENAMED.get(id, id):
		"frank":
			return Art.FRANK
		"chris":
			return Art.CHRIS
		"niklas":
			return Art.NIKLAS
		"anouk":
			return Art.ANOUK
		"timo":
			return Art.TIMO
		"mats":
			return Art.MATS
		"naomi":
			return Art.NAOMI
		"dana":
			return Art.DANA
		"ricarda":
			return Art.RICARDA
	if Art.PLANNED_HEROES.has(id):
		return Art.PLANNED_HEROES[id]
	return Art.MARIUS


## Spielbare Figuren einer Gruppe: „it“, „consulting“ oder „ehren“ (die geplanten Gruppen sind noch leer).
static func group(name: String) -> Array:
	return playable().filter(func(hero: Dictionary) -> bool: return hero["group"] == name)
