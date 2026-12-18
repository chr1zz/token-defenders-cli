class_name Items
## Alle Waffen, Entwicklungen und Gegenstände mit Namen, Bildzeichen und Text. Die Werte je Stufe
## stehen bei den Waffen selbst (scripts/weapons), die Wirkung der Gegenstände in Inventory.

const WEAPON_SLOTS := 6
const PASSIVE_SLOTS := 6

## partner: Gegenstand, mit dem die Waffe auf höchster Stufe im Aktenkoffer zur evolution wird
const WEAPONS := {
	"lan_kabel": {"name": "LAN-Kabel", "text": "Peitscht waagerecht in Blickrichtung.", "partner": "ergo_stuhl", "evolution": "glasfaser"},
	"funkmaus": {"name": "Funkmaus", "text": "Wirft Mäuse in Laufrichtung.", "partner": "mate", "evolution": "gaming_maus"},
	"ping": {"name": "Ping", "text": "Schickt Pakete an den nächsten Finance Bro.", "partner": "tastatur", "evolution": "ddos"},
	"firewall": {"name": "Firewall", "text": "Brennt alles in deiner Nähe an.", "partner": "kaffeemaschine", "evolution": "zero_trust"},
	"disketten": {"name": "Disketten", "text": "Kreisen eine Weile um dich.", "partner": "uptime", "evolution": "cloud_backup"},
	"kaffeetasse": {"name": "Kaffeetasse", "text": "Fliegt im Bogen, trifft hart und mehrfach.", "partner": "ram", "evolution": "koffeinschock"},
	"bluescreen": {"name": "Bluescreen", "text": "Schlägt bei zufälligen Gegnern ein.", "partner": "zweiter_monitor", "evolution": "kernel_panic"},
	"zwangsupdate": {"name": "Zwangsupdate", "text": "Zonen, in denen Gegner neu starten.", "partner": "wlan_repeater", "evolution": "patchday"},
	"shell_skript": {"name": "Shell-Skript", "text": "Springt von Finance Bro zu Finance Bro.", "partner": "prompt", "evolution": "ki_agent"},
	"aktenordner": {"name": "Aktenordner", "text": "Auf den Boden geknallt: Die Druckwelle schleudert alle weg.", "partner": "admin_rechte", "evolution": "gutachten"},
	"abschreibung": {"name": "Abschreibung", "text": "Schreibt die nächsten Finance Bros ab: Sie verlieren eine Weile im Takt Leben, auch einen Teil ihres Werts.", "partner": "kopfhoerer", "evolution": "sonderabschreibung"},
	# Später dazugekommen (LATE_WEAPONS): Johns Startwaffe, für alle anderen nur gekauft im Pool
	"risikomatrix": {"name": "Risikomatrix", "text": "Raster aus 3 × 3 Feldern um dich: Rot trifft hart, Gelb bremst, Grün ist akzeptiertes Risiko. Wo viele stehen, wird es eher rot.", "partner": "ram", "evolution": "heatmap"},
	# Ebenso (LATE_WEAPONS): Leonies und Hendriks Startwaffen, die Figuren nach John
	"namensschild": {"name": "Namensschild", "text": "Fliegt zur dichtesten Gruppe und kommt zu dir zurück, trifft auf beiden Wegen.", "partner": "uptime", "evolution": "generalschluessel"},
	"tacker": {"name": "Tacker", "text": "Streut Heftklammern im Kegel auf die Nächsten, aus der Nähe am stärksten.", "partner": "admin_rechte", "evolution": "elektrotacker"},
	# Ebenso (LATE_WEAPONS): Jules und Svenjas Startwaffen, die Figuren nach Leonie und Hendrik
	"laserpointer": {"name": "Laserpointer", "text": "Dauerstrahl in Blickrichtung, dreht langsam mit und brennt die Ersten auf seinem Weg.", "partner": "zweiter_monitor", "evolution": "praesentationsmodus"},
	"haftnotizen": {"name": "Haftnotiz-Minen", "text": "Klebt Haftnotizen auf den Boden. Wer drauftritt, löst einen Knall aus.", "partner": "prompt", "evolution": "kanban_board"},
	# Ebenso (LATE_WEAPONS): Domirs Startwaffe, die erste ganz neue Figur (nicht aus der Liste der geplanten)
	"phishing": {"name": "Phishing-Mail", "text": "Wirft leuchtende Umschläge vor die Horde. Wer klickt, ist kompromittiert und nimmt mehr Schaden aus allen Quellen.", "partner": "admin_rechte", "evolution": "zero_day"},
	# Ebenso (LATE_WEAPONS): Ilses Startwaffe (vorher geplant), Sog-Feld mit Knall
	"standup": {"name": "Daily Stand-up", "text": "Ruft die dichteste Gruppe in einen Kreis: Der Sog zieht sie zusammen, nach drei Sekunden knallt es.", "partner": "ram", "evolution": "retro"},
	# Ebenso (LATE_WEAPONS): Rosas Startwaffe (vorher geplant), Risiko-Waffe: je weniger Leben, desto öfter und härter
	"deadline": {"name": "Deadline", "text": "Ein Countdown läuft über dir ab, dann schlägt eine Schockwelle rundherum ein. Je weniger Leben, desto schneller und härter.", "partner": "kopfhoerer", "evolution": "crunch"},
	# Ebenso (LATE_WEAPONS): Bens Startwaffe (vorher geplant), der erste Begleiter, der selbst kämpft
	"saugroboter": {"name": "Saugroboter", "text": "Fährt von selbst zur nächsten Gruppe, rammt alles auf dem Weg und saugt liegende Tokens für dich ein.", "partner": "wlan_repeater", "evolution": "saugflotte"},
	# Ebenso (LATE_WEAPONS): Hennos Startwaffe (ganz neu wie Domir), Waggons auf dem eigenen Laufweg, wachsen mit dem Hype
	"hypetrain": {"name": "Hype-Train", "text": "Waggons folgen deinem Laufweg und rammen alles. Erledigte bringen Hype für neue Waggons, Treffer kosten welche.", "partner": "tastatur", "evolution": "raid"},
	# Ebenso (LATE_WEAPONS): Yusufs Startwaffe (vorher geplant), Kegel nach vorn, der einfriert
	"stechuhr": {"name": "Stechuhr", "text": "Stempelt einen Kegel nach vorn: Wer drinsteht, friert kurz ein. Bosse nur ganz kurz.", "partner": "tastatur", "evolution": "kernarbeitszeit"},
	# Ebenso (LATE_WEAPONS): Janniks Startwaffe (vorher geplant), Visitenkarten werben gewöhnliche Finance Bros ab
	"abwerben": {"name": "Abwerben", "text": "Wirft Visitenkarten: Wen eine trifft, der kämpft 8 Sekunden für dich. Nie Elite oder Bosse.", "partner": "quietscheente", "evolution": "uebernahme"},
	# Ebenso (LATE_WEAPONS): Maltes Startwaffe (vorher geplant), brennende Spur auf dem Laufweg
	"tonerspur": {"name": "Toner-Spur", "text": "Hinter dir bleibt eine Spur aus heißem Toner liegen, die jeden brennt, der darauf tritt.", "partner": "mate", "evolution": "endlosdruck"},
	# Ebenso (LATE_WEAPONS): Okans Startwaffe (vorher geplant), Sprinkler im Raster unter der Decke über der dichtesten Gruppe
	"feueralarm": {"name": "Feueralarm", "text": "Selten, aber über den ganzen Bildschirm: Ein Alarmring trifft alle, gewöhnliche Finance Bros fliehen. Bosse nehmen wenig.", "partner": "kaffeemaschine", "evolution": "evakuierung"},
	"stressball": {"name": "Stressball", "text": "Prallt von den Rändern des Bilds ab und fliegt lange, mitten durch alle hindurch.", "partner": "quietscheente", "evolution": "viral"},
	"sprinkleranlage": {"name": "Sprinkleranlage", "text": "Öffnet Sprinkler über den dichtesten Gruppen: Wer im Regen steht, nimmt Schaden und wird langsamer.", "partner": "ram", "evolution": "loeschuebung"},
	# Geheim (SECRET): Beute des CEO in Leather Jacket, bis dahin überall nur „???“, nie im Pool „alle“ (Skills.in_arsenal)
	"grafikkarte": {"name": "Die Grafikkarte", "text": "Raytracing: Lichtstrahlen prallen von Hindernissen ab und treffen jeden auf dem Weg, mit jedem Abprall härter.", "partner": "ram", "evolution": "supercluster", "secret": true},
}
## Geheime Waffen und ihre Entwicklungen: zählen nicht für die Erfolge der Entwicklungen (EVO_ALL bleibt bei elf), sind nur
## gekauft im Pool und vor ihrer Bedingung überall „???“
const SECRET := ["grafikkarte"]
const SECRET_EVOLUTIONS := ["supercluster"]
## Waffen später spielbar gewordener Figuren (seit 0.21 Johns Risikomatrix, nach ihm Leonies Namensschild und Hendriks
## Tacker, danach Jules Laserpointer und Svenjas Haftnotiz-Minen, dann Domirs Phishing-Mail, Ilses Daily Stand-up, Rosas Deadline, Bens Saugroboter und Hennos Hype-Train, zuletzt Yusufs Stechuhr, Janniks Abwerben und Maltes Toner-Spur, danach Okans Sprinkleranlage, Gretas Feueralarm und Mias Stressball) und ihre Entwicklungen: Startwaffe ihrer Figur, für alle anderen erst gekauft (Beschaffung) im Pool, auch nicht
## in „alle“ (Skills.in_arsenal: Tests, Bots, Abstimmung
## und Tagesauftrag würfeln für die anderen Figuren so wie vorher, der Regressionssatz bleibt gleich); ihre Entwicklungen
## zählen nicht für „Digitale Transformation“ (regular_evolutions, bleibt bei elf) und haben keinen eigenen Erfolg.
const LATE_WEAPONS := ["risikomatrix", "namensschild", "tacker", "laserpointer", "haftnotizen", "phishing", "standup",
	"deadline", "saugroboter", "hypetrain", "stechuhr", "abwerben", "tonerspur",
	"sprinkleranlage", "feueralarm", "stressball"]
const LATE_EVOLUTIONS := ["heatmap", "generalschluessel", "elektrotacker", "praesentationsmodus", "kanban_board", "zero_day",
	"retro", "crunch", "saugflotte", "raid", "kernarbeitszeit", "uebernahme", "endlosdruck",
	"loeschuebung", "evakuierung", "viral"]

const EVOLUTIONS := {
	"glasfaser": {"name": "Glasfaser", "from": "lan_kabel", "text": "Peitscht mit Licht, heilt bei Treffern."},
	"gaming_maus": {"name": "Gaming-Maus", "from": "funkmaus", "text": "RGB-Dauerfeuer ohne Pause."},
	"ddos": {"name": "DDoS", "from": "ping", "text": "Pingt pausenlos alles in der Nähe."},
	"zero_trust": {"name": "Zero Trust", "from": "firewall", "text": "Riesig, heftig, jeder Treffer heilt."},
	"cloud_backup": {"name": "Cloud-Backup", "from": "disketten", "text": "Wolken kreisen ohne Unterlass."},
	"koffeinschock": {"name": "Koffeinschock", "from": "kaffeetasse", "text": "Kannen kreisen spiralförmig hinaus."},
	"kernel_panic": {"name": "Kernel Panic", "from": "bluescreen", "text": "Doppelter Einschlag, größer, gnadenlos."},
	"patchday": {"name": "Patchday", "from": "zwangsupdate", "text": "Zonen folgen dir und wachsen."},
	"ki_agent": {"name": "KI-Agent", "from": "shell_skript", "text": "Arbeitet die ganze Liste ab: springt weiter und trifft jeden zweimal."},
	"gutachten": {"name": "Gutachten", "from": "aktenordner", "text": "300 Seiten, beidseitig: zwei Druckwellen kurz nacheinander."},
	"sonderabschreibung": {"name": "Sonderabschreibung", "from": "abschreibung", "text": "Mehr, höher, länger, und wer fast nichts mehr wert ist, ist sofort weg (keine Elite, kein Boss)."},
	"heatmap": {"name": "Heatmap", "from": "risikomatrix", "text": "5 × 5 Felder, alle rot: Je mehr in einem Feld stehen, desto heißer glüht es und desto härter trifft es."},
	"generalschluessel": {"name": "Generalschlüssel", "from": "namensschild", "text": "Ein ganzer Schlüsselbund: alle Schlüssel auf einmal im weiten Fächer, hin und zurück."},
	"elektrotacker": {"name": "Elektrotacker", "from": "tacker", "text": "Unter Strom: Die Klammern schlagen durch und treffen mehrere hintereinander."},
	"praesentationsmodus": {"name": "Präsentationsmodus", "from": "laserpointer", "text": "Drei Strahlen im weiten Fächer, länger und heißer."},
	"kanban_board": {"name": "Kanban-Board", "from": "haftnotizen", "text": "Notizen in Reihen, und knallt eine, gehen die Nachbarn mit: Kettenreaktion."},
	"zero_day": {"name": "Zero Day", "from": "phishing", "text": "Alles um dich herum ist kompromittiert, und fällt einer, springt die Markierung auf die Nachbarn über."},
	"retro": {"name": "Retro", "from": "standup", "text": "Zwei Kreise auf einmal, und je mehr drinstehen, desto größer der Knall."},
	"crunch": {"name": "Crunch", "from": "deadline", "text": "Härtere Wellen, und unter 30 % Leben Dauerfeuer, Bosse inbegriffen."},
	"saugflotte": {"name": "Saugflotte", "from": "saugroboter", "text": "Drei Roboter auf einmal, schneller, größer und härter."},
	"kernarbeitszeit": {"name": "Kernarbeitszeit", "from": "stechuhr", "text": "Weiter und öfter, und Eingefrorene nehmen doppelten Schaden aus jeder Quelle."},
	"uebernahme": {"name": "Übernahme", "from": "abwerben", "text": "Mehr Karten, mehr Abgeworbene, und sie bleiben bis zu ihrem Ende."},
	"endlosdruck": {"name": "Endlosdruck", "from": "tonerspur", "text": "Längere, breitere Spur auf Endlospapier, und wer darauf steht, wird langsamer."},
	"loeschuebung": {"name": "Löschübung", "from": "sprinkleranlage", "text": "Ganze Räume auf einmal: Neun Sprinkler im Block regnen zugleich."},
	"viral": {"name": "Viral", "from": "stressball", "text": "Teilt sich bei jedem Abprall, bis das Bild voller Bälle ist."},
	"evakuierung": {"name": "Evakuierung", "from": "feueralarm", "text": "Öfter und härter, und wo der Alarm losging, heilt ein Sammelplatz das Team."},
	"raid": {"name": "Raid", "from": "hypetrain", "text": "Längerer, härterer Zug, und immer wieder stürmen Zuschauer-Emotes angekündigt quer über den Bildschirm."},
	"supercluster": {"name": "Supercluster", "from": "grafikkarte", "text": "Jeder Strahl teilt sich bei jedem Abprall in zwei."},
}

## Fusionen: Zwei Waffen auf höchster Stufe (entwickelt zählt auch) verschmelzen im Aktenkoffer zu einer.
## Beide laufen in einem Platz weiter, stärker (Weapon.FUSION_DAMAGE, FUSION_COOLDOWN), der zweite Platz
## wird frei. Jede Waffe hat höchstens einen Partner.
const FUSIONS := {
	"kabelsalat": {"name": "Kabelsalat", "from": ["lan_kabel", "funkmaus"], "text": "Kabel und Mäuse in einem Knäuel: beide treffen härter und schneller."},
	"honeypot": {"name": "Honeypot", "from": ["ping", "firewall"], "text": "Lockt sie mit Pings an und röstet sie in der Firewall."},
	"cronjob": {"name": "Cronjob", "from": ["shell_skript", "zwangsupdate"], "text": "Das Skript läuft nach Plan, die Updates auch: beide stärker."},
	"aktenvernichter": {"name": "Aktenvernichter", "from": ["aktenordner", "disketten"], "text": "Ordner und Disketten: Alles muss weg."},
	"wasserschaden": {"name": "Wasserschaden", "from": ["kaffeetasse", "bluescreen"], "text": "Kaffee über die Tastatur, Bluescreen inklusive."},
}

## Büro-Sets: Hat eine Figur alle drei Gegenstände eines Sets (Stufe egal), gilt der Bonus zusätzlich.
## Jeder Gegenstand gehört zu genau einem Set.
const SETS := {
	"homeoffice": {"name": "Homeoffice", "parts": ["ergo_stuhl", "mate", "kopfhoerer"], "text": "+0,5 Erholung je Sekunde, +1 Rüstung",
		"bonus": {"recovery": 0.5, "armor": 1.0}},
	"battlestation": {"name": "Battlestation", "parts": ["tastatur", "zweiter_monitor", "ram"], "text": "−10 % Abklingzeit, +10 % Fläche",
		"bonus": {"cooldown": 0.1, "area": 0.1}},
	"rubber_duck": {"name": "Rubber-Duck-Debugging", "parts": ["quietscheente", "prompt", "kaffeemaschine"], "text": "+20 % Tokens, +20 % Glück",
		"bonus": {"growth": 0.2, "luck": 0.2}},
	"root": {"name": "Root-Rechte", "parts": ["admin_rechte", "uptime", "wlan_repeater"], "text": "+15 % Schaden, +15 % Wirkdauer",
		"bonus": {"might": 0.15, "duration": 0.15}},
}

## stat: Wert von Marius, per: Änderung je Stufe
const PASSIVES := {
	"admin_rechte": {"name": "Admin-Rechte", "text": "+10 % Schaden", "max": 5},
	"tastatur": {"name": "Mech. Tastatur", "text": "−8 % Abklingzeit", "max": 5},
	"zweiter_monitor": {"name": "Zweiter Monitor", "text": "+1 Geschoss für alle Waffen", "max": 2},
	"ram": {"name": "RAM-Upgrade", "text": "+10 % Fläche", "max": 5},
	"mate": {"name": "Mate", "text": "+10 % Lauftempo", "max": 5},
	"kopfhoerer": {"name": "Noise-Cancelling", "text": "+1 Rüstung", "max": 5},
	"ergo_stuhl": {"name": "Ergo-Stuhl", "text": "+20 % max. Leben", "max": 5},
	"kaffeemaschine": {"name": "Kaffeemaschine", "text": "+0,2 Leben je Sekunde", "max": 5},
	"wlan_repeater": {"name": "WLAN-Repeater", "text": "+25 % Sammelradius", "max": 5},
	"quietscheente": {"name": "Quietscheente", "text": "+10 % Glück", "max": 5},
	"prompt": {"name": "Prompt-Engineering", "text": "+8 % Tokens", "max": 5},
	"uptime": {"name": "Uptime", "text": "+10 % Wirkdauer", "max": 5},
	# Geheim (SECRET_PASSIVES): Beute des Yacht-Investors, bis dahin überall nur „???“; danach im Pool echter Runden
	# (Game.offshore_open), nie im Pool „alle“ (Tests, Bots, Tagesauftrag). Macht nicht stärker, gehört zu keinem Set
	"offshore": {"name": "Offshore-Konto", "text": "Zinseszins: Je länger die Runde läuft, desto mehr Token-Cache am Ende (höchstens 150). Sonst nichts.", "max": 1, "secret": true},
}
## Geheime Gegenstände: kein Set, kein Partner, nur in echten Runden nach dem Fund im Pool (Inventory.passive_in_pool)
const SECRET_PASSIVES := ["offshore"]


static func passive_partner_of(passive: String) -> String:
	for weapon in WEAPONS:
		if WEAPONS[weapon]["partner"] == passive:
			return weapon
	return ""


## Alle Waffen, die dieser Gegenstand entwickelt (das RAM-Upgrade etwa Kaffeetasse, Die Grafikkarte, Risikomatrix und Daily Stand-up,
## Uptime Disketten und Namensschild, Admin-Rechte Aktenordner, Tacker und Phishing-Mail, Zweiter Monitor Bluescreen und Laserpointer,
## Prompt-Engineering Shell-Skript und Haftnotiz-Minen).
static func passive_partners_of(passive: String) -> Array:
	return WEAPONS.keys().filter(func(weapon: String) -> bool: return WEAPONS[weapon]["partner"] == passive)


## Die Fusion, zu der eine Waffe gehört, sonst leer.
static func fusion_of(weapon_id: String) -> String:
	for id in FUSIONS:
		if weapon_id in FUSIONS[id]["from"]:
			return id
	return ""


## Das Set, zu dem ein Gegenstand gehört, sonst leer.
static func set_of(passive: String) -> String:
	for id in SETS:
		if passive in SETS[id]["parts"]:
			return id
	return ""


## Geheime Waffe, Entwicklung oder geheimer Gegenstand (SECRET, SECRET_EVOLUTIONS, SECRET_PASSIVES)?
static func is_secret(id: String) -> bool:
	return id in SECRET or id in SECRET_EVOLUTIONS or id in SECRET_PASSIVES


## Die Entwicklungen ohne die geheimen und die später dazugekommenen (Erfolge der Entwicklungen, „Digitale Transformation“
## bei elf).
static func regular_evolutions() -> Array:
	return EVOLUTIONS.keys().filter(func(id: String) -> bool: return not id in SECRET_EVOLUTIONS and not id in LATE_EVOLUTIONS)
