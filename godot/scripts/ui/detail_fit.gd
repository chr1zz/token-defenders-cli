class_name DetailFit
## Platz für Erklärungstexte in den Tafeln des Titelbilds (Figurenwahl, Upskilling, Erfolge, Vibes, Kartenwahl). Beim
## Überfahren oder Anwählen eines Eintrags wechselt dort ein Text. Wuchs das Label mit dem Text, schob es alles darunter weg,
## und weil die Tafeln in der Mitte stehen, rückte auch alles darüber: Die Maus stand dann über einem anderen Eintrag, im
## schlimmsten Fall flackerte es hin und her. Darum bekommt das Label von vornherein den Platz des höchsten Texts, der dort in
## dieser Sprache erscheinen kann (tallest, fit); passt die Tafel damit nicht ins Fenster, steht der Text in der kleinen
## Schrift. Was trotzdem nicht in den Platz passt (etwa eine Meldung vom Server), kürzt das Label mit „…“ (make_fixed),
## statt die Tafel wachsen zu lassen.

## So bricht ein Label mit AUTOWRAP_WORD_SMART seine Zeilen (Label._shape)
const BREAK_FLAGS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
## Zeilenabstand der kleinen Schrift (die 8-Pixel-Fassung hat keinen eingebauten)
const SMALL_LINE_SPACING := 2


## Gibt es eine kleinere Schrift? Bei Chinesisch und Japanisch nicht: Fusion Pixel gibt es nur in 12 Pixeln, die „kleine“ Fassung ist
## dort dieselbe Schrift.
static func can_shrink() -> bool:
	return not Lang.cjk()


## Zeilen, die der Text in dieser Schrift bei dieser Breite braucht (mindestens eine, wie bei einem Label)
static func line_count(text: String, font: Font, font_size: int, width: float) -> int:
	var paragraph := TextParagraph.new()
	paragraph.add_string(text, font, font_size)
	paragraph.width = width
	paragraph.break_flags = BREAK_FLAGS
	return maxi(1, paragraph.get_line_count())


## Höhe, die ein Label mit Umbruch für den Text in dieser Schrift braucht: die Zeilen untereinander mit dem Zeilenabstand
## dazwischen. Gemessen mit denselben Mitteln wie das Label (der Test vergleicht es mit dem echten Label).
static func height_in(text: String, font: Font, font_size: int, spacing: int, width: float) -> float:
	return lines_height(line_count(text, font, font_size, width), font, font_size, spacing)


## Höhe von count Zeilen eines Labels in dieser Schrift
static func lines_height(count: int, font: Font, font_size: int, spacing: int) -> float:
	return count * font.get_height(font_size) + (count - 1) * spacing


## Höhe in der normalen oder in der kleinen Schrift, so wie die Label der Tafeln sie haben (UiTheme.label ohne eigene
## Schrift, style für die kleine)
static func height(text: String, width: float, small := false) -> float:
	if small:
		return height_in(text, Art.small(), Art.small_size(), SMALL_LINE_SPACING, width)
	return height_in(text, Art.font(), Art.text_size(), 0, width)


## Höhe des höchsten der Texte (mindestens eine Zeile)
static func tallest(texts: Array, width: float, small := false) -> float:
	var high := height("", width, small)
	for text in texts:
		high = maxf(high, height(str(text), width, small))
	return high


## Normale oder kleine Schrift für ein Label ohne eigene Schrift (die Überschreibungen kommen und gehen)
static func style(label: Label, small: bool) -> void:
	if small:
		label.add_theme_font_override("font", Art.small())
		label.add_theme_font_size_override("font_size", Art.small_size())
		label.add_theme_constant_override("line_spacing", SMALL_LINE_SPACING)
	else:
		label.remove_theme_font_override("font")
		label.remove_theme_font_size_override("font_size")
		label.remove_theme_constant_override("line_spacing")


## Ein Label für wechselnde Texte: bricht um, nimmt aber nie mehr Platz, als ihm zugeteilt ist (seine Mindesthöhe); was
## nicht hineinpasst, endet mit „…“. Die Mindesthöhe legt fit fest.
static func make_fixed(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


## Mindesthöhe des Labels (make_fixed) auf den höchsten der Texte setzen, bei dieser Breite. Wird die Tafel damit höher als
## limit (die Höhe des Fensters), steht der Text in der kleinen Schrift, und wenn auch das nicht reicht, kürzt cap den
## Platz. Gibt zurück, ob es die kleine Schrift ist.
static func fit(label: Label, texts: Array, width: float, panel: Control, limit: float) -> bool:
	var small := false
	for attempt in 2:
		small = attempt == 1
		style(label, small)
		label.custom_minimum_size.y = tallest(texts, width, small)
		if small or not can_shrink() or panel.get_combined_minimum_size().y <= limit:
			break
	cap(label, panel, limit)
	return small


## Ragt die Tafel mit dem Platz des Labels über limit hinaus, bekommt das Label um den Rest weniger (mindestens eine Zeile);
## der längste Text endet dann mit „…“, aber die Tafel samt Zurück-Knopf bleibt im Fenster. Ist das Label gar nicht, was
## die Tafel hoch macht (daneben steht etwas Höheres), bleibt es, wie es ist. Merkt sich im Label (Meta „gekuerzt“), ob es
## gekürzt wurde.
static func cap(label: Label, panel: Control, limit: float) -> void:
	label.set_meta("gekuerzt", false)
	var before := panel.get_combined_minimum_size().y
	if before <= limit:
		return
	var room := label.custom_minimum_size.y
	var line := label.get_theme_font("font").get_height(label.get_theme_font_size("font_size"))
	label.custom_minimum_size.y = maxf(minf(line, room), room - (before - limit))
	if panel.get_combined_minimum_size().y >= before - 0.01:
		label.custom_minimum_size.y = room
	else:
		label.set_meta("gekuerzt", true)
