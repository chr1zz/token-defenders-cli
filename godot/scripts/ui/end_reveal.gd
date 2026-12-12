class_name EndReveal
extends Node
## Einblendung im Fenster am Ende der Runde (EndPanel, seit 0.33, Wunsch von chrizz: „end screen mit einblendungen der
## stats und freischaltungen mit effekt“): Erst zählen die Zahlen hoch (Zeile unter dem Titel, Schaden je Waffe,
## Token-Cache, je etwa eine halbe Sekunde, abgebremst), dann springen Neue Bestleistung, neue Erfolge, Freischaltungen und
## neue Rahmen nacheinander herein: je Teil ein Schein, ein paar Funken (Glitter, wie beim Token-Cache im Hauptmenü) und
## ein Ton. Zusammen etwa zwei bis vier Sekunden, bei wenig zu zeigen kürzer.
##
## Der Endstand ist immer der, den das Fenster ohnehin hat. Die Labels tragen ihren Text von Anfang an, damit das Layout (und
## EndPanel._fit) schon den Endstand sieht; hier wird er nur verdeckt (visible_characters nach dem Umbruch) und für das
## Hochzählen kurz ersetzt (count; der Endtext kommt am Ende zurück). Jede Taste, jeder Klick, jedes Tippen und jeder Knopf
## am Gamepad springt sofort dorthin (skip); dieser Druck geht nirgends sonst hin (die Knöpfe im Fenster merken nichts davon,
## EndPanel beginnt die Schutzzeit neu). Nur mit Bildschirm (im Baum und zu sehen); sonst bleibt es beim Endstand.
## Alles hängt an time: echte Zeit über _process, Tests rufen advance direkt. Im Leerlauf (Main._update_idle: Godot zeichnet dann
## nur, was sich ändert) läuft _process und die Eingabe nur, solange die Einblendung läuft (und kurz danach die Eingabe, tail);
## danach ändert sich nichts mehr, es bleiben keine Schleifen und keine Tweens.

## Fertig (natürlich oder übersprungen: skipped); EndPanel beginnt dann nach einem Überspringen die Schutzzeit neu
signal finished(skipped: bool)

## Zeitplan in Sekunden ab dem Öffnen: Beginn, so lange zählt eine Zahl, so viel später die nächste der Zeile, die Waffen
## (je Zeile ein wenig später), der Token-Cache (so lange er hochzählt), Ticken beim Zählen
const START := 0.15
const COUNT_TIME := 0.5
const COUNT_STAGGER := 0.12
const WEAPON_AT := 0.3
const WEAPON_STAGGER := 0.05
const CACHE_AT := 0.75
const CACHE_TIME := 0.6
const TICK := 0.1
## Dann die Teile: Pause nach dem letzten Zählen, so viel Zeit zusammen (bei vielen Teilen dichter, nie unter dem Mindest-
## und über dem Höchstabstand), so lange tippt sich ein Teil ein, so lange bleibt es danach noch stehen
const POP_PAUSE := 0.12
const POP_SPAN := 2.0
const POP_GAP := Vector2(0.1, 0.35)
const TYPE_TIME := 0.14
const SETTLE := 0.1
## Aufleuchten der Zeile, Schein (so breit wie das Wort plus Rand, höchstens so breit, so hoch wie die Zeile mal, am Anfang so
## stark, wächst aufs Mehrfache) und Funken je Teil (Zahl, Größe, wie weit sie fliegen, wie lange)
const LIGHT_TIME := 0.55
const LIGHT := Color(1.7, 1.7, 1.7)
const GLOW_PAD := 24.0
const GLOW_MAX := 170.0
const GLOW_HEIGHT := 1.8
const GLOW_ALPHA := 0.6
const GLOW_GROW := 1.35
const SPARKS := 6
const SPARK_SIZE := 14.0
const SPARK_REACH := Vector2(10.0, 28.0)
const SPARK_TIME := 0.7
## Ein Bild dauert höchstens so lange (ein Ruckler gleich nach dem Öffnen frisst sonst den Anfang)
const MAX_STEP := 0.1
## So lange nach einem Überspringen geht der Rest desselben Drucks (Loslassen, die Maus aus der Berührung) nirgends hin
const TAIL_MS := 250

var panel: Control
## Schein und Funken, über allem im Fenster
var layer: Control
## Ob ein Druck schon zählt (EndPanel: Schutzzeit nach dem Öffnen, sonst überspringt, wer noch spielte, aus Versehen)
var guard := Callable()
var time := 0.0
var playing := false
## Wann alles fertig ist (Sekunden)
var length := 0.0
## Hochzählen: label, text_for(local) mit den Sekunden seit dem Beginn, at, span, final (Text am Ende), tick, ticked, done
var counts: Array[Dictionary] = []
## Teile, die hereinspringen, in der Reihenfolge: label, from (Zeichen vorher sichtbar), a und b (Zeichenbereich des Teils),
## tint, sound, pitch, db, at (Sekunden)
var items: Array[Dictionary] = []
var next_item := 0
## Text jedes Teils, wie er hereingesprungen ist (Tests)
var shown: Array[String] = []
var _lights := {}
var _tail_until := 0


func _init(panel_: Control = null) -> void:
	panel = panel_
	layer = Control.new()
	layer.name = "Einblendung"
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	set_process_input(false)
	if panel != null:
		panel.add_child(layer)
		panel.visibility_changed.connect(_panel_changed)


## Wie weit ein Zähler nach x (0 bis 1 der Zeit) ist: schnell los, am Ende abgebremst (wie das Zählen des Token-Caches).
static func eased(x: float) -> float:
	var t := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


## Wie weit die k-te Zahl der Zeile unter dem Titel nach local Sekunden ist (jede COUNT_STAGGER später).
static func share(local: float, k: int) -> float:
	return eased((local - k * COUNT_STAGGER) / COUNT_TIME)


## Zahlen zählen lassen: Das Label bekommt von at bis at + span den Text text_for(Sekunden seit at), danach seinen Text von jetzt
## (der Endtext). tick: alle so viele Sekunden ein leises Ticken in steigender Tonhöhe, 0 ohne.
func count(label: Label, text_for: Callable, at: float, span: float, tick: float = 0.0) -> void:
	counts.append({"label": label, "text_for": text_for, "at": at, "span": span, "final": label.text, "tick": tick,
		"ticked": 0, "done": false})


## Teile einer Zeile nacheinander hereinspringen lassen: spans sind die Zeichenbereiche der Teile im Text des Labels (mit dem
## Beginn des Textes tippt sich das Davor, etwa „Freigeschaltet: “, mit dem ersten Teil ein). Je Teil ein Schein in tint, ein
## paar Funken und der Ton sound (Tonhöhe pitch, bei jedem Teil der Zeile um step höher, Lautstärke db).
func pop(label: Label, spans: Array[Vector2i], tint: Color, sound: String, pitch: float = 1.0, db: float = 0.0,
		step: float = 0.0) -> void:
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	var from := 0
	for k in spans.size():
		items.append({"label": label, "from": from, "a": spans[k].x, "b": spans[k].y, "tint": tint, "sound": sound,
			"pitch": pitch + step * k, "db": db, "at": 0.0})
		from = spans[k].y


## Los, wenn es etwas zu zeigen gibt und das Fenster zu sehen ist (im Baum): Zeitplan festlegen, die Teile verdecken. Sonst
## bleibt alles, wie es ist (der Endstand). Liefert, ob es läuft.
func play() -> bool:
	if counts.is_empty() and items.is_empty():
		return false
	if panel == null or not panel.is_visible_in_tree() or not is_inside_tree():
		return false
	var end := 0.0
	for entry in counts:
		end = maxf(end, float(entry["at"]) + float(entry["span"]))
	var cursor := end + POP_PAUSE
	var gap := clampf(POP_SPAN / maxf(1.0, items.size()), POP_GAP.x, POP_GAP.y)
	for item in items:
		item["at"] = cursor
		cursor += gap
	length = end if items.is_empty() else cursor - gap + TYPE_TIME + SETTLE
	time = 0.0
	next_item = 0
	shown.clear()
	for item in items:
		(item["label"] as Label).visible_characters = 0
	playing = true
	set_process(true)
	set_process_input(true)
	_render()
	return true


func _process(delta: float) -> void:
	if panel == null or not panel.is_visible_in_tree():
		stop()
		return
	advance(minf(delta, MAX_STEP))


## Zeit weiter: Zahlen zählen, fällige Teile springen herein, am Ende fertig.
func advance(delta: float) -> void:
	if not playing:
		return
	time += delta
	while next_item < items.size() and float(items[next_item]["at"]) <= time:
		_fire(items[next_item])
		next_item += 1
	_render()
	if time >= length:
		finish(false)


## Alles zum Stand dieser Zeit: Texte der Zähler, wie viel von den hereinspringenden Zeilen schon da ist.
func _render() -> void:
	for entry in counts:
		if bool(entry["done"]):
			continue
		var label: Label = entry["label"]
		var local := time - float(entry["at"])
		if local >= float(entry["span"]):
			label.text = entry["final"]
			entry["done"] = true
			continue
		label.text = (entry["text_for"] as Callable).call(maxf(local, 0.0))
		_tick(entry, local)
	# Teile tippen sich ein; wer später kommt, schreibt zuletzt (er beginnt dort, wo der vorige endet)
	for k in next_item:
		var item := items[k]
		var progress := clampf((time - float(item["at"])) / TYPE_TIME, 0.0, 1.0)
		var from := int(item["from"])
		(item["label"] as Label).visible_characters = from + ceili((int(item["b"]) - from) * progress)


func _tick(entry: Dictionary, local: float) -> void:
	var every := float(entry["tick"])
	if every <= 0.0:
		return
	var count_now := int(local / every)
	if count_now > int(entry["ticked"]):
		entry["ticked"] = count_now
		Sfx.play("select", 1.0 + 0.6 * local / float(entry["span"]), -12.0)


## Ein Teil springt herein: Ton, Schein über dem Wort, ein paar Funken, die Zeile leuchtet auf.
func _fire(item: Dictionary) -> void:
	var label: Label = item["label"]
	var from := int(item["a"])
	var upto := int(item["b"])
	shown.append(label.text.substr(from, upto - from))
	Sfx.play(str(item["sound"]), float(item["pitch"]), float(item["db"]))
	var tint: Color = item["tint"]
	var area := _area(label, from, upto)
	var middle := area.get_center()
	# Was in einem rollenden Teil des Fensters außer Sicht liegt, bekommt keinen Schein (nur den Ton)
	if _visible_at(label, middle):
		Glitter.flash(layer, middle, Vector2(clampf(area.size.x + GLOW_PAD, 48.0, GLOW_MAX), clampf(area.size.y * GLOW_HEIGHT, 24.0, 44.0)),
			Color(tint.lightened(0.15), GLOW_ALPHA), LIGHT_TIME, GLOW_GROW)
		var spark := tint.lerp(Color.WHITE, 0.45)
		Glitter.sparks(layer, middle, SPARKS, SPARK_SIZE, SPARK_REACH, 1.0, SPARK_TIME, area.size.x * 0.4,
			Color(spark.r * 1.5, spark.g * 1.5, spark.b * 1.5))
	if _lights.has(label):
		(_lights[label] as Tween).kill()
	label.modulate = LIGHT
	var fade := label.create_tween()
	fade.tween_property(label, "modulate", Color.WHITE, LIGHT_TIME)
	_lights[label] = fade


## Liegt der Punkt (Koordinaten der Schicht) in dem, was vom Label zu sehen ist? Rollt ein Teil des Fensters (die Spalten bei
## wenig Platz, EndPanel._fit), liegt der Rest außer Sicht und bekäme sonst seinen Schein über die Knöpfe.
func _visible_at(label: Label, point: Vector2) -> bool:
	var spot := layer.get_global_transform() * point
	var node := label.get_parent()
	while node != null and node != panel:
		if node is ScrollContainer and not (node as ScrollContainer).get_global_rect().has_point(spot):
			return false
		node = node.get_parent()
	return true


## Wo der Teil des Textes (Zeichen von … bis …) steht, in den Koordinaten der Schicht. Steht er über zwei Zeilen, gilt das
## Ende; ohne Maße (kein Layout) das ganze Label.
func _area(label: Label, from: int, upto: int) -> Rect2:
	var first := Rect2()
	for k in range(from, mini(upto, from + 4)):
		first = label.get_character_bounds(k)
		if first.size.x > 0.0:
			break
	var last := Rect2()
	for k in range(upto - 1, maxi(from, upto - 5) - 1, -1):
		last = label.get_character_bounds(k)
		if last.size.x > 0.0:
			break
	var box := Rect2(Vector2.ZERO, label.size)
	if last.size.x > 0.0:
		box = last
		if first.size.x > 0.0 and absf(first.position.y - last.position.y) < 1.0:
			box = first.merge(last)
	return layer.get_global_transform().affine_inverse() * label.get_global_transform() * box


## Fertig: der Endstand, Schein und Funken laufen von selbst aus. skipped: auf Druck, dann auch gleich ohne Schein und Funken.
func finish(skipped: bool = false) -> void:
	if not playing:
		return
	playing = false
	set_process(false)
	_settle(skipped)
	if skipped:
		_tail_until = Time.get_ticks_msec() + TAIL_MS
	else:
		set_process_input(false)
	finished.emit(skipped)


## Auf Druck gleich zum Endstand (auch für den Fotorundgang und Tests): wie finish(true).
func skip() -> void:
	finish(true)


## Gleich zum Endstand, ohne zu melden (Fenster zu, neues Ergebnis, Baum verlassen).
func stop() -> void:
	if not playing:
		return
	playing = false
	set_process(false)
	set_process_input(false)
	_settle(true)


## Vergessen, was eingeblendet werden sollte (vor einem neuen Ergebnis); ein laufender Ablauf geht zum Endstand.
func clear() -> void:
	stop()
	counts.clear()
	items.clear()
	shown.clear()
	next_item = 0


## Endstand: die Texte der Zähler, alle Teile zu sehen; mit clear auch Schein, Funken und das Aufleuchten weg.
func _settle(clear_effects: bool) -> void:
	for entry in counts:
		if is_instance_valid(entry["label"]):
			(entry["label"] as Label).text = entry["final"]
		entry["done"] = true
	for item in items:
		if is_instance_valid(item["label"]):
			(item["label"] as Label).visible_characters = -1
	if not clear_effects:
		return
	for key: Variant in _lights.keys():
		(_lights[key] as Tween).kill()
		if is_instance_valid(key):
			(key as Label).modulate = Color.WHITE
	_lights.clear()
	if is_instance_valid(layer):
		for child in layer.get_children():
			child.queue_free()


## Während der Einblendung etwas messen, das den Endstand braucht (EndPanel._fit): kurz die Endtexte, danach wieder die dieses
## Augenblicks.
func measured(action: Callable) -> void:
	for entry in counts:
		if is_instance_valid(entry["label"]):
			(entry["label"] as Label).text = entry["final"]
	action.call()
	for entry in counts:
		entry["done"] = false
	_render()


## Ein Druck, der überspringt: Taste (nicht gehalten), Maustaste, Tippen, Knopf am Gamepad. Der Wechsel in den Vollbildmodus
## (F11) bleibt beim Spiel.
static func pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and not (InputMap.has_action("fullscreen") and event.is_action("fullscreen"))
	if event is InputEventMouseButton:
		return event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	if event is InputEventScreenTouch or event is InputEventJoypadButton or event is InputEventAction:
		return event.pressed
	return false


func _input(event: InputEvent) -> void:
	if not playing:
		# Gleich nach dem Überspringen: der Rest desselben Drucks geht nirgends hin (sonst klickte die Maus, die das Tippen
		# nachahmt, doch noch auf einen Knopf oder ins Namensfeld)
		if Time.get_ticks_msec() >= _tail_until:
			set_process_input(false)
		elif event is InputEventMouseButton:
			_handled()
		return
	# In der Schutzzeit nach dem Öffnen zählt kein Druck: weder überspringen noch festhalten. Die Knöpfe haben ihre eigene
	# Schutzzeit und merken sich, ob ihr Druck schon zählte, als er begann (EndPanel._pressable): Ein Druck von hier, der
	# bis nach der Einblendung gehalten wird, drückt beim Loslassen nichts.
	if not pressed(event) or (guard.is_valid() and not bool(guard.call())):
		return
	_handled()
	skip()


## Der Druck ist verbraucht: er erreicht weder die Knöpfe noch den Rest des Spiels.
func _handled() -> void:
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _panel_changed() -> void:
	if playing and panel != null and not panel.is_visible_in_tree():
		stop()


func _exit_tree() -> void:
	stop()
