class_name RecapShow
extends Control
## Rückblick am Ende des Arbeitstags (Idee 5 in docs/ideen.md, 08.12.2026): Zwischen Nachwirken und Endfenster springen bis
## zu vier Karten nacheinander herein, jede mit einer kleinen Bewegung, die ihre Zahl erzählt:
##
## 1. Knappster Moment: Der Lebensbalken läuft bis aufs wenigste Leben herunter (grün nach rot), dazu wann es war; nie
##    getroffen „Kein Kratzer!“. Verloren statt dessen „Durchgehalten“: der Arbeitstag von 9 bis 17 Uhr füllt sich bis zur
##    Uhrzeit des Endes.
## 2. Härtester Treffer: Das Bild der Waffe, die Zahl zählt hoch und schlägt mit Schein und Funken ein.
## 3. Top-Performer: die Waffe mit dem meisten Schaden, mit Krone; ihr Anteil füllt einen Balken.
## 4. Stärkste Phase: Erledigte je Spielminute als kleine Säulen, die nacheinander wachsen; die stärkste leuchtet gold.
##
## Die Werte sammelt Game während der Runde (best_hit, kill_marks, Player.lowest_at), facts liest sie am Ende einmal aus.
## Ein Druck (Leertaste, Enter, Esc, A, B, Klick, Tippen), solange Karten hereinkommen, zeigt sofort alles. Weiter geht
## es nie von allein (Wunsch von chrizz, 14.12.2026): Stehen alle Karten, kommt unten der Knopf „Weiter“ mit Tastenhinweis
## (am Touchgerät ohne); Klick oder Tippen darauf, Enter, Leertaste oder A bestätigen, nach der Schutzzeit GUARD (ein
## doppelter Druck klickt nicht gleich weg, ein Klick auf den Knopf, der vorher begann, auch beim Loslassen danach nicht). Alles hängt an time: echte Zeit über _process, Tests und Fotos rufen
## advance direkt. Nur am Gerät mit Bild, nicht online, nicht für Bots (Game.recap_due).

signal finished

## Zeitplan: erste Karte, Abstand der Karten, Einflug, Lauf des Inhalts
const T_FIRST := 0.35
const T_EACH := 0.7
const T_IN := 0.25
const T_FILL := 0.8
const SKIP_GUARD := 0.25
## Schutzzeit, nachdem alle Karten stehen: erst danach nimmt „Weiter“ an (der Knopf blendet so lange ein)
const GUARD := 0.5
## Innenabstand oben und unten im Knopf „Weiter“
const NEXT_PAD := 2.0
## Abstand zwischen Überschrift, Karten und Hinweis bzw. Weiter; wird es zu eng (600 × 320, lange Texte), der kleinere
const SPACE := 8.0
const SPACE_TIGHT := 4.0
const CARD_WIDTH := 136.0
const GAP := 8.0
## Geschütztes Leerzeichen und Wortverbinder (unsichtbar, ohne Breite): Zahl und Einheit bleiben in einer Zeile (_glue)
const NBSP := "\u00a0"
const WORD_JOINER := "\u2060"
## Höhe der Fläche für die Bewegung in jeder Karte
const ART_HEIGHT := 40.0
## Einflug von unten (Pixel)
const RISE := 16.0
## Säulen der stärksten Phase: höchstens so viele (die letzten), sonst würden sie zu schmal
const BARS_MAX := 30
## So lange schlägt das Herz der Karte „Knappster Moment“ nach dem Füllen (zwei Schläge), danach steht es
const BEAT_TIME := 2.0

var result: Dictionary = {}
var facts: Dictionary = {}
## In dieser Runde mit dem Daumenstick gespielt: Dann heißt der Hinweis „Tippen“
var touch := false
## Touchgerät (InputPrompts.touch), beim Öffnen und bei jedem Wechsel der Eingabe ermittelt, nicht in jedem Bild: im
## Browser fragt ScreenFit.coarse_pointer JavaScript (Codex-Review zu #75)
var _touch_device := false
## Begann der Druck auf „Weiter“ (button_down) vor dem Ende der Schutzzeit? Dann zählt sein Loslassen nicht (wie
## EndPanel._pressable): Wer während der Einblendung drückt und danach loslässt, umginge sonst GUARD.
var _early_press := false
var playing := false
var time := 0.0
## Karten in der Reihenfolge: je ein Wörterbuch mit kind, head, value (Callable p → Text), unit, foot
var cards: Array = []
var _panels: Array[PanelContainer] = []
var _arts: Array[Control] = []
var _values: Array[Label] = []
var _heads: Array[Label] = []
## Kleine Zeilen unter der Zahl (Einheit, Fuß): Ein Wort breiter als die Karte (lange Waffennamen wie
## „Sonderabschreibung“) bräche sonst mitten im Wort um, dann nehmen sie die kleine Schrift (_fit_lines)
var _lines: Array[Label] = []
## Breitestes unteilbares Stück jeder Zeile in _lines, x in der normalen, y in der kleinen Schrift: einmal beim Aufbau
## gemessen (_measure), nicht in jedem Bild des Einflugs (_layout läuft dort je Bild; Codex-Review zu #72). Neu gemessen,
## wenn die Schrift wechselt (im Web kommt Fusion Pixel nach).
var _widths: Array[Vector2] = []
## Lage jeder Karte ohne Einflug (_layout rechnet sie nur bei Aufbau, Größenänderung und Faltzone)
var _base: Array[Vector2] = []
## Läuft gerade ein Rückblick (AchievementToast hält Meldungen bis danach zurück)
static var rolling := false
## Einstellung (Wunsch von chrizz, 08.12.2026): Rückblick abschaltbar im Untermenü Einstellungen, gilt für das Gerät
const SETTING := "rueckblick"


static func wanted() -> bool:
	return bool(Settings.read(SETTING, true))


static func set_wanted(on: bool) -> void:
	Settings.write(SETTING, on)


## Text des Schalters in den Einstellungen
static func toggle_label() -> String:
	return Lang.t("Rückblick: an") if wanted() else Lang.t("Rückblick: aus")
var _progress := PackedFloat32Array()
## Was je Karte schon geschah: 1 eingeflogen (Ton), 2 gelandet (Einschlag, Funken)
var _stage := PackedInt32Array()
## Alles steht (Karten gefüllt, Einschläge vorbei, „Weiter“ ganz da): advance zählt nur noch die Zeit (Leerlauf, Codex PR #75)
var _still := false
var dim: ColorRect
var title: Label
var hint: Label
## Weiter zum Endfenster, sobald alle Karten stehen (confirm)
var next_button: Button
var fx: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	dim = UiTheme.dim(0.72)
	add_child(dim)
	title = UiTheme.heading(Lang.t("Rückblick"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	hint = UiTheme.label("", 13, UiTheme.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	next_button = UiTheme.button("")
	# Den Fokus nicht nehmen: Enter, Leertaste und A kommen über _input, Klick und Tippen über pressed
	next_button.focus_mode = Control.FOCUS_NONE
	# Flacher als sonst (oben und unten NEXT_PAD statt 6 Pixel Innenabstand): In 600 × 320 steht er unter den Karten,
	# wo vorher nur die Hinweiszeile stand
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var style := UiTheme.make().get_stylebox(state, "Button").duplicate() as StyleBox
		style.content_margin_top = NEXT_PAD
		style.content_margin_bottom = NEXT_PAD
		next_button.add_theme_stylebox_override(state, style)
	next_button.visible = false
	next_button.button_down.connect(func() -> void: _early_press = not ready_to_continue())
	next_button.pressed.connect(_on_next_pressed)
	add_child(next_button)
	fx = Control.new()
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	# Neu anordnen nur bei Größenänderung und Faltzone (iPhone Duo), nicht in jedem Bild
	ScreenRegions.watch(self, _layout)
	InputPrompts.watch(_on_prompts)


## Was der Rückblick erzählt, aus der Runde am Ende gelesen (vor dem Aufräumen). end ist das Ergebnis (Game.summary).
static func facts_of(game: Game, end: Dictionary) -> Dictionary:
	var out := {"won": bool(end.get("won", false)), "time": float(end.get("time", game.time)), "coop": game.players.size() > 1}
	# Knappster Moment: die Figur mit dem wenigsten Leben
	var low: Player = game.players[0]
	for figure in game.players:
		if figure.lowest < low.lowest:
			low = figure
	out["low"] = {"share": low.lowest, "at": low.lowest_at, "hero": low.label()}
	# Waffen aller Figuren, eine Fusion als eine; der härteste Treffer kann auch von einem Teil einer Fusion kommen
	var total := 0.0
	var best: Weapon = null
	for figure in game.players:
		for weapon in figure.inventory.weapons:
			total += weapon.total_damage()
			if best == null or weapon.total_damage() > best.total_damage():
				best = weapon
	# Name und Bild beim Rekord (Game.on_hit), nicht die spätere Entwicklung
	if game.best_hit > 0.0 and game.best_hit_name != "":
		out["hit"] = {"amount": game.best_hit, "name": game.best_hit_name, "icon": game.best_hit_icon}
	if best != null and total > 0.0:
		out["mvp"] = {"damage": best.total_damage(), "share": best.total_damage() / total, "name": best.display_name(),
			"icon": best.icon_name()}
	# Erledigte je Spielminute, die angefangene letzte dazu
	var minutes: Array = []
	var before := 0
	for mark in game.kill_marks:
		minutes.append(mark - before)
		before = mark
	if game.kills > before:
		minutes.append(game.kills - before)
	out["minutes"] = minutes
	return out


## Rückblick zeigen; danach (finished) das Endfenster mit demselben Ergebnis.
func play(end_result: Dictionary, end_facts: Dictionary) -> void:
	result = end_result
	facts = end_facts
	time = 0.0
	playing = true
	rolling = true
	visible = true
	# Eine schon laufende Erfolgsmeldung (vor dem Nachwirken verbucht) kommt erst nach dem Rückblick
	if AchievementToast.instance != null:
		AchievementToast.instance.hold()
	_build()
	_touch_device = InputPrompts.touch()
	_early_press = false
	_still = false
	_label_hint()
	next_button.visible = false
	_layout()
	set_process(true)
	advance(0.0)


## Hart beenden ohne Signal (Hud.hide_panels, neue Runde).
func stop() -> void:
	if not playing:
		return
	playing = false
	rolling = false
	visible = false
	set_process(false)


func finish() -> void:
	if not playing:
		return
	stop()
	finished.emit()


## Bis wann die letzte Karte fertig ist; dann kommt „Weiter“.
func done_at() -> float:
	return T_FIRST + T_EACH * maxf(0.0, cards.size() - 1.0) + T_IN + T_FILL


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not playing:
		return
	time += delta
	if _still:
		return
	dim.modulate.a = clampf(time / 0.25, 0.0, 1.0)
	title.modulate.a = clampf((time - 0.1) / 0.25, 0.0, 1.0)
	# Solange Karten hereinkommen, neu anordnen (Umbrüche und Größen stehen erst nach dem ersten Layout von Godot fest),
	# danach nur noch bei Größenänderung und Faltzone: Stehen alle Karten, steht alles still (Leerlauf)
	if time <= done_at() + 0.1:
		_layout()
	var busy := false
	for k in cards.size():
		var since := time - T_FIRST - T_EACH * k
		var arrive := clampf(since / T_IN, 0.0, 1.0)
		var panel := _panels[k]
		panel.modulate.a = arrive
		if k < _base.size():
			panel.position = _base[k] + Vector2(0.0, roundf((1.0 - _ease_out(arrive)) * RISE))
		var p := _ease_out(clampf((since - T_IN * 0.6) / T_FILL, 0.0, 1.0))
		# Fertige Karten nicht in jedem Bild neu zeichnen (Leerlauf am Rundenende), nur solange sich etwas bewegt
		var moving := p != _progress[k] or _animating(k)
		_progress[k] = p
		_values[k].text = (cards[k]["value"] as Callable).call(p)
		if arrive > 0.0 and _stage[k] < 1:
			_stage[k] = 1
			Sfx.play("pickup", 1.0 + 0.08 * k)
		if p >= 1.0 and _stage[k] < 2:
			_stage[k] = 2
			_land(k)
		if moving:
			_arts[k].queue_redraw()
		busy = busy or moving or p < 1.0
	var done := time >= done_at()
	hint.visible = not done
	if not done:
		hint.modulate.a = clampf((time - SKIP_GUARD) / 0.3, 0.0, 1.0) * 0.85
		return
	if not next_button.visible:
		next_button.text = _next_text()
		next_button.visible = true
		_place_next()
	next_button.modulate.a = clampf((time - done_at()) / GUARD, 0.0, 1.0)
	_still = not busy and next_button.modulate.a >= 1.0 and time > done_at() + 0.1


## Nimmt „Weiter“ an: alle Karten stehen und die Schutzzeit ist um.
func ready_to_continue() -> bool:
	return playing and time >= done_at() + GUARD


func _input(event: InputEvent) -> void:
	if not playing:
		return
	# Gerätewechsel gleich übernehmen: Der Knoten von InputPrompts sieht ein Ereignis nicht mehr, das hier verbraucht
	# wird (_input läuft in umgekehrter Baumreihenfolge), sonst bliebe „Weiter [Leertaste]“ nach dem Griff zum Gamepad
	if InputPrompts.main != null:
		InputPrompts.main.set_pad(InputPrompts.uses_pad(event, InputPrompts.pad))
	var pressed := false
	# Ein Finger kommt auch als nachgebildeter Mausklick: nur einmal zählen (wie HeroCard), sonst überspringt ein Tipp
	# die Karten und schließt sie gleich mit
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var done := time >= done_at()
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		# Stehen alle Karten, zählt nur ein Klick oder Tipp auf „Weiter“ (der Knopf bekommt ihn selbst, beim Tippen als
		# nachgebildeten Mausklick); daneben geschieht nichts
		if done:
			return
		if event is InputEventMouseButton:
			pressed = event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]
		else:
			pressed = event.pressed
	elif event.is_action_pressed("ui_accept"):
		pressed = true
	elif event.is_action_pressed("ui_cancel"):
		# Esc und B zeigen nur alles, weiter geht es mit „Weiter“
		pressed = true
		if done:
			if is_inside_tree():
				get_viewport().set_input_as_handled()
			return
	if not pressed:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()
	if done:
		confirm()
	else:
		press()


## Ein Druck, solange Karten hereinkommen: alles sofort zeigen (ohne die Töne nachzuholen). Weiter geht es erst mit
## confirm; ab hier läuft die Schutzzeit.
func press() -> void:
	if not playing or time < SKIP_GUARD or time >= done_at():
		return
	for k in cards.size():
		_stage[k] = 2
	time = done_at()
	advance(0.0)


## „Weiter“ (Knopf, Enter, Leertaste, A): zum Endfenster, sobald alle Karten stehen und die Schutzzeit um ist.
func confirm() -> void:
	if ready_to_continue():
		finish()


## Klick oder Tippen auf „Weiter“: nur, wenn auch der Druck erst nach der Schutzzeit begann.
func _on_next_pressed() -> void:
	var early := _early_press
	_early_press = false
	if not early:
		confirm()


# ---------------------------------------------------------------------------
# Karten

func _build() -> void:
	# Erst aus dem Baum: Eine alte Fläche, die noch zeichnet, zeichnete sonst über _arts in die neue (zweiter Rückblick)
	for panel in _panels:
		remove_child(panel)
		panel.queue_free()
	_panels.clear()
	_arts.clear()
	_values.clear()
	_heads.clear()
	_lines.clear()
	cards = _cards_for(facts)
	_progress.resize(cards.size())
	_progress.fill(0.0)
	_stage.resize(cards.size())
	_stage.fill(0)
	for k in cards.size():
		var card: Dictionary = cards[k]
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.custom_minimum_size = Vector2(CARD_WIDTH, 0)
		var gold: bool = card["kind"] == "mvp"
		panel.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PANEL, UiTheme.GOLD if gold else UiTheme.EDGE, 1, 6))
		var list := VBoxContainer.new()
		list.add_theme_constant_override("separation", 2)
		list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(list)
		var head := UiTheme.label(card["head"], 13, UiTheme.GOLD if gold else UiTheme.CYAN, true)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(head)
		_heads.append(head)
		var art := Control.new()
		art.custom_minimum_size = Vector2(0, ART_HEIGHT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.draw.connect(_draw_art.bind(k))
		list.add_child(art)
		var value := UiTheme.label("", 26, UiTheme.GOLD if gold or card["kind"] == "hit" else UiTheme.INK, true, 4)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		# Breite Zahlen sprengen die Karte nicht (amount_text kürzt ab 100.000)
		value.clip_text = true
		list.add_child(value)
		for line in [card["unit"], card["foot"]]:
			if str(line) == "":
				continue
			var small := UiTheme.label(str(line), 13, UiTheme.MUTED if line == card["unit"] else UiTheme.INK)
			small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(small)
			_lines.append(small)
		add_child(panel)
		move_child(panel, fx.get_index())
		_panels.append(panel)
		_arts.append(art)
		_values.append(value)
	_measure()
	for font in [Art.font(), Art.small()]:
		if not (font as Font).changed.is_connected(_font_changed):
			(font as Font).changed.connect(_font_changed, CONNECT_DEFERRED)


## Breiteste Stücke der kleinen Zeilen für _fit_lines.
func _measure() -> void:
	_widths.clear()
	for line in _lines:
		_widths.append(Vector2(_widest(line.text, Art.font(), Art.text_size()), _widest(line.text, Art.small(), Art.small_size())))


func _font_changed() -> void:
	_measure()
	if visible:
		_layout()


## Die Karten zu den Werten: nur, was die Runde hergibt.
static func _cards_for(data: Dictionary) -> Array:
	var out: Array = []
	var coop: bool = data.get("coop", false)
	var low: Dictionary = data.get("low", {})
	if not bool(data.get("won", false)):
		var end := float(data.get("time", 0.0))
		out.append({"kind": "held", "head": Lang.t("Durchgehalten"), "share": clampf(end / Game.RUN_LENGTH, 0.0, 1.0),
			"value": func(p: float) -> String: return Fmt.clock(end * p),
			"unit": Lang.t("%s des Arbeitstags") % _glue(_share_text(minf(end / Game.RUN_LENGTH, 1.0))),
			"foot": Lang.t("Noch %s bis Feierabend.") % _glue(Fmt.office_left(end)) if end < Game.RUN_LENGTH else ""})
	elif not low.is_empty():
		var share := float(low["share"])
		var at := float(low["at"])
		var foot := Lang.t("Kein Kratzer!")
		if at >= 0.0:
			foot = Lang.t("%s um %s Uhr") % [low["hero"], Fmt.clock(at)] if coop else Lang.t("um %s Uhr") % Fmt.clock(at)
		out.append({"kind": "low", "head": Lang.t("Knappster Moment"), "share": share,
			"value": func(p: float) -> String: return _share_text(lerpf(1.0, share, p)),
			"unit": Lang.t("Leben übrig"), "foot": foot})
	if data.has("hit"):
		var hit: Dictionary = data["hit"]
		var amount := float(hit["amount"])
		out.append({"kind": "hit", "head": Lang.t("Härtester Treffer"), "icon": hit["icon"],
			"value": func(p: float) -> String: return amount_text(amount * p),
			"unit": Lang.t("Schaden"), "foot": hit["name"]})
	if data.has("mvp"):
		var mvp: Dictionary = data["mvp"]
		var damage := float(mvp["damage"])
		out.append({"kind": "mvp", "head": Lang.t("Top-Performer"), "icon": mvp["icon"], "share": float(mvp["share"]),
			"value": func(p: float) -> String: return amount_text(damage * p),
			"unit": Lang.t("%s des Schadens") % _glue(_share_text(float(mvp["share"]))), "foot": mvp["name"]})
	var minutes: Array = data.get("minutes", [])
	if minutes.size() >= 2:
		var shown := minutes.slice(maxi(0, minutes.size() - BARS_MAX))
		var offset := minutes.size() - shown.size()
		var best := 0
		for k in shown.size():
			if int(shown[k]) > int(shown[best]):
				best = k
		var peak := int(shown[best])
		var start := float(offset + best) * 60.0
		# Die angefangene letzte Minute endet mit der Runde, nicht danach
		var stop := start + 60.0
		if data.has("time"):
			stop = minf(stop, float(data["time"]))
		out.append({"kind": "phase", "head": Lang.t("Stärkste Phase"), "bars": shown, "best": best,
			"value": func(p: float) -> String: return Fmt.integer(roundf(peak * p)),
			"unit": Lang.t("erledigt"), "foot": Lang.t("%s bis %s Uhr") % [Fmt.clock(start), Fmt.clock(stop)]})
	return out


## Große Zahlen kurz: bis 99.999 ganz, darüber wie die Tokens („1,9 Mio.“), sonst passt die Karte nicht.
static func amount_text(value: float) -> String:
	if value < 100000.0:
		return Fmt.integer(roundf(value))
	return Fmt.tokens(value / 1000.0)


## Anteil als ganze Prozent ohne Vorzeichen: 0.04 → „4 %“ bzw. „4%“.
static func _share_text(share: float) -> String:
	return "%d%s%%" % [roundi(share * 100.0), "" if Lang.point_numbers() else " "]


## Zahl und Einheit in einer Zeile („4 Std. 26 Min.“, „53 %“): Leerzeichen geschützt, bei Chinesisch und Japanisch dazu
## ein Wortverbinder zwischen allen Zeichen; dort darf Godot sonst zwischen je zwei Schriftzeichen umbrechen
## („定時まであと4時間26 / 分。“, Review zu #72).
static func _glue(text: String) -> String:
	var out := text.replace(" ", NBSP)
	if not Lang.cjk():
		return out
	var chars := PackedStringArray()
	for ch in out:
		chars.append(ch)
	return WORD_JOINER.join(chars)


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


## Karten gleich hoch in einer Reihe, mittig; Überschrift darüber, Hinweis bzw. „Weiter“ darunter. Mit Faltzone (iPhone Duo halb
## geöffnet) die Karten auf beide Seiten verteilt (links die erste Hälfte), Überschrift und Hinweis auf der breiteren.
func _layout() -> void:
	var count := cards.size()
	if count == 0 or _panels.size() != count:
		return
	var fold := ScreenRegions.fold_in(self)
	var left_count := count
	var halves: Array[Rect2] = [Rect2(Vector2.ZERO, size)]
	if fold.has_area():
		halves = [Rect2(0, 0, maxf(0.0, fold.position.x - ScreenRegions.GAP), size.y),
			Rect2(fold.end.x + ScreenRegions.GAP, 0, maxf(0.0, size.x - fold.end.x - ScreenRegions.GAP), size.y)]
		left_count = 1 if count == 1 else ceili(count / 2.0)
	var width := CARD_WIDTH
	for half in halves.size():
		var n := left_count if half == 0 else count - left_count
		if n > 0:
			width = minf(width, floorf((halves[half].size.x - GAP * (n + 1)) / n))
	# Überschriften gleich hoch (eine bricht um, dann alle zwei Zeilen), damit die Bewegungen auf einer Linie stehen
	_fit_lines(width - 12.0)
	var head := 0.0
	for k in count:
		_panels[k].custom_minimum_size.x = width
		_heads[k].custom_minimum_size.y = 0.0
		_heads[k].size.x = width - 12.0
		head = maxf(head, _heads[k].get_combined_minimum_size().y)
	var height := 0.0
	for k in count:
		_heads[k].custom_minimum_size.y = head
		height = maxf(height, _panels[k].get_combined_minimum_size().y)
	var title_height := title.get_combined_minimum_size().y
	# Platz für den höheren von Hinweis und Knopf, damit die Karten beim Wechsel nicht springen
	var hint_height := maxf(hint.get_combined_minimum_size().y, next_button.get_combined_minimum_size().y)
	var space := SPACE
	if title_height + height + hint_height + 2.0 * SPACE + 2.0 * SPACE > size.y:
		space = SPACE_TIGHT
	var total := title_height + space + height + space + hint_height
	var top := floorf(maxf(2.0, (size.y - total) / 2.0))
	var side := ScreenRegions.side(Rect2(Vector2.ZERO, size), fold)
	title.position = Vector2(side.position.x, top)
	title.size = Vector2(side.size.x, title_height)
	_base.resize(count)
	for half in halves.size():
		var first := 0 if half == 0 else left_count
		var n := left_count if half == 0 else count - left_count
		if n <= 0:
			continue
		var row := width * n + GAP * (n - 1)
		var left := floorf(halves[half].position.x + (halves[half].size.x - row) / 2.0)
		for i in n:
			var k := first + i
			_panels[k].size = Vector2(width, height)
			_base[k] = Vector2(left + (width + GAP) * i, top + title_height + space)
			_panels[k].position = _base[k]
	hint.position = Vector2(side.position.x, top + title_height + space + height + space)
	hint.size = Vector2(side.size.x, hint_height)
	_place_next()
	for art in _arts:
		art.queue_redraw()


## „Weiter“ mittig unter den Karten, wo sonst der Hinweis steht (mit Faltzone auf der breiteren Seite).
func _place_next() -> void:
	var wide := next_button.get_combined_minimum_size()
	next_button.size = wide
	next_button.position = Vector2(floorf(hint.position.x + (hint.size.x - wide.x) / 2.0), hint.position.y)


## Kleine Schrift für Zeilen mit einem Wort, das nicht in die Breite passt; passt es auch so nicht (schmale Karten neben
## der Faltzone), ohne Umbruch mit „…“ gekürzt.
func _fit_lines(inner: float) -> void:
	if _widths.size() != _lines.size():
		_measure()
	for k in _lines.size():
		var line := _lines[k]
		var mode := 0
		if _widths[k].x > inner:
			mode = 2 if _widths[k].y > inner else 1
		# Nur bei einem Wechsel umstellen, sonst ordnet Godot in jedem Bild neu
		if line.has_meta("fit") and int(line.get_meta("fit")) == mode:
			continue
		line.set_meta("fit", mode)
		if mode == 0:
			line.remove_theme_font_override("font")
			line.remove_theme_font_size_override("font_size")
		else:
			line.add_theme_font_override("font", Art.small())
			line.add_theme_font_size_override("font_size", Art.small_size())
		line.autowrap_mode = TextServer.AUTOWRAP_OFF if mode == 2 else TextServer.AUTOWRAP_WORD_SMART
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if mode == 2 else TextServer.OVERRUN_NO_TRIMMING
		line.clip_text = mode == 2


static func _widest(text: String, font: Font, font_size: int) -> float:
	var widest := 0.0
	for word in _words(text):
		widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest


## Stücke, zwischen denen Godot umbrechen darf: Leerzeichen, und vor jedem chinesischen oder japanischen Schriftzeichen
## (dort stehen keine Leerzeichen; „定時まであと4時間2分。“ war sonst ein Wort und wurde mit „…“ gekürzt), außer hinter
## einem Wortverbinder (_glue). Geschützte Leerzeichen trennen nicht.
static func _words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for word in text.split(" ", false):
		var piece := ""
		for ch in word:
			if ch.unicode_at(0) >= 0x2E80 and piece != "" and not piece.ends_with(WORD_JOINER):
				out.append(piece)
				piece = ""
			piece += ch
		out.append(piece)
	return out


## Bewegt sich in Karte k noch etwas nach dem Füllen: Strahlen nach dem Einschlag, das Herz schlägt ein paar Mal.
func _animating(k: int) -> bool:
	if _progress[k] < 1.0:
		return false
	var since := time - _landed_at(_arts[k])
	match str(cards[k]["kind"]):
		"hit":
			return since < 0.6
		"low":
			# etwas länger als gezeichnet, damit das stehende Herz noch einmal gezeichnet wird
			return since < BEAT_TIME + 0.1
	return false


## Gelandet: Einschlag beim härtesten Treffer, Funken bei Top-Performer und stärkster Phase.
func _land(k: int) -> void:
	var kind: String = cards[k]["kind"]
	var value := _values[k]
	var center := value.global_position - global_position + value.size / 2.0
	match kind:
		"hit":
			Sfx.play("hit", 0.6)
			Glitter.flash(fx, center, Vector2(96, 48), Color(1.0, 0.75, 0.3, 0.9), 0.45, 2.2)
			Glitter.sparks(fx, center, 12, 6.0, Vector2(26, 52), 0.6, 0.55, value.size.x * 0.3)
			value.pivot_offset = value.size / 2.0
			value.scale = Vector2(1.6, 1.6)
			if value.is_inside_tree():
				value.create_tween().tween_property(value, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		"mvp":
			Sfx.play("levelup", 1.2)
			Glitter.sparks(fx, center, 10, 5.0, Vector2(20, 40), 0.5, 0.6, value.size.x * 0.3)
		"phase":
			var art := _arts[k]
			var spot := art.global_position - global_position + _bar_rect(k, int(cards[k]["best"]), 1.0).get_center()
			Glitter.flash(fx, spot, Vector2(28, 40), Color(1.0, 0.85, 0.35, 0.8), 0.4)
		"low", "held":
			Sfx.play("chest", 1.1)


# ---------------------------------------------------------------------------
# Zeichnen der Bewegung je Karte (Spielpixel, ganzzahlig)

func _draw_art(k: int) -> void:
	var art := _arts[k]
	var card: Dictionary = cards[k]
	var p := _progress[k]
	var w := art.size.x
	match str(card["kind"]):
		"low":
			_draw_health(art, w, p, float(card["share"]))
		"held":
			_draw_day(art, w, p, float(card["share"]))
		"hit":
			_draw_hit(art, w, p, str(card["icon"]))
		"mvp":
			_draw_mvp(art, w, p, str(card["icon"]), float(card["share"]))
		"phase":
			_draw_bars(art, k, p)


## Lebensbalken, der aufs wenigste Leben herunterläuft, die Farbe von grün nach rot; ein Herz links.
func _draw_health(art: Control, w: float, p: float, share: float) -> void:
	var left := lerpf(1.0, share, p)
	var bar := Rect2(roundf(w * 0.18), 14, roundf(w * 0.72), 12)
	art.draw_rect(bar, UiTheme.SHADOW)
	var fill := bar.grow(-2.0)
	fill.size.x = maxf(1.0, roundf(fill.size.x * left))
	var tone := UiTheme.GREEN.lerp(UiTheme.RED, clampf((1.0 - left) / 0.8, 0.0, 1.0))
	art.draw_rect(fill, tone)
	art.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), tone.lightened(0.35))
	UiTheme.outline(art, bar, UiTheme.EDGE)
	# Herz aus Rechtecken, schlägt ruhig (unter 3 Hz) ein paar Mal, sobald der Balken unten ist, dann steht es
	var since := time - _landed_at(art)
	var beat := 1.0 + (0.15 * absf(sin(since * PI * 2.0)) if p >= 1.0 and since < BEAT_TIME else 0.0)
	_draw_heart(art, Vector2(roundf(w * 0.09), 20), roundf(2.0 * beat), tone)


func _draw_heart(art: Control, center: Vector2, unit: float, color: Color) -> void:
	var rows := [[1, 1, 0, 1, 1], [1, 1, 1, 1, 1], [1, 1, 1, 1, 1], [0, 1, 1, 1, 0], [0, 0, 1, 0, 0]]
	var origin := center - Vector2(2.5, 2.5) * unit
	for y in rows.size():
		for x in 5:
			if rows[y][x]:
				art.draw_rect(Rect2(origin + Vector2(x, y) * unit, Vector2(unit, unit)), color)


## Arbeitstag von 9 bis 17 Uhr mit Strichen je Stunde, füllt sich bis zum Ende der Runde; dort eine rote Marke.
func _draw_day(art: Control, w: float, p: float, share: float) -> void:
	var bar := Rect2(roundf(w * 0.08), 14, roundf(w * 0.84), 12)
	art.draw_rect(bar, UiTheme.SHADOW)
	var fill := bar.grow(-2.0)
	var full := fill.size.x
	fill.size.x = maxf(1.0, roundf(full * share * p))
	art.draw_rect(fill, UiTheme.CYAN.darkened(0.25))
	for hour in range(1, 8):
		var x := roundf(bar.position.x + 2.0 + full * hour / 8.0)
		art.draw_rect(Rect2(x, bar.position.y + 2, 1, 3), UiTheme.EDGE)
	UiTheme.outline(art, bar, UiTheme.EDGE)
	if p >= 1.0:
		var x := fill.position.x + fill.size.x
		art.draw_rect(Rect2(x - 1, bar.position.y - 4, 2, bar.size.y + 8), UiTheme.RED)


## Bild der Waffe; nach dem Einschlag Strahlen ringsum.
func _draw_hit(art: Control, w: float, p: float, icon: String) -> void:
	var texture := Art.icon(icon)
	var side := 32.0
	var spot := Vector2(roundf((w - side) / 2.0), roundf((ART_HEIGHT - side) / 2.0))
	if p >= 1.0:
		var center := spot + Vector2(side, side) / 2.0
		var burst := clampf(1.0 - (time - _landed_at(art)) / 0.5, 0.0, 1.0)
		var reach := 20.0 + 6.0 * burst
		var lines := PackedVector2Array()
		for ray in 8:
			var direction := Vector2.from_angle(TAU * ray / 8.0 + PI / 8.0)
			lines.append(center + direction * 18.0)
			lines.append(center + direction * reach)
		art.draw_multiline(lines, Color(UiTheme.GOLD, 0.5 + 0.5 * burst), 2.0)
	if texture != null:
		# Schlägt ein: kommt groß und rückt auf seine Größe
		var grow := 1.0 + (1.0 - p) * 0.6
		var drawn := side * grow
		art.draw_texture_rect(texture, Rect2(spot - Vector2(drawn - side, drawn - side) / 2.0, Vector2(drawn, drawn)), false,
			Color(1, 1, 1, clampf(p * 3.0, 0.0, 1.0)))


## Wann die Karte dieser Fläche gelandet ist (für das Abklingen der Strahlen).
func _landed_at(art: Control) -> float:
	var k := _arts.find(art)
	return T_FIRST + T_EACH * k + T_IN * 0.6 + T_FILL


## Bild der Waffe mit Krone darüber, darunter ihr Anteil am Schaden als Balken.
func _draw_mvp(art: Control, w: float, p: float, icon: String, share: float) -> void:
	var texture := Art.icon(icon)
	var side := 24.0
	var spot := Vector2(roundf((w - side) / 2.0), 7)
	if texture != null:
		art.draw_texture_rect(texture, Rect2(spot, Vector2(side, side)), false)
	# Krone senkt sich auf das Bild
	var drop := roundf((1.0 - p) * -8.0)
	var crown := Vector2(spot.x + 5, maxf(0.0, spot.y - 7 + drop))
	if p > 0.0:
		var gold := Color(UiTheme.GOLD, clampf(p * 2.0, 0.0, 1.0))
		art.draw_rect(Rect2(crown + Vector2(0, 3), Vector2(14, 3)), gold)
		for tip in [0, 6, 12]:
			art.draw_rect(Rect2(crown + Vector2(tip, 0), Vector2(2, 3)), gold)
		art.draw_rect(Rect2(crown + Vector2(6, 4), Vector2(2, 1)), UiTheme.RED)
	var bar := Rect2(roundf(w * 0.15), 34, roundf(w * 0.7), 5)
	art.draw_rect(bar, UiTheme.SHADOW)
	art.draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2(maxf(0.0, roundf((bar.size.x - 2.0) * share * p)), 3)), UiTheme.GOLD)


## Lage der Säule i der stärksten Phase bei Höhe h (0 bis 1 des Größten).
func _bar_rect(k: int, i: int, h: float) -> Rect2:
	var bars: Array = cards[k]["bars"]
	var w := _arts[k].size.x
	var n := bars.size()
	var step := floorf((w - 8.0) / n)
	var thick := maxf(1.0, step - 1.0)
	var left := roundf((w - step * n) / 2.0)
	var peak := 1.0
	for v in bars:
		peak = maxf(peak, float(v))
	var tall := maxf(1.0, roundf((ART_HEIGHT - 6.0) * float(bars[i]) / peak * h))
	return Rect2(left + step * i, ART_HEIGHT - 2.0 - tall, thick, tall)


## Säulen wachsen nacheinander von links; die stärkste gold, die anderen gedämpft.
func _draw_bars(art: Control, k: int, p: float) -> void:
	var bars: Array = cards[k]["bars"]
	var best := int(cards[k]["best"])
	var n := bars.size()
	var w := art.size.x
	art.draw_rect(Rect2(2, ART_HEIGHT - 2.0, w - 4.0, 1), UiTheme.EDGE)
	for i in n:
		var grow := clampf(p * 1.6 - float(i) / n * 0.6, 0.0, 1.0)
		if grow <= 0.0:
			continue
		var rect := _bar_rect(k, i, _ease_out(grow))
		art.draw_rect(rect, UiTheme.GOLD if i == best and p >= 1.0 else UiTheme.CYAN.darkened(0.35))


# ---------------------------------------------------------------------------

## Mit dem Daumenstick gespielt oder am Touchgerät (ohne Gamepad): ohne Taste, man tippt.
func _touching() -> bool:
	return (touch and not InputPrompts.pad) or _touch_device


## Eingabe gewechselt (Gamepad, Tastatur, Finger): Gerät neu ermitteln, Hinweis und „Weiter“ neu beschriften.
func _on_prompts() -> void:
	if not playing:
		return
	_touch_device = InputPrompts.touch()
	hint.text = _hint_text()
	if next_button.visible:
		next_button.text = _next_text()
		_place_next()


func _hint_text() -> String:
	if _touching():
		return Lang.t("Tippen zum Überspringen")
	return Lang.t("Überspringen") + "  " + InputPrompts.key(Lang.t("Leertaste"), "A")


## Beschriftung von „Weiter“ mit Tastenhinweis wie sonst bei Knöpfen (Leertaste bzw. A), am Touchgerät ohne.
func _next_text() -> String:
	return Lang.t("Weiter") + ("" if _touching() else "  " + InputPrompts.key(Lang.t("Leertaste"), "A"))


func _label_hint() -> void:
	hint.visible = true
	hint.text = _hint_text()
