class_name TideRule
extends MapRule
## Kartenregel der Steueroase: Ebbe und Flut (Kartenbaum, Ebene 2; docs/konzept-steueroase.md). Die Welt ist ein
## Inselreich: Je Feld (PERIOD) liegt eine Insel als abgerundetes Rechteck (HALF, CORNER) mit sanft gewellter Kante
## (WOBBLE), ringsum flaches Wasser. Wie weit eine Stelle vom Strand entfernt ist, sagt shore (negativ an Land); Spiel,
## Hindernisse (Obstacles, Art „oase“), Bots und der Shader des Wassers rechnen mit derselben Formel.
##
## Alle EVERY Sekunden Spielzeit kommt die Flut: WARN Sekunden vorher steht gestrichelt am Boden, wie weit das Wasser
## reichen wird, dazu ein Countdown über der Figur (wenn sie in diesem Streifen steht) und ein Ton mit Möwen. Dann
## rückt die Flutlinie in RISE Sekunden DEPTH Pixel weit ins Land, bleibt HIGH Sekunden und geht in FALL Sekunden zurück.
## Im Wasser laufen Figuren und Gegner mit DRAG ihres Tempos (der Jetski-Investor nicht, Enemies.update), bei Flut im
## tiefen Wasser (jenseits des Strands bei Ebbe, shore > 0) verliert eine Figur alle TICK Sekunden BURN × TICK ihres vollen
## Lebens (Rüstung zählt nicht, Game.Hurt.FLOOD). Geht das Wasser zurück, liegen draußen am Spülsaum der Insel
## LOOT_TOKENS Tokens, mit LOOT_CHEST ein Aktenkoffer.
##
## Die Uhr ist die Spielzeit: Aufstiegs- und Kofferfenster halten sie an (dann rechnet Game.step nicht), online ruht
## der Schaden für Figuren, deren Spieler gerade wählt oder im Menü ist (Game.steered). In der Feierabendrunde ruhen die
## Regeln (clear legt rest_until auf den nächsten Beginn einer Warnung, damit in den Überstunden kein Wasser ohne
## Ankündigung kommt). Nichts blinkt schneller als 3 Hz: Linie und Countdown pulsieren mit PULSE, die Lichtreflexe
## ziehen langsam.
##
## Handelssaal (docs/konzept-handelssaal.md): dieselbe Rechnung mit achteckigen Pits statt abgerundeter Rechtecke
## (octagon: shore_oct, Abschnitt der Ecken CUT) und einer Flut aus Kurszetteln statt Wasser (eigene Farbe und Textur im
## Shader, slips). Jetskis gibt es dort nicht; alles andere, Warnung, Countdown, Brennen, Beute, Bots, ist dasselbe.
##
## Bots: Wasser ist teures Gelände (danger), die Flutlinie eine angekündigte Gefahr (blocks, danger, escape); draußen
## liegende Beute holen sie nur, solange bis zur nächsten Flut genug Zeit bleibt (RETURN). Online geht nur rest_until mit
## dem Spielstand, der Rest folgt aus der Uhr.

## Inselreich: Abstand der Inseln, halbe Größe, Rundung der Ecken, Wellung der Kante (Pixel)
const PERIOD := Vector2(1400.0, 1160.0)
const HALF := Vector2(560.0, 450.0)
const CORNER := 230.0
const WOBBLE := 12.0
## Handelssaal: so lang sind die schrägen Kanten der Achtecke je Achse (vom Eck der Hüllkurve HALF aus gemessen)
const CUT := 280.0
## So weit kommt die Flut ins Land
const DEPTH := 130.0
## Takt der Flut (Sekunden): alle EVERY, angekündigt WARN vorher, steigt RISE, bleibt HIGH, fällt FALL
const EVERY := 90.0
const WARN := 4.0
const RISE := 2.5
const HIGH := 20.0
const FALL := 2.5
## Phasen
const EBB := 0
const WARNING := 1
const RISING := 2
const FLOOD := 3
const FALLING := 4
## Tempo im Wasser; ab diesem Stand der Flut ist das Wasser jenseits des Strands tief und kostet Leben (Anteil des vollen
## Lebens je Sekunde, in Takten)
const DRAG := 0.5
const DEEP_LEVEL := 0.5
const BURN := 0.02
const TICK := 0.5
## Ebbe-Beute: so viele Tokens, so weit draußen vor dem Strand, Abstand zwischen ihnen, Wert (wächst je Spielminute),
## Chance auf einen Koffer; nur, wenn die Mitte der Figuren höchstens LOOT_NEAR vom Strand weg ist
const LOOT_TOKENS := 8
const LOOT_OUT := 26.0
const LOOT_GAP := 34.0
const LOOT_VALUE := 2.0
const LOOT_GROWTH := 0.5
const LOOT_CHEST := 0.25
const LOOT_NEAR := 420.0
## Bots: Rand um die Flutlinie, so viele Sekunden braucht es zurück an Land, Gefahr nach dem Maß von
## HumanPilot._danger (ein Meeting zählt 6): Wasser bei Ebbe, kurz vor der Flut, überflutet flach und tief
const BOT_MARGIN := 14.0
const RETURN := 14.0
const WATER_COST := 1.0
const LATE_COST := 5.0
const FLOOD_SHALLOW := 4.0
const FLOOD_DEEP := 9.0
## Pulsieren von Linie und Countdown (Hz, höchstens 3)
const PULSE := 1.5
## Form für die Rundenstatistik (ReactionLog._covers, neben Whale.SHAPE_…): tiefes Wasser bei Flut
const SHAPE_DEEP := 3

const WATER_SHADER := """
shader_type canvas_item;
uniform vec2 period;
uniform vec2 half_size;
uniform float corner;
uniform float wobble;
uniform float cut = 0.0;
uniform float slips = 0.0;
uniform float line_at = 0.0;
uniform float warn_at = -100000.0;
uniform float warn_alpha = 0.0;
uniform float deep_on = 0.0;
uniform float clock = 0.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float shore(vec2 p) {
	vec2 c = floor(p / period + 0.5);
	vec2 l = p - c * period;
	vec2 q = abs(l) - (half_size - corner);
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - corner;
	if (cut > 0.0) {
		vec2 a = abs(l);
		d = max(max(a.x - half_size.x, a.y - half_size.y), (a.x + a.y - (half_size.x + half_size.y - cut)) * 0.70710678);
	}
	float h1 = fract(c.x * 0.371 + c.y * 0.613) * 6.2831853;
	float h2 = fract(c.x * 0.587 + c.y * 0.239) * 6.2831853;
	return d + wobble * 0.5 * (sin(l.x * 0.021 + h1) + sin(l.y * 0.026 + h2));
}

void fragment() {
	vec2 p = floor(world) + 0.5;
	float d = shore(p);
	vec4 color = vec4(0.0);
	if (d <= line_at) {
		// Land: nasser Sand kurz hinter der Wasserkante, die angekündigte Flutlinie gestrichelt mit dunklem Rand
		float wet = line_at - d;
		if (wet < 6.0) {
			color = vec4(0.45, 0.33, 0.18, 0.28 * (1.0 - wet / 6.0));
		}
		float gap = abs(d - warn_at);
		bool dash = mod(p.x + p.y, 14.0) < 8.0;
		if (gap < 1.6 && dash) {
			color = vec4(1.0, 1.0, 1.0, warn_alpha);
		} else if (gap < 3.2 && dash) {
			color = vec4(0.04, 0.24, 0.38, warn_alpha * 0.7);
		}
	} else {
		float edge = d - line_at;
		// Flach: hell türkis, nach draußen dunkler; bei Flut ist das Meer jenseits des Strands tief (kräftiger blau)
		float depth = clamp(d / 150.0, 0.0, 1.0);
		vec3 shallow = vec3(0.42, 0.88, 0.84);
		vec3 open_sea = vec3(0.16, 0.62, 0.78);
		vec3 deep = vec3(0.07, 0.38, 0.66);
		if (slips > 0.5) {
			// Kurszettel: Papier in Cremeweiß, nach draußen dichter und dunkler, mit roten und grünen Zahlenzeilen
			shallow = vec3(0.96, 0.93, 0.84);
			open_sea = vec3(0.86, 0.80, 0.66);
			deep = vec3(0.70, 0.30, 0.28);
		}
		vec3 water = mix(shallow, open_sea, depth);
		float alpha = mix(0.62, 0.88, depth);
		if (deep_on > 0.5 && d > 0.0) {
			water = mix(water, deep, 0.75);
			alpha = 0.92;
		}
		if (slips > 0.5) {
			// Zeilen aus kurzen Strichen, die langsam wandern (Zettel treiben); bei Flut dicht und quer gestreift
			vec2 drift = vec2(clock * 5.0, clock * 3.0);
			vec2 cell = floor((p + drift) / vec2(7.0, 5.0));
			float row = fract(sin(cell.y * 12.9898 + floor(cell.x / 3.0) * 78.233) * 43758.5453);
			float dash = step(0.5, fract(sin(cell.x * 91.7 + cell.y * 17.3) * 9631.7));
			if (row > 0.78 && dash > 0.5) {
				water = mix(water, row > 0.89 ? vec3(0.78, 0.22, 0.22) : vec3(0.22, 0.58, 0.34), 0.75);
			}
			if (deep_on > 0.5 && d > 0.0 && mod(floor(p.y + drift.y), 6.0) < 1.0) {
				water = mix(water, vec3(0.99, 0.95, 0.88), 0.6);
			}
		}
		// Ruhige Lichtreflexe, die langsam ziehen (weit unter 3 Hz)
		float glint = sin(p.x * 0.09 + p.y * 0.05 + clock * 0.7) * sin(p.y * 0.13 - p.x * 0.03 - clock * 0.45);
		if (glint > 0.93 && slips < 0.5) {
			water = mix(water, vec3(0.92, 1.0, 1.0), 0.55);
		}
		// Klare Kante: Schaum am Wasserrand, dahinter ein schmaler hellerer Streifen
		if (edge < 6.0) {
			water = mix(water, vec3(0.75, 0.97, 0.95), 0.5);
		}
		color = vec4(water, alpha);
		if (edge < 2.0) {
			color = vec4(0.96, 1.0, 1.0, 0.95);
		}
	}
	COLOR = color;
}
"""

## Handelssaal: achteckige Inseln und Kurszettel statt Wasser (Maps „octagon“)
var octagon := false
## Je Figur: Zeit bis zum nächsten Schadenstakt im tiefen Wasser
var burn_left := PackedFloat32Array()
## Bis dahin ruht die Flut (nach der Feierabendrunde: bis zur nächsten Warnung), Spielsekunden
var rest_until := 0.0
## Zuletzt gesehene Phase und Flut (für Ansage, Ton, Beute und Jetskis)
var last_phase := EBB
var last_flood := 0
## Einmal je Runde die Ansage, was die Flut macht
var told := false
## Beute der letzten Ebbe (Stellen, für Tests)
var loot_spots := PackedVector2Array()
## Wasser als Fläche mit Shader über dem Boden, Countdown über der Figur
var water: ColorRect
var overlay: Node2D
var _material: ShaderMaterial


func setup(game_: Game) -> void:
	super(game_)
	game.tide = self
	octagon = bool(game.map.get("octagon", false))
	_fit()
	if game.with_hud or game.replica:
		water = ColorRect.new()
		water.mouse_filter = Control.MOUSE_FILTER_IGNORE
		water.z_as_relative = false
		water.z_index = -8
		var shader := Shader.new()
		shader.code = WATER_SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.set_shader_parameter("period", PERIOD)
		_material.set_shader_parameter("half_size", HALF)
		_material.set_shader_parameter("corner", CORNER)
		_material.set_shader_parameter("wobble", WOBBLE)
		_material.set_shader_parameter("cut", CUT if octagon else 0.0)
		_material.set_shader_parameter("slips", 1.0 if octagon else 0.0)
		water.material = _material
		game.add_child(water)
		overlay = Node2D.new()
		overlay.z_as_relative = false
		overlay.z_index = 4
		game.add_child(overlay)
		overlay.draw.connect(_draw_over.bind(overlay))


func _fit() -> void:
	if burn_left.size() != game.players.size():
		burn_left.resize(game.players.size())
		burn_left.fill(TICK)


# ---------------------------------------------------------------------------
# Inseln

## Abstand von (x, y) zum Strand der nächsten Insel bei Ebbe: negativ an Land, positiv im Wasser (Pixel, ungefähr).
## oct: achteckige Inseln statt abgerundeter Rechtecke (Handelssaal).
static func shore(x: float, y: float, oct: bool = false) -> float:
	var cx := floorf(x / PERIOD.x + 0.5)
	var cy := floorf(y / PERIOD.y + 0.5)
	var lx := x - cx * PERIOD.x
	var ly := y - cy * PERIOD.y
	var d := _form(lx, ly, oct)
	var h1 := cx * 0.371 + cy * 0.613
	var h2 := cx * 0.587 + cy * 0.239
	h1 = (h1 - floorf(h1)) * TAU
	h2 = (h2 - floorf(h2)) * TAU
	return d + WOBBLE * 0.5 * (sin(lx * 0.021 + h1) + sin(ly * 0.026 + h2))


## Abstand zur Kante der Grundform um die Mitte (ohne Wellung): abgerundetes Rechteck oder Achteck (Rechteck HALF, dessen
## Ecken auf jeder Achse CUT weit abgeschnitten sind; Abstand im Maß des Maximums der Kantenabstände, innen genau).
static func _form(lx: float, ly: float, oct: bool) -> float:
	var ax := absf(lx)
	var ay := absf(ly)
	if oct:
		return maxf(maxf(ax - HALF.x, ay - HALF.y), (ax + ay - (HALF.x + HALF.y - CUT)) * 0.70710678)
	var qx := ax - (HALF.x - CORNER)
	var qy := ay - (HALF.y - CORNER)
	var ox := maxf(qx, 0.0)
	var oy := maxf(qy, 0.0)
	return sqrt(ox * ox + oy * oy) + minf(maxf(qx, qy), 0.0) - CORNER


## Wie shore(x, y) > edge (edge zwischen −DEPTH und 0, siehe line), für die Bewegung jedes Gegners in jedem Schritt: Im
## Kreuz um die Inselmitte liegt shore höchstens bei d + WOBBLE mit d <= −(DEPTH + WOBBLE), also nie über der tiefsten
## Wasserkante −DEPTH; dort entfallen Wurzel und Sinus (docs/leistung-review.md C3). test_tide prüft die Gleichheit.
const DRY_MARGIN := CORNER - DEPTH - WOBBLE - 1.0
## Dasselbe fürs Achteck: Im inneren Achteck (alle drei Kantenabstände höchstens −(DEPTH + WOBBLE + 1)) ist es trocken
const DRY_INNER := DEPTH + WOBBLE + 1.0


static func wet(x: float, y: float, edge: float, oct: bool = false) -> bool:
	var cx := floorf(x / PERIOD.x + 0.5)
	var cy := floorf(y / PERIOD.y + 0.5)
	var lx := x - cx * PERIOD.x
	var ly := y - cy * PERIOD.y
	var d: float
	if oct:
		var ax := absf(lx)
		var ay := absf(ly)
		var diagonal := (ax + ay - (HALF.x + HALF.y - CUT)) * 0.70710678
		if ax <= HALF.x - DRY_INNER and ay <= HALF.y - DRY_INNER and diagonal <= -DRY_INNER:
			return false
		d = maxf(maxf(ax - HALF.x, ay - HALF.y), diagonal)
	else:
		var qx := absf(lx) - (HALF.x - CORNER)
		var qy := absf(ly) - (HALF.y - CORNER)
		if (qx <= DRY_MARGIN and qy <= 0.0) or (qx <= 0.0 and qy <= DRY_MARGIN):
			return false
		var ox := maxf(qx, 0.0)
		var oy := maxf(qy, 0.0)
		d = sqrt(ox * ox + oy * oy) + minf(maxf(qx, qy), 0.0) - CORNER
	var h1 := cx * 0.371 + cy * 0.613
	var h2 := cx * 0.587 + cy * 0.239
	h1 = (h1 - floorf(h1)) * TAU
	h2 = (h2 - floorf(h2)) * TAU
	return d + WOBBLE * 0.5 * (sin(lx * 0.021 + h1) + sin(ly * 0.026 + h2)) > edge


## Mitte der Insel, zu der p gehört.
static func island_of(p: Vector2) -> Vector2:
	return Vector2(floorf(p.x / PERIOD.x + 0.5) * PERIOD.x, floorf(p.y / PERIOD.y + 0.5) * PERIOD.y)


## Richtung vom Land ins Wasser an p (Gefälle von shore), Länge 1.
static func outward(p: Vector2, oct: bool = false) -> Vector2:
	var g := Vector2(shore(p.x + 2.0, p.y, oct) - shore(p.x - 2.0, p.y, oct), shore(p.x, p.y + 2.0, oct) - shore(p.x, p.y - 2.0, oct))
	if g.length() < 0.0001:
		var middle := island_of(p)
		return (p - middle).normalized() if p.distance_to(middle) > 0.5 else Vector2.RIGHT
	return g.normalized()


## Stelle auf dem Strahl von der Inselmitte in Richtung angle, an der shore gleich offset ist.
static func shore_point(center: Vector2, angle: float, offset: float, oct: bool = false) -> Vector2:
	var dir := Vector2.from_angle(angle)
	var low := 0.0
	var high := HALF.length() + 200.0
	for k in 22:
		var mid := (low + high) * 0.5
		var at := center + dir * mid
		if shore(at.x, at.y, oct) < offset:
			low = mid
		else:
			high = mid
	return center + dir * low


# ---------------------------------------------------------------------------
# Uhr der Flut

## Nummer der Flut, deren Warnung zuletzt begann (0: noch keine), zur Zeit t.
static func flood_number(t: float) -> int:
	return maxi(0, floori((t + WARN) / EVERY))


## Phase zur Zeit t (EBB, WARNING, RISING, FLOOD, FALLING).
func phase_at(t: float) -> int:
	var k := flood_number(t)
	if k < 1 or t < rest_until:
		return EBB
	var u := t - k * EVERY
	if u < 0.0:
		return WARNING
	if u < RISE:
		return RISING
	if u < RISE + HIGH:
		return FLOOD
	if u < RISE + HIGH + FALL:
		return FALLING
	return EBB


## Wie weit die Flut zur Zeit t steht: 0 (Ebbe) bis 1 (ganz oben).
func level_at(t: float) -> float:
	var k := flood_number(t)
	if k < 1 or t < rest_until:
		return 0.0
	var u := t - k * EVERY
	if u < 0.0:
		return 0.0
	if u < RISE:
		var s := u / RISE
		return s * s * (3.0 - 2.0 * s)
	if u < RISE + HIGH:
		return 1.0
	if u < RISE + HIGH + FALL:
		var s := 1.0 - (u - RISE - HIGH) / FALL
		return s * s * (3.0 - 2.0 * s)
	return 0.0


func phase() -> int:
	return phase_at(game.time)


func level() -> float:
	return level_at(game.time)


## Wasserkante gerade (in Einheiten von shore): 0 bei Ebbe, −DEPTH bei Flut.
func line() -> float:
	return -DEPTH * level()


## Sekunden bis zur nächsten Warnung zur Zeit t, 0 während Warnung und Flut.
func to_flood(t: float = -1.0) -> float:
	if t < 0.0:
		t = game.time
	if phase_at(t) != EBB:
		return 0.0
	var k := flood_number(t) + 1
	var next := k * EVERY - WARN
	while next < rest_until:
		k += 1
		next = k * EVERY - WARN
	return maxf(0.0, next - t)


## Sekunden, bis die Flut zu steigen beginnt (während der Warnung).
func to_next_rise() -> float:
	return maxf(0.0, flood_number(game.time) * EVERY - game.time)


## Steht p gerade im Wasser?
func in_water(p: Vector2) -> bool:
	return shore(p.x, p.y, octagon) > line()


## Ist das Wasser an p gerade tief (Flut, jenseits des Strands)?
func deep(p: Vector2) -> bool:
	return level() >= DEEP_LEVEL and shore(p.x, p.y, octagon) > 0.0


# ---------------------------------------------------------------------------
# Haken der Kartenregel

func drag(p: Vector2) -> float:
	return DRAG if in_water(p) else 1.0


func update(dt: float) -> void:
	_fit()
	var now := phase()
	var number := flood_number(game.time)
	if now != last_phase or number != last_flood:
		var before := last_phase
		last_phase = now
		last_flood = number
		_changed(before, now)
	var deep_now := level() >= DEEP_LEVEL
	for k in game.players.size():
		var figure := game.players[k]
		# Erfolg „Trockene Füße“: Stand je eine Figur im Wasser (Zähler „wet“, Achievements „dry_win“)?
		if not figure.downed and not game.counters.has("wet") and in_water(figure.position):
			game.counters["wet"] = 1
		# Online: Wer gerade wählt oder im Menü ist, für den läuft der Autopilot; das Wasser kostet ihn so lange nichts
		if figure.downed or not deep_now or (game.nonstop and game.steered(k)) \
				or shore(figure.position.x, figure.position.y, octagon) <= 0.0:
			burn_left[k] = TICK
			continue
		burn_left[k] -= dt
		if burn_left[k] <= 0.0:
			burn_left[k] += TICK
			# Anteil des vollen Lebens, Rüstung zählt nicht (hurt_player zieht sie ab, also dazurechnen)
			game.hurt_player(BURN * TICK * figure.max_hp + figure.armor, figure, Game.Hurt.FLOOD)
	if overlay != null:
		overlay.queue_redraw()


## Wechsel der Phase: Warnung (Ton, einmal die Ansage), Flut steigt (Jetskis ab 13 Uhr), sie fällt (Jetskis fahren
## weg), Ebbe (Beute am Spülsaum).
func _changed(before: int, now: int) -> void:
	match now:
		WARNING:
			Sfx.play("flut")
			if not told:
				told = true
				game.announce(Lang.t("Die Flut kommt! Raus aus dem Wasser."), true)
		RISING:
			if not octagon:
				game.bosses.oase.on_flood()
		FLOOD:
			if (before == EBB or before == WARNING) and not octagon:
				game.bosses.oase.on_flood()
		FALLING:
			if not octagon:
				game.bosses.oase.on_ebb()
		EBB:
			if before == FLOOD or before == FALLING:
				if before == FLOOD and not octagon:
					game.bosses.oase.on_ebb()
				_drop_loot()


## Ebbe-Beute: am Spülsaum der Insel, auf der die Mitte der Figuren steht, auf der Seite zu ihr hin; Tokens nebeneinander
## am Strand entlang, manchmal ein Koffer in der Mitte.
func _drop_loot() -> void:
	loot_spots.clear()
	if shore(game.focus.x, game.focus.y, octagon) < -LOOT_NEAR:
		return
	var center := island_of(game.focus)
	var rel := game.focus - center
	var angle := atan2(rel.y, rel.x)
	var radius := maxf(HALF.y, rel.length())
	var step := LOOT_GAP / radius
	var value := LOOT_VALUE + LOOT_GROWTH * game.time / 60.0
	for k in LOOT_TOKENS:
		var side := (k + 1) / 2 * (1 if k % 2 == 0 else -1)
		var at := shore_point(center, angle + side * step, LOOT_OUT + game.rng.randf_range(-4.0, 6.0), octagon)
		loot_spots.append(at)
		game.pickups.spawn_token(at.x, at.y, value)
	if game.rng.randf() < LOOT_CHEST:
		var at := shore_point(center, angle, LOOT_OUT + 12.0, octagon)
		# Ein gewöhnlicher Aktenkoffer, also mit Chance auf den Jackpot (Game.drop_chest)
		game.drop_chest(at.x, at.y, game.nearest_player(at).luck)
		loot_spots.append(at)
	if game.view_rect().grow(60.0).has_point(loot_spots[0]):
		game.effects.text(loot_spots[0].x - 30.0, loot_spots[0].y - 26.0, Lang.t("Strandgut!"), Color("#ffd35a"))


func blocks(p: Vector2) -> bool:
	var now := phase()
	var d := shore(p.x, p.y, octagon)
	if now == WARNING or now == RISING or now == FLOOD:
		return d > -DEPTH - BOT_MARGIN
	# Geht das Wasser zurück, ist es im ersten Teil noch tief und kostet Leben (update): nicht gleich wieder hinein, auch
	# nicht nach Beute (Befund von Codex)
	if now == FALLING and level() >= DEEP_LEVEL:
		return d > -BOT_MARGIN
	if now == EBB and to_flood() < RETURN:
		return d > -BOT_MARGIN
	return false


## Raus aus der Gefahr (für den Autopiloten, solange blocks gilt): zur Mitte der Insel.
func escape(p: Vector2) -> Vector2:
	if not blocks(p):
		return Vector2.ZERO
	return -outward(p, octagon)


func danger(p: Vector2, at: float) -> float:
	var t := game.time + at
	var now := phase_at(t)
	var d := shore(p.x, p.y, octagon)
	if now == WARNING or now == RISING or now == FLOOD:
		if d > 0.0:
			return FLOOD_DEEP + d / 40.0
		if d > -DEPTH - 8.0:
			return FLOOD_SHALLOW + (d + DEPTH) / 40.0
		return 0.0
	if d <= 0.0:
		return 0.0
	# Bei Ebbe kostet Wasser nur Tempo; je näher die nächste Flut, desto teurer, wer noch zurück an Land muss
	var late := clampf((RETURN - to_flood(t)) / RETURN, 0.0, 1.0)
	return WATER_COST + LATE_COST * late + d / 120.0 * late


func replica_frame(_dt: float) -> void:
	if overlay != null:
		overlay.queue_redraw()


## Wasser über dem Boden (Shader auf der Fläche des Bildes) samt angekündigter Linie; ruht in der Feierabendrunde.
func draw_ground(_canvas: CanvasItem) -> void:
	if water == null:
		return
	var view := game.view_rect().grow(48.0)
	water.position = view.position.floor()
	water.size = view.size.ceil()
	var now := phase()
	var warn := now == WARNING
	_material.set_shader_parameter("line_at", line())
	_material.set_shader_parameter("warn_at", -DEPTH if warn or now == RISING else -100000.0)
	_material.set_shader_parameter("warn_alpha", 0.6 + 0.35 * sin(game.time * TAU * PULSE) if warn else 0.6)
	_material.set_shader_parameter("deep_on", 1.0 if level() >= DEEP_LEVEL else 0.0)
	_material.set_shader_parameter("clock", game.time)


## Über der Welt: Countdown über der eigenen Figur, solange sie im Streifen steht, den die Flut erreicht.
func _draw_over(canvas: Node2D) -> void:
	if not game.rules_live() or phase() != WARNING:
		return
	var own := game.players[game.me] if game.replica and game.me < game.players.size() else game.player
	if own == null or own.downed or shore(own.position.x, own.position.y, octagon) <= -DEPTH - 6.0:
		return
	var left := ceili(to_next_rise())
	var beat := 0.7 + 0.3 * sin(game.time * TAU * PULSE)
	var top := own.position + Vector2(-14.0, -float(own.sprite.texture.get_height()) * 0.5 - 24.0)
	canvas.draw_texture_rect_region(Hazards.TEXTURE, Rect2(top, Vector2(16, 16)), Hazards.pic(Hazards.PIC_WAVE), Color(1, 1, 1, beat))
	var font := Art.bold()
	var size := Art.size(13)
	var at := top + Vector2(17.0, 13.0)
	var text := str(left)
	for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		canvas.draw_string(font, at + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.05, 0.1, 0.2, beat))
	canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(1, 1, 1, beat))


## Für die Rundenstatistik (ReactionLog über Bosses.threats): die Flut als angekündigte Gefahr, solange sie warnt oder
## steigt: [Nummer, Art, Alter, Zeit bis zum Treffer, Ursache, Form SHAPE_DEEP, Regel, 0].
func threats(out: Array) -> void:
	var now := phase()
	if now != WARNING and now != RISING:
		return
	var k := flood_number(game.time)
	out.append([100000 + k, ReactionLog.K_FLOOD, game.time - (k * EVERY - WARN), k * EVERY + RISE - game.time,
		Game.Hurt.FLOOD, SHAPE_DEEP, self, 0.0])


## Liegt p im Wasser, das bei der Flut tief wird (für ReactionLog._covers)?
func covers(p: Vector2) -> bool:
	return shore(p.x, p.y, octagon) > 0.0


## Nur rest_until (der Rest folgt aus der Uhr des Spielstands).
func encode(_center: Vector2) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_float(rest_until)
	return b.data_array


func decode(data: PackedByteArray, _center: Vector2) -> void:
	if data.size() < 4:
		return
	var b := StreamPeerBuffer.new()
	b.data_array = data
	rest_until = b.get_float()


## Feierabendrunde: kein Wasser mehr; in den Überstunden erst wieder mit der nächsten Warnung.
func clear() -> void:
	rest_until = (flood_number(game.time) + 1) * EVERY - WARN
	burn_left.fill(TICK)
	last_phase = EBB
	if overlay != null:
		overlay.queue_redraw()
