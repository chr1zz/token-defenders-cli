class_name HumanPilot
extends AutoPilot
## Autopilot v3, ein Spielermodell für Messreihen: spielt, wie Menschen spielen, statt alles zu sehen und
## sofort zu reagieren. Er achtet nur auf einen Umkreis im sichtbaren Bild, entscheidet ein paar Mal pro
## Sekunde und handelt erst nach seiner Reaktionszeit; mit Tastatur kennt er nur acht Richtungen. Er denkt
## voraus, wohin die Finance Bros laufen, kreist um die Horde, sammelt Tokens im Vorbeilaufen, geht für
## Koffer und Pizza ein Risiko ein, tritt aus angekündigten Landeplätzen, Kisten und stromlosen Bereichen der
## Endbosse und hat ab und zu Aussetzer. Ab Ebene 2 zieht es ihn um 17 Uhr zum Pflichttermin (DUTY_PULL), Einschläge und
## brennende Flächen der Bosse mit Phasen meidet er wie die anderen Markierungen und Flächen. Auf dem Cloud-Campus
## rechnet er Latenzfelder (MapRule.danger) und den Pitch der SaaS-Vertriebler (Bosses.campus_danger) als Gefahr, zieht
## es ihn zum Vertriebler, der ihm ein Abo verkauft hat (SAAS_PULL), sind Subagents mit Beute Beute und der Anker kein
## Gegner, vor dem man wegläuft. Im Gedränge (Fassung 4, seit 12.12.2026, wächst mit der Fertigkeit) sucht er Lücken in
## der Horde (gaps), konzentriert sich, je näher sie kommt (alert, der wirksamste Hebel), lässt Bossen mehr Platz
## (respect), holt sich Snackautomaten im Bild (snacks) und wählt Gegenstände eher wie unsere Spieler (insight,
## PASSIVE_TASTE). Geeicht an Feierabend und Tod im Median unserer Spieler auf dem Stand, den sie gespielt haben
## (docs/balancing.md, „Spielermodell v4“).
## Beim Aufstieg wählt er nach Vorlieben mit etwas Zufall, würfelt neu, wenn nichts passt, und weiß erst mit
## Erfahrung, welche Gegenstände Waffen entwickeln. Alle Stellschrauben hängen an der Fertigkeit von 0
## (Neuling) bis 1 (Profi) und lassen sich einzeln überschreiben, um das Modell an der Rundenstatistik echter
## Spieler zu eichen (tools/bots.py, tools/runden.py). Bis 0.17.1 hieß er Autopilot v2 und war an YouTube-Videos
## geeicht; seit 0.17.2 ist er als Autopilot v3 an unseren eigenen Spielern geeicht (EICHUNG, eigene.py).

## Spielertypen und ihre Fertigkeit
const PERSONAS := {"neuling": 0.0, "gelegenheit": 0.35, "erfahren": 0.65, "profi": 1.0}
## Fassung des Spielermodells in den Runden der Bots (bots.gd, „modell“ im Bot-Teil), damit Auswertungen sie trennen:
## ohne Angabe v2 (an Videos geeicht), 3 seit der Rundenstatistik mit Schaden, Ausweichen und Sammeln (Schema 5), an
## der das Modell als Autopilot v3 an unseren Spielern geeicht wird, 4 seit 12.12.2026 mit dem Umgang mit dem Gedränge
## (CROWD_KEYS, EICHUNG_4). Erhöhen, wenn sich das Modell grundlegend ändert. Ältere Fassungen bleiben über model wählbar
## (MODELS), damit frühere Messreihen Runde für Runde gleich ausgehen.
const MODEL := 4
const MODELS := [3, 4]
## Stellschrauben bei Fertigkeit 0 und 1, dazwischen linear
const RANGES := {
	## Sekunden vom Sehen bis zum Handeln (Mittelwert, je Entscheidung gestreut)
	"reaction": [0.36, 0.18],
	## Entscheidungen pro Sekunde; dazwischen bleibt die Richtung
	"rate": [4.0, 10.0],
	## Umkreis in Pixeln, auf den er achtet (höchstens das sichtbare Bild)
	"scan": [110.0, 260.0],
	## Sekunden, die er Gegner und den eigenen Weg vorausdenkt
	"foresight": [0.3, 0.9],
	## Streuung der Richtung (Bogenmaß; mit Tastatur die Hälfte, dann auf acht Richtungen gerundet)
	"noise": [0.4, 0.07],
	## Gewicht der Gefahr und der Beute
	"caution": [0.6, 1.3],
	## Abstand in Pixeln, ab dem ihm Gegner unbehaglich nahe sind (die Gefahr fällt darüber exponentiell ab)
	"margin": [4.0, 7.0],
	## Abstand in Pixeln, auf den er die Horde herankommen lässt, damit die Waffen treffen
	"engage": [60.0, 40.0],
	"greed": [1.15, 0.95],
	## Kreist um die Horde auf diesem Abstand, statt geradeaus wegzulaufen
	"kite": [0.25, 1.2],
	## Um so viel muss eine andere Richtung besser sein, damit er umlenkt (sonst bleibt er bei seiner)
	"commit": [0.7, 0.4],
	## Aussetzer pro Minute und wie lange einer dauert (in der Zeit bleibt die Richtung)
	"lapses": [2.5, 0.3],
	"lapse_time": [0.9, 0.4],
	## Anteil der Entscheidungen, bei denen er auf Hindernisse achtet
	"walls": [0.5, 1.0],
	## Kennt die Partner für Entwicklungen auch ohne Erfahrung
	"knowledge": [0.0, 1.0],
	## Bleibt bei wenigen Waffen und baut sie aus, statt Neues zu nehmen
	"focus": [0.2, 0.95],
	## Zufall bei der Wahl im Aufstieg (Temperatur)
	"temper": [1.2, 0.25],
	## Bei wenig Leben: vorsichtiger (über 1) oder fahrig (unter 1)
	"composure": [0.6, 1.6],
	## Stehen bleiben, wenn nichts drängt: Zuschlag für „stehen“ gegenüber dem Laufen (0: steht nie freiwillig)
	"patience": [0.0, 0.0],
	## Freiwillig stehen nur, wenn kein Gegner schneller als in so vielen Sekunden heran ist (Menschen stehen, wenn
	## es sicher ist: In den Videos ist die Horde beim Stehen 30 bis 50 % weiter weg als beim Laufen)
	"stand_safe": [1.0, 1.0],
	## Kurz loslassen bei einem Richtungswechsel über 60 Grad (Stick durch die Mitte, Taste los vor der
	## nächsten): Wahrscheinlichkeit und mittlere Dauer in Sekunden
	"gap_chance": [0.0, 0.0],
	"gap_time": [0.12, 0.12],
	## Kurz zögern, auch ohne Richtungswechsel (orientieren, auf Gegner warten): Halte je Minute und Dauer in
	## Sekunden, nur wenn die Horde nicht drückt
	"hesitate": [0.0, 0.0],
	"hesitate_time": [0.3, 0.3],
	## Wie weit er je Entscheidung höchstens umlenkt (Grad); Menschen lenken meist in kleinen Schritten nach.
	## Droht auf dem bisherigen Weg ein Zusammenstoß, darf er jede Richtung nehmen
	"turn_limit": [180.0, 180.0],
	## Gedränge (seit 07.12.2026): Zug zu Lücken in der Horde, also Richtungen mit freier Strecke bis an den Rand dessen,
	## worauf er achtet (scan); je dichter sie ihn schon einschließt, desto stärker (GAPS_URGENT). Neulinge sehen die Lücke
	## kaum, Profis lesen die Horde. Gemessen am 12.12.2026: ohne gaps weder mehr noch weniger Siege (im Rauschen), die
	## Bewegung bleibt menschlich; bleibt als Teil des Verhaltens, kostet rund 15 % Rechenzeit
	"gaps": [1.0, 4.0],
	## Gedränge: Konzentration, wenn die Horde nahe ist (ab 0; ALERT_*). Je näher der nächste Gegner (unter ALERT_NEAR), desto
	## schneller reagiert und entscheidet er, und dicht dran (STEADY_GAP) zögert er nicht und lässt beim
	## Umlenken nicht los. Neulinge spielen im Gedränge so fahrig wie sonst, Erfahrene lesen die Horde und sind dort am besten.
	## Geeicht am 12.12.2026 (docs/balancing.md, „Spielermodell v4“): Gelegenheit 0,33 und Erfahren 0,5 treffen Feierabend und Tod
	## im Median echter Spieler in den ersten und den späteren Runden; mit 1,3 und 2,1 (Entwurf vom 07.12.) überlebten sie die
	## Mitte des Tages viel zu oft (Tod im Median 9 bis 12 statt 4 bis 6 min)
	"alert": [0.13, 0.7],
	## Gedränge: Abstand in Pixeln, den er Bossen und Minibossen zusätzlich lässt (er sieht sie um so viel größer); Neulinge
	## kreisen um den Hedgefonds-Manager so nahe wie um einen Junior-Analysten
	"respect": [5.0, 30.0],
	## Gedränge: Polster in Pixeln, um das er jeden Gegner beim Vorausdenken größer sieht (Gefahr, nicht das Kreisen). Unsere
	## Spieler halten die Horde rund 20 Pixel weiter weg als das Modell 3 (Nähe 0,81 s Laufweg in den ersten Runden, 0,88 bis
	## 1,03 s später, Modell 3: 0,62); mit Nahkampfwaffen nur so viel, wie engage es erlaubt. Gemessen am 12.12.2026: 15 ändert
	## kaum etwas, 30 bringt die Nähe auf 0,73 bis 0,78, kostet Erfahrene aber zwei Drittel ihrer Siege (dann stirbt er öfter am
	## Ansturm); deshalb aus
	"space": [0.0, 0.0],
	## Snackautomaten (und andere Kisten zum Zerschlagen) im Bild als Beute: Gewicht (SNACK_VALUE; 0: nur, was ohnehin im Weg
	## steht). Unsere Spieler zerschlagen mehr als das Modell 3 (Touch 1,6, Tastatur 2,6 je Minute, Modell 3 0,6 bis 1,3) und holen
	## sich so Pizza, Magnet und Not-Aus; mit 0,5 bis 1,2 waren es 2,9 bis 3,2 je Minute, zu viele
	"snacks": [0.2, 0.5],
	## Aufstieg: Wie sehr er Gegenstände nach dem Geschmack unserer Spieler wählt (PASSIVE_TASTE; 0: alle gleich, 1: wie sie)
	"insight": [0.4, 1.2],
}
## Geeichte Bewegung je Spielertyp (Fertigkeit → Stellschrauben), Autopilot v3: am 2026-10-19 mit einer CMA-ES
## (tools/videoanalyse/eichen.py --ziel eigen) an unseren eigenen Spielern aus der Rundenstatistik (eigene.py: Bots
## spielen ganze Runden, gemessen mit demselben BehaviorLog; die Videos liefern nur den Abstand der Typen
## zueinander). Abstand zu unseren Spielern auf 12 frischen Startwerten: Neuling 4,96 → 0,79, Gelegenheit
## 10,43 → 0,55, Erfahren 6,06 → 0,78, Profi 5,05 → 1,56 (hält Richtungen zu lange, kreist zu wenig).
## Bis dahin (v2) an 176 YouTube-Videos geeicht; unsere Tester stehen aber kaum und lenken viel öfter. Zwischen
## den Stützstellen linear; was hier fehlt, kommt aus RANGES.
## Eichung 26.10.2026 (docs/balancing.md): Wahrnehmung und Reaktion (reaction, scan, foresight, walls, composure) mit
## koennen.py an Überleben und Siegquote echter Runden ohne Upskilling (Typen um die echten Spieler verteilt), beim
## Neuling auch die Bewegung neu (eichen.py), beim Profi engage 14 und caution 0,55 statt 8,8 und 0,35 (lief sich tot).
const EICHUNG := {
	0.0: {"patience": 0.2621, "stand_safe": 0.3641, "gap_chance": 0.1698, "gap_time": 0.1146, "hesitate": 18.9242,
		"hesitate_time": 0.3815, "turn_limit": 156.112, "rate": 2.2052, "commit": 0.6341, "kite": 0.9551, "engage": 122.5043,
		"noise": 0.7555, "caution": 0.3474, "margin": 2.51,
		"reaction": 0.159, "scan": 115.04, "foresight": 0.6621, "walls": 0.3118, "composure": 0.7477},
	0.35: {"patience": 0.257, "stand_safe": 0.02, "gap_chance": 0.103, "gap_time": 0.337, "hesitate": 17.7,
		"hesitate_time": 0.334, "turn_limit": 97.0, "rate": 13.4, "commit": 0.282, "kite": 1.201, "engage": 70.5,
		"noise": 0.348, "caution": 0.929, "margin": 2.256,
		"reaction": 0.1618, "scan": 147.87, "foresight": 0.4898, "walls": 0.4553, "composure": 0.8026},
	0.65: {"patience": 0.986, "stand_safe": 0.042, "gap_chance": 0.066, "gap_time": 0.293, "hesitate": 13.4,
		"hesitate_time": 0.373, "turn_limit": 147.5, "rate": 14.1, "commit": 0.465, "kite": 1.958, "engage": 33.6,
		"noise": 0.166, "caution": 1.47, "margin": 2.665,
		"reaction": 0.1702, "scan": 198.49, "foresight": 0.6263, "walls": 0.8321, "composure": 0.8586},
	1.0: {"patience": 0.887, "stand_safe": 0.107, "gap_chance": 0.188, "gap_time": 0.178, "hesitate": 13.7,
		"hesitate_time": 0.231, "turn_limit": 151.5, "rate": 14.1, "commit": 0.176, "kite": 2.639,
		"noise": 0.058, "margin": 3.297,
		"reaction": 0.156, "scan": 179.0, "foresight": 1.22, "walls": 0.78, "composure": 1.63, "caution": 0.55, "engage": 14.0},
}
## Fassung 4 (seit 12.12.2026, Gedränge): Abweichungen von EICHUNG je Stützstelle; Fassung 3 rechnet ohne sie und ohne die
## Stellschrauben fürs Gedränge (CROWD_KEYS), also genau wie bis 0.43.1 (bitgleich, für die Grundmessung tools/basis.py und
## laufbahn.gd --alt).
const EICHUNG_4 := {
	1.0: {"foresight": 0.63, "caution": 1.47},
}
## Stellschrauben, die es erst ab Fassung 4 gibt; in Fassung 3 stehen sie auf 0 (wirkungslos)
const CROWD_KEYS := ["gaps", "alert", "respect", "snacks", "insight", "space"]
## Nahkampfwaffen: Kennung → [Konstante der Waffe für die Reichweite, Anteil davon]. Wer eine trägt, lässt
## die Horde so nahe heran (Menschen merken schnell, wie weit ihre Waffen reichen).
const CLOSE := {"firewall": ["RADIUS", 0.8], "disketten": ["RADIUS", 1.0], "aktenordner": ["RADIUS", 0.8],
	"lan_kabel": ["LENGTH", 0.6]}
## Risikomatrix (John): Menschen sehen die Farbe des Felds, auf das die Horde zuläuft. Ist es rot, lassen sie sie bis
## hinein (MATRIX_IN Feldbreiten von der Mitte); sonst halten sie sie am Rand des Rasters (MATRIX_OUT), bis eine neue
## Bewertung dort Rot hinlegt. Entwickelt (Heatmap) ist alles rot.
const MATRIX_IN := 1.0
const MATRIX_OUT := 1.7
## Tacker (Hendrik): Der Schaden fällt mit der Strecke, Menschen merken schnell, dass er aus der Nähe am meisten macht, und
## lassen die Horde bis auf diesen Anteil der Reichweite heran (dort trifft eine Klammer noch mit rund 70 %).
## Das Namensschild (Leonie) braucht keine Regel: Es fliegt weit hinaus und trifft auf dem Rückweg auch, was nahe ist.
const TACKER_CLOSE := 0.45
## Laserpointer (Jule): Der Strahl zeigt in Blickrichtung, also dorthin, wohin man läuft. Menschen merken das und laufen die
## Horde an, statt nur um sie herumzukreisen: weniger seitlich (LASER_ORBIT statt 1), mehr auf den Abstand, auf dem der
## Strahl sie erreicht (LASER_CLOSE seiner Länge). So pendeln sie hin und zurück; beim Hinweg zeigt der Strahl auf die
## Horde, bei der Kehrtwende zieht er (er dreht langsam mit) quer durch sie hindurch.
const LASER_ORBIT := 0.45
const LASER_CLOSE := 0.8
## Haftnotiz-Minen (Svenja): Die Horde löst die Zettel aus, wenn sie hinter einem herläuft. Menschen lassen sie dafür näher
## heran (bis auf MINES_CLOSE Knallradien), dann tritt sie auf die frisch geklebten, solange sie noch liegen.
const MINES_CLOSE := 1.6
## Phishing-Mail (Domir): Der Umschlag landet THROW vor ihm, in Richtung der Horde, und lockt die Nächsten an. Menschen lassen
## die Horde bis kurz hinter den Umschlag heran (PHISH_CLOSE Wurfweiten), damit sie darüber läuft, statt ihn aus der Ferne
## zu werfen. Mit Zero Day bleiben sie so nahe, dass die Horde im Ring steht (PHISH_ZONE seines Radius).
const PHISH_CLOSE := 1.3
const PHISH_ZONE := 0.7
## Aufstieg (insight): Zuschlag je Gegenstand nach dem Geschmack unserer Spieler (Rundenstatistik ab 0.17, mittel: Anteil an den
## Gegenstandsstufen echt gegen das Modell ohne diesen Zuschlag, als Temperatur · ln(echt / Modell), 07.12.2026; am 12.12. ein
## zweites Mal gegen Fassung 4 nachgerechnet, 1.239 echte gegen 3.172 Bot-Stufen, Mittel 0). Sie nehmen Schaden, Fläche und
## Geschosse lieber, Heilung, Rüstung und Glück seltener
const PASSIVE_TASTE := {"admin_rechte": 0.9, "ram": 0.75, "zweiter_monitor": 0.9, "tastatur": -0.05, "kaffeemaschine": -0.25,
	"ergo_stuhl": -0.3, "mate": -0.5, "prompt": -0.05, "wlan_repeater": 0.05, "uptime": -0.15, "kopfhoerer": -0.6,
	"quietscheente": -0.65}
## Wert eines Snackautomaten im Bild (snacks), wie Beute je Richtung (Koffer 7, Magnet ab 1,5)
const SNACK_VALUE := 2.5
## Daily Stand-up (Ilse): Der Kreis entsteht dort, wo die Horde dicht steht, und hält sie fest. Menschen lassen sie darum
## nicht ganz heran, sondern halten mindestens STANDUP_KEEP Kreisradien Abstand (so steht die Horde im Kreis und nicht
## auf ihnen); das ist eine Untergrenze, auch neben Nahkampfwaffen.
const STANDUP_KEEP := 1.0
## Deadline (Rosa): Die Welle trifft rundherum bis zu ihrer Reichweite, Menschen lassen die Horde dafür bis auf
## DEADLINE_CLOSE davon heran. Und sie merken, dass die Welle mit wenig Leben öfter und härter kommt: Solange noch mehr als
## DEADLINE_FLOOR Leben bleibt, spielen sie, als hätten sie mindestens DEADLINE_CALM (riskanter, sie fliehen nicht schon bei
## halbem Leben); darunter wieder vorsichtig wie alle (nicht sterben).
const DEADLINE_CLOSE := 0.8
const DEADLINE_FLOOR := 0.2
const DEADLINE_CALM := 0.75
## Saugroboter (Ben): Der Roboter fährt nur an der Leine (Saugroboter.LEASH um die Figur) und rammt, was er dort findet.
## Menschen merken, dass er nur in ihrer Nähe aufräumt, und lassen die Horde bis auf ROBOT_CLOSE der Leine heran (sonst
## kreist der Roboter leer um sie). Mit 0,6 kamen sie zu nah an die Horde (öfter im Gedränge erwischt), 0,9 greift nur bei
## denen, die sonst weiter weg blieben.
const ROBOT_CLOSE := 0.9
## Stechuhr (Yusuf): Der Kegel friert ein, was vorn nahe steht. Menschen lassen die Horde bis auf STECHUHR_CLOSE seiner
## Reichweite heran (wie beim Tacker: Was eingefroren ist, kommt nicht näher).
const STECHUHR_CLOSE := 0.8
## Abwerben (Jannik): Die Karten fliegen zu den Nächsten im Umkreis Abwerben.SEEK; Menschen lassen die Horde bis auf
## ABWERBEN_CLOSE davon heran, damit genug in Reichweite sind und die Abgeworbenen nahe bei ihnen kämpfen.
const ABWERBEN_CLOSE := 0.45
## Toner-Spur (Malte): Die Spur brennt, was der Figur nachläuft. Menschen lassen die Horde dicht hinter sich (TONER_CLOSE der
## Länge der Spur), dann tritt sie auf den frischen Toner, bevor er verblasst.
const TONER_CLOSE := 0.3
## Sprinkleranlage (Okan): Die Köpfe öffnen über Gruppen im Umkreis Sprinkleranlage.RANGE; Menschen lassen die Horde bis auf
## SPRINKLER_CLOSE davon heran, dann regnet es auf sie, bevor sie ankommt, und sie kommt gebremst.
const SPRINKLER_CLOSE := 0.5
## Zeitpunkte der Vorausschau (Anteil) und ihr Gewicht
const SAMPLES := [[0.35, 1.0], [0.7, 0.8], [1.0, 0.6]]
const DEVICES := ["tastatur", "gamepad", "touch"]
## Pflichttermin (ab Ebene 2): Zug zum Endboss je Richtung, fest (keine Stellschraube, die Eichung bleibt)
const DUTY_PULL := 1.2
## Cloud-Campus: Zug zum Vertriebler mit dem eigenen Abo je Richtung, wie DUTY_PULL fest
const SAAS_PULL := 1.2
## Praktikanten (seit 29.11.2026), alle fest wie DUTY_PULL: Zug zum Praktikanten draußen, wo Messreihen ihn suchen lassen
## (Game.interns_for_bots); im Kreis kostet eine Richtung, die in RING_LOOK_TIME Sekunden über die Kante und weiter hinaus
## führte, bis zu RING_WALL (voll, sobald der Weg 24 Pixel hinausreicht), und steht er draußen, zieht es ihn mit RING_PULL zur
## Mitte zurück (stärker als Beute, schwächer als die Gefahr, wenn die Horde richtig drückt: Dann verlässt er den Kreis
## kurz, wie ein Mensch auch)
const TREK_PULL := 3.0
const RING_WALL := 6.0
const RING_PULL := 3.0
const RING_LOOK_TIME := 0.6
## Gedränge (gaps): Eine Richtung ist frei, solange der Weg an keinem Gegner näher als GAPS_PAD Pixel (Körper zu Körper)
## vorbeiführt. Wie dicht ihn die Horde einschließt, ist der Anteil der Richtungen, die schon nach der Hälfte der Strecke
## zu sind; damit wächst der Zug zur Lücke von 1 auf 1 + GAPS_URGENT
const GAPS_PAD := 6.0
const GAPS_URGENT := 2.0
## Konzentration im Gedränge (alert): wirkt, sobald der nächste Gegner näher als ALERT_NEAR Pixel ist (Körper zu Körper), voll
## bei Berührung; bei voller Wirkung (alert 1, Berührung) Reaktionszeit mal ALERT_REACTION, Entscheidungen je Sekunde mal
## ALERT_RATE; näher als STEADY_GAP Pixel keine Pausen (zögern, beim Umlenken loslassen)
const ALERT_NEAR := 60.0
const ALERT_REACTION := 0.25
const ALERT_RATE := 2.5
const STEADY_GAP := 15.0

## Fertigkeit von 0 (Neuling) bis 1 (Profi)
var skill := 0.35
## Fassung des Modells (MODELS): 3 wie bis 0.43.1, 4 mit dem Gedränge
var model := MODEL
var persona := "gelegenheit"
## tastatur (acht Richtungen), gamepad oder touch (stufenlos)
var device := "tastatur"
## Bisher gespielte Runden: Mit der Zeit kennt er die Partner für Entwicklungen
var runs := 0
## Stellschrauben dieses Piloten (RANGES nach Fertigkeit, dazu Überschriebenes)
var traits := {}
## Vorlieben der Spieler für einzelne Waffen und Gegenstände (Kennung → Zuschlag), aus der Eichung
var appeal := {}
## Welche Partner für Entwicklungen er kennt (Waffe → bool)
var known := {}
## Entscheidungen, die erst nach der Reaktionszeit wirken: [ab wann, Richtung]
var pending: Array = []
var output := Vector2.ZERO
var heading := Vector2.RIGHT
var next_decision := 0.0
var interval := 0.2
var lapse_until := -1.0
## Steht er gerade freiwillig (patience)?
var standing := false
## Bis wann er beim Richtungswechsel kurz loslässt (oder zögert)
var gap_until := -1.0
## Wie sehr die Horde bei der letzten Entscheidung drückte (0 bis 1)
var _pressure := 0.0
## Kreist links (1) oder rechts (-1) herum
var orbit := 1.0
var aware := true
## Was er gerade sieht: Gegner, die in der Vorausschau herankommen können
var _tx := PackedFloat32Array()
var _ty := PackedFloat32Array()
var _tvx := PackedFloat32Array()
var _tvy := PackedFloat32Array()
var _ts := PackedFloat32Array()
var _tr := PackedFloat32Array()
var _tw := PackedFloat32Array()
var _chase := PackedByteArray()
## Beute je Richtung: vorn Tokens, dahinter (ab der Zahl der Richtungen) Koffer, Pizza, Magnet und Not-Aus
var _loot := PackedFloat32Array()
var _loot_total := 0.0
## Mitte der Horde, gewichtet nach Nähe und Schaden, fürs Kreisen
var _center := Vector2.ZERO
var _center_weight := 0.0
## Abstand zum nächsten Gegner im Blick (Körper zu Körper)
var _nearest_gap := INF
## Angekündigte Bahnen (Sprung, Ansturm, Ziellinien) und Meetings im Blick, aus Hazards
var _lanes: Array = []
var _zones: Array = []
## Gedränge (gaps): alle Gegner im Blick (Lage zur Figur, Radius) und je Richtung die freie Strecke (Anteil von scan)
var _gx := PackedFloat32Array()
var _gy := PackedFloat32Array()
var _gr := PackedFloat32Array()
var _free := PackedFloat32Array()
var _enclosed := 0.0


## persona_: Spielertyp aus PERSONAS oder eine Fertigkeit von 0 bis 1. overrides: Stellschrauben aus RANGES
## (Zahlen) und „appeal“ (Kennung → Zuschlag). model_: Fassung aus MODELS (Vorgabe die neueste).
func _init(game_: Game, index_: int = 0, persona_: Variant = "gelegenheit", device_: String = "tastatur",
		runs_: int = 0, overrides: Dictionary = {}, model_: int = MODEL) -> void:
	super(game_, index_, true)
	model = model_ if model_ in MODELS else MODEL
	if persona_ is String:
		persona = persona_
		skill = float(PERSONAS.get(persona_, 0.35))
	else:
		skill = clampf(float(persona_), 0.0, 1.0)
		persona = "fertigkeit %.2f" % skill
	device = device_ if device_ in DEVICES else "tastatur"
	runs = runs_
	for key in RANGES:
		traits[key] = lerpf(RANGES[key][0], RANGES[key][1], skill)
	_apply_calibration(calibration(model))
	if model < 4:
		for key in CROWD_KEYS:
			traits[key] = 0.0
	for key in overrides:
		# Fassung 3 kennt die Stellschrauben fürs Gedränge nicht, auch nicht über --werte (bleibt Runde für Runde gleich)
		if traits.has(key) and not (model < 4 and key in CROWD_KEYS):
			traits[key] = float(overrides[key])
	appeal = overrides.get("appeal", {})
	rng.seed = hash([game.seed_value, index, "mensch", skill, device])
	orbit = 1.0 if rng.randf() < 0.5 else -1.0
	var chance := maxf(float(traits["knowledge"]), 1.0 - exp(-float(runs) / 10.0))
	for id in Items.WEAPONS:
		# Geheime Waffen ohne Zufall (der Zufall des Piloten bleibt wie vorher); ihren Partner kennt er nicht. Später
		# dazugekommene (Items.LATE_WEAPONS) mit eigenem Zufall, damit der des Piloten für alle anderen gleich bleibt
		if id in Items.SECRET:
			known[id] = chance >= 0.999
		elif id in Items.LATE_WEAPONS:
			var own := RandomNumberGenerator.new()
			own.seed = hash([game.seed_value, index, "kennt", id, skill, device])
			known[id] = own.randf() < chance
		else:
			known[id] = rng.randf() < chance


## Stützstellen der Eichung in dieser Fassung: EICHUNG, ab Fassung 4 an den Stützstellen aus EICHUNG_4 mit deren Werten
## überschrieben (die übrigen Stützstellen bleiben, dazwischen linear wie immer).
static func calibration(version: int) -> Dictionary:
	if version < 4:
		return EICHUNG
	var table: Dictionary = EICHUNG.duplicate(true)
	for point in EICHUNG_4:
		var row: Dictionary = table.get(point, {}).duplicate()
		row.merge(EICHUNG_4[point], true)
		table[point] = row
	return table


## Geeichte Werte (table: Stützstellen wie EICHUNG) für diese Fertigkeit: zwischen den beiden nächsten Stützstellen linear,
## außerhalb die nächste. Fehlt ein Wert an einer der beiden, bleibt der bisherige.
func _apply_calibration(table: Dictionary) -> void:
	var points: Array = table.keys()
	points.sort()
	if points.is_empty():
		return
	var lo: float = points[0]
	var hi: float = points[0]
	for point in points:
		if point <= skill:
			lo = point
		if point >= skill:
			hi = point
			break
	if skill > points[points.size() - 1]:
		hi = points[points.size() - 1]
	var u := 0.0 if hi == lo else (skill - lo) / (hi - lo)
	for key in table[lo]:
		if table[hi].has(key):
			traits[key] = lerpf(table[lo][key], table[hi][key], u)


func steer() -> Vector2:
	var now := game.time
	if now >= next_decision:
		interval = rng.randf_range(0.7, 1.3) / float(traits["rate"])
		var tension := _alert()
		if tension > 0.0:
			interval /= 1.0 + (ALERT_RATE - 1.0) * tension
		next_decision = now + interval
		if now >= lapse_until:
			if rng.randf() < float(traits["lapses"]) * interval / 60.0:
				lapse_until = now + float(traits["lapse_time"]) * rng.randf_range(0.6, 1.4)
			else:
				aware = rng.randf() < float(traits["walls"])
				pending.append([now + _reaction(), _decide()])
				if float(traits["hesitate"]) > 0.0 and _pressure < 0.6 and not _steady() \
						and rng.randf() < float(traits["hesitate"]) * interval / 60.0:
					gap_until = maxf(gap_until, now + float(traits["hesitate_time"]) * rng.randf_range(0.5, 1.5))
	while not pending.is_empty() and float(pending[0][0]) <= now:
		var next: Vector2 = pending.pop_front()[1]
		if float(traits["gap_chance"]) > 0.0 and output != Vector2.ZERO and next != Vector2.ZERO \
				and absf(output.angle_to(next)) > deg_to_rad(60.0) and not _steady() \
				and rng.randf() < float(traits["gap_chance"]):
			gap_until = now + float(traits["gap_time"]) * rng.randf_range(0.5, 1.5)
		output = next
	if now < gap_until:
		return Vector2.ZERO
	return _around(output) if aware else output


## Konzentration im Gedränge (alert): 0 ohne, alert bei Berührung, höchstens 1 (über 1 schon weiter weg voll); hängt am nächsten
## Gegner der letzten Entscheidung.
func _alert() -> float:
	if float(traits["alert"]) <= 0.0 or _nearest_gap >= ALERT_NEAR:
		return 0.0
	return clampf(float(traits["alert"]) * (1.0 - _nearest_gap / ALERT_NEAR), 0.0, 1.0)


## Gedränge: So konzentriert, dass er weder zögert noch beim Umlenken loslässt?
func _steady() -> bool:
	return float(traits["alert"]) > 0.0 and _nearest_gap < STEADY_GAP


## Reaktionszeit dieser Entscheidung: rechtsschief gestreut wie bei Menschen, am Handy etwas länger.
func _reaction() -> float:
	var spread := clampf(exp(rng.randfn(0.0, 0.25)), 0.7, 1.6)
	return (float(traits["reaction"]) * spread + (0.05 if device == "touch" else 0.0)) * _quick()


## Konzentration im Gedränge: Faktor auf die Reaktionszeit (1 ohne).
func _quick() -> float:
	var tension := _alert()
	return 1.0 - (1.0 - ALERT_REACTION) * tension if tension > 0.0 else 1.0


## Eine Entscheidung: Für jede Richtung, die er laufen kann, Gefahr auf dem Weg gegen Beute, Kreisen um die
## Horde und die bisherige Richtung abwägen.
func _decide() -> Vector2:
	var me := _me()
	for other in game.players:
		if other != me and other.downed:
			var off := other.position - me.position
			if off.length() > Game.RESCUE_RADIUS * 0.6:
				return _human(off.normalized(), float(traits["noise"]))
			return Vector2.ZERO
	var health := clampf(me.hp / maxf(1.0, me.max_hp), 0.0, 1.0)
	# Deadline: mit wenig Leben (aber nicht zu wenig) riskanter, als hätte er mehr (Regel DEADLINE_CALM)
	if health > DEADLINE_FLOOR and _deadline():
		health = maxf(health, DEADLINE_CALM)
	var speed := Player.BASE_SPEED * me.speed_mult()
	var horizon: float = traits["foresight"]
	# Geplant wird für den Moment, in dem die Eingabe wirkt: Bis dahin läuft er in die bisherige Richtung
	# weiter, und die Gegner kommen näher
	var lead: float = float(traits["reaction"]) * _quick()
	var p := me.position + output * speed * lead
	var count := 8 if device == "tastatur" else 16
	var pressure := _look(p, speed, horizon + lead, health, count)
	_pressure = pressure
	# Bei vollem Leben mutig (eine Berührung kostet wenig), je knapper, desto vorsichtiger
	var caution: float = float(traits["caution"]) * (0.35 + 0.65 * (1.0 - health))
	var noise: float = traits["noise"]
	if health < 0.4:
		var low := 1.0 - health / 0.4
		caution *= 1.0 + (float(traits["composure"]) - 1.0) * low
		noise *= 1.0 + maxf(0.0, 1.0 - float(traits["composure"])) * low
	# Gerade getroffen: erst einmal weg
	if me.hurt_time > -0.5:
		caution *= 1.5
	var kite := Vector2.ZERO
	if _center_weight > 0.0:
		var out := p - _center
		if out.length() > 0.5:
			# Seitlich um die Horde, dabei auf den Abstand zu, auf dem die Waffen treffen
			# Im Bogen um die Horde: schräg heran, bis die Waffen treffen, schräg weg, wenn sie zu nahe kommt
			out = out.normalized()
			var engage := _engage_gap()
			var radial := clampf((engage - _nearest_gap) / engage, -1.0, 1.0)
			# Mit dem Laserpointer weniger seitlich: auf die Horde zu und wieder weg (Blickrichtung, LASER_ORBIT)
			var side := LASER_ORBIT if _laser() else 1.0
			kite = (out.orthogonal() * orbit * side + out * radial).normalized()
	# Pflichttermin (ab Ebene 2): Ist der Endboss weiter weg, als die Waffen treffen, zieht es ihn hin
	var duty := game.bosses.duty_target(p, _engage_gap() + 60.0) if game.bosses.duty_began() else Vector2.ZERO
	# Cloud-Campus: Hat ihm ein Vertriebler ein Abo verkauft und ist er weiter weg, als die Waffen treffen, hinterher
	var hunt := game.bosses.subs.hunt(index, p, _engage_gap() + 40.0)
	# Mining-Halle: Baut im Bild ein Miner ein Rig und ist er weiter weg, als die Waffen treffen, hin, bevor es steht
	if hunt == Vector2.ZERO:
		hunt = game.bosses.mine.hunt(p, _engage_gap() + 20.0)
	# Steueroase: Hält ein Steuerberater im Bild Schilde, erst ihn
	if hunt == Vector2.ZERO:
		hunt = game.bosses.oase.hunt(p, _engage_gap() + 20.0)
	# Singularität, Überstunden: Der Hausmeister muss fallen, bevor er einsteckt (bis an den Rand seines Sogs)
	if hunt == Vector2.ZERO:
		hunt = game.bosses.janitor.hunt(p, _engage_gap() + 20.0)
	# Praktikanten: zu ihm hin (Messreihen) und im Kreis bleiben (_ring_score)
	var trek := _trek(p)
	var ring := _ring()
	var ring_outside := ring != null and (game.intern_spot - p).length() > InternRing.RADIUS - RING_MARGIN
	var idle := _tx.is_empty() and _loot_total <= 0.0 and duty == Vector2.ZERO and hunt == Vector2.ZERO \
		and trek == Vector2.ZERO and not ring_outside
	var wander := heading.rotated(orbit * 0.9 * interval)
	# Gedränge: Zug zur Lücke, je dichter die Horde ihn einschließt, desto stärker
	var gaps := float(traits["gaps"]) * (1.0 + GAPS_URGENT * _enclosed) if float(traits["gaps"]) > 0.0 else 0.0
	var best := heading
	var best_score := -INF
	var kept := posmod(roundi(heading.angle() / TAU * count), count)
	var kept_score := -INF
	var kept_danger := 0.0
	# Lenkgrenze in Richtungsschritten; auf dem bisherigen Weg droht ein Zusammenstoß: alles frei
	var limit := int(floor(float(traits["turn_limit"]) / (360.0 / count) + 0.001))
	if limit < count / 2:
		kept_danger = _danger(Vector2.from_angle(TAU * kept / count), p, speed, horizon, lead)
		if kept_danger > 3.0:
			limit = count / 2
	for k in count:
		var steps := absi(k - kept)
		if mini(steps, count - steps) > limit:
			continue
		var dir := Vector2.from_angle(TAU * k / count)
		# Tokens mit Sättigung (viele auf einem Haufen überstimmen nicht alles andere), Koffer und Co. voll
		var score := float(traits["greed"]) * (3.0 * (1.0 - exp(-_loot[k] / 3.0)) + _loot[count + k]) - caution * _danger(dir, p, speed, horizon, lead)
		score += float(traits["kite"]) * maxf(0.0, dir.dot(kite)) + 0.35 * dir.dot(heading)
		if idle:
			score += 0.5 * dir.dot(wander)
		if duty != Vector2.ZERO:
			score += DUTY_PULL * maxf(0.0, dir.dot(duty))
		if hunt != Vector2.ZERO:
			score += SAAS_PULL * maxf(0.0, dir.dot(hunt))
		if trek != Vector2.ZERO:
			score += TREK_PULL * maxf(0.0, dir.dot(trek))
		if ring != null:
			score += _ring_score(dir, p, speed)
		# Nur Unterschiede zählen: Eine ganz freie Richtung kostet nichts, eine zugestellte bis zu gaps (sonst bekäme jedes
		# Laufen einen Zuschlag gegenüber dem Stehen)
		if gaps > 0.0:
			score -= gaps * (1.0 - _free[k])
		if k == kept:
			kept_score = score
		if score > best_score:
			best_score = score
			best = dir
	# Bei der bisherigen Richtung bleiben, solange keine andere klar besser ist (ohne Druck lenkt er leichter um)
	var commit := float(traits["commit"]) * minf(1.0, 0.25 + 2.0 * pressure)
	var chosen_score := best_score
	if best_score < kept_score + commit:
		best = Vector2.from_angle(TAU * kept / count)
		chosen_score = kept_score
	# Stehen bleiben als eigene Wahl: keine Beute und kein Kreisen, aber wer geduldig ist, wartet, bis etwas
	# kommt; umgeschaltet wird wie bei den Richtungen nur, wenn das andere klar besser ist. Auf den Pflichttermin wartet
	# niemand, zu ihm geht er hin (ab Ebene 2)
	if duty != Vector2.ZERO or hunt != Vector2.ZERO or trek != Vector2.ZERO or ring_outside:
		standing = false
	elif float(traits["patience"]) > 0.0:
		if _contact_time(p) < float(traits["stand_safe"]):
			standing = false
			heading = best
			return _human(best, noise)
		var stand_score := float(traits["patience"]) - caution * _danger(Vector2.ZERO, p, speed, horizon, lead)
		if standing and chosen_score < stand_score + commit:
			return Vector2.ZERO
		standing = not standing and stand_score > chosen_score + commit
		if standing:
			return Vector2.ZERO
	# Wer gegen die Wand kreist, dreht um; sonst ab und zu von selbst
	if (kite != Vector2.ZERO and best.dot(kite) < -0.3) or rng.randf() < interval / 25.0:
		orbit = -orbit
	heading = best
	return _human(best, noise)


## Praktikanten-Kreis: Wertung einer Richtung (siehe RING_WALL, RING_PULL). Was in der Vorausschau über die Kante und weiter
## hinaus führte, als er jetzt schon ist, kostet bis zu RING_WALL; steht er draußen, zählt, wie viel näher an der Mitte er so
## käme (RING_PULL, wenn er geradewegs hineinläuft, mit Minus bei der Gegenrichtung).
func _ring_score(dir: Vector2, p: Vector2, speed: float) -> float:
	var center := game.intern_spot
	var edge := InternRing.RADIUS - RING_MARGIN
	var now := (p - center).length()
	var step := speed * RING_LOOK_TIME
	var ahead := (p + dir * step - center).length()
	var score := -RING_WALL * clampf((ahead - maxf(edge, now)) / 24.0, 0.0, 1.0)
	if now > edge:
		score += RING_PULL * clampf((now - ahead) / maxf(step, 1.0), -1.0, 1.0)
	return score


## Wann der erste Gegner (oder Wurf) im Blick die Figur erreicht, wenn sie stehen bleibt (Sekunden; jagende
## laufen direkt auf sie zu, andere nur mit dem Anteil ihrer Bewegung, der auf sie zeigt). Steht sie in einer
## angekündigten Bahn, zählt, wann die losgeht.
func _contact_time(p: Vector2) -> float:
	var first := INF
	for j in _tx.size():
		var off := p - Vector2(_tx[j], _ty[j])
		var d := off.length()
		var gap := d - _tr[j] - Player.RADIUS
		if gap <= 0.0:
			return 0.0
		var closing := _ts[j] if _chase[j] == 1 else maxf(0.0, Vector2(_tvx[j], _tvy[j]).dot(off / maxf(d, 0.001)))
		if closing > 1.0:
			first = minf(first, gap / closing)
	for lane in _lanes:
		if int(lane[9]) != Hazards.AIM and Hazards.in_lane(lane, p.x, p.y, Player.RADIUS):
			first = minf(first, maxf(0.0, float(lane[7]) - float(lane[6])))
	return first


## Abstand (Körper zu Körper), auf den er die Horde heranlässt: höchstens engage, mit Nahkampfwaffen so nahe,
## dass sie treffen.
func _engage_gap() -> float:
	var gap: float = traits["engage"]
	var keep := 0.0
	for weapon in _me().inventory.weapons:
		if CLOSE.has(weapon.id):
			var spec: Array = CLOSE[weapon.id]
			var reach := float(weapon.get_script().get_script_constant_map().get(spec[0], 0.0)) * weapon.area() * float(spec[1])
			gap = minf(gap, maxf(4.0, reach - Player.RADIUS - 7.0))
		elif weapon is Risikomatrix:
			gap = minf(gap, _matrix_gap(weapon as Risikomatrix))
		elif weapon is Tacker:
			gap = minf(gap, maxf(4.0, (weapon as Tacker).reach() * TACKER_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Laserpointer:
			gap = minf(gap, maxf(4.0, (weapon as Laserpointer).length() * LASER_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Haftnotizen:
			gap = minf(gap, maxf(4.0, (weapon as Haftnotizen).blast() * MINES_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Phishing:
			var mail := weapon as Phishing
			var reach := mail.zone() * PHISH_ZONE if mail.evolved else Phishing.THROW * PHISH_CLOSE
			gap = minf(gap, maxf(4.0, reach - Player.RADIUS - 7.0))
		elif weapon is Standup:
			keep = maxf(keep, (weapon as Standup).radius() * STANDUP_KEEP - Player.RADIUS - 7.0)
		elif weapon is Deadline:
			gap = minf(gap, maxf(4.0, (weapon as Deadline).radius() * DEADLINE_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Saugroboter:
			gap = minf(gap, maxf(4.0, Saugroboter.LEASH * ROBOT_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Stechuhr:
			gap = minf(gap, maxf(4.0, (weapon as Stechuhr).reach() * STECHUHR_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Abwerben:
			gap = minf(gap, maxf(4.0, Abwerben.SEEK * ABWERBEN_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Tonerspur:
			gap = minf(gap, maxf(4.0, (weapon as Tonerspur).reach() * TONER_CLOSE - Player.RADIUS - 7.0))
		elif weapon is Sprinkleranlage:
			gap = minf(gap, maxf(4.0, Sprinkleranlage.RANGE * SPRINKLER_CLOSE - Player.RADIUS - 7.0))
	return maxf(gap, keep)


## Trägt die Figur die Deadline (Regel DEADLINE_CALM)?
func _deadline() -> bool:
	for weapon in _me().inventory.weapons:
		if weapon is Deadline:
			return true
	return false


## Trägt die Figur den Laserpointer (Regel LASER_ORBIT)?
func _laser() -> bool:
	for weapon in _me().inventory.weapons:
		if weapon is Laserpointer:
			return true
	return false


## Risikomatrix: so nahe, dass die Horde im Feld steht, das zu ihr zeigt, wenn es rot ist, sonst bis an den Rand.
func _matrix_gap(matrix: Risikomatrix) -> float:
	var toward := _center - _me().position if _center_weight > 0.0 else Vector2.ZERO
	var share := MATRIX_IN if matrix.color_toward(toward) == Risikomatrix.RED else MATRIX_OUT
	return maxf(4.0, matrix.cell_size() * share - Player.RADIUS - 7.0)


## Was er sieht: Gegner im Umkreis und im Bild (für den Weg nur die, die in der Vorausschau herankommen
## können; wer springt, stürmt, zickzackt, Abstand hält oder flankiert, läuft so weiter, wie er gerade läuft),
## Folien und Kurszettel im Flug (wie Gegner, die geradeaus fliegen), angekündigte Bahnen und Meetings, die
## Mitte der Horde fürs Kreisen und die Beute je Richtung. Liefert, wie sehr die Horde drückt (0 bis 1).
func _look(p: Vector2, speed: float, horizon: float, health: float, count: int) -> float:
	var view := game.view_rect()
	var scan: float = traits["scan"]
	var e := game.enemies
	_tx.clear()
	_ty.clear()
	_tvx.clear()
	_tvy.clear()
	_ts.clear()
	_tr.clear()
	_tw.clear()
	_chase.clear()
	var cx := 0.0
	var cy := 0.0
	var cw := 0.0
	_nearest_gap = INF
	_gx.clear()
	_gy.clear()
	_gr.clear()
	var gaps := float(traits["gaps"]) > 0.0
	# Polster (space) für die Gefahr; mit Nahkampfwaffen nur anteilig, damit sie noch treffen
	var pad := float(traits["space"])
	if pad > 0.0:
		pad *= clampf(_engage_gap() / maxf(1.0, float(traits["engage"])), 0.0, 1.0)
	# Metaverse, Reality Shift: Gegner der anderen Ebene sind harmlos (Enemies.phased)
	var layer := game.bosses.shift_layer()
	for i in e.query_circle(p.x, p.y, scan, false):
		# In der Luft trifft keiner; der Anker des Vendor Lock-in berührt nicht
		# Geräte (Anker) und Strohmänner (Steueroase: platzen nur) berühren nicht
		if e.lift[i] > 8.0 or e.flags[i] & (EnemyTypes.F_GADGET | EnemyTypes.F_HOLLOW) or (layer >= 0 and e.phased(i, layer)):
			continue
		# Singularität: Halluzinierte (gehen durch die Figur hindurch) erkennt er nach seiner Fertigkeit (sees_through)
		if e.flags[i] & EnemyTypes.F_DREAM and sees_through(e.serial[i] * 31 + i):
			continue
		var x := e.px[i]
		var y := e.py[i]
		if not view.has_point(Vector2(x, y)):
			continue
		var ox := x - p.x
		var oy := y - p.y
		var d := sqrt(ox * ox + oy * oy)
		# Bosse und Minibosse sieht er um respect größer (Abstand beim Kreisen und Vorausdenken)
		var body := e.radius[i] + (float(traits["respect"]) if e.flags[i] & (EnemyTypes.F_ELITE | EnemyTypes.F_BOSS) else 0.0)
		_nearest_gap = minf(_nearest_gap, d - body - Player.RADIUS)
		if gaps:
			_gx.append(ox)
			_gy.append(oy)
			_gr.append(e.radius[i] + Player.RADIUS + GAPS_PAD)
		var w := maxf(0.5, e.power[i] / 10.0)
		var near := w / maxf(d, 12.0)
		cx += x * near
		cy += y * near
		cw += near
		var f := e.flags[i]
		var vx := 0.0
		var vy := 0.0
		var chase := 0
		var pace := e.speed[i]
		if f & EnemyTypes.F_SWARM:
			vx = e.dx[i] * e.speed[i]
			vy = e.dy[i] * e.speed[i]
		elif f & EnemyTypes.F_STEERED:
			vx = e.steer_x[i]
			vy = e.steer_y[i]
		elif e.chases(i):
			chase = 1
		else:
			vx = e.mx[i]
			vy = e.my[i]
			pace = maxf(pace, sqrt(vx * vx + vy * vy))
		if d - body - pad - Player.RADIUS > (pace + speed) * horizon + 16.0:
			continue
		_tx.append(x)
		_ty.append(y)
		_tvx.append(vx)
		_tvy.append(vy)
		_ts.append(e.speed[i])
		_tr.append(body + pad)
		_tw.append(w)
		_chase.append(chase)
	_center_weight = cw
	_center = Vector2(cx / cw, cy / cw) if cw > 0.0 else p
	# Würfe der Finance Bros fliegen geradeaus; Bahnen und Meetings zählen in _danger
	var hz := game.hazards
	for k in hz.shot_high:
		if hz.shot_alive[k] == 0:
			continue
		var sx := hz.shot_x[k]
		var sy := hz.shot_y[k]
		if (sx - p.x) * (sx - p.x) + (sy - p.y) * (sy - p.y) > scan * scan or not view.has_point(Vector2(sx, sy)):
			continue
		_tx.append(sx)
		_ty.append(sy)
		_tvx.append(hz.shot_vx[k])
		_tvy.append(hz.shot_vy[k])
		_ts.append(Vector2(hz.shot_vx[k], hz.shot_vy[k]).length())
		_tr.append(Hazards.SHOT_RADIUS)
		_tw.append(maxf(0.5, hz.shot_power[k] / 10.0))
		_chase.append(0)
	_lanes.clear()
	for lane in hz.lanes:
		var start := Vector2(lane[0], lane[1])
		if view.has_point(start) and start.distance_to(p) < scan + float(lane[4]):
			_lanes.append(lane)
	_zones.clear()
	for zone in hz.zones:
		var middle := Vector2(zone[0], zone[1])
		if view.has_point(middle) and middle.distance_to(p) < scan + float(zone[2]):
			_zones.append(zone)
	var pressure := clampf(cw * 4.0, 0.0, 1.0)
	_loot_total = _gather_loot(p, view, scan, health, pressure, count)
	if float(traits["gaps"]) > 0.0:
		_openings(p, scan, count)
	return pressure


## Gedränge (gaps): je Richtung, wie weit der Weg frei ist (Anteil von scan), bis er an einem Gegner im Blick näher als
## GAPS_PAD vorbeiführte oder, wenn er darauf achtet, an eine Wand oder ein Hindernis stößt; dazu, wie
## dicht ihn die Horde schon einschließt (_enclosed: Anteil der Richtungen, die nach der Hälfte zu sind).
func _openings(p: Vector2, reach: float, count: int) -> void:
	_free.resize(count)
	_enclosed = 0.0
	if _gx.is_empty():
		_free.fill(1.0)
		return
	var closed := 0
	var walls := aware and game.walls.active()
	var obstacles := aware and game.obstacles.active()
	for k in count:
		var dir := Vector2.from_angle(TAU * k / count)
		var free := reach
		for j in _gx.size():
			var along := _gx[j] * dir.x + _gy[j] * dir.y
			var rr := _gr[j]
			if along <= -rr:
				continue
			var cross := _gx[j] * dir.y - _gy[j] * dir.x
			if absf(cross) >= rr:
				continue
			var half := sqrt(rr * rr - cross * cross)
			# ganz hinter ihm (auch der hintere Schnittpunkt liegt gegen die Richtung): versperrt nichts
			if along + half <= 0.0:
				continue
			free = minf(free, maxf(0.0, along - half))
			if free <= 0.0:
				break
		if (walls or obstacles) and free > 0.0:
			for part: float in [0.33, 0.66, 1.0]:
				var q := p + dir * free * part
				if (walls and not game.walls.clear(p, q, Walls.WALK)) or (obstacles and game.obstacles.blocked(q.x, q.y, Player.RADIUS + 1.0)):
					free *= part - 0.33
					break
		_free[k] = free / reach
		if _free[k] < 0.5:
			closed += 1
	_enclosed = float(closed) / count



## Beute je Richtung: Wert durch Entfernung, auf die Nachbarrichtungen verteilt; Tokens mit Sättigung,
## alles andere ohne. Was schon zur Figur fliegt oder ohnehin gleich angezogen wird, zählt nicht.
func _gather_loot(p: Vector2, view: Rect2, scan: float, health: float, pressure: float, count: int) -> float:
	var pk := game.pickups
	_loot.resize(2 * count)
	_loot.fill(0.0)
	var total := 0.0
	var pull := _me().magnet * 0.8
	# Im Kreis um den Praktikanten zählt nur, was darin liegt
	var ring := _ring()
	for i in pk.high:
		if pk.alive[i] == 0 or pk.pulled[i] == 1:
			continue
		if ring != null and not ring.inside(Vector2(pk.px[i], pk.py[i]), RING_MARGIN):
			continue
		var ox := pk.px[i] - p.x
		var oy := pk.py[i] - p.y
		var d2 := ox * ox + oy * oy
		var kind := int(pk.kind[i])
		# Zitternde NFTs (Rug Pull, Mining-Halle) lässt er liegen: Sie platzen gleich
		if kind == Pickups.RUG:
			continue
		# Singularität: Halluzinierte Tokens hält er nach seiner Fertigkeit für echt oder nicht (sees_through); für echt
		# gehalten, zählen sie wie ein Token
		if kind == Pickups.FAKE:
			if sees_through(i * 131 + 7):
				continue
			kind = Pickups.TOKEN
		# Tokens nur im Umkreis, auf den er achtet; Koffer, Pizza und Co. fallen überall im Bild auf, Koffer
		# außerhalb zeigt ein Pfeil am Bildrand an (ChestPointer)
		var shown := view.has_point(Vector2(pk.px[i], pk.py[i])) or (Pickups.holds_chest(kind) and d2 < ChestPointer.REACH * ChestPointer.REACH)
		if (kind == Pickups.TOKEN and d2 > scan * scan) or d2 < pull * pull or not shown:
			continue
		var value := 2.0
		if kind == Pickups.TOKEN:
			value = 0.6 + 0.4 * log(1.0 + pk.value[i])
		elif kind == Pickups.PIZZA:
			value = 0.3 + 7.0 * pow(1.0 - health, 1.5)
		elif kind == Pickups.MAGNET:
			value = 1.5 + minf(4.0, pk.token_count / 40.0)
		elif kind == Pickups.NOTAUS:
			value = 1.0 + 5.0 * pressure
		elif Pickups.holds_chest(kind):
			value = 7.0
		elif kind == Pickups.NFT:
			value = 0.6 + 0.4 * log(1.0 + pk.value[i]) + 0.3
		var w := value / (1.0 + sqrt(d2) / 60.0)
		var b := posmod(roundi(atan2(oy, ox) / TAU * count), count)
		var base := 0 if kind == Pickups.TOKEN else count
		_loot[base + b] += w
		_loot[base + (b + 1) % count] += w * 0.5
		_loot[base + (b + count - 1) % count] += w * 0.5
		_loot[base + (b + 2) % count] += w * 0.1
		_loot[base + (b + count - 2) % count] += w * 0.1
		total += w
	# Snackautomaten im Bild: hin, damit die Waffen sie zerschlagen (Pizza, Magnet, Not-Aus); nicht unterwegs zum Praktikanten
	# oder Merge-Request (Messreihen), da geht es geradewegs hin
	if float(traits["snacks"]) > 0.0 and _trek(p) == Vector2.ZERO:
		var e := game.enemies
		var middle := view.get_center()
		for i in e.query_circle(middle.x, middle.y, view.size.length() * 0.5, true):
			if not (e.flags[i] & EnemyTypes.F_PROP):
				continue
			var spot := Vector2(e.px[i], e.py[i])
			if not view.has_point(spot) or (ring != null and not ring.inside(spot, RING_MARGIN)):
				continue
			var off := spot - p
			var w := float(traits["snacks"]) * SNACK_VALUE / (1.0 + off.length() / 60.0)
			var b := posmod(roundi(off.angle() / TAU * count), count)
			_loot[count + b] += w
			_loot[count + (b + 1) % count] += w * 0.5
			_loot[count + (b + count - 1) % count] += w * 0.5
			total += w
	# Cloud-Campus: Subagents mit Ergebnis oder Getragenem sind Beute, wenn er sie sieht; Mining-Halle: goldene Kisten
	for entry in game.bosses.loot_points():
		var spot: Vector2 = entry[0]
		if not view.has_point(spot) or (ring != null and not ring.inside(spot, RING_MARGIN)):
			continue
		var off := spot - p
		var w := float(entry[1]) / (1.0 + off.length() / 60.0)
		var b := posmod(roundi(off.angle() / TAU * count), count)
		_loot[count + b] += w
		_loot[count + (b + 1) % count] += w * 0.5
		_loot[count + (b + count - 1) % count] += w * 0.5
		total += w
	return total


## Gefahr auf dem Weg in diese Richtung: wie nahe die Gegner und Würfe ihm in der Vorausschau kommen (wer jagt,
## läuft auf die neue Stelle zu; bis die Eingabe wirkt, sind alle schon lead Sekunden weiter), dazu
## Landeplätze, angekündigte Bahnen (solange sie losgehen oder laufen; auf Ziellinien, wenn der Wurf dort
## vorbeikommt), Meetings und, wenn er darauf achtet, Hindernisse.
func _danger(dir: Vector2, p: Vector2, speed: float, horizon: float, lead: float) -> float:
	var total := 0.0
	var count := _tx.size()
	var reach := Player.RADIUS
	var margin: float = traits["margin"]
	# Kartenregeln (ab Ebene 2) und Cloud-Campus einmal nachsehen, nicht je Vorausschau und Richtung
	var ruled := game.rules_live()
	var campus := game.bosses.has_campus()
	for sample in SAMPLES:
		var t: float = horizon * float(sample[0])
		var weight: float = sample[1]
		var qx := p.x + dir.x * speed * t
		var qy := p.y + dir.y * speed * t
		for j in count:
			var ex := _tx[j]
			var ey := _ty[j]
			if _chase[j] == 1:
				var ox := qx - ex
				var oy := qy - ey
				var d := sqrt(ox * ox + oy * oy)
				if d > 0.001:
					var step := minf(_ts[j] * (t + lead), d) / d
					ex += ox * step
					ey += oy * step
			else:
				ex += _tvx[j] * (t + lead)
				ey += _tvy[j] * (t + lead)
			var gx := qx - ex
			var gy := qy - ey
			var gap := sqrt(gx * gx + gy * gy) - _tr[j] - reach
			total += _tw[j] * weight * (6.0 if gap <= 0.0 else exp(-gap / margin))
		for mark in game.bosses.marks:
			var danger := Bosses.mark_reach(int(mark[3]))
			if danger > 0.0 and Vector2(qx - mark[0], qy - mark[1]).length() < danger + 8.0:
				total += Bosses.mark_threat(int(mark[3])) * weight
		var at := t + lead
		# Stromlose Bereiche des Outsourcers: dort feuern die Waffen langsamer und Tokens kommen nicht. Brennende Flächen
		# der Bosse mit Phasen: kurz vor dem Ende der Vorwarnung, bis sie erlöschen
		for zone in game.bosses.zones:
			var area := int(zone[6])
			if area == Bosses.ZONE_POWER and at > float(zone[4]) - float(zone[3]) - 0.3 \
					and Vector2(qx - zone[0], qy - zone[1]).length() < float(zone[2]) + reach:
				total += 5.0 * weight
			elif area == Bosses.ZONE_FIELD and at > float(zone[4]) - float(zone[3]) - 0.3 \
					and at < float(zone[4]) + float(zone[5]) - float(zone[3]) \
					and Vector2(qx - zone[0], qy - zone[1]).length() < float(zone[2]) + reach:
				total += 8.0 * weight
		# Kartenregeln (ab Ebene 2)
		if ruled:
			total += game.map_danger(Vector2(qx, qy), at) * weight
		if campus:
			total += game.bosses.campus_danger(Vector2(qx, qy), at) * weight
		for lane in _lanes:
			var opens := float(lane[7]) - float(lane[6])
			if not Hazards.in_lane(lane, qx, qy, reach + 2.0):
				continue
			match int(lane[9]):
				Hazards.CHARGE:
					if at > opens - 0.15 and at < opens + float(lane[8]):
						total += 30.0 * weight
				Hazards.LUNGE:
					if at > opens - 0.15 and at < opens + float(lane[8]):
						total += 12.0 * weight
				_:
					# Ziellinie: Der Wurf kommt hier vorbei, wenn er so weit geflogen ist
					var along := (qx - float(lane[0])) * float(lane[2]) + (qy - float(lane[1])) * float(lane[3])
					if absf(at - opens - along / Tactics.SLIDE_SPEED) < 0.3:
						total += 8.0 * weight
		for zone in _zones:
			var age := float(zone[3])
			if at > float(zone[4]) - age - 0.3 and at < float(zone[4]) + float(zone[5]) - age \
					and Vector2(qx - zone[0], qy - zone[1]).length() < float(zone[2]) + reach:
				total += 6.0 * weight
		if aware and float(sample[0]) < 0.8 and game.obstacles.active() and game.obstacles.blocked(qx, qy, reach + 1.0):
			total += 25.0 * weight
	return total


## Richtung, wie ein Mensch sie eingibt: gestreut, mit Tastatur auf acht Richtungen, am Handy nicht immer
## ganz am Rand des Daumensticks.
func _human(dir: Vector2, noise: float) -> Vector2:
	if dir == Vector2.ZERO:
		return dir
	if device == "tastatur":
		return Vector2.from_angle(snappedf(dir.angle() + rng.randfn(0.0, noise * 0.5), PI / 4.0))
	var out := Vector2.from_angle(dir.angle() + rng.randfn(0.0, noise))
	return out * rng.randf_range(0.8, 1.0) if device == "touch" else out


## Aufstieg: jede Möglichkeit nach seinen Vorlieben bewerten und mit etwas Zufall wählen (je erfahrener,
## desto weniger Zufall).
func _choose(options: Array[Dictionary]) -> int:
	if options.is_empty():
		return 0
	var scores := PackedFloat32Array()
	var top := -INF
	for option in options:
		var score := _appeal(option)
		scores.append(score)
		top = maxf(top, score)
	var temper := maxf(0.05, float(traits["temper"]))
	var total := 0.0
	for k in scores.size():
		scores[k] = exp((scores[k] - top) / temper)
		total += scores[k]
	var roll := rng.randf() * total
	for k in scores.size():
		roll -= scores[k]
		if roll <= 0.0:
			return k
	return scores.size() - 1


## Singularität: Erkennt er diese Halluzination (Gegner oder Token, key je Platz)? Profis fast immer, Neulinge selten; fest
## je Platz und Figur, damit er nicht bei jedem Bild anders entscheidet.
func sees_through(key: int) -> bool:
	var roll := float(hash([key, index, game.seed_value]) & 1023) / 1023.0
	return roll < 0.15 + 0.8 * skill


## Neu würfeln, wenn nichts davon passt (Neulinge kennen den Knopf kaum).
func wants_reroll(options: Array[Dictionary]) -> bool:
	if skill < 0.3 or options.all(func(option: Dictionary) -> bool: return option["type"] == "extra"):
		return false
	var best := -INF
	for option in options:
		best = maxf(best, _appeal(option))
	return best < 2.0


## Wie sehr ihn eine Möglichkeit reizt: eigene Waffen ausbauen (je planvoller, desto mehr), neue Waffen
## (Neulinge nehmen gern alles Neue), Gegenstände (viel mehr, wenn er weiß, dass sie eine eigene Waffe
## entwickeln), Pizza bei wenig Leben.
func _appeal(option: Dictionary) -> float:
	var me := _me()
	var id: String = option["id"]
	var focus: float = traits["focus"]
	match option["type"]:
		"weapon":
			if int(option["level"]) > 1:
				return 2.0 + 1.5 * focus + (0.5 if id == str(me.hero.get("weapon", "")) else 0.0)
			var crowded := 0.9 * focus if me.inventory.weapons.size() >= 3 else 0.0
			return 2.6 - 1.2 * focus - crowded + float(appeal.get(id, 0.0))
		"passive":
			var score := 1.3 + (0.3 if int(option["level"]) > 1 else 0.0)
			for weapon in me.inventory.weapons:
				var info: Dictionary = Items.WEAPONS.get(weapon.id, {})
				if not weapon.evolved and info.get("partner", "") == id and known.get(weapon.id, false):
					score += 1.6 + 0.25 * weapon.level
			return score + float(appeal.get(id, 0.0)) + float(traits["insight"]) * float(PASSIVE_TASTE.get(id, 0.0))
		"extra":
			return 3.0 if id == "pizza" and me.hp < me.max_hp * 0.5 else 0.3
	return 1.0
