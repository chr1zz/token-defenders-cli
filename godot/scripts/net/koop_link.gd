class_name KoopLink
extends RefCounted
## Eine Verbindung zwischen Koop-Server und Spieler, gleich auf welchem Weg: WebSocket (Browser und
## eigener Server, WebSocketLink), im selben Programm (der Gastgeber spielt mit, LocalLink) oder über
## Steam (SteamLink). Text sind die JSON-Nachrichten, Bytes der Spielstand und die Eingaben. Server und
## Spieler fragen nur poll, state und next ab und senden mit send_text und send_bytes.

enum { CONNECTING, OPEN, CLOSED }

var state := CONNECTING
## Angekommen, noch nicht abgeholt: [Text?, Inhalt]
var inbox: Array = []


func poll() -> void:
	pass


## Nächstes Angekommenes als [Text?, Inhalt], leer, wenn nichts da ist.
func next() -> Array:
	return inbox.pop_front() if not inbox.is_empty() else []


func send_text(_text: String) -> void:
	pass


## Spielstand und Eingaben: dürfen verloren gehen, der nächste kommt gleich.
func send_bytes(_data: PackedByteArray) -> void:
	pass


func close(_code: int = 1000, _reason: String = "") -> void:
	state = CLOSED


## Was der Weg selbst über die Verbindung weiß: {ms, quality} (Steam), sonst leer.
func quality() -> Dictionary:
	return {}
