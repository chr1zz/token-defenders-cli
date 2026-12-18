class_name RackSpot
extends RefCounted
## Wo die Tür nach Rack 42 in dieser Runde steht (docs/konzept-rack-42.md; Wunsch von chrizz, 16.12.2026: „ich möchte generell
## 1 objective mehr auf der karte. man soll mehr zu tun haben“): einmal je Runde, auf allen Karten, jede Runde woanders
## draußen, in einer der acht Himmelsrichtungen NEAR bis FAR Pixel vom Start, wie Praktikant (InternSpot) und Merge-Request
## (MergeSpot), aber näher: Mit drei Ausflügen in 15 Minuten soll nicht nur gelaufen werden.
##
## Drei verschiedene Ausflüge: Die Richtung liegt mindestens APART (90 Grad) neben der möglichen Stelle des Praktikanten
## (InternSpot.choose) und neben der des Merge-Requests (MergeSpot.choose), auch wenn die Firma den Praktikanten schon hat oder
## der Merge-Request schon eingesammelt ist: So hängt die Stelle nicht davon ab, was ein Gerät gefunden hat (online würfeln
## Server und Abbild dasselbe). Mit acht Richtungen bleibt immer eine frei.
##
## Gültige Stellen wie beim Merge-Request (MergeSpot.valid): draußen zwischen den Gebäuden der Mauern, Möbel CLEAR ringsum weg,
## auf der Steueroase und im Handelssaal an Land hinter der Flut, im Metaverse ganz in einer Zelle. Der Zufall kommt aus dem
## Rundenseed, aber aus einem eigenen Generator: Der Spielzufall bleibt, wie er war.

## Abstand vom Start (Pixel): bei Grundtempo 80 knapp eine bis gut eine Minute Fußweg (bis zur Messung vom 16.12.2026 5.000
## bis 7.500: Neulinge starben zu oft auf dem Weg, docs/balancing.md)
const NEAR := 4000.0
const FAR := 6000.0
## Höchstens so weit (Grad) neben der Himmelsrichtung, die das Gerücht nennt (wie InternSpot.JITTER)
const JITTER := 8.0
## Würfe, bis eine Stelle taugt
const TRIES := 256
## Mindestabstand der Richtungen zu Praktikant und Merge-Request
## Mindestens so weit (Winkel vom Start) neben Praktikant und Merge-Request. Nicht 90 Grad wie zwischen den beiden: Liegen sie
## einander gegenüber, bliebe dann keine Richtung frei (Test mit allen Karten).
const APART := PI / 3.0
## So weit ringsum bleibt es frei von Möbeln (die Tür ist 24 × 32 Pixel, man stellt sich davor)
const CLEAR := 96.0


## Steht in dieser Runde eine Tür? Wie beim Merge-Request (MergeSpot.allowed): nie im Tagesauftrag, Einzelrunden und Koop an
## einem Gerät (mit Hud) und online (Koop-Server und Abbild); Bots und Zuschauen nur, wenn Messungen sie suchen lassen
## (Game.racks_for_bots): Sonst blieben Messreihen und tools/regression.json vergleichbar.
static func allowed(game: Game) -> bool:
	if not game.daily.is_empty():
		return false
	if game.autopilot != null or not game.bots.is_empty():
		return game.racks_for_bots
	return game.with_hud or game.nonstop or game.replica


## Setzt Game.rack_spot, rack_rumor und rack_revealed für diese Runde (oder lässt sie leer). Nach MergeSpot.place aufrufen
## (die Mauern stehen dann schon) und vor dem ersten Bild der Hindernisse, die danach CLEAR um die Stelle freibleiben.
static func place(game: Game) -> void:
	game.rack_spot = Vector2.INF
	game.rack_rumor = ""
	game.rack_revealed = false
	if not allowed(game):
		return
	var spot := choose(game)
	if spot == Vector2.INF:
		return
	game.rack_spot = spot
	game.rack_rumor = rumor(spot, game.wrap != null)


## Die Stelle für diese Runde (Vector2.INF: keine gefunden, praktisch nie).
static func choose(game: Game) -> Vector2:
	return choose_at(game.rng.seed, str(game.map.get("id", "")), game.tide, game.wrap != null, game.walls)


## Die Stelle zum Seed: Himmelsrichtung, Abweichung und Abstand gewürfelt, bis sie gültig ist (MergeSpot.valid, dazu der
## Abstand zum Merge-Request).
static func choose_at(seed_value: int, map_id: String, tide: TideRule = null, torus: bool = false, walls: Walls = null) -> Vector2:
	var intern := InternSpot.choose(seed_value, map_id, tide, torus)
	var merge := MergeSpot.choose_at(seed_value, map_id, tide, torus, walls)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/rack42/%s" % [seed_value, map_id])
	var oct := tide != null and tide.octagon
	for k in TRIES:
		var heading := float(rng.randi_range(0, InternSpot.DIRECTIONS.size() - 1)) * TAU / InternSpot.DIRECTIONS.size() \
			+ deg_to_rad(rng.randf_range(-JITTER, JITTER))
		var spot := Vector2.from_angle(heading) * rng.randf_range(NEAR, FAR)
		if merge != Vector2.INF and MergeSpot.apart(spot, merge) < APART:
			continue
		if intern != Vector2.INF and MergeSpot.apart(spot, intern) < APART:
			continue
		if MergeSpot.valid(spot, Vector2.INF, tide != null, torus, walls, oct):
			return spot
	return Vector2.INF


## Das Gerücht zu Rundenbeginn (Hud.announce) und unten auf der Karte: die Himmelsrichtung vom Start aus, Norden ist oben;
## im Metaverse etliche Portale weiter.
static func rumor(spot: Vector2, portals: bool = false) -> String:
	var where := Lang.t(InternSpot.direction(spot))
	if portals:
		return Lang.t("Gerücht: Etliche Portale weiter im %s führt eine Tür nach Rack 42.") % where
	return Lang.t("Gerücht: Im %s führt eine Tür nach Rack 42.") % where
