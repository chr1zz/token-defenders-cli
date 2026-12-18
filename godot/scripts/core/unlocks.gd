class_name Unlocks
## Freischaltungen: Zu Anfang sind Marius, Frank und Chris, das Großraumbüro und die Efforts niedrig und
## mittel offen. Figuren und Karten kommen mit Erfolgen dazu (Kennungen aus Achievements; bei mehreren
## reicht einer), höhere Efforts mit einem Feierabend auf der Stufe darunter (Liste „efforts“ in
## Achievements). Was einmal offen war und im Titelbild angesehen wurde (Einstellung „gesehen“), bleibt
## offen, auch wenn sich die Bedingungen ändern; beim Umstieg auf neue Regeln zählt dafür auch, was nach den
## früheren offen war (0.14: OLD_HEROES, OLD_MAPS; 0.15: HEROES_015, MAPS_015, EARLIEST_015). Gilt nur fürs
## Titelbild: Spiel und Koop-Server prüfen nichts. Dazu seit 0.17 die Bedingungen der Waffen (WEAPONS), nach denen
## man sie in der Beschaffung kaufen kann; in der Runde zählt nur, was gekauft ist (Skills.in_arsenal). Seit 0.33 der
## Turbo, frei nach dem ersten Feierabend (turbo_open). Und die Vibes (VIBES): Zu Anfang läuft nur die Chiptune, die
## anderen Stücke kommen mit Erfolgen dazu; gesperrt sind sie nur beim Wählen und Weiterschalten (Titelbild, Sfx._skip),
## nie beim Abspielen.
##
## Kartenbaum (Maps.TREE, ab Ebene 2): Ein Model darunter öffnet sich, wenn beide Eltern geschafft sind (Feierabend auf
## beliebigem Effort, map_won; Entscheidung chrizz 2026-10-20) UND genug Runden gespielt sind (TREE_EARLIEST); anders als
## sonst gilt hier nicht eine von mehreren Bedingungen, sondern alle. Noch nicht gebaute (Maps.PLANNED) bleiben zu.

## Seit 0.16 hat jede Figur eine eigene Bedingung auf einer bestimmten Karte, passend zur Figur, und alles
## verteilt sich über etwa 40 Runden (bis 0.15 war nach etwa 12 Runden alles offen, die echten Runden zeigten:
## Menschen gewinnen viel leichter als der Autopilot). Timo, der Berater, kommt mit drei Aktenkoffern im
## Großraumbüro; Niklas, der Chef von Chris, wenn Chris dort bis 14 Uhr durchhält; Mats, wenn im Rechenzentrum
## die Synergie-Zwillinge fallen; Anouk, die Sysadmin, wenn das Rechenzentrum auf hoch bis 14 Uhr läuft; Naomi,
## die jeden Termin im Griff hat, wenn der CEO in der Geisterfabrik nicht entkommt; Dana aus der
## Personalabteilung mit einer Kündigungswelle in der Konzernzentrale (5.000 Finance Bros in einer Runde);
## Ricarda aus dem Accounting, wenn dort der CFO auf hoch fällt. Seit 0.21 John, der Cybersecurity-Berater, mit
## Feierabend im Rechenzentrum (jeder Effort; der vorhandene Erfolg „Kühler Kopf“, kein neuer). Danach, wieder mit
## vorhandenen Erfolgen und für alle, die sie schon haben, sofort: Leonie, die Werkstudentin, deren Namensschild jede Tür
## kennt, mit Feierabend in der Konzernzentrale („Marmor-Moment“, jeder Effort), Hendrik aus der Poststelle mit dem
## Übergepäck (20 Aktenkoffer in einer Runde in der Konzernzentrale). Nicht genommen: „Probezeit bestanden“ (10 Runden)
## ist schon die Bedingung der Blasmusik (Vibes schalten nie Figuren frei, test_vibes_catalog) und keine Aufgabe auf einer
## Karte; „Beraterkoffer“ ist Timos eigene Bedingung und käme schon mit dem ersten Feierabend im Büro. Dann Svenja, die
## Office-Managerin, mit dem letzten freien Erfolg „Abgeschaltet“ (auf dem Cloud-Campus auf hoch den Hyperscaler abschalten:
## Wer das Büro zusammenhält, zieht auch der Cloud den Stecker), und Jule, die Projektmanagerin, mit „Terminsache“ (den
## Golden-Parachute-CEO in der Geisterfabrik erwischen, bevor er sich absetzt: Sie hat jeden Meilenstein im Blick), derselben
## Bedingung wie Naomi. Seitdem dürfen sich Figuren eine Bedingung teilen (chrizz 02.11.2026: „Figuren dürfen sich
## Bedingungen teilen“; die vorhandenen Erfolge waren aufgebraucht, neue gäbe es nur gegen ausgemusterte, es bleiben genau
## 100): höchstens zwei je Erfolg und mit verschiedenen Mindestrunden (EARLIEST), damit nicht zwei auf einmal kommen
## (test_unlocks). Beide Erfolge gibt es schon lange: Wer sie hat, hat Jule und Svenja sofort. Domir, der Information
## Security Consultant (ganz neu, 03.11.2026), teilt sich „Kühler Kopf“ (Feierabend im Rechenzentrum) mit John: Wo die
## Server stehen, sind die Sicherheitsleute. Er kommt aber viel später (EARLIEST), und wer dort schon Feierabend gemacht hat,
## hat ihn sofort, sobald genug Runden gespielt sind. Ilse, der Agile Coach (vorher geplant, 05.12.2026), teilt sich
## „Synergien gehoben“ (die Synergie-Zwillinge im Rechenzentrum) mit Mats: Ein Agile Coach hebt Synergien. Wer die Zwillinge
## schon erledigt hat, hat sie sofort, sobald genug Runden gespielt sind. Rosa, die Product Owner (vorher geplant,
## 05.12.2026), bekommt „Realitätscheck“ (im Metaverse auf hoch den Avatar-CEO erledigen), den bisher keine Figur nutzte: Die
## Product Owner holt den Hype auf den Boden. Ben, der Facility-Manager (vorher geplant, 05.12.2026), bekommt „Licht aus“
## (Feierabend in der Geisterfabrik), den bisher nur die Konzernzentrale nutzte (keine Figur): Der Facility-Manager macht
## das Licht aus. Auch über HERO_WINS, wer dort schon Feierabend gemacht hat, hat ihn, sobald genug Runden gespielt sind.
## Henno, der Streamer (ganz neu wie Domir, 05.12.2026), teilt sich die „Kündigungswelle“ (5.000 Finance Bros in einer Runde
## in der Konzernzentrale) mit Dana: Sein Hype-Train lebt von Erledigten, 5.000 in einer Runde sind der Hype, auf den der
## Chat wartet. Wer die Kündigungswelle schon hat, hat ihn sofort, sobald genug Runden gespielt sind.
const HEROES := {"timo": ["BUERO_CHESTS_3"], "niklas": ["CHRIS_BUERO_1400"], "mats": ["RECHENZENTRUM_TWINS"],
	"anouk": ["RECHENZENTRUM_HOCH_1400"], "naomi": ["FABRIK_CEO"], "dana": ["ZENTRALE_KILLS_5000"],
	"ricarda": ["ZENTRALE_CFO_HOCH"], "john": ["WIN_RECHENZENTRUM"], "leonie": ["WIN_ZENTRALE"],
	"hendrik": ["ZENTRALE_CHESTS_20"], "jule": ["FABRIK_CEO"], "svenja": ["CAMPUS_HYPER_HOCH"], "domir": ["WIN_RECHENZENTRUM"],
	"ilse": ["RECHENZENTRUM_TWINS"], "rosa": ["METAVERSE_CEO_HOCH"], "ben": ["WIN_FABRIK"], "henno": ["ZENTRALE_KILLS_5000"],
	"yusuf": ["ZENTRALE_CFO_HOCH"], "jannik": ["WIN_ZENTRALE"], "malte": ["RECHENZENTRUM_HOCH_1400"],
	"okan": ["WIN_FABRIK"], "greta": ["CAMPUS_HYPER_HOCH"],
	"mia": ["METAVERSE_CEO_HOCH"]}
## Figuren, die auch jeder Feierabend auf einer Karte öffnet, der in der Liste „karten“ steht (wie im Kartenbaum, ohne die
## Bestleistungen in Records): So bekommt John (Leonie) sofort, wer dort schon vor dem Update Feierabend gemacht hat, auch
## wenn der Erfolg dazu fehlt (rückwirkend aus dem gespeicherten Stand, chrizz 28.10.2026). Domir mit derselben Bedingung
## wie John ebenso, Ben mit der Geisterfabrik, Jannik (chrizz 13.12.2026) mit der Konzernzentrale wie Leonie, Okan
## (vorläufig, chrizz entscheidet) mit der Geisterfabrik wie Ben.
const HERO_WINS := {"john": "rechenzentrum", "leonie": "zentrale", "domir": "rechenzentrum", "ben": "fabrik",
	"jannik": "zentrale", "okan": "fabrik"}
## Die Karten sind eine Kette: Feierabend im Rechenzentrum öffnet die Geisterfabrik, Feierabend dort die
## Konzernzentrale. Das Rechenzentrum selbst kommt schon mit 14 Uhr (im Großraumbüro, sonst ist nichts offen),
## weil der erste Feierabend bei vielen erst nach zehn und mehr Runden kommt und es vorher etwas Neues geben soll.
const MAPS := {"rechenzentrum": ["TIME_1400"], "fabrik": ["WIN_RECHENZENTRUM"], "zentrale": ["WIN_FABRIK"]}
## Frühestens nach so vielen Runden (Statistik RUNS), auch wenn der Erfolg schon da ist. Wer gut spielt, schafft
## die Bedingungen viel früher; so kommt trotzdem alle paar Runden etwas Neues, die erste Figur nach Runde 3,
## die letzte nach Runde 40. Wer langsamer vorankommt, für den zählen die Bedingungen, nicht diese Zahlen.
## John (seit 0.21) wie das Rechenzentrum selbst: Feierabend dort geht ohnehin erst danach, er kommt also gleich mit dem
## ersten, und wer das schon geschafft hat, hat ihn sofort. Leonie und Hendrik brauchen die Konzernzentrale (offen frühestens
## nach Runde 20): Leonie in der Lücke nach Naomi, Hendrik (20 Koffer dort sind schwerer als ein Feierabend) zwischen Dana
## und Ricarda, beide nicht in einer Runde der Vibes (Unlocks.VIBES, test_vibes_catalog). Jule teilt sich die Bedingung mit
## Naomi und kommt in der nächsten Lücke danach (nach Leonie), Svenja als letzte: Der Cloud-Campus öffnet frühestens nach
## Runde 25 (TREE_EARLIEST), und auf hoch den Hyperscaler abzuschalten ist das Schwerste von allen. Domir teilt sich die
## Bedingung mit John, kommt aber erst in der Lücke nach Jule (28, keine Runde der Vibes): Feierabend im Rechenzentrum
## haben die meisten bis dahin längst, er kommt also wie eine eigene Stufe. Ilse teilt sich die Bedingung mit Mats (10) und
## kommt in der Lücke nach Anouk (18, keine Runde der Vibes). Rosa als letzte Figur (50, keine Runde der Vibes): Das
## Metaverse öffnet frühestens nach Runde 40 (TREE_EARLIEST), und dort auf hoch den Avatar-CEO zu erledigen ist schwerer
## als alles davor. Ben nach Dana (32, keine Runde der Vibes, die Big-Beat-Runde ist 33): Feierabend in der Geisterfabrik
## haben die meisten bis dahin längst (er öffnet ja schon die Konzernzentrale), er kommt also wie eine eigene Stufe.
## Henno nach Rosa als letzte Figur (55, keine Runde der Vibes): Die Kündigungswelle (Dana, 30) haben die meisten bis dahin
## längst, er kommt also wie eine eigene Stufe zwischen Rosa (50) und der Singularität (TREE_EARLIEST[3], 60).
## Yusuf, Jannik und Malte (Zweig figuren-yjm, bestätigt von chrizz am 13.12.2026) teilen sich Erfolge, die bisher je
## eine Figur öffneten, und kommen nach Henno, je in einer Lücke ohne Vibe und ohne Ebene des Kartenbaums: Yusuf, der
## Controller, mit dem „Jahresabschluss“ (CFO in der Konzernzentrale auf hoch, wie Ricarda) nach 58 Runden; Jannik, der
## Headhunter, mit dem „Marmor-Moment“ (Feierabend in der Konzernzentrale, wo die Leute sitzen, die er abwirbt; wie Leonie,
## auch über HERO_WINS) nach 63; Malte, der Druckerbeauftragte, mit „Hochverfügbar“ (im Rechenzentrum auf hoch bis 14 Uhr:
## Drucker, die nie ausfallen; wie Anouk) nach 66. Wer das jeweils geschafft hat, hat sie sofort, sobald genug Runden
## gespielt sind; sie kommen also wie eigene Stufen nach der Singularität (60) und ihrem Stück (61).
## Okan, Greta und Mia (Zweig figuren-ogm, 13.12.2026; vorläufig, chrizz entscheidet) ebenso nach Malte, je drei Runden
## Abstand: Okan, die Haustechnik, mit „Licht aus“ (Feierabend in der Geisterfabrik, wo es tropft und brummt; wie Ben, der
## Facility-Manager, auch über HERO_WINS) nach 69; Greta, die Sicherheitsbeauftragte, mit „Abgeschaltet“ (Hyperscaler auf
## hoch: Not-Aus fürs Rechenzentrum der Cloud; wie Svenja) nach 72; Mia, Social Media, mit „Realitätscheck“ (Avatar-CEO
## auf hoch im Metaverse; wie Rosa) nach 75.
const EARLIEST := {"timo": 3, "rechenzentrum": 5, "john": 5, "niklas": 7, "mats": 10, "fabrik": 12, "anouk": 15,
	"ilse": 18, "zentrale": 20, "naomi": 22, "leonie": 24, "jule": 26, "domir": 28, "dana": 30, "ben": 32, "hendrik": 35, "ricarda": 40, "svenja": 45,
	"rosa": 50, "henno": 55, "yusuf": 58, "jannik": 63, "malte": 66,
	"okan": 69, "greta": 72, "mia": 75}
## Kartenbaum: so viele Runden mindestens je Ebene (Index wie Maps.TREE), zusätzlich zu beiden Eltern; eigene Liste,
## weil EARLIEST nur Figuren und Karten mit Erfolgen kennt (test_catalog)
const TREE_EARLIEST := [0, 25, 40, 60]
## Effort: auf welcher Stufe (oder einer höheren) man vorher Feierabend gemacht haben muss
const EFFORTS := {"hoch": "mittel", "max": "hoch"}
## Waffen (seit 0.17): Zu Anfang bietet der Aufstieg nur LAN-Kabel, Funkmaus, Ping und Firewall an
## (Skills.OPEN_WEAPONS), dazu die Startwaffe der Figur. Jede andere Waffe hat hier eine Bedingung; ist sie
## erfüllt, kauft man die Waffe in der Beschaffung (Teil der Weiterbildung) mit Token-Cache (Skills.WEAPONS), danach
## steht sie im Pool jeder Figur (Inventory.in_pool). Bedingungen sind Prüfungen wie „run“ bei den Erfolgen (map,
## effort, hero, time, kills, chests, boss, dazu weapon: diese Waffe in der Runde auf höchster Stufe), jede eine
## Leistung in einer Runde, nichts zum Grinden; erfüllt steht in der Liste „beschaffung“ (Achievements, mit dem
## Charakter-Code abgeglichen). Zwei kommen früh und ohne neue Figur: der Aktenordner mit dem ersten Aktenkoffer,
## die Kaffeetasse gegen das Nachmittagstief um 14 Uhr. Die anderen hängen an der Figur, die mit der Waffe
## startet, und kommen so verteilt wie die Figuren (Timo nach Runde 3 bis Ricarda nach Runde 40): erst zeigen, was
## die Waffe kann, dann die Lizenz fürs ganze Team. Reihenfolge wie in der Beschaffung.
const WEAPONS := {
	"aktenordner": {"text": "Einen Aktenkoffer öffnen.", "check": {"chests": 1}},
	"kaffeetasse": {"text": "Bis 14 Uhr durchhalten.", "check": {"time": 562.5}},
	"shell_skript": {"text": "Mit Timo das Shell-Skript auf Stufe 8 bringen.", "check": {"hero": "timo", "weapon": "shell_skript"}},
	"zwangsupdate": {"text": "Mit Niklas im Rechenzentrum bis 12 Uhr durchhalten.",
		"check": {"hero": "niklas", "map": "rechenzentrum", "time": 337.5}},
	"risikomatrix": {"text": "Mit John die Risikomatrix auf Stufe 8 bringen.", "check": {"hero": "john", "weapon": "risikomatrix"}},
	"disketten": {"text": "Mit Anouk die Disketten auf Stufe 8 bringen.", "check": {"hero": "anouk", "weapon": "disketten"}},
	# Ilse kommt nach Anouk (Runde 18), ihr Daily Stand-up also zwischen Disketten und Namensschild
	"standup": {"text": "Mit Ilse das Daily Stand-up auf Stufe 8 bringen.", "check": {"hero": "ilse", "weapon": "standup"}},
	"namensschild": {"text": "Mit Leonie das Namensschild auf Stufe 8 bringen.", "check": {"hero": "leonie", "weapon": "namensschild"}},
	"laserpointer": {"text": "Mit Jule den Laserpointer auf Stufe 8 bringen.", "check": {"hero": "jule", "weapon": "laserpointer"}},
	# Domir kommt nach Jule (Runde 28), seine Mail also zwischen Laserpointer und Bluescreen
	"phishing": {"text": "Mit Domir die Phishing-Mail auf Stufe 8 bringen.", "check": {"hero": "domir", "weapon": "phishing"}},
	"bluescreen": {"text": "Mit Dana den Golden-Parachute-CEO erwischen, bevor er sich absetzt.", "check": {"hero": "dana", "boss": "ceo"}},
	# Ben kommt nach Dana (Runde 32), sein Saugroboter also zwischen Bluescreen und Tacker
	"saugroboter": {"text": "Mit Ben den Saugroboter auf Stufe 8 bringen.", "check": {"hero": "ben", "weapon": "saugroboter"}},
	"tacker": {"text": "Mit Hendrik den Tacker auf Stufe 8 bringen.", "check": {"hero": "hendrik", "weapon": "tacker"}},
	"abschreibung": {"text": "Mit Ricarda Feierabend machen.", "check": {"hero": "ricarda", "time": 900.0}},
	# Geheim: Beute des CEO in Leather Jacket (main.gd beim ersten Sieg, Liste „beschaffung“); die Prüfung „run“ greift nie
	"grafikkarte": {"text": "Den CEO in Leather Jacket besiegen.", "check": {"boss": "ceo_leder"}},
	# Svenja kommt als letzte Figur (Cloud-Campus auf hoch), ihre Minen also nach allen anderen
	"haftnotizen": {"text": "Mit Svenja die Haftnotiz-Minen auf Stufe 8 bringen.", "check": {"hero": "svenja", "weapon": "haftnotizen"}},
	# Rosa kommt nach Svenja (Runde 50), ihre Deadline also als letzte
	"deadline": {"text": "Mit Rosa die Deadline auf Stufe 8 bringen.", "check": {"hero": "rosa", "weapon": "deadline"}},
	# Henno kommt nach Rosa (Runde 55), sein Hype-Train also als letzter
	"hypetrain": {"text": "Mit Henno den Hype-Train auf Stufe 8 bringen.", "check": {"hero": "henno", "weapon": "hypetrain"}},
	# Yusuf, Jannik und Malte kommen nach Henno (Runde 58, 63, 66), ihre Waffen also in dieser Reihenfolge als letzte
	"stechuhr": {"text": "Mit Yusuf die Stechuhr auf Stufe 8 bringen.", "check": {"hero": "yusuf", "weapon": "stechuhr"}},
	"abwerben": {"text": "Mit Jannik Abwerben auf Stufe 8 bringen.", "check": {"hero": "jannik", "weapon": "abwerben"}},
	"tonerspur": {"text": "Mit Malte die Toner-Spur auf Stufe 8 bringen.", "check": {"hero": "malte", "weapon": "tonerspur"}},
	# Okan, Greta und Mia kommen nach Malte (Runde 69, 72, 75), ihre Waffen also danach
	"sprinkleranlage": {"text": "Mit Okan die Sprinkleranlage auf Stufe 8 bringen.", "check": {"hero": "okan", "weapon": "sprinkleranlage"}},
	"feueralarm": {"text": "Mit Greta den Feueralarm auf Stufe 8 bringen.", "check": {"hero": "greta", "weapon": "feueralarm"}},
	"stressball": {"text": "Mit Mia den Stressball auf Stufe 8 bringen.", "check": {"hero": "mia", "weapon": "stressball"}},
}
## Höchste Stufe der Waffen, für den Stand bei „weapon“ (test_procurement prüft, dass sie für alle gilt)
const WEAPON_TOP := 8
## Die Bedingungen von 0.14: Was danach offen war, bleibt beim Umstieg offen
const OLD_HEROES := {"niklas": ["TIME_1200"], "timo": ["SKILL_FIRST"], "anouk": ["BOSS_TWINS"], "mats": ["TIME_1400"],
	"ricarda": ["CACHE_1000"], "dana": ["TIME_1600"], "naomi": ["FIRST_WIN"]}
const OLD_MAPS := {"rechenzentrum": ["TIME_1200"], "fabrik": ["WIN_BUERO"], "zentrale": ["WIN_RECHENZENTRUM", "WIN_FABRIK"]}
## Die Bedingungen von 0.15 (einige Erfolge daraus gibt es nicht mehr, Achievements.had kennt sie trotzdem)
const HEROES_015 := {"timo": ["SKILL_FIRST"], "niklas": ["TIME_1200"], "mats": ["BOSS_CFO"], "anouk": ["KILLS_10000"],
	"dana": ["NOTAUS_10"], "naomi": ["FIRST_WIN"], "ricarda": ["CACHE_RUN_750"]}
const MAPS_015 := {"rechenzentrum": ["TIME_1400"], "fabrik": ["WIN_RECHENZENTRUM"], "zentrale": ["WIN_FABRIK"]}
const EARLIEST_015 := {"timo": 1, "niklas": 1, "rechenzentrum": 2, "mats": 3, "anouk": 4, "naomi": 5, "fabrik": 6,
	"ricarda": 7, "dana": 8, "zentrale": 9}
## Vibes: Zu Anfang ist nur die Chiptune offen (das erste Stück in MusicIndex, ohne Eintrag hier), die anderen kommen
## mit Erfolgen (ids, bei mehreren reicht einer) und frühestens nach so vielen Runden (earliest), in der Reihenfolge
## hier, über etwa 40 Runden in den Lücken zwischen Figuren und Karten (EARLIEST): Techno-Trance mit den ersten 100
## Finance Bros (also nach Runde 1, so sieht man gleich, dass Vibes freikommen), Lounge mit der Mittagspause, Hip Hop
## mit 1.000 Token-Cache, Metal mit dem CFO, Blasmusik mit dem ersten Feierabend (spätestens nach 10 Runden), Drum &
## Bass mit 100 Hedgefonds-Managern (Leerverkauf), Punk Rock mit dem Golden-Parachute-CEO, Polka mit 10.000
## Token-Cache, Big Beat mit 100.000 Finance Bros (Massenentlassung), Hard Bop mit fünf Entwicklungen in einer Runde
## (Change-Management) oder 200 Stunden Bürozeit, Hardstyle mit Feierabend auf max (Volle Rechenleistung) oder 500.000
## Finance Bros (Kahlschlag, für alle, die lange spielen). Offen ist ein Stück außerdem, wenn man schon eine Runde damit beendet
## hat (Liste „vibes“) und wenn es angesehen wurde („vibe:<id>“ in „gesehen“; dorthin schreibt auch die Übernahme alter
## Stände, siehe _vibes_now). Jedes neue Stück braucht hier einen Eintrag (test_unlocks prüft das); Stücke, die es in
## MusicIndex (noch) nicht gibt, übergeht alles, was Namen zeigt.
const VIBES := {
	"trance": {"ids": ["KILLS_100"], "earliest": 1},
	"lounge": {"ids": ["TIME_1200"], "earliest": 2},
	"hiphop": {"ids": ["CACHE_1000"], "earliest": 4},
	"metal": {"ids": ["BOSS_CFO"], "earliest": 6},
	"blasmusik": {"ids": ["FIRST_WIN", "RUNS_10"], "earliest": 8},
	"dnb": {"ids": ["ELITE_100"], "earliest": 13},
	"punk": {"ids": ["BOSS_CEO"], "earliest": 17},
	"polka": {"ids": ["CACHE_10000"], "earliest": 27},
	"bigbeat": {"ids": ["KILLS_100000"], "earliest": 33},
	"hardbop": {"ids": ["EVO_FIVE", "HOURS_200"], "earliest": 37},
	"hardstyle": {"ids": ["MAX_WIN", "KILLS_500000"], "earliest": 39},
	# Das Stück der letzten Karte (Singularität, Teil 3) mit dem Feierabend dort (statt eines Erfolgs: „map“ fragt
	# map_won wie der Kartenbaum; Erfolge später, chrizz 04.12.2026); die Karte öffnet frühestens nach TREE_EARLIEST[3]
	# Runden, das Stück eine danach (test_vibes_catalog)
	"singularitaet": {"ids": [], "map": "singularitaet", "earliest": 61},
}
## Die Stücke, die es vor den Vibes zum Freischalten gab (bis 0.17.12, alle offen). Nur sie übernimmt der Umstieg
## (_vibes_now); was danach dazukommt (Hard Bop, Hardstyle), gibt es für alle über die Bedingung und mit „Neu!“.
const OLD_VIBES := ["trance", "lounge", "metal", "bigbeat", "dnb", "punk", "hiphop", "blasmusik", "polka"]
## Wiedergabe, die durch alle Stücke lief (Sfx.MODES ohne „stueck“): Wer sie vor dem Umstieg eingestellt hatte, behält
## alle Stücke von damals
const OLD_ROTATION := ["playlist", "zufall"]
## Vibes zählen als nächstes Ziel etwas weniger (Anteil mal diesem Faktor): Bei gleichem Stand nennt das Ende der Runde
## lieber Figur, Karte oder Waffe
const VIBE_GOAL_WEIGHT := 0.9
## Stand der Regeln, nach denen „gesehen“ ergänzt ist (Einstellung „gesehen_regeln“; ohne sie stammt „gesehen“
## von 0.15). Eine Leiter: 16 übernahm Figuren und Karten nach den Regeln von 0.14 und 0.15, 17 die Vibes. Jede Stufe
## läuft nur einmal; wer schon auf 16 ist, bekommt beim Schritt auf 17 nur die Vibes dazu, nie noch einmal Figuren
## nach den Regeln von 0.15 (sonst kämen etwa Naomi mit dem ersten Feierabend und Mats mit dem CFO). Braucht eine
## spätere Fassung eine eigene Übernahme, nimmt sie 18 mit eigenem Block.
const RULES_016 := 16
const RULES := 17

## Was beim Start der Runde offen war (open_names), damit das Ende zeigt, was neu dazukam
static var at_run_start: Array = []
## Angesehenes (Einstellung „gesehen“, „hero:<id>“, „map:<id>“, „waffe:<id>“, „vibe:<id>“), einmal gelesen; null
## heißt neu lesen
static var seen_list: Variant = null


## Geschlossene Testphase (Wunsch von chrizz, 21.10.2026): Knopf „Alles entsperren“ oben links im Hauptmenü. Solange er an
## ist (Einstellung „alles_offen“), ist jede Figur, jeder gebaute Ort, jeder Effort, jede Waffe und jedes Stück offen,
## die Runden bekommen alle Waffen, und die Weiterbildung läuft über ein Testkonto mit 10.000 Token-Cache (Profile). Umschaltbar: nichts davon wird als „gesehen“ gespeichert, aus stellt den
## normalen Fortschritt wieder her. Erfolge bleiben echt, Online-Koop und Tagesauftrag unberührt, die Rundenstatistik
## markiert solche Runden (RunLog „alles_offen“). Steam blendet ihn über test_button() aus; TEST_BUTTON erst auf false, wenn
## auch Browser und iPhone ohne Testphase laufen (docs/projektwissen.md, „Testphase“).
const TEST_BUTTON := true
const ALL_OPEN_SETTING := "alles_offen"


## Gibt es den Knopf hier? Nicht in der Steam-Fassung (jede exportierte Desktop-Fassung): Early Access ist öffentlich
## (chrizz, 19.11.2026). Browser und iPhone (TestFlight) behalten ihn vorerst. Ein früher eingeschaltetes „alles_offen“
## zählt dort nicht, der Fortschritt ist der normale. Im Presse-Modus nie: Da ist ohnehin alles offen.
static func test_button() -> bool:
	return TEST_BUTTON and not (OS.has_feature("template") and OS.has_feature("pc")) and not Presse.aktiv()


## Alles offen (Testphase, oder Presse-Modus über den Steam-Branch press)?
static func all_open() -> bool:
	return Presse.aktiv() or (test_button() and bool(Settings.read(ALL_OPEN_SETTING, false)))


## An: dazu ein frisches Testkonto mit Token-Cache für die Weiterbildung (Profile.start_test), aus: weg damit.
static func set_all_open(on: bool) -> void:
	Settings.write(ALL_OPEN_SETTING, on)
	if on:
		Profile.start_test()
	else:
		Profile.end_test()


## Offen? Geplante Figuren (Characters.is_planned) nie, auch nicht mit „Alles entsperren“ oder über „gesehen“.
static func hero_open(id: String) -> bool:
	if Characters.is_planned(id):
		return false
	if all_open():
		return true
	return ((_any(HEROES.get(id, [])) or _won_for(id)) and _ripe(id)) or ("hero:" + id) in _seen() or _retired_015(id)


## Steht die Karte aus HERO_WINS in der Liste „karten“ (Feierabend dort, auch im Koop und online; mit dem Charakter-Code
## auf jedem Gerät)?
static func _won_for(id: String) -> bool:
	return HERO_WINS.has(id) and str(HERO_WINS[id]) in Achievements.lists.get("karten", [])


## Bedingungen von 0.15, die nur aus Erfolgen bestehen, die es nicht mehr gibt (RETIRED): Die kann nur ein Stand
## von damals haben. Sie zählen deshalb immer, auch wenn der Stand erst nach dem Umstieg vom Server kommt (anderes
## Gerät, Code geladen).
static func _retired_015(id: String) -> bool:
	var ids: Array = HEROES_015.get(id, [])
	return not ids.is_empty() and ids.all(func(achievement: String) -> bool: return achievement in Achievements.RETIRED) \
		and _had(ids) and int(Achievements.stats.get("RUNS", 0)) >= int(EARLIEST_015.get(id, 0))


## Offen? Noch nicht gebaute Models nie (auch nicht über „gesehen“), Models im Kartenbaum nach tree_ready, sonst
## nach MAPS und EARLIEST; was angesehen wurde, bleibt offen.
static func map_open(id: String) -> bool:
	if Maps.is_planned(id):
		return false
	if all_open():
		return true
	if Maps.tree_level(id) > 0:
		return tree_ready(id) or ("map:" + id) in _seen()
	return (_any(MAPS.get(id, [])) and _ripe(id)) or ("map:" + id) in _seen()


## Kartenbaum: beide Eltern geschafft (Feierabend, egal auf welchem Effort) und genug Runden (TREE_EARLIEST). Gilt auch
## für geplante Models (Vorschau im Baum, Tests); offen sind sie trotzdem erst, wenn sie gebaut sind (map_open).
static func tree_ready(id: String) -> bool:
	var parents := Maps.tree_parents(id)
	return not parents.is_empty() and parents.all(func(parent: String) -> bool: return map_won(parent)) and _ripe(id)


## Was für ein Model im Kartenbaum fehlt, etwa „Freischalten: Feierabend auf Praktikant-7B (geschafft) und Rack-70B.“;
## sind beide Eltern geschafft, die Runde, ab der es kommt; leer, wenn es bereit ist.
static func tree_hint(id: String) -> String:
	var parents := Maps.tree_parents(id)
	if tree_ready(id) or parents.is_empty():
		return ""
	if parents.all(func(parent: String) -> bool: return map_won(parent)):
		return Lang.t("Freischalten: geschafft, kommt nach Runde %d.") % runs_needed(id)
	return Lang.t("Freischalten: %s") % _tree_goal(id)["text"]


## Stand im Kartenbaum als Ziel: Feierabend auf beiden Eltern (Stand „1/2“, je Elternteil 0,45), danach die Runden.
static func _tree_goal(id: String) -> Dictionary:
	var parents := Maps.tree_parents(id)
	var won := parents.filter(func(parent: String) -> bool: return map_won(parent)).size()
	if won >= parents.size():
		var earliest := runs_needed(id)
		return {"text": Lang.t("Kommt nach Runde %d.") % earliest, "progress": "",
			"share": float(Achievements.stats.get("RUNS", 0)) / float(maxi(1, earliest))}
	var names := PackedStringArray()
	for parent in parents:
		var name := Maps.place(Maps.any_map(parent))
		names.append(Lang.t("%s (geschafft)") % name if map_won(parent) else name)
	return {"text": Lang.t("Feierabend in %s und %s.") % [names[0], names[1]], "progress": "%d/%d" % [won, parents.size()],
		"share": 0.45 * won}


## Auf dieser Karte schon Feierabend gemacht (Kartenbaum: goldene Linie, „geschafft“)? Wie bei den Freischaltungen
## zählt jeder Feierabend, auch im Koop und online: die Liste „karten“ der Erfolge (kommt mit dem Charakter-Code auf
## jedes Gerät), dazu Siege in Records von vor der Liste. Der Tagesauftrag und Runden mit Testtasten zählen nicht.
static func map_won(id: String) -> bool:
	return not Maps.is_planned(id) and (id in Achievements.lists.get("karten", []) or int(Records.load_best(id)["wins"]) > 0)


## Schon genug Runden gespielt (EARLIEST, im Kartenbaum TREE_EARLIEST)?
static func _ripe(id: String) -> bool:
	return int(Achievements.stats.get("RUNS", 0)) >= runs_needed(id)


## Mindestzahl Runden: im Kartenbaum je Ebene (TREE_EARLIEST, auch für die Tafel der Model-Wahl), sonst je Figur oder
## Karte (EARLIEST).
static func runs_needed(id: String) -> int:
	var level := Maps.tree_level(id)
	if level > 0:
		return int(TREE_EARLIEST[mini(level, TREE_EARLIEST.size() - 1)])
	return int(EARLIEST.get(id, 0))


static func effort_open(id: String) -> bool:
	if not EFFORTS.has(id) or all_open():
		return true
	var won: Array = Achievements.lists.get("efforts", [])
	var needed := Efforts.index_of(EFFORTS[id])
	return won.any(func(effort: String) -> bool: return Efforts.index_of(effort) >= needed)


## Was man tun muss und wie weit man ist, etwa „Freischalten: Im Rechenzentrum auf hoch bis 14 Uhr durchhalten.
## (12:41/14:00)“ (bei mehreren Erfolgen der erste)
static func hero_hint(id: String) -> String:
	if _won_for(id) and not _ripe(id):
		return Lang.t("Freischalten: geschafft, kommt nach Runde %d.") % runs_needed(id)
	return _hint(id, HEROES.get(id, []))


static func map_hint(id: String) -> String:
	if Maps.tree_level(id) > 0:
		return tree_hint(id)
	return _hint(id, MAPS.get(id, []))


static func effort_hint(id: String) -> String:
	return Lang.t("Freischalten: Feierabend auf Effort %s.") % Lang.t(Efforts.get_effort(EFFORTS.get(id, Efforts.DEFAULT))["name"])


## Ist die Bedingung der Waffe erfüllt, kann man sie also kaufen (oder hat sie schon)? Offene immer. Es zählt auch,
## wenn die Waffe schon einmal entwickelt wurde (Liste „entwicklungen“, mehr Können als jede Bedingung): Wer vor 0.17
## gespielt hat, kann die Waffen, mit denen er am meisten gemacht hat, gleich wieder beschaffen; den Rest schafft er
## wie alle in einer Runde.
static func weapon_ready(id: String) -> bool:
	if not WEAPONS.has(id) or all_open():
		return true
	return id in Achievements.lists.get("beschaffung", []) \
		or str(Items.WEAPONS[id]["evolution"]) in Achievements.lists.get("entwicklungen", [])


## Was man für die Waffe tun muss und wie weit man ist, etwa „Freischalten: Mit Anouk die Disketten auf Stufe 8
## bringen. (5/8)“; leer, wenn die Bedingung erfüllt oder die Waffe offen ist.
## Liegt die geheime Waffe (Die Grafikkarte) schon in der Beschaffung (Liste „beschaffung“)?
static func secret_weapon_found() -> bool:
	return Items.SECRET[0] in Achievements.lists.get("beschaffung", [])


## Die geheime Waffe ist gefunden (Backofen des CEO in Leather Jacket, main.gd): in die Liste „beschaffung“, speichern und
## mit dem Charakter-Code abgleichen. Liefert true, wenn sie neu dazukam.
static func find_secret_weapon() -> bool:
	if secret_weapon_found():
		return false
	Achievements.remember("beschaffung", Items.SECRET[0])
	Achievements.save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	return true


## Liegt das Offshore-Konto (geheimer Gegenstand, Beute des Yacht-Investors) schon im Pool (Liste „beschaffung“)? Mit
## „Alles entsperren“ (Testphase) auch.
static func offshore_found() -> bool:
	return all_open() or Items.SECRET_PASSIVES[0] in Achievements.lists.get("beschaffung", [])


## Das Offshore-Konto ist gefunden (Schließfach-Koffer des Yacht-Investors, main.gd): in die Liste „beschaffung“,
## speichern und mit dem Charakter-Code abgleichen. Liefert true, wenn es neu dazukam.
static func find_offshore() -> bool:
	if Items.SECRET_PASSIVES[0] in Achievements.lists.get("beschaffung", []):
		return false
	Achievements.remember("beschaffung", Items.SECRET_PASSIVES[0])
	Achievements.save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	return true


static func weapon_hint(id: String) -> String:
	if weapon_ready(id):
		return ""
	if id in Items.SECRET:
		return Lang.t("Freischalten: %s") % "???"
	var goal := _weapon_goal(id)
	var text: String = Lang.t("Freischalten: %s") % goal["text"]
	if str(goal["progress"]) != "":
		text += " (%s)" % goal["progress"]
	return text


## Name einer Waffe der Beschaffung für das Ende der Runde und das nächste Ziel, etwa „Kaffeetasse (Beschaffung)“.
static func weapon_label(id: String) -> String:
	return Lang.t("%s (Beschaffung)") % Lang.t(Items.WEAPONS[id]["name"])


## Stand der Bedingung einer Waffe wie bei den Erfolgen mit Prüfung „run“ (bester Versuch in Achievements.bests).
static func _weapon_goal(id: String) -> Dictionary:
	var condition: Dictionary = WEAPONS[id]
	return _run_goal(id, condition["check"], {"text": Lang.t(condition["text"]), "progress": "", "share": 0.0})


## Turbo (Skills.TURBO, Game.TURBO_PACE): bis 0.32 eine Sonderfähigkeit mit Bedingung (20.000 Finance Bros in einer
## Runde) und danach für 1.000 Token-Cache im Upskilling. Seit 0.33 frei nach dem ersten Feierabend (Wunsch von chrizz,
## 27.11.2026: „das muss nicht mehr mit tokens gekauft werden, das ist quality of life“), wie jede Freischaltung je
## Firma. Mit „Alles entsperren“ immer, sonst turbo_earned.
static func turbo_open() -> bool:
	return all_open() or turbo_earned()


## Turbo ohne „Alles entsperren“: gekauft (bis 0.32; bleibt, ohne Erstattung) oder einmal Feierabend gemacht (won_once).
## Dann kommt auch einmal je Firma das Fenster „Turbo frei!“ im Hauptmenü (TurboFreePanel).
static func turbo_earned() -> bool:
	return Profile.turbo_owned() or won_once()


## Hat die aktive Firma schon Feierabend gemacht? Jeder, der für die Freischaltungen zählt (record_run: allein, im Koop
## und online; nicht im Tagesauftrag und mit Testtasten): der Erfolg „Feierabend!“, die Statistik WINS oder eine Karte
## in der Liste „karten“ (jedes davon reicht, falls ein Stand von früher eins nicht kennt).
static func won_once() -> bool:
	return Achievements.is_unlocked("FIRST_WIN") or int(Achievements.stats.get("WINS", 0)) > 0 \
		or not (Achievements.lists.get("karten", []) as Array).is_empty()


## Darf man dieses Stück wählen? Ohne Eintrag in VIBES immer (die Chiptune). Erst was ohne Gespeichertes gilt
## (_vibe_earned), dann gekauft (Skills.VIBES, seit 0.18.4), zuletzt „gesehen“.
static func vibe_open(id: String) -> bool:
	if all_open():
		return true
	return not VIBES.has(id) or _vibe_earned(id) or vibe_bought(id) or ("vibe:" + id) in _seen()


## Mit Token-Cache gekauft (Skills.VIBES)?
static func vibe_bought(id: String) -> bool:
	return Profile.level(Skills.vibe_key(id)) >= 1


## Verdient, ohne „gesehen“ zu lesen (damit die Übernahme in _seen es benutzen kann): was schon am Ende einer Runde lief
## (Liste „vibes“, kommt mit dem Charakter-Code auch auf andere Geräte), sonst die Bedingung samt Mindestrunden. Vibe
## Check zählt hier nicht, nur bei der Übernahme (_vibes_now): Neu bekommt ihn nur, wer jedes Stück schon offen hat
## (VIBES_ALL verlangt alle aus MusicIndex), und ein Vibe Check von früher soll spätere Stücke nicht ohne Bedingung öffnen.
static func _vibe_earned(id: String) -> bool:
	if not VIBES.has(id):
		return true
	var rule: Dictionary = VIBES[id]
	return id in Achievements.lists.get("vibes", []) \
		or (_vibe_met(rule) and int(Achievements.stats.get("RUNS", 0)) >= int(rule["earliest"]))


## Bedingung eines Stücks erfüllt: Feierabend auf der Karte „map“ (map_won), sonst einer der Erfolge in „ids“.
static func _vibe_met(rule: Dictionary) -> bool:
	if rule.has("map"):
		return map_won(str(rule["map"]))
	return _any(rule["ids"])


## Ziel für ein Stück mit Karte: „Feierabend in Singularität.“; Anteil 0,5, solange die Karte offen ist, sonst 0.
static func _vibe_map_goal(map_id: String) -> Dictionary:
	return {"text": Lang.t("Feierabend in %s.") % Maps.label(Maps.get_map(map_id)), "progress": "",
		"share": 0.5 if map_open(map_id) else 0.0}


## Für die Übernahme beim Umstieg auf die Vibes (RULES 17), als „vibe:<id>“ und nur Stücke, die es vorher gab
## (OLD_VIBES): alle mit Vibe Check (von damals fehlt manchen die Polka in der Liste, VIBES_ALL verlangte bis 0.11.7
## neun Stücke) oder wenn vor dem Umstieg Playlist oder Zufall lief (die Rotation spielte jedes Stück, die Liste „vibes“
## kennt aber nur das am Ende einer Runde), sonst das Verdiente. Dazu das Stück, das gerade eingestellt ist, damit
## niemandem die eigene Musik wegläuft.
static func _vibes_now() -> Array:
	var keys: Array = []
	# Erst die Wiedergabe von vorher festhalten (auch mit Vibe Check, falls die Übernahme mit anderem Stand noch einmal läuft)
	var rotation := _rotation_before()
	var all := rotation or Achievements.is_unlocked("VIBES_ALL")
	for id in OLD_VIBES:
		if all or _vibe_earned(id):
			keys.append("vibe:" + id)
	var playing := str(Settings.read("musik", ""))
	if VIBES.has(playing) and not ("vibe:" + playing) in keys:
		keys.append("vibe:" + playing)
	return keys


## Lief vor dem Umstieg Playlist oder Zufall? Beim ersten Aufruf aus „musik_modus“ gelesen und als
## „musik_modus_umstieg“ gemerkt: Die Übernahme läuft noch einmal, solange der Stand vom Server fehlt, und nach einem
## anderen Charakter-Code (Profile.use_code setzt „gesehen_regeln“ zurück). Ein erst danach gewählter Zufall öffnet so
## nichts.
static func _rotation_before() -> bool:
	var before := str(Settings.read("musik_modus_umstieg", ""))
	if before == "":
		before = str(Settings.read("musik_modus", "stueck"))
		Settings.write("musik_modus_umstieg", before)
	return before in OLD_ROTATION


## Was man für ein Stück tun muss und wie weit man ist, etwa „Freischalten: Bis 12 Uhr durchhalten. (11:20/12:00)“, bei
## zwei Erfolgen mit „Oder: …“ dahinter; leer, wenn es offen ist.
static func vibe_hint(id: String) -> String:
	if vibe_open(id):
		return ""
	var rule: Dictionary = VIBES[id]
	var ids: Array = rule["ids"]
	if _vibe_met(rule):
		return Lang.t("Freischalten: geschafft, kommt nach Runde %d.") % int(rule["earliest"])
	if rule.has("map"):
		return Lang.t("Freischalten: %s") % str(_vibe_map_goal(str(rule["map"]))["text"])
	var parts := PackedStringArray()
	for k in ids.size():
		var goal := _goal(ids[k])
		var text: String = goal["text"]
		if str(goal["progress"]) != "":
			text += " (%s)" % goal["progress"]
		parts.append((Lang.t("Freischalten: %s") if k == 0 else Lang.t("Oder: %s")) % text)
	return " ".join(parts)


## Name eines Stücks für das Ende der Runde, das nächste Ziel und die Erfolge, etwa „Lounge (Vibes)“.
static func vibe_label(id: String) -> String:
	return Lang.t("%s (Vibes)") % Sfx.track_title(id)


## Neu offen und noch nicht angesehen: „Neu!“ in den Vibes. Was schon am Ende einer Runde lief, ist nie neu.
static func vibe_new(id: String) -> bool:
	if all_open():
		return false
	return VIBES.has(id) and vibe_open(id) and not id in Achievements.lists.get("vibes", []) \
		and not ("vibe:" + id) in _seen()


## Gibt es ein neues Stück? Dann leuchtet der Knopf Vibes im Menü.
static func vibes_new() -> bool:
	return MusicIndex.TRACKS.keys().any(func(id: String) -> bool: return vibe_new(id))


## Beim Start (main.gd, nach Achievements.check_meta und vor dem Titelbild): alte Stände nach den Regeln früherer
## Fassungen übernehmen, bevor im Titelbild oder mit N und B etwas anderes gewählt wird. Sfx selbst fragt Unlocks
## beim Start nicht: Es entsteht vor den Erfolgen und dem Charakter-Code, _seen hätte dort einen leeren Stand.
static func migrate() -> void:
	_seen()


## Neu freigeschaltet und im Titelbild noch nicht angesehen: Die Karte zeigt „Neu!“. key ist „hero:<id>“,
## „map:<id>“, „waffe:<id>“ (Bedingung erfüllt, in der Beschaffung) oder „vibe:<id>“ (siehe vibe_new). Bis 0.32 auch
## „faehigkeit:<id>“ für den Turbo; so steht es noch in manchen Listen „gesehen“ (_seen liest es weiter, ohne Wirkung).
static func is_new(key: String) -> bool:
	# Alles offen (Testphase): kein „Neu!“ überall
	if all_open():
		return false
	if key.begins_with("vibe:"):
		return vibe_new(key.get_slice(":", 1))
	return _open_key(key) and not key in _seen()


## Der geheime Boss der Mining-Halle (CEO in Leather Jacket) unter „gesehen“: Die Enzyklopädie zeigt ihn erst nach der
## ersten Begegnung (Hud merkt sie; als „boss_ceo_leder“ in der Liste „gesehen“, die mit dem Charakter-Code zum Server
## geht, einer von höchstens 50 Werten)
const SECRET_SEEN := "boss:ceo_leder"
## Ebenso der geheime Gast der Steueroase (Yacht-Investor, „boss_yacht“ in der Liste „gesehen“)
const SECRET_YACHT := "boss:yacht"
## Ebenso der geheime Gast der Singularität (Hausmeister, „boss_hausmeister“)
const SECRET_HAUSMEISTER := "boss:hausmeister"


## Schon begegnet (oder alles offen, Testphase)?
static func boss_seen(key: String = SECRET_SEEN) -> bool:
	return all_open() or key in _seen()


static func mark_seen(key: String) -> void:
	# Alles offen (Testphase): Angesehenes nicht merken, sonst bliebe es nach dem Ausschalten offen
	if all_open():
		return
	var seen := _seen()
	if not key in seen:
		seen.append(key)
		_store(seen)


## Angesehenes, auch auf anderen Geräten mit demselben Charakter-Code (Liste „gesehen“ der Erfolge, als
## „hero_<id>“, „map_<id>“, „waffe_<id>“ und „vibe_<id>“, geht mit ihnen zum Server). Beim ersten Mal mit diesen
## Regeln kommt dazu, was nach früheren offen war, als Leiter (RULES_016, RULES): Unter 16 Figuren und Karten (fehlt
## „gesehen“ ganz, nach den Regeln von 0.14 und 0.15, sonst, die Liste stammt von 0.15, nach denen von 0.15), unter 17
## die Vibes (_vibes_now: Verdientes, mit Vibe Check oder Playlist und Zufall alle von damals, das eingestellte Stück).
## So geht beim Umstieg nichts zu, auch nicht, was offen, aber noch nie angesehen war. Mit Charakter-Code im Browser gilt
## das erst als erledigt, wenn sein Stand vom Server da ist (Profile.state_known): Was der Server nachliefert, etwa
## Erfolge von einem anderen Gerät, zählt so noch nach den alten Regeln.
static func _seen() -> Array:
	if seen_list is Array:
		return seen_list
	var stored: Variant = Settings.read("gesehen", "")
	var keys: Array = (stored as Array).duplicate() if stored is Array else []
	for value in Achievements.lists.get("gesehen", []):
		var key := str(value).replace("hero_", "hero:").replace("map_", "map:").replace("waffe_", "waffe:")
		key = key.replace("vibe_", "vibe:").replace("faehigkeit_", "faehigkeit:").replace("boss_", "boss:")
		if not key in keys:
			keys.append(key)
	var rules := int(Settings.read("gesehen_regeln", 0))
	if rules < RULES:
		var old: Array = []
		# Figuren und Karten nur unter 16, nie noch einmal (siehe RULES)
		if rules < RULES_016:
			old = _open_by(HEROES_015, MAPS_015, EARLIEST_015)
			if not stored is Array:
				old.append_array(_open_by(OLD_HEROES, OLD_MAPS, {}))
		# Die Vibes: nur über _vibe_earned, nie über vibe_open (das liest _seen, das hier erst entsteht)
		old.append_array(_vibes_now())
		for key in old:
			if not key in keys:
				keys.append(key)
		if Profile.state_known():
			Settings.write("gesehen_regeln", RULES)
	if not stored is Array or keys != stored:
		_store(keys)
	seen_list = keys
	return keys


## Angesehenes speichern: in den Einstellungen und als Liste „gesehen“ der Erfolge für den Server.
static func _store(keys: Array) -> void:
	Settings.write("gesehen", keys)
	for key in keys:
		Achievements.remember("gesehen", str(key).replace(":", "_"))


## Was nach bestimmten Regeln offen ist, als Schlüssel („hero:<id>“, „map:<id>“); was heute ohne Bedingung offen
## ist (die drei ersten Figuren, das Großraumbüro), immer. Zählt auch Erfolge, die es nicht mehr gibt. list sind die
## Karten, die es gibt (Tests geben einen Rohbau des Kartenbaums dazu, Maps.draft, wie eine später gebaute Karte).
static func _open_by(heroes: Dictionary, maps: Dictionary, earliest: Dictionary, list: Array = Maps.LIST) -> Array:
	var runs := int(Achievements.stats.get("RUNS", 0))
	var keys: Array = []
	for hero in Characters.playable():
		var id: String = hero["id"]
		if not HEROES.has(id) or (heroes.has(id) and _had(heroes[id]) and runs >= int(earliest.get(id, 0))):
			keys.append("hero:" + id)
	for map in list:
		var id: String = map["id"]
		# Models im Kartenbaum gab es unter den alten Regeln nicht: sie bleiben nur über ihr eigenes „gesehen“ offen
		if Maps.tree_level(id) > 0:
			continue
		if not MAPS.has(id) or (maps.has(id) and _had(maps[id]) and runs >= int(earliest.get(id, 0))):
			keys.append("map:" + id)
	return keys


static func _open_key(key: String) -> bool:
	var id := key.get_slice(":", 1)
	if key.begins_with("waffe:"):
		return WEAPONS.has(id) and weapon_ready(id)
	if key.begins_with("vibe:"):
		return VIBES.has(id) and vibe_open(id)
	return hero_open(id) if key.begins_with("hero:") else map_open(id)


## Was gerade offen ist, als Liste von Namen fürs Ende der Runde (neu Freigeschaltetes = Unterschied), dazu die
## Waffen, die man in der Beschaffung kaufen kann, der Turbo (turbo_open, so nennt ihn das Ende des ersten Feierabends)
## und die Vibes mit Bedingung („Lounge (Vibes)“).
static func open_names() -> Array:
	var names: Array = []
	for hero in Characters.playable():
		if hero_open(hero["id"]):
			names.append(str(hero["name"]))
	for map in Maps.LIST:
		if map_open(map["id"]):
			names.append(Maps.label(map))
	for effort in Efforts.LIST:
		if effort_open(effort["id"]):
			names.append(Lang.t("Effort %s") % Lang.t(effort["name"]))
	for id in WEAPONS:
		if weapon_ready(id):
			names.append(weapon_label(id))
	if turbo_open():
		names.append(Lang.t("Turbo"))
	for id in MusicIndex.TRACKS:
		if VIBES.has(id) and vibe_open(id):
			names.append(vibe_label(id))
	return names


## Das nächste Ziel fürs Ende der Runde: unter den gesperrten Figuren, Karten, Waffen und Vibes das, dem man am nächsten
## ist (Anteil am Ziel; ohne messbaren Stand zählt es als 0), etwa {"name": "Dana", "text": "In der
## Konzernzentrale 5.000 Finance Bros in einer Runde erledigen.", "progress": "3.120/5.000", "share": 0.62}. Vibes
## zählen mit VIBE_GOAL_WEIGHT und nur, wenn sie wirklich vorn liegen: Bei Gleichstand gewinnt, was das Spiel ändert.
## Der Turbo nicht, er kommt mit dem ersten Feierabend ohnehin.
## Leer, wenn alles offen ist. maps sind die Karten, die es gibt (wie bei _open_by).
static func next_goal(maps: Array = Maps.LIST) -> Dictionary:
	var best := {}
	var candidates: Array = []
	for hero in Characters.playable():
		if not hero_open(hero["id"]):
			candidates.append([str(hero["name"]), hero["id"], HEROES.get(hero["id"], [])])
	for map in maps:
		# Geplante (der Rohbau der Tests) gehen nie auf, sind also auch kein Ziel
		if map_open(map["id"]) or Maps.is_planned(map["id"]):
			continue
		if Maps.tree_level(map["id"]) > 0:
			# Kartenbaum: beide Eltern, dann die Runden
			var tree := _tree_goal(map["id"])
			if best.is_empty() or float(tree["share"]) > float(best["share"]):
				tree["name"] = Maps.label(map)
				best = tree
			continue
		candidates.append([Maps.label(map), map["id"], MAPS.get(map["id"], [])])
	for candidate in candidates:
		# Geschafft, aber noch zu früh: dann zählen die Runden
		if _any(candidate[2]) or _won_for(candidate[1]):
			var runs := int(Achievements.stats.get("RUNS", 0))
			var earliest := runs_needed(candidate[1])
			var waiting := {"name": candidate[0], "text": Lang.t("Kommt nach Runde %d.") % earliest,
				"progress": "", "share": float(runs) / float(maxi(1, earliest))}
			if best.is_empty() or float(waiting["share"]) > float(best["share"]):
				best = waiting
			continue
		for id in candidate[2]:
			var goal := _goal(id)
			if best.is_empty() or float(goal["share"]) > float(best["share"]):
				goal["name"] = candidate[0]
				best = goal
	for id in WEAPONS:
		if weapon_ready(id) or id in Items.SECRET:
			continue
		var goal := _weapon_goal(id)
		if best.is_empty() or float(goal["share"]) > float(best["share"]):
			goal["name"] = weapon_label(id)
			best = goal
	var played := int(Achievements.stats.get("RUNS", 0))
	for id in MusicIndex.TRACKS:
		if not VIBES.has(id) or vibe_open(id):
			continue
		var rule: Dictionary = VIBES[id]
		var goal := {}
		if _vibe_met(rule):
			# Geschafft, aber noch zu früh
			var earliest := int(rule["earliest"])
			goal = {"text": Lang.t("Kommt nach Runde %d.") % earliest, "progress": "",
				"share": float(played) / float(maxi(1, earliest))}
		elif rule.has("map"):
			goal = _vibe_map_goal(str(rule["map"]))
		else:
			for achievement in rule["ids"]:
				var option := _goal(achievement)
				if goal.is_empty() or float(option["share"]) > float(goal["share"]):
					goal = option
		goal["share"] = float(goal["share"]) * VIBE_GOAL_WEIGHT
		if best.is_empty() or float(goal["share"]) > float(best["share"]):
			goal["name"] = vibe_label(id)
			best = goal
	return best


## Was ein Erfolg freischaltet, als Namen (Figuren, Karten und Vibes), etwa ["Anouk"] oder ["Lounge (Vibes)"].
static func opened_by(id: String) -> Array:
	var names: Array = []
	for hero in Characters.playable():
		if id in HEROES.get(hero["id"], []):
			names.append(str(hero["name"]))
	for map in Maps.LIST:
		if id in MAPS.get(map["id"], []):
			names.append(Maps.label(map))
	for track in MusicIndex.TRACKS:
		if VIBES.has(track) and id in VIBES[track]["ids"]:
			names.append(vibe_label(track))
	return names


## Stand eines Erfolgs als Ziel: Text, Stand als Text („6.120/10.000“, „13:41/14:00“, „Konzernzentrale noch
## gesperrt“ oder leer), Anteil. Bei einem Boss (Prüfung „boss“, irgendwo erledigen) wie bei „run“: wie lange man
## schon durchgehalten hat, bis er kommt; danach zählt nur noch, ihn zu erwischen (Anteil 0,9 ohne Stand).
static func _goal(id: String) -> Dictionary:
	var entry := Achievements.get_entry(id)
	var goal := {"text": Lang.t(entry.get("text", "")), "progress": "", "share": 0.0}
	var check: Array = entry.get("check", [])
	if check.size() >= 2 and check[0] == "run":
		return _run_goal(id, check[1], goal)
	var numbers := Achievements.progress(entry)
	if numbers.size() == 2 and int(numbers[1]) > 0:
		goal["progress"] = "%s/%s" % [Fmt.integer(numbers[0]), Fmt.integer(numbers[1])]
		goal["share"] = float(numbers[0]) / float(numbers[1])
	if check.size() == 2 and check[0] == "time":
		var longest := _longest()
		goal["progress"] = "%s/%s" % [Fmt.clock(minf(longest, float(check[1]))), Fmt.clock(float(check[1]))]
		goal["share"] = minf(1.0, longest / float(check[1]))
	if check.size() == 2 and check[0] == "boss":
		var arrives := Achievements.boss_time(check[1])
		var longest := _longest()
		if arrives > 0.0 and longest >= arrives:
			goal["share"] = 0.9
		elif arrives > 0.0:
			goal["progress"] = "%s/%s" % [Fmt.clock(longest), Fmt.clock(arrives)]
			goal["share"] = longest / arrives
	return goal


## Am längsten durchgehalten, auf irgendeiner Karte (Records).
static func _longest() -> float:
	var longest := 0.0
	for map in Maps.LIST:
		longest = maxf(longest, float(Records.load_best(map["id"])["time"]))
	return longest


## Stand einer Bedingung auf einer Karte (Prüfung „run“): erst, was noch fehlt, um es überhaupt zu versuchen
## (Karte, Figur oder Effort gesperrt), dann der beste Versuch: Uhrzeit, Erledigte, Koffer oder Stufe der Waffe;
## bei einem Boss, wie lange man dort schon durchgehalten hat, bis er kommt (danach zählt nur noch, ihn zu
## erwischen). id ist der Erfolg oder die Waffe (Bestwert in Achievements.bests).
static func _run_goal(id: String, want: Dictionary, goal: Dictionary) -> Dictionary:
	if want.has("map") and not map_open(want["map"]):
		goal["progress"] = Lang.t("%s noch gesperrt") % Maps.place(Maps.get_map(want["map"]))
		return goal
	if want.has("hero") and not hero_open(want["hero"]):
		goal["progress"] = Lang.t("%s noch gesperrt") % str(Characters.get_hero(want["hero"])["name"])
		return goal
	if want.has("effort") and not effort_open(want["effort"]):
		goal["progress"] = Lang.t("Effort %s noch gesperrt") % Lang.t(Efforts.get_effort(want["effort"])["name"])
		return goal
	var best := Achievements.run_best(id)
	var target := 0.0
	var clock := true
	if want.has("weapon"):
		target = float(WEAPON_TOP)
		clock = false
	elif want.has("kills") or want.has("chests"):
		target = float(want.get("kills", want.get("chests", 0)))
		clock = false
	elif want.has("time"):
		target = float(want["time"])
	elif want.has("boss"):
		target = Achievements.boss_time(want["boss"])
		if target > 0.0 and best >= target:
			goal["share"] = 0.9
			return goal
	if target <= 0.0:
		return goal
	goal["share"] = minf(best / target, 0.99)
	if clock:
		goal["progress"] = "%s/%s" % [Fmt.clock(minf(best, target)), Fmt.clock(target)]
	else:
		goal["progress"] = "%s/%s" % [Fmt.integer(mini(int(best), int(target))), Fmt.integer(int(target))]
	return goal


static func _any(ids: Array) -> bool:
	return ids.is_empty() or ids.any(func(id: String) -> bool: return Achievements.is_unlocked(id))


## Wie _any, zählt aber auch Erfolge, die es nicht mehr gibt (für die Regeln früherer Fassungen).
static func _had(ids: Array) -> bool:
	return ids.is_empty() or ids.any(func(id: String) -> bool: return Achievements.had(id))


static func _hint(id: String, ids: Array) -> String:
	if ids.is_empty():
		return ""
	if _any(ids) and not _ripe(id):
		return Lang.t("Freischalten: geschafft, kommt nach Runde %d.") % runs_needed(id)
	var goal := _goal(ids[0])
	var text: String = Lang.t("Freischalten: %s") % goal["text"]
	if str(goal["progress"]) != "":
		text += " (%s)" % goal["progress"]
	return text
