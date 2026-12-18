class_name Art
## Bilder und Schrift des Spiels. Die Pixelgrafik erzeugt tools/sprites.py; gezeichnet wird ohne
## Glättung (Projekteinstellung: nächstgelegener Bildpunkt), die Schrift ohne Kantenglättung.

const MARIUS := preload("res://assets/sprites/marius.png")
const FRANK := preload("res://assets/sprites/frank.png")
const CHRIS := preload("res://assets/sprites/chris.png")
const NIKLAS := preload("res://assets/sprites/niklas.png")
const ANOUK := preload("res://assets/sprites/anouk.png")
const TIMO := preload("res://assets/sprites/timo.png")
const MATS := preload("res://assets/sprites/mats.png")
const NAOMI := preload("res://assets/sprites/naomi.png")
const DANA := preload("res://assets/sprites/dana.png")
const RICARDA := preload("res://assets/sprites/ricarda.png")
## Die geplanten Figuren (Characters.LIST mit "planned": true): Bild wie bei den anderen, noch nicht spielbar
const PLANNED_HEROES := {
	"jule": preload("res://assets/sprites/jule.png"),
	"ben": preload("res://assets/sprites/ben.png"),
	"leonie": preload("res://assets/sprites/leonie.png"),
	"okan": preload("res://assets/sprites/okan.png"),
	"greta": preload("res://assets/sprites/greta.png"),
	"yusuf": preload("res://assets/sprites/yusuf.png"),
	"mia": preload("res://assets/sprites/mia.png"),
	"hendrik": preload("res://assets/sprites/hendrik.png"),
	"svenja": preload("res://assets/sprites/svenja.png"),
	"kemal": preload("res://assets/sprites/kemal.png"),
	"paula": preload("res://assets/sprites/paula.png"),
	"lars": preload("res://assets/sprites/lars.png"),
	"ilse": preload("res://assets/sprites/ilse.png"),
	"jannik": preload("res://assets/sprites/jannik.png"),
	"deniz": preload("res://assets/sprites/deniz.png"),
	"fiona": preload("res://assets/sprites/fiona.png"),
	"tobias": preload("res://assets/sprites/tobias.png"),
	"elif": preload("res://assets/sprites/elif.png"),
	"malte": preload("res://assets/sprites/malte.png"),
	"rosa": preload("res://assets/sprites/rosa.png"),
	"john": preload("res://assets/sprites/john.png"),
	# Domir war nie geplant, sein Bild kommt aber aus derselben Liste (tools/figuren.py)
	"domir": preload("res://assets/sprites/domir.png"),
	# Henno ebenso (ganz neu, 05.12.2026)
	"henno": preload("res://assets/sprites/henno.png"),
}
const ENEMIES := preload("res://assets/sprites/enemies.png")
const CFO := preload("res://assets/sprites/cfo.png")
const LOCUST := preload("res://assets/sprites/locust.png")
## Endbosse der anderen Models: Outsourcer und Liquidator je vier Laufbilder, der Aufsichtsrat drei Köpfe untereinander
const OUTSOURCER := preload("res://assets/sprites/outsourcer.png")
const LIQUIDATOR := preload("res://assets/sprites/liquidator.png")
const BOARD := preload("res://assets/sprites/board.png")
## Dieselben vier Endbosse groß als Pflichttermin („finale“, tools/endbosse.py), gleicher Aufbau wie die alten: Heuschrecke
## 60 × 76, Outsourcer 56 × 70, Liquidator im Abrissbagger 70 × 66, Aufsichtsrat in Ledersesseln 40 × 50 je Bild
const LOCUST_BIG := preload("res://assets/sprites/locust_gross.png")
const OUTSOURCER_BIG := preload("res://assets/sprites/outsourcer_gross.png")
const LIQUIDATOR_BIG := preload("res://assets/sprites/liquidator_gross.png")
const BOARD_BIG := preload("res://assets/sprites/board_gross.png")
## Endboss des Cloud-Campus: Zeile 0 die Primärinstanz, Zeile 1 ein Replikat, je vier Laufbilder und zwei Posen
const HYPERSCALER := preload("res://assets/sprites/hyperscaler.png")
## Mining-Halle: der Krypto-Wal (vier Laufbilder und zwei Posen), der CEO in Leather Jacket (Zeile 0 mit Jacke, Zeile 1 ohne)
const WHALE := preload("res://assets/sprites/whale.png")
const CEO_LEDER := preload("res://assets/sprites/ceo_leder.png")
## Steueroase: der Jetski-Investor auf seinem Jetski (vier Bilder auf den Wellen, Ausholen, Rammen; je 40 × 32)
const JETSKI := preload("res://assets/sprites/jetski.png")
## Steueroase, Teil 2: die Holding in drei Zeilen (Tresor auf Rädern, Briefkastenfirma, Briefkasten auf dem Pfosten, je
## 40 × 32, vier Laufbilder und zwei Posen) und die Yacht des Yacht-Investors (112 × 48, Bug rechts)
const HOLDING := preload("res://assets/sprites/holding.png")
const YACHT := preload("res://assets/sprites/yacht.png")
## Metaverse: der Avatar-CEO (Zeile 0 mit Beinen, 1 Klon ohne Beine, 2 Absturz; je vier Schwebebilder und zwei Posen)
const AVATAR_CEO := preload("res://assets/sprites/avatar_ceo.png")
## Die Endbosse der Ebenen 2 und 3 groß als Pflichttermin („finale“, tools/endbosse.py), gleicher Aufbau wie die alten:
## Hyperscaler 64 × 86 (Zeile 1 das Replikat, im Spiel nie groß), Krypto-Wal 76 × 60, Holding 66 × 50 (die
## Briefkastenfirma kleiner im selben Feld), Avatar-CEO 70 × 70
const HYPERSCALER_BIG := preload("res://assets/sprites/hyperscaler_gross.png")
const WHALE_BIG := preload("res://assets/sprites/whale_gross.png")
const HOLDING_BIG := preload("res://assets/sprites/holding_gross.png")
const AVATAR_CEO_BIG := preload("res://assets/sprites/avatar_ceo_gross.png")
const HFT :=preload("res://assets/sprites/hft.png")
const FRONTIER :=preload("res://assets/sprites/frontier.png")
## Singularität, Überstunden: der Hausmeister (vier Laufbilder und zwei Posen, je 24 × 32)
const HAUSMEISTER := preload("res://assets/sprites/hausmeister.png")
const ITEMS := preload("res://assets/sprites/items.png")
const ICONS := preload("res://assets/sprites/icons.png")
const POOF := preload("res://assets/sprites/poof.png")
const CARPET := preload("res://assets/sprites/carpet.png")
const DECOR := preload("res://assets/sprites/decor.png")
const SNACK := preload("res://assets/sprites/snack.png")
const CRATE := preload("res://assets/sprites/crate.png")
const CHAMPAGNE := preload("res://assets/sprites/champagne.png")
const FLOOR_DATACENTER := preload("res://assets/sprites/floor_datacenter.png")
const FLOOR_FACTORY := preload("res://assets/sprites/floor_factory.png")
const FLOOR_MARBLE := preload("res://assets/sprites/floor_marble.png")
const FLOOR_CAMPUS := preload("res://assets/sprites/floor_campus.png")
const FLOOR_HALLE := preload("res://assets/sprites/floor_halle.png")
const FLOOR_OASE := preload("res://assets/sprites/floor_oase.png")
const FLOOR_METAVERSE := preload("res://assets/sprites/floor_metaverse.png")
const FLOOR_HANDELSSAAL := preload("res://assets/sprites/floor_handelssaal.png")
const FLOOR_SINGULARITAET := preload("res://assets/sprites/floor_singularitaet.png")
## Mauern der Karten (Walls, tools/mauern.py): Kacheln zu 16 Pixeln, je Thema WallPlans.ROWS Zeilen
const WALLS := preload("res://assets/sprites/walls.png")
## Rig eines Miners in der Mining-Halle (heil und kaputt, je 24 × 32)
const RIG := preload("res://assets/sprites/rig.png")
const OBSTACLES := preload("res://assets/sprites/obstacles.png")
## Postkarten der Karten für die Wahl, je 128 × 72, in der Reihenfolge von Maps.LIST
const MAPS := preload("res://assets/sprites/maps.png")
const POSTCARD := Vector2i(128, 72)
## Aktenkoffer-Show: Figur in drei Gesichtern, Hände, Koffer in Stufen (Lagen in AtlasIndex.SHOW)
const CHEST_SHOW := preload("res://assets/sprites/chest_show.png")
## Backofen-Show: der CEO in Leather Jacket je Pose (Körper, Handschuhe), Ofen in drei Stufen, Karte kalt und glühend
## (Lagen in AtlasIndex.OVEN)
const OVEN_SHOW := preload("res://assets/sprites/ofen_show.png")
## Schließfach-Show: der Yacht-Investor wie der Mann der Koffer-Show (gleiche Lagen aus AtlasIndex.SHOW), darunter der
## Schlüssel zum Bankschließfach (Lagen in AtlasIndex.YACHT)
const YACHT_SHOW := preload("res://assets/sprites/yacht_show.png")
const FONT_FILE := preload("res://assets/fonts/PixelOperator.ttf")
const BOLD_FILE := preload("res://assets/fonts/PixelOperator-Bold.ttf")
## Kleine Fassung auf 8-Pixel-Raster (gleich breit, halb so hoch), für Beschriftungen unter Bildern
const SMALL_FILE := preload("res://assets/fonts/PixelOperator8.ttf")
const SMALL := 8
## Pixel Operator ist auf einem 16-Pixel-Raster gezeichnet: pixelgenau in 16, 32, 48. Größe des Fließtexts (text_size).
const TEXT := 16
## Fusion Pixel 12 px (TakWolf, SIL OFL 1.1, Variante zh_hans, Release 2026.10.16; Wunsch von chrizz 22.10.2026, Lizenz in
## assets/fonts/FusionPixel-LICENSE.txt): bei Chinesisch für alle Texte, in den anderen Sprachen Ersatzschrift hinter
## Pixel Operator (chinesische Spitznamen, der Name der Sprache). Pixelgenau in 12, 24, 36, ohne Fettschnitt. In jedem
## Spielpaket, seit 09.12.2026 auch im Web: Als Ersatzschrift macht sie die Zeilen höher (16er-Zeile 22 statt 16 Pixel),
## alle Layouts rechnen damit; ohne sie lagen im Web Texte übereinander, bis sie nachgeladen war.
const CJK_PATH := "schrift/fusion-pixel-12px-proportional-zh_hans.otf.woff2"
## Dieselbe Schrift in der japanischen Fassung (Kanji in japanischer Form, Kana): bei Japanisch für alle Texte, mit der
## chinesischen als Ersatzschrift für Spitznamen. Gleiches Release, gleiche Lizenz.
const JA_PATH := "schrift/fusion-pixel-12px-proportional-ja.otf.woff2"
const CJK_TEXT := 12

## Zellen in items.png und icons.png
const CELL := 16
const COLUMNS := 8
## Figuren: 24 × 32 je Bild
const FRAME := Vector2i(24, 32)

static var _icons := {}
## Gemischte Postkarten geplanter Models (tree_postcard)
static var _merged := {}
## Verglitchte Postkarten für den Teaser im Kartenbaum, je Karte und Bild (glitch_postcard)
static var _glitched := {}
static var _font: Font
static var _bold: Font
static var _small: Font
## Fusion Pixel zh_hans, sobald geladen (aus dem Spielpaket)
static var _cjk: FontFile
## Die Schrift aller Texte bei Chinesisch: bis Fusion Pixel da ist, steht Pixel Operator darunter, dann wechselt sie
## an Ort und Stelle (base_font), und alles, was sie benutzt, zeichnet neu.
static var _cjk_face: FontVariation
static var _cjk_http: HTTPRequest
## Die japanische Fassung, wie _cjk, _cjk_face und _cjk_http
static var _ja: FontFile
static var _ja_face: FontVariation
static var _ja_http: HTTPRequest


static func cell_rect(index: int) -> Rect2:
	return Rect2((index % COLUMNS) * CELL, (index >> 3) * CELL, CELL, CELL)


## Ausschnitt eines Kleinteils in items.png, etwa „mouse“ oder „token_s0“.
static func item_rect(item: String) -> Rect2:
	return cell_rect(AtlasIndex.ITEMS[item])


## Bildzeichen aus icons.png als eigene Textur, für TextureRect und Buttons.
static func icon(icon_name: String) -> AtlasTexture:
	if not _icons.has(icon_name):
		var texture := AtlasTexture.new()
		texture.atlas = ICONS
		texture.region = cell_rect(AtlasIndex.ICONS[icon_name])
		_icons[icon_name] = texture
	return _icons[icon_name]


## Ein Bild einer Figur (Spielfigur, Gegner) als eigene Textur, etwa fürs Titelbild. Spielfiguren
## dürfen höher als 32 Pixel sein (Chris), dann zählt die Höhe ihres Bildes.
static func frame(texture: Texture2D, column: int, row: int = 0) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	var height := FRAME.y if texture == ENEMIES else texture.get_height()
	atlas.region = Rect2(column * FRAME.x, row * height, FRAME.x, height)
	return atlas


## Ausschnitt eines Bildes in chest_show.png, etwa „mann“ oder „deckel_2“.
static func show_rect(part: String) -> Rect2:
	var cell: Array = AtlasIndex.SHOW[part]
	return Rect2(cell[0], cell[1], cell[2], cell[3])


## Ausschnitt eines Bildes in ofen_show.png, etwa „ceo_greifen“ oder „ofen_auf“.
static func oven_rect(part: String) -> Rect2:
	var cell: Array = AtlasIndex.OVEN[part]
	return Rect2(cell[0], cell[1], cell[2], cell[3])


## Ausschnitt eines Bildes in yacht_show.png unter der Figur, etwa „schluessel“.
static func yacht_rect(part: String) -> Rect2:
	var cell: Array = AtlasIndex.YACHT[part]
	return Rect2(cell[0], cell[1], cell[2], cell[3])


## Bodentextur einer Karte (Maps.LIST), 64 × 64 und nahtlos.
static func floor_texture(map_id: String) -> Texture2D:
	match map_id:
		"rechenzentrum":
			return FLOOR_DATACENTER
		"fabrik":
			return FLOOR_FACTORY
		"zentrale":
			return FLOOR_MARBLE
		"campus":
			return FLOOR_CAMPUS
		"halle":
			return FLOOR_HALLE
		"oase":
			return FLOOR_OASE
		"metaverse":
			return FLOOR_METAVERSE
		"handelssaal":
			return FLOOR_HANDELSSAAL
		"singularitaet":
			return FLOOR_SINGULARITAET
	return CARPET


## Was man auf einer Karte kaputt hauen kann (heil und kaputt nebeneinander, je 24 × 32).
static func prop_texture(prop: String) -> Texture2D:
	match prop:
		"crate":
			return CRATE
		"bar":
			return CHAMPAGNE
	return SNACK


## Postkarte einer Karte als eigene Textur.
## Postkarte im Kartenbaum: die eigene, bei geplanten Models (Maps.PLANNED), bis sie eine haben, links die Hälfte des
## einen Elternteils und rechts die des anderen mit einer goldenen Naht; weiter unten im Baum entsprechend gemischt.
static func tree_postcard(map_id: String) -> Texture2D:
	if not Maps.is_planned(map_id):
		return postcard(map_id)
	if not _merged.has(map_id):
		_merged[map_id] = ImageTexture.create_from_image(_postcard_image(map_id))
	return _merged[map_id]


static func _postcard_image(map_id: String) -> Image:
	if not Maps.is_planned(map_id):
		var sheet := MAPS.get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_RGBA8)
		return sheet.get_region(Rect2i(Maps.index_of(map_id) * POSTCARD.x, 0, POSTCARD.x, POSTCARD.y))
	var parents := Maps.tree_parents(map_id)
	# Ohne Eltern (der Rohbau der Tests steht nicht im Baum): die Karte, auf der er gebaut ist
	if parents.size() != 2:
		return _postcard_image(str(Maps.LIST[0]["id"]))
	var left := _postcard_image(parents[0])
	var right := _postcard_image(parents[1])
	var half := POSTCARD.x / 2
	var out := Image.create(POSTCARD.x, POSTCARD.y, false, Image.FORMAT_RGBA8)
	out.blit_rect(left, Rect2i(half / 2, 0, half, POSTCARD.y), Vector2i.ZERO)
	out.blit_rect(right, Rect2i(half / 2, 0, half, POSTCARD.y), Vector2i(half, 0))
	out.fill_rect(Rect2i(half - 1, 0, 2, POSTCARD.y), UiTheme.GOLD)
	return out


## Verglitchte Postkarte eines geplanten Models für den Teaser im Kartenbaum (Maps.PLANNED „teaser“: „glitch“,
## MapCard.animate; Wunsch von chrizz, das Metaverse glitcht): „ruhe“ leicht gestört statt der Mischkarte, „a“ und
## „b“ die beiden Bilder eines kurzen Ausbruchs. Erst die Naht in Rot und Cyan aufgespalten, dann ein Schachbrett aus
## Magenta und Schwarz (fehlende Textur), zuletzt waagerechte Bänder versetzt; was rechts hinausfällt, kommt links
## wieder herein (wie die Karte ohne Ränder). Alles in der Mitte (x 32–95, y 20–50), damit es auch im kleinsten
## Ausschnitt zu sehen ist, das Schachbrett neben dem Schloss (x 54–74). Die Mischkarte selbst bleibt sauber, Kinder im Baum erben nichts.
static func glitch_postcard(map_id: String, kind: String) -> Texture2D:
	var key := map_id + ":" + kind
	if not _glitched.has(key):
		var image := _postcard_image(map_id)
		var half := POSTCARD.x / 2
		var seam := Vector2i(26, 20) if kind == "ruhe" else Vector2i(0, POSTCARD.y)
		var split := 1 if kind == "ruhe" else 2
		image.fill_rect(Rect2i(half - 1 - split, seam.x, 1, seam.y), UiTheme.RED)
		image.fill_rect(Rect2i(half + split, seam.x, 1, seam.y), UiTheme.CYAN)
		match kind:
			"ruhe":
				_checker(image, Rect2i(84, 34, 4, 4))
				_band(image, 31, 33, 2)
			"a":
				_checker(image, Rect2i(80, 30, 8, 8))
				_band(image, 29, 34, 5)
				_band(image, 40, 42, -4)
				_band(image, 20, 22, 3)
			_:
				_checker(image, Rect2i(36, 36, 8, 8))
				_band(image, 36, 39, -5)
				_band(image, 29, 30, 3)
				_band(image, 48, 50, -4)
		_glitched[key] = ImageTexture.create_from_image(image)
	return _glitched[key]


## Schachbrett aus 2-Pixel-Feldern in Magenta und Schwarz, wie eine fehlende Textur
static func _checker(image: Image, area: Rect2i) -> void:
	for y in range(area.position.y, area.end.y, 2):
		for x in range(area.position.x, area.end.x, 2):
			var odd := ((x - area.position.x) / 2 + (y - area.position.y) / 2) % 2 == 1
			image.fill_rect(Rect2i(x, y, 2, 2), Color.BLACK if odd else Color.MAGENTA)


## Zeilen from bis to (einschließlich) um shift Pixel verschieben, mit Umlauf
static func _band(image: Image, from: int, to: int, shift: int) -> void:
	var width := image.get_width()
	var rows := image.get_region(Rect2i(0, from, width, to - from + 1))
	var cut := posmod(-shift, width)
	image.blit_rect(rows, Rect2i(cut, 0, width - cut, rows.get_height()), Vector2i(0, from))
	if cut > 0:
		image.blit_rect(rows, Rect2i(0, 0, cut, rows.get_height()), Vector2i(width - cut, from))


static func postcard(map_id: String) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = MAPS
	texture.region = Rect2(Maps.index_of(map_id) * POSTCARD.x, 0, POSTCARD.x, POSTCARD.y)
	return texture


## Pixel Operator (Jayvee Enaguas, CC0; seit 0.17.12 auf Wunsch von chrizz, davor Tektur und Pixelify Sans), um ∞,
## Pfeile, ✓ und ✗ ergänzt, das & neu gezeichnet (tools/schrift.py): ohne Kantenglättung, damit die Pixel scharf bleiben.
## Ohne Ligaturen (bei Pixelify sah „fi“ wie ein A aus).
## Bei Chinesisch und Japanisch Fusion Pixel (_east).
static func font() -> Font:
	if Lang.cjk():
		return _east()
	if _font == null:
		_font = _with_cjk(_pixel(FONT_FILE))
	return _font


## Dieselbe Schrift fett (eigene Datei); Fusion Pixel hat keinen Fettschnitt
static func bold() -> Font:
	if Lang.cjk():
		return _east()
	if _bold == null:
		_bold = _with_cjk(_pixel(BOLD_FILE))
	return _bold


## Die kleine Fassung, in Größe small_size (bei Chinesisch Fusion Pixel in 12: in 8 Pixeln ist kein Schriftzeichen lesbar)
static func small() -> Font:
	if Lang.cjk():
		return _east()
	if _small == null:
		_small = _with_cjk(_pixel(SMALL_FILE))
	return _small


## Größe des Fließtexts in der Schrift der Sprache: 16 (Pixel Operator) oder 12 (Fusion Pixel)
static func text_size() -> int:
	return CJK_TEXT if Lang.cjk() else TEXT


static func small_size() -> int:
	return CJK_TEXT if Lang.cjk() else SMALL


## Fusion Pixel in der Fassung der Sprache
static func _east() -> Font:
	return _japanese() if Lang.current == "ja" else _chinese()


static func _japanese() -> Font:
	if _ja_face == null:
		_ja_face = FontVariation.new()
		var file := _ja_file()
		_ja_face.base_font = file if file != null else _pixel(FONT_FILE)
	return _ja_face


static func _ja_file() -> FontFile:
	if _ja == null and ResourceLoader.exists("res://" + JA_PATH):
		_use_ja(load("res://" + JA_PATH) as FontFile)
	return _ja


static func _use_ja(file: FontFile) -> void:
	if file == null:
		return
	_ja = _pixel(file)
	if _cjk != null:
		_ja.fallbacks = [_cjk]
	if _ja_face != null:
		_ja_face.base_font = _ja


static func _chinese() -> Font:
	if _cjk_face == null:
		_cjk_face = FontVariation.new()
		var file := _cjk_file()
		_cjk_face.base_font = file if file != null else _pixel(FONT_FILE)
	return _cjk_face


## Fusion Pixel zh_hans aus dem Spielpaket (überall, seit 09.12.2026 auch im Web); load_cjk holt sie nur, wenn sie fehlt.
static func _cjk_file() -> FontFile:
	if _cjk == null and ResourceLoader.exists("res://" + CJK_PATH):
		_use_cjk(load("res://" + CJK_PATH) as FontFile)
	return _cjk


## Pixel Operator mit Fusion Pixel als Ersatzschrift, sobald es sie gibt.
static func _with_cjk(file: FontFile) -> FontFile:
	var cjk := _cjk_file()
	if cjk != null and not file.fallbacks.has(cjk):
		file.fallbacks = [cjk]
	return file


static func _use_cjk(file: FontFile) -> void:
	if file == null:
		return
	_cjk = _pixel(file)
	if _cjk_face != null:
		_cjk_face.base_font = _cjk
	for latin in [_font, _bold, _small]:
		if latin != null:
			(latin as FontFile).fallbacks = [_cjk]
	if _ja != null:
		_ja.fallbacks = [_cjk]


## Fusion Pixel holen, wenn sie gebraucht wird: bei Chinesisch, in der Sprachwahl, für chinesische Spitznamen; bei
## Japanisch nur die japanische Fassung (sie hat dieselben Zeichen, die chinesische käme nur als Ersatz für Pixel Operator
## dazu, sobald eine andere Sprache sie braucht). Im Web per HTTP aus schrift/ neben dem Spiel (wie die Musik in Sfx),
## host hält die Anfrage; die chinesische liegt seit 09.12.2026 auch dort im Paket, geholt wird dann nur die japanische.
static func load_cjk(host: Node) -> void:
	if not OS.has_feature("web"):
		return
	if Lang.current != "ja" and _cjk_file() == null and not is_instance_valid(_cjk_http):
		_cjk_http = _fetch(host, CJK_PATH, func(file: FontFile) -> void:
			if file != null:
				_use_cjk(file)
			# Nicht zu holen: beim nächsten Bedarf noch einmal (geholt fragt _cjk_file vorher)
			_cjk_http = null)
	if Lang.current == "ja" and _ja_file() == null and not is_instance_valid(_ja_http):
		_ja_http = _fetch(host, JA_PATH, func(file: FontFile) -> void:
			if file != null:
				_use_ja(file)
			_ja_http = null)


## Holt eine Schrift neben dem Spiel; done bekommt die Datei oder null. Liefert die Anfrage oder null, wenn sie nicht
## losging (dann kam done schon mit null).
static func _fetch(host: Node, path: String, done: Callable) -> HTTPRequest:
	var http := HTTPRequest.new()
	host.add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		var file: FontFile = null
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			file = FontFile.new()
			file.data = body
		http.queue_free()
		done.call(file))
	var url: Variant = JavaScriptBridge.eval("new URL('%s', location.href).href" % path, true)
	if http.request(str(url)) != OK:
		http.queue_free()
		done.call(null)
		return null
	return http


## Braucht der Text chinesische, japanische oder koreanische Zeichen (ab U+2E80), lädt Fusion Pixel nach.
static func need_cjk(text: String, host: Node) -> void:
	for k in text.length():
		if text.unicode_at(k) >= 0x2E80:
			load_cjk(host)
			return


static func _pixel(file: FontFile) -> FontFile:
	file.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	file.hinting = TextServer.HINTING_NONE
	file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	file.opentype_feature_overrides = _no_ligatures()
	return file


## Größe in der Schrift der Sprache für eine Größe, wie sie im Code steht (gestaltet für die frühere Schrift mit 13 und
## 26): 13 → 16, 26 → 32, 39 → 48 in Pixel Operator, 12, 24, 36 in Fusion Pixel, immer ein Vielfaches des Rasters.
static func size(design: int) -> int:
	var unit := text_size()
	return maxi(unit, roundi(design / 13.0) * unit)


## Kontur passend dazu: Godot zieht sie mit outline_size / 4 Pixeln (FreeType), also Vielfache von 4, damit sie in 1× und
## 2× auf ganzen Pixeln liegt: 4 → 1 Pixel (Text 16, „Neu!“, Ziffern), 6 und 8 → 8 = 2 Pixel (Überschriften).
static func outline(design: int) -> int:
	return 0 if design <= 0 else 4 * maxi(1, roundi(design / 4.0))


static func _no_ligatures() -> Dictionary:
	var server := TextServerManager.get_primary_interface()
	return {server.name_to_tag("liga"): 0, server.name_to_tag("clig"): 0}
