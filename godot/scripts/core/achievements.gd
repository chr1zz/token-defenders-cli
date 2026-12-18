class_name Achievements
## Erfolge: 100 Stück, mehr erlaubt Steam vor der Prüfung nicht. Die Kennung ist der API-Name für Steam und
## darf sich nie mehr ändern, sobald die Erfolge in Steamworks stehen. Name und Text stehen auf Deutsch hier,
## Englisch in Lang.EN. pic sagt, welches Bild der Erfolg zeigt (mark: Zahl auf dem Schild der Steam-Bilder),
## check, wann er fällig ist; Erfolge mit Zahl haben eine Statistik (stat) und ein Ziel (goal), die Steam als
## Fortschritt zeigen kann (per: so viele Einheiten der Statistik ergeben eine angezeigte, etwa Minuten je
## Stunde). Ausgewertet wird am Ende jeder Runde aus der Zusammenfassung (lokal und online gleich,
## record_run), was schon feststeht, gleich während der Runde (check_live), dazu bei Weiterbildung, Token-Cache,
## Bestenliste und Charakter-Code. Am Ende der Überstunden kommen nur die Statistiken dazu (record_overtime, Entscheidung
## von chrizz zu 0.17): Erfolge und Listen einer Runde bleiben beim Stand von 17 Uhr, damit sich nichts erfarmen lässt,
## Summen und Konto zählen weiter. Gespeichert in den Einstellungen und unter dem Charakter-Code (Profile),
## gemeldet an Steam, sobald es läuft (SteamBridge). Liste und Bilder für Steamworks schreibt
## tools/steam_export.gd.
##
## Seit 0.16 auf lange Spielzeit ausgelegt. Bis 0.15 brachte ein einziger Feierabend rund 30 Erfolge, weil fast
## alle „einmal X schaffen“ waren (die echten Runden zeigten 38 und 41 nach dem ersten Sieg). Jetzt bringt auch
## eine gewonnene erste Runde nur eine Handvoll: Uhrzeiten, erster Feierabend, CFO, Heuschrecke, vielleicht
## Beraterkoffer, Zwillinge oder eine Entwicklung. Danach kommen sie stetig, aber über lange Zeit: Bedingungen
## für die Figuren auf bestimmten Karten, Entwicklungen und Sets für Abwechslung, Feierabend mit jeder Figur auf
## hoch, jede Karte auf max, Herausforderungen und ein paar Summen über viele Runden. Grob die Hälfte nach 30
## bis 50 Runden, alle erst nach weit über 100 Runden mit echtem Können (hoch und max, jede Figur, jede Karte).
##
## Wer schon Erfolge hat (Entscheidung zu 0.16): Unveränderte behalten ihre Kennung und bleiben. Hat sich die
## Bedeutung geändert, gibt es eine neue Kennung; die alte steht in RETIRED, wird nie wieder vergeben und nicht
## auf die neue übertragen, damit niemand schwere Erfolge geschenkt bekommt. Was sich aus gespeicherten Zahlen
## und Listen belegen lässt, zählt dagegen sofort (check_meta): die Summen über alle Runden, alle Figuren, alle
## Entwicklungen und ein früherer Feierabend auf hoch oder max (Liste „efforts“). Siege je Figur und Karte auf
## hoch und max (Liste „siege“), Hausmarken und Bestwerte zeichnet das Spiel erst seit 0.16 auf, da wird nichts
## geraten. Alte Kennungen bleiben im Stand (retired), damit nichts verloren geht und Unlocks beim Umstieg
## weiß, was nach den Regeln von 0.15 offen war.

const SETTING := "erfolge"
## Bosse nach dem Namen, unter dem Game.downed sie zählt; die Endbosse (FINALES) kommt je Model einer (Maps.LIST
## „finale“, der Schlüssel ist derselbe)
const BOSSES := {"twins": "Synergie-Zwilling", "gier": "Heuschrecken-Partner", "cfo": "Der CFO",
	"ceo": "Golden-Parachute-CEO", "locust": "Die Heuschrecke", "outsourcer": "Der Outsourcer",
	"liquidator": "Der Liquidator", "board": "Der Aufsichtsrat", "hyperscaler": "Der Hyperscaler", "wal": "Der Krypto-Wal",
	"holding": "Die Holding", "avatar_ceo": "Der Avatar-CEO",
	"hft": "Der Hochfrequenzhändler", "frontier": "Das Frontier-Modell"}
const FINALES := ["locust", "outsourcer", "liquidator", "board"]
## Endbosse im Kartenbaum ab Ebene 2 (Pflichttermin um 17 Uhr): Bosse wie die übrigen, aber nicht in FINALES und nicht in
## der Liste „endbosse“, die „Hauptversammlung“ meint die vier Endbosse der Ebene 1
const TREE_FINALES := ["hyperscaler", "wal", "holding", "avatar_ceo", "hft", "frontier"]
## Welches Ereignis in Spawner.EVENTS den Boss bringt (für den Stand in den Hinweisen: wann er kommt); die
## Endbosse bringt „finale“
const BOSS_EVENTS := {"twins": "twins", "gier": "eater", "cfo": "boss", "ceo": "parachute", "locust": "finale",
	"outsourcer": "finale", "liquidator": "finale", "board": "finale"}
const ELITE := "Hedgefonds-Manager"
## Statistiken über alle Runden (für Steam als ganze Zahlen; Tokens in Tausend wie im Spiel, MINUTEN ist die
## durchgehaltene Bürozeit in Minuten)
const STATS := ["KILLS", "WINS", "RUNS", "BOSSES", "ELITES", "CHESTS", "PROPS", "PIZZAS", "MAGNETS", "NOTAUS",
	"RESCUES", "TOKENS", "MINUTEN"]
## Zähler der Runde (Game.counters), die als Statistik gleichen Namens in Großbuchstaben zählen
const COUNTED := ["chests", "props", "pizzas", "magnets", "notaus", "rescues"]
## Listen: Figuren, Karten und Efforts mit Feierabend, geschaffte Entwicklungen, Vibes am Ende einer Runde,
## Siege je Figur auf jedem Effort und je Karte ab hoch („marius_mittel“, „buero_max“; ein Sieg zählt auch für die
## Stufen darunter, die höchste Stufe je Figur ist ihr Rahmen in der Figurenwahl, frame_effort),
## Figuren, die ihre Startwaffe entwickelt haben, erledigte Endbosse („locust“, „board“), seit 0.17 im Titelbild
## Angesehenes („hero_timo“, „map_fabrik“, „waffe_kaffeetasse“, „vibe_lounge“, von Unlocks; so bleibt es auf allen
## Geräten mit dem Code offen, mit den Vibes etwa 31 Werte) und Waffen, deren Bedingung erfüllt ist (Beschaffung,
## Unlocks.WEAPONS; bis 0.32 auch der Turbo, „turbo“ steht dort noch in alten Ständen). Der Server nimmt höchstens zehn
## Listen mit je LIST_LIMIT Werten (was darüber ist, lässt charakter.php stillschweigend weg): Damit sind alle zehn
## belegt, eine neue Liste braucht dort eine höhere Grenze.
const LISTS := ["helden", "karten", "entwicklungen", "vibes", "efforts", "siege", "hausmarken", "endbosse", "gesehen",
	"beschaffung", "praktikanten"]
## So viele Werte nimmt der Server je Liste (deploy/charakter.php, LISTENWERTE; bis 0.23 waren es 50, „siege“ allein
## braucht mit 33 Figuren und zehn Karten bis zu 152)
const LIST_LIMIT := 200
## Ab diesem Effort zählen Siege der Karten in der Liste „siege“ (Figuren auf jedem Effort, für ihren Rahmen)
const MASTERY := "hoch"
## Frühere Kennungen umbenannter Erfolge und die neue, damit gespeicherte Stände sie behalten. Geht nur,
## solange die Erfolge noch nicht in Steamworks stehen; danach Kennungen nie mehr ändern.
const RENAMED := {"WIN_PORTFOLIO": "WIN_FABRIK", "JANA_REVIVE": "DANA_REVIVE"}
## Kennungen, die es nicht mehr gibt (0.11 umbenannte Figuren, 0.12 für Ricarda, 0.16 auf lange Spielzeit, 0.17
## CODE_LOAD für „jeden Endboss erledigen“, seit jedes Model seinen eigenen hat; einen Code laden ist Verwaltung,
## kein Spiel):
## nie wieder vergeben, auch nicht für etwas anderes (WIN_MAX hieß einmal „Mit Max Feierabend machen“). Wer
## sie hat, behält sie im Stand (retired), sie zählen aber nicht mehr.
const RETIRED := ["WIN_MARKUS", "WIN_FRAN", "WIN_NICOLAS", "WIN_ANNIKA", "WIN_TOBI", "WIN_MAX", "WIN_NOEMI",
	"WIN_JANA", "KILLS_1000", "KILLS_250000", "CACHE_FIRST",
	"WIN_MARIUS", "WIN_FRANK", "WIN_CHRIS", "WIN_NIKLAS", "WIN_ANOUK", "WIN_TIMO", "WIN_MATS", "WIN_NAOMI", "WIN_DANA",
	"WIN_RICARDA", "WIN_BUERO", "WIN_ALL_MAPS", "TIME_1600", "KILLS_10000", "KILLS_RUN_15000", "BOSS_TWINS",
	"BOSS_GIER", "BOSS_ALL_RUN", "BOSS_50", "MAX_LAN_KABEL", "MAX_FUNKMAUS", "MAX_PING", "MAX_FIREWALL",
	"MAX_DISKETTEN", "MAX_KAFFEETASSE", "MAX_BLUESCREEN", "MAX_ZWANGSUPDATE", "MAX_SHELL_SKRIPT", "MAX_AKTENORDNER",
	"MAX_ABSCHREIBUNG", "FUSE_KABELSALAT", "FUSE_HONEYPOT", "FUSE_CRONJOB", "FUSE_AKTENVERNICHTER",
	"FUSE_WASSERSCHADEN", "FUSE_THREE", "LEVEL_25", "LEVEL_50", "LEVEL_100", "TOKENS_RUN", "PIZZA_50", "NOTAUS_10",
	"MAGNET_25", "PROPS_100", "CACHE_RUN_750", "NO_PIZZA_WIN", "NO_TRAINING_WIN", "FULL_SLOTS", "CODE_LOAD",
	# 22.10.2026 für die beiden Erfolge des Cloud-Campus (Wunsch von chrizz): reine Summen
	"WINS_25", "RUNS_100",
	# 26.10.2026 für die drei Erfolge der Mining-Halle (Krypto-Wal, Baustopp, CEO in Leather Jacket): drei reine Summen,
	# die schon andere Erfolge abdecken (Koffer: Beraterkoffer, Übergepäck; Tokens: Token-Cache, Kahlschlag; Bosse: jeder
	# Boss und Endboss einzeln, Hauptversammlung, Vorstandssitzung). „Vollbesetzt“ (COOP_FOUR) bleibt (chrizz): Der Koop
	# ist nur vorübergehend gesperrt, und Ausgemustertes kommt nie zurück
	"CHESTS_100", "TOKENS_TOTAL", "BOSS_200",
	# 26.10.2026 für die drei Erfolge der Steueroase (Trockene Füße, Betriebsprüfung bestanden, Leinen los): „Mehr Effort“
	# (HOCH_WIN) fällt immer zugleich mit dem „Auf hoch“ der Figur, „Volllast“ (MAX_TIME_1400) ist nur eine Stufe auf dem
	# Weg zu „Volle Rechenleistung“ und den vier „Auf max“ der Karten, „Urgestein“ (WINS_100) eine reine Summe wie die
	# zuvor ausgemusterten (Sitzfleisch zählt die lange Spielzeit). Keiner ist irgendwo eine Bedingung
	"HOCH_WIN", "MAX_TIME_1400", "WINS_100",
	# 14.11.2026 für „Realitätscheck“ im Metaverse (Entscheidung chrizz): „Ersthelfer“ (COOP_RESCUE_25), eine reine Summe
	# der Rettungen im Koop, nirgends Bedingung
	"COOP_RESCUE_25"]
## Die Online-Erfolge (Videocall, Remote-Team, Vollbesetzt) sind ohne Online-Koop nicht zu erreichen. Solange
## TitleScreen.ONLINE_OPEN aus ist, blendet das Spiel sie aus (chrizz, 02.12.2026; Valve: „Achievements should be
## unlockable in the game you submit“), in Steamworks sind sie so lange gelöscht. Sie bleiben in LIST (API-Namen, genau
## 100), Verdientes bleibt im Stand; gezählt und gezeigt wird nur, was zu sehen ist (shown, count).
const ONLINE_ONLY := ["COOP_ONLINE", "COOP_ONLINE_WIN", "COOP_FOUR"]
## 9:30 und 16:45 Uhr in Spielsekunden (eine Spielsekunde sind 32 Bürosekunden)
const EARLY := 30.0 * 60.0 / 32.0
const LATE := 465.0 * 60.0 / 32.0

## Je Eintrag: id, name, text, pic, optional mark und hidden, dazu check oder stat und goal. Die Prüfungen
## (check[0]) wertet _due aus; „run“ verlangt alles aus dem Wörterbuch in einer Runde: map (Karte), effort
## (mindestens dieser), hero (eigene Figur), time (Spielsekunden), kills, chests (geöffnete Koffer), boss (aus
## BOSSES erledigt), weapon (diese Waffe auf höchster Stufe oder entwickelt, bei hero an dieser Figur; bisher nur
## für die Bedingungen der Beschaffung). Die Zeiten: 337,5 ist 12 Uhr, 562,5 ist 14 Uhr, 787,5 ist 16 Uhr,
## 843,75 ist 16:30 Uhr.
const LIST := [
	# Einstieg: was in den ersten Runden kommt
	{"id": "KILLS_100", "name": "Erste Kündigungen", "text": "100 Finance Bros erledigen.", "mark": "100", "pic": ["enemy", "junior"], "stat": "KILLS", "goal": 100},
	{"id": "TIME_1200", "name": "Mittagspause", "text": "Bis 12 Uhr durchhalten.", "mark": "12:00", "pic": ["snack"], "check": ["time", 337.5]},
	{"id": "TIME_1400", "name": "Nachmittagstief", "text": "Bis 14 Uhr durchhalten.", "mark": "14:00", "pic": ["icon", "kaffeemaschine"], "check": ["time", 562.5]},
	{"id": "FIRST_WIN", "name": "Feierabend!", "text": "Zum ersten Mal bis 17 Uhr durchhalten.", "mark": "17:00", "pic": ["icon", "uhr"], "check": ["won"]},
	{"id": "RUNS_10", "name": "Probezeit bestanden", "text": "10 Runden spielen.", "mark": "10", "pic": ["icon", "stempel"], "stat": "RUNS", "goal": 10},
	# Bedingungen für die Figuren (Unlocks): je eine Leistung auf einer bestimmten Karte, das Bild zeigt die
	# Startwaffe der Figur, die dazukommt
	{"id": "BUERO_CHESTS_3", "name": "Beraterkoffer", "text": "Im Großraumbüro drei Aktenkoffer in einer Runde öffnen.", "mark": "3", "pic": ["icon", "shell_skript"], "check": ["run", {"map": "buero", "chests": 3}]},
	{"id": "CHRIS_BUERO_1400", "name": "Dem Chef aufgefallen", "text": "Mit Chris im Großraumbüro bis 14 Uhr durchhalten.", "mark": "14:00", "pic": ["icon", "zwangsupdate"], "check": ["run", {"map": "buero", "hero": "chris", "time": 562.5}]},
	{"id": "RECHENZENTRUM_TWINS", "name": "Synergien gehoben", "text": "Im Rechenzentrum die Synergie-Zwillinge erledigen.", "pic": ["icon", "aktenordner"], "check": ["run", {"map": "rechenzentrum", "boss": "twins"}]},
	{"id": "RECHENZENTRUM_HOCH_1400", "name": "Hochverfügbar", "text": "Im Rechenzentrum auf hoch bis 14 Uhr durchhalten.", "mark": "14:00", "pic": ["icon", "disketten"], "check": ["run", {"map": "rechenzentrum", "effort": "hoch", "time": 562.5}]},
	{"id": "FABRIK_CEO", "name": "Terminsache", "text": "In der Geisterfabrik den Golden-Parachute-CEO erwischen, bevor er sich absetzt.", "pic": ["icon", "kaffeetasse"], "check": ["run", {"map": "fabrik", "boss": "ceo"}]},
	{"id": "ZENTRALE_KILLS_5000", "name": "Kündigungswelle", "text": "In der Konzernzentrale 5.000 Finance Bros in einer Runde erledigen.", "mark": "5K", "pic": ["icon", "bluescreen"], "check": ["run", {"map": "zentrale", "kills": 5000}]},
	{"id": "ZENTRALE_CFO_HOCH", "name": "Jahresabschluss", "text": "In der Konzernzentrale auf hoch den CFO erledigen.", "pic": ["icon", "abschreibung"], "check": ["run", {"map": "zentrale", "effort": "hoch", "boss": "cfo"}]},
	# Karten: Feierabend öffnet die nächste (Unlocks), dann alle auf hoch und jede auf max
	{"id": "WIN_RECHENZENTRUM", "name": "Kühler Kopf", "text": "Im Rechenzentrum Feierabend machen.", "pic": ["map", "rechenzentrum"], "check": ["win_map", "rechenzentrum"]},
	{"id": "WIN_FABRIK", "name": "Licht aus", "text": "In der Geisterfabrik Feierabend machen.", "pic": ["map", "fabrik"], "check": ["win_map", "fabrik"]},
	{"id": "WIN_ZENTRALE", "name": "Marmor-Moment", "text": "In der Konzernzentrale Feierabend machen.", "pic": ["map", "zentrale"], "check": ["win_map", "zentrale"]},
	{"id": "HOCH_ALL_MAPS", "name": "Dienstreise", "text": "An allen vier Orten auf hoch Feierabend machen.", "mark": "4", "pic": ["icon", "globus"], "check": ["wins_on", "karten", "hoch", 4]},
	{"id": "MAX_BUERO", "name": "Großraum-Legende", "text": "Im Großraumbüro auf max Feierabend machen.", "mark": "MAX", "pic": ["map", "buero"], "check": ["won_on", "buero", "max"]},
	{"id": "MAX_RECHENZENTRUM", "name": "Eiskalt", "text": "Im Rechenzentrum auf max Feierabend machen.", "mark": "MAX", "pic": ["map", "rechenzentrum"], "check": ["won_on", "rechenzentrum", "max"]},
	{"id": "MAX_FABRIK", "name": "Nachtschicht", "text": "In der Geisterfabrik auf max Feierabend machen.", "mark": "MAX", "pic": ["map", "fabrik"], "check": ["won_on", "fabrik", "max"]},
	{"id": "MAX_ZENTRALE", "name": "Feindliche Übernahme", "text": "In der Konzernzentrale auf max Feierabend machen.", "mark": "MAX", "pic": ["map", "zentrale"], "check": ["won_on", "zentrale", "max"]},
	# Effort
	{"id": "MAX_WIN", "name": "Volle Rechenleistung", "text": "Auf max Feierabend machen.", "pic": ["item", "bflame1"], "check": ["effort_won", "max"]},
	# Figuren: Feierabend mit jeder auf hoch, mit allen überhaupt, dann auf max
	{"id": "HOCH_MARIUS", "name": "Vokuhila hält", "text": "Mit Marius auf hoch Feierabend machen.", "pic": ["hero", "marius"], "check": ["won_on", "marius", "hoch"]},
	{"id": "HOCH_FRANK", "name": "Brandmauer", "text": "Mit Frank auf hoch Feierabend machen.", "pic": ["hero", "frank"], "check": ["won_on", "frank", "hoch"]},
	{"id": "HOCH_CHRIS", "name": "Team hält", "text": "Mit Chris auf hoch Feierabend machen.", "pic": ["hero", "chris"], "check": ["won_on", "chris", "hoch"]},
	{"id": "HOCH_NIKLAS", "name": "Chefsache", "text": "Mit Niklas auf hoch Feierabend machen.", "pic": ["hero", "niklas"], "check": ["won_on", "niklas", "hoch"]},
	{"id": "HOCH_ANOUK", "name": "Ordnung muss sein", "text": "Mit Anouk auf hoch Feierabend machen.", "pic": ["hero", "anouk"], "check": ["won_on", "anouk", "hoch"]},
	{"id": "HOCH_TIMO", "name": "Skript läuft", "text": "Mit Timo auf hoch Feierabend machen.", "pic": ["hero", "timo"], "check": ["won_on", "timo", "hoch"]},
	{"id": "HOCH_MATS", "name": "Schwer gehoben", "text": "Mit Mats auf hoch Feierabend machen.", "pic": ["hero", "mats"], "check": ["won_on", "mats", "hoch"]},
	{"id": "HOCH_NAOMI", "name": "Termin gehalten", "text": "Mit Naomi auf hoch Feierabend machen.", "pic": ["hero", "naomi"], "check": ["won_on", "naomi", "hoch"]},
	{"id": "HOCH_DANA", "name": "Personalsache", "text": "Mit Dana auf hoch Feierabend machen.", "pic": ["hero", "dana"], "check": ["won_on", "dana", "hoch"]},
	{"id": "HOCH_RICARDA", "name": "Bilanz gezogen", "text": "Mit Ricarda auf hoch Feierabend machen.", "pic": ["hero", "ricarda"], "check": ["won_on", "ricarda", "hoch"]},
	{"id": "WIN_ALL_HEROES", "name": "Die ganze Abteilung", "text": "Mit allen zehn Figuren Feierabend machen.", "pic": ["icon", "krawatte"], "check": ["list_full", "helden", 10]},
	{"id": "MAX_FIVE_HEROES", "name": "Führungsteam", "text": "Mit fünf verschiedenen Figuren auf max Feierabend machen.", "mark": "5", "pic": ["icon", "krawatte"], "check": ["wins_on", "helden", "max", 5]},
	{"id": "MAX_ALL_HEROES", "name": "Vorstand", "text": "Mit allen zehn Figuren auf max Feierabend machen.", "mark": "10", "pic": ["icon", "krawatte"], "check": ["wins_on", "helden", "max", 10]},
	# Bosse
	{"id": "TWINS_SPLIT", "name": "Entflechtung", "text": "Die Synergie-Zwillinge getrennt erledigen: Wenn der erste fällt, ist der andere weit weg.", "pic": ["enemy", "twin_blue"], "check": ["twins_split"]},
	{"id": "BOSS_CFO", "name": "Rotstift abgenommen", "text": "Den CFO erledigen.", "pic": ["cfo"], "check": ["boss", "cfo"]},
	{"id": "BOSS_CEO", "name": "Abfindung gesichert", "text": "Den Golden-Parachute-CEO erwischen, bevor er sich absetzt.", "pic": ["enemy", "ceo"], "check": ["boss", "ceo"]},
	{"id": "BOSS_LOCUST", "name": "Plage vorbei", "text": "Die Heuschrecke erledigen, den Endboss im Großraumbüro.", "pic": ["locust"], "check": ["boss", "locust"]},
	# Seit jedes Model seinen eigenen Endboss hat: „Kurzer Prozess“ und „Zu früh gefreut“ gelten für den Endboss der
	# Runde (vorher war das überall die Heuschrecke), dazu jeden der vier einmal
	{"id": "LOCUST_FAST", "name": "Kurzer Prozess", "text": "Auf hoch den Endboss vor 16:30 Uhr erledigen.", "mark": "16:30", "pic": ["locust"], "check": ["boss_before", "finale", 843.75, "hoch"]},
	{"id": "ENDBOSS_ALL", "name": "Hauptversammlung", "text": "Jeden der vier Endbosse erledigen: Heuschrecke, Outsourcer, Liquidator und Aufsichtsrat.", "mark": "4", "pic": ["board"], "check": ["list_full", "endbosse", 4]},
	{"id": "BOSS_ALL_HOCH", "name": "Vorstandssitzung", "text": "Auf hoch alle Bosse in einer Runde erledigen, auch den CEO.", "pic": ["icon", "chart"], "check": ["all_bosses", "hoch"]},
	# Cloud-Campus (Kartenbaum, Ebene 2)
	{"id": "CAMPUS_ORPHANS", "name": "Waisenprozesse", "text": "Auf dem Cloud-Campus einen Orchestrator erledigen, während vier seiner Subagents unterwegs sind.", "mark": "4", "pic": ["enemy", "orchestrator"], "check": ["counter", "orphans", 4]},
	{"id": "CAMPUS_HYPER_HOCH", "name": "Abgeschaltet", "text": "Auf dem Cloud-Campus auf hoch den Hyperscaler abschalten.", "pic": ["hyperscaler"], "check": ["run", {"map": "campus", "effort": "hoch", "boss": "hyperscaler"}]},
	# Mining-Halle (Kartenbaum, Ebene 2): den Krypto-Wal erledigen, ohne von einem Rug Pull weggezogen zu werden (beide
	# Hälften), einen Tag ohne fertiges Rig, und der geheime Boss der Überstunden (Ereignis: Game.secret_down, main.gd)
	{"id": "HALLE_HODL", "name": "HODL", "text": "Den Krypto-Wal erledigen, ohne dass dich ein Rug Pull wegzieht.", "pic": ["whale"], "check": ["hodl"]},
	{"id": "HALLE_BAUSTOPP", "name": "Baustopp", "text": "In der Mining-Halle Feierabend machen, ohne dass ein Miner ein Rig fertig baut.", "pic": ["rig"], "check": ["no_rig_win"]},
	{"id": "CEO_LEDER", "name": "Ausverkauft", "text": "In den Überstunden der Mining-Halle den CEO in Leather Jacket besiegen.", "pic": ["ceo_leder"], "check": ["event"], "hidden": true},
	# Steueroase (Kartenbaum, Ebene 2): Feierabend, ohne je im Wasser zu stehen (TideRule, Zähler „wet“), die Holding
	# besiegen und dabei mindestens die Hälfte ihres Schadens in der Betriebsprüfung machen (Holding, Zähler „audit_share“;
	# die faire Fassung von „nur in markierten Momenten treffen“: die Waffen feuern von selbst), und der geheime Gast der
	# Überstunden (Ereignis: Game.yacht_down, main.gd)
	{"id": "OASE_TROCKEN", "name": "Trockene Füße", "text": "In der Steueroase Feierabend machen, ohne je im Wasser zu stehen.", "pic": ["map", "oase"], "check": ["dry_win"]},
	{"id": "OASE_PRUEFUNG", "name": "Betriebsprüfung bestanden", "text": "Die Holding besiegen und mindestens die Hälfte ihres Schadens während der Betriebsprüfung machen.", "pic": ["holding"], "check": ["audit", 50]},
	{"id": "YACHT_GUEST", "name": "Leinen los", "text": "In den Überstunden der Steueroase den Yacht-Investor besiegen.", "pic": ["enemy", "yacht_investor"], "check": ["event"], "hidden": true},
	# Metaverse (Kartenbaum, Ebene 3): auf hoch den Avatar-CEO erledigen, wie „Abgeschaltet“ für den Hyperscaler
	{"id": "METAVERSE_CEO_HOCH", "name": "Realitätscheck", "text": "Im Metaverse auf hoch den Avatar-CEO erledigen.", "pic": ["avatar_ceo"], "check": ["run", {"map": "metaverse", "effort": "hoch", "boss": "avatar_ceo"}]},
	{"id": "ELITE_100", "name": "Leerverkauf", "text": "100 Hedgefonds-Manager erledigen.", "mark": "100", "pic": ["enemy", "hedge"], "stat": "ELITES", "goal": 100},
	# Entwicklungen: jede Waffe hat ihre eigene, dazu mehrere in einer Runde und jede Figur mit ihrer Startwaffe
	{"id": "EVO_GLASFASER", "name": "Licht im Kabel", "text": "Das LAN-Kabel zur Glasfaser entwickeln.", "pic": ["icon", "glasfaser"], "check": ["evolution", "glasfaser"]},
	{"id": "EVO_GAMING_MAUS", "name": "RGB-Gewitter", "text": "Die Funkmaus zur Gaming-Maus entwickeln.", "pic": ["icon", "gaming_maus"], "check": ["evolution", "gaming_maus"]},
	{"id": "EVO_DDOS", "name": "Überlastet", "text": "Ping zu DDoS entwickeln.", "pic": ["icon", "ddos"], "check": ["evolution", "ddos"]},
	{"id": "EVO_ZERO_TRUST", "name": "Vertrau niemandem", "text": "Die Firewall zu Zero Trust entwickeln.", "pic": ["icon", "zero_trust"], "check": ["evolution", "zero_trust"]},
	{"id": "EVO_CLOUD_BACKUP", "name": "Ab in die Cloud", "text": "Die Disketten zum Cloud-Backup entwickeln.", "pic": ["icon", "cloud_backup"], "check": ["evolution", "cloud_backup"]},
	{"id": "EVO_KOFFEINSCHOCK", "name": "Herzrasen", "text": "Die Kaffeetasse zum Koffeinschock entwickeln.", "pic": ["icon", "koffeinschock"], "check": ["evolution", "koffeinschock"]},
	{"id": "EVO_KERNEL_PANIC", "name": "Panik im Kern", "text": "Den Bluescreen zur Kernel Panic entwickeln.", "pic": ["icon", "kernel_panic"], "check": ["evolution", "kernel_panic"]},
	{"id": "EVO_PATCHDAY", "name": "Es ist Dienstag", "text": "Das Zwangsupdate zum Patchday entwickeln.", "pic": ["icon", "patchday"], "check": ["evolution", "patchday"]},
	{"id": "EVO_KI_AGENT", "name": "Autonom", "text": "Das Shell-Skript zum KI-Agenten entwickeln.", "pic": ["icon", "ki_agent"], "check": ["evolution", "ki_agent"]},
	{"id": "EVO_GUTACHTEN", "name": "Beidseitig bedruckt", "text": "Den Aktenordner zum Gutachten entwickeln.", "pic": ["icon", "gutachten"], "check": ["evolution", "gutachten"]},
	{"id": "EVO_SONDERABSCHREIBUNG", "name": "Außerplanmäßig", "text": "Die Abschreibung zur Sonderabschreibung entwickeln.", "pic": ["icon", "sonderabschreibung"], "check": ["evolution", "sonderabschreibung"]},
	{"id": "EVO_ALL", "name": "Digitale Transformation", "text": "Alle elf Entwicklungen schaffen.", "pic": ["icon", "rakete"], "check": ["list_full", "entwicklungen", 11]},
	{"id": "EVO_FIVE", "name": "Change-Management", "text": "Fünf Entwicklungen in einer Runde schaffen.", "mark": "5", "pic": ["icon", "rakete"], "check": ["evolutions", 5]},
	{"id": "EVO_SIGNATURE", "name": "Hausmarke", "text": "Mit jeder Figur ihre Startwaffe entwickeln.", "mark": "10", "pic": ["icon", "werkzeug"], "check": ["list_full", "hausmarken", 10]},
	# Fusionen und Büro-Sets
	{"id": "FUSE_ALL_RUN", "name": "Volle Synergie", "text": "Alle fünf Fusionen in einer Runde schaffen.", "mark": "5", "pic": ["icon", "puzzle"], "check": ["fusions", 5]},
	{"id": "SET_HOMEOFFICE", "name": "Jogginghose an", "text": "Das Set Homeoffice vervollständigen.", "pic": ["icon", "ergo_stuhl"], "check": ["set", "homeoffice"]},
	{"id": "SET_BATTLESTATION", "name": "RGB überall", "text": "Das Set Battlestation vervollständigen.", "pic": ["icon", "zweiter_monitor"], "check": ["set", "battlestation"]},
	{"id": "SET_RUBBER_DUCK", "name": "Quak", "text": "Das Set Rubber-Duck-Debugging vervollständigen.", "pic": ["icon", "quietscheente"], "check": ["set", "rubber_duck"]},
	{"id": "SET_ROOT", "name": "Allmächtig", "text": "Das Set Root-Rechte vervollständigen.", "pic": ["icon", "admin_rechte"], "check": ["set", "root"]},
	{"id": "SET_ALL", "name": "Perfekt eingerichtet", "text": "Zwei Büro-Sets in einer Runde vervollständigen.", "pic": ["icon", "uptime"], "check": ["sets", 2]},
	# Herausforderungen und ein paar Späße (versteckt)
	{"id": "NO_TRAINING_HOCH", "name": "Autodidakt", "text": "Ohne jedes Upskilling auf hoch Feierabend machen.", "pic": ["icon", "buch"], "check": ["no_training_win", "hoch"]},
	{"id": "NO_PIZZA_HOCH", "name": "Diät", "text": "Auf hoch Feierabend machen, ohne eine Pizza zu essen.", "pic": ["icon", "apfel"], "check": ["no_pizza_win", "hoch"]},
	{"id": "STEADY_HOCH", "name": "Souverän", "text": "Auf hoch Feierabend machen, ohne je unter halbes Leben zu fallen.", "pic": ["icon", "herz"], "check": ["steady", "hoch", 0.5]},
	{"id": "UNTOUCHED", "name": "Weiße Weste", "text": "Von 16 Uhr bis Feierabend keinen einzigen Treffer einstecken.", "mark": "16:00", "pic": ["icon", "firewall"], "check": ["untouched", 787.5]},
	{"id": "NO_CHEST_WIN", "name": "Dienst nach Vorschrift", "text": "Feierabend machen, ohne einen Aktenkoffer zu öffnen.", "pic": ["item", "paper"], "check": ["no_chest_win"]},
	{"id": "KILLS_RUN_20000", "name": "Großreinemachen", "text": "20.000 Finance Bros in einer Runde erledigen.", "mark": "20K", "pic": ["enemy", "krypto"], "check": ["kills", 20000]},
	{"id": "LEVEL_150", "name": "Partner", "text": "Stufe 150 in einer Runde erreichen.", "mark": "150", "pic": ["item", "token_l0"], "check": ["level", 150]},
	{"id": "CACHE_RUN_2000", "name": "Dicke Spesen", "text": "2.000 Token-Cache in einer Runde verdienen.", "mark": "2K", "pic": ["icon", "cache"], "check": ["cache_run", 2000]},
	{"id": "ZENTRALE_CHESTS_20", "name": "Übergepäck", "text": "In der Konzernzentrale 20 Aktenkoffer in einer Runde öffnen.", "mark": "20", "pic": ["item", "chest"], "check": ["run", {"map": "zentrale", "chests": 20}]},
	{"id": "FAST_DEATH", "name": "Montagmorgen", "text": "Vor 9:30 Uhr wegrationalisiert werden.", "mark": "9:30", "pic": ["item", "mug"], "check": ["early_loss"], "hidden": true},
	{"id": "LATE_DEATH", "name": "Kurz vor knapp", "text": "Nach 16:45 Uhr noch wegrationalisiert werden.", "mark": "16:45", "pic": ["icon", "sanduhr"], "check": ["late_loss"], "hidden": true},
	{"id": "LOCUST_LOSS", "name": "Zu früh gefreut", "text": "Den Endboss erledigen und trotzdem keinen Feierabend machen.", "pic": ["item", "drop"], "check": ["locust_loss"], "hidden": true},
	{"id": "DANA_REVIVE", "name": "Wiedereingestellt", "text": "Mit Dana einmal wieder aufstehen.", "pic": ["icon", "ausweis"], "check": ["dana_revive"]},
	{"id": "BETRIEBSRAT_REVIVE", "name": "Kündigungsschutz", "text": "Dank Betriebsrat wieder aufstehen.", "pic": ["icon", "betriebsrat"], "check": ["skill_revive"]},
	# Summen über viele Runden, mit Augenmaß
	{"id": "KILLS_100000", "name": "Massenentlassung", "text": "100.000 Finance Bros erledigen.", "mark": "100K", "pic": ["enemy", "banker"], "stat": "KILLS", "goal": 100000},
	{"id": "KILLS_500000", "name": "Kahlschlag", "text": "500.000 Finance Bros erledigen.", "mark": "500K", "pic": ["enemy", "pe"], "stat": "KILLS", "goal": 500000},
	{"id": "HOURS_200", "name": "Sitzfleisch", "text": "Insgesamt 200 Stunden Bürozeit durchhalten.", "mark": "200", "pic": ["icon", "tastatur"], "stat": "MINUTEN", "goal": 12000, "per": 60},
	# Token-Cache, Weiterbildung, Konto
	{"id": "CACHE_1000", "name": "Gut gecacht", "text": "Insgesamt 1.000 Token-Cache verdienen.", "mark": "1K", "pic": ["icon", "cache"], "check": ["cache_total", 1000]},
	{"id": "CACHE_10000", "name": "Cache-Hit", "text": "Insgesamt 10.000 Token-Cache verdienen.", "mark": "10K", "pic": ["icon", "cache"], "check": ["cache_total", 10000]},
	{"id": "SKILL_FIRST", "name": "Fortbildung", "text": "Die erste Fähigkeit im Upskilling kaufen.", "pic": ["icon", "prompt"], "check": ["skills_any"]},
	{"id": "SKILL_MAX_ONE", "name": "Fachkraft", "text": "Eine Fähigkeit ganz ausbauen.", "pic": ["icon", "mate"], "check": ["skill_max"]},
	{"id": "SKILL_ALL", "name": "Lebenslanges Lernen", "text": "Alle Fähigkeiten ganz ausbauen.", "pic": ["icon", "doktorhut"], "check": ["skills_all"]},
	{"id": "LEADERBOARD_TOP10", "name": "Mitarbeiter des Monats", "text": "Unter die ersten zehn der Bestenliste kommen.", "mark": "10", "pic": ["icon", "medaille"], "check": ["event"]},
	{"id": "VIBES_ALL", "name": "Vibe Check", "text": "Mit allen dreizehn Vibes eine Runde zu Ende spielen.", "pic": ["icon", "note"], "check": ["list_full", "vibes", 13]},
	# Koop
	{"id": "COOP_LOCAL_WIN", "name": "Schreibtischnachbarn", "text": "Zu zweit an einem Gerät Feierabend machen.", "pic": ["icon", "tastatur"], "check": ["coop_local_win"]},
	{"id": "COOP_ONLINE", "name": "Videocall", "text": "Eine Online-Runde spielen.", "pic": ["icon", "wlan_repeater"], "check": ["online"]},
	{"id": "COOP_ONLINE_WIN", "name": "Remote-Team", "text": "Online Feierabend machen.", "pic": ["icon", "kopfhoerer"], "check": ["online_win"]},
	{"id": "COOP_FOUR", "name": "Vollbesetzt", "text": "Online zu viert spielen.", "pic": ["icon", "gruppe"], "check": ["online_four"]},
	{"id": "COOP_RESCUE", "name": "Widerspruch eingelegt", "text": "Einen Kollegen wieder auf die Beine bringen.", "pic": ["icon", "herz"], "check": ["rescue"]},
]

## Was sich schon während der Runde entscheidet und nicht mehr verloren geht (check_live); Feierabend,
## Niederlagen, „ohne Pizza“ und die Statistiken über alle Runden prüft record_run am Ende.
const LIVE := ["time", "kills", "level", "boss", "boss_before", "all_bosses", "twins_split", "hodl", "audit", "evolution",
	"evolutions", "fusions", "set", "sets", "rescue", "dana_revive", "skill_revive", "run"]
## Was nicht an einer Runde hängt, sondern an Konto, Statistiken und Listen: check_meta prüft es auch nach
## einem Abgleich mit Server oder Steam, record_overtime am Ende der Überstunden (dazu alle Erfolge mit Statistik)
const META := ["cache_total", "skills_any", "skill_max", "skills_all", "effort_won", "won_on", "wins_on", "list_full"]

## Stand: freigeschaltete Erfolge, Statistiken über alle Runden und Listen (Figuren und Karten mit
## Feierabend, Entwicklungen, Vibes, Siege ab hoch, Hausmarken)
static var unlocked := {}
static var stats := {}
static var lists := {}
## Frühere Erfolge aus RETIRED, die dieser Stand hatte (zählen nicht, bleiben aber gespeichert)
static var retired := {}
## Bester Versuch je Erfolg mit Prüfung „run“ (Zeit, Erledigte oder Koffer, run_best), für den Stand in den
## Hinweisen; nur in den Einstellungen, der Server kennt ihn nicht
static var bests := {}
## Firmen (seit 0.28, docs/konzept-firmen.md): Der Stand oben gehört der aktiven Firma, aus ihm leitet Unlocks die
## Freischaltungen ab. Steam-Erfolge gelten fürs ganze Konto: global_unlocked hält alle je verdienten Erfolge, global_stats
## eigene, nur wachsende Zahlen für Steam (dort „Increment Only“). Eine neue Firma erbt davon nichts.
const GLOBAL_SETTING := "erfolge_global"
static var global_unlocked := {}
static var global_stats := {}
## Zeigt neue Erfolge an (AchievementToast.add, gesetzt von main.gd)
static var announce := Callable()
## In dieser Runde schon während des Spiels freigeschaltet, damit das Rundenende alle nennt
static var run_fresh: Array = []
## Neue Rahmen der letzten gebuchten Runde (record_run): [{"hero", "effort"}] je Figur, deren höchster Effort mit
## Feierabend gestiegen ist; das Rundenende zeigt sie
static var run_frames: Array = []


static func get_entry(id: String) -> Dictionary:
	for entry in LIST:
		if entry["id"] == id:
			return entry
	return {}


static func is_unlocked(id: String) -> bool:
	return unlocked.has(id)


## Hat oder hatte dieser Stand den Erfolg (auch einen aus RETIRED)? Für die Regeln früherer Fassungen.
static func had(id: String) -> bool:
	return unlocked.has(id) or retired.has(id)


## Gehört der Erfolg zu denen, die das Spiel zeigt (nicht ausgeblendet, siehe ONLINE_ONLY)?
static func is_shown(id: String) -> bool:
	return TitleScreen.ONLINE_OPEN or not id in ONLINE_ONLY


## Die Erfolge, die das Spiel zeigt (Menü, Zähler, Steam-Export), in der Reihenfolge von LIST
static func shown() -> Array:
	return LIST.filter(func(entry: Dictionary) -> bool: return is_shown(entry["id"]))


## Freigeschaltet und zu sehen (ausgeblendete zählen nicht, auch wenn sie früher verdient wurden)
static func count() -> int:
	return unlocked.keys().filter(func(id: Variant) -> bool: return is_shown(str(id))).size()


## Über alle Firmen verdient (wie bei Steam), ohne ausgeblendete
static func global_count() -> int:
	return global_unlocked.keys().filter(func(id: Variant) -> bool: return is_shown(str(id))).size()


## Stand einer Zahl: [jetzt, Ziel] für Erfolge mit Statistik, Liste oder Zählziel, sonst leer.
static func progress(entry: Dictionary) -> Array:
	if entry.has("stat"):
		var per := maxi(1, int(entry.get("per", 1)))
		return [mini(int(stats.get(entry["stat"], 0)), int(entry["goal"])) / per, int(entry["goal"]) / per]
	var check: Array = entry["check"]
	match check[0]:
		"list_full":
			return [mini(list_count(check[1]), int(check[2])), int(check[2])]
		"wins_on":
			return [mini(_wins_on(check[1], check[2]), int(check[3])), int(check[3])]
		"cache_total":
			return [mini(Profile.earned_total(), int(check[1])), int(check[1])]
		"run":
			var want: Dictionary = check[1]
			for key in ["kills", "chests"]:
				if want.has(key):
					return [mini(int(run_best(entry["id"])), int(want[key])), int(want[key])]
	return []


## Bester Versuch für einen Erfolg mit Prüfung „run“: Zeit, Erledigte oder Koffer in einer Runde, die zu Karte,
## Effort und Figur passt; bei einem Boss die Zeit, bis zu der man dort durchgehalten hat. Ohne Effort und Figur
## zählt auch die Bestleistung der Karte (Records), die es schon vor 0.16 gab.
static func run_best(id: String) -> float:
	var value := float(bests.get(id, 0.0))
	var check: Array = get_entry(id).get("check", [])
	if check.size() < 2 or check[0] != "run":
		return value
	var want: Dictionary = check[1]
	if want.has("map") and not want.has("effort") and not want.has("hero") and not want.has("chests"):
		var record := Records.load_best(want["map"])
		# Ab Ebene 2 kann die beste Zeit eine Niederlage nach 17 Uhr sein (Records „closed“), die zählt wie in _time_of
		value = maxf(value, float(record["kills"]) if want.has("kills") else \
			_time_of(want, {"time": record["time"], "won": record.get("closed", true)}))
	return value


## Wann der Boss kommt (Spielsekunden aus Spawner.EVENTS), 0, wenn kein Ereignis ihn bringt.
static func boss_time(key: String) -> float:
	for event in Spawner.EVENTS:
		if event[1] == BOSS_EVENTS.get(key, ""):
			return float(event[0])
	return 0.0


static func load_cached() -> void:
	var data: Variant = Settings.read(SETTING, {})
	unlocked = {}
	stats = {}
	lists = {}
	retired = {}
	bests = {}
	if data is Dictionary:
		merge(data)
	# Globale Ebene; gibt es sie noch nicht (erster Start mit Firmen), ist der bisherige Stand der ganze Stand des Kontos.
	# Sie enthält immer alles, was die Firma hat (auch was etwa der Server für ihren Charakter-Code brachte).
	var known: Variant = Settings.read(GLOBAL_SETTING, {})
	global_unlocked = {}
	global_stats = {}
	if known is Dictionary:
		merge_global(known)
	merge_global({"frei": unlocked.keys(), "zahlen": stats})
	Settings.write(GLOBAL_SETTING, _global_dict())


static func save_cached() -> void:
	# Alles der Firma gehört auch global dazu, auch was nicht über _earn kam (etwa vom Server für ihren Charakter-Code);
	# was dabei global neu ist, bekommt auch Steam
	for id in merge_global({"frei": unlocked.keys(), "zahlen": stats}):
		SteamBridge.unlock(id)
	Settings.write(SETTING, to_dict())
	Settings.write(GLOBAL_SETTING, _global_dict())


static func _global_dict() -> Dictionary:
	return {"frei": global_unlocked.keys(), "zahlen": global_stats.duplicate()}


## Stand von Steam oder einer Firma in die globale Ebene: Erfolge vereinigen, bei Zahlen die größere. Liefert die global
## neuen Erfolge.
static func merge_global(data: Dictionary) -> Array:
	var added: Array = []
	var ids: Variant = data.get("frei", [])
	if ids is Array:
		for raw in ids:
			var id := str(RENAMED.get(str(raw), str(raw)))
			if get_entry(id).size() > 0 and not global_unlocked.has(id):
				global_unlocked[id] = true
				added.append(id)
	var numbers: Variant = data.get("zahlen", {})
	if numbers is Dictionary:
		for key in numbers:
			if str(key) in STATS and (numbers[key] is int or numbers[key] is float):
				global_stats[str(key)] = maxi(int(global_stats.get(str(key), 0)), int(numbers[key]))
	return added


## Stand von Steam (SteamBridge): immer in die globale Ebene, in die Firma nur, wenn sie ihn mitnimmt (die erste Firma,
## solange sie die einzige ist; so kam ein Spielstand ohne Steam Cloud schon vor den Firmen zurück), und nur einmal:
## Danach steht bei Steam auch, was andere Firmen verdienen. Eine neu gegründete fängt bei null an.
static func merge_steam(data: Dictionary, restore: bool = true) -> void:
	merge_global(data)
	# restore false: Stand von Steam nicht bestätigt gelesen (SteamBridge._sync), die Übernahme bleibt offen
	if restore and Companies.steam_restores():
		merge(data)
		# Erst den übernommenen Stand speichern, dann als übernommen merken (sonst fehlte er nach einem Abbruch für immer)
		save_cached()
		Companies.steam_restored()
	# Steam bekommt danach die globale Ebene; alles der Firma gehört dazu
	merge_global({"frei": unlocked.keys(), "zahlen": stats})


## Ein Erfolg ist für die Firma verdient; ist er fürs Konto neu, auch global und an Steam. Ist ein anderes Steam-Konto
## angemeldet als das des Spielstands (SteamBridge.foreign), bekommt es jeden, den die Firma jetzt neu verdient, auch wenn
## eine andere Firma ihn schon hat (Review PR #71). Vor dem Abgleich mit Steam steht das noch nicht fest: SteamBridge merkt ihn
## sich und entscheidet beim Abgleich.
static func _earn(id: String) -> void:
	unlocked[id] = true
	if not global_unlocked.has(id):
		global_unlocked[id] = true
		SteamBridge.unlock(id)
	elif SteamBridge.foreign or (SteamBridge.running and not SteamBridge.synced):
		SteamBridge.unlock(id)


## Stand zum Speichern und für den Server: frühere Erfolge stehen mit unter „frei“ (der Server behält sie ohnehin),
## die Bestwerte unter „besten“ (der Server lässt sie weg).
static func to_dict() -> Dictionary:
	return {"frei": unlocked.keys() + retired.keys(), "zahlen": stats.duplicate(), "listen": lists.duplicate(true),
		"besten": bests.duplicate()}


## Stand von anderswo dazunehmen (Server, Einstellungen): Erfolge und Listen vereinigen, bei Zahlen
## gilt die größere. Liefert die Erfolge, die dadurch neu dazukamen.
static func merge(data: Dictionary) -> Array:
	var added: Array = []
	var ids: Variant = data.get("frei", [])
	if ids is Array:
		for raw in ids:
			var id := str(RENAMED.get(str(raw), str(raw)))
			if get_entry(id).size() > 0:
				if not unlocked.has(id):
					unlocked[id] = true
					added.append(id)
			elif id in RETIRED:
				retired[id] = true
	var numbers: Variant = data.get("zahlen", {})
	if numbers is Dictionary:
		for key in numbers:
			if str(key) in STATS and (numbers[key] is int or numbers[key] is float):
				stats[str(key)] = maxi(int(stats.get(str(key), 0)), int(numbers[key]))
	var named: Variant = data.get("listen", {})
	if named is Dictionary:
		# Rahmen von vor 0.24 auf beiden Seiten festschreiben, bevor die Listen vereinigt werden: hier (_settle_frame) und
		# im Stand von anderswo (Figur in „helden“ ohne Effort in „siege“: mittel, wie frame_effort). Sonst senkte ein Sieg
		# auf niedrig von der einen Seite den alten Rahmen der anderen, je nach Reihenfolge des Abgleichs.
		var incoming: Array = named["siege"] if named.get("siege") is Array else []
		for hero in lists.get("helden", []):
			_settle_frame(str(hero))
		if named.get("helden") is Array:
			for raw in named["helden"]:
				var hero := str(Characters.RENAMED.get(str(raw), str(raw)))
				if not Efforts.LIST.any(func(effort: Dictionary) -> bool: return ("%s_%s" % [hero, effort["id"]]) in incoming):
					_remember("siege", "%s_%s" % [hero, Efforts.DEFAULT])
		for key in named:
			if str(key) in LISTS and named[key] is Array:
				for value in named[key]:
					var item := str(value)
					# Umbenannte Karten und Figuren zählen unter der neuen Kennung
					if str(key) == "karten":
						item = str(Maps.RENAMED.get(item, item))
					elif str(key) == "helden" or str(key) == "hausmarken":
						item = str(Characters.RENAMED.get(item, item))
					_remember(str(key), item)
	var best: Variant = data.get("besten", {})
	if best is Dictionary:
		for key in best:
			# Bestwerte gibt es für Erfolge und für die Bedingungen der Beschaffung (unter der Kennung der Waffe)
			var known := get_entry(str(key)).size() > 0 or Unlocks.WEAPONS.has(str(key))
			if known and (best[key] is int or best[key] is float):
				bests[str(key)] = maxf(float(bests.get(str(key), 0.0)), float(best[key]))
	# Vor 0.14 gab es keinen Effort: Wer schon Feierabend hatte, hatte ihn auf mittel (schaltet hoch frei)
	if unlocked.has("FIRST_WIN") and not lists.has("efforts"):
		lists["efforts"] = [Efforts.DEFAULT]
	# Vor 0.17 gab es nur die Heuschrecke als Endboss: Wer sie hatte, hat sie für „Hauptversammlung“
	if unlocked.has("BOSS_LOCUST"):
		_remember("endbosse", "locust")
	return added


## Einen Erfolg freischalten; true, wenn er neu ist. Steam erfährt es gleich, der Server beim nächsten
## Abgleich.
static func unlock(id: String) -> bool:
	if unlocked.has(id) or get_entry(id).is_empty():
		return false
	_earn(id)
	save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	_announce([id])
	return true


## Neue Runde: was während des Spiels freigeschaltet wird, gilt ab jetzt für diese Runde.
static func start_run() -> void:
	run_fresh = []


## Während der Runde, etwa jede Sekunde: Erfolge aus LIST, die schon feststehen, gleich freischalten und
## anzeigen, ebenso Bedingungen der Beschaffung merken (ohne Anzeige, das Ende der Runde nennt sie). Gleiche
## Bedeutung von result und mine wie bei record_run. Liefert die neuen Erfolge.
static func check_live(result: Dictionary, mine: Array) -> Array:
	if result.get("cheated", false):
		return []
	var members := _members(result, mine)
	var fresh: Array = []
	for entry in LIST:
		if entry.has("stat") or unlocked.has(entry["id"]) or not entry["check"][0] in LIVE:
			continue
		if _due(entry, result, members, {}):
			_earn(entry["id"])
			fresh.append(entry["id"])
	var procured := _note_weapons(result, members, false)
	if not fresh.is_empty() or procured:
		run_fresh.append_array(fresh)
		save_cached()
		if Profile.main != null:
			Profile.main.sync_achievements()
		_announce(fresh)
	return fresh


static func _announce(ids: Array) -> void:
	if announce.is_valid() and not ids.is_empty():
		announce.call(ids)


## Einen Wert in eine Liste aufnehmen (für Unlocks); gespeichert wird beim nächsten save_cached.
static func remember(list_name: String, value: String) -> void:
	_remember(list_name, value)


static func _remember(list_name: String, value: String) -> void:
	var values: Array = lists.get(list_name, [])
	if not value in values:
		values.append(value)
	lists[list_name] = values


## Die Figuren an diesem Gerät aus der Zusammenfassung (mine: ihre Nummern).
static func _members(result: Dictionary, mine: Array) -> Array:
	var team: Array = result.get("team", [])
	var members: Array = []
	for index in mine:
		if int(index) < team.size():
			members.append(team[int(index)])
	return members


## Ende einer Runde: Statistiken und Listen fortschreiben, dann alle Erfolge prüfen. result ist die
## Zusammenfassung (Game.summary, online die vom Server), mine die Nummern der Figuren an diesem Gerät
## (allein und im Koop an einem Gerät alle, online die eigene). context: online, trained (hatte die
## eigene Figur Weiterbildung), track (Kennung der Vibes), cache (verdienter Token-Cache mit
## Spesenkonto). Liefert die neuen Erfolge.
static func record_run(result: Dictionary, mine: Array, context: Dictionary) -> Array:
	# Mit Testtasten (nur in Debug-Fassungen) zählt die Runde nicht
	run_frames = []
	if result.get("cheated", false):
		return []
	var members := _members(result, mine)
	# Rahmen vorher: Stände von vor 0.24 zuerst festschreiben (_settle_frame), solange „helden“ diese Runde noch nicht
	# kennt
	var frames_before := {}
	for member in members:
		var hero := str(member.get("hero", ""))
		_settle_frame(hero)
		frames_before[hero] = frame_effort(hero)
	var won := bool(result.get("won", false))
	var map := str(result.get("map", "buero"))
	var counters: Dictionary = result.get("counters", {})
	var downed: Dictionary = result.get("downed", {})
	_add("RUNS", 1)
	_add("KILLS", int(result.get("kills", 0)))
	_add("TOKENS", int(result.get("tokens", 0)))
	_add("WINS", 1 if won else 0)
	_add("BOSSES", _bosses(downed))
	_add("ELITES", int(downed.get(ELITE, 0)))
	_add("MINUTEN", _minutes(float(result.get("time", 0.0))))
	for key in COUNTED:
		_add(key.to_upper(), int(counters.get(key, 0)))
	for member in members:
		var hero := str(member.get("hero", ""))
		if won:
			_remember("helden", hero)
		for evolution in member.get("evolutions", []):
			# Geheime Entwicklungen (Supercluster) zählen nicht: „Digitale Transformation“ bleibt bei elf
			if not Items.is_secret(str(evolution)):
				_remember("entwicklungen", str(evolution))
		# Hausmarke: die Figur hat ihre eigene Startwaffe entwickelt
		var info := Characters.get_hero(hero)
		if info["id"] == hero and str(Items.WEAPONS[info["weapon"]]["evolution"]) in member.get("evolutions", []):
			_remember("hausmarken", hero)
	# Endboss des Models erledigt (Erfolg „Hauptversammlung“)
	var finale := Maps.finale(map)
	if finale in FINALES and _downed(downed, finale):
		_remember("endbosse", finale)
	if won:
		_remember("karten", map)
		_remember("efforts", Efforts.clean(result.get("effort", Efforts.DEFAULT)))
		# Siege je Figur auf jedem Effort, je Karte ab hoch; ein Sieg zählt auch für die Stufen darunter
		for effort in Efforts.LIST:
			var level: String = effort["id"]
			if not _effort_at_least(result, level):
				continue
			if Efforts.index_of(level) >= Efforts.index_of(MASTERY):
				_remember("siege", "%s_%s" % [map, level])
			for member in members:
				_remember("siege", "%s_%s" % [str(member.get("hero", "")), level])
		for hero in frames_before:
			var now := frame_effort(hero)
			if Efforts.index_of(now) > Efforts.index_of(frames_before[hero]) or (frames_before[hero] == "" and now != ""):
				run_frames.append({"hero": hero, "effort": now})
	# Nur ein offenes Stück: Ein gesperrtes (Einstellungen aus einer älteren Fassung oder von Hand) schaltete sich sonst
	# selbst frei, die Liste zählt in Unlocks.vibe_open
	var track := str(context.get("track", ""))
	if track != "" and Unlocks.vibe_open(track):
		_remember("vibes", track)
	_note_bests(result, members)
	_note_weapons(result, members, true)
	var fresh: Array = []
	for entry in LIST:
		if not unlocked.has(entry["id"]) and _due(entry, result, members, context):
			_earn(entry["id"])
			fresh.append(entry["id"])
	SteamBridge.store(global_stats)
	save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	_announce(fresh)
	return fresh


static func _add(stat: String, amount: int) -> void:
	if amount > 0:
		stats[stat] = int(stats.get(stat, 0)) + amount
		global_stats[stat] = int(global_stats.get(stat, 0)) + amount
		SteamBridge.count(stat, amount)


## Erledigte Bosse (BOSSES, die Zwillinge einzeln) aus Game.downed, für die Statistik BOSSES.
static func _bosses(downed: Dictionary) -> int:
	var total := 0
	for key in BOSSES:
		total += int(downed.get(BOSSES[key], 0))
	return total


## Durchgehaltene Bürozeit in ganzen Minuten bis zu dieser Spielzeit (Statistik MINUTEN).
static func _minutes(time: float) -> int:
	return int(time * Fmt.OFFICE_PACE / 60.0)


## Was in den Überstunden zu den Statistiken über alle Runden dazukam: Zusammenfassung am Ende minus Stand um 17 Uhr
## (result „closing“ aus Game.start_overtime, online vom Koop-Server). RUNS und WINS nicht, die Runde zählte um 17 Uhr
## schon. Nur, was wirklich wuchs: Fehlt im Stand von 17 Uhr ein Wert oder kennt das Abbild nach einem
## Verbindungsabbruch die Zähler nicht (Game.overtime_cut_off), zählt dafür nichts. Liefert Statistik → Zuwachs.
static func overtime_gain(result: Dictionary) -> Dictionary:
	var closing: Dictionary = result.get("closing", {})
	var gain := {}
	if closing.is_empty():
		return gain
	var counters: Dictionary = result.get("counters", {})
	var downed: Dictionary = result.get("downed", {})
	var counters_before: Dictionary = closing.get("counters", counters)
	var downed_before: Dictionary = closing.get("downed", downed)
	gain["KILLS"] = int(result.get("kills", 0)) - int(closing.get("kills", result.get("kills", 0)))
	gain["TOKENS"] = int(result.get("tokens", 0)) - int(closing.get("tokens", result.get("tokens", 0)))
	gain["BOSSES"] = _bosses(downed) - _bosses(downed_before)
	gain["ELITES"] = int(downed.get(ELITE, 0)) - int(downed_before.get(ELITE, 0))
	gain["MINUTEN"] = _minutes(float(result.get("time", 0.0))) - _minutes(float(closing.get("time", result.get("time", 0.0))))
	for key in COUNTED:
		gain[key.to_upper()] = int(counters.get(key, 0)) - int(counters_before.get(key, 0))
	for stat in gain.keys():
		if int(gain[stat]) <= 0:
			gain.erase(stat)
	return gain


## Ende der Überstunden (EndPanel.commit_overtime, jede Runde einmal): Was seit 17 Uhr dazukam, geht in die
## Statistiken über alle Runden (overtime_gain), danach dürfen die Erfolge mit Statistik und die des Kontos (META)
## fallen wie bei check_meta, gemeldet an Steam und den Charakter-Code. Erfolge, Listen und Bestwerte einer Runde
## bleiben beim Stand von 17 Uhr (record_run), damit sich in Überstunden nichts erfarmen lässt. Die Statistiken sind
## Summen der ganzen Runde wie bei record_run (online also, was der Server für alle zählt, gebucht nur an diesem Gerät).
## Im Tagesauftrag und mit Testtasten zählt nichts. Liefert die neuen Erfolge.
static func record_overtime(result: Dictionary) -> Array:
	if result.get("cheated", false) or not result.get("daily", {}).is_empty():
		return []
	var gain := overtime_gain(result)
	for stat in gain:
		_add(stat, int(gain[stat]))
	var fresh: Array = []
	for entry in LIST:
		if unlocked.has(entry["id"]) or not (entry.has("stat") or entry["check"][0] in META):
			continue
		if _due(entry, {}, [], {}):
			_earn(entry["id"])
			fresh.append(entry["id"])
	if gain.is_empty() and fresh.is_empty():
		return fresh
	SteamBridge.store(global_stats)
	save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	_announce(fresh)
	return fresh


## Bestwerte für die Erfolge mit Prüfung „run“ fortschreiben, wenn die Runde zu Karte, Effort und Figur passt.
static func _note_bests(result: Dictionary, members: Array) -> void:
	for entry in LIST:
		var check: Array = entry.get("check", [])
		if check.size() < 2 or check[0] != "run" or not _run_where(check[1], result, members):
			continue
		var want: Dictionary = check[1]
		var value := _time_of(want, result)
		if want.has("kills"):
			value = float(result.get("kills", 0))
		elif want.has("chests"):
			value = float(result.get("counters", {}).get("chests", 0))
		bests[entry["id"]] = maxf(float(bests.get(entry["id"], 0.0)), value)


## Beschaffung: Waffen, deren Bedingung (Unlocks.WEAPONS) diese Runde erfüllt, kommen in die Liste „beschaffung“ (dann
## kann man sie kaufen); mit best auch der beste Versuch für den Stand in den Hinweisen (Achievements.bests unter der
## Kennung der Waffe). Liefert, ob eine dazukam.
static func _note_weapons(result: Dictionary, members: Array, best: bool) -> bool:
	var added := false
	for id in Unlocks.WEAPONS:
		var want: Dictionary = Unlocks.WEAPONS[id]["check"]
		if not _run_where(want, result, members):
			continue
		if best:
			bests[id] = maxf(float(bests.get(id, 0.0)), _attempt(want, result, members))
		if not id in lists.get("beschaffung", []) and _run_ok(want, result, members):
			_remember("beschaffung", id)
			added = true
	return added


## Wie weit eine Runde bei einer Prüfung „run“ kam: Stufe der Waffe (an der passenden Figur), Erledigte, Koffer
## oder Zeit.
static func _attempt(want: Dictionary, result: Dictionary, members: Array) -> float:
	if want.has("weapon"):
		var top := 0
		for member in members:
			if want.has("hero") and member.get("hero", "") != want["hero"]:
				continue
			if want["weapon"] in member.get("complete", []):
				return float(Unlocks.WEAPON_TOP)
			for weapon in member.get("weapons", []):
				if weapon.get("icon", "") == want["weapon"]:
					top = maxi(top, int(weapon.get("level", 0)))
		return float(top)
	if want.has("kills"):
		return float(result.get("kills", 0))
	if want.has("chests"):
		return float(result.get("counters", {}).get("chests", 0))
	return _time_of(want, result)


## Die Zeit einer Runde als Stand einer Bedingung (Bestwerte, Hinweise): Verlangt sie Feierabend (time ab 17 Uhr), kommt
## eine Niederlage nicht darüber hinaus, auch wenn die Uhr ab Ebene 2 mit dem Pflichttermin weiterlief (wie _run_ok);
## sonst stünde nach einer Niederlage um 18 Uhr „17:00/17:00“ da. Auf Ebene 1 endet jede Niederlage vor 17 Uhr.
static func _time_of(want: Dictionary, result: Dictionary) -> float:
	var value := float(result.get("time", 0.0))
	if value >= Game.RUN_LENGTH and float(want.get("time", 0.0)) >= Game.RUN_LENGTH and not bool(result.get("won", false)):
		return Game.RUN_LENGTH - 1.0
	return value


## Konto, Statistiken und Listen: nach jeder Änderung am Konto, nach einer Runde und nach einem Abgleich.
## Liefert die neuen Erfolge.
static func check_meta() -> Array:
	var fresh: Array = []
	for entry in LIST:
		if unlocked.has(entry["id"]):
			continue
		if (entry.has("stat") or entry["check"][0] in META) and _due(entry, {}, [], {}):
			if unlock(entry["id"]):
				fresh.append(entry["id"])
	return fresh


static func _due(entry: Dictionary, result: Dictionary, members: Array, context: Dictionary) -> bool:
	if entry.has("stat"):
		return int(stats.get(entry["stat"], 0)) >= int(entry["goal"])
	var check: Array = entry["check"]
	var won := bool(result.get("won", false))
	var time := float(result.get("time", 0.0))
	var counters: Dictionary = result.get("counters", {})
	var downed: Dictionary = result.get("downed", {})
	match check[0]:
		"win_map":
			return won and result.get("map", "") == check[1]
		"won_on":
			return ("%s_%s" % [check[1], check[2]]) in lists.get("siege", [])
		"wins_on":
			return _wins_on(check[1], check[2]) >= int(check[3])
		"effort_won":
			return lists.get("efforts", []).any(func(effort: Variant) -> bool: return Efforts.index_of(str(effort)) >= Efforts.index_of(check[1]))
		"list_full":
			return list_count(check[1]) >= int(check[2])
		"won":
			return won
		"time":
			return time >= float(check[1])
		"kills":
			return int(result.get("kills", 0)) >= int(check[1])
		"run":
			return _run_ok(check[1], result, members)
		"boss":
			return _downed(downed, check[1])
		"boss_before":
			# „finale“: der Endboss des Models dieser Runde
			var key: String = _finale(result) if check[1] == "finale" else check[1]
			return not result.is_empty() and _downed(downed, key) \
				and float(result.get("downed_at", {}).get(BOSSES[key], INF)) < float(check[2]) \
				and (check.size() < 4 or _effort_at_least(result, check[3]))
		"all_bosses":
			# Alle Bosse, die in dieser Runde kommen: von den Endbossen nur der des Models
			return not result.is_empty() and (check.size() < 2 or _effort_at_least(result, check[1])) \
				and BOSSES.keys().all(func(key: String) -> bool: return ((key in FINALES or key in TREE_FINALES) and key != _finale(result)) 					or _downed(downed, key))
		"twins_split":
			return _downed(downed, "twins") and int(counters.get("twins_split", 0)) >= 1
		"counter":
			return int(counters.get(check[1], 0)) >= int(check[2])
		"hodl":
			# Krypto-Wal (beide Hälften) erledigt, und kein Rug Pull hat eine Figur weggezogen (Whale, Zähler „rugged“)
			return _downed(downed, "wal") and int(counters.get("rugged", 0)) == 0
		"dry_win":
			# Steueroase: Feierabend, und keine Figur stand je im Wasser (TideRule, Zähler „wet“)
			return won and result.get("map", "") == "oase" and int(counters.get("wet", 0)) == 0
		"audit":
			# Die Holding (letzte Schachtel) erledigt, mindestens check[1] % ihres Schadens in der Betriebsprüfung (Holding)
			return _downed(downed, "holding") and int(counters.get("audit_share", 0)) >= int(check[1])
		"no_rig_win":
			# Mining-Halle: Feierabend, und kein Miner hat ein Rig fertig gebaut (Mining, Zähler „rigs“)
			return won and result.get("map", "") == "halle" and int(counters.get("rigs", 0)) == 0
		"evolution":
			return members.any(func(m: Dictionary) -> bool: return check[1] in m.get("evolutions", []))
		"evolutions":
			return members.any(func(m: Dictionary) -> bool: return m.get("evolutions", []).size() >= int(check[1]))
		"fusions":
			return members.any(func(m: Dictionary) -> bool: return m.get("fusions", []).size() >= int(check[1]))
		"set":
			return members.any(func(m: Dictionary) -> bool: return check[1] in m.get("sets", []))
		"sets":
			return members.any(func(m: Dictionary) -> bool: return m.get("sets", []).size() >= int(check[1]))
		"level":
			return int(result.get("level", 0)) >= int(check[1])
		"cache_total":
			return Profile.earned_total() >= int(check[1])
		"cache_run":
			return int(context.get("cache", 0)) >= int(check[1])
		"skills_any":
			# Eine Fähigkeit, keine beschaffte Waffe (waffe_<id>, seit 0.17)
			return Skills.LIST.any(func(skill: Dictionary) -> bool: return Profile.real_level(skill["id"]) > 0)
		"skill_max":
			return Skills.LIST.any(func(skill: Dictionary) -> bool: return Profile.real_level(skill["id"]) >= int(skill["max"]))
		"skills_all":
			return Skills.LIST.all(func(skill: Dictionary) -> bool: return Profile.real_level(skill["id"]) >= int(skill["max"]))
		"coop_local_win":
			return won and not context.get("online", false) and int(result.get("players", 1)) >= 2
		"online":
			return context.get("online", false) and not result.is_empty()
		"online_win":
			return won and context.get("online", false)
		"online_four":
			return context.get("online", false) and int(result.get("players", 1)) >= 4
		"rescue":
			return int(counters.get("rescues", 0)) >= 1 and int(result.get("players", 1)) >= 2
		"no_pizza_win":
			# Pizzen, die das Spiel ohne Wahl gegeben hat (Extra ohne Fenster, Koffer voller Extras), zählen nicht
			return won and not result.is_empty() and (check.size() < 2 or _effort_at_least(result, check[1])) \
				and int(counters.get("pizzas", 0)) - int(counters.get("pizzas_auto", 0)) <= 0
		"no_training_win":
			return won and not context.get("trained", true) and (check.size() < 2 or _effort_at_least(result, check[1]))
		"no_chest_win":
			return won and not result.is_empty() and int(counters.get("chests", 0)) == 0
		"steady":
			return won and _effort_at_least(result, check[1]) \
				and members.any(func(m: Dictionary) -> bool: return float(m.get("lowest", 0.0)) >= float(check[2]))
		"untouched":
			return won and members.any(func(m: Dictionary) -> bool: return float(m.get("last_hit", Game.RUN_LENGTH)) < float(check[1]))
		"early_loss":
			return not result.is_empty() and not won and time < EARLY
		"late_loss":
			return not won and time >= LATE
		"locust_loss":
			return not result.is_empty() and not won and _downed(downed, _finale(result))
		"dana_revive":
			return members.any(func(m: Dictionary) -> bool: return m.get("hero", "") == "dana" and int(m.get("revived", 0)) >= 1)
		"skill_revive":
			return members.any(func(m: Dictionary) -> bool: return m.get("skill_revive", false))
	return false


## Erledigt? Die Zwillinge und der Krypto-Wal (zwei Hälften nach dem Halving) zählen erst, wenn beide raus sind.
## Unbekannte Schlüssel (Endbosse der Rohbauten ab Ebene 2) zählen nie.
static func _downed(downed: Dictionary, key: String) -> bool:
	return int(downed.get(BOSSES.get(key, ""), 0)) >= (2 if key == "twins" or key == "wal" else 1)


## Der Endboss der Runde (Schlüssel in BOSSES), nach dem Model.
static func _finale(result: Dictionary) -> String:
	return Maps.finale(str(result.get("map", "buero")))


## Lief die Runde mindestens auf diesem Effort?
static func _effort_at_least(result: Dictionary, effort: String) -> bool:
	return Efforts.index_of(Efforts.clean(result.get("effort", Efforts.DEFAULT))) >= Efforts.index_of(effort)


## Wie viele Einträge einer Liste für „list_full“ zählen: bei den Figuren („helden“, „hausmarken“) keine, die erst
## später spielbar wurden (nicht in Characters.STAFF, etwa John), bei den Entwicklungen keine später dazugekommenen
## (Items.LATE_EVOLUTIONS, die Heatmap). So bleiben „Die ganze Abteilung“, „Hausmarke“ und „Digitale Transformation“ bei
## den zehn Figuren und elf Entwicklungen (chrizz, 28.10.2026: nichts wird leichter oder schwerer); was schon in den Listen
## steht, zählt wie bisher. Die anderen Listen ganz.
static func list_count(name: String) -> int:
	var values: Array = lists.get(name, [])
	var later: Array = []
	if name == "helden" or name == "hausmarken":
		later = Characters.playable().map(func(hero: Dictionary) -> String: return hero["id"]).filter(
			func(id: String) -> bool: return not id in Characters.STAFF)
	elif name == "entwicklungen":
		later = Items.LATE_EVOLUTIONS
	if later.is_empty():
		return values.size()
	return values.filter(func(value: Variant) -> bool: return not str(value) in later).size()


## Der höchste Effort, auf dem diese Figur Feierabend gemacht hat (Kennung aus Efforts.LIST), sonst "": die Farbe ihres
## Rahmens in der Figurenwahl. Bis 0.23 merkte „siege“ je Figur nur hoch und max; wer mit ihr sonst Feierabend hatte
## (nur in „helden“), hatte ihn fast immer auf mittel (niedrig bot das Spiel erst nach frühen Toden an), so zählt es.
static func frame_effort(hero: String) -> String:
	var won: Array = lists.get("siege", [])
	for k in range(Efforts.LIST.size() - 1, -1, -1):
		var level: String = Efforts.LIST[k]["id"]
		if ("%s_%s" % [hero, level]) in won:
			return level
	return Efforts.DEFAULT if hero in lists.get("helden", []) else ""


## Stand von vor 0.24 festschreiben, bevor eine Runde dazukommt: Eine Figur mit Feierabend ohne Effort in „siege“
## bekommt dort mittel (wie frame_effort), damit ein späterer Sieg auf niedrig ihren Rahmen nicht senkt.
static func _settle_frame(hero: String) -> void:
	if hero in lists.get("helden", []) and not Efforts.LIST.any(
			func(effort: Dictionary) -> bool: return ("%s_%s" % [hero, effort["id"]]) in lists.get("siege", [])):
		_remember("siege", "%s_%s" % [hero, Efforts.DEFAULT])


## Wie viele Figuren („helden“) oder Karten („karten“) einen Sieg auf diesem Effort (oder höher) haben. Figuren nur die
## zehn bisherigen (Characters.STAFF; Führungsteam und Vorstand meinen sie, John zählt dort nicht), Karten nur die vier
## Orte der Ebene 1 (Maps.TREE[0]): „An allen vier Orten“ meint sie, ein Sieg im Kartenbaum zählt dort nicht.
static func _wins_on(kind: String, effort: String) -> int:
	var won: Array = lists.get("siege", [])
	var total := 0
	var items: Array = Characters.STAFF if kind == "helden" else Maps.TREE[0]
	for item in items:
		if ("%s_%s" % [item, effort]) in won:
			total += 1
	return total


## Passt die Runde zu Karte, Effort und Figur einer Prüfung „run“?
static func _run_where(want: Dictionary, result: Dictionary, members: Array) -> bool:
	if result.is_empty():
		return false
	if want.has("map") and str(result.get("map", "")) != want["map"]:
		return false
	if want.has("effort") and not _effort_at_least(result, want["effort"]):
		return false
	if want.has("hero") and not members.any(func(m: Dictionary) -> bool: return m.get("hero", "") == want["hero"]):
		return false
	return true


## Ist die Bedingung einer Prüfung „run“ in dieser Runde erfüllt?
static func _run_ok(want: Dictionary, result: Dictionary, members: Array) -> bool:
	if not _run_where(want, result, members):
		return false
	if want.has("time") and float(result.get("time", 0.0)) < float(want["time"]):
		return false
	# Bis 17 Uhr heißt Feierabend: Ab Ebene 2 läuft die Uhr mit dem Pflichttermin weiter, eine Niederlage danach zählt nicht
	if want.has("time") and float(want["time"]) >= Game.RUN_LENGTH and not bool(result.get("won", false)):
		return false
	if want.has("kills") and int(result.get("kills", 0)) < int(want["kills"]):
		return false
	if want.has("chests") and int(result.get("counters", {}).get("chests", 0)) < int(want["chests"]):
		return false
	if want.has("boss") and not _downed(result.get("downed", {}), want["boss"]):
		return false
	if want.has("weapon") and _attempt(want, result, members) < float(Unlocks.WEAPON_TOP):
		return false
	return true


## Bild eines Erfolgs: [Textur, Ausschnitt] aus den vorhandenen Bildern (Figur, Gegner, Boss,
## Bildzeichen, Kleinteil, Postkarte der Karte). Figuren zeigt es bis zur Brust, mit whole ganz (für die
## Bilder von tools/steam_export.gd).
static func picture(entry: Dictionary, whole := false) -> Array:
	var pic: Array = entry["pic"]
	var height := 32 if whole else 26
	match pic[0]:
		"hero":
			var texture := Characters.texture(pic[1])
			return [texture, Rect2(0, 0, 24, mini(texture.get_height(), height))]
		"enemy":
			var kind := _enemy_kind(pic[1])
			return [Art.ENEMIES, Rect2(0, int(EnemyTypes.TYPES[kind]["row"]) * 32, 24, height)]
		"cfo":
			return [Art.CFO, Rect2(0, 0, 24, height)]
		"locust":
			return [Art.LOCUST, Rect2(0, 0, 32, 40 if whole else 32)]
		"outsourcer", "liquidator":
			return [Art.OUTSOURCER if pic[0] == "outsourcer" else Art.LIQUIDATOR, Rect2(0, 0, 24, height)]
		"board":
			return [Art.BOARD, Rect2(0, 0, 24, height)]
		"hyperscaler":
			return [Art.HYPERSCALER, Rect2(0, 0, 24, height)]
		"whale":
			# Ein Wal ist breiter als hoch: ganzes Bild (40 × 32)
			return [Art.WHALE, Rect2(0, 0, Art.WHALE.get_width() / Enemies.COLUMNS, 32)]
		"ceo_leder":
			return [Art.CEO_LEDER, Rect2(0, 0, 24, height)]
		"avatar_ceo":
			# Der Avatar-CEO (echt, mit Beinen): ganzes Bild 40 × 40
			return [Art.AVATAR_CEO, Rect2(0, 0, 40, 40)]
		"holding":
			# Der Tresor der Holding ist breiter als hoch: ganzes Bild (40 × 32)
			return [Art.HOLDING, Rect2(0, 0, Art.HOLDING.get_width() / Enemies.COLUMNS, 32)]
		"snack", "crate", "champagne", "rig":
			var texture: Texture2D = {"snack": Art.SNACK, "crate": Art.CRATE, "champagne": Art.CHAMPAGNE, "rig": Art.RIG}[pic[0]]
			var top: int = 0 if whole else {"snack": 4, "crate": 8, "champagne": 2, "rig": 3}[pic[0]]
			return [texture, Rect2(0, top, 24, 32 - top)]
		"item":
			return [Art.ITEMS, Art.item_rect(pic[1])]
		"map":
			var card := Art.postcard(pic[1])
			var region := card.region
			return [Art.MAPS, Rect2(region.position.x + (region.size.x - region.size.y) / 2.0, region.position.y, region.size.y, region.size.y)]
	return [Art.ICONS, Art.cell_rect(AtlasIndex.ICONS[pic[1]])]


static func texture(entry: Dictionary) -> AtlasTexture:
	var pic := picture(entry)
	var atlas := AtlasTexture.new()
	atlas.atlas = pic[0]
	atlas.region = pic[1]
	return atlas


## Bild für ein 16er-Feld im Raster der Erfolge, pixelgenau: Bildzeichen ganz; Figuren, Gegner und Automaten als
## 16 × 16-Ausschnitt oben mittig (Kopf); Heuschrecke (32) und Postkarten (64) quadratisch mittig, die auf genau 1/2
## bzw. 1/4 schrumpfen. Steam-Bilder und Hinweise nutzen weiter texture().
static func cell_texture(entry: Dictionary) -> AtlasTexture:
	var atlas := texture(entry)
	var region := atlas.region
	var side := 16.0
	for size in [64.0, 32.0]:
		if region.size.x >= size and region.size.y >= size:
			side = size
			break
	atlas.region = Rect2(region.position.x + floorf((region.size.x - side) / 2.0), region.position.y, side, side)
	return atlas


static func _enemy_kind(name: String) -> int:
	match name:
		"junior":
			return EnemyTypes.JUNIOR
		"bro":
			return EnemyTypes.BRO
		"krypto":
			return EnemyTypes.KRYPTO
		"berater":
			return EnemyTypes.BERATER
		"banker":
			return EnemyTypes.BANKER
		"pe":
			return EnemyTypes.PE
		"hedge":
			return EnemyTypes.HEDGE
		"gier":
			return EnemyTypes.GIER
		"twin_blue":
			return EnemyTypes.TWIN_BLUE
		"ceo":
			return EnemyTypes.CEO
		"orchestrator":
			return EnemyTypes.ORCHESTRATOR
		"yacht_investor":
			return EnemyTypes.YACHT_INVESTOR
	return EnemyTypes.BRO
