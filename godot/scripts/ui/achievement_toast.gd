class_name AchievementToast
extends CanvasLayer
## Kleines Fenster oben rechts, sobald ein Erfolg geschafft ist: fährt von rechts herein, bleibt kurz
## und fährt wieder hinaus, mehrere nacheinander. Läuft auch in der Pause und am Rundenende. Unter
## Steam zeigt Steam selbst eins, dann bleibt es aus, aber erst mit gelesenem Stand (SteamBridge.confirmed): Vorher
## nimmt Steam womöglich nichts an, und ohne Abgleich sähe der Spieler sonst gar keinen Erfolg. Nicht synced: Das gilt auch
## nach einem Abgleich ohne Antwort von Steam (Codex PR #71).

## Lage in Spielpixeln (640 × 360): unter den Zählern des Hud, am rechten Rand
const TOP := 74.0
const MARGIN := 6.0
const WIDTH := 220.0
## Bildfläche links: 16er-Bildzeichen doppelt, Figuren und Gegner einfach, immer ganzzahlig (Postkarten 1/3)
const PICTURE := 32.0
const SLIDE_IN := 0.35
const STAY := 3.0
const SLIDE_OUT := 0.3

var root: Control
var queue: Array = []
var showing: PanelContainer = null
## Kennung und Lauf der Meldung, die gerade zu sehen ist (hold legt sie zurück in die Schlange)
var _showing_id := ""
var _tween: Tween = null
## Die Meldung im Spiel (main.gd), für RecapShow.play: Eine schon laufende Meldung verdeckte sonst die ersten Karten
static var instance: AchievementToast = null
## Wartet auf das Ende eines Abspanns (CreditsShow.rolling)
var _waiting := false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	instance = self
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	ScreenFit.keep_safe(root)
	add_child(root)


## Neue Erfolge anzeigen (Kennungen aus Achievements.LIST).
func add(ids: Array) -> void:
	# Unter Steam zeigt Steam sie, sobald der Stand gelesen ist; im Presse-Modus nicht (SteamBridge meldet dort nichts)
	if SteamBridge.running and SteamBridge.confirmed and not Presse.aktiv():
		return
	queue.append_array(ids)
	if showing == null:
		_next()


func _exit_tree() -> void:
	if instance == self:
		instance = null


## Die sichtbare Meldung wegnehmen und vorn in die Schlange zurücklegen; sie kommt wieder, sobald nichts mehr davor steht
## (Rückblick: Game._finish verbucht Erfolge schon vor dem Nachwirken).
func hold() -> void:
	if showing == null:
		return
	if _tween != null:
		_tween.kill()
	_tween = null
	showing.queue_free()
	showing = null
	queue.push_front(_showing_id)
	_next()


func _next() -> void:
	if queue.is_empty():
		showing = null
		return
	# Nicht über dem Abspann und dem Rückblick: nachfragen, bis er vorbei ist
	if CreditsShow.rolling or RecapShow.rolling:
		showing = null
		if not _waiting and is_inside_tree():
			_waiting = true
			get_tree().create_timer(0.5).timeout.connect(func() -> void:
				_waiting = false
				if showing == null:
					_next())
		return
	_showing_id = str(queue.pop_front())
	var entry := Achievements.get_entry(_showing_id)
	if entry.is_empty():
		_next()
		return
	showing = _build(entry)
	root.add_child(showing)
	var right := root.size.x
	showing.reset_size()
	# Im Titelbild steht alles mittig: Bei höheren Flächen (720 × 494) rückt das Logo tiefer, der Hinweis rückt mit, sonst
	# deckt er das Logo ab. In der Runde (Main.game gesetzt) bleibt er unter den Zählern des Hud.
	var top := TOP
	if get_parent() != null and get_parent().get("game") == null:
		top += floorf(maxf(0.0, root.size.y - 360.0) * 0.5)
	showing.position = Vector2(right + 2.0, top)
	# Nicht unter der Frontkamera (iPhone Duo, ScreenRegions): dann ein Stück weiter links
	var stop := right - showing.size.x - MARGIN
	stop += ScreenRegions.camera_shift(Rect2(Vector2(stop, top), showing.size), ScreenRegions.cameras_in(root), right)
	var tween := create_tween()
	_tween = tween
	tween.tween_property(showing, "position:x", stop, SLIDE_IN) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(STAY)
	tween.tween_property(showing, "position:x", right + 2.0, SLIDE_OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		_tween = null
		showing.queue_free()
		_next())
	Sfx.play("chest", 1.25, -6.0)


func _build(entry: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.GOLD, 1, 5))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	# Bild ganzzahlig vergrößert oder verkleinert, mittig in einer festen Fläche (krumme Faktoren machten Pixel ungleich)
	var texture := Achievements.texture(entry)
	var side := maxf(texture.region.size.x, texture.region.size.y)
	var factor := floorf(PICTURE / side) if side <= PICTURE else 1.0 / ceilf(side / PICTURE)
	var frame := CenterContainer.new()
	frame.custom_minimum_size = Vector2(PICTURE, PICTURE)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	var picture := TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = (texture.region.size * factor).floor()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	# Kleine Überschrift (8er-Fassung, wie die Beschriftungen der Karten), der Name groß und fett darunter
	var caption := UiTheme.label(Lang.t("Erfolg geschafft!"), 13, UiTheme.GOLD)
	caption.add_theme_font_override("font", Art.small())
	caption.add_theme_font_size_override("font_size", Art.small_size())
	texts.add_child(caption)
	# Ohne Umbruch: Namen sind kurz, und mit Umbruch schätzt Godot die Höhe vor dem Layout viel zu groß
	texts.add_child(UiTheme.label(Lang.t(str(entry["name"])), 13, UiTheme.INK, true))
	return panel
