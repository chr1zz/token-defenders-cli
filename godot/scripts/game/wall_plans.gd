class_name WallPlans
## Bausteine der Mauern als Daten (Konzept docs/konzept-mauern.md; Wunsch von chrizz, 29.11.2026: „auf den karten muss es
## auch gebäude ähnliche mauern und hindernisse geben“). Je Karte ein Satz Grundrisse (SETS, Schlüssel wie Maps „walls“),
## von Hand als Textraster: eine Zeile je Zelle zu 16 Pixeln, ein Zeichen je Zelle (LEGEND). Walls verteilt sie je Runde
## über die endlose Karte: je Block zu 48 × 48 Zellen (768 Pixel) einer oder keiner (Anteil free), gewählt nach weight,
## gespiegelt nach mirror („xy“ beide Achsen, „x“ nur waagerecht, etwa wenn Monitore an einer Nordwand hängen, „“ nie).
## Für eine neue Karte (Stufe 2) braucht es nur einen Eintrag hier, die Kacheln in tools/mauern.py (THEMES) und „walls“ in
## Maps.LIST; Vorschau und Prüfung: python3 tools/mauern.py vorschau <Satz>.
##
## Bauregeln (Entscheidungen von chrizz, 29.11.2026: offene Räume gegen Camping, Großraumbüro locker, Start immer frei),
## geprüft in test_walls.gd für jeden Baustein in jeder Spiegelung:
## - Waagerechte massive Wände zwei Zellen tief (Krone und Front), senkrechte eine; Glas, Gitter und Stellwände eine Zelle.
## - Türen mindestens drei Zellen (48 Pixel), Tore vier bis sechs; vor und hinter jeder Tür frei.
## - Jeder Raum hat mindestens zwei Ausgänge: Ist eine Tür zu, ist trotzdem nichts abgeschnitten. Alles ist erreichbar,
##   und durch jede Engstelle passt ein Körper von drei Zellen.
## - Ein Baustein ist höchstens 42 Zellen breit und hoch (Walls hält MARGIN Zellen zum Rand des Blocks, also 96 Pixel Flur
##   zwischen zwei Gebäuden).
##
## Zeichen (LEGEND): „.“ (auch Leerzeichen) Boden im Gebäude, „:“ Boden eines buchbaren Raums (Besprechungsraum, Glasbox,
## Sitzungssaal: „Raum gebucht“, RoomBooking; je zusammenhängende Fläche ein Raum, Hallen und Flure nie), „x“ Schutt (Boden
## in einem Loch der Wand, Geisterfabrik), „#“ Wand, „m“ Wand mit Bildern auf der Front (Monitore, Whiteboard, Gemälde je
## Thema), „g“ Glas, „c“ Gitter (Käfig, Bauzaun), „s“ Stellwand (niedrig), „b“ massiver Block (USV, Telefonkabine, Regal,
## Aufzug), „u“ Block mit Front (Geräte, Glastür der Telefonkabine, Kisten im Regal, Aufzugstüren je Thema), „v“ Block mit
## zweiter Front (Rolltor zu, Küchenzeile), „+“ Tür (Schwelle; vor Glas als Glastür), „=“ Tor (Warnstreifen), „k“ Kaltgang
## (getönter Boden), „o“ offene Glastür am Ende eines Kaltgangs (nur Bild). Großbuchstaben sind Möbel aus obstacles.png in
## einer Reihe von links (FURNITURE, Reihenfolge wie die Codes ab FURNISHED): „R“ Serverschränke, „K“ Klimaschrank, „D“
## Schreibtisch, „C“ Kartons, „P“ Paletten, „A“ abgebauter Arbeitsplatz, „B“ Bronzestier, „E“ Tresen (Empfang, Bar), „F“
## Förderband, „G“ Gabelstapler, „H“ Drehbank, „L“ Pflanze, „M“ Presse, „N“ Sitzungstisch (Aufsichtsrat), „O“ Fässer,
## „Q“ Kopierer, „S“ Sofa, „T“ Konferenztisch, „V“ Vitrine, „Z“ Küchenzeile: Körper halten an ihnen an wie an den Möbeln
## draußen, Waffen fliegen darüber, der Weg der Gegner geht um sie herum.

## Codes je Zelle (Walls.building übersetzt die Zeichen damit)
const FLOOR := 0
const WALL := 1
const MONITOR := 2
const GLASS := 3
const CAGE := 4
const PARTITION := 5
const BLOCK := 6
const DEVICE := 7
const DOOR := 8
const GATE := 9
const COLD := 10
const OPEN := 11
const MEETING := 12
const RUBBLE := 13
const DEVICE2 := 14
## Möbel ab hier: Code − FURNISHED ist der Platz in FURNITURE
const FURNISHED := 16
const LEGEND := {".": FLOOR, " ": FLOOR, "#": WALL, "m": MONITOR, "g": GLASS, "c": CAGE, "s": PARTITION, "b": BLOCK,
	"u": DEVICE, "+": DOOR, "=": GATE, "k": COLD, "o": OPEN, ":": MEETING, "x": RUBBLE, "v": DEVICE2,
	"R": FURNISHED, "K": FURNISHED + 1, "D": FURNISHED + 2, "C": FURNISHED + 3, "P": FURNISHED + 4, "A": FURNISHED + 5,
	"B": FURNISHED + 6, "E": FURNISHED + 7, "F": FURNISHED + 8, "G": FURNISHED + 9, "H": FURNISHED + 10, "L": FURNISHED + 11,
	"M": FURNISHED + 12, "N": FURNISHED + 13, "O": FURNISHED + 14, "Q": FURNISHED + 15, "S": FURNISHED + 16,
	"T": FURNISHED + 17, "V": FURNISHED + 18, "Z": FURNISHED + 19}
## Möbel der Großbuchstaben in LEGEND (Namen in AtlasIndex.OBSTACLES), in derselben Reihenfolge
const FURNITURE := ["rack", "klima", "schreibtisch", "kartons", "paletten", "abgebaut", "stier", "tresen", "foerderband",
	"stapler", "drehbank", "pflanze", "presse", "sitzungstisch", "faesser", "kopierer", "sofa", "konferenztisch", "vitrine",
	"kueche"]

## Kacheln in walls.png (tools/mauern.py): je Thema ROWS Zeilen zu 16 Kacheln ab Zeile row; Zeile 0 Wand, 1 Glas, 2 Gitter,
## 3 Block, 4 Stellwand (Kachel = Nachbarn derselben Art: oben 1, rechts 2, unten 4, links 8), 5 Deko (DECO_*). signs:
## Über jeder Tür und jedem Tor leuchtet ein grünes Notausgangsschild (Geisterfabrik, im Dunkeln ein Lichtpunkt, Darkness).
const THEMES := {"rz": {"row": 0}, "buero": {"row": 6}, "fabrik": {"row": 12, "signs": true}, "zentrale": {"row": 18}}
const ROWS := 6
const DECO_ROW := 5
const DECO_SHADOW_DOWN := 0
const DECO_SHADOW_RIGHT := 1
const DECO_GATE_H := 2
const DECO_GATE_V := 3
const DECO_DOOR_H := 4
const DECO_DOOR_V := 5
const DECO_GLASSDOOR_H := 6
const DECO_GLASSDOOR_V := 7
const DECO_COLD := 8
const DECO_OPEN := 9
const DECO_MONITOR := 10
const DECO_DEVICE := 11
const DECO_MEETING := 12
const DECO_SIGN := 13
const DECO_DEVICE2 := 14
const DECO_RUBBLE := 15

## Je Karte: Thema der Kacheln, Anteil freier Blöcke, Grundrisse (Skizzen 1 bis 4 im Konzept). Überbaut heißt wie in den
## Skizzen: Wände samt geschlossener Räume (Türen zu gedacht), im Mittel über alle Blöcke samt freien.
## - Rechenzentrum (Skizze 2, Stufe 1, etwa 17 %): Datenhalle mit Toren und zwei Kaltgängen (Flure mit zwei Enden, nie
##   Sackgassen) samt Käfig, kleine Halle, Käfigreihe, Leitstand mit Schleuse und USV, Netzraum mit Käfig, Batterieraum,
##   Kühlanlage im Gitterzaun, Lager mit Glasbüro.
## - Großraumbüro (Skizze 1, locker, etwa 6 %; Entscheidung von chrizz: Glasboxen, Stellwände, keine geschlossenen Räume):
##   Besprechungsraum und zwei Fokusräume aus Glas, Teeküche (nach Süden offen) mit Telefonkabinen, Schreibtischreihen mit
##   Stellwänden (Lücken 64 Pixel), Druckerraum mit Aktenschränken, Konferenzraum aus Glas mit drei Türen, Lounge mit
##   Telefonkabinen und Glasbox, Schulungsraum mit Whiteboard. Buchbar: alle Glasboxen, Druckerraum, Schulungsraum.
## - Geisterfabrik (Skizze 3, etwa 16 %): Werkhalle mit halb offenem Rolltor, Toren, Löchern und Trennwand, Hochregallager
##   (Gänge 48 Pixel), Büro des Werkleiters mit kaputtem Glas und Bauzaun, Mauerreste mit Pförtnerhaus, Lagerhalle mit
##   Rolltor, Kesselhaus. Über jeder Tür ein grünes Notausgangsschild. Buchbar: nur das Büro des Werkleiters.
## - Konzernzentrale (Skizze 4, etwa 8 %): Vorstandsetage (Sitzungssaal aus Glas mit Goldrahmen, Vorzimmer und Chefbüro mit
##   Hintertür), beide auch einzeln, Galerie mit freistehenden Wänden und Kunstkabinett, Lobby mit Empfang, Aufzugskern, Stier
##   und Bar, kleiner Konferenzraum, Champagnerbar. Buchbar: Sitzungssäle, Konferenzraum, Vorzimmer und Chefbüro.
const SETS := {
	"rechenzentrum": {
		"theme": "rz",
		"free": 0.2,
		"plans": [
			{"id": "datenhalle", "weight": 2.0, "mirror": "xy", "rows": [
				"#########################=====####",
				"#########################=====####",
				"#................................#",
				"#.KK.............................=",
				"#................................=",
				"#.....................cccccccc...=",
				"#...RRRRRRRRRRRRRR....c......c...=",
				"#..okkkkkkkkkkkkkko...c......c...#",
				"#..okkkkkkkkkkkkkko...+.RRRR.c...#",
				"=..okkkkkkkkkkkkkko...+......c...#",
				"=...RRRRRRRRRRRRRR....+......c...#",
				"=.....................c......c...#",
				"=.....................c......c...#",
				"=.....................ccc+++cc...#",
				"#...RRRRRRRRRRRRRR...............#",
				"#..okkkkkkkkkkkkkko..............=",
				"#..okkkkkkkkkkkkkko..............=",
				"#..okkkkkkkkkkkkkko..............=",
				"#...RRRRRRRRRRRRRR...............=",
				"#...........................CC...=",
				"#................................#",
				"#................................#",
				"#############======###############",
				"#############======###############",
			]},
			{"id": "nebenhalle", "weight": 1.5, "mirror": "xy", "rows": [
				"####====##################",
				"####====##################",
				"#........................#",
				"#...................KK...#",
				"#........................#",
				"#........................#",
				"#...RRRRRRRRRRRRRR.......=",
				"#..okkkkkkkkkkkkkko......=",
				"#..okkkkkkkkkkkkkko......=",
				"#..okkkkkkkkkkkkkko......=",
				"=...RRRRRRRRRRRRRR.......#",
				"=........................#",
				"=........................#",
				"=...................KK...#",
				"#........................#",
				"#........................#",
				"#################=====####",
				"#################=====####",
			]},
			{"id": "kaefigreihe", "weight": 1.2, "mirror": "xy", "rows": [
				"ccc+++cc....cccccccc....ccc+++cc",
				"c......c....c......c....c......c",
				"c......c....c......c....c......c",
				"c......c....+......c....c......c",
				"c......c....+......+....c......c",
				"c.RRRR.c....+.RRRR.+....c.RRRR.c",
				"c......c....c......+....c......c",
				"c......c....c......c....c......c",
				"c......c....c......c....c......c",
				"c......c....c......c....c......c",
				"cc+++ccc....ccc+++cc....cc+++ccc",
			]},
			{"id": "leitstand", "weight": 1.2, "mirror": "x", "rows": [
				"#########............bbbbbb...",
				"#########............bbbbbb...",
				"g.......g............bbbbbb...",
				"+.......+............uuuuuu...",
				"+.......+.....................",
				"+.......+.....................",
				"g.......g.....................",
				"#########.....................",
				"#########............bbbbbb...",
				".....................bbbbbb...",
				".....................bbbbbb...",
				".....................uuuuuu...",
				"################..............",
				"#mmmmmmmmmmmmmm#..............",
				"#::::::::::::::#..............",
				"#::::::::::::::#..............",
				"+::::::::::::::+..............",
				"+::DDD:DDD:DDD:+..............",
				"+::::::::::::::+...CC...CC....",
				"#::::::::::::::#..............",
				"#::::::::::::::#..............",
				"#::::::::::::::#..............",
				"#ggggg+++gggggg#..............",
			]},
			{"id": "netzraum", "weight": 1.0, "mirror": "xy", "rows": [
				"########++++########",
				"########++++########",
				"#..................#",
				"#..................#",
				"#..................#",
				"#....cccccccccc....#",
				"#....c........c....#",
				"+....+........+....+",
				"+....+.RRRRRR.+....+",
				"+....+........+....+",
				"#....c........c....#",
				"#....c........c....#",
				"#....cccccccccc....#",
				"#..................#",
				"#..............KK..#",
				"#..................#",
				"###++++#############",
				"###++++#############",
			]},
			{"id": "batterieraum", "weight": 1.0, "mirror": "xy", "rows": [
				"###########++++###########",
				"###########++++###########",
				"#........................#",
				"#........................#",
				"#........................#",
				"#...bbbb...bbbb...bbbb...+",
				"+...bbbb...bbbb...bbbb...+",
				"+...uuuu...uuuu...uuuu...+",
				"+........................+",
				"#........................#",
				"#........................#",
				"#...KK.............CC....#",
				"#........................#",
				"#........................#",
				"##########################",
				"##########################",
			]},
			{"id": "kuehlung", "weight": 1.0, "mirror": "xy", "rows": [
				"ccc====ccccccccccccccccccc",
				"c........................c",
				"c........................c",
				"c........................c",
				"c...bbbbbbb....bbbbbbb...+",
				"c...bbbbbbb....bbbbbbb...+",
				"c...bbbbbbb....bbbbbbb...+",
				"c...uuuuuuu....uuuuuuu...c",
				"c........................c",
				"c........................c",
				"c........................c",
				"c........................c",
				"+...bbbbbbb....bbbbbbb...c",
				"+...bbbbbbb....bbbbbbb...c",
				"+...bbbbbbb....bbbbbbb...c",
				"+...uuuuuuu....uuuuuuu...c",
				"c........................c",
				"c........................c",
				"c........................c",
				"cccccccccccccccccc====cccc",
			]},
			{"id": "lager", "weight": 1.0, "mirror": "xy", "rows": [
				"###====###############",
				"###====###############",
				"#............gggggggg#",
				"#............g::::::g#",
				"#............+::DDD:g#",
				"#..CC.PP.....+::::::g#",
				"#............+::::::g#",
				"#............g::::::g#",
				"#............gg+++ggg#",
				"#..CC.PP.............#",
				"#....................+",
				"+....................+",
				"+....................+",
				"+..CC.PP......CCCC...#",
				"#....................#",
				"#....................#",
				"##############++++####",
				"##############++++####",
			]},
		],
	},
	"buero": {
		"theme": "buero",
		"free": 0.25,
		"plans": [
			{"id": "glasboxen", "weight": 1.5, "mirror": "xy", "rows": [
				"ggg+++ggggggggggg....ggggggggg",
				"g:::::::::::::::g....g:::::::g",
				"gL::::::::::::::g....+::DDD::g",
				"g:::::::::::::::g....+:::::::+",
				"g:::::::::::::::g....+:::::::+",
				"g:::::::::::::::g....g:::::::+",
				"g:::TTTTTTTT::::g....g::::L::g",
				"g:::::::::::::::g....ggggggggg",
				"g:::::::::::::::g.............",
				"g:::::::::::::::g.............",
				"g::::::::::::::Lg.............",
				"g:::::::::::::::g....ggggggggg",
				"ggggggggggg+++ggg....g:::::::g",
				".....................+::DDD::g",
				".....................+:::::::+",
				".....................+:::::::+",
				"..L..................g:::::::+",
				"......SSS............g:::::::g",
				".....................ggggggggg",
			]},
			{"id": "teekueche", "weight": 1.0, "mirror": "x", "rows": [
				"####################......",
				"##############mmmm##...bb.",
				"#.ZZZZZZZZZZZ......#...uu.",
				"#..................#......",
				"#..................#......",
				"#..................#......",
				"#....TTTTTT........#...bb.",
				"#..................#...uu.",
				"#L................L#......",
				"..........................",
				"..........................",
				".......................bb.",
				".......................uu.",
				"..........................",
			]},
			{"id": "arbeitsplaetze", "weight": 2.0, "mirror": "xy", "rows": [
				"................................",
				"................................",
				".DDDDD.DDDDD......DDDDD.DDDDD...",
				"sssssssssssss....sssssssssssss..",
				".DDDDD.DDDDD......DDDDD.DDDDD...",
				"................................",
				"................................",
				"...............................L",
				"...............L................",
				"................................",
				"................................",
				".DDDDD.DDDDD......DDDDD.DDDDD...",
				"sssssssssssss....sssssssssssss..",
				".DDDDD.AAAAA......DDDDD.DDDDD...",
				"...............................L",
				"................................",
			]},
			{"id": "druckerraum", "weight": 1.0, "mirror": "x", "rows": [
				"############...............",
				"######vvvv##...............",
				"#::::::::::#...............",
				"+::QQ::::::#....DDDDD.DDDDD",
				"+::::::::::#...ssssssssssss",
				"+::::::::::#....DDDDD.AAAAA",
				"#::::::::::#...............",
				"#::::::::CC#...............",
				"######+++###...............",
				"######+++###...............",
				"..............L............",
				"...........................",
			]},
			{"id": "konferenz", "weight": 1.0, "mirror": "xy", "rows": [
				"gggg+++ggggggggggggggg..",
				"g::::::::::::::::::::g..",
				"g:::::::::::::::::::Lg..",
				"g::::::::::::::::::::g..",
				"g::::::::::::::::::::g..",
				"g::::TTTTTTTTTT::::::g..",
				"g::::::::::::::::::::+..",
				"g::::::::::::::::::::+..",
				"g::::::::::::::::::::+..",
				"g::::::::::::::::::::g..",
				"g::::TTTTTTTTTT::::::g..",
				"g::::::::::::::::::::g..",
				"g::::::::::::::::::::g..",
				"gL:::::::::::::::::::g..",
				"ggggggggggggggg+++gggg..",
				"........................",
				".......................L",
			]},
			{"id": "lounge", "weight": 1.0, "mirror": "x", "rows": [
				"............................",
				".bb...bb...bb...bb..........",
				".uu...uu...uu...uu..........",
				"............................",
				"............................",
				"...................ggg+++ggg",
				"..............L....g:::::::g",
				"..SSS....SSS.......+:::::::g",
				"...................+:::::::g",
				"...................+::DDD::g",
				"......L............g:::::::g",
				"...................g::::::Lg",
				"...................ggggggggg",
				"............................",
			]},
			{"id": "schulung", "weight": 0.8, "mirror": "x", "rows": [
				"######################",
				"######mmmmmmmmmm######",
				"#:::::::::::::::::::L#",
				"#::::::::::::::::::::#",
				"#::::::::::::::::::::#",
				"+::DDDDDDD::DDDDDDD::#",
				"+::::::::::::::::::::#",
				"+::::::::::::::::::::#",
				"#::DDDDDDD::DDDDDDD::+",
				"#::::::::::::::::::::+",
				"#::::::::::::::::::::+",
				"#::DDDDDDD::DDDDDDD::#",
				"#::::::::::::::::::::#",
				"#########++++#########",
				"#########++++#########",
				"......................",
			]},
		],
	},
	"fabrik": {
		"theme": "fabrik",
		"free": 0.2,
		"plans": [
			{"id": "werkhalle", "weight": 2.0, "mirror": "x", "rows": [
				"######vvv===###############xxx########",
				"#####mvvv===###############xxx##mm####",
				"#.....................#..............#",
				"#.....................#..............#",
				"#.....................#..............#",
				"#................OO...#..............#",
				"#.....................#..PP.PP.......#",
				"#...HHH......MM.......#..............#",
				"#.....................#..............#",
				"#.....................#..............=",
				"#.....................#..............=",
				"#.....................#..............=",
				"#...FFFF....FFFF......#..............=",
				"#....................................=",
				"#....................................#",
				"+....................................#",
				"+....................................#",
				"+....................................#",
				"#........................HHH.........#",
				"#..............GG....................#",
				"#..............................MM....#",
				"#..OO................................#",
				"#....................................#",
				"#.....OO.........................PP..#",
				"#####################xxxx#############",
				"#####################xxxx#############",
			]},
			{"id": "hochregal", "weight": 1.2, "mirror": "x", "rows": [
				"....................",
				"..bbbbbbbbbbbbbbb...",
				"..uuuuuuuuuuuuuuu...",
				"....................",
				"....................",
				"....................",
				"..bbbbbbbbbbbbbbb...",
				"..uuuuuuuuuuuuuuu...",
				"....................",
				"..................PP",
				"....................",
				"..bbbbbbbbbbbbbbb...",
				"..uuuuuuuuuuuuuuu...",
				"....................",
				"OO..................",
				"....................",
				"..bbbbbbbbbbbbbbb...",
				"..uuuuuuuuuuuuuuu...",
				"....................",
				"....................",
				"....................",
			]},
			{"id": "werkleiter", "weight": 1.0, "mirror": "xy", "rows": [
				"gggggggxxxggg.............",
				"g:::::::::::g.............",
				"+:::::::::::g.............",
				"+:::::::::::g.............",
				"+::AAA::::::g...cccccccccc",
				"g:::::::::::g...c........c",
				"g:::::::::::g...=........c",
				"g::::::::CC:g...=.PP.PP..c",
				"ggggxxxxggggg...=........c",
				"................=........c",
				"................c..OOO...c",
				"................c........c",
				"..OO............ccc...cccc",
				"..........................",
				"..........................",
			]},
			{"id": "ruinen", "weight": 1.0, "mirror": "x", "rows": [
				"........................#####...",
				".#########xx......PP....#####...",
				".#########..............#.......",
				".#......................#.......",
				".#......................#.......",
				".#............#######xx.#.......",
				".#............#######....x......",
				"..x.............................",
				"..........................#####.",
				"..........................#####.",
				"...............OO.........#####.",
				".....cccccccc.............#mmm#.",
				"................................",
			]},
			{"id": "lagerhalle", "weight": 1.2, "mirror": "x", "rows": [
				"####=====######vvvvv########",
				"####=====######vvvvv########",
				"#..........................#",
				"#..........................#",
				"#..........................#",
				"#...bbbbbbbbb....PP.PP.....#",
				"#...uuuuuuuuu..............#",
				"#..........................#",
				"#..........................+",
				"#..........................+",
				"#..........................+",
				"#..............bbbbbbbbb...#",
				"=..............uuuuuuuuu...#",
				"=..........................#",
				"=..........................#",
				"=...CC..PP.................#",
				"#......................OO..#",
				"#..........................#",
				"############xxxx############",
				"############xxxx############",
			]},
			{"id": "kesselhaus", "weight": 1.0, "mirror": "x", "rows": [
				"###############xxx######",
				"###mm##########xxx######",
				"#......................#",
				"#......................#",
				"#......................+",
				"#...bbbbb..OO..........+",
				"#...bbbbb..............+",
				"+...bbbbb..............#",
				"+...bbbbb..............#",
				"+.............bbbbb....#",
				"#.............bbbbb....#",
				"#.............bbbbb....#",
				"#...HHH.......bbbbb....#",
				"#......................#",
				"#......................#",
				"#.................OO...#",
				"###=====################",
				"###=====################",
			]},
		],
	},
	"zentrale": {
		"theme": "zentrale",
		"free": 0.25,
		"plans": [
			{"id": "vorstandsetage", "weight": 1.5, "mirror": "x", "rows": [
				"ggggggggggggggg...########################",
				"g:::::::::::::g...#############mmm###vv###",
				"g::::::::::::Lg...#::::::::#:::::::::::::#",
				"g:::::::::::::g...#::::::::#:::::::::::::#",
				"g:::::::::::::+...#:DDD::::+::::::::::::V#",
				"g:::::::::::::+...#::::::::+::::NNN::::::#",
				"g::NNNNNNNNNN:+...#::::::::+:::::::::::::#",
				"g:::::::::::::g...#::::::::#:::::::::::::#",
				"g:::::::::::::g...#::::::::#:::::::::::::#",
				"g:::::::::::::g...#::::::L:#:SSS:::::::::#",
				"g:::::::::::::g...###+++############+++###",
				"ggg+++ggggggggg...###+++############+++###",
				"..........................................",
				"................L.........................",
			]},
			{"id": "sitzungssaal", "weight": 1.0, "mirror": "xy", "rows": [
				"gggggggggggggggggggg..",
				"g::::::::::::::::::g..",
				"gL:::::::::::::::::g..",
				"g::::::::::::::::::g..",
				"g::::::::::::::::::+..",
				"g::::::::::::::::::+..",
				"g:::NNNNNNNNNNNN:::+..",
				"g::::::::::::::::::g..",
				"g::::::::::::::::::g..",
				"g::::::::::::::::::g..",
				"g:::::::::::::::::Lg..",
				"ggggggggg+++gggggggg..",
				"......................",
				".....................L",
				"......................",
			]},
			{"id": "vorstand", "weight": 1.0, "mirror": "x", "rows": [
				"########################..",
				"#############mmm###vv###..",
				"#::::::::#:::::::::::::#..",
				"#::::::::#:::::::::::::#..",
				"#:DDD::::+::::::::::::V#..",
				"#::::::::+::::NNN::::::#..",
				"#::::::::+:::::::::::::#..",
				"#::::::::#:::::::::::::#..",
				"#::::::::#:::::::::::::#..",
				"#::::::L:#:SSS:::::::::#..",
				"###+++############+++###..",
				"###+++############+++###..",
				"..........................",
				".........................L",
			]},
			{"id": "galerie", "weight": 1.0, "mirror": "x", "rows": [
				"##################.............",
				"##mm####mm####mm##.............",
				"#..............................",
				"#.....V.....V.......####+++####",
				"#...................#mm#+++#mm#",
				"#...................#.........#",
				"#...#####...#####...#.........#",
				"#...#mmm#...#mmm#...+.........#",
				"....................+.........#",
				"....................+....V....#",
				"....................#.........#",
				"....................#.........#",
				"..L.................#.........#",
				"....................####+++####",
				".........SSS........####+++####",
				"...............................",
			]},
			{"id": "lobby", "weight": 1.2, "mirror": "x", "rows": [
				"................................",
				"..###########.....bbbbbbbbbbb...",
				"..####mmm####.....bbbbbbbbbbb...",
				"..................bbbbbbbbbbb...",
				"..................bbbbbbbbbbb...",
				"..................uuuuuuuuuuu...",
				".L.EEEEEEEEE.L..................",
				"................................",
				"..............................L.",
				".......................SSS......",
				"................................",
				".................BBB............",
				"................................",
				"................................",
				".......................SSS......",
				"...EEEEEEEE.....................",
				"............L...................",
				"................................",
			]},
			{"id": "konferenzraum", "weight": 1.0, "mirror": "xy", "rows": [
				"gg+++ggggggggg..",
				"g:::::::::::Lg..",
				"g::::::::::::g..",
				"g::::::::::::g..",
				"g::::::::::::g..",
				"g::NNNNNNNN::g..",
				"g::::::::::::g..",
				"g::::::::::::g..",
				"g::::::::::::g..",
				"gggggggg+++ggg..",
				"................",
				"...............L",
			]},
			{"id": "bar", "weight": 0.8, "mirror": "x", "rows": [
				"####################",
				"####mmm######mmm####",
				"#..................#",
				"#...EEEEEEEEEEEE..L#",
				"#..................#",
				"+..................#",
				"+..................+",
				"+..................+",
				"#.SSS.........SSS..+",
				"#..................#",
				"#L.................#",
				"########++++########",
				"########++++########",
				"....................",
			]},
		],
	},
}

## Der Praktikantenraum (Kopierraum, „im Archiv vergessen“) am Fundort des Praktikanten: Walls.setup setzt ihn in jeder Runde
## mittig auf die Stelle aus InternSpot.choose (Walls.intern_room), auch wenn diesmal keiner draußen sitzt. Vier Türen zu fünf
## Zellen, innen 21 × 21 Zellen (336 Pixel): Der Kreis um den Praktikanten (InternRing.RADIUS 120, Durchmesser 240) liegt
## ganz darin, dazu die freie Fläche um ihn (InternSpot.CLEAR 160) mit Platz für eine Figur, auch wenn das Raster der Zellen
## den Raum bis zu acht Pixel neben die Stelle rückt (der Entwurf aus Stufe 1 hatte 19 Zellen, je nach Lage auf dem Raster
## hätte die Wand dann in die freie Fläche geragt). Er ist nie buchbar („Raum gebucht“): Hier ist der Kreis die Aufgabe.
const INTERN_ROOM := {"id": "praktikantenraum", "weight": 0.0, "mirror": "", "rows": [
		"#########+++++#########",
		"#########+++++#########",
		"#.....................#",
		"#CC...................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"+.....................+",
		"+.....................+",
		"+.....................+",
		"+.....................+",
		"+.....................+",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#.....................#",
		"#...................CC#",
		"#.....................#",
		"#########+++++#########",
		"#########+++++#########",
	]}


## Grundriss mit dieser Kennung aus dem Satz (leer, wenn es ihn nicht gibt).
static func plan(set_id: String, id: String) -> Dictionary:
	if id == INTERN_ROOM["id"]:
		return INTERN_ROOM
	for entry: Dictionary in SETS.get(set_id, {}).get("plans", []):
		if str(entry["id"]) == id:
			return entry
	return {}
