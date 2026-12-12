class_name InternSpot
## Wo der Praktikant dieses Orts in dieser Runde sitzt (seit 0.32, docs/konzept-praktikanten.md): jede Runde woanders, in
## einer der acht Himmelsrichtungen NEAR bis FAR Pixel vom Start, auf der Steueroase an Land. Hindernisse hält
## Obstacles.keep_free von der Stelle fern; auf Karten mit Mauern steht um sie der Praktikantenraum (Walls.intern_room). Der Zufall kommt aus dem Rundenseed, aber aus einem eigenen Generator: Der
## Spielzufall bleibt, wie er war, Runden mit gleichem Seed laufen gleich. Dazu das Gerücht mit der Himmelsrichtung
## (Norden ist oben).
##
## Viel weiter weg (Wunsch von chrizz, 29.11.2026: „die interns müssen viel viel weiter weg“): bis 0.35 saßen sie 3.000 bis
## 4.000 Pixel vom Start, jetzt das 2,5-Fache. Bei Grundtempo 80 sind das anderthalb bis gut zwei Minuten Fußweg, ein
## ordentlicher Ausflug, aber keiner, der die Runde (15 Minuten) auffrisst. Damit man ihn auf so einem Weg noch findet,
## liegt er nicht mehr in einem beliebigen Winkel, sondern höchstens JITTER Grad neben der Himmelsrichtung, die das Gerücht
## nennt: Wer sie hält, kommt auch bei 10.000 Pixeln auf rund 1.400 Pixel an ihn heran, und das „?“ zeigt sich ab
## Internship.REVEAL (2.500), mit Reserve für ein paar Grad Abweichung unterwegs. Bei einem beliebigen Winkel wären es bis
## zu 3.800 Pixel Abstand gewesen: nie nahe genug.
##
## Im Metaverse (Torus) gilt die Stelle absolut: Er sitzt in einer Kopie der Welt, etliche Portale weiter; Gegner und
## Funde holt WrapRule in den Ausschnitt um die Bildmitte, ihn nicht (Internship). Sein Kreis (InternRing) liegt ganz in
## einer Zelle: Ein Portal mitten durch ihn zöge die Figuren beim Sprung aus dem Kreis.

const NEAR := 7500.0
const FAR := 10000.0
## Höchste Abweichung der Richtung von der Himmelsrichtung des Gerüchts (Grad); die Sektoren sind 45 Grad breit
const JITTER := 8.0
## So oft wird gewürfelt, bis die Stelle gültig ist: auf der Steueroase taugt gut ein Zehntel der Fläche (siehe SHORE_MARGIN)
const TRIES := 256
## So weit ringsum um ihn bleibt es frei von Hindernissen, Wasser, Villen und Portalen: der Kreis (InternRing.RADIUS 120)
## plus 40 Pixel Rand, damit auch hohe Bilder (Palmen, Schränke) nicht in den Kreis ragen
const CLEAR := 160.0
## Steueroase: so weit im Land, dass der Kreis auch bei Flut trocken bleibt (die Flut reicht TideRule.DEPTH ins Land)
const SHORE_MARGIN := TideRule.DEPTH + CLEAR
## Und nicht in oder dicht an einer Villa: Die baut Obstacles ohne Rücksicht auf freie Stellen (Befund von Codex), darin
## wäre er nicht zu erreichen
const VILLA_MARGIN := CLEAR
## Achtel des Kreises ab Osten im Uhrzeigersinn (y zeigt nach unten)
const DIRECTIONS := ["Osten", "Südosten", "Süden", "Südwesten", "Westen", "Nordwesten", "Norden", "Nordosten"]


## Sitzt in dieser Runde einer? Nicht im Tagesauftrag. Einzelrunden und Koop an einem Gerät (mit Hud) und online: der
## Koop-Server (nonstop) und das Abbild im Browser (replica), das dieselbe Stelle würfelt wie der Server (gleicher Seed,
## gleiche Karte; was dort geschieht, kommt im Spielstand, KoopSnapshot). Bots und das Zuschauen nur, wenn Messungen sie
## suchen lassen (Game.interns_for_bots, tools/bots.gd --praktikant=suche): Sonst blieben Messreihen und
## tools/regression.json nicht vergleichbar.
static func allowed(game: Game) -> bool:
	if not game.daily.is_empty():
		return false
	if game.autopilot != null or not game.bots.is_empty():
		return game.interns_for_bots
	return game.with_hud or game.nonstop or game.replica


## Setzt Game.intern_id, intern_spot und intern_rumor für diese Runde (oder lässt sie leer). Online sitzt er immer dort
## (Interns.for_map): Der Server weiß nicht, was die Firma jedes Mitspielers schon gefunden hat, und das Abbild muss
## dieselbe Stelle würfeln wie er.
static func place(game: Game) -> void:
	game.intern_id = ""
	game.intern_spot = Vector2.INF
	game.intern_rumor = ""
	game.intern_revealed = false
	if not allowed(game):
		return
	var map_id := str(game.map.get("id", ""))
	var entry := Interns.for_map(map_id) if game.replica or game.nonstop else Interns.waiting_on(map_id)
	if entry.is_empty():
		return
	var spot := choose(game.rng.seed, map_id, game.tide, game.wrap != null)
	if spot == Vector2.INF:
		return
	game.intern_id = entry["id"]
	game.intern_spot = spot
	game.intern_rumor = rumor(spot, game.wrap != null)


## Die Stelle zum Seed: Himmelsrichtung, Abweichung und Abstand gewürfelt, so lange, bis sie gültig ist (valid). Findet sich
## in TRIES Würfen keine (praktisch nie), Vector2.INF: Dann sitzt diese Runde keiner draußen. tide: Steueroase (Land und
## Villa zählen), torus: Metaverse (der Kreis liegt in einer Zelle).
static func choose(seed_value: int, map_id: String, tide: TideRule = null, torus: bool = false) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/praktikant/%s" % [seed_value, map_id])
	for k in TRIES:
		var heading := float(rng.randi_range(0, DIRECTIONS.size() - 1)) * TAU / DIRECTIONS.size() \
			+ deg_to_rad(rng.randf_range(-JITTER, JITTER))
		var spot := Vector2.from_angle(heading) * rng.randf_range(NEAR, FAR)
		if valid(spot, tide != null, torus, tide != null and tide.octagon):
			return spot
	return Vector2.INF


## Taugt die Stelle für den Praktikanten samt Kreis? Auf der Steueroase (island) an Land, hinter der Flut und weit von der
## Villa, im Metaverse (torus) ganz in einer Zelle, mindestens CLEAR von jedem Portal; sonst jede.
## oct: Handelssaal, achteckige Pits ohne Villa.
static func valid(spot: Vector2, island: bool, torus: bool, oct: bool = false) -> bool:
	if island and not (TideRule.shore(spot.x, spot.y, oct) < -SHORE_MARGIN and (oct or clear_of_villa(spot))):
		return false
	return not torus or in_cell(spot)


## Metaverse: liegt der Kreis um die Stelle ganz in der Zelle, in der sie liegt (mindestens CLEAR von den Rändern)?
static func in_cell(spot: Vector2) -> bool:
	var local := spot - WrapRule.cell_of(spot)
	return local.x >= CLEAR and local.x <= WrapRule.PERIOD.x - CLEAR \
		and local.y >= CLEAR and local.y <= WrapRule.PERIOD.y - CLEAR


## Steueroase: weit genug weg von der Villa der Insel, falls dort eine steht (Obstacles.villa_on, VILLA_AT).
static func clear_of_villa(spot: Vector2) -> bool:
	var island := TideRule.island_of(spot)
	if not Obstacles.villa_on(island):
		return true
	var info: Array = AtlasIndex.OBSTACLES["villa"]
	var anchor := island + Obstacles.VILLA_AT
	var house := Rect2(anchor.x - float(info[2]) * 0.5, anchor.y - float(info[3]), float(info[2]), float(info[3]))
	return not house.grow(VILLA_MARGIN).has_point(spot)


## Himmelsrichtung von der Mitte aus, als deutsches Wort aus DIRECTIONS.
static func direction(spot: Vector2) -> String:
	return DIRECTIONS[posmod(roundi(spot.angle() / (TAU / 8.0)), 8)]


static func rumor(spot: Vector2, portals: bool = false) -> String:
	var where := Lang.t(direction(spot))
	if portals:
		return Lang.t("Gerücht: Etliche Portale weiter im %s wartet ein Praktikant.") % where
	return Lang.t("Gerücht: Weit draußen im %s wartet ein Praktikant.") % where
