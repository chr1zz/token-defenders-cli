class_name SteamLink
extends KoopLink
## Verbindung über Steam zu einem Spieler mit seiner Steam-ID. Senden geht über SteamNet, und was von
## ihm ankommt, legt SteamNet hier ab. Getrennt wird über Steam (Sitzung gescheitert) oder die Lobby
## (Mitglied gegangen), nicht über eine Zeitgrenze: In der Lobby ist es oft lange still.

var remote := 0
var _net: WeakRef


func send_text(text: String) -> void:
	var net := _net.get_ref() as SteamNet if _net != null else null
	if state == OPEN and net != null:
		var data := PackedByteArray([SteamNet.TEXT])
		data.append_array(text.to_utf8_buffer())
		net.send(remote, data, true)


func send_bytes(data: PackedByteArray) -> void:
	var net := _net.get_ref() as SteamNet if _net != null else null
	if state == OPEN and net != null:
		net.send(remote, data, false)


func close(_code: int = 1000, _reason: String = "") -> void:
	state = CLOSED
	var net := _net.get_ref() as SteamNet if _net != null else null
	if net != null:
		net.drop(remote, self)


## Rundlaufzeit und Qualität, wie Steam sie für diese Verbindung misst (SteamNet.quality).
func quality() -> Dictionary:
	var net := _net.get_ref() as SteamNet if _net != null else null
	return net.quality(remote) if net != null and state == OPEN else {}
