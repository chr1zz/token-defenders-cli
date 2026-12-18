class_name KoopClient
extends Node
## Die Verbindung eines Spielers zum Koop-Server: im Browser holt sie ein Ticket von koop_ticket.php
## (hinter der Passwortseite) und verbindet per WebSocket; unter Steam bekommt sie die Verbindung zum
## Gastgeber (open_link: LocalLink beim Gastgeber selbst, SteamLink bei Freunden). Dann meldet sie sich
## an, führt durch Raum und Lobby und spielt das Abbild der Runde:
## frame() übernimmt den neuesten Spielstand, rechnet die eigene Figur voraus (und nach dem Abgleich
## mit dem Server die noch offenen Eingaben erneut), lässt Mitspieler, Gegner und Tokens gleiten und
## Waffen nur fürs Auge laufen. Die Runde hält online nie an: Solange der Spieler ein Upgrade wählt oder das Menü
## offen hat, steuert auf dem Server der Autopilot, und die eigene Figur gleitet wie die Mitspieler. Für das Tab-Fenster
## (NetPanel) hält sie die Ping-Tabelle vom Server und zählt die ankommenden Spielstände.

signal welcomed
signal room_changed(room: Dictionary)
signal failed(text: String)
signal started(info: Dictionary)
signal closed
## Die Runde ist für diesen Spieler zu Ende (auch nach eigenem Feierabend in Überstunden), mit dem Ergebnis vom Server
signal round_over(result: Dictionary)

## Weiter als so viele Pixel springt eine Figur im Abbild, statt zu gleiten (Tor von Rack 42)
const JUMP := 2000.0
const INPUT_EVERY := 1.0 / 30.0
## So lange auf „willkommen“ warten, dann aufgeben (etwa wenn beim Gastgeber kein Server mehr läuft)
const WELCOME_MS := 15000

var link: KoopLink
var http: HTTPRequest
## Die Anfrage nach dem Ticket läuft (nur im Browser). leave und close brechen sie ab; ihre Antwort öffnet dann nichts mehr.
var _asking := false
var url := KoopProtocol.URL
var player_name := ""
var ticket := ""
var id := 0
var room := {}
var greeted := false
var hello_sent := false
var hello_at := 0
## Nummer des zuletzt angekommenen Spielstands: Über Steam kann ein älterer nach einem neueren kommen
var last_tick := -1
var open := false
var game: Game
## Neuester Spielstand, noch nicht übernommen
var latest := PackedByteArray()
var mark := 0
var seq := 0
var send_timer := 0.0
## Eigene Eingaben seit dem letzten bestätigten Stand: [Nummer, Richtung, Zeit]
var pending: Array = []
## Mitspieler: Nummer → Lage laut Server
var others := {}
## Offenes Angebot: {nr, level, choices (beschrieben), rerolls, until (Zeitpunkt in ms, dann wählt der Autopilot)};
## leer, wenn keins offen ist oder die Wahl schon unterwegs ist
var offer := {}
## Menü (Esc) offen, wie zuletzt dem Server gemeldet
var menu_open := false
## Die eigene Figur steuert gerade der Autopilot auf dem Server (Wählen, Menü): keine Vorausrechnung, sie gleitet zu
## own_target wie die Mitspieler
var steered := false
var own_target := Vector2.ZERO
## Für das Tab-Fenster: Tabelle vom Server (je Spieler i, id, name, ms, auf Steam steam, ohne Spieler bot) und wann
## (ms) in der letzten Sekunde Spielstände ankamen
var table: Array = []
var arrivals := PackedInt64Array()
var last_arrival := -1


func _ready() -> void:
	http = HTTPRequest.new()
	http.timeout = 15.0
	add_child(http)
	http.request_completed.connect(_on_ticket)


## Verbinden: im Browser erst ein Ticket holen; ?koop=ws://… an der Adresse des Spiels wählt einen
## anderen Server (dann ohne Ticket, zum Ausprobieren).
func start(name: String) -> void:
	player_name = name
	greeted = false
	var dev := ""
	if OS.has_feature("web"):
		dev = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('koop') || ''", true))
	if dev != "":
		url = dev
		_open("")
	elif OS.has_feature("web"):
		var ticket_url: Variant = JavaScriptBridge.eval("new URL('koop_ticket.php', location.href).href", true)
		if http.request(str(ticket_url)) != OK:
			failed.emit(Lang.t("Koop-Server nicht erreichbar."))
		else:
			_asking = true
	else:
		_open("")


## Für Tests: direkt mit Adresse und Ticket.
func start_direct(address: String, name: String, ticket_: String = "") -> void:
	url = address
	player_name = name
	greeted = false
	_open(ticket_)


func _on_ticket(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	# Inzwischen abgebrochen (Zurück im Menü, Raum verlassen): nichts mehr öffnen, sonst käme der Spieler doch noch in eine
	# Lobby, die er nicht mehr wollte (Befund von Codex)
	if not _asking:
		return
	_asking = false
	var json := JSON.new()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and json.parse(body.get_string_from_utf8()) == OK \
			and json.data is Dictionary and json.data.has("ticket"):
		_open(str(json.data["ticket"]))
	else:
		failed.emit(Lang.t("Koop-Server nicht erreichbar."))


func _open(ticket_: String) -> void:
	ticket = ticket_
	hello_sent = false
	last_tick = -1
	_reset_round()
	link = WebSocketLink.connect_to(url)
	if link == null:
		failed.emit(Lang.t("Koop-Server nicht erreichbar."))
		return
	open = true


## Mit einer fertigen Verbindung zum Gastgeber (Steam, oder im eigenen Programm beim Gastgeber).
func open_link(link_: KoopLink, name: String) -> void:
	if open:
		close()
	player_name = name
	ticket = ""
	greeted = false
	hello_sent = false
	last_tick = -1
	_reset_round()
	link = link_
	open = true


## Eine laufende Anfrage nach dem Ticket abbrechen.
func _cancel_ticket() -> void:
	_asking = false
	if http != null:
		http.cancel_request()


func close() -> void:
	_cancel_ticket()
	if open and link != null:
		link.close()
	open = false
	greeted = false
	room = {}
	game = null
	_reset_round()


## Was zu einer Runde gehört (Angebot, Menü, Autopilot, Messwerte) zurücksetzen.
func _reset_round() -> void:
	offer = {}
	menu_open = false
	steered = false
	table = []
	arrivals.clear()
	last_arrival = -1


func connected() -> bool:
	return open and greeted


func _process(_delta: float) -> void:
	poll()


## Socket abfragen; Text gleich verarbeiten, vom Spielstand nur den neuesten aufheben.
func poll() -> void:
	if not open:
		return
	link.poll()
	if link.state == KoopLink.OPEN and not hello_sent:
		hello_sent = true
		hello_at = Time.get_ticks_msec()
		_send({"t": "hallo", "v": Changelog.current(), "p": KoopProtocol.REVISION, "name": player_name, "ticket": ticket})
	if hello_sent and not greeted and Time.get_ticks_msec() - hello_at > WELCOME_MS:
		failed.emit(Lang.t("Keine Antwort vom Gastgeber oder vom Koop-Server."))
		close()
		closed.emit()
		return
	if link.state == KoopLink.CLOSED:
		open = false
		greeted = false
		id = 0
		closed.emit()
		return
	while open:
		var packet := link.next()
		if packet.is_empty():
			break
		var data: PackedByteArray = packet[1]
		if packet[0]:
			var json := JSON.new()
			if json.parse(data.get_string_from_utf8()) == OK and json.data is Dictionary:
				_message(json.data)
		elif data.size() > 0 and data[0] == KoopSnapshot.TYPE:
			_note_arrival()
			var tick := KoopSnapshot.tick_of(data)
			if tick > last_tick:
				last_tick = tick
				latest = data


func _send(data: Dictionary) -> void:
	if open and link.state == KoopLink.OPEN:
		link.send_text(JSON.stringify(data))


func create_room() -> void:
	_send({"t": "neu", "skills": Profile.active_skills()})


func join_room(code: String) -> void:
	_send({"t": "rein", "code": code, "skills": Profile.active_skills()})


func choose_hero(hero: String) -> void:
	_send({"t": "figur", "hero": hero, "skills": Profile.active_skills()})


## Karte und Effort wählt der Gastgeber zusammen.
func choose_map(map: String, effort: String = Efforts.DEFAULT) -> void:
	_send({"t": "karte", "map": map, "effort": effort})


func start_game() -> void:
	_send({"t": "los"})


func leave() -> void:
	_cancel_ticket()
	_send({"t": "raus"})
	room = {}
	game = null


## Wahl aus dem offenen Angebot (mit seiner Nummer, damit sie nicht auf ein neueres fällt).
func send_choice(index: int) -> void:
	_send({"t": "wahl", "i": index, "nr": int(offer.get("nr", -1))})
	offer = {}


func send_reroll() -> void:
	_send({"t": "wuerfeln", "nr": int(offer.get("nr", -1))})


## Menü (Esc) auf oder zu dem Server melden, wenn es sich geändert hat (gleich, auf welchem Weg es auf- oder zuging);
## solange es offen ist, steuert dort der Autopilot die eigene Figur.
func sync_menu() -> void:
	var now_open := game != null and game.hud != null and game.hud.pause_panel.visible and game.state == Game.State.RUNNING
	if now_open != menu_open:
		menu_open = now_open
		_send({"t": "menue", "auf": now_open})


## Nach dem Feierabend: Überstunden machen (oder doch nicht); der Server beginnt sie, wenn alle wollen.
func send_overtime(wanted: bool) -> void:
	_send({"t": "ueberstunden", "ja": wanted})


## In Überstunden Feierabend machen (jeder für sich): Der Server schickt das Ergebnis bis jetzt, die Figur übernimmt
## der Autopilot.
func send_clock_out() -> void:
	_send({"t": "feierabend"})


func is_host() -> bool:
	return int(room.get("host", -1)) == id


func _message(data: Dictionary) -> void:
	match str(data.get("t", "")):
		"willkommen":
			id = int(data["id"])
			greeted = true
			welcomed.emit()
		"raum":
			room = data
			room_changed.emit(room)
		"fehler":
			var text := Lang.t(str(data.get("text", "")))
			var args: Array = data.get("args", [])
			failed.emit(text % args if not args.is_empty() else text)
		"start":
			mark = 0
			seq = 0
			last_tick = -1
			pending.clear()
			others.clear()
			latest = PackedByteArray()
			_reset_round()
			started.emit(data)
		"ausruestung":
			if game != null:
				_apply_gear(data.get("gear", []))
		"angebot":
			if game != null:
				_offer(data)
		"gewaehlt":
			if game != null:
				_offer_closed(data)
		"ping":
			# Gleich antworten: Daraus misst der Server die Rundlaufzeit
			_send({"t": "pong", "n": int(data.get("n", -1))})
			table = data.get("alle", [])
		"koffer":
			if game != null:
				var names := PackedStringArray()
				for option in data.get("rewards", []):
					names.append(str(game.players[game.me].inventory.describe(option)["name"]))
				# Koffer-Jackpot (Stufe vom Server, Game.drop_chest): Online gibt es keine Show, also steht er in der Ansage
				var jackpot := clampi(int(data.get("jackpot", 0)), 0, Game.JACKPOT_TITLES.size() - 1)
				var head := Lang.t(Game.JACKPOT_TITLES[jackpot]) + " " if jackpot > 0 else ""
				game.announce(head + Lang.t("Aktenkoffer: %s") % Lang.list_separator().join(names))
		"ansage":
			# Ansagen für eine Figur („an“, Game.announce_for) nur auf ihrem Gerät
			if game != null and game.hud != null and int(data.get("an", game.me)) == game.me:
				var args: Array = data.get("args", [])
				var text := Lang.t(str(data.get("text", "")))
				game.hud.announce(text % Lang.each(args) if not args.is_empty() else text, bool(data.get("dringend", false)))
		"gebucht":
			# „Raum gebucht“ (RoomBooking): Färbung des Raums mit Restsekunden, Restzeit 0 nimmt sie zurück
			if game != null and game.booking != null:
				game.booking.show_mark(int(data.get("an", 0)), Rect2(float(data.get("x", 0.0)), float(data.get("y", 0.0)),
					float(data.get("w", 0.0)), float(data.get("h", 0.0))), float(data.get("s", 0.0)))
		"spruch":
			if game != null:
				var slot := int(data.get("slot", -1))
				if game.enemies.is_alive(slot):
					game.effects.say(slot, Lang.t(str(data.get("text", ""))), bool(data.get("force", false)))
		"text":
			if game != null:
				game.effects.text(float(data["x"]), float(data["y"]), Lang.t(str(data["text"])), Color(str(data["farbe"])))
		"blitz":
			if game != null and game.hud != null:
				game.hud.flash(Color(str(data["farbe"])))
		"auftritt":
			# Endboss des Orts kommt (BossShow): Banner, Abdunkeln, Beben; die Runde läuft online weiter
			if game != null and game.show != null:
				game.show.arrive_replica(str(data.get("key", "")), int(data.get("slot", -1)),
					Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))))
		"abgang":
			# Der letzte Körper fiel: Blitz und Token-Regen (ohne Zeitlupe)
			if game != null and game.show != null:
				game.show.depart_replica(Vector2(float(data.get("x", 0.0)), float(data.get("y", 0.0))))
		"wurm":
			# Zero Day (Phishing-Mail): Sprünge des Wurms, nur fürs Auge
			var points: Variant = data.get("p", [])
			if game != null and points is Array:
				Phishing.show_jumps(game, points)
		"ueberstunden":
			if game != null:
				_overtime(data)
		"ende":
			if game != null:
				game.state = Game.State.OVER
				game.won = bool(data.get("result", {}).get("won", false))
				# Kennung der Runde wie auf dem Server: Darunter verbucht der Browser auch Überstunden, die ein
				# Verbindungsabbruch beendet (Game.overtime_cut_off)
				game.run_id = str(data.get("result", {}).get("run_id", game.run_id))
				Sfx.stop_music()
				Sfx.play("win" if game.won else "lose")
				if game.hud != null:
					var result: Dictionary = data.get("result", {})
					result["online"] = true
					result["me"] = game.me
					# Womit hier gespielt wurde, weiß nur dieses Gerät (für die Rundenstatistik)
					result["input"] = game._input_kind()
					game.hud.show_end(result)
				round_over.emit(data.get("result", {}))


## Abstimmung über Überstunden: Stand (wie viele wollen), Beginn für alle oder Aus.
func _overtime(data: Dictionary) -> void:
	match str(data.get("stand", "")):
		"start":
			game.overtime_started_online(data.get("closing", {}))
		"aus":
			if game.hud != null:
				game.hud.end_panel.overtime_declined()
		_:
			if game.hud != null:
				game.hud.end_panel.overtime_waiting(int(data.get("dafuer", 0)), int(data.get("von", 1)))


## Waffen und Gegenstände aller Figuren wie auf dem Server, damit die Waffen fürs Auge mitlaufen.
func _apply_gear(gear: Array) -> void:
	for k in mini(gear.size(), game.players.size()):
		var inventory := game.players[k].inventory
		for entry in gear[k].get("weapons", []):
			var id := str(entry[0])
			if Items.FUSIONS.has(id):
				# Fusion: erst ihre Teile auf den Stand des Servers bringen, dann verschmelzen
				if inventory.weapon(id) == null:
					for part in entry[3]:
						_sync_weapon(inventory, part)
					inventory.fuse(id)
				continue
			_sync_weapon(inventory, entry)
		var passives: Dictionary = gear[k].get("passives", {})
		for passive in passives:
			inventory.passives[passive] = int(passives[passive])
		var extras: Dictionary = gear[k].get("extras", {})
		for extra in extras:
			game.players[k].extras[extra] = int(extras[extra])
		var hp := game.players[k].hp
		inventory.recompute()
		game.players[k].hp = hp


## Eine Waffe [Kennung, Stufe, entwickelt] wie auf dem Server: anlegen, aufstufen, entwickeln.
func _sync_weapon(inventory: Inventory, entry: Array) -> void:
	var weapon := inventory.weapon(str(entry[0]))
	if weapon == null:
		weapon = inventory.add_weapon(str(entry[0]))
	while weapon.level < int(entry[1]):
		weapon.level_up()
	if bool(entry[2]) and not weapon.evolved:
		weapon.evolve()


## Neues Angebot: merken und zeigen; ist gerade das Menü oder das Ende offen, wartet es, bis das zugeht.
func _offer(data: Dictionary) -> void:
	var me := game.players[game.me]
	var options: Array[Dictionary] = []
	for option in data.get("choices", []):
		options.append(me.inventory.describe(_option(option)))
	game.choices = options
	var until := Time.get_ticks_msec() + roundi(float(data.get("zeit", 0.0)) * 1000.0)
	offer = {"nr": int(data.get("nr", -1)), "level": int(data.get("level", game.level)), "choices": options,
		"rerolls": int(data.get("rerolls", 0)), "until": until}
	if game.hud != null and not (game.hud.pause_panel.visible or game.hud.end_panel.visible):
		_show_offer()


static func _option(plain: Dictionary) -> Dictionary:
	var option := {"type": str(plain.get("type", "")), "id": str(plain.get("id", "")), "level": int(plain.get("level", 1))}
	if bool(plain.get("dream", false)):
		option["dream"] = true
	return option


func _show_offer() -> void:
	var me := game.players[game.me]
	var left := maxf(0.0, (int(offer["until"]) - Time.get_ticks_msec()) / 1000.0)
	game.hud.show_level_up(int(offer["level"]), offer["choices"], int(offer["rerolls"]),
		me if game.players.size() > 1 else null, left)


## Angebot erledigt: Fenster zu. Hat der Autopilot gewählt (Zeit um), steht kurz da, was er nahm; war es überholt
## (ein Koffer kam dazwischen), kommt gleich ein neues.
func _offer_closed(data: Dictionary) -> void:
	if not offer.is_empty() and int(data.get("nr", -1)) != int(offer["nr"]):
		return
	offer = {}
	if game.hud != null and game.hud.level_panel.visible:
		game.hud.hide_panels()
	var option: Dictionary = data.get("option", {})
	if bool(data.get("auto", false)) and not option.is_empty():
		var picked := game.players[game.me].inventory.describe(_option(option))
		game.announce(Lang.t("Zeit um: Der Autopilot nimmt %s.") % str(picked["name"]))


## Ein offenes Angebot wieder zeigen, sobald kein anderes Fenster mehr offen ist (nach dem Menü).
func _restore_offer() -> void:
	if not offer.is_empty() and game.hud != null and game.state == Game.State.RUNNING and not _panel_open():
		_show_offer()


## Ist ein Fenster offen (Aufstieg, Menü, Ende)? Dann steuern Pfeile und Stick das Fenster, nicht die Figur.
func _panel_open() -> bool:
	return game.hud != null and (game.hud.level_panel.visible or game.hud.pause_panel.visible or game.hud.end_panel.visible)


# ---------------------------------------------------------------------------
# Für das Tab-Fenster (NetPanel)

## Spielstände, die in der letzten Sekunde ankamen.
func snapshot_rate() -> int:
	_prune_arrivals()
	return arrivals.size()


## Wie alt der letzte Spielstand ist (ms), −1 ohne.
func snapshot_age() -> int:
	return Time.get_ticks_msec() - last_arrival if last_arrival >= 0 else -1


## Eigene Rundlaufzeit laut Server (ms), −1 ohne Messung.
func own_ping() -> int:
	for entry in table:
		if int(entry.get("id", -1)) == id:
			return int(entry.get("ms", -1))
	return -1


## Was der Weg selbst über die eigene Verbindung weiß ({ms, quality} über Steam), sonst leer.
func link_quality() -> Dictionary:
	return link.quality() if open and link != null else {}


func _note_arrival() -> void:
	last_arrival = Time.get_ticks_msec()
	arrivals.append(last_arrival)
	_prune_arrivals()


func _prune_arrivals() -> void:
	var now := Time.get_ticks_msec()
	var old := 0
	while old < arrivals.size() and now - arrivals[old] > 1000:
		old += 1
	if old > 0:
		arrivals = arrivals.slice(old)


## Ein Bild im Abbild: Spielstand übernehmen, eigene Figur vorausrechnen, Rest gleiten lassen.
func frame(target: Game, dt: float) -> void:
	game = target
	poll()
	# Lief in poll die Zeit für „willkommen“ ab, hat close() das Spiel schon weggenommen (Befund von Codex)
	if game == null:
		return
	if not latest.is_empty():
		mark += 1
		var info := KoopSnapshot.apply(game, latest, mark)
		latest = PackedByteArray()
		_after_snapshot(info)
	elif game.state != Game.State.OVER:
		# Nach dem Feierabend steht die Uhr, bis der Server entschieden hat, ob es Überstunden gibt
		game.time += dt
	# Verlauf je Minute wie auf dem Server, aus Uhr, Stufe und Leben des Spielstands: Reißt die Verbindung in den
	# Überstunden ab, verbucht der Browser sie selbst (Game.overtime_cut_off), samt ihrem Verlauf
	game.track_trail()
	sync_menu()
	_restore_offer()
	var me := game.players[game.me]
	var input := Vector2.ZERO
	if game.state == Game.State.RUNNING and not _panel_open():
		input = game._move_input(game.me)
	send_timer -= dt
	if send_timer <= 0.0:
		send_timer = INPUT_EVERY
		seq = (seq + 1) & 0xffff
		if open and link.state == KoopLink.OPEN:
			link.send_bytes(KoopProtocol.input_packet(seq, input))
	var blend := 1.0 - exp(-12.0 * dt)
	if steered:
		# Auf dem Server läuft der Autopilot (Wählen, Menü): nichts vorausrechnen, die Figur gleitet zur Lage vom Server
		# (Waffen, die in Laufrichtung werfen, sehen die Richtung des Autopiloten)
		var glide := (own_target - me.position) * (1.0 if me.position.distance_to(own_target) > JUMP else blend)
		if glide.length() > 0.05:
			me.facing = glide.normalized()
		me.position += glide
		me.animate(dt)
	else:
		pending.append([seq, input, dt])
		if pending.size() > 240:
			pending = pending.slice(pending.size() - 240)
		me.update(dt, input)
	for k in others:
		var figure := game.players[k]
		# Weite Sprünge (das Tor von Rack 42) ohne Gleiten: sonst wanderte die Kamera über zehntausende Pixel und baute
		# unterwegs Raster auf (Codex-Review PR #79)
		figure.position = others[k] if figure.position.distance_to(others[k]) > JUMP else figure.position.lerp(others[k], blend)
		figure.animate(dt)
	game.focus = game._center()
	game.obstacles.follow(game.view_center())
	game.enemies.replica_frame(dt)
	game.pickups.replica_frame(dt)
	game.bosses.replica_frame(dt)
	# In Rack 42 ruhen Latenz und Grafikfehler auf dem Server, dann auch hier (sonst baute sich die Latenz im Abbild ab und
	# Weltrisse kämen in den Raum; Codex-Review PR #79). Die anderen laufen weiter: Sie schalten ihre Anzeigen bei ruhenden
	# Regeln selbst ab (etwa der Hitzerand).
	for rule in game.map_rules:
		if not (game.in_rack() and (rule is LatencyRule or rule is GlitchRule)):
			rule.replica_frame(dt)
	game.hazards.replica_frame(dt)
	game.merge_fund.replica_frame(dt)
	if game.rack != null:
		game.rack.replica_frame(dt)
	game.internship.replica_frame(dt)
	game.booking.replica_frame(dt)
	Sfx.quiet = true
	for figure in game.players:
		if not figure.downed:
			var weapons := figure.inventory.weapons
			for k in weapons.size():
				var pace := _replica_pace(figure, k)
				if pace > 0.0:
					weapons[k].update(dt * pace)
	game.projectiles.update(dt)
	Sfx.quiet = false
	game.effects.update(dt)


## Wie schnell eine Waffe im Abbild läuft, wie Game.weapon_pace auf dem Server: still im Investitionsstopp, halber
## Takt im stromlosen Bereich, dazu die Kartenregeln (ab Ebene 2).
func _replica_pace(figure: Player, slot: int) -> float:
	var pace := _boss_pace(figure, slot)
	if pace > 0.0 and not game.map_rules.is_empty():
		pace *= game.map_pace(figure, figure.inventory.weapons[slot])
	# Rechenzeit aus Rack 42 wie auf dem Server (Game.weapon_pace, Codex-Review PR #79)
	if figure.rack_pace and game.overtime_from < 0.0:
		pace *= Rack42.PACE
	return pace


## Der Teil der Endbosse. Der Spielstand nennt beim Stopp nur den Platz der Waffe, nicht die Waffe selbst.
func _boss_pace(figure: Player, slot: int) -> float:
	var bosses := game.bosses
	if bosses.freezes.is_empty() and bosses.zones.is_empty():
		return 1.0
	for entry in bosses.freezes:
		if int(entry[0]) == figure.index and int(entry[2]) == slot and int(entry[3]) == 2:
			return 0.0
	return Bosses.POWER_PACE if bosses.powerless(figure.position) else 1.0


func _after_snapshot(info: Dictionary) -> void:
	others = info.get("others", {})
	if not info.has("own"):
		return
	var me := game.players[game.me]
	var ack: int = info["ack"]
	while not pending.is_empty() and not KoopProtocol.seq_after(int(pending[0][0]), ack):
		pending.pop_front()
	var at: Vector2 = info["own"]
	var bits: int = info.get("own_bits", 0)
	# Wählt der Spieler oder ist er im Menü, steuert auf dem Server der Autopilot (Bits wie in KoopSnapshot)
	steered = bits & (64 | 128) != 0
	if steered:
		own_target = at
		pending.clear()
		me.facing_x = -1.0 if bits & 1 else 1.0
		me.moving = bits & 2 != 0
		if at.distance_to(me.position) > 40.0:
			me.position = at
		return
	for entry in pending:
		at = me.moved(at, float(entry[2]), entry[1])
	var error := at.distance_to(me.position)
	me.position = at if error > 40.0 else me.position.lerp(at, 0.35)
