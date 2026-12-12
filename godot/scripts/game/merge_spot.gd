class_name MergeSpot
## Wo der Merge-Request dieser Runde liegt (Fusions-Fund, docs/konzept-fusions-fund.md; Wunsch von chrizz, 30.11.2026:
## „fusions sollen auch weit weg auf karten sammelbar sein“): einmal je Runde, auf allen Karten, jede Runde woanders weit
## draußen, in einer der acht Himmelsrichtungen NEAR bis FAR Pixel vom Start, wie der Praktikant (InternSpot, gleiche Abstände
## und höchstens JITTER Grad neben der Himmelsrichtung, die das Gerücht nennt). Hinlaufen und einsammeln, mehr nicht: kein Kreis,
## keine Zeit, keine Zusatzgegner (Wunsch von chrizz: „wie bei den Praktikanten, ohne Ring“).
##
## Zwei verschiedene Ausflüge: Die Richtung liegt mindestens APART (90 Grad) neben der, in der der Praktikant dieser Runde
## sitzen könnte. Maßgeblich ist immer die mögliche Stelle des Praktikanten (InternSpot.choose), auch wenn die Firma ihn schon
## hat und keiner draußen sitzt: So liegt die Stelle des Merge-Requests nicht davon ab, was ein Gerät gefunden hat (online
## würfeln Server und Abbild dasselbe), und nie im Praktikantenraum der Mauern (Walls.intern_room).
##
## Gültige Stellen (valid): nicht in der Nähe eines Gebäudes der Mauern (Walls.buildings_in, WALL_CLEAR: draußen zwischen den
## Gebäuden, wo alles erreichbar ist, siehe die Bauregeln in WallPlans), Möbel und Bäume bleiben CLEAR ringsum weg
## (Obstacles.keep_free, Game.build), auf der Steueroase an Land hinter der Flut und weit von der Villa, im Metaverse ganz in
## einer Zelle (nicht auf dem Portal). Der Zufall kommt aus dem Rundenseed, aber aus einem eigenen
## Generator: Der Spielzufall bleibt, wie er war, Runden mit gleichem Seed laufen gleich.
##
## Die Mauern bleiben, wie sie sind: Die Stelle richtet sich nach den Gebäuden, nie umgekehrt (kein Block wird für sie frei
## gemacht, ein Merge-Request ändert also nichts an der Karte, auch nicht für Bots und im Tagesauftrag, wo keiner liegt).

const NEAR := 7500.0
const FAR := 10000.0
## Höchste Abweichung der Richtung von der Himmelsrichtung des Gerüchts (Grad), wie beim Praktikanten (InternSpot.JITTER)
const JITTER := 8.0
## So oft wird gewürfelt, bis die Stelle gültig ist (auf der Steueroase taugt gut ein Zehntel der Fläche, dazu die Hälfte der
## Richtungen wegen APART)
const TRIES := 256
## Mindestens so weit (Bogenmaß) neben der Richtung der möglichen Stelle des Praktikanten
const APART := PI / 2.0
## So weit ringsum bleibt es frei von Möbeln, Wasser, Villen und Portalen: reichlich Platz zum Hinlaufen (das Bild selbst ist
## 16 Pixel groß, eingesammelt wird bei MergeFund.REACH)
const CLEAR := 96.0
## Steueroase: so weit im Land, dass die Stelle auch bei Flut trocken bleibt (die Flut reicht TideRule.DEPTH ins Land)
const SHORE_MARGIN := TideRule.DEPTH + CLEAR
## Mauern: so weit mindestens von jedem Gebäude (Pixel, wie ringsum frei von Möbeln: CLEAR; die Flure zwischen Gebäuden sind
## nur 96 breit, die Stelle liegt also in einem freien Block (Walls: je nach Karte jeder vierte bis fünfte) oder im Randstreifen
## eines Blocks mit kleinem Gebäude)
const WALL_CLEAR := CLEAR


## Liegt in dieser Runde einer? Wie beim Praktikanten (InternSpot.allowed): nicht im Tagesauftrag (dort soll für alle dasselbe
## gelten), Einzelrunden und Koop an einem Gerät (mit Hud) und online: der Koop-Server (nonstop) und das Abbild im Browser
## (replica), das dieselbe Stelle würfelt wie der Server (was dort geschieht, kommt im Spielstand, KoopSnapshot). Bots und das
## Zuschauen nur, wenn Messungen sie suchen lassen (Game.merges_for_bots, tools/bots.gd --fusionsfund): Sonst blieben
## Messreihen und tools/regression.json vergleichbar.
static func allowed(game: Game) -> bool:
	if not game.daily.is_empty():
		return false
	if game.autopilot != null or not game.bots.is_empty():
		return game.merges_for_bots
	return game.with_hud or game.nonstop or game.replica


## Setzt Game.merge_spot, merge_rumor und merge_revealed für diese Runde (oder lässt sie leer). Nach InternSpot.place aufrufen
## (die Mauern stehen dann schon, der Praktikantenraum auch) und vor dem ersten Bild der Hindernisse, die danach CLEAR um die
## Stelle freibleiben (Game.build).
static func place(game: Game) -> void:
	game.merge_spot = Vector2.INF
	game.merge_rumor = ""
	game.merge_revealed = false
	if not allowed(game):
		return
	var spot := choose(game)
	if spot == Vector2.INF:
		return
	game.merge_spot = spot
	game.merge_rumor = rumor(spot, game.wrap != null)


## Die Stelle für diese Runde (Vector2.INF: keine gefunden, praktisch nie).
static func choose(game: Game) -> Vector2:
	return choose_at(game.rng.seed, str(game.map.get("id", "")), game.tide, game.wrap != null, game.walls)


## Die Stelle zum Seed: Himmelsrichtung, Abweichung und Abstand gewürfelt, so lange, bis sie gültig ist (valid). tide:
## Steueroase (Land und Villa zählen), torus: Metaverse (ganz in einer Zelle), walls: die Mauern der Runde (null ohne).
static func choose_at(seed_value: int, map_id: String, tide: TideRule = null, torus: bool = false, walls: Walls = null) -> Vector2:
	var rival := InternSpot.choose(seed_value, map_id, tide, torus)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/fusionsfund/%s" % [seed_value, map_id])
	for k in TRIES:
		var heading := float(rng.randi_range(0, InternSpot.DIRECTIONS.size() - 1)) * TAU / InternSpot.DIRECTIONS.size() \
			+ deg_to_rad(rng.randf_range(-JITTER, JITTER))
		var spot := Vector2.from_angle(heading) * rng.randf_range(NEAR, FAR)
		if valid(spot, rival, tide != null, torus, walls, tide != null and tide.octagon):
			return spot
	return Vector2.INF


## Taugt die Stelle? rival: die mögliche Stelle des Praktikanten (Vector2.INF: keine, dann gilt kein Abstand der Richtungen).
## Steueroase (island): an Land hinter der Flut und weit von der Villa, Metaverse (torus): ganz in einer Zelle, Mauern: weit
## genug von jedem Gebäude (auch vom Praktikantenraum und festen Räumen, Walls.buildings_in).
## oct: Handelssaal, achteckige Pits ohne Villa.
static func valid(spot: Vector2, rival: Vector2, island: bool, torus: bool, walls: Walls = null, oct: bool = false) -> bool:
	if rival != Vector2.INF and absf(angle_difference(spot.angle(), rival.angle())) < APART:
		return false
	if island and not (TideRule.shore(spot.x, spot.y, oct) < -SHORE_MARGIN and (oct or InternSpot.clear_of_villa(spot))):
		return false
	if torus and not in_cell(spot):
		return false
	if walls != null and walls.active() and not walls.buildings_in(Rect2(spot, Vector2.ZERO).grow(WALL_CLEAR)).is_empty():
		return false
	return true


## Metaverse: liegt die Stelle samt CLEAR ringsum ganz in der Zelle, in der sie liegt (nicht auf dem Portal am Rand)?
static func in_cell(spot: Vector2) -> bool:
	var local := spot - WrapRule.cell_of(spot)
	return local.x >= CLEAR and local.x <= WrapRule.PERIOD.x - CLEAR \
		and local.y >= CLEAR and local.y <= WrapRule.PERIOD.y - CLEAR


## Winkel zwischen den Richtungen zweier Stellen vom Start aus (0 bis PI), für Tests und Messungen.
static func apart(a: Vector2, b: Vector2) -> float:
	return absf(angle_difference(a.angle(), b.angle()))


## Das Gerücht zu Rundenbeginn (Hud.announce) und unten auf der Karte: die Himmelsrichtung vom Start aus, Norden ist oben (die
## Wörter stehen in InternSpot.DIRECTIONS); im Metaverse liegt er etliche Portale weiter.
static func rumor(spot: Vector2, portals: bool = false) -> String:
	var where := Lang.t(InternSpot.direction(spot))
	if portals:
		return Lang.t("Gerücht: Etliche Portale weiter im %s hängt ein offener Merge-Request.") % where
	return Lang.t("Gerücht: Weit draußen im %s hängt ein offener Merge-Request.") % where
