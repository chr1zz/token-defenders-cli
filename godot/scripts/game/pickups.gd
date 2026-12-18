class_name Pickups
extends Node2D
## Was am Boden liegt: AI-Tokens (Erfahrung), Pizza, Magnet, Not-Aus und Aktenkoffer. Liegt unter
## den Figuren. Was in den Sammelradius einer Figur kommt, springt kurz weg und fliegt dann zu ihr;
## der Magnet holt alle Tokens auf einmal zu der Figur, die ihn aufhebt. Zu viele Tokens
## verschmelzen zu großen. In der Mining-Halle lassen NFT-Bros NFTs fallen (Mining.drop_nft): echte (NFT) zählen wie
## Tokens mit ihrem Wert, verschmelzen aber nicht; ein Rug Pull (RUG) zittert von Anfang an, wird nicht angezogen und
## platzt nach RUG_TIME (berührt man ihn vorher, gleich), ohne etwas zu bringen. Beim ersten Sieg über den CEO in Leather
## Jacket liegt statt seines Koffers ein Backofen (OVEN): derselbe Inhalt, dazu Die Grafikkarte (Game.open_chest mit oven,
## OvenShow); sonst gilt er überall wie ein Aktenkoffer (holds_chest: Pfeil, Bots, Feierabendrunde, Rundenstatistik).
## Ebenso beim ersten Sieg über den Yacht-Investor (Steueroase) der Schließfach-Koffer (VAULT): derselbe Inhalt, dazu das
## Offshore-Konto (Game.open_chest mit vault, VaultShow).

const CAP := 640
const MAX_TOKENS := 420
## Ist das Feld voll, wächst ein liegender Token nur, wenn er so nahe an der Stelle liegt (sonst wandert der Wert
## des entferntesten in einen neuen, siehe spawn_token)
const MERGE_REACH := 120.0
const TOKEN := 0
const PIZZA := 1
const MAGNET := 2
const NOTAUS := 3
const CHEST := 4
const CACHE := 5
const NFT := 6
const RUG := 7
const OVEN := 8
const VAULT := 9
## Singularität: halluzinierter Token (TemperatureRule, Game.on_kill). Wird angezogen wie ein echter, zerfällt aber beim
## Einsammeln (_collect, „Puff“, keine Erfahrung); Magnet und Feierabendrunde holen ihn nicht (vacuum, vacuum_all)
const FAKE := 10
## So lange liegt ein halluzinierter Token, dann löst er sich auf (sonst nähmen sie den echten mit der Zeit die Plätze)
const FAKE_LIFE := 30.0
const ITEM := ["", "pizza", "magnet", "notaus", "chest", "cache", "nft0", "nft0", "backofen", "schliessfach", "token_falsch0"]
## Schein unter Koffer und Backofen (der Ofen warm und etwas größer, damit man ihn in der dunklen Halle sieht)
const CHEST_GLOW := Color(1.0, 0.82, 0.3)
const OVEN_GLOW := Color(1.0, 0.5, 0.15)
const VAULT_GLOW := Color(0.45, 0.9, 1.0)
## Rug Pull: so lange liegt er, so weit zittert er (Pixel)
const RUG_TIME := 1.0
const RUG_SHAKE := 1.5
const COLLECT := 9.0
const PULL := 950.0
const TOP_SPEED := 430.0
## Wie stark die Seitwärtsbewegung eines angezogenen Teils abklingt (je Sekunde). Ohne das behielt es sie, schoss
## an der Figur vorbei und kreiste um sie wie ein Planet, vor allem, wenn die Figur lief.
const STEER := 10.0
## Feierabendrunde (vacuum_all): so weit über den Bildrand hinaus und um die Stelle, an der der Pflichttermin fiel,
## fliegen noch Tokens zur Figur
const VACUUM_MARGIN := 240.0

var game: Game
## Ausschnitte in items.png, einmal nachgeschlagen: Tokens klein, mittel, groß je zwei Schimmerbilder, dann je Art
## (ITEM); das Zeichnen braucht so keinen Text je Token und Bild
var token_rects: Array[Rect2] = []
var item_rects: Array[Rect2] = []
var alive := PackedByteArray()
var kind := PackedByteArray()
var pulled := PackedByteArray()
## Stufe des Koffer-Jackpots je Aktenkoffer (Game.drop_chest: 0 gewöhnlich, 1 lila, 2 Gold-Lila), sonst 0. Nur am Gerät
## und auf dem Server; das Abbild im Browser kennt sie nicht (der Koffer sieht am Boden gleich aus)
var jackpot := PackedByteArray()
## Zu welcher Figur ein angezogenes Teil fliegt
var target := PackedByteArray()
var px := PackedFloat32Array()
var py := PackedFloat32Array()
var vx := PackedFloat32Array()
var vy := PackedFloat32Array()
var value := PackedFloat32Array()
var born := PackedFloat32Array()
## Abbild im Browser: wohin ein Teil gleitet und in welchem Spielstand es zuletzt lag
var target_x := PackedFloat32Array()
var target_y := PackedFloat32Array()
var seen := PackedInt32Array()
var free_slots := PackedInt32Array()
var high := 0
var token_count := 0
## Raster zum Verschmelzen am Token-Limit (spawn_token, docs/leistung-review.md B1): Ab dem zweiten Aufruf im selben
## Schritt (Kills im Schwarm, Schübe der Holding, Ebbe) sucht spawn_token den nächsten Token über dieses Raster statt
## über alle; Ergebnis wie die volle Suche (kleinster Abstand, bei Gleichstand der kleinste Index). Gilt bis zum nächsten
## update (dort fliegen Tokens) oder Schritt. Neue Tokens kommen dazu, wiederbelegte Plätze in eine Liste daneben. Das
## Raster ist ein festes Fenster um die Figur (lange Wege lassen Tokens weit weg liegen, ein Raster über alle wüchse mit);
## Abfragen, deren Umkreis nicht ganz im Fenster liegt, gehen über die volle Suche.
const MERGE_CELL := 40.0
const MERGE_WINDOW := 1024.0
var merge_time := -1.0
var merge_calls := 0
var merge_ready := false
var merge_x0 := 0.0
var merge_y0 := 0.0
var merge_w := 0
var merge_h := 0
var merge_head := PackedInt32Array()
var merge_next := PackedInt32Array()
var merge_linked := PackedByteArray()
var merge_outside := PackedInt32Array()
var streak := 0
var streak_time := 0.0
## Für die Rundenstatistik (ReactionLog, nur solange Game.recording gilt, also ohne Turbo): Token-Erfahrung, die fiel (Rohwert wie
## value; was ein Boss gefressen hatte und bei seinem Ende zurückgibt, zählt nicht noch einmal) und die Bosse fraßen,
## wie viele Aktenkoffer fielen und je liegendem Koffer (Platz) die Spielzeit, zu der er zuerst zu sehen war (im Bild
## oder als Pfeil am Bildrand, ChestPointer; −1: noch nicht)
var dropped := 0.0
var eaten := 0.0
var chests_dropped := 0
var chest_seen := {}
## Platz des liegenden Backofens (−1: keiner), für den Lichtpunkt in der Dunkelheit (Darkness)
var oven := -1
var _stale: Array = []


func setup(game_: Game) -> void:
	game = game_
	for size in ["token_s", "token_m", "token_l", "nft", "token_falsch"]:
		for shimmer in 2:
			token_rects.append(Art.item_rect(size + str(shimmer)))
	for item: String in ITEM:
		item_rects.append(Art.item_rect(item) if item != "" else Rect2())
	for array_name in ["alive", "kind", "pulled", "target", "jackpot"]:
		var bytes := PackedByteArray()
		bytes.resize(CAP)
		set(array_name, bytes)
	seen.resize(CAP)
	for array_name in ["px", "py", "vx", "vy", "value", "born", "target_x", "target_y"]:
		var floats := PackedFloat32Array()
		floats.resize(CAP)
		set(array_name, floats)
	free_slots.resize(CAP)
	for i in CAP:
		free_slots[i] = CAP - 1 - i
	merge_next.resize(CAP)
	merge_linked.resize(CAP)


func spawn(type: int, x: float, y: float, amount: float = 1.0) -> int:
	# Tagesauftrag „Diät“: keine Pizza, weder von Automaten noch von Finance Bros
	if free_slots.is_empty() or (type == PIZZA and game.rule("keine_pizza")):
		return -1
	# Mauern: nichts liegt in einer Wand oder auf einem Möbel des Grundrisses (nächste freie Zelle, ohne Zufall)
	if game.walls != null and game.walls.active():
		var free := game.walls.free_spot(Vector2(x, y))
		x = free.x
		y = free.y
	var i := free_slots[free_slots.size() - 1]
	free_slots.resize(free_slots.size() - 1)
	alive[i] = 1
	kind[i] = type
	pulled[i] = 0
	jackpot[i] = 0
	px[i] = x
	py[i] = y
	vx[i] = 0.0
	vy[i] = 0.0
	value[i] = amount
	born[i] = game.time
	if i >= high:
		high = i + 1
	if type == TOKEN:
		token_count += 1
		if merge_ready:
			_merge_add(i)
	elif type == OVEN:
		oven = i
	if holds_chest(type) and game.recording():
		chests_dropped += 1
		chest_seen[i] = -1.0
	return i


## Aktenkoffer oder Backofen (beide mit dem Inhalt eines Koffers): zählen für Pfeil, Bots, Feierabendrunde und Statistik
## gleich.
static func holds_chest(type: int) -> bool:
	return type == CHEST or type == OVEN or type == VAULT


## Ein Token mit value Erfahrung. Sind schon zu viele da, wächst ein liegender in der Nähe (MERGE_REACH); gibt es
## keinen, wandert der Wert des Tokens, das am weitesten vom Geschehen (game.focus) liegt, mit in ein neues an
## dieser Stelle. Bis 0.16 wuchs immer der nächste liegende, auch einer 500 px weit weg, wo man längst nicht mehr
## war: Ab dem Limit kam bei Bots wie Menschen, die weiterziehen, kaum noch Erfahrung an (die Bots sammelten in 0.16
## nur noch halb so viele Tokens je Minute wie in 0.15.3).
## Keine Ränder (WrapRule.apply): jeden Fund in sein Abbild nächst der Mitte (cx, cy) einer Welt aus w × h.
func wrap(cx: float, cy: float, w: float, h: float) -> void:
	# Wie Enemies.wrap: was schon im Fenster um die Mitte liegt, bleibt (vier Vergleiche statt zweimal floorf)
	var hw := w * 0.5
	var hh := h * 0.5
	for i in high:
		if alive[i] == 0:
			continue
		var rx := px[i] - cx
		var ry := py[i] - cy
		if rx >= -hw and rx < hw and ry >= -hh and ry < hh:
			continue
		var sx := -w * floorf((px[i] - cx) / w + 0.5)
		var sy := -h * floorf((py[i] - cy) / h + 0.5)
		if sx != 0.0 or sy != 0.0:
			px[i] += sx
			py[i] += sy
			target_x[i] += sx
			target_y[i] += sy


func spawn_token(x: float, y: float, amount: float) -> void:
	if amount <= 0.0:
		return
	if game.recording():
		dropped += amount
	if token_count >= MAX_TOKENS or free_slots.size() < 8:
		if game.time != merge_time:
			merge_time = game.time
			merge_calls = 0
			merge_ready = false
		merge_calls += 1
		if merge_calls >= 2:
			if not merge_ready:
				_merge_grid()
			var near := _merge_nearest(x, y)
			if near >= 0:
				value[near] += amount
				return
		# Erster Aufruf im Schritt oder kein Token in Reichweite: volle Suche (dann auch nach dem fernsten)
		var best := -1
		var best_d2 := MERGE_REACH * MERGE_REACH
		var far := -1
		var far_d2 := -1.0
		var focus := game.focus
		for i in high:
			if alive[i] == 0 or kind[i] != TOKEN or pulled[i] == 1:
				continue
			var d2 := (px[i] - x) * (px[i] - x) + (py[i] - y) * (py[i] - y)
			if d2 < best_d2:
				best_d2 = d2
				best = i
			var away := (px[i] - focus.x) * (px[i] - focus.x) + (py[i] - focus.y) * (py[i] - focus.y)
			if away > far_d2:
				far_d2 = away
				far = i
		if best >= 0:
			value[best] += amount
			return
		if far >= 0:
			amount += value[far]
			_free(far)
	spawn(TOKEN, x, y, amount)


func _merge_grid() -> void:
	merge_x0 = game.focus.x - MERGE_WINDOW
	merge_y0 = game.focus.y - MERGE_WINDOW
	merge_w = ceili(2.0 * MERGE_WINDOW / MERGE_CELL)
	merge_h = merge_w
	merge_head.resize(merge_w * merge_h)
	merge_head.fill(-1)
	merge_outside.resize(0)
	merge_linked.fill(0)
	merge_ready = true
	for i in high:
		if alive[i] == 1 and kind[i] == TOKEN and pulled[i] == 0:
			_merge_add(i)


## In die Zelle; außerhalb des Fensters gar nicht (beantwortete Abfragen reichen nicht hinaus); ein Platz, der im selben
## Schritt neu belegt wurde und schon verkettet ist, in die Liste daneben, sonst risse die alte Kette ab.
func _merge_add(i: int) -> void:
	var gx := floori((px[i] - merge_x0) / MERGE_CELL)
	var gy := floori((py[i] - merge_y0) / MERGE_CELL)
	if gx < 0 or gy < 0 or gx >= merge_w or gy >= merge_h:
		return
	if merge_linked[i] == 1:
		merge_outside.append(i)
		return
	var c := gy * merge_w + gx
	merge_next[i] = merge_head[c]
	merge_head[c] = i
	merge_linked[i] = 1


## Nächster Token unter MERGE_REACH wie in der vollen Suche: kleinster Abstand, bei Gleichstand der kleinste Index;
## -1 ohne Token in Reichweite, -2 wenn der Umkreis aus dem Fenster ragt (dann sucht spawn_token voll).
## Ringe um die eigene Zelle; ein Token k + 1 Ringe weiter liegt mehr als k Zellen entfernt.
func _merge_nearest(x: float, y: float) -> int:
	if x - MERGE_REACH < merge_x0 or y - MERGE_REACH < merge_y0 or x + MERGE_REACH >= merge_x0 + merge_w * MERGE_CELL \
			or y + MERGE_REACH >= merge_y0 + merge_h * MERGE_CELL:
		return -2
	var best := -1
	var best_d2 := MERGE_REACH * MERGE_REACH
	for i in merge_outside:
		if alive[i] == 0 or kind[i] != TOKEN or pulled[i] == 1:
			continue
		var d2 := (px[i] - x) * (px[i] - x) + (py[i] - y) * (py[i] - y)
		if d2 < best_d2 or (d2 == best_d2 and best >= 0 and i < best):
			best_d2 = d2
			best = i
	var cx := floori((x - merge_x0) / MERGE_CELL)
	var cy := floori((y - merge_y0) / MERGE_CELL)
	for ring in ceili(MERGE_REACH / MERGE_CELL) + 2:
		for gy in range(cy - ring, cy + ring + 1):
			if gy < 0 or gy >= merge_h:
				continue
			var edge_row := gy == cy - ring or gy == cy + ring
			var gx := cx - ring
			while gx <= cx + ring:
				if gx >= 0 and gx < merge_w:
					var i := merge_head[gy * merge_w + gx]
					while i >= 0:
						if alive[i] == 1 and kind[i] == TOKEN and pulled[i] == 0:
							var d2 := (px[i] - x) * (px[i] - x) + (py[i] - y) * (py[i] - y)
							if d2 < best_d2 or (d2 == best_d2 and best >= 0 and i < best):
								best_d2 = d2
								best = i
						i = merge_next[i]
				# Im Ring nur der Rand: oben und unten jede Zelle, dazwischen nur links und rechts
				gx += 1 if edge_row or ring == 0 else 2 * ring
		var reach := ring * MERGE_CELL
		if best >= 0 and best_d2 <= reach * reach:
			break
	return best


## Ein Boss frisst die Tokens im Kreis; liefert ihren Wert zusammen. Mit limit höchstens so viel (der Budget-Subagent
## auf dem Cloud-Campus): Vom letzten Token bleibt der Rest liegen.
func eat(x: float, y: float, reach: float, limit: float = INF) -> float:
	var total := 0.0
	var reach2 := reach * reach
	for i in high:
		if alive[i] == 0 or kind[i] != TOKEN or pulled[i] == 1:
			continue
		var ox := px[i] - x
		var oy := py[i] - y
		if ox * ox + oy * oy <= reach2:
			if value[i] > limit - total:
				var part := limit - total
				value[i] -= part
				total += part
				break
			total += value[i]
			_free(i)
	if game.recording():
		eaten += total
	return total


## Ein Boss, der Tokens gefressen hat, ist erledigt und lässt amount davon wieder fallen (Game.on_kill): für die
## Rundenstatistik nicht gefressen und nicht noch einmal gefallen.
func returned(amount: float) -> void:
	if amount > 0.0:
		eaten -= amount
		dropped -= amount


## Je Schritt, solange gemessen wird (Game._measure): Welche liegenden Aktenkoffer sind jetzt zu sehen? Im Bild, oder
## draußen bis ChestPointer.REACH als einer der ChestPointer.MAX_SHOWN nächsten (dann zeigt ihn ein Pfeil).
func watch_chests(view: Rect2, now: float) -> void:
	if chest_seen.is_empty():
		return
	var inner := view.grow(-4.0)
	var waiting := false
	_stale.clear()
	for i in chest_seen:
		if alive[i] == 0 or not holds_chest(kind[i]):
			_stale.append(i)
		elif float(chest_seen[i]) < 0.0:
			if inner.has_point(Vector2(px[i], py[i])):
				chest_seen[i] = now
			else:
				waiting = true
	for i in _stale:
		chest_seen.erase(i)
	if not waiting:
		return
	# Pfeile zeigen die nächsten Koffer draußen, auch schon gesehene
	var center := view.get_center()
	var outside: Array = []
	for i in chest_seen:
		var at := Vector2(px[i], py[i])
		if pulled[i] == 0 and not inner.has_point(at) and at.distance_to(center) < ChestPointer.REACH:
			outside.append([at.distance_to(center), i])
	outside.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for k in mini(outside.size(), ChestPointer.MAX_SHOWN):
		var slot: int = outside[k][1]
		if float(chest_seen[slot]) < 0.0:
			chest_seen[slot] = now


## Nächster liegender Token im Umkreis, sonst -1.
func nearest_token(x: float, y: float, reach: float) -> int:
	var best := -1
	var best_d2 := reach * reach
	for i in high:
		if alive[i] == 0 or kind[i] != TOKEN or pulled[i] == 1:
			continue
		var d2 := (px[i] - x) * (px[i] - x) + (py[i] - y) * (py[i] - y)
		if d2 < best_d2:
			best_d2 = d2
			best = i
	return best


## Saugroboter (Ben): Tokens und NFTs, die unter einem der Roboter liegen (Mitten als x, y hintereinander in at, Radius
## reach), fliegen zur Figur who wie beim Magneten (halluzinierte nicht, Rug Pulls und Funde auch nicht). Liefert, wie viele.
func sweep(at: PackedFloat32Array, reach: float, who: Player) -> int:
	var got := 0
	var reach2 := reach * reach
	var points := at.size()
	for i in high:
		if alive[i] == 0 or pulled[i] == 1 or (kind[i] != TOKEN and kind[i] != NFT):
			continue
		var x := px[i]
		var y := py[i]
		for k in range(0, points, 2):
			var ox := x - at[k]
			var oy := y - at[k + 1]
			if ox * ox + oy * oy <= reach2:
				_pull(i, who)
				got += 1
				break
	return got


## Magnet: alle Tokens fliegen zu der Figur, die ihn aufgehoben hat.
func vacuum(who: Player) -> void:
	for i in high:
		if alive[i] == 1 and (kind[i] == TOKEN or kind[i] == NFT) and pulled[i] == 0:
			_pull(i, who)


## Feierabendrunde nach dem Pflichttermin (Game._begin_lap, ab Ebene 2): Aktenkoffer und Token-Cache von überall, Tokens
## im Bild (und etwas darüber hinaus) und rund um spot (wo der Pflichttermin fiel, auch am Rand oder außerhalb des
## Bildes) fliegen zur nächsten Figur, die steht; den Koffer öffnet sie wie sonst. Tokens weiter weg bleiben liegen wie
## auf Ebene 1 um 17 Uhr.
func vacuum_all(spot: Vector2) -> void:
	var near := game.view_rect().grow(VACUUM_MARGIN)
	var reach2 := VACUUM_MARGIN * VACUUM_MARGIN
	for i in high:
		if alive[i] == 0 or pulled[i] == 1:
			continue
		var what := kind[i]
		var at := Vector2(px[i], py[i])
		if holds_chest(what) or what == CACHE \
				or ((what == TOKEN or what == NFT) and (near.has_point(at) or at.distance_squared_to(spot) <= reach2)):
			_pull(i, game.nearest_player(at))


## Nichts fliegt mehr: Was angezogen war, bleibt liegen (Rack 42: die Figuren sind 70.000 px weit weg, Codex-Review PR #79).
func release_all() -> void:
	for i in high:
		if alive[i] == 1:
			pulled[i] = 0


## Fliegt noch etwas zu einer Figur?
func pulling() -> bool:
	for i in high:
		if alive[i] == 1 and pulled[i] == 1:
			return true
	return false


func _pull(i: int, who: Player) -> void:
	pulled[i] = 1
	target[i] = who.index
	var p := who.position
	var ox := px[i] - p.x
	var oy := py[i] - p.y
	var d := maxf(1.0, sqrt(ox * ox + oy * oy))
	vx[i] = ox / d * 70.0
	vy[i] = oy / d * 70.0


func update(dt: float) -> void:
	# Ab hier fliegen Tokens: Das Raster zum Verschmelzen gilt nicht mehr
	merge_ready = false
	merge_time = -1.0
	var figures := game.players
	streak_time -= dt
	if streak_time <= 0.0:
		streak = 0
	# Sammelradius je Figur; im stromlosen Bereich des Outsourcers kommen Tokens nur aus nächster Nähe. Lage und Zustand
	# der Figuren einmal vorab in Feldern (die Schleife läuft im Spätspiel über bis zu 400 Teile)
	var count := figures.size()
	var magnets := PackedFloat32Array()
	var fig_x := PackedFloat32Array()
	var fig_y := PackedFloat32Array()
	var standing := PackedByteArray()
	for figure in figures:
		magnets.append(game.bosses.magnet(figure))
		fig_x.append(figure.position.x)
		fig_y.append(figure.position.y)
		standing.append(0 if figure.downed else 1)
	for i in high:
		if alive[i] == 0:
			continue
		if kind[i] == RUG:
			# Rug Pull: liegt nur kurz, dann platzt er; wer ihn berührt, bringt ihn nur früher zum Platzen (Abbild: Der
			# Server nimmt ihn weg)
			if game.replica:
				continue
			var touched := game.time - born[i] >= RUG_TIME
			for k in count:
				if standing[k] == 1 and (fig_x[k] - px[i]) * (fig_x[k] - px[i]) + (fig_y[k] - py[i]) * (fig_y[k] - py[i]) < 16.0 * 16.0:
					touched = true
			if touched:
				_burst(i)
			continue
		if kind[i] == FAKE and pulled[i] == 0 and game.time - born[i] > FAKE_LIFE and not game.replica:
			game.effects.poof(px[i], py[i])
			_free(i)
			continue
		if pulled[i] == 0:
			# Die nächste Figur, in deren Sammelradius das Teil liegt, zieht es an (nicht die erste der Liste: Überlappen sich
			# die Sammelradien im Koop, bekam sonst immer Figur 0 Wachstum, Zähler und Heilung; Befund von Codex)
			var magnetic := kind[i] == TOKEN or kind[i] == CACHE or kind[i] == NFT or kind[i] == FAKE
			var nearest := -1
			var nearest_d2 := INF
			for k in count:
				if standing[k] == 0:
					continue
				var fx := fig_x[k] - px[i]
				var fy := fig_y[k] - py[i]
				var reach := magnets[k] if magnetic else 16.0
				var gap2 := fx * fx + fy * fy
				if gap2 < reach * reach and gap2 < nearest_d2:
					nearest_d2 = gap2
					nearest = k
			if nearest >= 0:
				_pull(i, figures[nearest])
			continue
		var who: Player = figures[target[i]]
		if who.downed:
			# Wer am Boden liegt, sammelt nichts ein: liegen lassen
			pulled[i] = 0
			continue
		var ox := who.position.x - px[i]
		var oy := who.position.y - py[i]
		var d2 := ox * ox + oy * oy
		var d := sqrt(d2)
		var tx := ox / maxf(d, 0.001)
		var ty := oy / maxf(d, 0.001)
		# Auf die Figur zu wie bisher (erst das kurze Wegspringen, dann immer schneller), seitwärts gedämpft
		var radial := minf(TOP_SPEED, vx[i] * tx + vy[i] * ty + PULL * dt)
		var keep := exp(-STEER * dt)
		var side_x := (vx[i] - (vx[i] * tx + vy[i] * ty) * tx) * keep
		var side_y := (vy[i] - (vx[i] * tx + vy[i] * ty) * ty) * keep
		# Eingesammelt, sobald es die Figur in diesem Schritt erreicht oder überfliegen würde
		if d < COLLECT or d - radial * dt < COLLECT:
			_collect(i, who)
			continue
		vx[i] = tx * radial + side_x
		vy[i] = ty * radial + side_y
		px[i] += vx[i] * dt
		py[i] += vy[i] * dt
	queue_redraw()


func _collect(i: int, who: Player) -> void:
	var type := kind[i]
	var amount := value[i]
	var stage := jackpot[i]
	var x := px[i]
	var y := py[i]
	if type == RUG:
		_burst(i)
		return
	if type == FAKE:
		_fizzle(i)
		return
	_free(i)
	if game.recording() and who.index < game.reactions.size():
		if type == TOKEN or type == NFT:
			game.reactions[who.index].collected += amount
		elif holds_chest(type):
			game.reactions[who.index].chest_taken(game.time - float(chest_seen[i]) if float(chest_seen.get(i, -1.0)) >= 0.0 else -1.0)
			chest_seen.erase(i)
	match type:
		TOKEN:
			game.add_xp(amount, who)
			streak += 1
			streak_time = 0.6
			Sfx.play("token", 1.0 + minf(streak, 24) * 0.025)
		PIZZA:
			game.counters["pizzas"] += 1
			game.heal(30.0, true, who)
			Sfx.play("pickup")
		MAGNET:
			game.counters["magnets"] += 1
			vacuum(who)
			Sfx.play("magnet")
		NOTAUS:
			game.emergency_stop()
		CHEST:
			game.open_chest(int(amount), x, y, who, false, false, stage)
		OVEN:
			game.open_chest(int(amount), x, y, who, true)
		VAULT:
			game.open_chest(int(amount), x, y, who, false, true)
		CACHE:
			game.add_cache(amount)
			Sfx.play("pickup", 1.7, -6.0)
		NFT:
			game.add_xp(amount, who)
			streak += 1
			streak_time = 0.6
			Sfx.play("token", 1.3)


## Ein Rug Pull platzt (nach RUG_TIME oder bei Berührung): nichts bleibt übrig, eigener Ton.
func _burst(i: int) -> void:
	var x := px[i]
	var y := py[i]
	_free(i)
	game.effects.poof(x, y)
	game.effects.text(x - 22.0, y - 16.0, Lang.t("Rug Pull!"), Color("#ff5ab4"))
	Sfx.play("rugpull")


## Ein halluzinierter Token zerfällt beim Einsammeln: Rauch, ein „?“, kein Wert.
func _fizzle(i: int) -> void:
	var x := px[i]
	var y := py[i]
	_free(i)
	game.effects.poof(x, y)
	game.effects.text(x - 4.0, y - 16.0, "?", Color("#e8c8ff"))
	Sfx.play("puff", 1.5, -6.0)
	if game.temperature != null:
		game.temperature.fizzled += 1


## Ein Fundstück verschwindet, ohne dass es jemand bekommt (das Audit eines Subagents streicht es), mit Rauch.
func take(i: int) -> void:
	if i < 0 or i >= high or alive[i] == 0:
		return
	game.effects.poof(px[i], py[i])
	_free(i)


func _free(i: int) -> void:
	if kind[i] == TOKEN:
		token_count -= 1
	if i == oven:
		oven = -1
	alive[i] = 0
	free_slots.append(i)
	while high > 0 and alive[high - 1] == 0:
		high -= 1


# ---------------------------------------------------------------------------
# Abbild im Browser (Online-Koop)

const SIZES := [1.0, 5.0, 25.0]


## Größe eines Tokens fürs Bild: 0 klein, 1 mittel, 2 groß.
static func size_class(amount: float) -> int:
	return 2 if amount >= 20.0 else (1 if amount >= 3.0 else 0)


func replicate(i: int, type: int, x: float, y: float, size: int, mark: int) -> void:
	if alive[i] == 0 or kind[i] != type:
		alive[i] = 1
		kind[i] = type
		px[i] = x
		py[i] = y
		born[i] = game.time
		if i >= high:
			high = i + 1
	value[i] = SIZES[clampi(size, 0, 2)]
	target_x[i] = x
	target_y[i] = y
	seen[i] = mark


func replica_prune(mark: int) -> void:
	for i in high:
		if alive[i] == 1 and seen[i] != mark:
			alive[i] = 0
	while high > 0 and alive[high - 1] == 0:
		high -= 1


func replica_frame(dt: float) -> void:
	var blend := 1.0 - exp(-18.0 * dt)
	for i in high:
		if alive[i] == 1:
			px[i] += (target_x[i] - px[i]) * blend
			py[i] += (target_y[i] - py[i]) * blend
	queue_redraw()


func clear() -> void:
	merge_ready = false
	merge_time = -1.0
	for i in high:
		if alive[i] == 1:
			_free(i)


## Nur was im Bild liegt (im Spätspiel bis zu 400 Teile, viele weit draußen; der Rand deckt Bildgröße und Wackeln
## der Kamera). Das Leuchten der Koffer vorab in einem eigenen Durchgang: Zwischen den Bildern bräche jeder Kreis die
## Bündelung.
func _draw() -> void:
	var texture := Art.ITEMS
	var now := game.time
	var view := game.view_rect().grow(24.0)
	var pulse := 0.25 + 0.15 * sin(now * 5.0)
	for i in high:
		if alive[i] == 1 and holds_chest(kind[i]) and view.has_point(Vector2(px[i], py[i])):
			if kind[i] == OVEN:
				draw_circle(Vector2(px[i], py[i]), 17.0, Color(OVEN_GLOW, pulse + 0.1))
			elif kind[i] == VAULT:
				draw_circle(Vector2(px[i], py[i]), 16.0, Color(VAULT_GLOW, pulse + 0.1))
			else:
				draw_circle(Vector2(px[i], py[i]), 13.0, Color(CHEST_GLOW, pulse))
	for i in high:
		if alive[i] == 0:
			continue
		var at := Vector2(px[i], py[i])
		if not view.has_point(at):
			continue
		if kind[i] == TOKEN:
			var amount := value[i]
			var shimmer := int((now - born[i]) * 3.0 + float(i) * 0.37) & 1
			var size := 4 if amount >= 20.0 else (2 if amount >= 3.0 else 0)
			draw_texture_rect_region(texture, Rect2(at - Vector2(8, 8), Vector2(16, 16)), token_rects[size + shimmer])
		elif kind[i] == FAKE:
			# Halluziniert: gestrichelter Rand, Schimmer wie ein echter (3 Wechsel je Sekunde), dazu ein leichtes Schweben
			var shimmer := int((now - born[i]) * 3.0 + float(i) * 0.37) & 1
			at.y += roundf(sin((now - born[i]) * 2.0) * 1.5)
			draw_texture_rect_region(texture, Rect2(at - Vector2(8, 8), Vector2(16, 16)), token_rects[8 + shimmer])
		elif kind[i] == NFT or kind[i] == RUG:
			# NFT glänzt (Schimmer wie die Tokens), der Rug Pull zittert seitwärts (Bewegung, kein Blinken)
			var shimmer := int((now - born[i]) * 3.0 + float(i) * 0.37) & 1
			if kind[i] == RUG:
				at.x += roundf(sin((now - born[i]) * 47.0) * RUG_SHAKE)
			draw_texture_rect_region(texture, Rect2(at - Vector2(8, 8), Vector2(16, 16)), token_rects[6 + shimmer])
		else:
			var bob := sin((now - born[i]) * 4.0) * 1.5
			draw_texture_rect_region(texture, Rect2(at - Vector2(8, 10 + bob), Vector2(16, 16)), item_rects[kind[i]])
