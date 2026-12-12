class_name LocalLink
extends KoopLink
## Verbindung im selben Programm: Der Gastgeber spielt mit (KoopHost), sein Spieler und der eingebaute
## Server reden über zwei verbundene Enden ohne Netz. Was ein Ende sendet, liegt sofort beim anderen.

var _other: WeakRef


## Zwei verbundene, offene Enden: [für den Server, für den Spieler].
static func pair() -> Array:
	var a := LocalLink.new()
	var b := LocalLink.new()
	a._other = weakref(b)
	b._other = weakref(a)
	a.state = OPEN
	b.state = OPEN
	return [a, b]


func _peer() -> LocalLink:
	return _other.get_ref() as LocalLink if _other != null else null


func poll() -> void:
	# Ist das andere Ende weg, ist die Verbindung zu
	if state == OPEN and _peer() == null:
		state = CLOSED


func send_text(text: String) -> void:
	var other := _peer()
	if state == OPEN and other != null and other.state == OPEN:
		other.inbox.append([true, text.to_utf8_buffer()])


func send_bytes(data: PackedByteArray) -> void:
	var other := _peer()
	if state == OPEN and other != null and other.state == OPEN:
		other.inbox.append([false, data.duplicate()])


func close(_code: int = 1000, _reason: String = "") -> void:
	state = CLOSED
	var other := _peer()
	if other != null:
		other.state = CLOSED
