class_name SteamCoop
extends Node
## Online-Koop in der Steam-Fassung: Der Gastgeber eröffnet eine Lobby (nur Freunde, vier Plätze) und
## spielt den Koop-Server selbst (KoopHost). Freunde kommen über Steam dazu: Einladung im Overlay,
## „Spiel beitreten“ in der Freundesliste oder der Start per Einladung (+connect_lobby <Lobby>). Die
## Lobby trägt Version und Raumcode; verbunden wird über Steams Relay (SteamNet), ohne eigenen Server und
## ohne offene Ports. Lobby, Raum und Runde laufen danach wie im Browser über KoopClient.
## steam ist der Singleton von GodotSteam (in Tests ein Ersatz).

signal joining
signal failed(text: String)

const MAX_MEMBERS := 4
## Steam: k_ELobbyTypeFriendsOnly, k_EResultOK, k_EChatRoomEnterResponseSuccess
const LOBBY_FRIENDS := 1
const RESULT_OK := 1
const ENTER_OK := 1
## Steam: EChatMemberStateChange Verlassen, Getrennt, Rausgeworfen, Gesperrt
const MEMBER_GONE := 2 | 4 | 8 | 16
## Meldungen (deutsch, übersetzt über Lang)
const MESSAGES := ["Der Gastgeber spielt Version %s, du %s.", "Beitritt nicht möglich: Die Lobby ist voll oder geschlossen, oder es läuft gerade eine Runde.",
	"Die Lobby gibt es nicht mehr.", "Die Lobby konnte nicht eröffnet werden."]

var steam: Object
var net: SteamNet
var host: KoopHost
var client: KoopClient
var lobby := 0
var lobby_owner := 0
var me := 0
## Raum, dem nach der Anmeldung beigetreten wird (als Freund)
var _join_code := ""
## Lobby, der gerade beigetreten wird; Rückmeldungen zu anderen Lobbys zählen nicht
var _joining := 0
## Lobby → wie viele Beitritte (join) angefragt und noch nicht beantwortet sind. Antwortet Steam erst, nachdem der Beitritt
## abgebrochen wurde (leave, ein anderer join), ist man trotzdem Mitglied: Die späte Antwort verlässt die Lobby wieder.
var _asked := {}


func setup(client_: KoopClient, steam_: Object) -> void:
	client = client_
	steam = steam_
	me = int(steam.call("getSteamID"))
	net = SteamNet.new(steam)
	steam.connect("lobby_created", _on_lobby_created)
	steam.connect("lobby_joined", _on_lobby_joined)
	steam.connect("join_requested", _on_join_requested)
	steam.connect("lobby_chat_update", _on_lobby_chat_update)
	steam.connect("lobby_data_update", _on_lobby_data_update)
	client.room_changed.connect(_on_room_changed)
	client.welcomed.connect(_on_welcomed)


func _process(_delta: float) -> void:
	if net != null:
		net.poll()


func active() -> bool:
	return lobby != 0 or host != null


func is_host() -> bool:
	return host != null


func player_name() -> String:
	return str(steam.call("getPersonaName"))


## Gastgeber werden: eigenen Server starten, selbst verbinden, Lobby eröffnen. Den Raum legt das
## Titelbild nach der Anmeldung an (KoopClient.create_room), sein Code kommt in die Lobby.
func host_game() -> void:
	leave()
	host = KoopHost.new()
	add_child(host)
	host.attach_steam(net, _is_member)
	host.start(client, player_name())
	steam.call("createLobby", LOBBY_FRIENDS, MAX_MEMBERS)


## Freunde einladen (Overlay von Steam).
func invite() -> void:
	if lobby != 0:
		steam.call("activateGameOverlayInviteDialog", lobby)


## Einer Lobby beitreten (Einladung angenommen oder Start mit +connect_lobby).
func join(lobby_id: int) -> void:
	leave()
	_joining = lobby_id
	_asked[lobby_id] = int(_asked.get(lobby_id, 0)) + 1
	joining.emit()
	steam.call("joinLobby", lobby_id)


## Lobby und Verbindung verlassen; als Gastgeber endet der Server.
func leave() -> void:
	if client.open and (client.link is SteamLink or client.link is LocalLink):
		client.close()
	if host != null:
		host.stop()
		host.queue_free()
		host = null
		if lobby != 0:
			# Niemand soll mehr in eine Lobby ohne Server
			steam.call("setLobbyJoinable", lobby, false)
			steam.call("setLobbyData", lobby, "raum", "")
	if lobby != 0:
		steam.call("leaveLobby", lobby)
	for remote in net.links.keys():
		net.drop(remote)
	net.accepts = Callable()
	net.arrived = Callable()
	if lobby != 0:
		SteamBridge.group(0, 0)
	lobby = 0
	lobby_owner = 0
	_join_code = ""
	_joining = 0


## Beim Start per Einladung steht „+connect_lobby <Lobby>“ in der Befehlszeile.
static func lobby_from_args(args: PackedStringArray) -> int:
	var at := args.find("+connect_lobby")
	return int(args[at + 1]) if at >= 0 and at + 1 < args.size() else 0


func _is_member(remote: int) -> bool:
	if lobby == 0:
		return false
	for k in int(steam.call("getNumLobbyMembers", lobby)):
		if int(steam.call("getLobbyMemberByIndex", lobby, k)) == remote:
			return true
	return false


func _on_lobby_created(result: int, lobby_id: int) -> void:
	if host == null or lobby != 0:
		# Nicht mehr gewollt (schon verlassen) oder doppelt eröffnet: gleich wieder raus
		if result == RESULT_OK and lobby_id != lobby:
			steam.call("leaveLobby", lobby_id)
		return
	if result != RESULT_OK:
		leave()
		failed.emit(Lang.t(MESSAGES[3]))
		return
	lobby = lobby_id
	lobby_owner = me
	_update_group()
	steam.call("setLobbyData", lobby, "version", Changelog.current())
	# Freunde verbinden sich mit dieser Steam-ID, nicht mit dem Besitzer (der wechselt, wenn der Gastgeber geht)
	steam.call("setLobbyData", lobby, "gastgeber", str(me))
	steam.call("setLobbyJoinable", lobby, true)
	if client.room.has("code"):
		_on_room_changed(client.room)


## Auch der Gastgeber bekommt das, wenn er seine eigene Lobby betritt; nur Freunde verbinden sich.
func _on_lobby_joined(lobby_id: int, _permissions: int, _locked: bool, response: int) -> void:
	# Ein Beitritt, der inzwischen abgebrochen ist (leave, anderer join), kann trotzdem gelingen: Gleich wieder raus, sonst
	# bliebe man Mitglied einer fremden Lobby und belegte dort einen der vier Plätze (Befund von Codex). Jede Antwort zählt
	# einen Beitritt ab (zwei Anfragen an dieselbe Lobby bekommen zwei Antworten, die erste kann eine Absage sein). Nicht
	# gemeint sind die Lobby, der gerade beigetreten wird, und die, in der man schon ist: Dort ist es die zweite Antwort auf
	# einen doppelten Klick. Die eigene Lobby als Gastgeber steht nie in _asked.
	var open_asks := int(_asked.get(lobby_id, 0))
	if open_asks > 0:
		if open_asks > 1:
			_asked[lobby_id] = open_asks - 1
		else:
			_asked.erase(lobby_id)
		if lobby_id != _joining and lobby_id != lobby:
			if response == ENTER_OK:
				steam.call("leaveLobby", lobby_id)
			return
	if host != null or lobby_id != _joining:
		return
	_joining = 0
	if response != ENTER_OK:
		failed.emit(Lang.t(MESSAGES[1]))
		return
	lobby = lobby_id
	var named := int(str(steam.call("getLobbyData", lobby, "gastgeber")))
	lobby_owner = named if named != 0 else int(steam.call("getLobbyOwner", lobby))
	_update_group()
	var version := str(steam.call("getLobbyData", lobby, "version"))
	if version != Changelog.current():
		failed.emit(Lang.t(MESSAGES[0]) % [version, Changelog.current()])
		leave()
		return
	_connect_when_ready()


## Der Raumcode kommt, sobald der Gastgeber angemeldet ist; erst dann verbinden.
func _connect_when_ready() -> void:
	if lobby == 0 or host != null or _join_code != "":
		return
	var code := str(steam.call("getLobbyData", lobby, "raum"))
	if code == "":
		return
	_join_code = code
	client.open_link(net.link_to(lobby_owner), player_name())


func _on_lobby_data_update(_success: int, lobby_id: int, _member: int) -> void:
	if lobby_id != lobby or host != null:
		return
	_connect_when_ready()
	# Kam der Beitritt während einer Runde und schlug fehl: nach der Runde noch einmal versuchen
	if _join_code != "" and client.connected() and client.room.is_empty() \
			and str(steam.call("getLobbyData", lobby, "laeuft")) != "1":
		client.join_room(_join_code)


func _on_welcomed() -> void:
	if _join_code != "" and host == null:
		client.join_room(_join_code)


func _on_join_requested(lobby_id: int, _friend: int) -> void:
	join(lobby_id)


func _on_lobby_chat_update(lobby_id: int, changed: int, _making_change: int, chat_state: int) -> void:
	if lobby_id != lobby:
		return
	_update_group()
	if not (chat_state & MEMBER_GONE):
		return
	if host == null and changed == lobby_owner:
		# Der Gastgeber ist weg und mit ihm der Server: Die Lobby ist tot. Läuft eine Runde, meldet main den
		# Verlust (closed) und geht zum Titelbild, sonst zeigt das Titelbild die Meldung.
		if client.open:
			client.closed.emit()
		leave()
		failed.emit(Lang.t(MESSAGES[2]))
		return
	net.lost(changed)


## Als Gastgeber: Raumcode und ob gerade gespielt wird in die Lobby. Während einer Runde kommt niemand
## Neues herein; wer schon in der Lobby wartet, tritt nach der Runde bei.
func _on_room_changed(room: Dictionary) -> void:
	if host == null or lobby == 0 or not room.has("code"):
		return
	var running := str(room.get("state", "lobby")) != "lobby"
	steam.call("setLobbyData", lobby, "raum", str(room["code"]))
	steam.call("setLobbyData", lobby, "laeuft", "1" if running else "0")
	steam.call("setLobbyJoinable", lobby, not running)


## Spielergruppe für Steams Freundesliste: wie viele gerade in der Lobby sind.
func _update_group() -> void:
	if lobby != 0:
		SteamBridge.group(lobby, int(steam.call("getNumLobbyMembers", lobby)))
