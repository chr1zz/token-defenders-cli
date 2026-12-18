class_name Darkness
extends CanvasLayer
## Notbeleuchtung in der Geisterfabrik: dunkel bis auf einen Lichtkreis um jede
## Figur; ab und zu flackert das Licht. Liegt über der Welt und unter dem Hud. Der Liquidator
## (Bosses.dark_phase) macht das Licht ganz aus: vorher flackert es heftig, im Dunkeln bleiben nur kleine
## Kreise um die Figuren, seine Augen und die Kisten im Flug als Lichtpunkte, danach kurz Flutlicht.
##
## In der Mining-Halle (Hindernisse „rigs“, calm) flackert nichts schneller als 3 Hz (Lichtempfindlichkeit): kein
## zufälliges Flackern, und die Warnung vor dem Licht-aus des Liquidators (Altlast um 16 Uhr) pulsiert ruhig mit
## CALM_WARN_HZ. Dafür leuchten die Rigs und Heizlüfter im Bild als Lichtpunkte (LED-Lüfter).
##
## Stromausfall durch den Hausmeister (Singularität, Janitor; outage, Game.ensure_darkness): sonst kein Grundlicht und nie
## Flackern; vor dem Licht-aus pulsiert es weich mit Janitor.WARN_HZ und wird dabei dunkler, dann wie beim Liquidator.

const SHADER := """
shader_type canvas_item;
uniform float strength = 0.62;
uniform float inner = 0.30;
uniform float outer = 0.62;
uniform vec2 lights[4];
uniform int light_count = 1;
uniform vec3 spots[12];
uniform int spot_count = 0;
void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 aspect = vec2(size.x / size.y, 1.0);
	float nearest = 10.0;
	for (int k = 0; k < 4; k++) {
		if (k < light_count) {
			nearest = min(nearest, length((SCREEN_UV - lights[k]) * aspect));
		}
	}
	float shade = smoothstep(inner, outer, nearest) * strength;
	for (int k = 0; k < 12; k++) {
		if (k < spot_count) {
			shade *= smoothstep(spots[k].z * 0.4, spots[k].z, length((SCREEN_UV - spots[k].xy) * aspect));
		}
	}
	COLOR = vec4(0.03, 0.025, 0.05, shade);
}
"""
const STRENGTH := 0.62
const INNER := 0.30
const OUTER := 0.62
## Licht aus (Liquidator): fast schwarz, nur kleine Kreise; Lichtpunkte für Augen und Kisten (Radius in Bildhöhen)
const DARK_STRENGTH := 0.94
const DARK_INNER := 0.10
const DARK_OUTER := 0.24
const FLOOD_STRENGTH := 0.12
## Stromausfall (Modifier): kleinerer Lichtkreis, außerhalb fast schwarz, so dass man draußen kaum noch Bewegung sieht
## (Wunsch von chrizz, 24.11.2026); das Licht-aus des Liquidators wird damit nicht heller (_process)
const BLACKOUT_STRENGTH := 0.96
const BLACKOUT_INNER := 0.2
const BLACKOUT_OUTER := 0.44
const SPOTS := 12
## Mining-Halle: Wechsel je Sekunde der Warnung vor dem Licht-aus (zwei Wechsel sind ein Blinken, also 2 Hz), Radius
## der Lichtpunkte auf den Rigs
const CALM_WARN_HZ := 2.0
const RIG_LIGHT := 26.0
## Radius des Lichtpunkts auf dem Backofen (Pixel)
const OVEN_LIGHT := 30.0
## Geisterfabrik mit Mauern: Radius der Lichtpunkte auf den Notausgangsschildern über den Türen (Pixel); die Schilder in der
## Nähe werden erst neu gesucht, wenn das Bild so weit weitergerückt ist (Pixel), nicht in jedem Bild (Befund von Codex)
const SIGN_LIGHT := 22.0
const SIGN_STEP := 48.0

var game: Game
## Stromausfall (Modifiers, Karte „blackout“): Grundlicht mit BLACKOUT_*
var blackout := false
## Nur für den Stromausfall des Hausmeisters angelegt: ohne Grundlicht, ruhige Warnung
var outage := false
var material: ShaderMaterial
var rng := RandomNumberGenerator.new()
var calm := 8.0
var flicker := 0.0
## Mining-Halle: ruhiges Licht, Lichtpunkte auf den Rigs
var calm_light := false
## Geisterfabrik mit Mauern: Notausgangsschilder um das Bild (Weltpixel, die nächsten zuerst), wo und für welche Bildgröße
## sie gesucht wurden
var _signs := PackedVector2Array()
var _signs_at := Vector2.INF
var _signs_size := Vector2.ZERO


func _ready() -> void:
	layer = 1
	var shader := Shader.new()
	shader.code = SHADER
	material = ShaderMaterial.new()
	material.shader = shader
	var cover := ColorRect.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.material = material
	add_child(cover)
	rng.randomize()
	calm_light = game != null and game.obstacles != null and game.obstacles.kind == "rigs"


func _process(delta: float) -> void:
	# Die Pause ist nur ein Zustand des Spiels (SceneTree.paused setzt niemand): im Stillstand nicht jedes Bild die
	# Lichter neu setzen, damit der Leerlauf greift (docs/leistung-review.md A2)
	if get_tree().paused or (game != null and game.state != Game.State.RUNNING and not game.replica):
		return
	calm -= delta
	if calm <= 0.0 and not calm_light and not outage:
		calm = rng.randf_range(7.0, 16.0)
		flicker = rng.randf_range(0.3, 0.7)
	var base := BLACKOUT_STRENGTH if blackout else STRENGTH
	if outage:
		base = 0.0
	var strength := base
	var inner := BLACKOUT_INNER if blackout else INNER
	var outer := BLACKOUT_OUTER if blackout else OUTER
	if flicker > 0.0:
		flicker -= delta
		strength = minf(1.0, base + (0.22 if int(flicker * 23.0) % 3 == 0 else 0.0))
	var spots := PackedVector3Array()
	var bosses := game.bosses
	match bosses.dark_phase:
		Bosses.LIGHT_WARN:
			# Immer schneller flackern, bis es ganz dunkel ist
			var rate := 6.0 + 18.0 * (1.0 - bosses.dark_left / Bosses.DARK_WARN)
			if calm_light:
				rate = CALM_WARN_HZ * 2.0
			strength = DARK_STRENGTH if int(game.time * rate) % 2 == 0 else base
			if outage:
				# Weich pulsierend und immer dunkler, kein hartes Umschalten
				var u := clampf(1.0 - bosses.dark_left / Janitor.OUTAGE_WARN, 0.0, 1.0)
				strength = (0.2 + 0.5 * u) * (0.6 + 0.4 * sin(game.time * TAU * Janitor.WARN_HZ))
		Bosses.LIGHT_DARK:
			strength = maxf(DARK_STRENGTH, base)
			inner = DARK_INNER
			outer = DARK_OUTER
			spots = _spots()
		Bosses.LIGHT_FLOOD:
			strength = lerpf(base, FLOOD_STRENGTH, clampf(bosses.dark_left / 0.6, 0.0, 1.0))
			if outage:
				# Das Licht kommt weich zurück, ohne Flutlicht
				strength = DARK_STRENGTH * clampf(bosses.dark_left / Bosses.FLOOD_TIME - 0.6, 0.0, 0.4)
	if bosses.dark_phase != Bosses.LIGHT_FLOOD:
		_warnings(spots)
		_exit_lights(spots)
	if calm_light and bosses.dark_phase == Bosses.LIGHT_NORMAL:
		_rig_lights(spots)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("inner", inner)
	material.set_shader_parameter("outer", outer)
	# Nur echte Lichtpunkte zählen; der Rest füllt das Feld im Shader auf
	var count := mini(spots.size(), SPOTS)
	while spots.size() < SPOTS:
		spots.append(Vector3(0.0, 0.0, 1.0))
	material.set_shader_parameter("spots", spots)
	material.set_shader_parameter("spot_count", count)
	# Lichtkreise um die Figuren, in Bildkoordinaten 0 bis 1
	var lights := PackedVector2Array()
	for figure in game.players:
		lights.append((figure.position - game.camera.position) / game.view_size + Vector2(0.5, 0.5))
	while lights.size() < 4:
		lights.append(Vector2(0.5, 0.5))
	material.set_shader_parameter("lights", lights)
	material.set_shader_parameter("light_count", mini(game.players.size(), 4))


## Lichtpunkte für Angekündigtes, damit man es auch im Dunkeln sieht (Pose, „!“, Anfang der Ziellinie; dazu der Backofen): wo jemand
## ausholt (Anfang seiner Bahn, je Gegner einmal) und Meetings in der Vorwarnung, die nächsten zuerst, bis alle
## SPOTS Lichtpunkte vergeben sind.
func _warnings(out: PackedVector3Array) -> void:
	var height := maxf(game.view_size.y, 1.0)
	var view := game.view_rect().grow(24.0)
	var center := game.camera.position
	var found: Array = []
	var owners := {}
	for entry in game.hazards.lanes:
		var at := Vector2(entry[0], entry[1])
		if float(entry[6]) < float(entry[7]) and not owners.has(entry[10]) and view.has_point(at):
			owners[entry[10]] = true
			found.append([at.distance_squared_to(center), at, 34.0])
	for entry in game.hazards.zones:
		var at := Vector2(entry[0], entry[1])
		if float(entry[3]) < float(entry[4]) and view.has_point(at):
			found.append([at.distance_squared_to(center), at, float(entry[2]) + 12.0])
	# Brennende Flächen der Bosse mit Phasen in der Vorwarnung
	for entry in game.bosses.zones:
		var at := Vector2(entry[0], entry[1])
		if int(entry[6]) == Bosses.ZONE_FIELD and float(entry[3]) < float(entry[4]) and view.has_point(at):
			found.append([at.distance_squared_to(center), at, float(entry[2]) + 12.0])
	# Der Backofen des CEO in Leather Jacket glüht (Pickups.oven): Lichtpunkt, damit man ihn in der dunklen Halle findet
	var pk := game.pickups
	if pk != null and pk.oven >= 0 and pk.alive[pk.oven] == 1:
		var at := Vector2(pk.px[pk.oven], pk.py[pk.oven])
		if view.has_point(at):
			found.append([at.distance_squared_to(center), at, OVEN_LIGHT])
	# Rack 42: Die Tür leuchtet auch im Dunkeln (Rack42._draw_glow)
	if game.rack != null and game.rack.door_open():
		var door := game.rack.door_at()
		if view.grow(Rack42.DARK_LIGHT).has_point(door):
			found.append([door.distance_squared_to(center), door, Rack42.DARK_LIGHT])
	# Mining-Halle: Krypto-Wal (er selbst, Kurslinie, Teppiche, Kisten) und CEO in Leather Jacket (Scheinwerfer, Würfe)
	if game.bosses.has_campus():
		game.bosses.lights(found, view, center)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item in found:
		if out.size() >= SPOTS:
			break
		var at: Vector2 = (item[1] - center) / game.view_size + Vector2(0.5, 0.5)
		out.append(Vector3(at.x, at.y, float(item[2]) / height))


## Geisterfabrik mit Mauern (Walls.with_signs): Über jeder Tür und jedem Tor leuchtet ein grünes Notausgangsschild, auch wenn
## der Liquidator das Licht ausmacht; die nächsten zuerst, bis alle SPOTS vergeben sind (Angekündigtes geht vor).
func _exit_lights(out: PackedVector3Array) -> void:
	var walls := game.walls
	if walls == null or not walls.with_signs or out.size() >= SPOTS:
		return
	var center := game.camera.position
	if _signs_at == Vector2.INF or center.distance_squared_to(_signs_at) > SIGN_STEP * SIGN_STEP \
			or game.view_size != _signs_size:
		_find_signs(center)
	var height := maxf(game.view_size.y, 1.0)
	var reach := Vector2(0.5, 0.5) + Vector2(SIGN_LIGHT, SIGN_LIGHT) / game.view_size
	for sign in _signs:
		if out.size() >= SPOTS:
			break
		var at := (sign - center) / game.view_size
		if absf(at.x) <= reach.x and absf(at.y) <= reach.y:
			out.append(Vector3(at.x + 0.5, at.y + 0.5, SIGN_LIGHT / height))


## Schilder um das Bild (samt SIGN_STEP Rand), nach Abstand zur Mitte sortiert.
func _find_signs(center: Vector2) -> void:
	_signs_at = center
	_signs_size = game.view_size
	_signs.clear()
	var area := Rect2(center - game.view_size * 0.5, game.view_size).grow(SIGN_LIGHT + SIGN_STEP)
	var found: Array = []
	for b in game.walls.buildings_in(area):
		for sign in b.signs:
			if area.has_point(sign):
				found.append(sign)
	found.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(center) < b.distance_squared_to(center))
	for sign: Vector2 in found:
		_signs.append(sign)


## Mining-Halle: Lichtpunkte auf den Rigs und Heizlüftern im Bild (Wärmequellen der Reihen und gebaute Rigs), die
## nächsten zuerst, bis alle SPOTS vergeben sind.
func _rig_lights(out: PackedVector3Array) -> void:
	var height := maxf(game.view_size.y, 1.0)
	var view := game.view_rect().grow(RIG_LIGHT)
	var center := game.camera.position
	var found: Array = []
	var rects := game.obstacles.heat_rects
	for k in range(0, rects.size(), 4):
		var at := Vector2((rects[k] + rects[k + 2]) * 0.5, rects[k + 1] - 14.0)
		if view.has_point(at):
			found.append([at.distance_squared_to(center), at, RIG_LIGHT + (rects[k + 2] - rects[k]) * 0.25])
	for rig in game.bosses.mine.rigs:
		var at := Vector2(float(rig[2]), float(rig[3]) - 8.0)
		if view.has_point(at):
			found.append([at.distance_squared_to(center), at, RIG_LIGHT])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for item in found:
		if out.size() >= SPOTS:
			break
		var at: Vector2 = (item[1] - center) / game.view_size + Vector2(0.5, 0.5)
		out.append(Vector3(at.x, at.y, float(item[2]) / height))


## Lichtpunkte im Dunkeln: die Augen des Liquidators, die Restposten-Kisten und die Einschläge der Bosse mit Phasen (ihr
## Kreis bleibt sichtbar).
func _spots() -> PackedVector3Array:
	var out := PackedVector3Array()
	var e := game.enemies
	var height := maxf(game.view_size.y, 1.0)
	# Felder lokal: die Schleife läuft je Bild über alle Plätze
	var state := e.state
	var kind := e.kind
	for i in e.high:
		if out.size() < 2 and state[i] == Enemies.ALIVE and kind[i] == EnemyTypes.LIQUIDATOR:
			var at := (Vector2(e.px[i], e.py[i] - 24.0) - game.camera.position) / game.view_size + Vector2(0.5, 0.5)
			out.append(Vector3(at.x, at.y, 30.0 / height))
	game.bosses.janitor.spots(out)
	for mark in game.bosses.marks:
		if out.size() >= SPOTS:
			break
		var mark_kind := int(mark[3])
		if mark_kind == Bosses.MARK_CRATE or mark_kind == Bosses.MARK_STRIKE:
			var at := (Vector2(mark[0], mark[1]) - game.camera.position) / game.view_size + Vector2(0.5, 0.5)
			var reach := Bosses.CRATE_RADIUS if mark_kind == Bosses.MARK_CRATE else Bosses.STRIKE_RADIUS
			out.append(Vector3(at.x, at.y, (reach + 14.0) / height))
	return out
