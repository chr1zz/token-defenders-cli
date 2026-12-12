class_name DamageMeter
extends PanelContainer
## Schadensanzeige am linken Rand (seit 0.34, Wunsch von chrizz: „damage meter links dran welche waffe den meisten damage
## macht“; zuerst nur auf breiten Bildschirmen, seit 0.34.1 auf allen, auch auf iPad, 16:9 und 16:10): Unter den
## Waffenplätzen stehen die Waffen der ersten Figur nach Schaden in dieser Runde, oben die stärkste: je Zeile Bild, Name und
## Zahl, dahinter als Grund ein Balken im Verhältnis zur stärksten. Oben und seitlich folgt sie den Waffenplätzen (im Koop
## höher, beim iPhone Duo von der Kamera weg gerückt), unten endet sie vor der Minimap; was nicht passt, fällt unten weg
## (die schwächsten). Zweimal je Sekunde neu.

const WIDTH := 136.0
const REFRESH := 0.5
## Höhe einer Zeile, Abstand zu Waffenplätzen und Minimap, Innenrand der Tafel (UiTheme.box)
const ROW := 18.0
const GAP := 8.0
const PAD := 4.0
const BAR := Color(1.0, 0.83, 0.35, 0.28)

var game: Game
var list: VBoxContainer
## Darunter steht sie (Hud.slots), darüber endet sie (Hud.minimap); ohne beide wie bei einer Figur
var below: Control
var above: Control
var _left := 0.0


func _init(game_: Game) -> void:
	game = game_


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(4.0, 66.0)
	custom_minimum_size = Vector2(WIDTH, 0)
	add_theme_stylebox_override("panel", UiTheme.box(Color(0.06, 0.07, 0.12, 0.62), Color(0.2, 0.24, 0.36, 0.8), 1, 4))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(list)
	visible = false


func _process(delta: float) -> void:
	if not shown():
		visible = false
		_left = 0.0
		return
	_left -= delta
	if _left > 0.0:
		return
	_left = REFRESH
	fill()


## Eine Figur da und die Runde läuft noch.
func shown() -> bool:
	return not game.players.is_empty() and game.state != Game.State.OVER


## Waffen der ersten Figur nach Schaden: [{name, icon, damage}], die stärkste vorn.
static func entries(game_: Game) -> Array:
	var result: Array = []
	if game_.players.is_empty():
		return result
	for weapon in game_.players[0].inventory.weapons:
		result.append({"name": weapon.display_name(), "icon": weapon.icon_name(), "damage": weapon.total_damage()})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["damage"] > b["damage"])
	return result


## Kurz genug für die schmale Spalte: bis 9.999 genau, dann „617K“, ab einer Million wie die Tokens („1,2 Mio.“).
static func short_number(value: float) -> String:
	if value < 10000.0:
		return Fmt.integer(value)
	if value < 1000000.0:
		return "%sK" % Fmt.integer(floorf(value / 1000.0))
	return Fmt.tokens(value / 1000.0)


func fill() -> void:
	var top := 66.0 if below == null else below.position.y + below.size.y + GAP
	var bottom := get_viewport_rect().size.y - GAP if above == null else above.position.y - GAP
	position = Vector2(4.0 if below == null else below.position.x, top)
	var room := maxi(0, floori((bottom - top - 2.0 * PAD + 2.0) / (ROW + 2.0)))
	var items := entries(game).slice(0, room)
	visible = not items.is_empty()
	while list.get_child_count() < items.size():
		list.add_child(_row())
	while list.get_child_count() > items.size():
		var extra := list.get_child(list.get_child_count() - 1)
		list.remove_child(extra)
		extra.queue_free()
	var top_damage := maxf(1.0, float(items[0]["damage"])) if not items.is_empty() else 1.0
	for k in items.size():
		var row := list.get_child(k)
		var item: Dictionary = items[k]
		(row.get_child(0) as ColorRect).size = Vector2((WIDTH - 2.0 * PAD) * float(item["damage"]) / top_damage, ROW)
		var line := row.get_child(1)
		(line.get_child(0) as TextureRect).texture = Art.icon(str(item["icon"]))
		(line.get_child(1) as Label).text = str(item["name"])
		(line.get_child(2) as Label).text = short_number(float(item["damage"]))
	# Außerhalb eines Containers schrumpft die Tafel nicht von selbst, wenn Zeilen wegfallen (Befund von Codex)
	reset_size()


## Eine Waffe: der Balken als Grund, darüber Bild, Name (gekürzt, wenn er nicht passt) und Zahl.
func _row() -> Control:
	var row := Control.new()
	row.custom_minimum_size = Vector2(WIDTH - 2.0 * PAD, ROW)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := ColorRect.new()
	bar.color = BAR
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.add_theme_constant_override("separation", 3)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(12, 12)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(icon)
	var name_label := UiTheme.label("", 13, UiTheme.INK)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(name_label)
	var number := UiTheme.label("", 13, UiTheme.GOLD)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(number)
	return row
