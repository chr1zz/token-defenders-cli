class_name PausePanel
extends Control
## Pause: oben der Titel, daneben Model und Effort der Runde (dazu Tagesauftrag oder Überstunden). Darunter links
## Waffen und Gegenstände mit Stufe und die Werte der Figur, im Koop je Figur eine Zeile mit ihrer Ausrüstung; rechts
## der Musik-Player (VibesBox) mit Lautstärke, Ton an oder aus, Enzyklopädie, Vollbild, Weiter und Aufgeben (in
## Überstunden: Feierabend machen, die Zeit bis dahin zählt). In Runden mit dem Turbo-Knopf (Game.turbo_shown) steht
## neben Ton und Vollbild ein kleiner Turbo-Knopf wie neben der Minimap (öffnet die Warnung, auch mit Gamepad
## erreichbar; eine eigene Zeile machte die Tafel bei 640 × 360 so hoch wie das Bild). Vor dem ersten Feierabend steht
## er grau da und zeigt auf Druck unter dem Titel, wie man ihn freischaltet; läuft er, steht er oben bei Model und
## Effort. Ist der Bildschirm für das volle Inventar zu niedrig (640 × 360; am Handy quer passt sie), ragt nur der Rand der Tafel
## hinaus: Titel und Model teilen sich deshalb eine Zeile.
## Online heißt es Menü und hält nichts an: Ein Hinweis sagt, dass derweil der Autopilot steuert und wo es Ping und
## Verbindung gibt; Aufgeben heißt dort Raum verlassen, in Überstunden macht man auch online Feierabend (jeder für
## sich, Game.end_overtime).

signal resume_requested
signal quit_requested

var game: Game
var title: Label
## Model · Effort (· Tagesauftrag · Überstunden)
var context_label: Label
var online_note: Label
## Wie man den gesperrten Turbo freischaltet (nach einem Druck auf den grauen Knopf, show_turbo_hint)
var turbo_note: Label
var gear: GridContainer
var stats_grid: GridContainer
var sets_label: Label
var sound_button: Button
## Metaverse: Grafikfehler voll, sanft oder aus (GlitchRule, Settings „glitches“); nur dort zu sehen
var glitch_button: Button
var vibes: VibesBox
## „Vibes  3 von 11 offen“ über dem Player
var vibes_title: Label
var resume_button: Button
var quit_button: Button
## Turbo starten (Warnung über Game.ask_turbo) oder, gesperrt, sagen, wie man ihn freischaltet; nur solange es geht
var turbo_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(UiTheme.dim(0.65))
	var list := UiTheme.center_panel(self, 600.0)
	# Titel und daneben Model und Effort in einer Zeile, damit die Tafel auch mit vollem Inventar flach bleibt
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	list.add_child(head)
	title = UiTheme.label(Lang.t("Pause"), 26, UiTheme.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	context_label = UiTheme.label("", 13, UiTheme.MUTED)
	context_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(UiTheme.on_title_line(context_label))
	online_note = UiTheme.label("", 13, UiTheme.GOLD)
	online_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	online_note.visible = false
	list.add_child(online_note)
	turbo_note = UiTheme.label("", 13, UiTheme.MUTED)
	turbo_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turbo_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turbo_note.visible = false
	list.add_child(turbo_note)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	list.add_child(columns)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	gear = GridContainer.new()
	gear.columns = 2
	gear.add_theme_constant_override("h_separation", 12)
	gear.add_theme_constant_override("v_separation", 2)
	left.add_child(gear)
	stats_grid = GridContainer.new()
	stats_grid.columns = 4
	stats_grid.add_theme_constant_override("h_separation", 10)
	stats_grid.add_theme_constant_override("v_separation", 0)
	left.add_child(stats_grid)
	sets_label = UiTheme.label("", 13, UiTheme.MUTED)
	sets_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(sets_label)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 6)
	right.custom_minimum_size = Vector2(210, 0)
	columns.add_child(right)
	# Überschrift mit dem Stand der freigeschalteten Stücke: Weiterschalten überspringt gesperrte ohne Wort
	vibes_title = UiTheme.label(Lang.t("Vibes"), 13, UiTheme.MUTED, true)
	right.add_child(vibes_title)
	vibes = VibesBox.new()
	right.add_child(vibes)
	# Ton und Vollbild nebeneinander wie Enzyklopädie und Steuerung: Knöpfe sind mit Pixel Operator 28 hoch, sonst füllt
	# die Tafel bei 640 × 360 die ganze Höhe
	var sound_row := HBoxContainer.new()
	sound_row.add_theme_constant_override("separation", 6)
	right.add_child(sound_row)
	sound_button = UiTheme.button("")
	sound_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_button.pressed.connect(_toggle_sound)
	sound_row.add_child(sound_button)
	glitch_button = UiTheme.button("")
	glitch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	glitch_button.tooltip_text = Lang.t("Grafikfehler im Metaverse: voll, sanft oder aus. Die Regeln bleiben gleich, Ansagen auch.")
	glitch_button.pressed.connect(_toggle_glitch)
	glitch_button.visible = false
	sound_row.add_child(glitch_button)
	# Vollbild auch mitten in der Runde (Desktop und Browser; das iPhone kann es nur über den Home-Bildschirm)
	var main_script: GDScript = load("res://scripts/main.gd")
	if main_script.fullscreen_possible():
		var fullscreen := UiTheme.button(Lang.t("Vollbild"))
		fullscreen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fullscreen.pressed.connect(func() -> void: main_script.set_fullscreen(not main_script.is_fullscreen()))
		sound_row.add_child(fullscreen)
	turbo_button = UiTheme.button("")
	# Mit dem Finger wenigstens 44 breit („TURBO“ mit Leuchte ist ohnehin breiter, die Zeile passt auch englisch noch)
	turbo_button.custom_minimum_size.x = 44.0
	turbo_button.pressed.connect(func() -> void:
		if game != null:
			game.ask_turbo())
	turbo_button.visible = false
	sound_row.add_child(turbo_button)
	InputPrompts.watch(_label_turbo)
	_add_encyclopedia(right)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.custom_minimum_size = Vector2(0, 4)
	right.add_child(spacer)
	# Fortsetzen und Aufgeben nebeneinander: untereinander ragte die Tafel bei 640 × 360 Spielpixeln (jeder Bildschirm in
	# 16:9) unten hinaus, Aufgeben war halb abgeschnitten (gefunden beim Prüfen der langen Fassungen, 25.11.2026)
	var end_row := HBoxContainer.new()
	end_row.add_theme_constant_override("separation", 6)
	right.add_child(end_row)
	resume_button = UiTheme.button("")
	resume_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label_resume()
	InputPrompts.watch(_label_resume)
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	end_row.add_child(resume_button)
	quit_button = UiTheme.button(Lang.t("Aufgeben"))
	quit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_button.pressed.connect(func() -> void:
		# In Überstunden heißt Aufgeben Feierabend machen: die Überstunden bis jetzt zählen (online für sich allein)
		if game != null and game.in_overtime():
			game.end_overtime()
		else:
			quit_requested.emit())
	end_row.add_child(quit_button)
	visible = false


## turbo_focus: zurück aus der Warnung vor dem Turbo (abgebrochen), der Fokus wieder auf dem Turbo-Knopf.
func open(for_game: Game, turbo_focus: bool = false) -> void:
	game = for_game
	var open := MusicIndex.TRACKS.keys().filter(func(id: String) -> bool: return Unlocks.vibe_open(id)).size()
	vibes_title.text = Lang.t("Vibes") + "  " + Lang.t("%d von %d offen") % [open, MusicIndex.TRACKS.size()]
	if game.in_overtime():
		quit_button.text = Lang.t("Feierabend machen")
	else:
		quit_button.text = Lang.t("Raum verlassen") if game.replica else Lang.t("Aufgeben")
	title.text = Lang.t("Menü") if game.replica else Lang.t("Pause")
	var context := PackedStringArray([Maps.place(game.map), Lang.t("Effort %s") % Lang.t(str(game.effort["name"]))])
	if not game.daily.is_empty():
		context.append(Lang.t("Tagesauftrag"))
	if game.in_overtime():
		context.append(Lang.t("Überstunden"))
	if game.turbo_active():
		context.append(Lang.t("Turbo"))
	context_label.text = " · ".join(context)
	online_note.visible = game.replica
	_label_resume()
	turbo_button.visible = game.turbo_shown() and not game.turbo_active()
	TurboPanel.dress(turbo_button, TurboPanel.look_of(game))
	turbo_note.visible = false
	_label_turbo()
	for child in gear.get_children():
		gear.remove_child(child)
		child.queue_free()
	var coop := game.players.size() > 1
	gear.columns = 1 if coop else 2
	stats_grid.visible = not coop
	sets_label.visible = false
	if coop:
		for figure in game.players:
			gear.add_child(_team_row(figure))
		_show_sound()
		visible = true
		_focus(turbo_focus)
		return
	var weapons := game.inventory.weapons
	var passives: Array = game.inventory.passives.keys()
	for k in maxi(weapons.size(), passives.size()):
		if k < weapons.size():
			var weapon := weapons[k]
			var level_text := Lang.t("Fusion") if weapon is Fusion else (Lang.t("entwickelt") if weapon.evolved else Lang.t("Stufe %d") % weapon.level)
			gear.add_child(_entry(weapon.icon_name(), weapon.display_name(), level_text))
		else:
			gear.add_child(Control.new())
		if k < passives.size():
			var id: String = passives[k]
			gear.add_child(_entry(id, Lang.t(Items.PASSIVES[id]["name"]), Lang.t("Stufe %d") % game.inventory.passive_level(id)))
		else:
			gear.add_child(Control.new())
	for child in stats_grid.get_children():
		stats_grid.remove_child(child)
		child.queue_free()
	var p := game.player
	var rows := [
		["Leben", "%d/%d" % [ceili(p.hp), roundi(p.max_hp)]], ["Erholung", "%s/s" % Fmt.num(p.recovery, 1)],
		["Schaden", _percent(p.might)], ["Rüstung", str(int(p.armor))],
		["Abklingzeit", _percent(p.cooldown)], ["Fläche", _percent(p.area)],
		["Lauftempo", _percent(p.move_mult)], ["Wirkdauer", _percent(p.duration)],
		["Geschosse", "+%d" % p.amount], ["Sammelradius", _percent(p.magnet / Player.BASE_MAGNET)],
		["Glück", _percent(p.luck)], ["Tokens", _percent(p.growth)],
	]
	for row in rows:
		stats_grid.add_child(UiTheme.label(Lang.t(row[0]), 13, UiTheme.MUTED))
		stats_grid.add_child(UiTheme.label(row[1], 13, UiTheme.INK))
	# Büro-Sets: vollständige mit Bonus, angefangene mit Stand
	var sets := PackedStringArray()
	for id in Items.SETS:
		var count := game.inventory.set_count(id)
		if count == 3:
			sets.append(Lang.t(Items.SETS[id]["name"]) + Lang.name_separator() + Lang.t(Items.SETS[id]["text"]))
		elif count > 0:
			sets.append("%s %d/3" % [Lang.t(Items.SETS[id]["name"]), count])
	sets_label.text = Lang.t("Sets: %s") % " · ".join(sets)
	sets_label.add_theme_color_override("font_color", UiTheme.GOLD if not game.inventory.complete_sets().is_empty() else UiTheme.MUTED)
	sets_label.visible = not sets.is_empty()
	_show_sound()
	visible = true
	_focus(turbo_focus)


## Fokus beim Öffnen: Weiter, nach abgebrochener Warnung vor dem Turbo wieder der Turbo-Knopf.
func _focus(turbo_focus: bool) -> void:
	(turbo_button if turbo_focus and turbo_button.visible else resume_button).call_deferred("grab_focus")


## Koop: Name in der Farbe der Figur, Leben, dann Waffen und Gegenstände als Bildzeichen.
func _team_row(figure: Player) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var name_label := UiTheme.label(figure.label(), 13, figure.color(), true)
	name_label.custom_minimum_size = Vector2(64, 0)
	row.add_child(name_label)
	var health := Lang.t("am Boden") if figure.downed else "%d/%d" % [ceili(figure.hp), roundi(figure.max_hp)]
	var health_label := UiTheme.label(health, 13, UiTheme.MUTED)
	health_label.custom_minimum_size = Vector2(58, 0)
	row.add_child(health_label)
	for weapon in figure.inventory.weapons:
		row.add_child(UiTheme.icon_rect(weapon.icon_name(), 16))
	for id in figure.inventory.passives:
		row.add_child(UiTheme.icon_rect(id, 16))
	return row


func _percent(factor: float) -> String:
	return Fmt.percent(factor - 1.0)


func _entry(icon: String, title: String, level_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(UiTheme.icon_rect(icon, 16))
	row.add_child(UiTheme.label(title, 13, UiTheme.INK))
	row.add_child(UiTheme.label(level_text, 13, UiTheme.MUTED))
	return row


## Nächste Stufe der Grafikfehler, gilt sofort und für später.
func _toggle_glitch() -> void:
	if game == null or game.glitch == null:
		return
	var next := (game.glitch.level() + 1) % GlitchRule.LEVELS.size()
	game.glitch.set_level(next)
	Settings.write(GlitchRule.SETTING, GlitchRule.LEVELS[next])
	_show_glitch()


func _show_glitch() -> void:
	glitch_button.visible = game != null and game.glitch != null
	if glitch_button.visible:
		glitch_button.text = Lang.t("Glitches: %s") % Lang.t(str(GlitchRule.LEVELS[game.glitch.level()]))


func _toggle_sound() -> void:
	Sfx.set_muted(not Sfx.is_muted())
	_show_sound()


func _show_sound() -> void:
	sound_button.text = Lang.t("Ton: aus") if Sfx.is_muted() else Lang.t("Ton: an")
	_show_glitch()
	vibes.refresh()


## Tipp zum Turbo-Knopf: was er tut und die Taste (voreingestellt T, am Gamepad RS; Controls), gesperrt, wie man ihn
## freischaltet.
func _label_turbo() -> void:
	if game != null and game.turbo_locked():
		turbo_button.tooltip_text = TurboPanel.locked_hint()
		return
	turbo_button.tooltip_text = Lang.t("Turbo: die Runde ab jetzt %s-mal so schnell (fragt vorher, %s).") \
		% [Fmt.num(Game.TURBO_PACE), Controls.prompt("turbo")]


## Gesperrter Turbo gedrückt (Game.ask_turbo über Hud.show_turbo_hint): unter dem Titel, wie man ihn freischaltet; der
## Fokus bleibt auf dem Knopf.
func show_turbo_hint(text: String) -> void:
	turbo_note.text = text
	turbo_button.tooltip_text = text
	turbo_note.visible = true
	Sfx.play("hurt", 1.3, -8.0)


## Weiter mit Esc oder, am Gamepad, mit der Menütaste; online dazu der Hinweis, dass die Runde weiterläuft, und die
## Taste für Ping und Verbindung (voreingestellt Tab, am Gamepad X; Controls).
func _label_resume() -> void:
	var online := game != null and game.replica
	var resume := Lang.t("Zurück ins Spiel") if online else Lang.t("Fortsetzen")
	resume_button.text = resume + "  " + Controls.prompt("pause")
	online_note.text = Lang.t("Online läuft die Runde weiter: Solange das Menü offen ist, steuert der Autopilot deine Figur.") + "\n" \
		+ Lang.t("Ping und Verbindung: %s gedrückt halten") % Controls.prompt("net_stats")


# ---------------------------------------------------------------------------
# Enzyklopädie aus der Pause: nachschlagen, etwa welcher Gegenstand die eigene Waffe entwickelt

var encyclopedia_button: Button
## Erst beim ersten Öffnen angelegt
var encyclopedia: EncyclopediaPanel
## Tasten belegen (ControlsPanel), daneben; erst beim ersten Öffnen angelegt
var controls_button: Button
var controls: ControlsPanel
## Was Enzyklopädie oder Tastenbelegung verdeckt (ausgeblendet) haben und beim Zurückkommen wieder zeigen
var covered: Array[CanvasItem] = []


## Knöpfe unter „Ton“, nebeneinander (die Tafel bleibt so flach). Geht die Pause zu (Fortsetzen, Ende der Runde), gehen
## Enzyklopädie und Tastenbelegung mit.
func _add_encyclopedia(column: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	encyclopedia_button = UiTheme.button(Lang.t("Enzyklopädie"))
	encyclopedia_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	encyclopedia_button.pressed.connect(_open_encyclopedia)
	row.add_child(encyclopedia_button)
	controls_button = UiTheme.button(Lang.t("Steuerung"))
	controls_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls_button.pressed.connect(_open_controls)
	row.add_child(controls_button)
	visibility_changed.connect(func() -> void:
		if not visible and encyclopedia != null:
			encyclopedia.close()
		if not visible and controls != null:
			controls.close())


## Die Enzyklopädie deckt die Pause ab, die dahinter offen bleibt: Online heißt das Menü offen, die Runde läuft weiter
## und der Autopilot steuert (das Risiko trägt der Spieler, ein Hinweis sagt es). Zurück führt hierher.
func _open_encyclopedia() -> void:
	if encyclopedia == null:
		encyclopedia = EncyclopediaPanel.new()
		encyclopedia.back_requested.connect(_close_encyclopedia)
		add_child(encyclopedia)
	_cover(encyclopedia)
	var online := game != null and game.replica
	encyclopedia.open("weapons", Lang.t("Online läuft die Runde weiter, der Autopilot steuert.") if online else "")


func _close_encyclopedia() -> void:
	_uncover()
	if is_visible_in_tree():
		encyclopedia_button.call_deferred("grab_focus")


func _open_controls() -> void:
	if controls == null:
		controls = ControlsPanel.new()
		controls.back_requested.connect(_close_controls)
		controls.changed.connect(_label_resume)
		controls.changed.connect(_label_turbo)
		add_child(controls)
	_cover(controls)
	controls.open()


func _close_controls() -> void:
	_uncover()
	if is_visible_in_tree():
		controls_button.call_deferred("grab_focus")


## Alles in der Pause ausblenden außer panel (und merken, was zu sehen war).
func _cover(panel: Control) -> void:
	covered.clear()
	for child in get_children():
		if child != panel and child is CanvasItem and child.visible:
			child.visible = false
			covered.append(child)


func _uncover() -> void:
	for child in covered:
		if is_instance_valid(child):
			child.visible = true
	covered.clear()
