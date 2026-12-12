class_name SteamNet
extends RefCounted
## Nachrichten für den Koop über Steam (Networking Messages, über Steams Relay, ohne offene Ports und
## ohne dass jemand die IP des anderen sieht). Je Mitspieler ein SteamLink nach Steam-ID. Text geht
## zuverlässig auf Kanal 0 und beginnt mit dem Byte 0, damit er sich vom Spielstand (KoopSnapshot.TYPE)
## und den Eingaben (KoopProtocol.INPUT) unterscheidet; beides geht unzuverlässig auf Kanal 1.
## steam ist der Singleton von GodotSteam (in Tests ein Ersatz mit denselben Aufrufen und Signalen).

const TEXT := 0
const CHANNEL_TEXT := 0
const CHANNEL_DATA := 1
## Steam: k_nSteamNetworkingSend_Reliable und _Unreliable
const SEND_RELIABLE := 8
const SEND_UNRELIABLE := 0
const BATCH := 256
## Steam: k_ESteamNetworkingConnectionState_Connected
const CONNECTED := 3

var steam: Object
## Steam-ID → SteamLink
var links := {}
## Darf diese Steam-ID eine Verbindung aufbauen (als Gastgeber: Mitglieder der eigenen Lobby)?
var accepts: Callable
## Neue eingehende Verbindung (als Gastgeber): bekommt den SteamLink
var arrived: Callable


func _init(steam_: Object) -> void:
	steam = steam_
	steam.connect("network_messages_session_request", _on_request)
	steam.connect("network_messages_session_failed", _on_failed)


## Als Spieler: Verbindung zum Gastgeber; offen, Steam baut die Sitzung beim ersten Senden auf.
func link_to(remote: int) -> SteamLink:
	var link := _make(remote)
	link.state = KoopLink.OPEN
	return link


func _make(remote: int) -> SteamLink:
	var link := SteamLink.new()
	link.remote = remote
	link._net = weakref(self)
	links[remote] = link
	return link


## Jedes Bild: alles Angekommene an die Verbindungen verteilen.
func poll() -> void:
	for channel in [CHANNEL_TEXT, CHANNEL_DATA]:
		var messages: Array = steam.call("receiveMessagesOnChannel", channel, BATCH)
		for message in messages:
			_deliver(int(message.get("identity", 0)), message.get("payload", PackedByteArray()))


func _deliver(remote: int, payload: PackedByteArray) -> void:
	var link: SteamLink = links.get(remote)
	if link == null:
		if not (accepts.is_valid() and accepts.call(remote)):
			return
		link = _make(remote)
		link.state = KoopLink.OPEN
		if arrived.is_valid():
			arrived.call(link)
	if link.state != KoopLink.OPEN or payload.is_empty():
		return
	if payload[0] == TEXT:
		link.inbox.append([true, payload.slice(1)])
	else:
		link.inbox.append([false, payload])


func send(remote: int, data: PackedByteArray, reliable: bool) -> void:
	steam.call("sendMessageToUser", remote, data, SEND_RELIABLE if reliable else SEND_UNRELIABLE,
		CHANNEL_TEXT if reliable else CHANNEL_DATA)


## Was Steam über die Sitzung mit remote weiß (getSessionConnectionInfo): Rundlaufzeit in ms und Qualität 0 bis 1 aus
## Sicht dieses Rechners. Leer, solange Steam nichts gemessen hat oder der Aufruf fehlt (ältere GodotSteam, Tests).
## GodotSteam legt die Werte je nach Fassung flach oder unter „status“ ab.
func quality(remote: int) -> Dictionary:
	if not steam.has_method("getSessionConnectionInfo"):
		return {}
	var info: Variant = steam.call("getSessionConnectionInfo", remote, false, true)
	# Nur über eine verbundene Sitzung (k_ESteamNetworkingConnectionState_Connected)
	if not info is Dictionary or int(info.get("connection_state", CONNECTED)) != CONNECTED:
		return {}
	var status: Dictionary = info
	if status.get("status") is Dictionary:
		status = status["status"]
	var ms := int(status.get("ping", -1))
	if ms < 0:
		return {}
	return {"ms": ms, "quality": float(status.get("local_quality", -1.0))}


## Mitspieler weg (Lobby verlassen, Sitzung gescheitert): Verbindung zu und vergessen, damit er beim
## Wiederkommen eine neue bekommt (sonst landete alles in der alten, geschlossenen).
func lost(remote: int) -> void:
	var link: SteamLink = links.get(remote)
	if link != null:
		link.state = KoopLink.CLOSED
		links.erase(remote)
		steam.call("closeSessionWithUser", remote)


## Eine Verbindung abbauen; mit link nur, wenn sie noch die aktuelle zu dieser Steam-ID ist.
func drop(remote: int, link: SteamLink = null) -> void:
	if links.has(remote) and (link == null or links[remote] == link):
		links.erase(remote)
		steam.call("closeSessionWithUser", remote)


func shutdown() -> void:
	for remote in links.keys():
		links[remote].state = KoopLink.CLOSED
		steam.call("closeSessionWithUser", remote)
	links.clear()
	if steam.is_connected("network_messages_session_request", _on_request):
		steam.disconnect("network_messages_session_request", _on_request)
		steam.disconnect("network_messages_session_failed", _on_failed)


func _on_request(remote: int) -> void:
	if accepts.is_valid() and accepts.call(remote):
		steam.call("acceptSessionWithUser", remote)


func _on_failed(_reason: int, remote: int, _connection_state: int, _message: String) -> void:
	lost(remote)
