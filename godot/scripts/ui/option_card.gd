class_name OptionCard
extends Control
## Ein Angebot beim Stufenaufstieg als Karte (seit 0.35, Wunsch von chrizz 29.11.2026: „upgrads bitte als cards“, nach
## einem Vorbild mit Hochkant-Karten nebeneinander). Von oben nach unten: das Bildzeichen in einer Raute, die über die
## Oberkante ragt, mit der Stufe als römischer Ziffer an der unteren Spitze (Fusion und Entwicklung ein Stern, Extras
## nichts); der Name; eine Zeile mit der Art in der Akzentfarbe („Waffe — Stufe 2“); Werte mit grünen Zahlen oder die
## Beschreibung gedämpft; die Zusätze hinter „ · “ (Fusion, Entwicklung, Set) je als eigene Zeile in eigener Farbe; ganz
## unten der Hinweis („Neu!“ golden mit Schein am Kartenfuß). Doppelter Rand in der Akzentfarbe (Waffe gold, Gegenstand
## türkisblau, Fusion lila, Entwicklung magenta, Extra grau), dahinter versetzt eine zweite Kante wie ein Kartenstapel.
## Extras sind zurückgenommen: grauer Rand, kein Schein. Die Größe gibt LevelUpPanel vor (arrange). Wird es eng (iPhone mit
## vier Karten), steht erst die Beschreibung in der kleinen Schrift (in allen Karten, das entscheidet die Tafel), dann in
## dieser Karte die Zusätze, dann die Werte; zuletzt endet die Beschreibung mit „…“. Passt „Gegenstand — Stufe 1“ nicht in
## eine Zeile, steht nur die Art da (die Stufe zeigen Raute und Fuß).
## Im Fokus (Maus darüber, Gamepad, Tasten) wird die Karte etwas größer, und ringsum lodert ein Leuchten (Shader auf einem
## ColorRect hinter ihr, nur solange sie den Fokus hat). Wählbar mit Maus, Tippen, Enter oder der Zifferntaste.
## Der Koffer (ChestPanel) zeigt seinen Inhalt mit denselben Karten, nur zum Ansehen (show_only: ohne Ziffer, Fokus und
## Klick).

signal picked

## Rand: außen BORDER Pixel, innen eine Linie bei INNER; der Inhalt beginnt PAD Pixel innen
const BORDER := 2.0
const INNER := 4.0
const PAD := 7.0
## Zweite Kante unten rechts (Kartenstapel)
const STACK := 3.0
## Raute: halbe Diagonale; ihre Mitte liegt DROP Pixel unter der Oberkante, sie ragt also OVERHANG Pixel darüber
const RADIUS := 24
const DROP := 7
const OVERHANG := RADIUS - DROP
## Bildzeichen in der Raute (16er-Bild in Stufe 2)
const ICON := 32.0
## Schild mit der Stufe an der unteren Spitze der Raute: Höhe; die Ziffern 5 Pixel hoch, pixelgenau gezeichnet
const PLATE := 11
const PLATE_HALF := 5
## Abstand der Textblöcke untereinander
const GAP := 3.0
## Im Fokus so viel größer; das Leuchten reicht so weit über die Karte hinaus (seitlich, oben, unten), oben bis in den Platz
## über der Raute, unten nicht ganz bis zum Knopf
const FOCUS_SCALE := 1.04
const GLOW_SIDE := 12.0
const GLOW_TOP := 15.0
const GLOW_BOTTOM := 9.0
## Grund der Karte (wie die übrigen Karten im Spiel), im Fokus heller
const FILL := Color("#1d2238")
const FILL_FOCUS := Color("#252c4a")
## Akzentfarben je Art; Fusion lila wie in der Koffer-Show, Entwicklung magenta, Set türkis
const LILA := Color("#d08cff")
const MAGENTA := Color("#ff7ad9")
const TEAL := Color("#4fe0c0")
const GREY := Color("#7d879e")
const DIGIT := Color("#5d6680")
## Ziffern und Stern für das Schild, 5 Pixel hoch
const GLYPHS := {
	"I": ["###", ".#.", ".#.", ".#.", "###"],
	"V": ["#...#", "#...#", ".#.#.", ".#.#.", "..#.."],
	"X": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
	"*": ["..#..", "..#..", "#####", ".###.", ".#.#."],
}
## Zahlen in Werten (mit Vorzeichen, Prozent oder Sekunden), grün hervorgehoben. Vor +, −, － und × darf ein Buchstabe
## stehen (japanisch mit lateinischem Waffennamen: „Ping+1“), vor dem Bindestrich nicht („WPA-2“ ist kein Wert).
const NUMBER := "(?:(?<![0-9.,])[+−－×]|(?<![0-9A-Za-z.,])-)\\d+(?:[.,]\\d+)?(?:\\s?(?:%|s(?![A-Za-zäöüß])|秒))?|(?<![0-9A-Za-z.,])\\d+(?:[.,]\\d+)?\\s?(?:%|s(?![A-Za-zäöüß])|秒)"
## Leuchten im Fokus: Flammen aus Rauschen ohne Textur, auf Spielpixel gerastert und in Stufen wie Pixelkunst, steigen nach
## oben und reichen oben weiter (läuft im Compatibility-Renderer, also im Web und auf iOS)
const GLOW_SHADER := """
shader_type canvas_item;
uniform vec2 rect_size = vec2(200.0, 260.0);
uniform vec4 card_rect = vec4(12.0, 15.0, 176.0, 236.0);
uniform vec4 edge_color : source_color = vec4(1.0, 0.45, 0.1, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.9, 0.5, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x);
	float b = mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

void fragment() {
	vec2 pixel = floor(UV * rect_size) + 0.5;
	vec2 half_card = card_rect.zw * 0.5;
	vec2 rel = pixel - (card_rect.xy + half_card);
	vec2 q = abs(rel) - half_card;
	float outside = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	if (outside < 0.0) {
		discard;
	}
	float t = mod(TIME, 60.0);
	// Zungen: senkrecht gestrecktes Rauschen, das nach oben wandert; zwei Lagen, die feinere schneller
	vec2 p = vec2(pixel.x * 0.17, pixel.y * 0.075 + t * 2.4);
	float n = noise(p) * 0.62 + noise(p * vec2(2.1, 1.7) + vec2(5.2, t * 1.3)) * 0.38;
	// Wie weit die Flammen reichen: oben bis an den Rand des Rechtecks, an den Seiten nach oben hin mehr, unten wenig
	float side = card_rect.x;
	float top = card_rect.y;
	float bottom = rect_size.y - card_rect.y - card_rect.w;
	float rise = clamp(0.5 - rel.y / card_rect.w, 0.0, 1.0);
	float reach = mix(bottom, side, rise);
	if (q.y > 0.0) {
		reach = rel.y < 0.0 ? top : bottom;
	}
	float tongue = reach * (0.35 + 0.9 * n * n);
	float heat = clamp(1.0 - outside / max(tongue, 1.0), 0.0, 1.0);
	// Flackern im Ganzen, dann in Stufen wie Pixelkunst
	heat *= 0.9 + 0.1 * sin(t * 13.0 + pixel.x * 0.05);
	heat = floor(heat * 5.0 + 0.4) / 5.0;
	vec3 color = mix(edge_color.rgb, core_color.rgb, smoothstep(0.45, 1.0, heat));
	// Mal der eingehenden Farbe: darin steckt modulate, beim Austeilen blendet das Leuchten mit der Karte ein
	COLOR *= vec4(color, smoothstep(0.0, 0.45, heat) * edge_color.a);
}
"""

## Art des Angebots: weapon, passive, fusion, evolution, extra
var kind := ""
var option: Dictionary
var accent := UiTheme.GOLD
## Römische Ziffer der Stufe, „*“ für Fusion und Entwicklung, leer für Extras
var plate := ""
var icon: TextureRect
var digit: Label
var name_label: Label
var type_label: Label
## Werte (Zahlen grün, ValueText) oder null, und ihre Zeilen als Text
var values: ValueText
var value_lines: Array = []
## Beschreibung (gedämpft) oder null
var description: Label
## Zusätze hinter „ · “, je eine Zeile
var notes: Array[Label] = []
var badge: Label
var glow: ColorRect
## Schein am Fuß: Farbe (Alpha = Stärke), durchsichtig ohne
var foot := Color.TRANSPARENT
## Schriften der Teile nach arrange: Beschreibung, Werte und Zusätze je „regular“ oder „small“
var styles := {"description": "regular", "values": "regular", "notes": "regular"}
## Ist etwas gekürzt (arrange)? Im Spiel höchstens die Beschreibung, und das nur im Notfall
var shortened := false
var focus_tween: Tween

static var _number: RegEx
static var _set_number: RegEx
static var _fonts := {}
static var _glow_shader: Shader


func setup(index: int, option_: Dictionary) -> void:
	option = option_
	kind = str(option.get("type", "weapon"))
	accent = accent_of(kind)
	plate = plate_text(option)
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 1
	var badge_text := str(option.get("badge", ""))
	foot = foot_of(kind, badge_text)
	icon = UiTheme.icon_rect(str(option.get("icon", "")), int(ICON))
	icon.size = Vector2(ICON, ICON)
	add_child(icon)
	digit = InputPrompts.digit(_label(str(index + 1), DIGIT, "regular"))
	add_child(digit)
	name_label = _label(str(option.get("name", "")), UiTheme.INK, "bold")
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(name_label)
	type_label = _label(type_text(option), accent, "regular")
	type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	type_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(type_label)
	var split := parts(option)
	if split["values"]:
		value_lines = split["lines"]
		values = ValueText.new()
		values.texts = value_lines
		add_child(values)
	else:
		description = _label(str(split["lines"][0]), UiTheme.MUTED, "regular")
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(description)
	for note in split["notes"]:
		var line := _label(str(note[0]), note[1], "regular")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		add_child(line)
		notes.append(line)
	var shout := shouts(badge_text)
	badge = _label(badge_text, badge_color(kind, badge_text), "bold" if shout else "regular")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(badge)
	# Das Leuchten im Fokus liegt hinter der Karte und hinter den Nachbarn (z_index, siehe _lift); es läuft nur, solange es
	# zu sehen ist
	glow = ColorRect.new()
	glow.show_behind_parent = true
	glow.z_index = -2
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.visible = false
	add_child(glow)
	arrange(Vector2(160, 230), false)


## Nur zum Ansehen (Koffer, ChestPanel), nach setup: keine Ziffer (auch nicht nach einem Wechsel zur Tastatur), kein
## Fokus und kein Leuchten, Maus und Klicks gehen durch.
func show_only() -> void:
	digit.remove_from_group(InputPrompts.GROUP)
	digit.visible = false
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _label(text: String, color: Color, style: String) -> Label:
	var result := UiTheme.label(text, 13, color)
	result.add_theme_font_override("font", font(style))
	result.add_theme_font_size_override("font_size", font_size(style))
	return result


# ---------------------------------------------------------------------------
# Texte

## Akzentfarbe je Art
static func accent_of(type: String) -> Color:
	match type:
		"passive":
			return UiTheme.CYAN
		"fusion":
			return LILA
		"evolution":
			return MAGENTA
		"extra":
			return GREY
	return UiTheme.GOLD


## Römische Ziffer (1 bis 39 genügt: höchstens Stufe 8)
static func roman(number: int) -> String:
	var result := ""
	var left := maxi(0, number)
	for step in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while left >= int(step[0]):
			result += str(step[1])
			left -= int(step[0])
	return result


## Was auf dem Schild steht: Stufe als römische Ziffer, „*“ (Stern) für Fusion und Entwicklung, nichts für Extras.
static func plate_text(offer: Dictionary) -> String:
	match str(offer.get("type", "")):
		"weapon", "passive":
			return roman(int(offer.get("level", 1)))
		"fusion", "evolution":
			return "*"
	return ""


## Zeile unter dem Namen: Art und Stufe („Waffe — Stufe 2“), bei Fusion, Entwicklung und Extra nur die Art.
static func type_text(offer: Dictionary) -> String:
	match str(offer.get("type", "")):
		"weapon":
			return Lang.t("Waffe") + type_separator() + Lang.t("Stufe %d") % int(offer.get("level", 1))
		"passive":
			return Lang.t("Gegenstand") + type_separator() + Lang.t("Stufe %d") % int(offer.get("level", 1))
		"fusion":
			return Lang.t("Fusion")
		"evolution":
			return Lang.t("Entwicklung")
	return Lang.t("Extra")


## Trenner zwischen Art und Stufe: „ — “; bei Chinesisch und Japanisch „：“, denn in Fusion Pixel sieht der Geviertstrich
## aus wie das Längenzeichen ー („アイテム — レベル1“ las sich wie „アイテムー レベル1“).
static func type_separator() -> String:
	return "：" if Lang.cjk() else " — "


## Ruft das Abzeichen („Neu!“, „Entwicklung!“)? Japanisch schreibt das Ausrufezeichen in voller Breite (！).
static func shouts(text: String) -> bool:
	return text.ends_with("!") or text.ends_with("！")


static func badge_color(type: String, text: String) -> Color:
	if type == "extra":
		return GREY
	if not shouts(text):
		return UiTheme.MUTED
	if type == "fusion" or type == "evolution":
		return accent_of(type)
	return UiTheme.GOLD


## Schein am Kartenfuß: golden bei „Neu!“, in der Akzentfarbe bei Fusion und Entwicklung, schwach bei Upgrades, keiner bei
## Extras.
static func foot_of(type: String, text: String) -> Color:
	if type == "extra":
		return Color.TRANSPARENT
	if type == "fusion" or type == "evolution":
		return Color(accent_of(type), 0.4)
	if shouts(text):
		return Color(UiTheme.GOLD, 0.42)
	return Color(accent_of(type), 0.16)


## Text eines Angebots zerlegt: Werte (Upgrades von Waffen, Gegenstände und Extras mit Zahlen; je Wert eine Zeile, getrennt
## an Lang.list_separator) oder Beschreibung, dazu die Zusätze hinter „ · “ mit ihrer Farbe (Set türkis, bei Waffen
## Fusion lila, sonst Entwicklung magenta). {"values": bool, "lines": [Text], "notes": [[Text, Farbe]]}
static func parts(offer: Dictionary) -> Dictionary:
	var pieces := str(offer.get("text", "")).split(" · ")
	var main := pieces[0]
	var type := str(offer.get("type", ""))
	var notes: Array = []
	if _set_number == null:
		_set_number = RegEx.create_from_string("\\d+/\\d+$")
	for k in range(1, pieces.size()):
		var color := MAGENTA
		if _set_number.search(pieces[k]) != null:
			color = TEAL
		elif type == "weapon":
			color = LILA
		notes.append([pieces[k], color])
	var as_values := false
	match type:
		"weapon":
			as_values = int(offer.get("level", 1)) >= 2
		"passive", "extra":
			as_values = _numbers().search(main) != null
	# derselbe Trenner wie beim Zusammensetzen (Weapon.describe_delta): bei Chinesisch und Japanisch 、
	var lines: Array = Array(main.split(Lang.list_separator())) if as_values else [main]
	return {"values": as_values, "lines": lines, "notes": notes}


static func _numbers() -> RegEx:
	if _number == null:
		_number = RegEx.create_from_string(NUMBER)
	return _number


## Zahlen in einer Zeile Werte: [[Anfang, Ende], …] (Zeichen), die ValueText grün zeichnet.
static func numbers_in(line: String) -> Array:
	var found: Array = []
	for hit in _numbers().search_all(line):
		found.append([hit.get_start(), hit.get_end()])
	return found


## Eine Zeile Werte als Stücke mit Farbe: Zahlen grün, der Rest hell. [[Text, Farbe], …]
static func spans(line: String) -> Array:
	var out: Array = []
	var at := 0
	for number in numbers_in(line):
		if int(number[0]) > at:
			out.append([line.substr(at, int(number[0]) - at), UiTheme.INK])
		out.append([line.substr(int(number[0]), int(number[1]) - int(number[0])), UiTheme.GREEN])
		at = int(number[1])
	if at < line.length():
		out.append([line.substr(at), UiTheme.INK])
	return out


# ---------------------------------------------------------------------------
# Schriften und Maße

## Schriften der Karte, enger gesetzt als sonst: Pixel Operator lässt über den Großbuchstaben Platz für Umlaute und mehr
## (16er-Zeile 22 Pixel hoch, hier 17). Fusion Pixel füllt die Zeile fast ganz und bleibt, wie sie ist. Je Sprache einmal.
static func font(style: String) -> Font:
	if Lang.cjk():
		return Art.bold() if style == "bold" else (Art.small() if style == "small" else Art.font())
	var key := Lang.current + "/" + style
	if not _fonts.has(key):
		var variation := FontVariation.new()
		match style:
			"bold":
				variation.base_font = Art.bold()
			"small":
				variation.base_font = Art.small()
			_:
				variation.base_font = Art.font()
		variation.spacing_top = -1 if style == "small" else -4
		variation.spacing_bottom = 0 if style == "small" else -1
		_fonts[key] = variation
	return _fonts[key]


static func font_size(style: String) -> int:
	return Art.small_size() if style == "small" else Art.text_size()


## Zeilenabstand der kleinen Schrift (die 8-Pixel-Fassung hat keinen eingebauten)
static func spacing(style: String) -> int:
	return DetailFit.SMALL_LINE_SPACING if style == "small" and not Lang.cjk() else 0


static func line_height(style: String) -> float:
	return font(style).get_height(font_size(style)) + spacing(style)


## Zeilen eines Texts in dieser Schrift bei dieser Breite (umgebrochen wie ein Label mit AUTOWRAP_WORD_SMART)
static func lines_of(text: String, style: String, width: float) -> int:
	return DetailFit.line_count(text, font(style), font_size(style), width)


static func block_height(lines: int, style: String) -> float:
	return lines * font(style).get_height(font_size(style)) + maxi(0, lines - 1) * spacing(style)


## Oberkante des Namens: unter dem Schild an der Raute, auch ohne Schild (Extras), damit die Namen in einer Reihe stehen
static func text_top() -> float:
	return DROP + RADIUS + PLATE_HALF + 1 + GAP


## Breite des Texts in der Karte
static func inner_width(card_width: float) -> float:
	return card_width - 2.0 * PAD


## Name fett, wenn sein längstes Wort in die Karte passt, sonst normal (etwa „Sonderabschreibung“ in schmalen Karten).
func _name_style(width: float) -> String:
	var bold := font("bold")
	for word in name_label.text.split(" "):
		if bold.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size("bold")).x > width:
			return "regular"
	return "bold"


## Art und Stufe in einer Zeile; passt das nicht, nur die Art
func _type_line(width: float) -> String:
	var text := type_text(option)
	if font("regular").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size("regular")).x > width:
		return text.get_slice(type_separator(), 0)
	return text


func _name_lines(width: float) -> int:
	return mini(2, lines_of(name_label.text, _name_style(width), width))


func _values_lines(width: float, style: String) -> int:
	var lines := 0
	for line in value_lines:
		lines += lines_of(str(line), style, width)
	return lines


## Höhe des ganzen Inhalts bei dieser Breite und diesen Schriften, von der Oberkante bis unter den Fuß; die Beschreibung
## mit höchstens description_lines Zeilen (−1: alle).
func _content_height(width: float, chosen: Dictionary, description_lines: int = -1) -> float:
	var height := text_top() + block_height(_name_lines(width), _name_style(width))
	height += block_height(lines_of(_type_line(width), "regular", width), "regular") + GAP
	if values != null:
		height += block_height(_values_lines(width, chosen["values"]), chosen["values"])
	if description != null:
		var lines := lines_of(description.text, chosen["description"], width)
		if description_lines >= 0:
			lines = mini(lines, description_lines)
		height += block_height(lines, chosen["description"])
	for line in notes:
		height += GAP + block_height(lines_of(line.text, chosen["notes"], width), chosen["notes"])
	return height + GAP + line_height("regular") + PAD


## Höhe, die der Inhalt bei dieser Kartenbreite ganz braucht (Werte und Zusätze normal), die Beschreibung klein oder nicht.
func needed_height(card_width: float, small_text: bool) -> float:
	var chosen := {"description": "small" if small_text else "regular", "values": "regular", "notes": "regular"}
	return _content_height(inner_width(card_width), chosen)


## Passt alles in diese Größe, ohne etwas zu verkleinern außer (mit small_text) der Beschreibung?
func fits(card_size: Vector2, small_text: bool) -> bool:
	return needed_height(card_size.x, small_text) <= card_size.y + 0.01


## Passt in diese Kartenbreite jedes Wort des Namens (zur Not nicht fett), die Art ohne Stufe und der Hinweis im Fuß? Sonst
## bräche ein Wort mitten durch. Beim Aufstieg (höchstens vier Karten) passt es immer; der Koffer blättert dann um.
func fits_width(card_width: float) -> bool:
	var width := inner_width(card_width) + 0.01
	for word in name_label.text.split(" "):
		if _text_width(word, "regular") > width:
			return false
	if _text_width(type_text(option).get_slice(type_separator(), 0), "regular") > width:
		return false
	return _text_width(badge.text, "bold" if shouts(badge.text) else "regular") <= width


static func _text_width(text: String, style: String) -> float:
	return font(style).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size(style)).x


## Größe setzen und alles darin anordnen. small_text: die Beschreibung in der kleinen Schrift. Passt es dann noch nicht,
## werden in dieser Karte die Zusätze und dann die Werte klein (mit einer Zeile Beschreibung gerechnet), und die
## Beschreibung bekommt, was bleibt (die letzte sichtbare Zeile endet mit „…“). Reicht es selbst ohne Beschreibung nicht
## (für die heutigen Texte nie, test_upgrade_cards), weicht der Hinweis im Fuß, und Werte und Zusätze enden am Kartenrand
## (Befund von Codex): Kein Text läuft aus der Karte.
func arrange(card_size: Vector2, small_text: bool) -> void:
	# Erst die Mindestgröße, sonst hielte die alte (größere) die Karte fest
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size / 2.0
	var width := inner_width(card_size.x)
	var shrink := DetailFit.can_shrink()
	styles = {"description": "small" if small_text and shrink else "regular", "values": "regular", "notes": "regular"}
	for part in ["notes", "values"]:
		if not shrink or _content_height(width, styles, 1) <= card_size.y + 0.01:
			break
		styles[part] = "small"
	var center := floorf(card_size.x / 2.0)
	icon.position = Vector2(center - ICON / 2.0, DROP - ICON / 2.0)
	_place(digit, INNER - 1.0, 16.0, line_height("regular"), PAD)
	var y := text_top()
	var name_style := _name_style(width)
	_style(name_label, name_style)
	name_label.max_lines_visible = _name_lines(width)
	y = _place(name_label, y, width, block_height(_name_lines(width), name_style))
	type_label.text = _type_line(width)
	y = _place(type_label, y, width, block_height(lines_of(type_label.text, "regular", width), "regular")) + GAP
	var foot_top := card_size.y - PAD - line_height("regular")
	var values_height := 0.0
	if values != null:
		values.style = styles["values"]
		values_height = block_height(_values_lines(width, values.style), values.style)
	var notes_height := 0.0
	for line in notes:
		_style(line, styles["notes"])
		notes_height += GAP + block_height(lines_of(line.text, styles["notes"], width), styles["notes"])
	# Unterkante für Text: über dem Hinweis im Fuß, oder (passt selbst ohne Beschreibung nicht alles) am Kartenrand
	badge.visible = y + values_height + notes_height <= foot_top - GAP + 0.01
	_place(badge, foot_top, width, line_height("regular"))
	var bottom := foot_top - GAP if badge.visible else card_size.y - PAD
	shortened = false
	if values != null:
		var height := minf(values_height, maxf(0.0, bottom - y))
		shortened = height < values_height
		y = _place(values, y, width, height)
		values.queue_redraw()
	if description != null:
		var style: String = styles["description"]
		_style(description, style)
		y = _fill(description, style, y, width, bottom - notes_height)
	for line in notes:
		y = _fill(line, styles["notes"], y + GAP, width, bottom)
	glow.position = Vector2(-GLOW_SIDE, -GLOW_TOP)
	glow.size = card_size + Vector2(2.0 * GLOW_SIDE, GLOW_TOP + GLOW_BOTTOM)
	if glow.material != null:
		_glow_sizes()
	queue_redraw()


## Ein Label mit so vielen Zeilen, wie bis bottom passen (die letzte sichtbare endet mit „…“, keine Zeile: verborgen);
## merkt in shortened, ob gekürzt wurde. Gibt die Unterkante zurück.
func _fill(label: Label, style: String, y: float, width: float, bottom: float) -> float:
	var lines := lines_of(label.text, style, width)
	var fit := lines
	while fit > 0 and block_height(fit, style) > bottom - y + 0.01:
		fit -= 1
	shortened = shortened or fit < lines
	label.visible = fit > 0
	label.max_lines_visible = maxi(1, fit)
	return _place(label, y, width, block_height(fit, style))


func _style(label: Label, style: String) -> void:
	label.add_theme_font_override("font", font(style))
	label.add_theme_font_size_override("font_size", font_size(style))
	label.add_theme_constant_override("line_spacing", spacing(style))


## Feld setzen, zweimal: Ein Label rechnet seine Mindesthöhe (aus max_lines_visible und der Breite) erst nach der
## Größenänderung neu, beim ersten Mal hielte die alte Höhe es fest.
func _place(control: Control, y: float, width: float, height: float, x: float = PAD) -> float:
	control.position = Vector2(x, y)
	control.size = Vector2(width, height)
	control.update_minimum_size()
	control.size = Vector2(width, height)
	return y + height


# ---------------------------------------------------------------------------
# Zeichnen

func _draw() -> void:
	var w := size.x
	var h := size.y
	var focused := has_focus()
	var edge := accent.lightened(0.25) if focused else accent
	# Zweite Kante versetzt dahinter (Kartenstapel), dann Grund, Schein am Fuß, Rand außen und Linie innen
	draw_rect(Rect2(STACK, STACK, w, h), stack_color(kind))
	draw_rect(Rect2(0, 0, w, h), FILL_FOCUS if focused else FILL)
	if foot.a > 0.0:
		var texture := Glitter.glow_texture()
		var room := Rect2(INNER + 1.0, INNER + 1.0, w - 2.0 * INNER - 2.0, h - 2.0 * INNER - 2.0)
		var tall := minf(room.size.y * 0.45, 64.0)
		var half := Vector2(texture.get_width(), texture.get_height() / 2.0)
		draw_texture_rect_region(texture, Rect2(room.position.x, room.end.y - tall, room.size.x, tall), Rect2(Vector2.ZERO, half),
			foot)
	_frame(Rect2(0, 0, w, h), BORDER, edge)
	_frame(Rect2(INNER, INNER, w - 2.0 * INNER, h - 2.0 * INNER), 1.0, Color(edge, 0.55))
	_diamond(edge)


## Rahmen aus vier Rechtecken, thickness Pixel breit, innen an der Kante des Rechtecks
func _frame(rect: Rect2, thickness: float, color: Color) -> void:
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, thickness)), color)
	draw_rect(Rect2(rect.position.x, rect.end.y - thickness, rect.size.x, thickness), color)
	draw_rect(Rect2(rect.position.x, rect.position.y + thickness, thickness, rect.size.y - 2.0 * thickness), color)
	draw_rect(Rect2(rect.end.x - thickness, rect.position.y + thickness, thickness, rect.size.y - 2.0 * thickness), color)


## Die Raute mit Rand in der Akzentfarbe, Zeile für Zeile auf ganze Pixel (wie Pixelkunst), darunter das Schild.
func _diamond(edge: Color) -> void:
	var center := Vector2(floorf(size.x / 2.0), DROP)
	_rows(center, RADIUS, edge)
	_rows(center, RADIUS - 2, Color("#0f1220"))
	_rows(center, RADIUS - 3, Color("#2b3354").lerp(accent, 0.22))
	# Heller Schein hinter dem Bild: dunkle Bildzeichen (Stuhl, Tastatur) heben sich so vom Grund ab
	var light := Glitter.glow_texture()
	draw_texture_rect(light, Rect2(center - Vector2(RADIUS, RADIUS) * 0.62, Vector2(RADIUS, RADIUS) * 1.24), false,
		Color(accent.lerp(Color.WHITE, 0.5), 0.55))
	if plate == "":
		return
	var glyph_width := _glyphs_width(plate)
	var plate_width := glyph_width + 10
	var top := center.y + RADIUS - PLATE_HALF
	var left := center.x - floorf(plate_width / 2.0)
	_hexagon(Rect2(left, top, plate_width, PLATE), edge)
	# Stufe hell auf dunklem Schild; der Stern (Fusion, Entwicklung) dunkel auf dem Schild in der Akzentfarbe
	if plate == "*":
		_glyphs(plate, Vector2(left + 5, top + 3), Color("#0f1220"))
		return
	_hexagon(Rect2(left + 1, top + 1, plate_width - 2, PLATE - 2), Color("#0f1220"))
	_glyphs(plate, Vector2(left + 5, top + 3), UiTheme.INK)


## Raute aus Zeilen: Breite 2 · (k + 1) in Zeile k von oben, gespiegelt nach unten; Mitte zwischen zwei Pixelspalten.
func _rows(center: Vector2, radius: int, color: Color) -> void:
	for k in radius:
		var half := float(k + 1)
		draw_rect(Rect2(center.x - half, center.y - radius + k, 2.0 * half, 1.0), color)
		draw_rect(Rect2(center.x - half, center.y + radius - 1 - k, 2.0 * half, 1.0), color)


## Sechseck mit spitzen Enden links und rechts (Schild), Zeile für Zeile
func _hexagon(rect: Rect2, color: Color) -> void:
	var rows := int(rect.size.y)
	var middle := (rows - 1) / 2.0
	for k in rows:
		var cut := absf(k - middle)
		draw_rect(Rect2(rect.position.x + cut, rect.position.y + k, rect.size.x - 2.0 * cut, 1.0), color)


static func _glyphs_width(text: String) -> int:
	var width := -1
	for letter in text:
		width += str(GLYPHS[letter][0]).length() + 1
	return maxi(0, width)


func _glyphs(text: String, at: Vector2, color: Color) -> void:
	var x := at.x
	for letter in text:
		var rows: Array = GLYPHS[letter]
		for row in rows.size():
			var line := str(rows[row])
			for column in line.length():
				if line[column] == "#":
					draw_rect(Rect2(x + column, at.y + row, 1, 1), color)
		x += str(rows[0]).length() + 1


## Zweite Kante hinter der Karte: zur Akzentfarbe passend dunkel; bei Waffen ziegelrot wie im Vorbild.
static func stack_color(type: String) -> Color:
	match type:
		"passive":
			return Color("#245f86")
		"fusion":
			return Color("#5e2d8c")
		"evolution":
			return Color("#8a2a74")
		"extra":
			return Color("#2c3348")
	return Color("#b4473b")


## Farben des Leuchtens je Art: außen, innen
static func glow_colors(type: String) -> Array[Color]:
	match type:
		"passive":
			return [Color("#1f8cff"), Color("#bdf3ff")]
		"fusion":
			return [Color("#9446ff"), Color("#f1ccff")]
		"evolution":
			return [Color("#ff3fae"), Color("#ffd0f0")]
		"extra":
			return [Color("#5f6987"), Color("#d8deea")]
	return [Color("#ff7417"), Color("#ffe58f")]


func _glow_material() -> void:
	if _glow_shader == null:
		_glow_shader = Shader.new()
		_glow_shader.code = GLOW_SHADER
	var material := ShaderMaterial.new()
	material.shader = _glow_shader
	var colors := glow_colors(kind)
	material.set_shader_parameter("edge_color", colors[0])
	material.set_shader_parameter("core_color", colors[1])
	glow.material = material
	_glow_sizes()


func _glow_sizes() -> void:
	var material := glow.material as ShaderMaterial
	material.set_shader_parameter("rect_size", glow.size)
	material.set_shader_parameter("card_rect", Rect2(Vector2(GLOW_SIDE, GLOW_TOP), size))


## Klicks auch auf der Raute über der Karte
func _has_point(point: Vector2) -> bool:
	if Rect2(Vector2.ZERO, size).has_point(point):
		return true
	return absf(point.x - floorf(size.x / 2.0)) + absf(point.y - DROP) <= RADIUS


# ---------------------------------------------------------------------------
# Bedienung

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit()
	elif event.is_action_pressed("ui_accept"):
		accept_event()
		picked.emit()


## Fokus: etwas größer, mit Leuchten; ohne Fokus zurück.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER, NOTIFICATION_MOUSE_ENTER:
			if what == NOTIFICATION_MOUSE_ENTER and not has_focus():
				grab_focus()
				return
			_lift(true)
		NOTIFICATION_FOCUS_EXIT:
			_lift(false)


## Fokus: vor die Nachbarn (z 2), das Leuchten liegt dann bei z 0 hinter ihnen (sie stehen bei 1), aber über dem
## Abdunkeln und unter dem Knopf.
func _lift(on: bool) -> void:
	z_index = 2 if on else 1
	if on and glow.material == null:
		_glow_material()
	glow.visible = on
	queue_redraw()
	if focus_tween != null:
		focus_tween.kill()
	var target := Vector2.ONE * (FOCUS_SCALE if on else 1.0)
	if not is_inside_tree():
		scale = target
		return
	focus_tween = create_tween()
	focus_tween.tween_property(self, "scale", target, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Werte einer Karte, Zeile für Zeile mittig, Zahlen grün, umgebrochen wie ein Label und genauso hoch (OptionCard.font,
## block_height). Selbst gezeichnet statt als RichTextLabel: Das setzt Pixel Operator 6 Pixel enger als ein Label (mit der
## eng gestellten Schrift 11 statt 17 Pixel je Zeile), die Werte klebten aneinander. Zeichnet nur ganze Zeilen, die in
## seine Höhe passen.
class ValueText extends Control:
	## Text je Wert (eine Zeile, bricht um, wenn sie nicht passt)
	var texts: Array = []
	## Schrift: „regular“ oder „small“ (OptionCard.font)
	var style := "regular"

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Zeilen nach dem Umbruch bei width: je Zeile [[Text, Farbe], …], ohne Leerzeichen an den Rändern
	func rows(width: float) -> Array:
		var result: Array = []
		var font := OptionCard.font(style)
		var size := OptionCard.font_size(style)
		for text: String in texts:
			var paragraph := TextParagraph.new()
			paragraph.break_flags = DetailFit.BREAK_FLAGS
			paragraph.add_string(text, font, size)
			paragraph.width = width
			var numbers := OptionCard.numbers_in(text)
			for k in maxi(1, paragraph.get_line_count()):
				var range := paragraph.get_line_range(k) if paragraph.get_line_count() > 0 else Vector2i(0, text.length())
				result.append(_cut(text, numbers, range.x, range.y))
		return result

	## Stücke der Zeile von start bis end: Zahlen grün, der Rest hell
	static func _cut(text: String, numbers: Array, start: int, end: int) -> Array:
		var marks: Array[int] = [start, end]
		for number in numbers:
			for edge: int in number:
				if edge > start and edge < end:
					marks.append(edge)
		marks.sort()
		var pieces: Array = []
		for k in range(marks.size() - 1):
			if marks[k + 1] <= marks[k]:
				continue
			var green := false
			for number in numbers:
				green = green or (marks[k] >= int(number[0]) and marks[k + 1] <= int(number[1]))
			pieces.append([text.substr(marks[k], marks[k + 1] - marks[k]), UiTheme.GREEN if green else UiTheme.INK])
		if not pieces.is_empty():
			pieces[0][0] = str(pieces[0][0]).lstrip(" ")
			pieces[-1][0] = str(pieces[-1][0]).rstrip(" ")
		return pieces

	func _draw() -> void:
		var font := OptionCard.font(style)
		var size_px := OptionCard.font_size(style)
		var line := font.get_height(size_px) + OptionCard.spacing(style)
		var y := 0.0
		for row: Array in rows(size.x):
			if y + font.get_height(size_px) > size.y + 0.01:
				return
			var total := 0.0
			for piece: Array in row:
				total += font.get_string_size(str(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px).x
			var x := floorf((size.x - total) / 2.0)
			for piece: Array in row:
				font.draw_string(get_canvas_item(), Vector2(x, y + font.get_ascent(size_px)), str(piece[0]),
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, piece[1])
				x += font.get_string_size(str(piece[0]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px).x
			y += line
