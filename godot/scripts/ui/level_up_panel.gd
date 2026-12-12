class_name LevelUpPanel
extends Control
## Stufenaufstieg: drei (mit Glück vier) Angebote als Karten nebeneinander (OptionCard, seit 0.35, Wunsch von chrizz
## 29.11.2026: „upgrads bitte als cards“; bis dahin eine Liste in einer Tafel), darüber Titel und Hinweis, darunter Neu
## würfeln. Die Karten kommen nacheinander herein wie ausgeteilt; Breite und Höhe richten sich nach dem Bildschirm und der
## Zahl der Angebote (_layout), vom iPhone (600 × 320 Spielpixel) bis zum iPad und 21:9. Die Extras stehen rechts (sie
## kommen schon so sortiert, Inventory.upgrades_first). Die ersten Augenblicke nach dem Öffnen zählen keine Eingaben,
## damit niemand aus Versehen wählt, der gerade läuft. Online läuft die Runde weiter: Dann ist der Hintergrund nur leicht
## abgedunkelt, und statt des Hinweises läuft die Zeit herunter, bis der Autopilot wählt.
## Bedienung: Klick oder Tippen wählt, Enter die Karte mit Fokus, Pfeile und Steuerkreuz wechseln links und rechts und nach
## unten zu Neu würfeln, die Ziffern 1 bis 4 wählen direkt.

signal chosen(index: int)
signal reroll_requested

## Schutzzeit nach dem Öffnen, so lang wie das Austeilen der Karten: Wer gerade noch lief, wählt nicht aus Versehen;
## länger (bis 0.17.5 waren es 400 ms) fühlte es sich träge an. Mit dem Finger länger: Wer den Stick gerade losgelassen hat
## und gleich wieder tippt, träfe sonst eine Karte (Recherche zur iOS-Steuerung, 0,3 bis 0,5 s).
const GUARD_MS := 250
const GUARD_TOUCH_MS := 400
## Hintergrund: abgedunkelt, wenn die Runde steht; online (sie läuft weiter) nur leicht. Seit den Karten etwas dunkler
## (bis 0.34 waren es 0,55): Ohne Tafel in der Mitte schimmerten Ansagen und Uhr zwischen den Karten durch
const SHADE := 0.65
const SHADE_ONLINE := 0.3
## Abstand zum Rand oben und unten, seitlich (mit Faltzone mehr), zwischen Titel, Hinweis, Karten und Knopf, zwischen den
## Karten
const EDGE := 4.0
const SIDE := 6.0
const FOLD_EDGE := 9.0
const SPACING := 3
const CARD_GAP := 8
## Karten höchstens WIDE mal die Breite des Bildschirms breit, zwischen MIN_WIDTH und MAX_WIDTH; so hoch, wie der
## längste Text braucht (und SLACK Luft), mindestens MIN_ASPECT mal die Breite (sonst wirken kurze Angebote gequetscht)
const WIDE := 0.26
const MIN_WIDTH := 150.0
## Schmaler wird keine Karte wegen einer Faltzone: Bleibt auf einer Seite weniger, ist es keine echte Falte (fit_cards)
const FOLD_MIN := 60.0
const MAX_WIDTH := 186.0
const MIN_ASPECT := 1.2
const SLACK := 8.0
## So breit dürfen Karten werden, wenn ihr Text sonst nicht in die Höhe passt
const STRETCH_WIDTH := 220.0
## Band hinter Titel und Hinweis (die Runde läuft dahinter sichtbar weiter): dunkel, zu den Seiten auslaufend; darin
## eine goldene Linie mit Raute unten im Titel (im Raum unter seiner Grundlinie)
const BAND := Color("#0b0d18")
const BAND_ALPHA := 0.9
## Austeilen: von so weit unten, je Karte so lange; zusammen nie länger als die Schutzzeit
const DEAL_DROP := 18.0
const DEAL_TIME := 0.12

var shade: ColorRect
## Band hinter Titel und Hinweis (zeichnet sich nach jedem Einsortieren der Spalte neu)
var band: Control
var column: VBoxContainer
var title: Label
var hint: Label
## Reihe der Karten (lässt mit Faltzone eine Lücke über der Falte); je Karte ein Platz, in dem sie sich bewegen kann
var row: FoldRow
var cards: Array[OptionCard] = []
var reroll_button: Button
var opened_at := 0
var rerolls := 0
var tween: Tween
## Online: Zeitpunkt (ms), zu dem der Autopilot wählt; 0 ohne Zeitgrenze
var until := 0
var shown_left := -1
## Größe der Karten und ob ihre Beschreibungen in der kleinen Schrift stehen (_layout)
var card_size := Vector2.ZERO
var small_text := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade = UiTheme.dim(SHADE)
	add_child(shade)
	band = Control.new()
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(_draw_band)
	add_child(band)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", SPACING)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.sort_children.connect(band.queue_redraw)
	center.add_child(column)
	# Ohne Tafel dahinter: Titel mit Kontur, Hinweis mit Schatten, dazu das Band, damit beide auch über der laufenden
	# Runde (Uhr, Ansagen) lesbar bleiben
	title = UiTheme.title("")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", Art.outline(6))
	column.add_child(title)
	hint = UiTheme.shadow(UiTheme.label("", 13, UiTheme.MUTED))
	hint.add_theme_font_override("font", OptionCard.font("regular"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	row = FoldRow.new()
	row.add_theme_constant_override("separation", CARD_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	# Neu würfeln mittig, mit Faltzone daneben (FoldRow mit einem Knopf)
	var foot := FoldRow.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(foot)
	reroll_button = UiTheme.button("")
	reroll_button.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - opened_at >= _guard():
			reroll_requested.emit())
	foot.add_child(reroll_button)
	visible = false
	InputPrompts.watch(_label_reroll)
	ScreenRegions.watch(self, _layout)


## who ist im Koop die Figur, die gerade wählt; ihr Name steht in ihrer Farbe über den Angeboten. limit (online):
## so viele Sekunden, bis der Autopilot wählt; die Runde läuft derweil weiter.
func open(level: int, options: Array[Dictionary], rerolls_left: int, who: Player = null, limit: float = 0.0) -> void:
	rerolls = rerolls_left
	until = Time.get_ticks_msec() + roundi(limit * 1000.0) if limit > 0.0 else 0
	shown_left = -1
	shade.color.a = SHADE_ONLINE if limit > 0.0 else SHADE
	if until > 0:
		_count_down()
	elif who == null:
		hint.text = Lang.t("Kontextfenster voll. Wähle ein Upgrade:")
	else:
		hint.text = Lang.t("Kontextfenster voll. %s wählt ein Upgrade:") % who.label()
	hint.add_theme_color_override("font_color", who.color() if who != null else UiTheme.MUTED)
	for child in row.get_children():
		if child != row.spacer:
			row.remove_child(child)
			child.queue_free()
	cards.clear()
	for k in options.size():
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot)
		var card := OptionCard.new()
		card.setup(k, options[k])
		card.picked.connect(_pick.bind(k))
		card.focus_entered.connect(_focused.bind(card))
		slot.add_child(card)
		cards.append(card)
	_link_focus()
	title.text = Lang.t("Stufe %d!") % level
	_label_reroll()
	reroll_button.disabled = rerolls <= 0
	visible = true
	_layout()
	_deal()
	opened_at = Time.get_ticks_msec()
	if is_inside_tree() and not cards.is_empty():
		# Erst im nächsten Augenblick; kommt bis dahin schon das nächste Angebot (Bots, zwei Stufen auf einmal), ist die
		# Karte nicht mehr da
		var first := cards[0]
		(func() -> void:
			if is_instance_valid(first) and first.is_inside_tree():
				first.grab_focus()).call_deferred()


## Größe der Karten aus dem Platz (fit_cards): was unter Titel und Hinweis und über dem Knopf bleibt.
func _layout() -> void:
	if cards.is_empty() or size.x <= 0.0:
		return
	var fixed := 2.0 * EDGE + title.get_combined_minimum_size().y + hint.get_combined_minimum_size().y \
		+ reroll_button.get_combined_minimum_size().y + 3.0 * SPACING + OptionCard.OVERHANG + OptionCard.STACK
	var fit := fit_cards(cards, size.x, size.y - fixed, ScreenRegions.fold_in(self))
	card_size = fit["size"]
	small_text = fit["small"]
	place_cards(cards, card_size, small_text, tween != null and tween.is_running())


## Größe der Karten (auch für den Koffer, ChestPanel): so breit, wie nebeneinander in die Bildbreite view_width passt
## (höchstens WIDE mal die Bildbreite, mit Faltzone fold um die Falte schmaler); so hoch, wie die Karte mit dem meisten
## Text braucht (mindestens MIN_ASPECT mal die Breite), und nie höher als available. Passt eine Beschreibung so nicht,
## stehen alle in der kleinen Schrift (gleich in allen Karten); was dann noch nicht passt, kürzt die Karte selbst.
## {"size": Vector2, "small": bool}
static func fit_cards(cards_: Array[OptionCard], view_width: float, available: float,
		fold: Rect2 = Rect2()) -> Dictionary:
	var count := cards_.size()
	var room_width := floorf((view_width - 2.0 * SIDE - (count - 1) * CARD_GAP) / count)
	if fold.has_area():
		# Faltzone (iPhone Duo halb geöffnet): Die Reihe lässt über der Falte eine Lücke (FoldRow), auf die breitere Seite
		# kommt die größere Hälfte der Karten. FoldRow will 8 Pixel zum Rand und rückt beide Seiten gleich weit, dafür ein
		# Pixel Reserve
		var left := fold.position.x - ScreenRegions.GAP - FOLD_EDGE
		var right := view_width - fold.end.x - ScreenRegions.GAP - FOLD_EDGE
		var more := ceili(count / 2.0)
		var fewer := count - more
		var split := floorf((maxf(left, right) - (more - 1) * CARD_GAP) / more)
		if fewer > 0:
			split = minf(split, floorf((minf(left, right) - (fewer - 1) * CARD_GAP) / fewer))
		# Letzte Sicherung gegen Karten ohne Breite: Mit Faltzonen nur in der Mitte (ScreenRegions.INNER) und mindestens 600
		# Spielpixeln Breite kommt das nicht vor
		if split >= FOLD_MIN:
			room_width = split
	var width := floorf(minf(clampf(view_width * WIDE, MIN_WIDTH, MAX_WIDTH), room_width))
	# Reicht die Höhe nicht (iPhone), werden die Karten breiter, so weit es geht, bevor die Schrift kleiner wird
	if _tallest(cards_, width) + SLACK > available and room_width > width:
		width = minf(room_width, STRETCH_WIDTH)
	var height := floorf(minf(available, maxf(_tallest(cards_, width) + SLACK, width * MIN_ASPECT)))
	var fitted := Vector2(width, height)
	var small := false
	if DetailFit.can_shrink():
		for card in cards_:
			small = small or not card.fits(fitted, false)
	return {"size": fitted, "small": small}


## Karten in ihre Plätze setzen (auch beim Koffer): Größe und Schrift, der Platz so groß wie die Karte samt Raute darüber
## und Kante darunter. Während des Austeilens (dealing) bleibt die Lage beim Tween.
static func place_cards(cards_: Array[OptionCard], size_: Vector2, small: bool, dealing: bool) -> void:
	for card in cards_:
		card.arrange(size_, small)
		(card.get_parent() as Control).custom_minimum_size = Vector2(size_.x, OptionCard.OVERHANG + size_.y + OptionCard.STACK)
		if not dealing:
			card.position = Vector2(0.0, OptionCard.OVERHANG)


func _draw_band() -> void:
	draw_band(band, title, hint)


## Band hinter Titel und Hinweis über die ganze Breite, zu den Seiten auslaufend (auch beim Koffer)
static func draw_band(band_: Control, title_: Label, hint_: Label) -> void:
	var origin := band_.get_global_rect().position
	var top := title_.get_global_rect().position.y - origin.y - EDGE
	var bottom := hint_.get_global_rect().end.y - origin.y + EDGE
	var width := band_.size.x
	var steps := 24
	var fade := minf(width * 0.25, 160.0)
	var strip := fade / steps
	for k in steps:
		var alpha := BAND_ALPHA * (k + 0.5) / steps
		band_.draw_rect(Rect2(strip * k, top, strip, bottom - top), Color(BAND, alpha))
		band_.draw_rect(Rect2(width - strip * (k + 1), top, strip, bottom - top), Color(BAND, alpha))
	band_.draw_rect(Rect2(fade, top, width - 2.0 * fade, bottom - top), Color(BAND, BAND_ALPHA))
	# Goldene Linie unten im Titel, nach außen blasser, mit kleiner Raute in der Mitte
	var middle := floorf(width / 2.0)
	var reach := minf(width / 2.0 - 8.0, 150.0)
	# Unter der Grundlinie im Titel; Fusion Pixel füllt seine Zeile fast ganz, dort knapp darunter
	var y := title_.get_global_rect().end.y - origin.y + (1.0 if Lang.cjk() else -3.0)
	var parts := 10
	for k in parts:
		var alpha := 0.9 * (1.0 - float(k) / parts)
		var from := 4.0 + (reach - 4.0) * k / parts
		var to := 4.0 + (reach - 4.0) * (k + 1) / parts
		band_.draw_rect(Rect2(middle + from, y, to - from, 1.0), Color(UiTheme.GOLD, alpha))
		band_.draw_rect(Rect2(middle - to, y, to - from, 1.0), Color(UiTheme.GOLD, alpha))
	for k in 3:
		band_.draw_rect(Rect2(middle - 1.0 - k, y - 2.0 + k, 2.0 + 2.0 * k, 1.0), UiTheme.GOLD)
		band_.draw_rect(Rect2(middle - 1.0 - k, y + 2.0 - k, 2.0 + 2.0 * k, 1.0), UiTheme.GOLD)


## Höhe der Karte mit dem meisten Text bei dieser Breite (normale Schrift)
static func _tallest(cards_: Array[OptionCard], width: float) -> float:
	var needed := 0.0
	for card in cards_:
		needed = maxf(needed, card.needed_height(width, false))
	return needed


func _deal() -> void:
	if tween != null:
		tween.kill()
	tween = deal(self, cards)


## Austeilen (auch beim Koffer): Die Karten kommen nacheinander von unten herein und werden sichtbar, die letzte ist zum
## Ende der Schutzzeit da. Der Tween läuft auf host; außerhalb des Baums keiner (null), die Karten stehen gleich da.
static func deal(host: Node, cards_: Array[OptionCard]) -> Tween:
	if not host.is_inside_tree() or cards_.is_empty():
		return null
	var dealt := host.create_tween().set_parallel()
	for k in cards_.size():
		var card := cards_[k]
		var delay := deal_delay(k, cards_.size())
		card.position = Vector2(0.0, OptionCard.OVERHANG + DEAL_DROP)
		card.modulate.a = 0.0
		dealt.tween_property(card, "position:y", float(OptionCard.OVERHANG), DEAL_TIME).set_delay(delay) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		dealt.tween_property(card, "modulate:a", 1.0, DEAL_TIME * 0.75).set_delay(delay)
	return dealt


## Wann Karte k von count beim Austeilen losgeht (Sekunden): gleichmäßig verteilt, die letzte endet mit der Schutzzeit.
static func deal_delay(k: int, count: int) -> float:
	return k * (GUARD_MS / 1000.0 - DEAL_TIME) / maxf(1.0, count - 1.0)


## Wege für Pfeile, Steuerkreuz und Tab: links und rechts zwischen den Karten (am Rand bleibt es stehen), nach unten zu
## Neu würfeln, von dort zurück zur Karte, die zuletzt den Fokus hatte.
func _link_focus() -> void:
	for k in cards.size():
		var card := cards[k]
		var left := cards[maxi(0, k - 1)]
		var right := cards[mini(cards.size() - 1, k + 1)]
		card.focus_neighbor_left = card.get_path_to(left)
		card.focus_neighbor_right = card.get_path_to(right)
		card.focus_neighbor_top = card.get_path_to(card)
		card.focus_neighbor_bottom = card.get_path_to(reroll_button)
		card.focus_previous = card.get_path_to(left)
		card.focus_next = card.get_path_to(right if k + 1 < cards.size() else reroll_button)
	for side in ["focus_neighbor_left", "focus_neighbor_right", "focus_neighbor_bottom"]:
		reroll_button.set(side, reroll_button.get_path_to(reroll_button))
	if not cards.is_empty():
		_focused(cards[0])


func _focused(card: OptionCard) -> void:
	reroll_button.focus_neighbor_top = reroll_button.get_path_to(card)
	reroll_button.focus_previous = reroll_button.get_path_to(card)


func _process(_delta: float) -> void:
	if visible and until > 0:
		_count_down()


## Online: wie lange noch, bis der Autopilot wählt (nur neu setzen, wenn sich die Sekunde ändert).
func _count_down() -> void:
	var left := maxi(0, ceili((until - Time.get_ticks_msec()) / 1000.0))
	if left != shown_left:
		shown_left = left
		hint.text = Lang.t("Die Runde läuft weiter. Der Autopilot wählt in %d s.") % left


func _guard() -> int:
	return GUARD_TOUCH_MS if DisplayServer.is_touchscreen_available() else GUARD_MS


## Neu würfeln mit R oder, am Gamepad, mit Y.
func _label_reroll() -> void:
	reroll_button.text = Lang.t("Neu würfeln (%d)") % rerolls + "  " + Controls.prompt("reroll")


func _pick(index: int) -> void:
	if Time.get_ticks_msec() - opened_at < _guard():
		return
	chosen.emit(index)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Neu würfeln mit der eigenen Belegung (Controls, voreingestellt R und Y)
	if InputMap.has_action("reroll") and event.is_action_pressed("reroll"):
		get_viewport().set_input_as_handled()
		if not reroll_button.disabled and Time.get_ticks_msec() - opened_at >= _guard():
			reroll_requested.emit()
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode
	if key >= KEY_1 and key <= KEY_4:
		var index := key - KEY_1
		if index < cards.size():
			get_viewport().set_input_as_handled()
			_pick(index)
