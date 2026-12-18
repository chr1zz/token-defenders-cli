class_name KoopProtocol
## Was zwischen Browser und Koop-Server hin und her geht. Seltenes als JSON-Text mit dem Feld „t“,
## Häufiges binär: der Spielstand vom Server (KoopSnapshot) und die Laufrichtung vom Browser.
##
## Browser → Server: hallo {v, p, name, ticket}, neu {skills}, rein {code, skills}, figur {hero, skills},
## karte {map} (nur Gastgeber), los {} (nur Gastgeber), wahl {i, nr}, wuerfeln {nr}, menue {auf}, pong {n},
## ueberstunden {ja}, feierabend {}, raus {}; binär INPUT.
## skills ist die Weiterbildung des Spielers (Kennung → Stufe, auch die beschafften Waffen „waffe_<Waffe>“), der
## Server prüft sie mit Skills.clean.
## Server → Browser: willkommen {id}, raum {code, host, map, state, members}, fehler {text, args},
## start {seed, map, heroes, skills, you}, ausruestung {gear}, angebot {level, choices, rerolls, nr, zeit},
## gewaehlt {nr, auto, option}, koffer {rewards, jackpot}, ansage {text, args}, spruch {slot, text, force},
## text {x, y, text, farbe}, blitz {farbe}, ping {n, alle}, ueberstunden {stand, dafuer, von, closing},
## ende {result}; binär der Spielstand.
##
## Aufstiege halten die Runde nicht an (Game.nonstop): Jeder bekommt sein angebot mit Nummer nr und den Sekunden, bis
## der Autopilot wählt (zeit); wahl und wuerfeln nennen die Nummer, damit nichts auf ein neueres Angebot fällt.
## gewaehlt schließt das Fenster (auto: der Autopilot hat gewählt; option leer: überholt, ein neues kommt). menue meldet
## das Menü (Esc) auf oder zu, solange steuert der Autopilot. Jede Sekunde ping mit laufender Nummer und der Tabelle des
## Raums (alle: je Spieler i, id, name, ms, auf Steam steam, ohne Spieler bot); der Browser antwortet sofort mit pong,
## daraus misst der Server die Rundlaufzeit. In Überstunden macht jeder mit feierabend für sich Schluss: ende (mit
## clocked_out) nur an ihn, seine Figur spielt als Autopilot weiter, er wartet im Raum; closing beim Start der
## Überstunden ist der Stand am Feierabend (Game.closing; time ist auf Ebene 1 17 Uhr, ab Ebene 2 der Fall des
## Pflichttermins samt Feierabendrunde), damit verbucht der Browser, falls die Verbindung abreißt; mit den
## Zählern und Bossen darin (auch im closing von ende) zählt er am Ende nur, was seit 17 Uhr zur Statistik dazukam. Das
## Ergebnis in ende nach Überstunden sagt mit overtime_end, wie sie endeten (tod: alle am Boden, feierabend: mit
## clocked_out), für die Rundenstatistik.

## Stand der Nachrichten, steigt mit jeder Änderung daran: Der Server lässt nur Browser mit derselben Version des Spiels
## und demselben Stand herein. 2: Aufstiege ohne Anhalten, menue, ping und pong, feierabend. 3: Zonen mit Art
## (Kapitalabruf der Private-Equity-Partner). 4: closing mit counters und downed (Statistik der Überstunden), ende mit
## overtime_end (Rundenstatistik der Überstunden). 5: Bosse mit Phasen, Pflichttermin und Kartenregeln im Spielstand
## (Kartenbaum, Ebene 2). 6: Cloud-Campus: Fäden mit Art, Orchestratoren, Subagents, Abos und der Hyperscaler im Spielstand,
## kleine Balken für Replikate und Anker. 7: Hyperscaler mit Primärinstanz, Region, Ausfall und Ankern im Spielstand.
## 8: Mining-Halle: Hitze je Figur (Kartenregel), Bauten der Miner, NFTs und Rug Pulls am Boden. 9: Krypto-Wal (Körper,
## Zyklus, gemeinsames Leben, Kurslinien, Teppiche, Kisten) und CEO in Leather Jacket (Jacke, Scheinwerfer, Würfe).
## 10: Steueroase: Ruhe der Flut nach der Feierabendrunde (Kartenregel), Bahnen der Jetskis, Schilde der Steuerberater
## als Fäden. 11: Steueroase, Teil 2: die Holding (Briefkästen, Geldsack, Geldwäsche, Betriebsprüfung, Schachteln,
## Teleportziele), Kontoauszüge als Geschosse, der Yacht-Investor (Yacht, Korken). 12: John: Bewertung der Risikomatrix je
## Figur (Takt, Felder, Ankündigung) am Ende des Spielstands. 13: Koffer-Jackpot: koffer mit der Stufe (jackpot, 0 bis 2),
## neue Töne jackpot3 und jackpot5. 14: Phishing-Mail (Domir): Bit 64 im Verhalten eines Gegners heißt kompromittiert
## (Enemies.act_code, Haken über dem Kopf), Nachricht „wurm“ mit den Sprüngen von Zero Day.
## 15: Metaverse: Paketverlust (Kartenregel glitch), Hype je Gegner (Bit 128), Avatar-CEO mit Folien, Ebene und Wänden
## des Reality Shift, Kopie und Absturz.
## 16: Mauern (Walls, alle vier Karten der Ebene 1, Praktikantenraum am Fundort): Das Abbild baut sie aus Karte und Seed
## selbst (nichts Neues im Spielstand), sagt die eigene Figur aber mit ihnen voraus; ein älteres Abbild ohne Mauern liefe
## durch sie hindurch. „Raum gebucht“ (RoomBooking): Nachricht „gebucht“ (Färbung des Raums mit Restsekunden) und Ansagen
## mit „an“ (nur für das Gerät dieser Figur). Beides kam nach 17 dazu, als noch keine der beiden Nummern veröffentlicht war.
## 17: Praktikanten: der Kreis um den Praktikanten draußen (Zeit darin, wer darin steht) und wer schon mitläuft, am Ende des
## Spielstands; Ansagen „Bleib %d Sekunden im Kreis!“ und „Praktikant dabei: %s (%s)!“. Wo er sitzt, würfelt das Abbild
## selbst (InternSpot.place).
## 18: Fusions-Fund (Merge-Request): ob er noch liegt, ob das „?“ gezeigt wird und wer einen gemerkt hat, am Ende des
## Spielstands; wo er liegt, würfelt das Abbild selbst (MergeSpot.place). Die Fusion, die er bewirkt, kommt mit der Ausrüstung
## (Teile unfertiger Fusionen wachsen weiter) und einer Ansage („Verschmolzen: %s!“, „Merge-Request eingesammelt: …“).
## 19: Handelssaal: Kartenregel markt (Index und Pfeil, MarketRule.encode), die Flut mit achteckigen Pits (TideRule.octagon,
## aus der Karte), neue Sorten Daytrader und Algo-Bot, die Briefkastenfirma als Altlast mit eigenen Briefkästen.
## 21: Endbosse des Orts (Enemies.crown): Bit 128 im Verhaltensbyte (großes Bild und Körper aus EnemyTypes „finale“),
## Nachrichten „auftritt“ und „abgang“ (BossShow: Banner, Blitz, Token-Regen im Browser).
## 22: Singularität: Kartenregel temperatur (TemperatureRule.encode), Bit 7 der Gegnersorte mit Zusatzbyte (halluziniert,
## Erinnerung, Stil des Agenten; Enemies.replicate), halluzinierte Tokens (Pickups.FAKE), halluzinierte Angebote („dream“).
## 23: Frontier-Modell (Endboss der Singularität): Plätze, Vorhersage, Fine-Tuning, Verbündete, Ring, Nachdenken und Wellen
## am Ende der Bosse im Spielstand (Frontier.encode), neue Sorte FRONTIER.
## 24: Singularität, Teil 3: der Hausmeister (Plätze, Steckdose, eingesteckt; Janitor.encode) am Ende der Bosse, neue Sorte
## HAUSMEISTER.
## 25: Zweig ilse-ben-rosa (Ilse, Ben, Rosa spielbar, einmal für den ganzen Zweig): neue Waffen und Figuren, die Gäste
## mit dem Abbild rechnen (Daily Stand-up: Kreise nur fürs Auge, der Server zieht und trifft); am Ende des Spielstands die
## Saugroboter (Lage und Richtung je Roboter, KoopSnapshot._encode_robots), danach der Hype-Train (Henno: Waggons, Hype,
## Raid; KoopSnapshot._encode_trains).
## 26: Zweig figuren-yjm (Yusuf, Jannik, Malte spielbar, einmal für den ganzen Zweig): im Zusatzbyte der Gegner Bit 64
## eingefroren (Stechuhr) und Bit 128 abgeworben (Abwerben; Bit 7 der Sorte zeigt das Zusatzbyte an). Die Toner-Spur legen
## Gäste aus der Lage der Figur selbst.
## 27: Abwerben: am Ende des Spielstands die belegten Plätze je Jannik (KoopSnapshot._encode_recruiters), damit Gäste
## Karten zu denselben Zielen werfen wie der Server.
## 28: Zweig figuren-ogm (Okan, Greta, Mia spielbar, einmal für den ganzen Zweig): am Ende des Spielstands der Feueralarm
## (Greta: Zahl der Alarme, Vorwarnung, Ursprung, Ringe, Reichweite, Sammelplätze; KoopSnapshot._encode_alarms). Server
## mit Stand 27 kennen Okan, Greta und Mia nicht. Sprinkler und Stressbälle rechnen Gäste fürs Auge selbst.
## 29: Review PR #68: Schwarm und Kreis (F_SWARM, F_RING) im Zusatzbyte der Gegner (Bit 4 und 8, außer beim Agenten),
## damit Gäste Visitenkarten zu denselben Zielen werfen wie der Server (Enemies.can_turn).
## 30: Rack 42 (docs/konzept-rack-42.md): am Ende des Spielstands nach dem Merge-Request Tür, „?“, drinnen, Abschnitt,
## Leben des Servers, Uhr, nächster Schacht, Warten auf der Tür und wer Rechenzeit hat (KoopSnapshot._encode_rack); neue
## Sorte SABOTEUR. Wo die Tür steht, würfelt das Abbild selbst (RackSpot.place).
## 31: Codex-Review PR #79: Rack 42 mit Hinweis an der Tür (Bits 3 und 4), Restzeit im Raum (ein Byte nach Rechenzeit),
## 32: dazu Beginn und Ende der Verteidigung (je u16, ganze Sekunden + 1).
## 33: Codex volle Runde Rack 42 (16.12.2026): Feueralarm ohne Ringe und Sammelplätze, die jenseits der Tür liegen (nicht in
## 16 Bit relativ zur Mitte, KoopSnapshot._fits); Aufbau gleich, nur weniger Einträge.
const REVISION := 33
const PORT := 9101
## Adresse des Koop-Servers; zum Ausprobieren ?koop=ws://127.0.0.1:9101 an die Adresse des Spiels hängen
const URL := "wss://coop.test.wtf/tokendefenders/"
const INPUT := 2
const MAX_MEMBERS := 4
## Gültigkeit eines Tickets in Sekunden (stellt koop_ticket.php aus)
const TICKET_TIME := 600


## Laufrichtung als 5 Byte: Art, Nummer der Eingabe, x und y.
static func input_packet(seq: int, direction: Vector2) -> PackedByteArray:
	var packet := PackedByteArray()
	packet.resize(5)
	packet.encode_u8(0, INPUT)
	packet.encode_u16(1, seq & 0xffff)
	packet.encode_s8(3, clampi(roundi(direction.x * 127.0), -127, 127))
	packet.encode_s8(4, clampi(roundi(direction.y * 127.0), -127, 127))
	return packet


static func read_input(packet: PackedByteArray) -> Array:
	return [packet.decode_u16(1), Vector2(packet.decode_s8(3) / 127.0, packet.decode_s8(4) / 127.0).limit_length(1.0)]


## Ticket „Ablauf:Zufall.Signatur“, signiert mit HMAC-SHA256 und dem gemeinsamen Geheimnis.
static func ticket_ok(ticket: String, secret: String, now: float) -> bool:
	var parts := ticket.split(".")
	if parts.size() != 2 or secret == "":
		return false
	var expected := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, secret.to_utf8_buffer(), parts[0].to_utf8_buffer())
	if not same_bytes(expected.hex_encode().to_ascii_buffer(), parts[1].to_ascii_buffer()):
		return false
	return int(parts[0].get_slice(":", 0)) >= int(now)


## Gleich lang und gleich, ohne beim ersten Unterschied abzubrechen (die Signatur soll sich nicht Stelle für Stelle
## über die Antwortzeit erraten lassen): alle Stellen per XOR aufsummiert.
static func same_bytes(a: PackedByteArray, b: PackedByteArray) -> bool:
	if a.size() != b.size():
		return false
	var diff := 0
	for k in a.size():
		diff |= a[k] ^ b[k]
	return diff == 0


## Ein Ticket ausstellen wie koop_ticket.php (für Tests).
static func make_ticket(secret: String, now: float) -> String:
	var payload := "%d:%08x" % [int(now) + TICKET_TIME, randi()]
	return payload + "." + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, secret.to_utf8_buffer(), payload.to_utf8_buffer()).hex_encode()


## Neuere Eingabe? Zähler laufen nach 65535 wieder bei 0 los.
static func seq_after(a: int, b: int) -> bool:
	return ((a - b) & 0xffff) > 0 and ((a - b) & 0xffff) < 0x8000
