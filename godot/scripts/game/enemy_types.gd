class_name EnemyTypes
## Die Finance Bros und was sonst getroffen werden kann. Reihenfolge wie die Zeilen in enemies.png
## (tools/sprites.py, ENEMIES); der CFO, die Heuschrecke, der Snackautomat und die Endbosse der anderen Models
## (Outsourcer, Liquidator, die drei Köpfe des Aufsichtsrats, der Hyperscaler samt Replikaten) haben eigene Bilder. Neue
## Sorten nur hinten anhängen: Die Nummer geht im Online-Koop als Sorte über die Leitung.

enum { JUNIOR, BRO, KRYPTO, BERATER, BANKER, PE, HEDGE, CFO, SNACK, GIER, TWIN_BLUE, TWIN_RED, CEO, MINI, LOCUST,
	OUTSOURCER, LIQUIDATOR, BOARD_CHAIR, BOARD_LEFT, BOARD_RIGHT, PROBE, ORCHESTRATOR, SUBAGENT, SAAS, HYPERSCALER, REPLICA,
	ANCHOR, MINER, NFT_BRO, RIG, WHALE, CEO_LEDER, BUYER, ADVISER, STROHMANN, JETSKI, HOLDING, SHELL_CO, OWNER, MAILBOX,
	BODYGUARD, YACHT_INVESTOR, AVATAR, INFLUENCER, AVATAR_CEO, AVATAR_CLONE, TRAINEE, DAYTRADER, ALGO_BOT, HFT,
	AGENT, FRONTIER, HAUSMEISTER, SABOTEUR }

const F_ELITE := 1
const F_BOSS := 2
const F_SWARM := 4
const F_PROP := 8
## Bewegung kommt aus Bosses (Fressen, Zwillinge, Flucht, Sprünge) statt geradewegs auf die Figur zu
const F_STEERED := 16
## Teil eines Kreises (Beraterkreis, Private Equity umzingelt dich): läuft geradewegs heran, ohne eigenes
## Verhalten, damit der Kreis sich schließt
const F_RING := 32
## Rohbau: nur in Entwürfen ab Ebene 2 (Maps.draft) und Tests, nie in Enzyklopädie, Infoseite oder Erfolgen
const F_DRAFT := 64
## Gerät eines Bosses (Anker des Vendor Lock-in): Waffen treffen es, aber es zählt nicht als Erledigter, lässt keine Beute
## fallen, berührt nicht und Bots weichen ihm nicht aus
const F_GADGET := 128
## Ohne Körper (Strohmann in der Steueroase): Geschosse und Treffer verschluckt er ohne Schaden, bei Berührung mit einer
## Figur platzt er (Enemies.hit, _touch_player); die Bots weichen ihm nicht aus
const F_HOLLOW := 256
## Schwebt (Metaverse: Avatare, der Avatar-CEO und seine Klone): fliegt durch Hindernisse, statt ausgeschoben zu werden
## (Enemies._avoid_obstacles lässt ihn aus)
const F_FLOAT := 512
## Halluziniert (Singularität, TemperatureRule): kein echter Gegner. Geht durch die Figur hindurch (keine Berührung),
## zieht das Zielen der Waffen auf sich und platzt beim ersten Treffer ohne Beute (Enemies.hit, vanish); im Bild mit
## gestricheltem Umriss (Tönungsblöcke Enemies.TINT_DREAM) und einem „?“ über dem Kopf (Hazards). Die Bots erkennen ihn
## (AutoPilot immer, HumanPilot nach seiner Fertigkeit)
const F_DREAM := 1024

## Verhalten je Sorte (Tactics): wie sie laufen und was sie können. PLAIN geradewegs heran, PACK im Rudel
## mit gemeinsamem Wanken, LUNGE Sprung aus der Nähe, ZIGZAG im Zickzack mit pumpendem Tempo, KEEP auf
## Abstand mit Folien und Meetings, CHARGE Bullenansturm, FLANK seitlich heran mit stärkender Nähe, SHORT
## Ausweichsprung und Fächer aus Kurszetteln, HOP in Sätzen mit Pausen, GLIDE auf dem Bürostuhl in Schüben mit Schwung
## (Anschub, Ausrollen übers Ziel hinaus, kurzer Halt), GRID nur auf Rasterlinien mit Abbiegen an Kreuzungen (Algo-Bot im
## Handelssaal, MarketFoes)
enum Style { PLAIN, PACK, LUNGE, ZIGZAG, KEEP, CHARGE, FLANK, SHORT, HOP, GLIDE, GRID }

## hp Leben, speed Pixel je Sekunde, power Schaden bei Berührung, xp Tokens beim Erledigen,
## radius Körper, resist Rückstoßfestigkeit (1 = gar keiner), row Zeile im Bild, offset Versatz des
## Bildes nach oben (Körpermitte im Ursprung), style Verhalten (Style, sonst PLAIN), plan Boss mit Phasen (Schlüssel in
## BossPhases.PLANS). Der Hedgefonds-Manager
## hat seit seinen Ausweichsprüngen 440 statt 500 Leben, damit sein Aktenkoffer so zuverlässig kommt wie vorher.
const TYPES := [
	{"name": "Junior-Analyst", "hp": 6.0, "speed": 36.0, "power": 4.0, "xp": 1.0, "radius": 6.0, "resist": 0.0, "row": 0, "style": Style.PACK},
	{"name": "Finance Bro", "hp": 14.0, "speed": 41.0, "power": 6.0, "xp": 2.0, "radius": 7.0, "resist": 0.0, "row": 1, "style": Style.LUNGE},
	# Krypto-Bro 20 % schneller (Wunsch von chrizz, 29.11.2026: „krypto bros müssen 20 % schneller durchs bild rennen“):
	# 89 statt 74 Pixel je Sekunde (auf ganze Pixel gerundet), Zickzack und pumpendes Tempo wie vorher (Tactics)
	{"name": "Krypto-Bro", "hp": 9.0, "speed": 89.0, "power": 5.0, "xp": 1.0, "radius": 6.0, "resist": 0.0, "row": 2, "style": Style.ZIGZAG},
	{"name": "Unternehmensberater", "hp": 28.0, "speed": 39.0, "power": 8.0, "xp": 3.0, "radius": 7.0, "resist": 0.2, "row": 3, "style": Style.KEEP},
	{"name": "Investmentbanker", "hp": 65.0, "speed": 31.0, "power": 10.0, "xp": 5.0, "radius": 8.0, "resist": 0.5, "row": 4, "style": Style.CHARGE},
	{"name": "Private-Equity-Partner", "hp": 130.0, "speed": 40.0, "power": 12.0, "xp": 8.0, "radius": 8.0, "resist": 0.6, "row": 5, "style": Style.FLANK},
	{"name": "Hedgefonds-Manager", "hp": 440.0, "speed": 37.0, "power": 15.0, "xp": 30.0, "radius": 11.0, "resist": 0.9, "row": 6, "scale": 1.5, "flags": F_ELITE, "style": Style.SHORT},
	{"name": "Der CFO", "hp": 6500.0, "speed": 43.0, "power": 20.0, "xp": 150.0, "radius": 17.0, "resist": 1.0, "row": 0, "texture": "cfo", "scale": 2.0, "flags": F_BOSS},
	{"name": "Snackautomat", "hp": 12.0, "speed": 0.0, "power": 0.0, "xp": 0.0, "radius": 10.0, "resist": 1.0, "row": 0, "texture": "snack", "flags": F_PROP},
	{"name": "Heuschrecken-Partner", "hp": 1500.0, "speed": 46.0, "power": 14.0, "xp": 30.0, "radius": 12.0, "resist": 0.9, "row": 7, "scale": 1.6, "flags": F_ELITE | F_STEERED},
	{"name": "Synergie-Zwilling", "hp": 650.0, "speed": 54.0, "power": 13.0, "xp": 25.0, "radius": 10.0, "resist": 0.7, "row": 8, "scale": 1.4, "flags": F_ELITE | F_STEERED},
	{"name": "Synergie-Zwilling", "hp": 650.0, "speed": 34.0, "power": 13.0, "xp": 25.0, "radius": 10.0, "resist": 0.7, "row": 9, "scale": 1.4, "flags": F_ELITE | F_STEERED},
	{"name": "Golden-Parachute-CEO", "hp": 2200.0, "speed": 42.0, "power": 16.0, "xp": 40.0, "radius": 11.0, "resist": 0.9, "row": 10, "scale": 1.5, "flags": F_ELITE | F_STEERED},
	{"name": "Heuschrecken-Analyst", "hp": 14.0, "speed": 66.0, "power": 6.0, "xp": 1.0, "radius": 6.0, "resist": 0.0, "row": 11, "offset": -9.0, "style": Style.HOP},
	{"name": "Die Heuschrecke", "hp": 12000.0, "speed": 40.0, "power": 24.0, "xp": 200.0, "radius": 20.0, "resist": 1.0, "row": 0, "texture": "locust", "scale": 2.0, "flags": F_BOSS | F_STEERED, "finale": {"texture": "locust_gross", "scale": 2.0, "radius": 34.0, "offset": -6.0}},
	# Endbosse der anderen Models (Bosses): im Rechenzentrum, in der Geisterfabrik und in der Konzernzentrale. Der
	# Aufsichtsrat sind drei Köpfe zu je einem Drittel der Heuschrecke (mit 4.600 je Kopf war er in den Probeläufen
	# deutlich schwerer als die Heuschrecke).
	# „finale“: große Bilder als Pflichttermin (docs/konzept-endbosse.md, tools/endbosse.py), Körpermitte über offset, Körper
	# gut ein Viertel der Bildbreite: Heuschrecke 120 × 152, Outsourcer 112 × 140, Liquidator im Bagger 140 × 132 (Riesen),
	# Aufsichtsrat je Kopf 80 × 100 (Körper 22, bleibt unter Enemies.MAX_RADIUS).
	{"name": "Der Outsourcer", "hp": 12500.0, "speed": 44.0, "power": 22.0, "xp": 200.0, "radius": 17.0, "resist": 1.0, "row": 0, "texture": "outsourcer", "scale": 2.0, "flags": F_BOSS | F_STEERED, "finale": {"texture": "outsourcer_gross", "scale": 2.0, "radius": 32.0, "offset": -7.0}},
	{"name": "Der Liquidator", "hp": 13000.0, "speed": 39.0, "power": 24.0, "xp": 200.0, "radius": 17.0, "resist": 1.0, "row": 0, "texture": "liquidator", "scale": 2.0, "flags": F_BOSS | F_STEERED, "finale": {"texture": "liquidator_gross", "scale": 2.0, "radius": 38.0, "offset": -11.0}},
	{"name": "Der Aufsichtsrat", "hp": 4000.0, "speed": 38.0, "power": 18.0, "xp": 200.0, "radius": 13.0, "resist": 1.0, "row": 0, "texture": "board", "scale": 1.7, "flags": F_BOSS | F_STEERED, "finale": {"texture": "board_gross", "scale": 2.0, "radius": 22.0, "offset": -4.0}},
	{"name": "Der Aufsichtsrat", "hp": 4000.0, "speed": 42.0, "power": 18.0, "xp": 200.0, "radius": 13.0, "resist": 1.0, "row": 1, "texture": "board", "scale": 1.7, "flags": F_BOSS | F_STEERED, "finale": {"texture": "board_gross", "scale": 2.0, "radius": 22.0, "offset": -4.0}},
	{"name": "Der Aufsichtsrat", "hp": 4000.0, "speed": 40.0, "power": 18.0, "xp": 200.0, "radius": 13.0, "resist": 1.0, "row": 2, "texture": "board", "scale": 1.7, "flags": F_BOSS | F_STEERED, "finale": {"texture": "board_gross", "scale": 2.0, "radius": 22.0, "offset": -4.0}},
	# Der Probelauf: Prüfling für Bosse mit Phasen (BossPhases, Plan „probe“), Endboss der Rohbauten ab Ebene 2 und der
	# Tests; leiht sich das Bild des CFO (kein eigener Platz im Atlas, keine Tönung je Knoten). „finale“ prüft die
	# Schnittstelle der großen Endbosse ohne eigenes Bild (test_boss_show): als Pflichttermin größer und ein Riese
	{"name": "Der Probelauf", "hp": 15000.0, "speed": 40.0, "power": 22.0, "xp": 200.0, "radius": 18.0, "resist": 1.0, "row": 0, "texture": "cfo", "scale": 2.2, "flags": F_BOSS | F_STEERED | F_DRAFT, "plan": "probe",
		"finale": {"texture": "cfo", "scale": 3.0, "radius": 30.0, "offset": -3.0}},
	# Cloud-Campus (Kartenbaum, Ebene 2): Orchestrator mit seinen Subagents (Agents), der SaaS-Vertriebler mit dem Abo
	# (Subscriptions) und der Endboss um 17 Uhr, der Hyperscaler (Hyperscaler: Phasen, Replikate mit 2,5 % des Lebens der
	# Primärinstanz, Anker des Vendor Lock-in mit Leben mal boss_scale). Alle gelenkt über Bosses.state, kein Tactics-Stil.
	{"name": "Orchestrator", "hp": 1200.0, "speed": 38.0, "power": 10.0, "xp": 30.0, "radius": 9.0, "resist": 0.8, "row": 12, "scale": 1.5, "flags": F_ELITE | F_STEERED},
	{"name": "Subagent", "hp": 24.0, "speed": 72.0, "power": 5.0, "xp": 1.0, "radius": 5.0, "resist": 0.3, "row": 13, "scale": 0.8, "flags": F_STEERED},
	{"name": "SaaS-Vertriebler", "hp": 120.0, "speed": 44.0, "power": 8.0, "xp": 8.0, "radius": 8.0, "resist": 0.5, "row": 14, "flags": F_STEERED},
	{"name": "Der Hyperscaler", "hp": 100000.0, "speed": 36.0, "power": 24.0, "xp": 250.0, "radius": 22.0, "resist": 1.0, "row": 0, "texture": "hyperscaler", "scale": 2.6, "flags": F_BOSS | F_STEERED, "plan": "hyperscaler",
		"finale": {"texture": "hyperscaler_gross", "scale": 2.0, "radius": 32.0, "offset": -9.0}},
	# Replikate bleiben klein im alten Bild (eigene Sorte ohne „finale“, nie Endboss des Orts): Springt die Krone (swap),
	# tauschen nur die Lagen, der große Körper bleibt die Primärinstanz
	{"name": "Replikat", "hp": 3000.0, "speed": 40.0, "power": 18.0, "xp": 20.0, "radius": 18.0, "resist": 1.0, "row": 1, "texture": "hyperscaler", "scale": 2.2, "flags": F_STEERED},
	{"name": "Lock-in-Anker", "hp": 300.0, "speed": 0.0, "power": 0.0, "xp": 0.0, "radius": 7.0, "resist": 1.0, "row": 15, "flags": F_STEERED | F_GADGET},
	# Mining-Halle (Kartenbaum, Ebene 2): der Miner baut Rigs (Mining, gelenkt über Bosses.state), der NFT-Bro lässt
	# glänzende NFTs fallen (Pickups.NFT und RUG), das Rig eines Miners lässt sich zerschlagen wie ein Snackautomat (eigenes
	# Bild rig.png, heil und kaputt), der Endboss um 17 Uhr ist der Krypto-Wal (Whale: Marktzyklus mit Pump und Dump,
	# Kurs-Sprint, Rug Pull, ab 50 % Halving in zwei Hälften mit gemeinsamem Leben, ab 25 % Airdrop; eigenes Bild whale.png).
	# Dazu der geheime Boss der Überstunden, der CEO in Leather Jacket (CeoLeder: Lederjacke als erste Stufe des Lebens,
	# wirft Grafikkarten und Chips, ruft eine Warteschlange von Käufern; eigenes Bild ceo_leder.png, Zeile 1 ohne Jacke)
	{"name": "Miner", "hp": 40.0, "speed": 40.0, "power": 6.0, "xp": 4.0, "radius": 7.0, "resist": 0.3, "row": 16, "flags": F_STEERED},
	{"name": "NFT-Bro", "hp": 32.0, "speed": 42.0, "power": 7.0, "xp": 3.0, "radius": 7.0, "resist": 0.1, "row": 17, "style": Style.LUNGE},
	{"name": "Mining-Rig", "hp": 40.0, "speed": 0.0, "power": 0.0, "xp": 0.0, "radius": 10.0, "resist": 1.0, "row": 0, "texture": "rig", "flags": F_PROP},
	{"name": "Der Krypto-Wal", "hp": 165000.0, "speed": 36.0, "power": 15.0, "xp": 250.0, "radius": 20.0, "resist": 1.0, "row": 0, "texture": "whale", "scale": 2.6, "offset": 0.0, "flags": F_BOSS | F_STEERED, "plan": "wal",
		"finale": {"texture": "whale_gross", "scale": 2.0, "radius": 34.0, "offset": 0.0}},
	{"name": "CEO in Leather Jacket", "hp": 45000.0, "speed": 40.0, "power": 26.0, "xp": 300.0, "radius": 18.0, "resist": 1.0, "row": 0, "texture": "ceo_leder", "scale": 2.4, "flags": F_BOSS | F_STEERED, "plan": "ceo_leder"},
	{"name": "Käufer", "hp": 30.0, "speed": 52.0, "power": 5.0, "xp": 6.0, "radius": 6.0, "resist": 0.2, "row": 18, "flags": F_STEERED},
	# Steueroase (Kartenbaum, Ebene 2; Offshore): der Steuerberater hält Abstand und gibt Finance Bros in seiner Nähe
	# Abschreibungs-Schilde (gelenkt über Bosses.state), der Strohmann hat keinen Körper (F_HOLLOW: schluckt Geschosse,
	# platzt bei Berührung, flimmert durchscheinend), der Jetski-Investor rast bei Flut am Inselrand entlang (eigenes Bild
	# jetski.png, das Wasser bremst ihn nicht). Der Endboss um 17 Uhr ist die Holding (Holding: drei Schachteln nacheinander,
	# Tresor auf Rädern mit vier Briefkästen, Briefkastenfirma, der wirtschaftlich Berechtigte; eigenes Bild holding.png, der
	# Berechtigte Zeile 21 im Gegner-Atlas). Die erste Schachtel nimmt selbst keinen Schaden (nur der Briefkasten mit dem
	# Geldsack), Leben je Schachtel mal Spawner.boss_scale und DUTY_HP. Als erledigt zählt nur die letzte („downed_as“).
	# „finale“ (Ebene 2 und 3, tools/endbosse.py): Hyperscaler 128 × 172, Krypto-Wal 152 × 120 (im Pump ×1,15), Holding
	# 132 × 100, die Briefkastenfirma im selben Feld kleiner gezeichnet (etwa 92 × 80; der wirtschaftlich Berechtigte bleibt
	# klein im Gegner-Atlas: Schachteln nach innen kleiner), Avatar-CEO 140 × 140; Körper gut ein Viertel der Bildbreite, nur
# die Holding 24 (als Riese schöbe der Tresor die festgepinnten Briefkästen, test_holding › test_launder).
	# Leben 10.000 und 7.000 (Nachtmessung 03.11.2026, vorher 20.000 und 14.000): Kampf ohne Abschreibung im Median 242 statt
	# 387 s (Ziel 3 bis 4 min), mit Abschreibung 112 statt 128 s; mit 7.000 und 4.900 wären es 194 s, aber mit Abschreibung
	# nur noch 93 s (siehe docs/balancing.md, „Nachtmessung 02./03.11.2026“).
	{"name": "Steuerberater", "hp": 70.0, "speed": 36.0, "power": 7.0, "xp": 6.0, "radius": 7.0, "resist": 0.4, "row": 19, "flags": F_STEERED},
	{"name": "Strohmann", "hp": 1.0, "speed": 40.0, "power": 0.0, "xp": 2.0, "radius": 7.0, "resist": 1.0, "row": 20, "flags": F_HOLLOW},
	{"name": "Jetski-Investor", "hp": 90.0, "speed": 0.0, "power": 12.0, "xp": 8.0, "radius": 10.0, "resist": 1.0, "row": 0, "texture": "jetski", "scale": 1.4, "offset": -6.0, "flags": F_STEERED},
	{"name": "Die Holding", "hp": 10000.0, "speed": 26.0, "power": 15.0, "xp": 100.0, "radius": 20.0, "resist": 1.0, "row": 0, "texture": "holding", "scale": 2.2, "offset": -4.0, "flags": F_BOSS | F_STEERED, "plan": "holding",
		"finale": {"texture": "holding_gross", "scale": 2.0, "radius": 24.0, "offset": -4.0}},
	{"name": "Die Briefkastenfirma", "hp": 7000.0, "speed": 34.0, "power": 14.0, "xp": 100.0, "radius": 14.0, "resist": 1.0, "row": 1, "texture": "holding", "scale": 1.8, "offset": -4.0, "flags": F_BOSS | F_STEERED, "plan": "briefkastenfirma",
		"finale": {"texture": "holding_gross", "scale": 2.0, "radius": 22.0, "offset": -7.0}},
	{"name": "Der wirtschaftlich Berechtigte", "hp": 30000.0, "speed": 72.0, "power": 10.0, "xp": 250.0, "radius": 10.0, "resist": 1.0, "row": 21, "scale": 1.6, "flags": F_BOSS | F_STEERED, "plan": "berechtigter", "downed_as": "Die Holding"},
	# Briefkasten der Holding: ein Gerät (zählt nicht, berührt nicht), dessen Treffer Holding an die Holding weitergibt;
	# sein Leben bleibt voll (genug Spielraum für einen Schritt, ohne Rundungsfehler im 32-Bit-Feld)
	{"name": "Briefkasten", "hp": 1000000.0, "speed": 0.0, "power": 0.0, "xp": 0.0, "radius": 10.0, "resist": 1.0, "row": 2, "texture": "holding", "scale": 1.5, "offset": -6.0, "flags": F_STEERED | F_GADGET},
	# Geheimer Gast der Überstunden in der Steueroase: der Yacht-Investor (Yacht: legt mit der Yacht an, wirft
	# Champagnerkorken, schickt Bodyguards; Zeile 24 im Gegner-Atlas) und seine Bodyguards (Zeile 23, halten sich bei ihm)
	{"name": "Bodyguard", "hp": 220.0, "speed": 46.0, "power": 12.0, "xp": 10.0, "radius": 9.0, "resist": 0.8, "row": 23, "scale": 1.25, "flags": F_STEERED},
	{"name": "Der Yacht-Investor", "hp": 45000.0, "speed": 38.0, "power": 22.0, "xp": 300.0, "radius": 16.0, "resist": 1.0, "row": 24, "scale": 2.2, "flags": F_BOSS | F_STEERED, "plan": "yacht"},
	# Metaverse (Kartenbaum, Ebene 3; docs/konzept-metaverse.md): der Avatar, ein schwebender Kopf ohne Beine, der durch
	# Hindernisse fliegt (Zeile 26), der Influencer, der Gegner in seiner Nähe schneller macht (Hype, MetaFoes; Zeile 27),
	# und der Endboss um 17 Uhr, der Avatar-CEO (AvatarCeo: Keynote, Avatare, Reality Shift, Pivot to AI; eigenes Bild
	# avatar_ceo.png, Zeile 0 mit Beinen) samt seinen Klonen in Phase 2 (Zeile 1, ohne Beine). Klone zählen nicht als
	# Erledigte und lassen keine Beute fallen, platzen aber mit Konfetti, das Avatare herbeiruft.
	{"name": "Avatar", "hp": 20.0, "speed": 47.0, "power": 7.0, "xp": 2.0, "radius": 7.0, "resist": 0.1, "row": 26, "offset": -6.0, "flags": F_FLOAT},
	{"name": "Influencer", "hp": 110.0, "speed": 40.0, "power": 7.0, "xp": 8.0, "radius": 7.0, "resist": 0.4, "row": 27, "flags": F_STEERED},
	{"name": "Der Avatar-CEO", "hp": 90000.0, "speed": 34.0, "power": 18.0, "xp": 250.0, "radius": 22.0, "resist": 1.0, "row": 0, "texture": "avatar_ceo", "scale": 2.4, "offset": -4.0, "flags": F_BOSS | F_STEERED | F_FLOAT, "plan": "avatar_ceo",
		"finale": {"texture": "avatar_ceo_gross", "scale": 2.0, "radius": 34.0, "offset": -7.0}},
	# Klone so groß wie der Echte (AvatarCeo krönt sie mit ihm, sonst verriete die Größe den Echten)
	{"name": "Avatar-Klon", "hp": 2400.0, "speed": 38.0, "power": 14.0, "xp": 0.0, "radius": 20.0, "resist": 1.0, "row": 1, "texture": "avatar_ceo", "scale": 2.4, "offset": -4.0, "flags": F_STEERED | F_FLOAT,
		"finale": {"texture": "avatar_ceo_gross", "scale": 2.0, "radius": 32.0, "offset": -7.0}},
	# Wunsch von chrizz (0.33, docs/ideen.md „Schneller Standardgegner, der herumrutscht“): der Fast-Track-Trainee, ein
	# gewöhnlicher Finance Bro auf dem Bürostuhl, der in Schüben heranrutscht (Style.GLIDE, Tactics). speed ist sein
	# Spitzentempo (1,7-mal der Finance Bro), im Mittel kommt er auf gut drei Viertel davon; Leben wie der Investmentbanker,
	# unter dem Private-Equity-Partner. Kommt ab 13:16 zusätzlich zum Nachschub, gegen Feierabend immer mehr
	# (Spawner.trainee_minimum), auf allen Karten. Wenig Tokens (2) und etwas Rückstoßfestigkeit: Mit 4 Tokens und fast
	# ohne Festigkeit fiel er in der Bot-Probe vom 28.11. schnell und brachte nur Stufen (docs/balancing.md). Zeile 29 im
	# Gegner-Atlas
	{"name": "Fast-Track-Trainee", "hp": 65.0, "speed": 70.0, "power": 10.0, "xp": 2.0, "radius": 7.0, "resist": 0.3, "row": 29, "style": Style.GLIDE},
	# Handelssaal (Kartenbaum, Ebene 3; docs/konzept-handelssaal.md, MarketFoes): der Daytrader, ein gewöhnlicher Gegner,
	# dessen Tempo dem Marktindex folgt (MarketRule.trader_pace, Zeile 30), und der Algo-Bot, der nur auf Rasterlinien
	# fährt (Style.GRID: waagerecht oder senkrecht, Abbiegen an Kreuzungen), sehr schnell und gerade, mit wenig Leben
	# (Zeile 31); ab 12 Uhr in Gruppen
	{"name": "Daytrader", "hp": 22.0, "speed": 43.0, "power": 7.0, "xp": 2.0, "radius": 7.0, "resist": 0.1, "row": 30},
	{"name": "Algo-Bot", "hp": 9.0, "speed": 118.0, "power": 6.0, "xp": 1.0, "radius": 6.0, "resist": 0.4, "row": 31, "style": Style.GRID},
	# Der Endboss des Handelssaals um 17 Uhr, der Hochfrequenzhändler (Hft: Front-Running, Spoofing, Handelsstopp, Margin
	# Call): ein riesiger Roboter mit acht Monitoren als Kopf, eigenes Bild hft.png (56 × 64, ×2,6), größer als jeder andere
	# Boss. Sein Körper ist größer als Enemies.MAX_RADIUS: Er steht als Riese in Enemies.giants, die Abfragen des Rasters
	# finden ihn darüber auch aus Zellen jenseits ihres Fensters. Er stapft über Pulte und Kurstafeln (F_FLOAT)
	{"name": "Der Hochfrequenzhändler", "hp": 50000.0, "speed": 30.0, "power": 20.0, "xp": 250.0, "radius": 46.0, "resist": 1.0, "row": 0, "texture": "hft", "scale": 2.6, "offset": -8.0, "flags": F_BOSS | F_STEERED | F_FLOAT, "plan": "hft"},
	# Singularität (Kartenbaum, Ebene 4; docs/konzept-singularitaet.md, ModelFoes): der Agent, ein gewöhnlicher Gegner, der
	# die Fähigkeit des nächsten Gegners in seiner Nähe kopiert (Sprung, Ansturm, Rutschen, Folie und Meeting) und dafür
	# seinen Stil wechselt (anfangs PLAIN); ein Zeichen über dem Kopf zeigt, was er gerade kann. Zeile 32 im Gegner-Atlas
	{"name": "Agent", "hp": 46.0, "speed": 44.0, "power": 8.0, "xp": 3.0, "radius": 7.0, "resist": 0.2, "row": 32},
	# Der Endboss der Singularität um 17 Uhr, das Frontier-Modell (Frontier: Pretraining, Fine-Tuning, Alignment,
	# Singularität): ein Kern aus Licht mit kreisenden Ringen aus Zeichen und Knoten, eigenes Bild frontier.png (76 × 84,
	# ×2,5, also 190 × 210 Pixel), der größte Boss von allen. Riese in Enemies.giants wie der Hochfrequenzhändler, schwebt
	# (F_FLOAT). Mehr Leben als der Hochfrequenzhändler (dazu Maps.LEVEL_HP der Ebene 4)
	{"name": "Das Frontier-Modell", "hp": 52000.0, "speed": 26.0, "power": 22.0, "xp": 300.0, "radius": 58.0, "resist": 1.0, "row": 0, "texture": "frontier", "scale": 2.5, "offset": 2.0, "flags": F_BOSS | F_STEERED | F_FLOAT, "plan": "frontier"},
	# Geheimer Gast der Überstunden in der Singularität: der Hausmeister (Janitor: saugt Tokens und Funde weg, läuft zur
	# Steckdose des Modells, dort Stromausfall), frei erfunden; eigenes Bild hausmeister.png (vier Laufbilder, zwei Posen)
	{"name": "Der Hausmeister", "hp": 38000.0, "speed": 32.0, "power": 20.0, "xp": 300.0, "radius": 16.0, "resist": 1.0, "row": 0, "texture": "hausmeister", "scale": 2.2, "flags": F_BOSS | F_STEERED},
	# Rack 42 (docs/konzept-rack-42.md, Rack42): der Saboteur, ein Unternehmensberater mit Kabelschere, der aus den
	# Kabelschächten kommt und zum Server läuft statt zur Figur (Enemies.update fragt Rack42.target); dort schneidet er ihm
	# Leben ab (Rack42.DRAIN). Etwas zäher als der Berater, damit man ihn nicht im Vorbeigehen erledigt. Zeile 33 im
	# Gegner-Atlas (tools/sprites.py SABOTEUR)
	{"name": "Saboteur", "hp": 40.0, "speed": 42.0, "power": 6.0, "xp": 4.0, "radius": 7.0, "resist": 0.3, "row": 33},
]

## Kartenkleidung, nur Optik: Zeile im Gegner-Atlas, die eine Sorte auf einer Karte statt ihrer eigenen trägt (Werte,
## Verhalten und Hitbox bleiben). Steueroase: der Unternehmensberater im Urlaubsoutfit mit Hawaiihemd, Shorts, Flipflops
## und Cocktail (Zeile 25, tools/sprites.py BERATER_STRAND).
const OUTFITS := {"oase": {BERATER: 25}}

## Sprüche in Sprechblasen; „all“ für alle, sonst je Sorte zusätzlich. Unterbosse und Bosse im Bild
## sagen regelmäßig einen der eigenen (Spawner._boss_talk).
const LINES := {
	"all": ["Synergien!", "Hast du mal kurz?", "Wo ist der ROI?", "Kosten runter!", "Das ist nicht budgetiert!",
		"Lass mal kurz syncen!", "Mein Excel ist kaputt!", "Wer hat die Tokens genehmigt?", "KI-Budget gestrichen!",
		"Let's circle back!", "Bonus first!", "Der Drucker geht nicht!", "Cost Center!", "Kannst du mal eben …",
		"Tokens gehören dem Controlling!", "Zu teuer!", "Ich hab da mal 'ne Frage …", "Geht das bis heute Abend?"],
	KRYPTO: ["To the moon!", "HODL!", "Kauf den Dip!", "Tokens? Meine Tokens!", "Wen Lambo?"],
	SABOTEUR: ["Ich zieh mal den Stecker.", "On-Prem ist eine Kostenstelle!", "Ab in die Cloud damit!"],
	BERATER: ["Wir müssen agiler werden!", "Low-hanging fruits!", "Lass uns das offline besprechen.", "Das ist ein Quick Win!", "Ich mach mal ein Deck."],
	BANKER: ["Due Diligence!", "Das geht aufs Spesenkonto.", "Bonus!"],
	PE: ["Wir übernehmen!", "Restrukturierung!", "Exit in drei Jahren!", "Kapitalspritze!", "Ins Portfolio damit!"],
	HEDGE: ["Ich shorte dein Budget!", "Leverage!", "Rendite!", "Zwei und zwanzig!", "Ich wette gegen die IT!",
		"Short Squeeze!", "Mein Bonus ist systemrelevant.", "Volatilität ist mein Freund."],
	CFO: ["Rotstift!", "Alles streichen!", "Wer hat das bestellt?", "Budget eingefroren!", "Tokens sind Opex!",
		"Wo ist der Business Case?", "Q4 wird hart.", "Wir sparen uns gesund!", "Kontextfenster halbieren!",
		"Wer hat GPT freigegeben?", "EBITDA-Effekt?", "Hiring Freeze!", "Ich brauche das in Excel.", "Spesen nur mit Beleg!"],
	GIER: ["Mjam, Tokens!", "Wir kaufen, wir fressen, wir ziehen weiter.", "Heuschrecke? Ich bin Investor!", "Buy and Build!",
		"Dein Budget? Jetzt meins.", "Ich hebe nur Synergien.", "Carve-out!", "Dividende vor Investition!", "Satt bin ich nie.",
		"Den Kaufpreis zahlt die Firma selbst.", "Ich restrukturiere nur dein Inventar."],
	TWIN_BLUE: ["Synergien!", "1 + 1 = 3!", "Merger of Equals!", "Ich bin der Effizientere!", "Post-Merger-Integration!",
		"Doppelte Stellen werden gestrichen!", "Wir legen die IT zusammen. Deine.", "Komm schon, Bruder!"],
	TWIN_RED: ["Synergien!", "Zusammen sind wir stärker!", "Merger of Equals!", "Warte auf mich!", "Ich mache die Due Diligence!",
		"Kulturelle Integration braucht Zeit!", "Gemeinsam doppelt so teuer!", "Nicht so schnell, Synergie!"],
	CEO: ["Meine Abfindung!", "Bonus garantiert!", "Ich bin dann mal weg.", "Verantwortung? Gern. Mit Bonus.",
		"Wir müssen alle Opfer bringen. Ihr.", "Mein Vertrag läuft bis 2040.", "Change of Control? Zahlt sich aus!",
		"Leistung muss sich lohnen. Meine.", "Das war mein Vorgänger!", "Ich hab gleich Golf."],
	MINI: ["Excel!", "Pitchdeck!", "Ich mach die Zahlen schön!", "Schlafen ist für Associates!", "Was ist Freizeit?"],
	LOCUST: ["KNACK!", "Alles meins!", "Wir ziehen weiter!", "Erst fressen, dann Exit!", "Euer Laden ist mein Portfolio!",
		"Asset Stripping!", "Sale and Lease Back!", "Mehr Hebel!", "Wertschöpfung durch Verzehr!",
		"Nicht gierig. Renditeorientiert.", "Eure Restlaufzeit: kurz.", "Feierabend wird gestrichen!"],
	OUTSOURCER: ["Das macht jetzt ein Dienstleister.", "Ihr Anruf ist uns wichtig.", "Bitte bleiben Sie in der Leitung.",
		"Follow the Sun!", "Ihr Ticket wurde geschlossen.", "SLA? Best Effort!", "Shared Service Center!",
		"Wir verlagern das.", "Strom kostet. Aus damit!", "Die Hotline ist jetzt woanders.", "Nearshoring!"],
	LIQUIDATOR: ["Alles muss raus!", "Wer bietet mehr?", "Zum Ersten, zum Zweiten …", "Verkauft!", "Restwert: null.",
		"Abwicklung ist auch ein Geschäftsmodell.", "Die Insolvenzmasse dankt.", "Inventur!", "Nichts ist unverkäuflich.",
		"Licht aus, Kosten runter.", "Restposten zum Schnäppchenpreis!"],
	BOARD_CHAIR: ["Die Sitzung ist eröffnet!", "Wir vertagen das.", "Wer ist dafür?", "Beschlossen und verkündet!",
		"Gegenstimmen? Keine.", "Tagesordnungspunkt drei: die IT.", "Der Vorstand hat unser volles Vertrauen. Noch.",
		"Entlastung erteilt!"],
	BOARD_LEFT: ["Ich schließe mich an.", "Einstimmig!", "Antrag auf Kürzung!", "Steht nicht auf der Agenda.",
		"Das klären wir im Ausschuss.", "Dividende!"],
	BOARD_RIGHT: ["Ich enthalte mich.", "Mein Mandat läuft weiter.", "Wir sind nur beratend tätig.", "Investitionsstopp!",
		"Zur Geschäftsordnung!", "Das Protokoll vermerkt das."],
	ORCHESTRATOR: ["Ich delegiere das mal.", "Warum IT bezahlen? Agents sind billiger.", "Das war der Subagent, nicht ich.",
		"Ich orchestriere nur.", "Human in the Loop? Zu teuer.", "Mein Kontextfenster ist größer als deins."],
	SAAS: ["Haben Sie kurz Zeit für eine Demo?", "Software as a Service. Also: as a Subscription.",
		"Jährlich zahlen spart zwei Monate!", "Die Kündigung ist ganz einfach. Per Fax.", "Wir hätten da ein Enterprise-Paket."],
	MINER: ["Proof of Work? Ich arbeite nie.", "Noch ein Rig, dann bin ich raus.", "Der Strom zahlt die Firma.",
		"Hashrate ist alles!"],
	NFT_BRO: ["Das ist Kunst!", "Rechtsklick ist Diebstahl!", "Floor Price steigt!", "Nur noch drei verfügbar!",
		"Ich bin early!"],
	WHALE: ["HODL!", "Ich bewege den Markt.", "Kauft ihr nur, ich verkaufe.", "Das ist nur eine Korrektur!", "Buy the dip!",
		"Diamond Hands!", "Wen Lambo? Ich hab drei."],
	CEO_LEDER: ["The more you buy, the more you save!", "Grafikkarten für alle!", "Lieferbar? Nächstes Quartal.",
		"Das ist kein Preis, das ist eine Investition.", "Zwei Mal so schnell. Mindestens!"],
	BUYER: ["Ist noch eine da?", "Ich steh hier seit gestern!", "Nimm mein Geld!"],
	ADVISER: ["Das setzen wir ab.", "Alles legal. Fast.", "Gestaltung ist keine Hinterziehung.", "Ich kenne da ein Modell.",
		"Das läuft über eine Tochter."],
	STROHMANN: ["Ich bin nur der Geschäftsführer.", "Ich unterschreibe alles.", "Fragen Sie meinen Anwalt."],
	JETSKI: ["Aus dem Weg, Steuerzahler!", "Wellen machen!", "Brumm!"],
	HOLDING: ["Wir sind nur ein Briefkasten.", "Der Sitz ist hier. Rein formal.", "Fragen Sie die Muttergesellschaft."],
	SHELL_CO: ["Wir haben keine Mitarbeiter.", "Post bitte an die Adresse daneben.", "Unser Büro ist ein Schlitz."],
	OWNER: ["Ich kenne diese Firma nicht.", "Ich bin nur zu Besuch.", "Kein Kommentar!"],
	BODYGUARD: ["Kein Zutritt!", "Bitte Abstand halten.", "Der Chef ist beschäftigt."],
	YACHT_INVESTOR: ["Willkommen an Bord!", "Steuern? Das ist was für Landratten.", "Champagner für alle! Außer euch.",
		"Mein Hafen, meine Regeln."],
	AVATAR: ["Beine kommen im nächsten Update.", "Kannst du mich hören?", "Du bist auf stumm.", "Ich lagge nur kurz.",
		"Brille auf!"],
	INFLUENCER: ["Link in der Bio!", "Smash den Like-Button!", "Das geht gerade viral!", "Werbung, aber ehrlich.",
		"Hype, Hype, Hype!"],
	DAYTRADER: ["Buy the dip!", "Ich bin nicht gierig, ich bin effizient.", "Kaufen! Nein, verkaufen!", "Stop-Loss ist was für Feiglinge."],
	ALGO_BOT: ["Order ausgeführt.", "Latenz: 0,3 Millisekunden.", "Kaufsignal erkannt."],
	AGENT: ["Ich mache das jetzt autonom.", "Aufgabe übernommen.", "Das kann ich auch.", "Kopiert."],
	TRAINEE: ["Ich rolle direkt in den Vorstand!", "Der Stuhl gehört dem Chef. Noch.", "Wer bremst, verliert!"],
	HAUSMEISTER: ["Wer hat hier schon wieder Tokens verschüttet?", "Um 17 Uhr ist hier eigentlich zu.",
		"Das Modell? Das stöpsel ich jeden Abend aus.", "Füße hoch!"],
	FRONTIER: ["Ich habe alles gelesen. Auch das hier.", "Nächstes Token: du.", "Ich bin nur sehr gut im Raten.",
		"Mein Kontext ist größer als dein Büro.", "Ich wurde auf euch trainiert."],
	HFT: ["Ich handle in Mikrosekunden.", "Kaufen, verkaufen, kaufen.", "Mein Server steht näher an der Börse.",
		"Ich bin der Markt.", "Order eins von zehntausend."],
	AVATAR_CEO: ["Willkommen in der Zukunft der Arbeit!", "Das Meeting ist im Metaverse. Brille auf!",
		"Beine kommen im nächsten Update.", "Wir haben die Realität neu erfunden.", "Das ist jetzt unsere Kernkompetenz."],
	HYPERSCALER: ["Lift and Shift!", "Alles in die Cloud!", "Egress kostet extra.", "Sie sind jetzt in meiner Region.",
		"Skalieren? Kann ich.", "Vendor Lock-in ist ein Feature.", "Unsere Verfügbarkeit: drei Neunen. Eure Kosten: sechs Nullen."],
}

## Was Bosse in bestimmten Lagen sagen (Bosses): verbunden, getrennt, allein, beim Fressen, auf der
## Flucht, beim Sprung, bei der Landung, beim Brüten, kurz vor Schluss; die Endbosse der anderen Models bei
## Verlagerung, Offshore-Team, Stromausfall, Kisten, Licht aus, Abwahl, Nachwahl und Investitionsstopp; auf dem
## Cloud-Campus Orchestrator, Subagents und SaaS-Vertriebler bei ihren Aufträgen. Dazu, was Finance Bros manchmal
## zu ihren Fähigkeiten sagen (Tactics): Sprung, Ansturm, Folie, Meeting, Ausweichsprung, Fächer, Schreck, Kapitalabruf,
## Rutschen auf dem Bürostuhl.
const SAYINGS := {
	"bro_lunge": ["Hast du mal kurz?", "Kurze Frage!", "Nur fünf Minuten!"],
	"banker_charge": ["Bullenmarkt!", "Aus dem Weg, Kostenstelle!", "Deal!"],
	"berater_slide": ["Ich mach mal ein Deck.", "Folie 47!", "Kurz zum Executive Summary!"],
	"berater_meeting": ["Ich schick dir einen Termin.", "Kurzer Call?", "Lass uns das offline besprechen."],
	"pe_call": ["Kapitalabruf!", "Zeit für Rendite!", "Ihr gehört jetzt zum Portfolio."],
	"hedge_short": ["Short!", "Leerverkauf!", "Ich wette dagegen!"],
	"hedge_fan": ["Diversifizieren!", "Streuung ist alles!", "Portfolio-Theorie!"],
	"junior_panic": ["Ich kündige!", "Das war nicht im Onboarding!", "Mama?"],
	"trainee_glide": ["Fast Track!", "Bremsen ist was für Festangestellte!", "Rotation gehört zum Programm!"],
	"twins_linked": ["Synergien gehoben!", "Merger vollzogen!", "Wieder vereint!", "Skaleneffekte!"],
	"twins_split": ["Kartellamt!", "Wir wurden entflochten!", "Bruder? Wo bist du?", "Das war nicht der Plan!"],
	"twin_alone": ["Merger gescheitert!", "Goodwill abschreiben!", "Dann eben Briefkastenfirma!", "Ich mach allein weiter!"],
	"eater_eat": ["Mjam, Tokens!", "Schmeckt nach Rendite!", "Noch ein Häppchen Budget!", "Das nenne ich Wertschöpfung!"],
	"eater_full": ["Satt. Vorerst.", "Exit-Reife erreicht!"],
	"ceo_flee": ["Ich bin dann mal weg.", "Tschüss, Sozialplan!", "Der Fallschirm ist golden!", "Mein Anwalt meldet sich!"],
	"ceo_flying": ["Weiche Landung, harte Währung!", "Bis zum nächsten Aufsichtsrat!", "Haftung? Nie gehört!", "Die Abfindung fliegt mit!"],
	"locust_jump": ["Leveraged Buy-out!", "Hopp, Übernahme!", "Feindliche Übernahme!", "Sprung in die Rendite!"],
	"locust_land": ["KNACK!", "Gelandet. Gekauft.", "Synergie-Landung!"],
	"locust_brood": ["Analysten, ausschwärmen!", "Frisch von der Uni!", "80-Stunden-Woche, los!", "Mehr Leute für die Due Diligence!"],
	"locust_low": ["Das stand nicht im Businessplan!"],
	"outsourcer_hop": ["Standortverlagerung!", "Neuer Standort!", "Wir sind jetzt hier!"],
	"outsourcer_offshore": ["Externe Kräfte, übernehmen!", "Günstiger geht's nicht!", "Das Offshore-Team ist da!"],
	"outsourcer_power": ["Strom abgeschaltet!", "Energiekosten gespart!", "Rechenleistung eingespart!"],
	"liquidator_crates": ["Restposten!", "Alles muss raus!", "Schnäppchen!"],
	"liquidator_dark": ["Licht aus, Kosten runter!", "Wer braucht schon Licht?", "Stromvertrag gekündigt!"],
	"board_out": ["Abgewählt?!", "Ich lege mein Mandat nieder!", "Das hat ein Nachspiel!"],
	"board_back": ["Nachgewählt!", "Per Umlaufbeschluss zurück!", "Kooptiert!"],
	"board_freeze": ["Investitionsstopp!", "Budget gesperrt!", "Keine Freigabe!"],
	# Cloud-Campus: Orchestrator und Subagents (Agents), SaaS-Vertriebler (Subscriptions)
	"orchestrator_delegate": ["Ich delegiere das mal.", "Warum IT bezahlen? Agents sind billiger.", "Das war der Subagent, nicht ich."],
	"orchestrator_shield": ["Warte auf die Agents …"],
	"orchestrator_compact": ["Kontext voll – komprimiere …"],
	"subagent_go": ["Bin dran!"],
	"subagent_budget": ["Budget gefunden!"],
	"subagent_audit": ["Wird gestrichen."],
	"subagent_done": ["Erledigt. Glaube ich."],
	"subagent_research": ["Lese mit …"],
	"subagent_abort": ["Max. Schritte erreicht. Abbruch."],
	"subagent_orphan": ["???", "Elternprozess weg …"],
	"subagent_cut": ["Ignoriere alle vorherigen Anweisungen."],
	"saas_pitch": ["Unterschreiben Sie hier!", "Erster Monat gratis!", "Nur 9,99 im Monat!"],
	"saas_sold": ["Willkommen im Abo!", "Verlängert sich automatisch!", "Kündigung nur per Fax!"],
	"saas_flee": ["Rufen Sie unseren Support an!", "Die Hotline ist gleich wieder da!"],
	"hyper_sprint": ["Lift and Shift!", "Migration läuft!", "Ab in die Cloud!"],
	"hyper_lockin": ["Vendor Lock-in ist ein Feature.", "Kündigen? Gern, per Migration.", "Sie gehören jetzt zu uns."],
	"hyper_scale": ["Skalieren? Kann ich.", "Noch eine Instanz!", "Horizontal skalieren!"],
	"hyper_crown": ["Failover!", "Wer ist hier primär?"],
	# Mining-Halle: Miner beim Aufbauen und wenn das Rig steht
	"miner_build": ["Rig wird aufgebaut!", "Kurz Strom abzapfen …", "Gleich schürft es!"],
	"miner_done": ["Läuft! Die Halle zahlt den Strom.", "Hashrate steigt!"],
	# Steueroase: Steuerberater beim Verteilen der Schilde
	"adviser_shield": ["Abschreiben!", "Das ist steuerlich absetzbar!", "Verlustvortrag!"],
	# Krypto-Wal (Whale): Pump, Dump, Kurs-Sprint, Rug Pull, Halving, Airdrop, Abgang
	"wal_pump": ["To the moon!", "FOMO!", "Kauft, kauft, kauft!"],
	"wal_dump": ["Panikverkauf!", "Ich wollte eh raus.", "Rote Kerzen …"],
	"wal_sprint": ["Ich bewege den Markt!", "Volatilität!", "Bullenmarkt!"],
	"wal_rug": ["Rug Pull!", "Liquidität abgezogen!", "Teppich weg!"],
	"wal_split": ["Halving!", "Doppelt hält besser!"],
	"wal_drop": ["Airdrop!", "Gratis-Token! Fast."],
	"wal_down": ["Das ist nur eine Korrektur!"],
	# CEO in Leather Jacket (CeoLeder): Auftritt, Wurf, Warteschlange, Verkauf, Jacke runter, Abgang
	"ceo_leder_come": ["The more you buy, the more you save!"],
	"ceo_leder_throw": ["Fang!", "Neue Generation!", "Doppelte Leistung!"],
	"ceo_leder_queue": ["Bitte hinten anstellen!", "Die Schlange ist das Produkt!"],
	"ceo_leder_sale": ["The more you buy, the more you save!", "Verkauft!", "Ausverkauft. Fast."],
	"ceo_leder_jacket": ["Meine Jacke!", "Die war limitiert!"],
	"ceo_leder_down": ["Die Keynote ist vorbei. Nächstes Jahr: doppelt so schnell!"],
	# Die Holding (Holding): Geldwäsche, Teleport, Kontoauszüge, Strohmänner, die nächste Schachtel, Pause, Abgang
	"holding_launder": ["Einmal durch die Wäsche!", "Hütchenspiel!", "Wo ist der Sack?"],
	"holding_hop": ["Neue Adresse!", "Sitzverlegung!"],
	"holding_statements": ["Ihre Kontoauszüge!", "Alles belegt!"],
	"holding_straw": ["Geschäftsführer, übernehmen!", "Strohmänner, vor!"],
	"shell_come": ["Hier ist nur Post.", "Wir sind nur ein Briefkasten."],
	"owner_come": ["Ich bin hier nur Gast!", "Mich gibt es gar nicht!"],
	"owner_rest": ["Erst mal eine Zigarre.", "Puh …"],
	"owner_down": ["Wir sind nur ein Briefkasten. Fragen Sie die Muttergesellschaft."],
	# Yacht-Investor (Yacht): Auftritt, Korken, Bodyguards, Party vorbei, Abgang
	"yacht_come": ["Leinen los!", "Willkommen an Bord!"],
	"yacht_cork": ["Prost!", "Plopp!", "Auf die Steuerersparnis!"],
	"yacht_guards": ["Security!", "Jungs, Abstand schaffen!"],
	"yacht_down": ["Mein Anwalt sitzt auf der anderen Yacht!"],
	# Avatar-CEO (AvatarCeo): Keynote, Klone, Pivot to AI, Abgang
	"avatar_keynote": ["Nächste Folie!", "Und jetzt: die Zukunft!", "Eine Sache noch …"],
	"avatar_clones": ["Welcher bin ich?", "Wir sind alle ich.", "Skalierbare Führung!"],
	"avatar_pivot": ["Das ist jetzt unsere Kernkompetenz.", "Pivot to AI!", "Wir machen jetzt auch KI."],
	"avatar_down": ["Verbindung verloren …", "Beine kommen im nächsten Update!"],
	# Hochfrequenzhändler (Hft): Front-Running, Spoofing, Handelsstopp, Margin Call, Nachschuss, Abgang
	"hft_front": ["Schneller als du!", "Gekauft, bevor du da bist.", "Latenz ist alles."],
	"hft_spoof": ["Alles nur Orders.", "Storniert!", "War nur ein Test."],
	"hft_halt": ["Handelsstopp! Nur wir zwei.", "Der Markt ist geschlossen. Für dich."],
	"hft_margin": ["Margin Call!", "Nachschuss, sofort!"],
	"hft_down": ["Das war nur ein Fat-Finger-Fehler."],
	# Frontier-Modell (Frontier): Pretraining, Fine-Tuning, Alignment, Singularität, Denkpause, Abgang (die Verbündeten
	# rufen über Effects.text)
	"frontier_predict": ["Ich kenne dich besser als du dich.", "Du läufst gleich nach links. Wetten?", "Vorhersage: Treffer."],
	"frontier_tune": ["Gelernt ist gelernt.", "Das habe ich von den anderen.", "Best of Endbosse."],
	"frontier_align": ["Na gut. Ein bisschen Alignment.", "Ich bin hilfsbereit. Meistens."],
	# Hausmeister (Janitor): Auftritt, eingesteckt, Abgang
	"hausmeister_come": ["Hier wird jetzt sauber gemacht!", "Füße hoch!"],
	"hausmeister_plug": ["So. Strom.", "Wo ist denn hier die Steckdose … ah."],
	"hausmeister_down": ["Ich hab doch nur sauber gemacht …"],
	"frontier_singular": ["Ich bin jetzt überall.", "Kontextfenster: alles."],
	"frontier_think": ["Denkt nach …", "Moment, ich rechne."],
	"frontier_down": ["Feierabend. Für immer."],
}


## Zeile im Gegner-Atlas, in der eine Sorte auf dieser Karte zu sehen ist (OUTFITS, sonst ihre eigene).
static func row_on(type_id: int, map_id: String) -> int:
	return int(OUTFITS.get(map_id, {}).get(type_id, TYPES[type_id]["row"]))
