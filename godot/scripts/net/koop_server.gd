class_name KoopServer
extends RefCounted
## Der Koop-Server: führt Räume mit einem Code aus vier Buchstaben, rechnet in jedem laufenden Raum
## die Runde (Game ohne Bildschirm, 30 Schritte je Sekunde) und schickt jedem Spieler 15-mal je Sekunde
## den Spielstand. Wer die Verbindung verliert, spielt als Autopilot weiter; sind alle weg, schließt
## der Raum. Verbindungen sind KoopLinks: als eigener Server (coop.test.wtf, hinter Caddy) nimmt er
## WebSocket-Verbindungen an (start), eingebaut beim Gastgeber (start_embedded, KoopHost) bekommt er
## sie über add_link, im Programm (LocalLink) und über Steam (SteamLink); dort gibt es nur einen Raum.
## Die Runde hält für niemanden an (Game.nonstop): Wer ein Upgrade wählt oder das Menü offen hat, den steuert solange
## der Autopilot. Jede Sekunde misst er mit ping und pong die Rundlaufzeit zu jedem Spieler und schickt die Tabelle mit.
## In Überstunden macht jeder für sich Feierabend (_clock_out); ist kein Mensch mehr in der Runde, endet sie.

const TICK := 1.0 / 30.0
const SEND_EVERY := 2
const MAX_ROOMS := 40
const MAX_PEERS := 160
## Sicht, die alle Mitspieler sicher haben (Game.seen_size), kleiner als die 640×360 des Servers
const SEEN_SIZE := Vector2(512, 320)
## So lange darf eine Figur über ihr Upgrade nachdenken, dann wählt der Autopilot (die Runde läuft derweil weiter)
const CHOICE_TIME := 25.0
## Takt der Ping-Messung und der Tabelle für die Spieler (Sekunden); höchstens so viele Messungen sind unterwegs
const PING_EVERY := 1.0
const PINGS_OPEN := 4
## Nach dem Feierabend: so lange haben alle Zeit, „Überstunden machen“ zu drücken; Überstunden gibt es nur, wenn alle
## wollen (wer geht, zählt nicht mehr mit), sonst endet die Runde wie immer
const OVERTIME_VOTE := 25.0
const HELLO_TIME := 10.0
## So lange darf eine angemeldete Verbindung in keinem Raum sein (Sekunden), dann trennt der Server sie mit Meldung (Befund von
## Codex: sonst hielte jeder mit gültigem Ticket einen der MAX_PEERS Plätze für immer). Wer nach „Verlassen“ im Menü bleibt,
## verbindet sich beim nächsten Mal von selbst neu. Nur auf dem eigenen Server: Beim Gastgeber (single_room) kommen nur Freunde
## aus der Lobby herein, und wer beim Beitritt zu spät kam, wartet ohne Raum auf das Ende der Runde.
const NO_ROOM_TIME := 300.0
const IDLE_LOBBY := 1800.0
## Pakete, die der Server je Verbindung und Durchlauf liest, der Rest bleibt für den nächsten liegen (ein Spieler schickt 30
## Eingaben je Sekunde, auch nach einem Hänger von zwei Sekunden bleibt es darunter). Liegen mehr als MAX_BACKLOG ungelesen an,
## hält die Verbindung nicht mehr Schritt und wird getrennt (Befund von Codex: Eine Paketflut hielt sonst den Takt aller Räume auf).
const MAX_PACKETS := 64
const MAX_BACKLOG := 2000
## Buchstaben für Raumcodes, ohne I und O
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ"
## Meldungen an die Browser (deutsch; der Browser übersetzt sie selbst)
const MESSAGES := ["Der Koop-Server hat Version %s. Bitte die Seite neu laden.", "Anmeldung abgelaufen. Bitte die Seite neu laden.",
	"Gerade sind alle Räume belegt.", "Raum %s gibt es nicht.", "In Raum %s läuft schon eine Runde.", "Raum %s ist voll.",
	"Raum %s wurde wegen Untätigkeit geschlossen.", "Du warst zu lange in keinem Raum, die Verbindung wurde getrennt."]


class Room:
	var code := ""
	var host := 0
	var map_id := "buero"
	## Effort, den der Gastgeber mit der Karte wählt
	var effort := Efforts.DEFAULT
	## Verbindungen in der Reihenfolge, in der sie beigetreten sind
	var members: Array[int] = []
	## Verbindung → Figur
	var heroes := {}
	var game: Game
	## Verbindung → Nummer der Figur im Spiel
	var index_of := {}
	var acks := PackedInt32Array()
	var tick := 0
	var acc := 0.0
	var idle := 0.0
	var gear_sent := ""
	var result: Dictionary = {}
	## Abstimmung über Überstunden: läuft, bis wann, wer schon will
	var voting := false
	var vote_until := 0.0
	var votes := {}
	## Wer in Überstunden schon Feierabend gemacht hat (Verbindung → true): bleibt im Raum und wartet in der Lobby, bekommt
	## aber nichts mehr von der Runde
	var done := {}


var tcp := TCPServer.new()
## Verbindung → {link, name, room, hello, born, free (seit wann in keinem Raum: clock, ab born und ab jedem Verlassen eines
## Raums), pings (Nummer → gesendet in µs), rtt (Rundlaufzeit in ms, −1: noch keine)}
var peers := {}
## Eingebaut beim Gastgeber: nur ein Raum
var single_room := false
var rooms := {}
var next_id := 1
## Geheimnis für die Tickets; leer heißt ohne Anmeldung (nur zum Entwickeln)
var secret := ""
var version := ""
var rng := RandomNumberGenerator.new()
var clock := 0.0
var ping_at := 0.0
var ping_n := 0


func start(port: int, secret_: String, bind_address: String = "127.0.0.1") -> int:
	start_embedded(secret_)
	single_room = false
	return listen(port, bind_address)


## Ohne eigenen Port, Verbindungen kommen über add_link (Gastgeber im eigenen Spiel).
func start_embedded(secret_: String = "") -> void:
	secret = secret_
	version = Changelog.current()
	single_room = true
	rng.randomize()


## Zusätzlich WebSocket-Verbindungen annehmen.
func listen(port: int, bind_address: String = "127.0.0.1") -> int:
	return tcp.listen(port, bind_address)


## Eine Verbindung aufnehmen; liefert ihre Nummer, -1 wenn es schon zu viele sind.
func add_link(link: KoopLink) -> int:
	if peers.size() >= MAX_PEERS:
		link.close()
		return -1
	peers[next_id] = {"link": link, "name": "", "room": "", "hello": false, "born": clock, "free": clock, "pings": {}, "rtt": -1.0}
	next_id += 1
	return next_id - 1


func stop() -> void:
	for id in peers:
		peers[id]["link"].close()
	for code in rooms:
		_end_game(rooms[code])
	peers.clear()
	rooms.clear()
	tcp.stop()


func poll(delta: float) -> void:
	clock += delta
	_accept()
	for id in peers.keys():
		_read(id)
	for code in rooms.keys():
		_run(rooms[code], delta)
	if clock >= ping_at:
		ping_at = clock + PING_EVERY
		_ping_all()


func _accept() -> void:
	if not tcp.is_listening():
		return
	while tcp.is_connection_available():
		var connection := tcp.take_connection()
		if peers.size() >= MAX_PEERS:
			connection.disconnect_from_host()
			continue
		var link := WebSocketLink.accept(connection)
		if link != null:
			add_link(link)


func _read(id: int) -> void:
	var peer: Dictionary = peers[id]
	var link: KoopLink = peer["link"]
	link.poll()
	if link.state == KoopLink.CLOSED:
		_leave(id)
		peers.erase(id)
		# Auch die andere Seite aufräumen (bei Steam: Sitzung schließen, Steam-ID frei für einen neuen Versuch)
		link.close()
		return
	if link.state != KoopLink.OPEN:
		if clock - float(peer["born"]) > HELLO_TIME:
			link.close()
		return
	if not peer["hello"] and clock - float(peer["born"]) > HELLO_TIME:
		link.close(4001, "Keine Anmeldung")
		return
	if not single_room and peer["hello"] and peer["room"] == "" and clock - float(peer["free"]) > NO_ROOM_TIME:
		_fail(id, "Du warst zu lange in keinem Raum, die Verbindung wurde getrennt.")
		# Die Anmeldung gilt nicht mehr: Bis die Verbindung zu ist, wird nichts mehr gelesen (der Zweig darüber hält sie ab)
		peer["hello"] = false
		link.close(4004, "Kein Raum")
		return
	if link.inbox.size() > MAX_BACKLOG:
		link.inbox.clear()
		link.close(4005, "Zu viele Nachrichten")
		return
	var budget := MAX_PACKETS
	while budget > 0 and peers.has(id):
		budget -= 1
		var packet := link.next()
		if packet.is_empty():
			break
		var data: PackedByteArray = packet[1]
		if packet[0]:
			var json := JSON.new()
			if data.size() <= 4096 and json.parse(data.get_string_from_utf8()) == OK and json.data is Dictionary:
				_message(id, json.data)
		elif data.size() == 5 and data[0] == KoopProtocol.INPUT:
			_input(id, data)


func _send(id: int, data: Dictionary) -> void:
	if peers.has(id):
		peers[id]["link"].send_text(JSON.stringify(data))


func _fail(id: int, text: String, args: Array = []) -> void:
	_send(id, {"t": "fehler", "text": text, "args": args})


func _message(id: int, data: Dictionary) -> void:
	var peer: Dictionary = peers[id]
	var kind := str(data.get("t", ""))
	if kind == "hallo" and peer["hello"]:
		# Erneut angemeldet (etwa nach Verlassen und Wiederkommen über dieselbe Verbindung): von vorn
		_leave(id)
		peer["hello"] = false
	if not peer["hello"]:
		if kind != "hallo":
			return
		# Dieselbe Version des Spiels und derselbe Stand der Nachrichten (alte Browser schicken keinen: 1)
		if str(data.get("v", "")) != version or int(data.get("p", 1)) != KoopProtocol.REVISION:
			var shown := version if str(data.get("v", "")) != version else "%s/%d" % [version, KoopProtocol.REVISION]
			_fail(id, "Der Koop-Server hat Version %s. Bitte die Seite neu laden.", [shown])
			peer["link"].close(4002, "Version")
			return
		if secret != "" and not KoopProtocol.ticket_ok(str(data.get("ticket", "")), secret, Time.get_unix_time_from_system()):
			_fail(id, "Anmeldung abgelaufen. Bitte die Seite neu laden.")
			peer["link"].close(4003, "Ticket")
			return
		peer["hello"] = true
		var name := Leaderboard.clean_name(str(data.get("name", "")))
		peer["name"] = name if name != "" else "Gast %d" % id
		_send(id, {"t": "willkommen", "id": id})
		return
	var room: Room = rooms.get(peer["room"])
	# Weiterbildung des Spielers kommt mit neu, rein und figur; gilt für seine Figur in der Runde
	if data.has("skills"):
		# Ohne Sonderfähigkeiten: Turbo gibt es online nicht
		peer["skills"] = Skills.clean(data["skills"], false)
	match kind:
		"neu":
			if room != null:
				_leave(id)
			if rooms.size() >= (1 if single_room else MAX_ROOMS):
				_fail(id, "Gerade sind alle Räume belegt.")
				return
			var made := Room.new()
			made.code = _new_code()
			made.host = id
			rooms[made.code] = made
			print("Raum %s angelegt (%d Räume)" % [made.code, rooms.size()])
			_join(id, made)
		"rein":
			var code := str(data.get("code", "")).strip_edges().to_upper()
			var target: Room = rooms.get(code)
			if target == null:
				_fail(id, "Raum %s gibt es nicht.", [code])
			elif target == room:
				# Der eigene Raum: nichts zu ändern, nur den Stand noch einmal schicken (früher verließ er ihn erst; war er allein
				# darin, ging der Raum zu, und er wurde in den geschlossenen eingetragen; Befund von Codex)
				_send_room(room)
			elif target.game != null:
				_fail(id, "In Raum %s läuft schon eine Runde.", [code])
			elif target.members.size() >= KoopProtocol.MAX_MEMBERS:
				_fail(id, "Raum %s ist voll.", [code])
			else:
				if room != null:
					_leave(id)
				_join(id, target)
		"figur":
			var hero := str(data.get("hero", ""))
			if room != null and room.game == null and Characters.get_hero(hero)["id"] == hero:
				room.heroes[id] = hero
				_send_room(room)
		"karte":
			var map := str(data.get("map", ""))
			if room != null and room.game == null and room.host == id and Maps.get_map(map)["id"] == map:
				room.map_id = map
				room.effort = Efforts.clean(data.get("effort", Efforts.DEFAULT))
				_send_room(room)
		"los":
			if room != null and room.game == null and room.host == id:
				_start(room)
		"wahl":
			if room != null and room.game != null and room.index_of.has(id):
				room.game.choose_for(room.index_of[id], int(data.get("i", -1)), int(data.get("nr", -1)))
		"wuerfeln":
			if room != null and room.game != null and room.index_of.has(id):
				room.game.reroll_for(room.index_of[id], int(data.get("nr", -1)))
		"menue":
			# Menü auf (Esc): solange steuert der Autopilot, die Runde läuft weiter
			if room != null and room.game != null and room.index_of.has(id):
				room.game.set_away(room.index_of[id], bool(data.get("auf", false)))
		"pong":
			_pong(id, int(data.get("n", -1)))
		"feierabend":
			if room != null and room.game != null and room.index_of.has(id) and room.game.in_overtime() \
					and room.game.state == Game.State.RUNNING:
				_clock_out(room, id)
		"ueberstunden":
			if room != null and room.voting:
				_vote(room, id, bool(data.get("ja", false)))
		"raus":
			_leave(id)


func _input(id: int, packet: PackedByteArray) -> void:
	var room: Room = rooms.get(peers[id]["room"])
	if room == null or room.game == null or not room.index_of.has(id):
		return
	var index: int = room.index_of[id]
	var read := KoopProtocol.read_input(packet)
	if KoopProtocol.seq_after(read[0], room.acks[index]) or room.acks[index] == 0:
		room.acks[index] = read[0]
		room.game.inputs[index] = read[1]


func _new_code() -> String:
	while true:
		var code := ""
		for k in 4:
			code += LETTERS[rng.randi_range(0, LETTERS.length() - 1)]
		if not rooms.has(code):
			return code
	return ""


func _join(id: int, room: Room) -> void:
	room.members.append(id)
	# Neue bekommen eine Figur, die noch keiner hat
	var taken := room.heroes.values()
	for hero in Characters.playable():
		if not hero["id"] in taken:
			room.heroes[id] = hero["id"]
			break
	if not room.heroes.has(id):
		room.heroes[id] = "marius"
	peers[id]["room"] = room.code
	room.idle = 0.0
	_send_room(room)


func _leave(id: int) -> void:
	if not peers.has(id):
		return
	var code: String = peers[id]["room"]
	var room: Room = rooms.get(code)
	peers[id]["room"] = ""
	# Die Zeit ohne Raum beginnt erst mit dem Verlassen eines Raums: Wer ohne Raum „raus“ oder erneut „hallo“ schickt, setzt
	# sie nicht zurück (Befund von Codex)
	if code != "":
		peers[id]["free"] = clock
	if room == null:
		return
	room.members.erase(id)
	room.heroes.erase(id)
	room.done.erase(id)
	if room.game != null and room.index_of.has(id):
		# Die Figur spielt als Autopilot weiter
		var index: int = room.index_of[id]
		room.game.bots[index] = AutoPilot.new(room.game, index)
		room.game.inputs.erase(index)
		room.game.set_away(index, false)
		room.index_of.erase(id)
	if room.members.is_empty():
		_end_game(room)
		rooms.erase(room.code)
		print("Raum %s geschlossen (%d Räume)" % [room.code, rooms.size()])
		return
	# Die anderen haben schon Feierabend gemacht und warten: ohne Menschen keine Runde
	if room.game != null and room.index_of.is_empty() and not room.voting:
		_end_game(room)
	if room.host == id:
		room.host = room.members[0]
	_send_room(room)


func _send_room(room: Room) -> void:
	var members: Array = []
	for member in room.members:
		members.append({"id": member, "name": peers[member]["name"], "hero": room.heroes.get(member, "marius")})
	var data := {"t": "raum", "code": room.code, "host": room.host, "map": room.map_id, "effort": room.effort,
		"state": "spiel" if room.game != null else "lobby", "members": members}
	for member in room.members:
		_send(member, data)


func _start(room: Room) -> void:
	var heroes: Array = []
	room.index_of.clear()
	for k in room.members.size():
		heroes.append(room.heroes.get(room.members[k], "marius"))
		room.index_of[room.members[k]] = k
	var seed_value := rng.randi() & 0x7fffffff
	var game := Game.new(seed_value, false, heroes, room.map_id, room.effort)
	# Die Clients sehen je nach Fenster weniger als 640×360 (iPad quer etwa 512×345, 4:3 etwa 533×400):
	# Fähigkeiten beginnen nur dort, wo alle die Ankündigung sehen
	game.seen_size = SEEN_SIZE
	# Aufstiege halten die Runde nicht an: jeder wählt für sich, solange steuert der Autopilot
	game.nonstop = true
	game.choice_time = CHOICE_TIME
	# Jede Figur mit dem Upskilling ihres Spielers, auch mit seinen beschafften Waffen (eigener Pool je Figur)
	for member in room.members:
		game.skills.append(peers[member].get("skills", {}))
	game.set_arsenal("beschafft")
	game.recorder = KoopRecorder.new()
	game.build()
	game.level_offered.connect(_on_offer.bind(room))
	game.offer_closed.connect(_on_offer_closed.bind(room))
	game.chest_opened.connect(_on_chest.bind(room))
	game.ended.connect(_on_end.bind(room))
	room.game = game
	room.acks = PackedInt32Array()
	room.acks.resize(heroes.size())
	room.tick = 0
	room.acc = 0.0
	room.gear_sent = ""
	room.result = {}
	print("Raum %s: Runde auf %s (Effort %s) mit %s" % [room.code, room.map_id, room.effort, ", ".join(heroes)])
	for member in room.members:
		_send(member, {"t": "start", "seed": seed_value, "map": room.map_id, "effort": room.effort, "heroes": heroes,
			"skills": game.skills, "you": room.index_of[member], "code": room.code})
	_send_room(room)


func _run(room: Room, delta: float) -> void:
	if room.game == null:
		room.idle += delta
		if room.idle > IDLE_LOBBY:
			for member in room.members.duplicate():
				_fail(member, "Raum %s wurde wegen Untätigkeit geschlossen.", [room.code])
				_leave(member)
		return
	if room.voting:
		_run_vote(room)
		return
	var game := room.game
	room.acc = minf(room.acc + delta, TICK * 6.0)
	while room.acc >= TICK and room.game != null:
		room.acc -= TICK
		Sfx.recorder = game.recorder
		if game.state == Game.State.RUNNING:
			game.step(TICK)
		Sfx.recorder = null
		room.tick += 1
		if room.tick % SEND_EVERY == 0 or game.state == Game.State.OVER:
			_send_state(room)
		if game.state == Game.State.OVER:
			for member in room.members:
				if not room.done.has(member):
					_send(member, {"t": "ende", "result": room.result})
			if _offer_overtime(room):
				return
			_end_game(room)
			_send_room(room)


func _send_state(room: Room) -> void:
	var game := room.game
	var gear := _gear(game)
	# Wer schon Feierabend gemacht hat, bekommt nichts mehr von der Runde
	var playing := room.members.filter(func(member: int) -> bool: return not room.done.has(member))
	if gear != room.gear_sent:
		room.gear_sent = gear
		var data := {"t": "ausruestung", "gear": JSON.parse_string(gear)}
		for member in playing:
			_send(member, data)
	for message in game.recorder.messages:
		for member in playing:
			_send(member, message)
	var snapshot := KoopSnapshot.encode(game, room.acks, room.tick)
	for member in playing:
		if peers.has(member):
			peers[member]["link"].send_bytes(snapshot)
	game.recorder.clear()


## Ausrüstung aller Figuren als JSON: je Figur Waffen [Kennung, Stufe, entwickelt], Gegenstände und Extras.
static func _gear(game: Game) -> String:
	var all: Array = []
	for figure in game.players:
		var weapons: Array = []
		for weapon in figure.inventory.weapons:
			if weapon is Fusion:
				var parts: Array = (weapon as Fusion).parts.map(func(part: Weapon) -> Array: return [part.id, part.level, part.evolved])
				weapons.append([weapon.id, 1, false, parts])
			else:
				weapons.append([weapon.id, weapon.level, weapon.evolved])
		all.append({"weapons": weapons, "passives": figure.inventory.passives, "extras": figure.extras})
	return JSON.stringify(all)


func _member_for(room: Room, index: int) -> int:
	for member in room.index_of:
		if room.index_of[member] == index:
			return member
	return -1


static func _plain(options: Array) -> Array:
	var out: Array = []
	for option in options:
		var plain := {"type": option["type"], "id": option["id"], "level": option["level"]}
		# Singularität: halluziniertes Angebot (Inventory._dream), der Browser beschreibt es selbst
		if option.get("dream", false):
			plain["dream"] = true
		out.append(plain)
	return out


## Angebot an den Spieler der Figur: Stufe, Karten, Neuwürfeln, Nummer und wie lange er noch hat.
func _on_offer(who: Player, offer: Array, rerolls: int, room: Room) -> void:
	var member := _member_for(room, who.index)
	if member < 0:
		return
	_send(member, {"t": "angebot", "level": room.game.offer_level(who.index), "choices": _plain(offer),
		"rerolls": rerolls, "nr": room.game.offer_ids[who.index], "zeit": room.game.offer_left(who.index)})


## Angebot erledigt: Das Fenster beim Spieler geht zu (hat der Autopilot gewählt, steht dort, was er nahm).
func _on_offer_closed(who: Player, id: int, option: Dictionary, auto: bool, room: Room) -> void:
	var member := _member_for(room, who.index)
	if member >= 0:
		var plain: Dictionary = _plain([option])[0] if not option.is_empty() else {}
		_send(member, {"t": "gewaehlt", "nr": id, "auto": auto, "option": plain})


## Koffer offen: Inhalt (aus dem gemeinsamen Zufall des Servers) und Stufe des Jackpots an den Spieler, der ihn hat; den
## Ton des Jackpots hören alle (Game.open_chest, aufgezeichnet).
func _on_chest(who: Player, rewards: Array, jackpot: int, room: Room) -> void:
	var member := _member_for(room, who.index)
	if member >= 0:
		_send(member, {"t": "koffer", "rewards": _plain(rewards), "jackpot": jackpot})


func _on_end(result: Dictionary, room: Room) -> void:
	room.result = result


func _end_game(room: Room) -> void:
	room.voting = false
	room.done.clear()
	if room.game != null:
		room.game.free()
		room.game = null
	room.index_of.clear()
	room.idle = 0.0


# ---------------------------------------------------------------------------
# Überstunden: nach dem Feierabend stimmen alle ab

## Bietet die Runde nach ihrem Ende Überstunden an (Game.overtime_offered), wartet der Raum auf die Abstimmung, statt
## die Runde zu beenden. true, solange abgestimmt wird.
func _offer_overtime(room: Room) -> bool:
	if not bool(room.result.get("overtime_offer", false)) or room.members.is_empty():
		return false
	room.voting = true
	room.vote_until = clock + OVERTIME_VOTE
	room.votes = {}
	return true


func _vote(room: Room, id: int, wanted: bool) -> void:
	if not wanted:
		_overtime_decided(room, false)
		return
	room.votes[id] = true
	var yes := room.members.filter(func(member: int) -> bool: return room.votes.has(member)).size()
	for member in room.members:
		_send(member, {"t": "ueberstunden", "stand": "warten", "dafuer": yes, "von": room.members.size()})


## Während der Abstimmung: Alle dafür, dann Überstunden; Zeit um, dann endet die Runde wie sonst.
func _run_vote(room: Room) -> void:
	var yes := room.members.filter(func(member: int) -> bool: return room.votes.has(member)).size()
	if not room.members.is_empty() and yes >= room.members.size():
		_overtime_decided(room, true)
	elif clock > room.vote_until:
		_overtime_decided(room, false)


func _overtime_decided(room: Room, started: bool) -> void:
	room.voting = false
	if started and room.game != null:
		print("Raum %s: Überstunden" % room.code)
		room.game.start_overtime()
		# Mit dem Stand um 17 Uhr kann der Browser die Überstunden verbuchen, falls die Verbindung abreißt
		for member in room.members:
			_send(member, {"t": "ueberstunden", "stand": "start", "closing": room.game.closing})
		room.acc = 0.0
		# Das Fenster am Ende hat offene Angebote verdeckt: noch einmal schicken
		for figure in room.game.players:
			if room.game.choosing(figure.index):
				_on_offer(figure, room.game.offers[figure.index], figure.rerolls, room)
		return
	for member in room.members:
		_send(member, {"t": "ueberstunden", "stand": "aus"})
	_end_game(room)
	_send_room(room)


## Überstunden: Feierabend für einen Spieler. Er bekommt sein Ergebnis bis jetzt (ende nur an ihn; der Browser verbucht
## die Überstunden wie am Ende der Runde), seine Figur spielt als Autopilot weiter (die Gegner sind auf so viele Figuren
## ausgelegt, die anderen sollen nicht plötzlich allein dastehen), er selbst bleibt im Raum und wartet in der Lobby.
## Ist danach kein Mensch mehr in der Runde, endet sie, und alle sind zurück in der Lobby.
func _clock_out(room: Room, id: int) -> void:
	var index: int = room.index_of[id]
	var result := room.game.summary()
	result["clocked_out"] = true
	# Für die Rundenstatistik: Seine Überstunden endeten mit Feierabend, auch wenn die Runde weiterläuft
	result["overtime_end"] = "feierabend"
	_send(id, {"t": "ende", "result": result})
	room.done[id] = true
	room.index_of.erase(id)
	room.game.bots[index] = AutoPilot.new(room.game, index)
	room.game.inputs.erase(index)
	room.game.set_away(index, false)
	print("Raum %s: %s macht Feierabend" % [room.code, peers[id]["name"]])
	if room.index_of.is_empty():
		_end_game(room)
	_send_room(room)


# ---------------------------------------------------------------------------
# Ping: Rundlaufzeit je Spieler, langsamer Takt

## Jedem Spieler in einem Raum ping mit laufender Nummer und der Tabelle seines Raums schicken.
func _ping_all() -> void:
	ping_n += 1
	var now := Time.get_ticks_usec()
	for code in rooms:
		var room: Room = rooms[code]
		var data := {"t": "ping", "n": ping_n, "alle": _ping_table(room)}
		for member in room.members:
			var pings: Dictionary = peers[member]["pings"]
			pings[ping_n] = now
			if pings.size() > PINGS_OPEN:
				pings.erase(pings.keys().min())
			_send(member, data)


## Antwort auf ping n: Rundlaufzeit, geglättet (sonst springt die Anzeige mit jedem Ausreißer).
func _pong(id: int, n: int) -> void:
	var peer: Dictionary = peers[id]
	var pings: Dictionary = peer["pings"]
	if not pings.has(n):
		return
	var ms := (Time.get_ticks_usec() - int(pings[n])) / 1000.0
	pings.erase(n)
	var rtt := float(peer["rtt"])
	peer["rtt"] = ms if rtt < 0.0 else lerpf(rtt, ms, 0.3)


## Rundlaufzeit eines Spielers in ms, −1 ohne Messung.
func ping_of(id: int) -> int:
	return roundi(float(peers[id]["rtt"])) if peers.has(id) else -1


## Tabelle für die Spieler: in der Runde je Figur (wer gegangen ist, als Autopilot), in der Lobby je Mitglied.
func _ping_table(room: Room) -> Array:
	var table: Array = []
	if room.game != null:
		for k in room.game.players.size():
			var member := _member_for(room, k)
			table.append(_ping_entry(member, k) if member >= 0 else {"i": k, "ms": -1, "bot": true})
	else:
		for k in room.members.size():
			table.append(_ping_entry(room.members[k], k))
	return table


func _ping_entry(member: int, index: int) -> Dictionary:
	var entry := {"i": index, "id": member, "name": peers[member]["name"], "ms": ping_of(member)}
	# Über Steam weiß Steam selbst, wie schnell die Verbindung ist (Networking Messages)
	var steam: Dictionary = peers[member]["link"].quality()
	if not steam.is_empty():
		entry["steam"] = int(steam["ms"])
	return entry
