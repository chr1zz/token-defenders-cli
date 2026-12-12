class_name KoopRecorder
extends RefCounted
## Sammelt auf dem Koop-Server, was die Browser zeigen und hören sollen, aber nicht aus dem Spielstand
## ablesen können: Schadenszahlen, Töne, Ansagen, Sprechblasen, Aufblitzen. Geht mit dem nächsten
## Spielstand hinaus und wird dann geleert.

const MAX_HITS := 48
const MAX_SOUNDS := 24

## Schadenszahlen: x, y, Betrag hintereinander; voll überschreibt die älteste (Ring ab hit_next, ohne neues Feld)
var hits := PackedFloat32Array()
var hit_next := 0
## Töne mit Mindestabstand (Sfx.GAP), die in diesem Stand schon dabei sind (Bit je Nummer in Sfx.NAMES)
var _once := 0
## Töne: Nummer in Sfx.NAMES, Tonhöhe, Lautstärke
var sounds: Array = []
## Seltenes als Wörterbuch fürs JSON (ansage, spruch, text, blitz)
var messages: Array = []


func hit(x: float, y: float, amount: float) -> void:
	if hits.size() < MAX_HITS * 3:
		hits.append(x)
		hits.append(y)
		hits.append(amount)
		return
	# Voll: Die älteste fällt weg, mehr Zahlen zeigt der Browser ohnehin nicht gleichzeitig
	hits[hit_next] = x
	hits[hit_next + 1] = y
	hits[hit_next + 2] = amount
	hit_next = (hit_next + 3) % (MAX_HITS * 3)


## Töne mit Mindestabstand spielt der Browser höchstens einmal je Stand: nur einmal mitschicken. Sonst füllten in dichten
## Kämpfen Treffer und Erledigte den Puffer, und Token, Koffer und Aufstieg fielen weg (Fehler bis 0.17.5).
func sound(id: int, pitch: float, volume_db: float) -> void:
	if id < 0 or sounds.size() >= MAX_SOUNDS:
		return
	if Sfx.GAP.has(Sfx.NAMES[id]):
		if (_once >> id) & 1:
			return
		_once |= 1 << id
	sounds.append([id, pitch, volume_db])


func message(data: Dictionary) -> void:
	messages.append(data)


func clear() -> void:
	hits.clear()
	hit_next = 0
	_once = 0
	sounds.clear()
	messages.clear()
