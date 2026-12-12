class_name MarketRule
extends MapRule
## Kartenregel des Handelssaals: der Marktindex (Kartenbaum, Ebene 3; docs/konzept-handelssaal.md). Ein Index von 0 bis
## 100, Start START, oben im Hud als Zahl mit Pfeil und Wort (Hud.market_text: „Bullenmarkt“, „Bärenmarkt“, „Seitwärts“),
## nie nur Farbe.
##
## Der Spieler treibt ihn: Jeder Erledigte hebt ihn um KILL_GAIN mal den Abstand nach oben (also immer zäher gegen 100),
## verlorenes Leben der Figuren senkt ihn um HURT_LOSS je Prozent (mal dem Abstand nach unten), wer länger als IDLE_AFTER
## steht (langsamer als IDLE des vollen Tempos), senkt ihn um IDLE_LOSS je Sekunde. Dazu strebt er mit DRIFT zur Mitte.
##
## Wirkung stufenlos ab den Schwellen (BULL, BEAR), voll FULL Punkte dahinter: Im Bullenmarkt laufen gewöhnliche Gegner
## bis zu BULL_SPEED schneller und Tokens sind bis zu BULL_TOKENS mehr wert (Game.on_kill), im Bärenmarkt laufen sie bis zu
## BEAR_SPEED langsamer und kommen mit bis zu BEAR_HP mehr Leben (Enemies.spawn). Bosse, Gelenkte und Geräte bleiben, wie sie
## sind (Enemies.MARKET_SKIP). Der Daytrader folgt dem Index in jedem Zustand, auch zwischen den Schwellen (trader_pace).
##
## Börsenglocke um 9:30, 12:00 und 16:00 (BELLS, Spielsekunden): BELL_WARN vorher Ansage und Ton, dann BELL_TIME lang die
## umgekehrte Wirkung (gerechnet mit 100 − Index). Die Glocke folgt aus der Uhr, online geht nur der Index mit dem
## Spielstand (encode).
##
## Bots kennen den Index (index, pace), brauchen aber keine Strategie dafür: Die Regel stellt keine Gefahr auf, blocks und
## danger bleiben neutral. In der Feierabendrunde ruht sie wie alle Regeln (Game.rules_live), der Index bleibt stehen.

const START := 50.0
## Schwellen: darüber Bullenmarkt, darunter Bärenmarkt; volle Wirkung FULL Punkte dahinter
const BULL := 60.0
const BEAR := 40.0
const FULL := 25.0
## Was den Index bewegt (siehe oben)
const KILL_GAIN := 0.08
const HURT_LOSS := 0.9
const IDLE := 0.3
const IDLE_AFTER := 1.0
const IDLE_LOSS := 3.0
const DRIFT := 0.018
## Wirkung bei vollem Bullen- bzw. Bärenmarkt
const BULL_SPEED := 0.2
const BULL_TOKENS := 0.5
const BEAR_SPEED := 0.2
const BEAR_HP := 0.4
## Daytrader: Tempo 1 ± TRADER bei Index 100 bzw. 0
const TRADER := 0.45
## Börsenglocke: Spielsekunden (9:30, 12:00, 16:00; eine Bürostunde sind 112,5 s), Dauer, Ankündigung
const BELLS := [56.25, 337.5, 787.5]
const BELL_TIME := 20.0
const BELL_WARN := 3.0
## Pfeil im Hud: ab so viel Änderung je Sekunde (geglättet über TREND_TIME) steigend oder fallend
const TREND_MIN := 0.25
const TREND_TIME := 1.5

## Der Index, 0 bis 100
var index := START
## Geglättete Änderung je Sekunde (Pfeil)
var trend := 0.0
## Tiefster und höchster Stand der Runde, Sekunden im Bullen- und im Bärenmarkt (Tests, balance.gd)
var low := START
var high := START
var bull_time := 0.0
var bear_time := 0.0
## Zuletzt gezählte Erledigte und Leben je Figur, Sekunden im Stand je Figur
var _kills := 0
var _hp := PackedFloat32Array()
var _idle := PackedFloat32Array()
## Welche Glocke zuletzt angekündigt und geläutet wurde (Index in BELLS, −1 keine)
var _warned := -1
var _rung := -1


func setup(game_: Game) -> void:
	super(game_)
	game.market = self
	_kills = game.kills


func _fit() -> void:
	var count := game.players.size()
	if _hp.size() != count:
		_hp.resize(count)
		_idle.resize(count)
		for k in count:
			_hp[k] = game.players[k].hp
			_idle[k] = 0.0


# ---------------------------------------------------------------------------
# Zustand

## Bullenmarkt, Bärenmarkt oder dazwischen, wie er gerade wirkt (in der Glocke umgekehrt): 1, −1, 0.
func mood() -> int:
	var value := effective()
	if value > BULL:
		return 1
	if value < BEAR:
		return -1
	return 0


## Der Index, mit dem gerechnet wird: in der Glocke gespiegelt.
func effective() -> float:
	return 100.0 - index if bell_left() > 0.0 else index


## Stärke des Bullenmarkts (0 bis 1) und des Bärenmarkts (0 bis 1) nach dem wirksamen Index.
func bull() -> float:
	return clampf((effective() - BULL) / FULL, 0.0, 1.0)


func bear() -> float:
	return clampf((BEAR - effective()) / FULL, 0.0, 1.0)


## Tempo gewöhnlicher Gegner (Enemies.update).
func pace() -> float:
	return 1.0 + BULL_SPEED * bull() - BEAR_SPEED * bear()


## Tempo des Daytraders: folgt dem wirksamen Index auch zwischen den Schwellen.
func trader_pace() -> float:
	return 1.0 + TRADER * (effective() - 50.0) / 50.0


## Leben beim Erscheinen (Enemies.spawn): im Bärenmarkt mehr. In der Feierabendrunde 1.
func toughness() -> float:
	if not game.rules_live():
		return 1.0
	return 1.0 + BEAR_HP * bear()


## Wert der Tokens eines Erledigten (Game.on_kill): im Bullenmarkt mehr.
func token_factor() -> float:
	return 1.0 + BULL_TOKENS * bull()


## Sekunden, die die laufende Börsenglocke noch umkehrt (0 ohne).
func bell_left() -> float:
	if not game.rules_live():
		return 0.0
	for at in BELLS:
		var since := game.time - float(at)
		if since >= 0.0 and since < BELL_TIME:
			return BELL_TIME - since
	return 0.0


## Sekunden bis zur nächsten Glocke (INF ohne; nur vor 17 Uhr).
func to_next_bell() -> float:
	for at in BELLS:
		if float(at) > game.time:
			return float(at) - game.time
	return INF


## Richtung für den Pfeil: 1 steigt, −1 fällt, 0 seitwärts.
func direction() -> int:
	if trend > TREND_MIN:
		return 1
	if trend < -TREND_MIN:
		return -1
	return 0


# ---------------------------------------------------------------------------
# Je Schritt

func update(dt: float) -> void:
	_fit()
	if dt <= 0.0:
		return
	var before := index
	var value := index
	# Erledigte heben ihn, gegen 100 immer zäher
	var killed := maxi(0, game.kills - _kills)
	_kills = game.kills
	value += KILL_GAIN * killed * (100.0 - value) / 50.0
	# Verlorenes Leben und Stillstand senken ihn, gegen 0 immer zäher
	var count := game.players.size()
	var loss := 0.0
	for k in count:
		var figure := game.players[k]
		var lost := maxf(0.0, _hp[k] - figure.hp)
		_hp[k] = figure.hp
		if figure.downed:
			_idle[k] = 0.0
			continue
		if lost > 0.0 and figure.max_hp > 0.0:
			loss += HURT_LOSS * 100.0 * lost / figure.max_hp
		# Online: Wer gerade wählt oder im Menü ist, für den läuft der Autopilot; er zählt nicht als stehend
		if game.nonstop and game.steered(k):
			_idle[k] = 0.0
			continue
		if HeatRule.pace_of(figure) < IDLE:
			_idle[k] += dt
			if _idle[k] > IDLE_AFTER:
				loss += IDLE_LOSS * dt / count
		else:
			_idle[k] = 0.0
	value -= loss * value / 50.0
	# Zur Mitte
	value += (START - value) * DRIFT * dt
	index = clampf(value, 0.0, 100.0)
	trend = lerpf(trend, (index - before) / dt, 1.0 - exp(-dt / TREND_TIME))
	low = minf(low, index)
	high = maxf(high, index)
	match mood():
		1:
			bull_time += dt
		-1:
			bear_time += dt
	_bells()


## Börsenglocke: ankündigen, läuten, Ende melden (nur vor 17 Uhr, in BELLS).
func _bells() -> void:
	for k in BELLS.size():
		var at := float(BELLS[k])
		if k > _warned and game.time >= at - BELL_WARN and game.time < at:
			_warned = k
			game.announce(Lang.t("Börsenglocke in %d s: Der Markt dreht sich!") % roundi(BELL_WARN), true)
			Sfx.play("ding", 0.8)
		if k > _rung and game.time >= at and game.time < at + BELL_TIME:
			_rung = k
			_warned = maxi(_warned, k)
			game.announce(Lang.t("Börsenglocke! %d s lang wirkt der Markt umgekehrt.") % roundi(BELL_TIME), true)
			Sfx.play("ding", 0.6)


# ---------------------------------------------------------------------------
# Spielstand und Feierabend

func encode(_center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u16(clampi(roundi(index * 100.0), 0, 10000))
	b.put_8(clampi(roundi(trend * 10.0), -127, 127))
	return b.data_array


func decode(data: PackedByteArray, _center: Vector2) -> void:
	if data.size() < 3:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	index = b.get_u16() / 100.0
	trend = b.get_8() / 10.0


## Feierabendrunde: Der Index bleibt, wie er ist, nur der Pfeil ruht; was bis dahin fiel, zählt nicht nach.
func clear() -> void:
	trend = 0.0
	_kills = game.kills
	for k in _hp.size():
		if k < game.players.size():
			_hp[k] = game.players[k].hp
		_idle[k] = 0.0
