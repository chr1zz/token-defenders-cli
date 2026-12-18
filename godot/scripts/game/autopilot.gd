class_name AutoPilot
extends RefCounted
## Spielt selbst, für Tests und Probeläufe, ungefähr wie ein Mensch: lässt die Finance Bros
## herankommen und kreist langsam, damit die Waffen treffen; weicht aus, wenn es eng wird, dorthin,
## wo am wenigsten los ist; tritt aus angekündigten Landeplätzen, Kisten, Zielen der Verlagerung, Bahnen,
## Meetings und stromlosen Bereichen und weicht Würfen aus; holt Tokens, Koffer und Pizza in der Nähe; läuft
## um Hindernisse herum; baut die eigene
## Startwaffe aus und wählt sonst nach einer festen (für Probeläufe gemischten) Vorliebe. Ab Ebene 2 geht er um 17 Uhr
## zum Pflichttermin, statt auf den Feierabend zu warten (bis DUTY_ENGAGE heran, dann kreist er wie sonst). Auf dem
## Cloud-Campus meidet er Latenzfelder und den Pitch der SaaS-Vertriebler (über _blocked), jagt den Vertriebler, der ihm
## ein Abo verkauft hat (HUNT_NEAR), holt Subagents mit Beute und goldene Kisten des Krypto-Wals (Bosses.loot_points) und
## läuft nicht vor dem Anker davon. Den Krypto-Wal greift er im Dump an, im Pump hält er Abstand (Bosses.duty_target).
## Mauern (Walls): Um Gebäude herum führt ein Weg zu einem Punkt weiter in der gewünschten Richtung (_guide, Walls.route),
## wer trotzdem hängen bleibt, geht kurz quer (UNSTUCK_*), und beim Ausweichen und Fliehen zählt eine Wand im Weg wie eine
## Gefahr (_blocked; nicht in _keep_out, siehe _ground).
## Praktikanten (seit 29.11.2026): Steht der Kreis um einen Praktikanten draußen (InternRing), bleibt er darin und weicht
## dort aus: Nur im Kreis läuft die Zeit, draußen hält sie an. Er holt nur Beute im Kreis, geht zurück hinein, wenn er
## draußen steht, wertet beim Ausweichen (_dodge, _escape) alles, was hinausführte, schlechter und streicht aus dem Weg, der
## ihn hinausführte, den Teil nach außen (_ring_keep); nur Landeplätze und Flächen der Bosse gehen vor. Wo Messreihen
## Praktikanten suchen lassen (Game.interns_for_bots), geht er auch zu ihm hin (_trek). Ebenso zum Merge-Request weit draußen,
## wo Messreihen ihn suchen lassen (Game.merges_for_bots, _fetch): Hinlaufen genügt, er hat keinen Kreis.

## Rack 42: so nahe am Server bleibt der Autopilot während der Verteidigung (AutoPilot._rack)
const RACK_NEAR := 56.0
const AVOID := 30.0
const CROWD := 42.0
const LOOT := 140.0
## Pflichttermin (ab Ebene 2): so nahe geht er an den Endboss heran, danach kämpft er wie sonst
const DUTY_ENGAGE := 110.0
## Cloud-Campus: so nahe geht er an den Vertriebler heran, der ihm ein Abo verkauft hat
const HUNT_NEAR := 90.0
## Praktikanten-Kreis: so weit innerhalb der Kante hält er sich (Pixel), und so weit schaut er voraus (Pixel), wenn er prüft,
## ob ein Schritt ihn hinausführte (eine Viertelsekunde Weg bei Grundtempo)
const RING_MARGIN := 14.0
const RING_LOOK := 20.0
## Die Risikomatrix (seit 0.21) nach dem Aktenordner: Nahkampf auf Fläche wie die Firewall, nur nicht überall rot. Der
## Tacker dahinter (Nahkampf nach vorn), das Namensschild nach der Kaffeetasse (trifft auf dem Weg viele, aus der Ferne),
## der Laserpointer gleich danach (nach vorn wie die Funkmaus, aber ohne Pause), die Haftnotiz-Minen hinter dem Zwangsupdate
## (Fallen am Boden, er läuft ohnehin vor der Horde her). Die Phishing-Mail gleich dahinter: Sie macht selbst kaum Schaden
## und hilft erst mit den anderen Waffen. Das Daily Stand-up (Ilse) vor den Minen, gleich hinter dem Zwangsupdate: Auch es
## hält die Horde an einer Stelle fest, und der Knall trifft alle darin. Die Deadline (Rosa) gleich dahinter: Die Welle
## trifft rundherum wie die Druckwelle des Aktenordners, ihre Stärke kommt aber erst mit wenig Leben, und darauf spielt v1
## nicht. Der Saugroboter (Ben) nach dem Tacker: Er rammt, was nahe an der Figur ist (Nahkampf, der selbst fährt), und
## holt Tokens dazu. Der Hype-Train (Henno) gleich dahinter: Er trifft, was der Figur nachläuft (Nahkampf hinter ihr), und
## wächst mit den Erledigten der anderen Waffen. Die Toner-Spur (Malte) gleich dahinter: auch sie trifft, was der Figur
## nachläuft. Die Stechuhr (Yusuf) nach dem Aktenordner (Nahkampf nach vorn, hält die Nächsten fest), Abwerben (Jannik) nach
## der Phishing-Mail: Es macht selbst wenig Schaden, die Abgeworbenen kämpfen erst mit der Zeit. Die Sprinkleranlage (Okan)
## vor dem Zwangsupdate: auch sie legt Flächen auf die Gruppen, bremst sie aber dazu. Der Feueralarm (Greta) gleich
## dahinter: selten, trifft dann aber alles im Bild. Der Stressball (Mia) danach: schlägt durch und prallt im Bild hin und her.
## Die Startwaffe baut er ohnehin zuerst aus (choose); die Plätze zählen nur, wenn eine Figur die Waffe gekauft hat
const PREFER := ["firewall", "admin_rechte", "disketten", "zweiter_monitor", "kaffeemaschine", "ping", "aktenordner", "stechuhr",
	"risikomatrix", "tacker", "saugroboter", "hypetrain", "tonerspur", "shell_skript", "tastatur", "wlan_repeater", "ergo_stuhl", "kopfhoerer", "kaffeetasse", "namensschild", "laserpointer",
	"ram", "uptime", "bluescreen", "lan_kabel", "sprinkleranlage", "feueralarm", "stressball", "zwangsupdate", "standup", "deadline", "haftnotizen", "phishing", "abwerben", "abschreibung", "prompt",
	"mate", "funkmaus", "quietscheente"]

var game: Game
## Nummer der Figur, die er steuert
var index := 0
## Vorliebe dieses Piloten: PREFER; für Probeläufe (varied) stattdessen ein Plan wie bei einem Menschen
var prefer: Array = PREFER.duplicate()
## Probeläufe: Startwaffe und drei zufällige weitere Waffen, die der Pilot gezielt ausbaut, dazu ihre
## Partner-Gegenstände (entsteht beim ersten Aufstieg, wenn die Figur feststeht)
var varied := false
var plan: Array = []
var rng := RandomNumberGenerator.new()
const GOOD_PASSIVES := ["admin_rechte", "zweiter_monitor", "tastatur", "ram", "uptime", "kaffeemaschine", "ergo_stuhl",
	"kopfhoerer", "wlan_repeater", "mate", "prompt", "quietscheente"]
## Zu welcher Seite es zuletzt um ein Hindernis herumging
var turn := 1.0
## Mauern: so weit schaut er nach einer Wand (Pixel), zu einem Punkt so weit voraus sucht er den Weg (auf GUIDE_SNAP gerastert,
## damit der Weg nicht jeden Schritt neu gesucht wird); kam er in UNSTUCK_TIME Sekunden kaum UNSTUCK_MOVE Pixel weit, obwohl
## er laufen will, geht er UNSTUCK_FOR Sekunden quer
const GUIDE_LOOK := 40.0
const GUIDE_GOAL := 160.0
const GUIDE_SNAP := 64.0
const UNSTUCK_TIME := 1.5
const UNSTUCK_MOVE := 8.0
const UNSTUCK_FOR := 0.8
var _check_at := Vector2.INF
var _check_time := 0.0
var _free_until := -1.0
var _free_dir := Vector2.ZERO
## Ausweichen vor Bahnen, Würfen und Meetings: Richtung und bis wann sie gilt
var dodge := Vector2.ZERO
var dodge_until := -1.0


func _init(game_: Game, index_: int = 0, varied_: bool = false) -> void:
	game = game_
	index = index_
	varied = varied_
	# Eigener Zufall, damit der Spielverlauf derselbe bleibt wie ohne Plan
	rng.seed = hash([game.seed_value, index])


## Plan für Probeläufe: Startwaffe zuerst, drei weitere zufällig, dann deren Partner und gute Gegenstände.
## Der Zufall hängt auch an der Figur, damit derselbe Startwert nicht allen Figuren denselben Plan gibt. Nur Waffen
## aus dem Pool der Figur (Inventory.in_pool; mit allen Waffen derselbe Plan wie vor 0.17), sonst wartete er auf
## Angebote, die nie kommen.
func _make_plan() -> void:
	rng.seed = hash([game.seed_value, index, str(_me().hero.get("id", ""))])
	var start := str(_me().hero.get("weapon", ""))
	var inventory := _me().inventory
	var others: Array = Items.WEAPONS.keys().filter(func(id: String) -> bool: return id != start and inventory.in_pool(id))
	for k in range(others.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var swap: Variant = others[k]
		others[k] = others[j]
		others[j] = swap
	plan = [start] + others.slice(0, 3)
	prefer = []
	for id in plan:
		prefer.append(Items.WEAPONS[id]["partner"])
	for id in GOOD_PASSIVES:
		if not id in prefer:
			prefer.append(id)


func _me() -> Player:
	return game.players[index] if index < game.players.size() else game.player


func steer() -> Vector2:
	return _ring_keep(_around(_wish()))


## Der Kreis um den Praktikanten draußen, solange er steht (InternRing), sonst null. Rack 42 geht vor (Codex volle Runde
## 16.12.2026): drinnen gilt der Kreis nicht (er liegt 50.000 Pixel weit weg), und will Rack 42 ihn zur Tür (_rack, etwa als
## Ersatzspieler zu einem wartenden Kollegen), auch nicht; sonst schickten _wish und _ring_keep ihn zurück zum Praktikanten.
func _ring() -> InternRing:
	var internship := game.internship
	if internship == null or not internship.ring.active():
		return null
	if game.in_rack() or _rack(_me().position) != Vector2.INF:
		return null
	return internship.ring


## Praktikanten-Kreis: Aus dem Weg den Teil streichen, der aus dem Kreis hinausführte (er gleitet am Rand entlang statt
## hinaus), und steht er schon draußen, sacht hinein. Nicht, solange er auf einem Landeplatz oder in der Fläche eines Bosses
## steht: Dort geht Ausweichen vor (die Zeit im Kreis steht dann kurz, nichts geht verloren); ebenso nicht, solange er einen
## Kollegen am Boden zurückholt (_wish): Die Rettung geht vor, auch aus dem Kreis hinaus. Bahnen, Meetings und Würfe der
## Finance Bros weicht er im Kreis aus (_dodge, _escape werten, was hinausführt, schlechter), nicht darüber hinaus.
func _ring_keep(wish: Vector2) -> Vector2:
	var ring := _ring()
	if ring == null or _downed_mate() != null:
		return wish
	var p := _me().position
	if game.bosses.blocks(p):
		return wish
	var off := p - game.intern_spot
	var d := off.length()
	if d < 0.001:
		return wish
	var out := off / d
	var edge := InternRing.RADIUS - RING_MARGIN
	var outward := wish.dot(out)
	if outward > 0.0 and d + outward * RING_LOOK > edge:
		wish -= out * outward
	if d > edge - 4.0:
		wish -= out * clampf((d - edge + 4.0) / 16.0, 0.3, 1.0)
	return wish.limit_length(1.0)


## Der erste Kollege am Boden (Koop), den er zurückholen will, null ohne (wie am Anfang von _wish).
func _downed_mate() -> Player:
	var me := _me()
	for other in game.players:
		if other != me and other.downed:
			return other
	return null


## Messreihen (Game.interns_for_bots): geradewegs zum Praktikanten draußen, solange sein Kreis noch nicht steht; dort
## fängt es an, und im Kreis hält _ring_keep ihn. Ist keiner zu holen, zum Merge-Request (_fetch). Vector2.ZERO, wo es
## nichts zu holen gibt.
func _trek(p: Vector2) -> Vector2:
	var rack := _rack(p)
	if rack != Vector2.INF:
		return rack
	if _ring() != null:
		return Vector2.ZERO
	if game.interns_for_bots and game.intern_id != "" and game.intern_spot != Vector2.INF:
		var off := game.intern_spot - p
		return off.normalized() if off.length() > 4.0 else Vector2.ZERO
	return _fetch(p)


## Messreihen (Game.merges_for_bots): geradewegs zum Merge-Request weit draußen, bis er eingesammelt ist (MergeFund.REACH).
## Vector2.ZERO ohne Messreihe oder wenn keiner mehr liegt.
func _fetch(p: Vector2) -> Vector2:
	if not game.merges_for_bots or game.merge_spot == Vector2.INF:
		return Vector2.ZERO
	var off := game.merge_spot - p
	return off.normalized() if off.length() > 4.0 else Vector2.ZERO


## Messreihen (Game.racks_for_bots): in Rack 42 hinein, drinnen beim Server bleiben, bis er gehalten oder gefallen ist, dann
## zur Tür zurück. Drinnen immer (auch ohne Messreihe: wer hineingeht, kommt wieder heraus). Wartet ein Kollege auf der Tür
## (Ersatzspieler im Online-Koop, Codex-Review PR #79), auch hin: Hinein geht es nur mit allen. Vector2.INF, wo Rack 42 nichts
## will (dann gelten Praktikant und Merge-Request), Vector2.ZERO zum Bleiben.
func _rack(p: Vector2) -> Vector2:
	var rack := game.rack
	if rack == null:
		return Vector2.INF
	if rack.inside:
		# Wartet ein Kollege am Ausgang, mit hinaus (hinaus geht es nur mit allen, Codex-Review PR #79)
		if rack.phase == Rack42.Phase.RUNNING and not rack.mate_waiting(_me(), Rack42.EXIT):
			var off := Rack42.SERVER - p
			return off.normalized() if off.length() > RACK_NEAR else Vector2.ZERO
		var out := Rack42.EXIT - p
		return out.normalized() if out.length() > 4.0 else Vector2.ZERO
	if not rack.door_open() or not (game.racks_for_bots or rack.mate_waiting(_me())):
		return Vector2.INF
	var off := game.rack_spot - p
	return off.normalized() if off.length() > 4.0 else Vector2.ZERO


## Nicht für ein Token oder beim Bummeln in eine angekündigte Bahn, ein Meeting oder den Weg eines Wurfs laufen,
## sondern etwas daneben.
func _keep_out(wish: Vector2) -> Vector2:
	if wish.length() < 0.05:
		return wish
	var p := _me().position
	var unit := wish.normalized()
	if not _ground(p + unit * 22.0, 0.6) or _ground(p, 0.6):
		return wish
	for angle in [0.8, -0.8, 1.6, -1.6]:
		var side := unit.rotated(angle)
		if not _ground(p + side * 22.0, 0.6):
			return side * wish.length()
	return wish


## Gefahr am Boden oder versperrt: wie _ground, dazu Mauern zwischen der Figur und p (Ausweichen und Fliehen wählen so keine
## Richtung in eine Wand; seit den Mauern, Walls).
func _blocked(p: Vector2, horizon: float) -> bool:
	return _ground(p, horizon) or (game.walls.active() and not game.walls.clear(_me().position, p, Walls.WALK))


## Gefahr am Boden: Bahnen, Meetings und Würfe der Finance Bros, Markierungen und Flächen der Endbosse, Kartenregeln. Wände
## zählen hier nicht: _keep_out drehte sonst jeden Weg zu einem Koffer hinter einer Wand zur Seite weg, statt um sie herum.
func _ground(p: Vector2, horizon: float) -> bool:
	return game.hazards.blocks(p, horizon) or game.bosses.blocks(p) or game.map_blocks(p)


## Ist der Weg versperrt, in kleinen Schritten abdrehen, bis er frei ist; zuerst zu der Seite, die
## zuletzt geholfen hat, damit es nicht hin und her pendelt.
func _around(wish: Vector2) -> Vector2:
	var length := wish.length()
	if not game.obstacles.active() or length < 0.05:
		return wish
	var p := _me().position
	var unit := wish / length
	if game.walls.active():
		var way := _guide(p, unit, length)
		if way != unit:
			unit = way
			wish = way * length
	var reach := Player.RADIUS + 1.0
	if not game.obstacles.blocked(p.x + unit.x * 14.0, p.y + unit.y * 14.0, reach):
		return wish
	for step in range(1, 8):
		for side in [turn, -turn]:
			var probe := unit.rotated(side * step * 0.4)
			if not game.obstacles.blocked(p.x + probe.x * 14.0, p.y + probe.y * 14.0, reach):
				turn = side
				return probe * maxf(length, 0.6)
	return wish


## Mauern: Liegt in der gewünschten Richtung eine Wand, der Weg um sie herum zu einem Punkt GUIDE_GOAL voraus (Walls.route).
## Kommt er trotzdem nicht vom Fleck, kurz quer zur Wand.
func _guide(p: Vector2, unit: Vector2, length: float) -> Vector2:
	var now := game.time
	if now < _free_until:
		return _free_dir
	if length > 0.3:
		if _check_at == Vector2.INF or now - _check_time > UNSTUCK_TIME:
			if _check_at != Vector2.INF and now - _check_time <= UNSTUCK_TIME * 2.0 and p.distance_to(_check_at) < UNSTUCK_MOVE:
				turn = -turn
				_free_dir = unit.rotated(turn * PI * 0.5)
				_free_until = now + UNSTUCK_FOR
				_check_at = Vector2.INF
				return _free_dir
			_check_at = p
			_check_time = now
	else:
		_check_at = Vector2.INF
	if game.walls.clear(p, p + unit * GUIDE_LOOK, Walls.WALK):
		return unit
	var goal := ((p + unit * GUIDE_GOAL) / GUIDE_SNAP).round() * GUIDE_SNAP
	var way := game.walls.route(p, goal)
	return way if way != Vector2.ZERO else unit


func _wish() -> Vector2:
	var me := _me()
	# Im Koop: Liegt ein Kollege am Boden, hingehen und ihn zurückholen
	for other in game.players:
		if other != me and other.downed:
			var off := other.position - me.position
			if off.length() > Game.RESCUE_RADIUS * 0.6:
				return off.normalized()
			return Vector2.ZERO
	var p := _me().position
	var enemies := game.enemies
	# Angekündigten Landeplätzen der Heuschrecke, Kisten des Liquidators und dem Ziel der Verlagerung ausweichen,
	# wie ein Mensch den Kreis am Boden sieht
	for mark in game.bosses.marks:
		var reach := Bosses.mark_reach(int(mark[3]))
		if reach <= 0.0:
			continue
		var off := p - Vector2(mark[0], mark[1])
		if off.length() < reach + 14.0:
			return off.normalized() if off.length() > 0.5 else Vector2.RIGHT
	# Brennende Flächen der Bosse mit Phasen (ab Ebene 2) sind groß: geradewegs vom Mittelpunkt weg, wie bei den Markierungen
	for zone in game.bosses.zones:
		if int(zone[6]) == Bosses.ZONE_FIELD:
			var off := p - Vector2(zone[0], zone[1])
			if off.length() < float(zone[2]) + 14.0:
				return off.normalized() if off.length() > 0.5 else Vector2.RIGHT
	# Hyperscaler: draußen vor seiner Region kostet es Egress, also zurück hinein, auch wenn er dabei näher an den Boss
	# muss (wie ein Mensch den Ring sieht)
	var home := game.bosses.hyper.home(p)
	if home != Vector2.ZERO:
		return _keep_out(home)
	var away := Vector2.ZERO
	# Metaverse, Reality Shift: Gegner der anderen Ebene sind harmlos (Enemies.phased), vor denen nicht
	var layer := game.bosses.shift_layer()
	for i in enemies.query_circle(p.x, p.y, AVOID, false):
		# Vor dem Anker des Vendor Lock-in läuft er nicht davon (Geräte berühren nicht), vor Strohmännern und Halluzinierten
		# (Singularität: gehen durch die Figur hindurch) auch nicht
		if enemies.flags[i] & (EnemyTypes.F_GADGET | EnemyTypes.F_HOLLOW | EnemyTypes.F_DREAM) or (layer >= 0 and enemies.phased(i, layer)):
			continue
		var off := p - Vector2(enemies.px[i], enemies.py[i])
		var d := maxf(off.length(), 1.0)
		away += off / d * (1.0 + enemies.radius[i] / 8.0)
	# Weg von den Nahen geht vor (dabei möglichst nicht in Bahnen, Meetings und Würfe, siehe _escape); sonst aus
	# angekündigten Bahnen und Meetings treten und Würfen ausweichen, kurz bei der Richtung bleiben (sonst pendelt
	# er zwischen zwei Würfen)
	if away.length() > 0.2:
		return _escape(away.normalized())
	# Kartenregeln, die ringsum weit gelten (Steueroase: der Streifen, den gleich die Flut erreicht): zur Inselmitte
	var out := game.map_escape(p)
	if out != Vector2.ZERO:
		return out
	if _blocked(p, 0.7):
		if game.time < dodge_until and not _blocked(p + dodge * 16.0, 0.7):
			return dodge
		dodge = _dodge(p)
		dodge_until = game.time + 0.3
		return dodge
	# Praktikanten-Kreis: Nur darin läuft die Zeit. Steht er draußen, geht es zurück; drinnen zählt nur, was im Kreis liegt
	var ring := _ring()
	if ring != null and not ring.inside(p, RING_MARGIN):
		return _keep_out((game.intern_spot - p).normalized())
	var pickups := game.pickups
	var best := LOOT * LOOT
	var toward := Vector2.ZERO
	# Koffer zeigt ein Pfeil am Bildrand an (ChestPointer): holen, sobald es ruhig ist, auch von weit weg. Online
	# (Game.nonstop) läuft er für Menschen, die gerade wählen, im Menü sind oder gegangen sind: dann nur Koffer im
	# Bild, sonst zöge das Gummiband die anderen mit
	var chest_best := ChestPointer.REACH * ChestPointer.REACH
	var chest := Vector2.ZERO
	var seen := game.seen_rect()
	for i in pickups.high:
		if pickups.alive[i] == 0 or pickups.pulled[i] == 1:
			continue
		if ring != null and not ring.inside(Vector2(pickups.px[i], pickups.py[i]), RING_MARGIN):
			continue
		var off := Vector2(pickups.px[i], pickups.py[i]) - p
		var d2 := off.length_squared()
		if Pickups.holds_chest(pickups.kind[i]):
			if d2 < chest_best and (not game.nonstop or seen.has_point(Vector2(pickups.px[i], pickups.py[i]))):
				chest_best = d2
				chest = off.normalized()
			continue
		# Zitternde NFTs (Rug Pull, Mining-Halle) bringen nichts, echte zählen wie Tokens
		if pickups.kind[i] == Pickups.RUG:
			continue
		if pickups.kind[i] != Pickups.TOKEN and pickups.kind[i] != Pickups.NFT:
			d2 *= 0.25
		if d2 < best:
			best = d2
			toward = off.normalized()
	if chest != Vector2.ZERO:
		return _keep_out(chest)
	# Im Kreis um den Praktikanten (siehe oben) bleibt er bei dem, was darin liegt
	if ring == null:
		# Cloud-Campus: den eigenen Vertriebler jagen (sein Abo kostet, bis er fällt), dann Subagents mit Beute
		var hunt := game.bosses.subs.hunt(index, p, HUNT_NEAR)
		if hunt != Vector2.ZERO:
			return _keep_out(hunt)
		# Mining-Halle: einen Miner, der im Bild ein Rig baut, erledigen, bevor es steht
		hunt = game.bosses.mine.hunt(p, HUNT_NEAR)
		if hunt != Vector2.ZERO:
			return _keep_out(hunt)
		# Steueroase: einen Steuerberater, der im Bild Schilde hält, zuerst
		hunt = game.bosses.oase.hunt(p, HUNT_NEAR)
		if hunt != Vector2.ZERO:
			return _keep_out(hunt)
		# Singularität, Überstunden: den Hausmeister jagen, bevor er an der Steckdose ist (bis an den Rand seines Sogs)
		hunt = game.bosses.janitor.hunt(p, HUNT_NEAR)
		if hunt != Vector2.ZERO:
			return _keep_out(hunt)
		var loot_best := LOOT * LOOT
		var loot := Vector2.ZERO
		for entry in game.bosses.loot_points():
			var off: Vector2 = entry[0] - p
			if off.length_squared() < loot_best:
				loot_best = off.length_squared()
				loot = off.normalized()
		if loot != Vector2.ZERO:
			return _keep_out(loot)
		# Pflichttermin (ab Ebene 2): hin zum Endboss, statt auf den Feierabend zu warten
		var duty := game.bosses.duty_target(p, DUTY_ENGAGE)
		if duty != Vector2.ZERO:
			return _keep_out(duty)
		# Messreihen: zum Praktikanten draußen
		var trek := _trek(p)
		if trek != Vector2.ZERO:
			return _keep_out(trek)
	if toward != Vector2.ZERO:
		return _keep_out(toward)
	return _keep_out(Vector2.from_angle(game.time * 0.9) * 0.5)


## Raus aus der Gefahr: je Richtung, ob der Weg in den nächsten Schritten noch in Bahnen, Meetings oder Würfen liegt
## und wie voll es dort ist.
func _dodge(p: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var best_score := INF
	var ring := _ring()
	for k in 12:
		var dir := Vector2.from_angle(TAU * k / 12.0)
		var score := 0.0
		for step in [14.0, 28.0, 44.0]:
			if _blocked(p + dir * step, 0.7):
				score += 3.0
			# Im Kreis um den Praktikanten ausweichen, nicht hinaus (zählt wie eine Bahn)
			if ring != null and not ring.inside(p + dir * step, RING_MARGIN * 0.5):
				score += 3.0
		var probe := p + dir * 30.0
		score += float(game.enemies.query_circle(probe.x, probe.y, 22.0, false).size()) * 1.5
		if score < best_score:
			best_score = score
			best = dir
	return best


## Von den nahen Gegnern weg, aber dorthin, wo im Umkreis am wenigsten los ist und keine angekündigte Bahn, kein
## Meeting und kein Wurf wartet. Immer über _blocked: Eine Abkürzung nur über die Listen der Hazards und die Flächen der
## Bosse übersah Keynote-Bahnen und Kopie-Geschosse, Marken und die Module der Bosse (Befund von Codex).
func _escape(away: Vector2) -> Vector2:
	var p := _me().position
	var best := away
	var best_score := INF
	var ring := _ring()
	for k in 12:
		var dir := Vector2.from_angle(TAU * k / 12.0)
		if dir.dot(away) < -0.2:
			continue
		var probe := p + dir * 50.0
		var score := float(game.enemies.query_circle(probe.x, probe.y, CROWD, false).size()) - dir.dot(away) * 2.0
		if _blocked(p + dir * 24.0, 0.7):
			score += 3.0
		# Im Kreis um den Praktikanten bleibt er: Wohin es hinausführte, ist teurer als ein paar Gegner mehr
		if ring != null and not ring.inside(p + dir * 24.0, RING_MARGIN * 0.5):
			score += 6.0
		if score < best_score:
			best_score = score
			best = dir
	return best


func choose(options: Array[Dictionary]) -> int:
	# Singularität: Ein halluziniertes Angebot (Inventory._dream) nimmt ein Bot nie
	var real: Array[Dictionary] = []
	var index := PackedInt32Array()
	for k in options.size():
		if not options[k].get("dream", false):
			real.append(options[k])
			index.append(k)
	if real.is_empty():
		return 0
	return index[clampi(_choose(real), 0, real.size() - 1)]


## Wahl unter den echten Angeboten (choose).
func _choose(options: Array[Dictionary]) -> int:
	# Wie ein Mensch: die eigene Startwaffe ausbauen, sobald sie angeboten wird
	var start := str(_me().hero.get("weapon", ""))
	for k in options.size():
		if options[k]["id"] == start:
			return k
	if varied:
		return _choose_planned(options)
	for wanted in prefer:
		for k in options.size():
			if options[k]["id"] == wanted:
				return k
	return 0


## Neu würfeln beim Aufstieg: dieser Pilot nie (das Spielermodell HumanPilot schon).
func wants_reroll(_options: Array[Dictionary]) -> bool:
	return false


## Probeläufe: erst Waffen aus dem Plan (schon vorhandene vor neuen), dann Partner und gute Gegenstände,
## sonst irgendein Upgrade einer eigenen Waffe; fremde Waffen nur, wenn nichts anderes geht.
func _choose_planned(options: Array[Dictionary]) -> int:
	if plan.is_empty():
		_make_plan()
	for owned_first in [true, false]:
		for id in plan:
			for k in options.size():
				var option: Dictionary = options[k]
				if option["type"] == "weapon" and option["id"] == id and (int(option["level"]) > 1) == owned_first:
					return k
	for wanted in prefer:
		for k in options.size():
			if options[k]["id"] == wanted:
				return k
	for k in options.size():
		if options[k]["type"] == "weapon" and int(options[k]["level"]) > 1:
			return k
	for k in options.size():
		if options[k]["type"] != "weapon":
			return k
	return 0
