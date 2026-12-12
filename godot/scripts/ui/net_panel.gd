class_name NetPanel
extends PanelContainer
## Online, solange Tab (am Gamepad X, Aktion net_stats) gehalten wird: je Spieler ein Farbfleck, Name und Figur, die
## Rundlaufzeit zum Server (grün unter GOOD ms, gelb unter FAIR, darüber rot; über Steam dazu Steams eigene Messung)
## und ob er gerade wählt, im Menü ist oder als Autopilot weiterläuft. Darunter für dieses Gerät, wie viele
## Spielstände je Sekunde ankommen und wie alt der letzte ist, über Steam auch Ping und Qualität der eigenen
## Verbindung. Die Rundlaufzeiten misst der Koop-Server (ping und pong, jede Sekunde), den Rest der KoopClient.

const GOOD := 80
const FAIR := 160
## Spielstände: Der Server schickt 15 je Sekunde
const RATE_GOOD := 12
const RATE_FAIR := 8
const AGE_GOOD := 150
const AGE_FAIR := 400
## So oft wird neu gefüllt, solange das Fenster offen ist (Sekunden)
const REFRESH := 0.25
const ROWS := 4

var game: Game
var marks: Array[ColorRect] = []
var names: Array[Label] = []
var pings: Array[Label] = []
var notes: Array[Label] = []
var empty: Label
var rate: Label
var age: Label
var steam: Label
var timer := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_left = -160.0
	offset_right = 160.0
	# Unter dem Hinweis unter der Uhr samt Platte
	offset_top = 64.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(list)
	list.add_child(UiTheme.label(Lang.t("Verbindung"), 13, UiTheme.GOLD, true))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 1)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(grid)
	for k in ROWS:
		var mark := ColorRect.new()
		mark.custom_minimum_size = Vector2(6, 6)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(mark)
		marks.append(mark)
		var label := UiTheme.label("", 13, UiTheme.INK, true)
		label.custom_minimum_size = Vector2(150, 0)
		label.clip_text = true
		grid.add_child(label)
		names.append(label)
		var ping := UiTheme.label("", 13, UiTheme.MUTED)
		ping.custom_minimum_size = Vector2(52, 0)
		ping.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(ping)
		pings.append(ping)
		var note := UiTheme.label("", 13, UiTheme.MUTED)
		grid.add_child(note)
		notes.append(note)
	empty = UiTheme.label(Lang.t("Noch keine Messung …"), 13, UiTheme.MUTED)
	list.add_child(empty)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(line)
	rate = UiTheme.label("", 13, UiTheme.MUTED)
	line.add_child(rate)
	age = UiTheme.label("", 13, UiTheme.MUTED)
	line.add_child(age)
	steam = UiTheme.label("", 13, UiTheme.MUTED)
	list.add_child(steam)
	visible = false


## Jedes Bild (Hud.refresh): zeigen, solange die Taste gehalten wird, und dann ein paarmal je Sekunde neu füllen.
func refresh(delta: float) -> void:
	var held := InputMap.has_action("net_stats") and Input.is_action_pressed("net_stats")
	if not held:
		visible = false
		return
	timer -= delta
	if not visible or timer <= 0.0:
		visible = true
		timer = REFRESH
		fill()


## Füllt das Fenster aus der Tabelle des Servers und den Messungen des KoopClients.
func fill() -> void:
	var net := game.net
	var table: Array = net.table if net != null else []
	for k in ROWS:
		var shown := k < table.size()
		for part: Control in [marks[k], names[k], pings[k], notes[k]]:
			part.visible = shown
		if shown:
			_row(k, table[k], net)
	empty.visible = table.is_empty()
	var count := net.snapshot_rate() if net != null else 0
	var since := net.snapshot_age() if net != null else -1
	rate.text = Lang.t("Dieses Gerät: %d Spielstände/s") % count
	rate.add_theme_color_override("font_color", level_color(count, RATE_GOOD, RATE_FAIR, true))
	age.text = Lang.t("letzter vor %d ms") % since if since >= 0 else ""
	age.add_theme_color_override("font_color", level_color(since, AGE_GOOD, AGE_FAIR))
	var own: Dictionary = net.link_quality() if net != null else {}
	steam.visible = not own.is_empty()
	if not own.is_empty():
		var quality := float(own.get("quality", -1.0))
		steam.text = Lang.t("Steam: %d ms, Qualität %d %%") % [int(own["ms"]), roundi(quality * 100.0)] if quality >= 0.0 \
			else Lang.t("Steam: %d ms") % int(own["ms"])
		steam.add_theme_color_override("font_color", ping_color(int(own["ms"])))


func _row(k: int, entry: Dictionary, net: KoopClient) -> void:
	var index := int(entry.get("i", k))
	var figure: Player = game.players[index] if index >= 0 and index < game.players.size() else null
	marks[k].color = Player.COLORS[index % Player.COLORS.size()]
	var hero := figure.label() if figure != null else ""
	var player_name := str(entry.get("name", ""))
	var text := hero if player_name == "" else ("%s · %s" % [player_name, hero] if hero != "" else player_name)
	if net != null and int(entry.get("id", -1)) == net.id:
		text += " " + Lang.t("(du)")
	names[k].text = text
	names[k].add_theme_color_override("font_color", figure.color() if figure != null else UiTheme.INK)
	var ms := int(entry.get("ms", -1))
	if bool(entry.get("bot", false)):
		pings[k].text = "–"
	else:
		pings[k].text = Lang.t("%d ms") % ms if ms >= 0 else "–"
	pings[k].add_theme_color_override("font_color", ping_color(ms))
	var note := ""
	if bool(entry.get("bot", false)):
		note = Lang.t("Autopilot")
	elif figure != null and figure.choosing:
		note = Lang.t("wählt …")
	elif figure != null and figure.away:
		note = Lang.t("im Menü")
	elif figure != null and figure.downed:
		note = Lang.t("am Boden")
	if entry.has("steam"):
		note = (note + " · " if note != "" else "") + Lang.t("Steam %d ms") % int(entry["steam"])
	notes[k].text = note


## Farbe für eine Rundlaufzeit: grün, gelb, rot; ohne Messung blass.
static func ping_color(ms: int) -> Color:
	return level_color(ms, GOOD, FAIR)


## Grün unter good, gelb unter fair, sonst rot (higher: umgekehrt, mehr ist besser); negativ heißt ohne Wert.
static func level_color(value: int, good: int, fair: int, higher: bool = false) -> Color:
	if value < 0:
		return UiTheme.MUTED
	if higher:
		return UiTheme.GREEN if value >= good else (UiTheme.GOLD if value >= fair else UiTheme.RED)
	return UiTheme.GREEN if value < good else (UiTheme.GOLD if value < fair else UiTheme.RED)
