class_name Maps
## Die Karten zur Wahl, im Spiel „Models“ (Levelwahl seit dem Wunsch von chrizz vom 17.10.2026, passend zu Effort
## und KI-Thema): Jedes Model läuft auf einem Schauplatz (Großraumbüro usw.) mit Boden, Deko, was im Weg steht
## (Obstacles), was man kaputt hauen kann und was dort sonst anders ist, und hat seinen eigenen Endboss um 16 Uhr.
## Reihenfolge wie die Postkarten in maps.png (tools/karten.py). Die Kennungen (id) bleiben, an ihnen hängen
## Erfolge, Bestleistungen, Freischaltungen und die Bestenlisten.
##
## Felder: model Name des Models (Parameter-Witz wie bei echten KI-Modellen; seit 0.17.15 nur Daten, sichtbar ist der Ort,
## Maps.place), finale Endboss des Models
## (auf Ebene 1 um 16 Uhr, ab Ebene 2 um 17 Uhr als Pflichttermin; Art des Ereignisses in Spawner, Schlüssel in
## Achievements.BOSSES bzw. Bosses.FINALES), decor Deko-Sorten mit Gewicht (Zellen in decor.png), decor_count Deko je Feld,
## obstacles Art der Hindernisse ("" keine, "racks", "machines", "lounge", "campus", "rigs", "oase", "metaverse",
## "handel", "singularitaet"), octagon (Handelssaal: die Inseln der Flut sind Achtecke statt abgerundeter Rechtecke, TideRule), walls Satz der
## Mauern und Gebäude (WallPlans.SETS, Walls; fehlt er, gibt es keine), prop Bild der Kisten
## zum Kaputthauen, props wie viele davon gleichzeitig. Dazu, was die Runde verändert: growth und
## luck wie bei den Figuren, hp Leben der Gegner (Faktor), weights Gewicht einzelner Gegnersorten in
## den Wellen, events zusätzliche Ereignisse wie Spawner.EVENTS, dark Notbeleuchtung, lines Sprüche
## der Finance Bros auf dieser Karte, rules Kartenregeln (Kennungen in MapRule.SCRIPTS, ab Ebene 2), rule Text der
## Kartenregel für Tafel und Enzyklopädie, overtime_events zusätzliche Ereignisse je Bürostunde in Überstunden (Versatz
## in Spielsekunden wie Spawner.OVERTIME_EVENTS), mix Sorten, die ab einer Uhrzeit unter den Nachschub gemischt werden
## ([ab Spielsekunde, Sorte, Anteil], Spawner._spawn_one), memories Erinnerungen (Singularität: je Ebene der Topf der
## Endbosse, Spawner._memory).

## Frühere Kennungen umbenannter Karten und die neue: Gespeicherte Bestleistungen und Erfolge und die
## zuletzt gewählte Karte gelten damit weiter (für die Bestenliste steht dasselbe in UMBENANNT von
## deploy/bestenliste.php).
const RENAMED := {"portfolio": "fabrik"}

const LIST := [
	{
		"id": "buero", "model": "Praktikant-7B", "name": "Großraumbüro", "role": "wie immer", "finale": "locust",
		"text": "Teppichboden, Kabelkanäle, kalter Kaffee. Hier fing alles an: Glasboxen, Stellwände, eine Teeküche. Wer zu lange im Besprechungsraum steht, hat bald ein Meeting.",
		"perks": [],
		"decor": {"fleck": 3.0, "papier": 3.0, "zettel": 2.0, "kabelkanal": 1.2, "bodentank": 2.0, "gitter": 1.0,
			"tastatur": 0.8, "pizzakarton": 0.8, "kabel": 1.6, "schild": 0.5},
		"obstacles": "", "walls": "buero", "prop": "snack",
	},
	{
		"id": "rechenzentrum", "model": "Rack-70B", "name": "Rechenzentrum", "role": "Serverschränke in Reihen", "finale": "outsourcer",
		"text": "Kalt, laut und eng. Zwischen den Schrankreihen stauen sich die Finance Bros; wer die Gänge kennt, kommt durch. Und hier wohnen die GPUs.",
		"perks": ["+20 % Tokens", "Krypto-Bros schürfen hier: mehr Schwärme"],
		"decor": {"lochplatte": 3.0, "kabelbuendel": 2.0, "markierung": 1.2, "schneeflocke": 1.0, "kabel": 1.0,
			"festplatte": 0.8, "karton": 0.8, "usb": 0.6, "zettel": 0.6},
		"decor_count": [3, 6],
		"obstacles": "racks", "walls": "rechenzentrum", "prop": "snack", "growth": 0.2,
		"events": [[150.0, "swarm", 24, "Krypto-Mining!"], [395.0, "swarm", 34, "Krypto-Mining!"], [630.0, "swarm", 44, "Mining-Farm entdeckt!"]],
		"lines": ["Wo ist hier das WLAN?", "Kann man die Cloud kündigen?", "Wer zahlt den Strom?", "Brr, ist das kalt hier!", "Alles nur Kostenblöcke!"],
	},
	{
		"id": "fabrik", "model": "Spuk-180B", "name": "Geisterfabrik", "role": "übernommen und verlassen", "finale": "liquidator",
		"text": "Gekauft, ausgeschlachtet, stillgelegt. Zwischen kaputten Maschinen brennt nur noch die Notbeleuchtung, und Berater suchen immer noch nach Einsparungen. In den Restposten-Kisten steckt noch was.",
		"perks": ["Notbeleuchtung: wenig Sicht", "Doppelt so viele Kisten", "+20 % Glück", "Mehr Unternehmensberater"],
		"decor": {"riss": 2.5, "oelfleck": 2.0, "pfuetze": 1.5, "schrauben": 1.5, "rost": 1.5, "laub": 1.5,
			"scherben": 1.0, "insolvenz": 1.0, "absperrband": 0.8, "helm": 0.5, "papier": 1.0},
		"decor_count": [4, 8],
		"obstacles": "machines", "walls": "fabrik", "prop": "crate", "props": 8, "luck": 0.2, "dark": true,
		"weights": {EnemyTypes.BERATER: 2.5},
		"lines": ["Hier war mal eine Firma.", "Die Maschinen sind abgeschrieben.", "Standort optimiert!", "Der Exit lief super!", "Wer macht das Licht aus?"],
	},
	{
		"id": "zentrale", "model": "Vorstand-1T", "name": "Konzernzentrale", "role": "Marmor, Gold und Glas", "finale": "board",
		"text": "Marmor, Kunst und Champagner: Hier sind die Finance Bros zu Hause. Sie halten mehr aus, dafür gibt es mehr zu holen, und Hedgefonds-Manager laufen öfter mit Aktenkoffern herum.",
		"perks": ["Gegner +50 % Leben", "+20 % Tokens", "Mehr Hedgefonds-Manager"],
		"decor": {"sektglas": 1.5, "visitenkarten": 1.5, "zeitung": 1.2, "teppich": 1.0, "goldmuenzen": 1.0,
			"rosen": 1.0, "zigarre": 0.8, "fueller": 0.6},
		"decor_count": [2, 5],
		"obstacles": "lounge", "walls": "zentrale", "prop": "bar", "hp": 1.5, "growth": 0.2,
		"events": [[120.0, "elite", 1, ""], [360.0, "elite", 1, ""], [570.0, "elite", 1, ""], [770.0, "elite", 1, ""]],
		"lines": ["Champagner? Nur für Partner.", "Vorsicht, echter Marmor!", "Die IT hat hier keinen Zutritt!", "Der Stier ist aus Gold. Fast.", "Bitte die Schuhe abtreten!"],
	},
	# Kartenbaum, Ebene 2 (Großraumbüro + Rechenzentrum): um 16 Uhr deren Endbosse als Altlasten, um 17 Uhr der
	# Hyperscaler als Pflichttermin. Kartenregel Latenz (LatencyRule), dazu Orchestratoren mit Subagents (Agents) und
	# SaaS-Vertriebler (Subscriptions) über eigene Ereignisse statt der Wellen
	{
		"id": "campus", "model": "Hybrid-77B", "name": "Cloud-Campus", "role": "halb Büro, halb Cloud", "finale": "hyperscaler",
		"text": "Das Großraumbüro zieht in die Cloud: Schreibtischinseln zwischen Serverschränken, Umzugskartons überall.",
		"rule": "Latenz: In Wolkenfeldern feuern die Waffen verzögert.",
		"perks": ["Latenz: In Wolkenfeldern feuern die Waffen 0,4 s später", "Orchestratoren und SaaS-Vertriebler",
			"16 Uhr: Altlasten aus Großraumbüro und Rechenzentrum", "+10 % Tokens"],
		"decor": {"klebeband": 1.5, "luftpolster": 1.2, "papier": 1.5, "kabel": 1.2, "zettel": 1.0, "migrationsplan": 1.0,
			"laptop": 0.8, "zugangskarte": 0.6, "pizzakarton": 0.5},
		"decor_count": [3, 6],
		"obstacles": "campus", "prop": "snack", "growth": 0.1,
		"rules": ["latenz"],
		"events": [[150.0, "swarm", 24, "Krypto-Mining!"], [330.0, "saas", 1, "Ein SaaS-Vertriebler! Er hat da ein Angebot."],
			[394.0, "orchestrator", 1, "Ein Orchestrator! Er delegiert alles."], [470.0, "saas", 1, ""],
			[600.0, "saas", 2, "Abo-Offensive!"], [675.0, "orchestrator", 2, "Agentic-Offensive!"], [735.0, "saas", 1, ""],
			[850.0, "saas", 1, ""]],
		"overtime_events": [[42.0, "orchestrator", 1, ""], [70.0, "saas", 2, ""]],
		"lines": ["Lift and Shift!", "Das ist jetzt Serverless. Also: andere Leute ihre Server.", "Wer hat die Agents genehmigt?",
			"Hot Desk heißt: Der Tisch ist weg.", "Die Cloud kostet nur, wenn man sie benutzt. Also immer."],
	},
	# Kartenbaum, Ebene 2 (Rechenzentrum + Geisterfabrik): Kartenregel Hitze (HeatRule), Miner bauen Rigs, NFT-Bros ab
	# 12:30 im Nachschub (Mining), um 16 Uhr Outsourcer und Liquidator als Altlasten, um 17 Uhr der Krypto-Wal (Whale), in
	# den Überstunden einmal der geheime CEO in Leather Jacket (CeoLeder). Dunkel wie die Geisterfabrik, aber ohne Flackern
	# (Darkness), die Rigs leuchten selbst
	{
		"id": "halle", "model": "Mining-250B", "name": "Mining-Halle", "role": "Fabrikhalle voller Mining-Rigs", "finale": "wal",
		"text": "Die verlassene Fabrik schürft jetzt Krypto: Mining-Rigs im Halbdunkel.",
		"rule": "Hitze: Wer bei den Rigs trödelt, überhitzt.",
		"perks": ["Hitze: Bei den Rigs nicht stehen bleiben", "Miner und NFT-Bros", "16 Uhr: Altlasten aus Rechenzentrum und Geisterfabrik"],
		"decor": {"kabelsalat": 1.6, "grafikkarte": 1.0, "lueftergitter": 1.0, "transparent": 0.4, "oelfleck": 1.2,
			"riss": 1.5, "karton": 0.8, "schrauben": 1.0, "kabel": 0.8},
		"decor_count": [3, 6],
		"obstacles": "rigs", "prop": "snack", "dark": true, "growth": 0.1,
		"rules": ["hitze"],
		"mix": [[393.75, EnemyTypes.NFT_BRO, 0.1]],
		"events": [[115.0, "miner", 1, "Ein Miner! Erledige ihn, bevor sein Rig steht."], [165.0, "miner", 1, ""],
			[215.0, "miner", 1, ""], [262.0, "miner", 2, ""], [320.0, "miner", 1, ""], [370.0, "miner", 2, ""],
			[395.0, "nft", 4, "NFT-Bros! Nicht jedes NFT ist echt."], [430.0, "miner", 1, ""], [490.0, "miner", 2, ""],
			[545.0, "miner", 1, ""], [600.0, "miner", 2, "Mining-Farm im Aufbau!"], [660.0, "miner", 1, ""],
			[715.0, "miner", 2, ""], [770.0, "miner", 1, ""], [830.0, "miner", 2, ""], [880.0, "miner", 1, ""]],
		"overtime_events": [[42.0, "miner", 2, ""], [98.0, "miner", 1, ""]],
		# Geheimer Boss in den Überstunden (Spawner._plan_overtime, CeoLeder)
		"secret": "ceo_leder",
		"lines": ["HODL!", "Strom kostet? Die Halle zahlt.", "Ist das ein Heizlüfter oder ein Rig?", "Proof of Work? Ich arbeite nie.",
			"Der Kurs erholt sich. Bestimmt."],
	},
	# Kartenbaum, Ebene 2 (Geisterfabrik + Konzernzentrale): ein Inselreich mit Kartenregel Ebbe und Flut (TideRule),
	# Steuerberater ab 11 Uhr, Strohmänner ab 12 Uhr, Jetski-Investoren bei Flut ab 13 Uhr (Offshore), um 16 Uhr
	# Liquidator und Aufsichtsrat als Altlasten (der Liquidator macht hier kein Licht aus), um 17 Uhr die Holding (Holding:
	# drei Schachteln, Briefkästen, Geldwäsche, Betriebsprüfung), in den Überstunden einmal der geheime Yacht-Investor
	# (Yacht). Hell: Sonne, Strand, türkises Wasser, Briefkästen, Palmen und eine einsame Villa
	{
		"id": "oase", "model": "Offshore-1,2T", "name": "Steueroase", "role": "Strand und Briefkästen", "finale": "holding",
		"text": "Die Konzernzentrale hat ihre Gewinne auf eine Insel verlegt: Strand, Palmen, Briefkästen.",
		"rule": "Ebbe und Flut: Alle 90 s steigt das Wasser.",
		"perks": ["Ebbe und Flut: Im Wasser halb so schnell", "Steuerberater, Strohmänner und Jetski-Investoren",
			"16 Uhr: Altlasten aus Geisterfabrik und Konzernzentrale"],
		"decor": {"muscheln": 1.6, "seestern": 1.0, "fussspuren": 1.4, "handtuch": 0.6, "kokosnuss": 0.8,
			"flaschenpost": 0.4, "sandburg": 0.5, "seetang": 1.0, "steuerbescheid": 0.6},
		"decor_count": [3, 6],
		"obstacles": "oase", "prop": "bar", "growth": 0.15,
		"rules": ["flut"],
		"events": [[225.0, "steuerberater", 1, "Ein Steuerberater! Seine Schilde fallen mit ihm."],
			[285.0, "steuerberater", 1, ""], [338.0, "strohmann", 2, "Strohmänner! Kein Körper: einfach hindurchlaufen."],
			[350.0, "steuerberater", 1, ""], [395.0, "strohmann", 2, ""], [410.0, "steuerberater", 2, ""],
			[455.0, "strohmann", 3, ""], [475.0, "steuerberater", 1, ""], [520.0, "strohmann", 2, ""],
			[540.0, "steuerberater", 2, ""], [570.0, "elite", 1, ""], [585.0, "strohmann", 3, ""], [610.0, "steuerberater", 1, ""],
			[650.0, "strohmann", 2, ""], [670.0, "steuerberater", 2, ""], [715.0, "strohmann", 3, ""],
			[735.0, "steuerberater", 1, ""], [780.0, "strohmann", 2, ""], [800.0, "steuerberater", 2, ""],
			[845.0, "strohmann", 3, ""], [865.0, "steuerberater", 1, ""]],
		"overtime_events": [[30.0, "steuerberater", 1, ""], [62.0, "strohmann", 3, ""], [95.0, "steuerberater", 1, ""]],
		# Geheimer Gast in den Überstunden (Spawner._plan_overtime, Yacht)
		"secret": "yacht",
		"lines": ["Der Sitz ist hier. Rein formal.", "Steuern sind für Angestellte.", "Sonnencreme? Absetzbar.",
			"Die Briefkästen arbeiten für uns.", "Ebbe in der Kasse? Nie."],
	},
	# Kartenbaum, Ebene 3 (Cloud-Campus + Mining-Halle; docs/konzept-metaverse.md): ein virtuelles Büro ohne Ränder (WrapRule:
	# Die Welt ist ein Torus aus WrapRule.PERIOD, wer rechts hinausläuft, kommt links herein, Gegner, Tokens und Geschosse
	# ebenso), mit Render-Nebel und Grafikfehlern (GlitchRule: Nebel mit Pop-in, Paketverlust, Weltriss, fehlende Texturen,
	# T-Pose, GPU-Artefakte), dazu von den Eltern Latenzfelder (LatencyRule) und Hitze an den Render-Servern (HeatRule).
	# Avatare und Influencer (MetaFoes), von den Eltern SaaS-Vertriebler und NFT-Bros; um 16 Uhr Hyperscaler und Krypto-Wal
	# in je ihrer zweiten Phase (Spawner._legacy), um 17 Uhr der Avatar-CEO (AvatarCeo). Die gesperrte Postkarte glitcht
	# (teaser „glitch“, MapCard)
	{
		"id": "metaverse", "model": "Avatar-4T", "name": "Metaverse", "role": "virtuelles Büro", "finale": "avatar_ceo",
		"text": "Ein Büro aus groben Polygonen voller Grafikfehler. Die Avatare haben keine Beine.",
		"rule": "Keine Ränder: Wer rechts hinausläuft, kommt links herein.",
		"perks": ["Keine Ränder: Gegner, Tokens und Geschosse kommen von der anderen Seite zurück",
			"Render-Nebel: Am Bildrand sind Gegner nur Umrisse", "Latenzfelder und Hitze an den Render-Servern",
			"Avatare, Influencer, SaaS-Vertriebler und NFT-Bros", "16 Uhr: Hyperscaler und Krypto-Wal"],
		"decor": {"polygon": 1.6, "voxel": 1.2, "drahtgitter": 1.2, "hologramm": 1.0, "ladebalken": 0.8, "vr_brille": 0.6,
			"emoji": 0.6},
		"decor_count": [3, 6],
		"obstacles": "metaverse", "prop": "snack", "growth": 0.15,
		"rules": ["raender", "glitch", "latenz", "hitze"],
		"mix": [[45.0, EnemyTypes.AVATAR, 0.1], [393.75, EnemyTypes.NFT_BRO, 0.06]],
		"events": [[150.0, "avatar", 12, "Avatare! Sie schweben durch Wände."],
			[210.0, "influencer", 1, "Ein Influencer! Sein Hype macht alle schneller. Zuerst erledigen."],
			[300.0, "influencer", 1, ""], [330.0, "saas", 1, "Ein SaaS-Vertriebler! Er hat da ein Angebot."],
			[395.0, "nft", 4, "NFT-Bros! Nicht jedes NFT ist echt."], [420.0, "avatar", 18, ""], [440.0, "influencer", 2, ""],
			[540.0, "influencer", 1, ""], [600.0, "saas", 1, ""], [630.0, "influencer", 2, "Viral!"], [690.0, "avatar", 24, ""],
			[720.0, "influencer", 1, ""], [800.0, "saas", 1, ""], [830.0, "influencer", 2, ""]],
		"overtime_events": [[35.0, "influencer", 1, ""], [62.0, "avatar", 16, ""], [80.0, "saas", 1, ""]],
		"teaser": "glitch",
		"lines": ["Das Meeting ist im Metaverse. Brille auf!", "Beine kommen im nächsten Update.", "Kannst du mich sehen? Ich lagge.",
			"Die Zukunft der Arbeit hat keine Beine.", "Mein Avatar trägt Anzug. Ich nicht."],
	},
	# Kartenbaum, Ebene 3 (Mining-Halle + Steueroase; docs/konzept-handelssaal.md): ein heller Börsensaal. Je Feld der Flut
	# (TideRule.PERIOD) ein erhöhtes, achteckiges Pit als Insel („octagon“: TideRule mit Achteck statt abgerundetem
	# Rechteck), dazwischen eine Flut aus Kurszetteln statt Wasser, sonst dieselbe Rechnung. Von den Eltern Hitze (HeatRule:
	# die Kurstafeln und Serverschränke der Händler sind die Wärmequellen) und Flut, dazu der Marktindex (MarketRule:
	# Bullenmarkt, Bärenmarkt, Börsenglocke). Daytrader (Tempo folgt dem Index) und Algo-Bots (nur auf Rasterlinien, beide
	# MarketFoes), von den Eltern Miner und Steuerberater; um 16 Uhr Krypto-Wal und Briefkastenfirma als Altlasten
	# (Spawner._legacy). Um 17 Uhr der Hochfrequenzhändler (Hft): Front-Running, Spoofing, Handelsstopp, Margin Call.
	{
		"id": "handelssaal", "model": "Trading-9T", "name": "Handelssaal", "role": "Kurstafeln und Telefone", "finale": "hft",
		"text": "Ein Börsensaal, in dem Kurszettel schneien. Der Index bestimmt, wie schnell die Finance Bros sind.",
		"rule": "Marktindex: Im Bullenmarkt sind Gegner schneller, im Bärenmarkt zäher.",
		"perks": ["Marktindex: Bullenmarkt macht Gegner schneller, Bärenmarkt zäher", "Börsenglocke: 20 s umgekehrte Wirkung",
			"Achteckige Pits, dazwischen die Flut aus Kurszetteln", "Hitze an Kurstafeln und Serverschränken",
			"Daytrader, Algo-Bots, Miner und Steuerberater", "16 Uhr: Krypto-Wal und Briefkastenfirma"],
		"decor": {"kurszettel": 2.2, "tickerband": 1.0, "telefonhoerer": 0.8, "notizpfeil": 0.8, "kaffeebecher": 0.8},
		"decor_count": [3, 6],
		"obstacles": "handel", "prop": "snack", "growth": 0.15, "octagon": true,
		"rules": ["markt", "hitze", "flut"],
		"mix": [[45.0, EnemyTypes.DAYTRADER, 0.12]],
		"events": [[60.0, "daytrader", 8, "Daytrader! Ihr Tempo folgt dem Marktindex."],
			[125.0, "miner", 1, "Ein Miner! Erledige ihn, bevor sein Rig steht."], [160.0, "algo", 1, "Ein Algo-Bot! Er fährt nur auf Linien."],
			[180.0, "daytrader", 10, ""], [225.0, "steuerberater", 1, "Ein Steuerberater! Seine Schilde fallen mit ihm."],
			[250.0, "algo", 2, ""], [285.0, "miner", 1, ""], [345.0, "algo", 6, "Algo-Bots im Verbund! Vorhersehbar, aber viele."],
			[400.0, "steuerberater", 1, ""], [430.0, "daytrader", 14, ""], [470.0, "algo", 8, ""], [520.0, "miner", 2, ""],
			[570.0, "steuerberater", 2, ""], [610.0, "algo", 8, ""], [650.0, "daytrader", 16, "Volatilität!"],
			[690.0, "miner", 1, ""], [730.0, "algo", 10, ""], [770.0, "steuerberater", 1, ""], [815.0, "algo", 10, ""],
			[850.0, "daytrader", 18, ""], [880.0, "miner", 1, ""]],
		"overtime_events": [[30.0, "algo", 8, ""], [62.0, "daytrader", 12, ""], [95.0, "steuerberater", 1, ""]],
		"lines": ["Buy the dip!", "Ich bin nicht gierig, ich bin effizient.", "Der Kurs? Immer nur nach oben.",
			"Stop-Loss ist was für Feiglinge.", "Hast du die Kurszettel gesehen? Überall."],
	},
	# Kartenbaum, Ebene 4 (Metaverse + Handelssaal; docs/konzept-singularitaet.md): das Innere des Modells, ein dunkles
	# Knotennetz, auf dessen Linien Lichtpunkte fließen (TemperatureRule.draw_ground). Kartenregel Temperatur
	# (TemperatureRule: Halluzinationen, Sortenwechsel, halluzinierte Angebote), von den Eltern Render-Nebel und Grafikfehler
	# (GlitchRule) und der Marktindex (MarketRule); keine Ränder, Hitze und Flut nicht. Agenten kopieren Fähigkeiten
	# (ModelFoes), von den Eltern Avatar und Algo-Bot. Um 14, 15 und 16 Uhr Erinnerungen an alte Endbosse (Spawner._memory,
	# „memories“: je Ebene der Topf; Aufsichtsrat mit fünf Körpern nicht, die Holding als Briefkastenfirma). Um 17 Uhr das
	# Frontier-Modell (Frontier: Pretraining, Fine-Tuning, Alignment, Singularität).
	{
		"id": "singularitaet", "model": "AGI-∞", "name": "Die Singularität", "role": "im Inneren des Modells", "finale": "frontier",
		"text": "Das Modell, um das alle gekämpft haben, wacht auf. Tokens fließen überall, und nicht alles davon ist echt.",
		"rule": "Halluzinationen: Manche Gegner und Tokens gibt es gar nicht.",
		"perks": ["Temperatur: steigt von 0,2 um 9 Uhr auf 2,0 um 17 Uhr", "Halluzinationen: Gegner und Tokens, die es nicht gibt",
			"Ab 1,0 andere Sorten, ab 1,5 halluzinierte Angebote", "Render-Nebel und Marktindex der Eltern",
			"Agenten, Avatare und Algo-Bots", "14 bis 16 Uhr: Erinnerungen an alte Endbosse"],
		"decor": {"knotenpunkt": 1.6, "lichtpfuetze": 1.2, "zahlenreihe": 1.0, "prompt": 0.8, "aufmerksamkeit": 0.8},
		"decor_count": [3, 6],
		"obstacles": "singularitaet", "prop": "snack", "growth": 0.15,
		"rules": ["temperatur", "glitch", "markt"],
		"mix": [[45.0, EnemyTypes.AVATAR, 0.06], [112.5, EnemyTypes.AGENT, 0.07], [225.0, EnemyTypes.ALGO_BOT, 0.04]],
		"events": [[70.0, "agent", 2, "Ein Agent! Er kopiert, was die anderen neben ihm können."],
			[150.0, "avatar", 10, "Avatare! Sie schweben durch Wände."], [205.0, "algo", 4, "Algo-Bots! Sie fahren nur auf Linien."],
			[270.0, "agent", 3, ""], [330.0, "avatar", 14, ""], [400.0, "algo", 6, ""], [460.0, "agent", 5, "Agenten im Verbund!"],
			[520.0, "avatar", 18, ""], [610.0, "algo", 8, ""], [700.0, "agent", 6, ""], [745.0, "avatar", 22, ""],
			[830.0, "algo", 10, ""], [860.0, "agent", 6, ""]],
		"memories": [["locust", "outsourcer", "liquidator"], ["hyperscaler", "wal", "holding"], ["avatar_ceo", "hft"]],
		"overtime_events": [[30.0, "agent", 5, ""], [62.0, "avatar", 16, ""], [95.0, "algo", 8, ""]],
		# Überstunden heißen hier „Nach der Singularität“ (Endlosmodus, Teil 3): je volle Bürostunde ein Endboss aus allen
		# Orten in voller Größe (Spawner.ENDLESS); geheimer Gast der Hausmeister (Janitor)
		"endless": true,
		"secret": "hausmeister",
		"lines": ["Kontextfenster: unendlich.", "Ich habe euer Budget gelesen.", "Das ist keine Halluzination, das ist Kreativität.",
			"Ich bin nur ein nächstes Token.", "Wer hat die Temperatur so hoch gedreht?"],
	},
]


## Kartenbaum (Wunsch von chrizz, 20.10.2026; Entwurf docs/kartenbaum.md): je Ebene die Kennungen von links nach rechts.
## Unter zwei Nachbarn steht ein Model, das beide zusammen freischalten (Feierabend auf beiden, egal auf welchem
## Effort). Ab Ebene 2 kommt der Endboss um 17 Uhr, Feierabend ist erst, wenn er fällt. Was noch nicht gebaut ist, steht
## in PLANNED und erscheint in der Kartenwahl gesperrt mit Vorschau; die Kennungen bleiben, wenn es gebaut wird.
const TREE := [["buero", "rechenzentrum", "fabrik", "zentrale"], ["campus", "halle", "oase"], ["metaverse", "handelssaal"],
	["singularitaet"]]
## Leben der Gegner je Ebene (Faktor zusätzlich zum Effort, Vorschau in der Kartenwahl)
## Ebene 4 vorläufig ×1,2 / ×1,15 / ×1,05 (docs/konzept-singularitaet.md; festgelegt nach der Bot-Messung)
const LEVEL_HP := [1.0, 1.1, 1.1, 1.2]
## Schaden und Zahl der Gegner je Ebene, ebenso zusätzlich zum Effort (docs/kartenbaum.md, „Wie die Ebenen schwerer
## werden“); Spawner rechnet alle drei über Game.tier ein, auf Ebene 1 bleibt alles mal 1
const LEVEL_POWER := [1.0, 1.05, 1.1, 1.15]
const LEVEL_CROWD := [1.0, 1.0, 1.0, 1.05]
## Ab dieser Ebene (Index in TREE, also Ebene 2) ist um 17 Uhr nicht Feierabend, sondern der Pflichttermin: Der
## Endboss des Models kommt, Feierabend ist erst, wenn er fällt (Game.duty)
const DUTY_LEVEL := 1
## Ebene 3: die Zwischenbosse um 16 Uhr in dieser Phase ihres Plans (legacy_phase)
const LEGACY_PHASE := 1
## Ebene 3: Zwischenbosse, deren zweite Phase ein eigener Körper ist (Sorte statt des Endbosses, Spawner._legacy): Die
## Holding hat je Körper einen Plan mit einer Phase (Holding.BODIES), BossPhases.pin griffe dort nicht; im Handelssaal
## kommt deshalb gleich die Briefkastenfirma, allein und ohne Nachfolger (Holding.register, „alone“)
const LEGACY_BODY := {"holding": EnemyTypes.SHELL_CO}
## Geplante Models: Kennung → Plan (Name, Texte, Endboss). Seit der Singularität sind alle Models des Baums gebaut; übrig
## ist der Rohbau als Testkarte (draft): nicht im Baum, nie in der Kartenwahl, Ebene aus „level“ (tree_level).
const PLANNED := {
	"rohbau": {"id": "rohbau", "model": "Rohbau-0", "name": "Rohbau", "role": "nur für Tests",
		"text": "Eine Baustelle für Probeläufe: neutral, ohne eigene Regeln.",
		"rule": "Keine eigene Regel.", "boss": "Der Probelauf", "level": 3},
}
## Kennung des Rohbaus für Tests und Probeläufe (draft)
const DRAFT_ID := "rohbau"


static func is_planned(id: String) -> bool:
	return PLANNED.has(id)


## Karte oder geplante Karte (für die Kartenwahl und Vorschau).
static func any_map(id: String) -> Dictionary:
	return PLANNED[id] if PLANNED.has(id) else get_map(id)


## Ebene im Kartenbaum, 0 für die Start-Models.
static func tree_level(id: String) -> int:
	for level in TREE.size():
		if id in TREE[level]:
			return level
	# Geplant, aber nicht im Baum (der Rohbau): Ebene aus dem Plan
	if PLANNED.has(id):
		return int(PLANNED[id].get("level", 0))
	return 0


## Die beiden Models darüber, die dieses freischalten (leer auf Ebene 1).
static func tree_parents(id: String) -> Array:
	for level in range(1, TREE.size()):
		var k: int = (TREE[level] as Array).find(id)
		if k >= 0:
			return [TREE[level - 1][k], TREE[level - 1][k + 1]]
	return []


static func get_map(id: String) -> Dictionary:
	id = RENAMED.get(id, id)
	for map in LIST:
		if map["id"] == id:
			return map
	return LIST[0]


static func index_of(id: String) -> int:
	id = RENAMED.get(id, id)
	for k in LIST.size():
		if LIST[k]["id"] == id:
			return k
	return 0


## Sichtbarer Name des Models, übersetzt (etwa „Rack-70B“).
## Ort einer Karte, übersetzt („Rechenzentrum“): so heißen Karten überall im Spiel (seit 0.17.15, Wunsch von chrizz:
## Orte statt Models; die Model-Mechanik kommt später anders).
static func place(map: Dictionary) -> String:
	return Lang.t(str(map["name"]))


## Model einer Karte („Rack-70B“): Daten für die spätere Model-Mechanik, wird vorerst nirgends angezeigt (place).
static func model(map: Dictionary) -> String:
	return Lang.t(str(map.get("model", map["name"])))


## Name einer Karte für Ende der Runde, Bestenliste, Lobby, Hinweise: der Ort (bis 0.17.14 „Rack-70B (Rechenzentrum)“).
static func label(map: Dictionary) -> String:
	return place(map)


## Der Endboss des Models (Schlüssel in Achievements.BOSSES, Art des Ereignisses in Spawner): auf Ebene 1 um 16 Uhr.
static func finale(id: String) -> String:
	return str(get_map(id).get("finale", "locust"))


## Wie viel schwerer die Ebene des Models ist, zusätzlich zum Effort: {level, hp, power, crowd} (Faktoren aus LEVEL_HP,
## LEVEL_POWER, LEVEL_CROWD). Auf Ebene 1 alles 1.
static func tier(id: String) -> Dictionary:
	var level := tree_level(id)
	return {"level": level, "hp": float(LEVEL_HP[level]), "power": float(LEVEL_POWER[level]),
		"crowd": float(LEVEL_CROWD[level])}


## Kommt um 17 Uhr der Pflichttermin (ab Ebene 2), statt Feierabend zu machen?
static func has_duty(id: String) -> bool:
	return tree_level(id) >= DUTY_LEVEL


## Altlasten um 16 Uhr: auf Ebene 2 die Endbosse beider Eltern zusammen, auf Ebene 3 die beiden Endbosse der Eltern als
## Zwischenbosse in je einer Phase (legacy_phase; Schlüssel wie finale). Gebaut ist das für Karten in LIST: Ein Rohbau der
## Ebene 3 (Maps.draft) hat keine, ebenso Ebene 4 (Boss-Ansturm kommt mit seiner Karte).
static func legacy(id: String) -> Array:
	var parents := tree_parents(id)
	if parents.size() != 2:
		return []
	var level := tree_level(id)
	if level == 2 and not is_planned(id) and parents.all(func(parent: String) -> bool: return tree_level(parent) == 1):
		return parents.map(func(parent: String) -> String: return finale(parent))
	if parents.any(func(parent: String) -> bool: return tree_level(parent) != 0):
		return []
	return parents.map(func(parent: String) -> String: return finale(parent))


## Phase, in der ein Zwischenboss um 16 Uhr kommt und bleibt (Index im Plan von BossPhases, −1: wie er ist). Ebene 3: die
## Endbosse der Ebene 2 „in je einer Phase, jeweils die zweite“ (docs/kartenbaum.md), also Phase 2 ohne Wechsel.
static func legacy_phase(id: String) -> int:
	return LEGACY_PHASE if tree_level(id) == 2 else -1


## Sorte, als die eine Altlast (Schlüssel wie finale) auf diesem Model kommt, wenn es nicht der Endboss selbst ist
## (LEGACY_BODY, nur Ebene 3); −1 sonst.
static func legacy_body(id: String, key: String) -> int:
	return int(LEGACY_BODY.get(key, -1)) if legacy_phase(id) >= 0 else -1


## Rohbau eines geplanten Models ab Ebene 2 (seit der Singularität sind alle gebaut, es bleibt DRAFT_ID), nur für Tests
## und Probeläufe (Game.use_map vor build): Kennung, Name und Texte des Plans auf einem neutralen Großraumbüro (Teppich,
## Büro-Deko, Snackautomaten, nichts im Weg, keine eigenen Ereignisse, Gewichte oder Notbeleuchtung), Endboss ist der
## Probelauf (Bosses.DRAFT_FINALES), ohne Kartenregeln. get_map kennt geplante Models weiter nicht (dort das
## Großraumbüro): Spiel, Koop-Server und Tagesauftrag kommen so nie an einen Rohbau. Leer für alles andere.
static func draft(id: String) -> Dictionary:
	if not PLANNED.has(id) or tree_level(id) < DUTY_LEVEL:
		return {}
	var map: Dictionary = (LIST[0] as Dictionary).duplicate(true)
	for key in ["id", "model", "name", "role", "text"]:
		map[key] = PLANNED[id][key]
	map["finale"] = "probe"
	map["rules"] = []
	map["draft"] = true
	# Ein Rohbau hat keine eigenen Bausteine (Walls): nicht die Mauern des Großraumbüros erben
	map.erase("walls")
	return map
