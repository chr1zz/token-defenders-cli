class_name WebSocketLink
extends KoopLink
## Verbindung über WebSocket: der Browser zum Koop-Server (connect_to) und der Server zu jedem Browser
## (accept, nach dem TCP-Handschlag).

var socket := WebSocketPeer.new()


## Als Spieler: zum Server unter url verbinden; null, wenn es gar nicht erst losgeht.
static func connect_to(url: String) -> WebSocketLink:
	var link := WebSocketLink.new()
	link.socket.inbound_buffer_size = 4 * 1024 * 1024
	link.socket.max_queued_packets = 8192
	if link.socket.connect_to_url(url) != OK:
		return null
	return link


## Als Server: eine angenommene TCP-Verbindung übernehmen; null, wenn das nicht geht.
static func accept(connection: StreamPeerTCP) -> WebSocketLink:
	var link := WebSocketLink.new()
	link.socket.inbound_buffer_size = 64 * 1024
	link.socket.outbound_buffer_size = 2 * 1024 * 1024
	link.socket.max_queued_packets = 8192
	if link.socket.accept_stream(connection) != OK:
		return null
	return link


func poll() -> void:
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			state = OPEN
		WebSocketPeer.STATE_CLOSED:
			state = CLOSED
	while socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		inbox.append([socket.was_string_packet(), packet])


func send_text(text: String) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(text)


func send_bytes(data: PackedByteArray) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send(data)


func close(code: int = 1000, reason: String = "") -> void:
	socket.close(code, reason)
