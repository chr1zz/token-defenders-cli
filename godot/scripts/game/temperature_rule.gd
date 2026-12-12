class_name TemperatureRule
extends MapRule
## Kartenregel der Singularität: die Temperatur (Kartenbaum, Ebene 4; docs/konzept-singularitaet.md). Ein Wert von LOW um
## 9 Uhr bis HIGH um 17 Uhr, stetig mit der Uhr, in Überstunden bleibt er bei HIGH. Im Hud unter der Marktzeile als Zahl
## mit Thermometer und Wort („präzise“, „kreativ“, „wild“; Hud.temperature_text), nie nur Farbe.
##
## Je heißer, desto zufälliger:
## - Ein Teil der Gegner aus dem Nachschub ist halluziniert (dream_share, Spawner._spawn_one, Flag F_DREAM): gestrichelter
##   Umriss und „?“ über dem Kopf (Hazards), geht durch die Figur hindurch, platzt beim ersten Treffer ohne Beute
##   (Enemies.vanish). Fähigkeiten mit eigener Gefahr (Folie, Meeting, Fächer, Kapitalabruf) haben sie nicht (DREAM_STYLES).
##   Ebenso viele Erledigte lassen zusätzlich einen halluzinierten Token fallen (Pickups.FAKE, Game.on_kill), der beim
##   Einsammeln zerfällt; Magnet und Feierabendrunde holen nur echte.
## - Ab CREATIVE kommt ein Gegner aus dem Nachschub gelegentlich als andere Sorte des Nachschubs (swap_kind, wie beim
##   Sampling).
## - Ab WILD ist beim Aufstieg mit offer_chance ein Angebot halluziniert (Game._offer): mit „?“ markiert, gewählt gibt es ein
##   zufälliges anderes Upgrade (Inventory.surprise). Bots nehmen es nie.
## Dazu kopieren Agenten die Fähigkeit des nächsten Gegners (ModelFoes, hier je Schritt gerufen).
##
## Gewürfelt wird mit einem eigenen Zufall aus dem Rundenseed (rng), damit der Zufall der Runde sonst unberührt bleibt.
## Online geht der Wert mit dem Spielstand (encode), das Bit für Halluzinierte je Gegner und Token in KoopSnapshot.
## In der Feierabendrunde ruht die Regel wie alle (Game.rules_live): keine neuen Halluzinationen mehr.

const LOW := 0.2
const HIGH := 2.0
## Ab hier halluziniert das Modell überhaupt, bei HIGH zu DREAM_MAX
const DREAM_FROM := 0.3
const DREAM_MAX := 0.22
## Wörter im Hud: unter CREATIVE „präzise“, unter WILD „kreativ“, darüber „wild“
const CREATIVE := 1.0
const WILD := 1.5
## Sortenwechsel ab CREATIVE, bei HIGH SWAP_MAX der Gegner aus dem Nachschub
const SWAP_MAX := 0.25
## Halluziniertes Angebot ab WILD: Chance je Aufstieg, steigt bis HIGH
const OFFER_CHANCE := Vector2(0.35, 0.7)
## Stile, die ein Halluzinierter behalten darf (die übrigen erzeugen eigene Gefahren: Würfe, Meetings, Abrufe; er läuft
## dann einfach heran)
const DREAM_STYLES := [EnemyTypes.Style.PLAIN, EnemyTypes.Style.PACK, EnemyTypes.Style.LUNGE, EnemyTypes.Style.ZIGZAG,
	EnemyTypes.Style.CHARGE, EnemyTypes.Style.HOP, EnemyTypes.Style.GLIDE, EnemyTypes.Style.GRID]
## Lichtpunkte am Boden: entlang jeder FLOW_EVERY-ten Linie des Knotennetzes (Raster FLOW_STEP ab FLOW_OFFSET, wie
## karten.floor_singularitaet), Abstand FLOW_GAP, Tempo FLOW_SPEED (Bewegung, kein Blinken)
const FLOW_STEP := 32.0
const FLOW_OFFSET := 16.0
const FLOW_EVERY := 3
const FLOW_GAP := 112.0
const FLOW_SPEED := 18.0
const FLOW_SIZE := 16.0

## Die Temperatur
var value := LOW
## Zählung der Runde (Tests, balance.gd): halluzinierte Gegner, geplatzte, halluzinierte Tokens, zerfallene,
## Sortenwechsel, halluzinierte Angebote und wie oft eines gewählt wurde
var dreams := 0
var popped := 0
var fakes := 0
var fizzled := 0
var swapped := 0
var offers := 0
var taken := 0
var rng := RandomNumberGenerator.new()
## Agenten (ModelFoes)
var foes: ModelFoes
## Welche Stufe schon angesagt wurde (0 präzise, 1 kreativ, 2 wild)
var _said := 0
## Sorten des Nachschubs der Karte (Wellen und „mix“), für den Sortenwechsel
var _kinds := PackedInt32Array()
var _dot := Rect2()


func setup(game_: Game) -> void:
	super(game_)
	game.temperature = self
	rng.seed = hash([game.seed_value, "temperatur"])
	foes = ModelFoes.new(game)
	for wave: Dictionary in Spawner.WAVES:
		for entry: Array in wave["types"]:
			if not _kinds.has(int(entry[0])):
				_kinds.append(int(entry[0]))
	for entry: Array in game.map.get("mix", []):
		if not _kinds.has(int(entry[1])):
			_kinds.append(int(entry[1]))
	_dot = Art.item_rect("lichtpunkt")
	value = at(game.time)


## Die Temperatur zur Spielzeit t (Sekunden): stetig von LOW um 9 Uhr bis HIGH um 17 Uhr, danach HIGH.
static func at(t: float) -> float:
	return lerpf(LOW, HIGH, clampf(t / Game.RUN_LENGTH, 0.0, 1.0))


## Stufe für Wort und Ansage: 0 präzise, 1 kreativ, 2 wild.
func stage() -> int:
	return 2 if value >= WILD else (1 if value >= CREATIVE else 0)


static func word(stage_: int) -> String:
	return ["präzise", "kreativ", "wild"][clampi(stage_, 0, 2)]


## Anteil halluzinierter Gegner und Tokens (0 bis DREAM_MAX).
func dream_share() -> float:
	if not game.rules_live():
		return 0.0
	return DREAM_MAX * clampf((value - DREAM_FROM) / (HIGH - DREAM_FROM), 0.0, 1.0)


## Anteil der Sortenwechsel (0 unter CREATIVE).
func swap_share() -> float:
	if not game.rules_live() or value < CREATIVE:
		return 0.0
	return SWAP_MAX * clampf((value - CREATIVE) / (HIGH - CREATIVE), 0.0, 1.0)


## Chance auf ein halluziniertes Angebot je Aufstieg (0 unter WILD).
func offer_chance() -> float:
	if not game.rules_live() or value < WILD:
		return 0.0
	return lerpf(OFFER_CHANCE.x, OFFER_CHANCE.y, clampf((value - WILD) / (HIGH - WILD), 0.0, 1.0))


## Spawner._spawn_one: Sorte des Nachschubs, ab CREATIVE gelegentlich eine andere Sorte des Nachschubs der Karte.
func swap_kind(type: int) -> int:
	var share := swap_share()
	if share <= 0.0 or _kinds.size() < 2 or rng.randf() >= share:
		return type
	var other := _kinds[rng.randi_range(0, _kinds.size() - 2)]
	if other == type:
		other = _kinds[_kinds.size() - 1]
	swapped += 1
	return other


## Spawner._spawn_one: Ist dieser Gegner halluziniert? Dann Flag und harmloser Stil.
func dream(slot: int) -> void:
	if slot < 0 or rng.randf() >= dream_share():
		return
	var e := game.enemies
	if e.flags[slot] & (EnemyTypes.F_BOSS | EnemyTypes.F_ELITE | EnemyTypes.F_PROP | EnemyTypes.F_STEERED):
		return
	e.flags[slot] |= EnemyTypes.F_DREAM
	if not DREAM_STYLES.has(e.style[slot]):
		e.style[slot] = EnemyTypes.Style.PLAIN
		e.cool[slot] = INF
	dreams += 1


## Game.on_kill: zusätzlich ein halluzinierter Token? (gleicher Anteil wie bei den Gegnern)
func fake_token() -> bool:
	if rng.randf() < dream_share():
		fakes += 1
		return true
	return false


## Game._offer: Wird beim Aufstieg ein Angebot halluziniert?
func fake_offer() -> bool:
	return rng.randf() < offer_chance()


# ---------------------------------------------------------------------------
# Je Schritt

func update(dt: float) -> void:
	value = at(game.time)
	var now := stage()
	if now > _said:
		_said = now
		if now == 1:
			game.announce(Lang.t("Temperatur 1,0: Das Modell wird kreativ. Nicht alles hier gibt es wirklich!"), true)
		else:
			game.announce(Lang.t("Temperatur 1,5: Das Modell wird wild. Auch Angebote können halluziniert sein!"), true)
		Sfx.play("ding", 1.3, -4.0)
	foes.update(dt)


## Lichtpunkte, die auf den Linien des Knotennetzes entlangfließen (nur Deko; aus dem Item-Atlas, damit die Aufrufe
## gebündelt bleiben).
func draw_ground(canvas: CanvasItem) -> void:
	if not _dot.has_area():
		return
	var view := game.view_rect().grow(FLOW_GAP)
	var texture := Art.ITEMS
	var shift := game.time * FLOW_SPEED
	var color := Color(1, 1, 1, 0.75)
	var period := FLOW_STEP * FLOW_EVERY
	var half := FLOW_SIZE * 0.5
	# Senkrechte Linien (abwärts) und waagerechte (nach rechts), je jede FLOW_EVERY-te
	var first := ceilf((view.position.x - FLOW_OFFSET) / period) * period + FLOW_OFFSET
	var x := first
	while x < view.end.x:
		var lane := roundi((x - FLOW_OFFSET) / period)
		var phase := fposmod(shift + lane * 41.0, FLOW_GAP)
		var y := floorf(view.position.y / FLOW_GAP) * FLOW_GAP + phase
		while y < view.end.y:
			canvas.draw_texture_rect_region(texture, Rect2(x - half, y - half, FLOW_SIZE, FLOW_SIZE), _dot, color)
			y += FLOW_GAP
		x += period
	first = ceilf((view.position.y - FLOW_OFFSET - FLOW_STEP) / period) * period + FLOW_OFFSET + FLOW_STEP
	var y2 := first
	while y2 < view.end.y:
		var lane := roundi((y2 - FLOW_OFFSET) / period)
		var phase := fposmod(shift + lane * 29.0, FLOW_GAP)
		var x2 := floorf(view.position.x / FLOW_GAP) * FLOW_GAP + phase
		while x2 < view.end.x:
			canvas.draw_texture_rect_region(texture, Rect2(x2 - half, y2 - half, FLOW_SIZE, FLOW_SIZE), _dot, color)
			x2 += FLOW_GAP
		y2 += period


# ---------------------------------------------------------------------------
# Spielstand

func encode(_center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(clampi(roundi(value * 100.0), 0, 255))
	return b.data_array


func decode(data: PackedByteArray, _center: Vector2) -> void:
	if data.size() < 1:
		return
	value = data[0] / 100.0
