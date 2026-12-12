class_name ChestPanel
extends Control
## Aktenkoffer: zeigt, was drin war (schon angewendet), und geht mit Weiter zurück ins Spiel. Seit dem 29.11.2026 im
## Kartenstil des Aufstiegs (Wunsch von chrizz: „wenn was aus dem koffer kommt ist es noch die alte card“): jede Sache als
## OptionCard nebeneinander, so groß wie beim Aufstieg (LevelUpPanel.fit_cards), nur zum Ansehen (ohne Ziffer und Fokus).
## Passen die Karten eines dicken Koffers (mehr als FULL_CARDS Sachen) nicht ganz nebeneinander (lange deutsche Namen wie
## „Sonderabschreibung“ brauchen 124 Pixel), kommen sie auf zwei Seiten zu höchstens FULL_CARDS Karten: Weiter („Weiter
## (1/2)“) teilt die nächsten aus. Darüber Titel und Hinweis auf dem Band wie beim Aufstieg, darunter der Token-Cache neben
## Weiter (eine Zeile wie Neu würfeln, so bleibt für die Karten dieselbe Höhe).
## Der Inhalt kommt nach einem Moment Spannung Stück für Stück, mit steigendem Ton; Entwicklungen und Fusionen leuchten
## golden auf. Weiter (oder Bestätigen) während des Auspackens zeigt gleich alles. Nach der Koffer-Show (ChestShow) öffnet
## es schon aufgedeckt, die Karten kommen dann herein wie beim Aufstieg ausgeteilt. Beim Koffer-Jackpot (Game.drop_chest)
## heißt es „Jackpot!“ (lila) oder „Mega-Jackpot!“ (golden) statt „Aktenkoffer!“, solange keine Entwicklung oder Fusion
## den Titel nimmt.

signal closed

## Schutzzeit nach dem Öffnen und nach dem Umblättern (bis 0.17.5 500 ms; nach der Show schaut man ohnehin zu)
const GUARD_MS := 300
## Höchstens so viele Karten auf einer Seite, wenn nicht alle nebeneinander passen (wie die Angebote beim Aufstieg, die auf
## jedes Format passen)
const FULL_CARDS := 4
## Abstand zwischen Token-Cache und Weiter
const FOOTER_GAP := 10

var shade: ColorRect
## Band hinter Titel und Hinweis (LevelUpPanel.draw_band)
var band: Control
var column: VBoxContainer
var title: Label
var hint: Label
## Reihe der Karten (lässt mit Faltzone eine Lücke über der Falte); je Karte ein Platz, in dem sie sich bewegen kann
var row: FoldRow
## Karten der aufgeschlagenen Seite, ihre Größe und ob ihre Beschreibungen klein stehen
var cards: Array[OptionCard] = []
var card_size := Vector2.ZERO
var small_text := false
## Seite (ab 0) und Karten je Seite (alle, wenn sie nebeneinander passen)
var page := 0
var per_page := 1
## Unten: Token-Cache und Weiter (mit Faltzone beide neben der Falte, Weiter allein auch)
var bottom: FoldRow
var footer: Label
var go_on: Button
var opened_at := 0
## Auspacken (Karte für Karte) oder Austeilen; nur ein Druck während des Auspackens zeigt gleich alles, das Austeilen ist
## kürzer als die Schutzzeit
var tween: Tween
var unpacking := false
var shown: Array[Dictionary] = []
## Stufe des Koffer-Jackpots des offenen Koffers (0 bis 2)
var tier := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade = UiTheme.dim(LevelUpPanel.SHADE)
	add_child(shade)
	band = Control.new()
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.draw.connect(func() -> void: LevelUpPanel.draw_band(band, title, hint))
	add_child(band)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	column = VBoxContainer.new()
	column.add_theme_constant_override("separation", LevelUpPanel.SPACING)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.sort_children.connect(band.queue_redraw)
	center.add_child(column)
	# Wie beim Aufstieg ohne Tafel: Titel mit Kontur, Hinweis mit Schatten, dahinter das Band
	title = UiTheme.title(Lang.t("Aktenkoffer!"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", Art.outline(6))
	column.add_child(title)
	hint = UiTheme.shadow(UiTheme.label("", 13, UiTheme.MUTED))
	hint.add_theme_font_override("font", OptionCard.font("regular"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	row = FoldRow.new()
	row.add_theme_constant_override("separation", LevelUpPanel.CARD_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	bottom = FoldRow.new()
	bottom.add_theme_constant_override("separation", FOOTER_GAP)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	footer = UiTheme.shadow(UiTheme.label("", 13, UiTheme.GOLD))
	footer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(footer)
	go_on = UiTheme.button(Lang.t("Weiter"))
	go_on.pressed.connect(_on_go_on)
	bottom.add_child(go_on)
	visible = false
	ScreenRegions.watch(self, _layout)


## who ist im Koop die Figur, die den Koffer aufgehoben hat und bekommt, was drin ist; cache, was er an
## Token-Cache brachte; revealed zeigt alles gleich, ohne Auspacken (nach der Koffer-Show; die Karten werden dann nur
## ausgeteilt); jackpot die Stufe des Koffer-Jackpots (0 bis 2). Die Schutzzeit gilt ab jetzt, damit der Druck, der die
## Show übersprungen hat, das Fenster nicht gleich schließt. note: ein eigener Hinweis statt „… hat ihn aufgehoben. Drin war:“
## (der Merge-Request zeigt so, was er verschmolzen hat, Hud.show_merge), in der Farbe der Figur.
func open(rewards: Array[Dictionary], who: Player = null, cache: int = 0, revealed: bool = false, jackpot: int = 0,
		note: String = "") -> void:
	if note != "":
		hint.text = note
		hint.add_theme_color_override("font_color", who.color() if who != null else UiTheme.MUTED)
	elif who == null:
		hint.text = Lang.t("Ein Finance Bro hat ihn fallen lassen. Drin war:")
		hint.add_theme_color_override("font_color", UiTheme.MUTED)
	else:
		hint.text = Lang.t("%s hat ihn aufgehoben. Drin war:") % who.label()
		hint.add_theme_color_override("font_color", who.color())
	shown = rewards
	footer.text = Lang.t("+%d Token-Cache") % cache if cache > 0 else ""
	footer.visible = cache > 0
	footer.modulate.a = 0.0
	tier = clampi(jackpot, 0, 2)
	title.text = _plain_title()
	title.add_theme_color_override("font_color", ChestShow.LILA if tier == 1 else UiTheme.GOLD)
	title.modulate = Color.WHITE
	visible = true
	if tween != null:
		tween.kill()
	page = 0
	per_page = _per_page()
	_make_cards()
	_label_go_on()
	_layout()
	opened_at = Time.get_ticks_msec()
	go_on.call_deferred("grab_focus")
	if revealed:
		_reveal_all()
		tween = LevelUpPanel.deal(self, cards)
		opened_at = Time.get_ticks_msec()
		return
	# Auspacken: kurz Spannung, dann Karte für Karte mit steigendem Ton
	unpacking = true
	tween = create_tween()
	tween.tween_interval(0.3)
	for k in cards.size():
		var card := cards[k]
		var special := card.kind in ["evolution", "fusion"]
		var pitch := 1.0 + 0.1 * k
		card.modulate.a = 0.0
		card.position.y = OptionCard.OVERHANG + LevelUpPanel.DEAL_DROP
		tween.tween_callback(func() -> void:
			Sfx.play("levelup" if special else "select", pitch)
			if special:
				title.text = Lang.t("Entwicklung!") if card.kind == "evolution" else Lang.t("Fusion!")
				title.add_theme_color_override("font_color", UiTheme.GOLD)
				title.modulate = Color(1.6, 1.4, 0.6)
				card.modulate = Color(1.8, 1.6, 0.7, 0.0))
		tween.tween_property(card, "modulate:a", 1.0, 0.16)
		tween.parallel().tween_property(card, "position:y", float(OptionCard.OVERHANG), LevelUpPanel.DEAL_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if special:
			tween.tween_property(card, "modulate", Color.WHITE, 0.35)
			tween.parallel().tween_property(title, "modulate", Color.WHITE, 0.35)
		tween.tween_interval(0.14)
	if cache > 0:
		tween.tween_property(footer, "modulate:a", 1.0, 0.16)


## Weiter: während des Auspackens erst alles zeigen; nach der Schutzzeit die nächste Seite austeilen, auf der letzten
## schließen.
func _on_go_on() -> void:
	if unpacking and tween != null and tween.is_running():
		_reveal_all()
	elif Time.get_ticks_msec() - opened_at < GUARD_MS:
		return
	elif page + 1 < page_count():
		page += 1
		_make_cards()
		_label_go_on()
		_layout()
		Sfx.play("select", 1.1)
		tween = LevelUpPanel.deal(self, cards)
		opened_at = Time.get_ticks_msec()
	else:
		closed.emit()


func page_count() -> int:
	return ceili(shown.size() / float(per_page))


## Weiter, mit mehreren Seiten mit der Seite dahinter („Weiter (1/2)“)
func _label_go_on() -> void:
	go_on.text = Lang.t("Weiter (%d/%d)") % [page + 1, page_count()] if page_count() > 1 else Lang.t("Weiter")


## Je Sache der aufgeschlagenen Seite eine Karte nur zum Ansehen (OptionCard.show_only).
func _make_cards() -> void:
	for child in row.get_children():
		if child != row.spacer:
			row.remove_child(child)
			child.queue_free()
	cards.clear()
	var start := page * per_page
	for k in range(start, mini(start + per_page, shown.size())):
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(slot)
		var card := OptionCard.new()
		card.setup(k, shown[k])
		card.show_only()
		slot.add_child(card)
		cards.append(card)


## Höhe für die Karten: was unter Titel und Hinweis und über Token-Cache und Weiter bleibt, ohne Raute und Kante.
func _available() -> float:
	var fixed := 2.0 * LevelUpPanel.EDGE + title.get_combined_minimum_size().y + hint.get_combined_minimum_size().y \
		+ bottom.get_combined_minimum_size().y + 3.0 * LevelUpPanel.SPACING + OptionCard.OVERHANG + OptionCard.STACK
	return size.y - fixed


## Karten je Seite bei der jetzigen Größe: alle, wenn sie ganz nebeneinander passen (ohne Kürzung und ohne ein Wort zu
## brechen), sonst gleichmäßig auf so wenige Seiten wie nötig (fünf als drei und zwei, sechs als zweimal drei). Außerhalb des
## Baums (ohne Größe) alle auf einer.
func _per_page() -> int:
	var count := shown.size()
	if count <= FULL_CARDS or size.x <= 0.0:
		return maxi(1, count)
	# Zum Messen alle Karten, nicht nur die der aufgeschlagenen Seite (sie hängen nirgends, nur ihre Texte zählen)
	var all: Array[OptionCard] = []
	for k in count:
		var card := OptionCard.new()
		card.setup(k, shown[k])
		all.append(card)
	var fit := LevelUpPanel.fit_cards(all, size.x, _available(), ScreenRegions.fold_in(self))
	var whole := true
	for card in all:
		whole = whole and card.fits(fit["size"], fit["small"]) and card.fits_width(fit["size"].x)
		card.free()
	if whole:
		return count
	return ceili(count / ceilf(count / float(FULL_CARDS)))


## Größe der Karten wie beim Aufstieg (LevelUpPanel.fit_cards), nach jedem Öffnen, Umblättern und jeder Größenänderung. Passt
## danach eine andere Aufteilung auf Seiten (Fenster kleiner oder größer geworden, Befund von Codex), gilt sie gleich; die
## erste Karte der aufgeschlagenen Seite bleibt zu sehen.
func _layout() -> void:
	if shown.is_empty() or size.x <= 0.0:
		return
	var wanted := _per_page()
	if wanted != per_page and not cards.is_empty():
		var first := page * per_page
		_reveal_all()
		per_page = wanted
		page = first / per_page
		_make_cards()
		_label_go_on()
	if cards.is_empty():
		return
	var fit := LevelUpPanel.fit_cards(cards, size.x, _available(), ScreenRegions.fold_in(self))
	card_size = fit["size"]
	small_text = fit["small"]
	LevelUpPanel.place_cards(cards, card_size, small_text, tween != null and tween.is_running())


## Auspacken überspringen: alles gleich zeigen (Erstes Drücken von Weiter während des Auspackens). Der Titel nennt eine
## Entwicklung oder Fusion aus dem ganzen Koffer, auch von einer späteren Seite.
func _reveal_all() -> void:
	if tween != null:
		tween.kill()
	unpacking = false
	for card in cards:
		card.modulate = Color.WHITE
		card.position = Vector2(0.0, OptionCard.OVERHANG)
	footer.modulate.a = 1.0
	title.modulate = Color.WHITE
	for reward in shown:
		if reward["type"] == "evolution":
			title.text = Lang.t("Entwicklung!")
		elif reward["type"] == "fusion" and title.text != Lang.t("Entwicklung!"):
			title.text = Lang.t("Fusion!")
	if title.text != _plain_title():
		title.add_theme_color_override("font_color", UiTheme.GOLD)
	opened_at = mini(opened_at, Time.get_ticks_msec() - GUARD_MS + 200)


## Titel ohne Entwicklung oder Fusion: „Aktenkoffer!“, beim Jackpot „Jackpot!“ oder „Mega-Jackpot!“.
func _plain_title() -> String:
	return Lang.t(Game.JACKPOT_TITLES[tier]) if tier > 0 else Lang.t("Aktenkoffer!")
