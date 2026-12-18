class_name KoopSnapshot
## Der Spielstand, den der Koop-Server rund 15-mal je Sekunde an jeden Browser schickt, binär:
## Uhr, Stufe und Zähler, die Figuren (auch ob ihr Spieler gerade wählt oder im Menü ist), Gegner (samt Verhalten:
## Ausholen, Sprung, Schreck, Absicherung) und Tokens im weiten Umkreis der Mitte (ganze Pixel relativ zur Mitte),
## Landeplätze, Bänder und Fallschirme der Bosse, Flächen, Licht und Investitionsstopp der Endbosse, Phasen der Bosse
## mit Phasen, ob der Pflichttermin fiel und die Feierabendrunde läuft, und der Zustand der Kartenregeln (ab Ebene 2, je
## Regel mit Länge davor), auf dem Cloud-Campus Orchestratoren, Subagents, Abos und der Hyperscaler (Bosses.encode_extra),
## Bahnen, Meetings und Geschosse
## der Finance Bros (Hazards), dazu mitgeschriebene Schadenszahlen und Töne, zuletzt die Bewertung der Risikomatrix je
## Figur mit der Waffe (seit 0.21, Takt, Felder, Ankündigung) und der Praktikant draußen (seit REVISION 16: ob das „?“
## gezeigt wird, der Kreis, die Zeit darin, wer darin steht, wer schon mitläuft), danach der Merge-Request draußen (seit
## REVISION 18: ob er noch liegt, ob das „?“ gezeigt wird, wer einen gemerkt hat), dann die Saugroboter je Figur mit der
## Waffe (seit REVISION 25: Lage und Richtung), zuletzt der Hype-Train je Figur mit der Waffe (ebenfalls REVISION 25:
## Waggons, Hype, Raid). Seit REVISION 26 (Zweig figuren-yjm) stehen im Zusatzbyte der Gegner auch eingefroren (Stechuhr,
## Yusuf) und abgeworben (Abwerben, Jannik), seit REVISION 27 die belegten Plätze je Jannik und seit REVISION 28
## (Zweig figuren-ogm) ganz am Ende der Feueralarm je Figur mit der Waffe (Greta: Vorwarnung, Ursprung, Ringe,
## Sammelplätze). apply() füllt damit das Abbild im Browser.

const TYPE := 1
## Umkreis um die Mitte, in dem Gegner und Tokens mitgehen; reicht auch für breite Bildschirme
const REACH := Vector2(560.0, 360.0)


static func encode(game: Game, acks: PackedInt32Array, tick: int) -> PackedByteArray:
	var b := StreamPeerBuffer.new()
	b.put_u8(TYPE)
	b.put_u32(tick)
	b.put_float(game.time)
	b.put_u16(game.level)
	b.put_float(game.xp)
	b.put_float(game.xp_next)
	b.put_u32(game.kills)
	b.put_float(game.tokens)
	b.put_float(game.token_cache)
	b.put_u8(game.state)
	b.put_8(game.chooser)
	b.put_float(game.shake)
	var center := game.focus
	b.put_float(center.x)
	b.put_float(center.y)
	b.put_16(game.bosses.bar_slot())
	# Figuren
	b.put_u8(game.players.size())
	for figure in game.players:
		b.put_float(figure.position.x)
		b.put_float(figure.position.y)
		b.put_float(figure.hp)
		b.put_float(figure.max_hp)
		var bits := 0
		if figure.facing_x < 0.0:
			bits |= 1
		if figure.moving:
			bits |= 2
		if figure.downed:
			bits |= 4
		if figure.hurt_time > 0.0:
			bits |= 8
		if figure.heal_time > 0.0:
			bits |= 16
		if figure.safe_time > 0.0:
			bits |= 32
		# Online: wählt gerade ein Upgrade, hat das Menü offen (solange steuert der Autopilot, Sprechblase)
		if game.choosing(figure.index):
			bits |= 64
		if game.away.has(figure.index):
			bits |= 128
		b.put_u8(bits)
		b.put_u8(clampi(int(figure.rescue / Game.RESCUE_TIME * 255.0), 0, 255))
		b.put_u16(acks[figure.index] if figure.index < acks.size() else 0)
	# Gegner im Umkreis
	var e := game.enemies
	var count_at := b.get_position()
	b.put_u16(0)
	var count := 0
	for i in e.high:
		var s := e.state[i]
		if s == Enemies.FREE:
			continue
		var ox := e.px[i] - center.x
		var oy := e.py[i] - center.y
		if absf(ox) > REACH.x or absf(oy) > REACH.y:
			continue
		var f := e.flags[i]
		var bits := 0
		if s == Enemies.DYING:
			bits |= 1
		if e.flash[i] > 0.0:
			bits |= 2
		if e.dx[i] < 0.0:
			bits |= 4
		# Leben für den großen Balken und die kleinen (Elite, Bosse; auf dem Cloud-Campus auch Replikate und der Anker)
		var bar := (f & (EnemyTypes.F_ELITE | EnemyTypes.F_BOSS | EnemyTypes.F_GADGET)) != 0 or e.kind[i] == EnemyTypes.REPLICA
		if bar:
			bits |= 8
		if f & EnemyTypes.F_STEERED and game.bosses.shielded(i):
			bits |= 16
		var grows := e.kind[i] == EnemyTypes.GIER
		if grows:
			bits |= 32
		# Verhalten (Ausholen, Sprung, Schreck, Absicherung, Stimmung), nur wenn es etwas zu zeigen gibt
		var code := e.act_code(i) if s == Enemies.ALIVE else 0
		# Endboss des Orts: großes Bild und Körper (Enemies.crown), auch beim Verblassen
		if e.crowned[i] == 1:
			code |= 128
		if code != 0:
			bits |= 64
		# Metaverse: im Hype eines Influencers (Doppelkontur, Tempostriche)
		if e.hyped[i] > game.time:
			bits |= 128
		# Singularität: halluziniert, Erinnerung, Stil des Agenten in einem Zusatzbyte; Bit 7 der Sorte zeigt es an
		var extra := 0
		if f & EnemyTypes.F_DREAM:
			extra |= 1
		if e.memory[i] == 1:
			extra |= 2
		if e.kind[i] == EnemyTypes.AGENT:
			extra |= e.style[i] << 2
		else:
			# Schwarm und Kreis (beim Spawn gesetzt, nicht aus der Sorte; REVISION 29): Gäste werfen Visitenkarten dann zu
			# denselben Zielen wie der Server (Enemies.can_turn, Review PR #68)
			if f & EnemyTypes.F_SWARM:
				extra |= 4
			if f & EnemyTypes.F_RING:
				extra |= 8
		# Stechuhr und Abwerben (REVISION 26): eingefroren, abgeworben
		if e.frozen[i] > game.time:
			extra |= 64
		if e.turned[i] > game.time:
			extra |= 128
		b.put_u16(i)
		b.put_16(roundi(ox))
		b.put_16(roundi(oy))
		b.put_u8(e.kind[i] | (128 if extra != 0 else 0))
		b.put_u8(bits)
		b.put_u8(clampi(roundi(e.lift[i]), 0, 255))
		if bar:
			b.put_u8(clampi(roundi(e.hp[i] / maxf(e.hp_max[i], 0.001) * 255.0), 0, 255))
		if grows:
			b.put_u8(clampi(roundi(e.sprites[i].scale.x * 40.0), 0, 255))
		if code != 0:
			b.put_u8(code)
		if extra != 0:
			b.put_u8(extra)
		count += 1
	_patch_u16(b, count_at, count)
	# Tokens und anderes am Boden im Umkreis; Aktenkoffer auch weiter weg, so weit der Koffer-Pfeil zeigt
	var p := game.pickups
	count_at = b.get_position()
	b.put_u16(0)
	count = 0
	for i in p.high:
		if p.alive[i] == 0:
			continue
		var ox := p.px[i] - center.x
		var oy := p.py[i] - center.y
		if (absf(ox) > REACH.x or absf(oy) > REACH.y) \
				and (not Pickups.holds_chest(p.kind[i]) or ox * ox + oy * oy > ChestPointer.REACH * ChestPointer.REACH):
			continue
		b.put_u16(i)
		b.put_16(roundi(ox))
		b.put_16(roundi(oy))
		b.put_u8(p.kind[i] | (Pickups.size_class(p.value[i]) << 4))
		count += 1
	_patch_u16(b, count_at, count)
	# Bosse: Landeplätze, Bänder, Fallschirme
	var marks: Array = game.bosses.marks
	b.put_u8(mini(marks.size(), 255))
	for k in mini(marks.size(), 255):
		var mark: Array = marks[k]
		b.put_16(roundi(mark[0] - center.x))
		b.put_16(roundi(mark[1] - center.y))
		b.put_u8(clampi(roundi(float(mark[2]) * 100.0), 0, 255))
		b.put_u8(int(mark[3]))
	# Bänder: Zwillinge (Art 0), Fäden der Subagents (Art ab 1)
	var beams := game.bosses.beams()
	b.put_u8(mini(beams.size(), 255))
	for k in mini(beams.size(), 255):
		var beam: Array = beams[k]
		b.put_u16(int(beam[0]))
		b.put_u16(int(beam[1]))
		b.put_u8(int(beam[2]))
	var chutes := game.bosses.chutes()
	b.put_u8(mini(chutes.size(), 255))
	for k in mini(chutes.size(), 255):
		b.put_u16(chutes[k])
	# Endbosse: Flächen (Mitte, Radius, Alter, Vorwarnung, Dauer, Art), Licht (Phase, Restzeit), Investitionsstopp
	# (Figur, Platz der Waffe, Phase, Restzeit)
	var areas: Array = game.bosses.zones
	b.put_u8(mini(areas.size(), 255))
	for k in mini(areas.size(), 255):
		var zone: Array = areas[k]
		b.put_16(roundi(float(zone[0]) - center.x))
		b.put_16(roundi(float(zone[1]) - center.y))
		b.put_u8(clampi(roundi(float(zone[2])), 0, 255))
		b.put_u16(clampi(roundi(float(zone[3]) * 100.0), 0, 65535))
		b.put_u8(clampi(roundi(float(zone[4]) * 100.0), 0, 255))
		b.put_u16(clampi(roundi(float(zone[5]) * 100.0), 0, 65535))
		b.put_u8(int(zone[6]))
	b.put_u8(game.bosses.dark_phase)
	b.put_u16(clampi(roundi(game.bosses.dark_left * 100.0), 0, 65535))
	var freezes: Array = game.bosses.freezes
	b.put_u8(mini(freezes.size(), 255))
	for k in mini(freezes.size(), 255):
		var entry: Array = freezes[k]
		b.put_u8(int(entry[0]))
		b.put_u8(int(entry[2]))
		b.put_u8(int(entry[3]))
		b.put_u16(clampi(roundi(float(entry[4]) * 100.0), 0, 65535))
	# Bosse mit Phasen (Phase, Wechsel), Pflichttermin (Bit 0: Feierabendrunde, Bit 1: gefallen; für die Uhr im Hud) und
	# Kartenregeln (je Regel ihr Zustand mit Länge davor)
	game.bosses.phases.encode(b)
	b.put_u8((1 if game.duty_lap else 0) | (2 if game.duty_down_at >= 0.0 else 0))
	b.put_u8(mini(game.map_rules.size(), 255))
	for k in mini(game.map_rules.size(), 255):
		var blob: PackedByteArray = game.map_rules[k].encode(center)
		b.put_u16(blob.size())
		b.put_data(blob)
	# Cloud-Campus: Orchestratoren und Subagents, Pitches und Abos, der Hyperscaler
	game.bosses.encode_extra(b, center)
	# Finance Bros: Bahnen (Anfang, Winkel, Länge, Breite, Alter, Vorwarnung, Dauer, Art, Besitzer), Meetings
	# (Mitte, Radius, Alter, Vorwarnung, Dauer), Geschosse (Lage, Geschwindigkeit, Art, restliche Flugzeit)
	var hz := game.hazards
	b.put_u8(mini(hz.lanes.size(), 255))
	for k in mini(hz.lanes.size(), 255):
		var lane: Array = hz.lanes[k]
		b.put_16(roundi(float(lane[0]) - center.x))
		b.put_16(roundi(float(lane[1]) - center.y))
		b.put_u8(posmod(roundi(atan2(float(lane[3]), float(lane[2])) / TAU * 256.0), 256))
		b.put_u16(clampi(roundi(float(lane[4])), 0, 65535))
		b.put_u8(clampi(roundi(float(lane[5])), 0, 255))
		b.put_u8(clampi(roundi(float(lane[6]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(lane[7]) * 100.0), 0, 255))
		b.put_u8(clampi(roundi(float(lane[8]) * 100.0), 0, 255))
		b.put_u8(int(lane[9]))
		b.put_16(int(lane[10]))
	b.put_u8(mini(hz.zones.size(), 255))
	for k in mini(hz.zones.size(), 255):
		var zone: Array = hz.zones[k]
		b.put_16(roundi(float(zone[0]) - center.x))
		b.put_16(roundi(float(zone[1]) - center.y))
		b.put_u8(clampi(roundi(float(zone[2])), 0, 255))
		b.put_u16(clampi(roundi(float(zone[3]) * 100.0), 0, 65535))
		b.put_u8(clampi(roundi(float(zone[4]) * 100.0), 0, 255))
		b.put_u16(clampi(roundi(float(zone[5]) * 100.0), 0, 65535))
		b.put_u8(int(zone[6]))
	var shots_at := b.get_position()
	b.put_u8(0)
	var shots := 0
	for i in hz.shot_high:
		if hz.shot_alive[i] == 0 or shots >= 255:
			continue
		var ox := hz.shot_x[i] - center.x
		var oy := hz.shot_y[i] - center.y
		if absf(ox) > REACH.x or absf(oy) > REACH.y:
			continue
		b.put_16(roundi(ox))
		b.put_16(roundi(oy))
		b.put_16(roundi(hz.shot_vx[i]))
		b.put_16(roundi(hz.shot_vy[i]))
		b.put_u8(hz.shot_kind[i])
		b.put_u8(clampi(roundi(hz.shot_life[i] * 50.0), 0, 255))
		shots += 1
	var end := b.get_position()
	b.seek(shots_at)
	b.put_u8(shots)
	b.seek(end)
	# Mitgeschriebenes: Schadenszahlen und Töne
	var hits := game.recorder.hits if game.recorder != null else PackedFloat32Array()
	b.put_u16(hits.size() / 3)
	for k in range(0, hits.size(), 3):
		b.put_16(roundi(hits[k] - center.x))
		b.put_16(roundi(hits[k + 1] - center.y))
		b.put_float(hits[k + 2])
	var sounds: Array = game.recorder.sounds if game.recorder != null else []
	b.put_u8(sounds.size())
	for sound in sounds:
		b.put_u8(sound[0])
		b.put_u8(clampi(roundi(float(sound[1]) * 100.0), 0, 255))
		b.put_8(clampi(roundi(float(sound[2])), -128, 127))
	# Risikomatrix (John): je Figur mit der Waffe Nummer der Bewertung, Zeit bis zum Wechsel, Felder und Ankündigung
	var matrices: Array = []
	for figure in game.players:
		var matrix := figure.inventory.weapon("risikomatrix") as Risikomatrix if figure.inventory != null else null
		if matrix != null:
			matrices.append(matrix)
	b.put_u8(matrices.size())
	for matrix: Risikomatrix in matrices:
		b.put_u8(matrix.holder.index)
		b.put_u32(matrix.shown)
		b.put_u16(clampi(roundi(matrix.timer * 100.0), 0, 65535))
		b.put_u8(matrix.cells.size())
		b.put_data(matrix.cells)
		b.put_u8(matrix.coming.size())
		if not matrix.coming.is_empty():
			b.put_data(matrix.coming)
	_encode_intern(b, game)
	_encode_merge(b, game)
	_encode_rack(b, game)
	_encode_robots(b, game, center)
	_encode_trains(b, game, center)
	_encode_recruiters(b, game)
	_encode_alarms(b, game, center)
	return b.data_array


## Saugroboter (Ben, seit REVISION 25): je Figur mit der Waffe ihre Nummer, die Zahl der Roboter und je Roboter Lage
## (ganze Pixel relativ zur Mitte) und Richtung (ein Byte für den Vollkreis). Die Bahn hängt an Gegnern und Hindernissen
## des Servers, das Abbild rechnet sie darum nicht selbst nach.
static func _encode_robots(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	var fleets: Array = []
	for figure in game.players:
		var robot := figure.inventory.weapon("saugroboter") as Saugroboter if figure.inventory != null else null
		if robot != null:
			fleets.append(robot)
	b.put_u8(fleets.size())
	for robot: Saugroboter in fleets:
		b.put_u8(robot.holder.index)
		b.put_u8(robot.bots)
		for k in robot.bots:
			b.put_16(clampi(roundi(robot.bot_x[k] - center.x), -32768, 32767))
			b.put_16(clampi(roundi(robot.bot_y[k] - center.y), -32768, 32767))
			b.put_u8(posmod(roundi(robot.bot_dir[k] / TAU * 256.0), 256))


static func _decode_robots(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	for n in b.get_u8():
		var index := b.get_u8()
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		var dirs := PackedFloat32Array()
		for k in b.get_u8():
			xs.append(center.x + b.get_16())
			ys.append(center.y + b.get_16())
			dirs.append(b.get_u8() / 256.0 * TAU)
		if index < game.players.size() and game.players[index].inventory != null:
			var robot := game.players[index].inventory.weapon("saugroboter") as Saugroboter
			if robot != null:
				robot.take(xs, ys, dirs)


## Hype-Train (Henno, seit REVISION 25): je Figur mit der Waffe ihre Nummer, die Zahl der Waggons, der Hype als Anteil
## (ein Byte) und die Zeit des Raids (Hundertstel Sekunden, 0xFFFF: keiner), läuft einer, dazu Mitte (ganze Pixel relativ
## zur Mitte) und Richtung (ein Byte) seiner Bahn. Die Lage der Waggons legt das Abbild selbst aus der Spur der Figur an.
static func _encode_trains(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	var trains: Array = []
	for figure in game.players:
		var train := figure.inventory.weapon("hypetrain") as Hypetrain if figure.inventory != null else null
		if train != null:
			trains.append(train)
	b.put_u8(trains.size())
	for train: Hypetrain in trains:
		b.put_u8(train.holder.index)
		b.put_u8(train.wagons)
		b.put_u8(clampi(roundi(train.hype / train.need() * 255.0), 0, 255))
		if train.raid_t < 0.0:
			b.put_u16(0xFFFF)
			continue
		b.put_u16(clampi(roundi(train.raid_t * 100.0), 0, 0xFFFE))
		b.put_16(clampi(roundi(train.raid_at.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(train.raid_at.y - center.y), -32768, 32767))
		b.put_u8(posmod(roundi(train.raid_dir.angle() / TAU * 256.0), 256))


static func _decode_trains(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	for n in b.get_u8():
		var index := b.get_u8()
		var wagons := b.get_u8()
		var hype := b.get_u8() / 255.0
		var raid := b.get_u16()
		var at := Vector2.ZERO
		var dir := Vector2.RIGHT
		var raid_t := -1.0
		if raid != 0xFFFF:
			raid_t = raid / 100.0
			at = Vector2(center.x + b.get_16(), center.y + b.get_16())
			dir = Vector2.from_angle(b.get_u8() / 256.0 * TAU)
		if index < game.players.size() and game.players[index].inventory != null:
			var train := game.players[index].inventory.weapon("hypetrain") as Hypetrain
			if train != null:
				train.take(wagons, hype, raid_t, at, dir)


## Abwerben (Jannik, seit REVISION 27): je Figur mit der Waffe ihre Nummer und wie viele Plätze ihrer Grenze belegt sind.
## Damit wählt das Abbild Kartenziele wie der Server (bei voller Grenze den nächsten, sonst lieber einen, der wechseln kann;
## Review PR #63); die Abgeworbenen selbst kommen mit den Gegnern (Bit 128 im Zusatzbyte).
static func _encode_recruiters(b: StreamPeerBuffer, game: Game) -> void:
	var cards: Array = []
	for figure in game.players:
		var weapon := figure.inventory.weapon("abwerben") as Abwerben if figure.inventory != null else null
		if weapon != null:
			cards.append(weapon)
	b.put_u8(cards.size())
	for weapon: Abwerben in cards:
		b.put_u8(weapon.holder.index)
		b.put_u8(weapon.allies)


static func _decode_recruiters(b: StreamPeerBuffer, game: Game) -> void:
	for n in b.get_u8():
		var index := b.get_u8()
		var held := b.get_u8()
		if index < game.players.size() and game.players[index].inventory != null:
			var weapon := game.players[index].inventory.weapon("abwerben") as Abwerben
			if weapon != null:
				weapon.held = held


## Feueralarm (Greta, seit REVISION 28): je Figur mit der Waffe ihre Nummer, die Zahl der Alarme (u16, läuft über), die
## Vorwarnung (Hundertstel Sekunden, 0: keine), der Ursprung (ganze Pixel relativ zur Mitte), die Ringe (Radius in ganzen
## Pixeln, negativ: wartet noch) und, wenn welche laufen, die Reichweite, dann die Sammelplätze (Lage, Restzeit in
## Hundertstel Sekunden). Der Gast löst nie selbst aus: Zeitpunkt, Ort und Reichweite sind die des Servers, der allein
## trifft, scheucht und heilt.
static func _encode_alarms(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	var alarms: Array = []
	for figure in game.players:
		var alarm := figure.inventory.weapon("feueralarm") as Feueralarm if figure.inventory != null else null
		if alarm != null:
			alarms.append(alarm)
	b.put_u8(alarms.size())
	for alarm: Feueralarm in alarms:
		b.put_u8(alarm.holder.index)
		b.put_u16(alarm.alarms & 0xFFFF)
		b.put_u16(clampi(ceili(alarm.warn_left * 100.0), 0, 65535))
		b.put_16(clampi(roundi(alarm.origin.x - center.x), -32768, 32767))
		b.put_16(clampi(roundi(alarm.origin.y - center.y), -32768, 32767))
		# Rack 42 liegt rund 50.000 Pixel abseits: Was auf der anderen Seite der Tür liegt (Ringe um einen Ursprung, Sammelplätze),
		# passt nicht in 16 Bit und ist von hier aus nicht zu sehen; es bleibt weg, statt verschoben am Rand der Reichweite zu
		# landen (Codex volle Runde 16.12.2026). Aufbau wie vorher, nur weniger Einträge.
		var rings := alarm.rings if _fits(alarm.origin - center) else 0
		b.put_u8(rings)
		for k in rings:
			b.put_16(clampi(roundi(alarm.ring_r[k]), -32768, 32767))
		if rings > 0:
			b.put_u16(clampi(ceili(alarm.reach), 0, 65535))
		var near := PackedInt32Array()
		for k in alarm.rallies:
			if _fits(Vector2(alarm.rally_x[k], alarm.rally_y[k]) - center):
				near.append(k)
		b.put_u8(near.size())
		for k in near:
			b.put_16(roundi(alarm.rally_x[k] - center.x))
			b.put_16(roundi(alarm.rally_y[k] - center.y))
			b.put_u16(clampi(roundi(alarm.rally_left[k] * 100.0), 0, 65535))


## Passt ein Abstand zur Mitte des Spielstands in zwei vorzeichenbehaftete 16-Bit-Zahlen?
static func _fits(off: Vector2) -> bool:
	return absf(off.x) < 32767.0 and absf(off.y) < 32767.0


static func _decode_alarms(b: StreamPeerBuffer, game: Game, center: Vector2) -> void:
	for n in b.get_u8():
		var index := b.get_u8()
		var count := b.get_u16()
		var warn := b.get_u16() / 100.0
		var at := Vector2(center.x + b.get_16(), center.y + b.get_16())
		var radii := PackedFloat32Array()
		for k in b.get_u8():
			radii.append(b.get_16())
		var reach := float(b.get_u16()) if not radii.is_empty() else 0.0
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		var lefts := PackedFloat32Array()
		for k in b.get_u8():
			xs.append(center.x + b.get_16())
			ys.append(center.y + b.get_16())
			lefts.append(b.get_u16() / 100.0)
		if index < game.players.size() and game.players[index].inventory != null:
			var alarm := game.players[index].inventory.weapon("feueralarm") as Feueralarm
			if alarm != null:
				alarm.take(count, warn, at, radii, reach, xs, ys, lefts)


## Der Praktikant draußen (InternSpot, InternRing): Bits (1 wartet noch, 2 „?“ gezeigt, 4 Kreis steht), bei stehendem Kreis die
## Zeit darin (Hundertstel Sekunden) und wer darin steht (Bit je Figur), dann wer schon mitläuft (Nummern in Interns.LIST). Wo er
## sitzt, würfelt das Abbild selbst (gleicher Seed, gleiche Karte, InternSpot.place).
static func _encode_intern(b: StreamPeerBuffer, game: Game) -> void:
	var ring := game.internship.ring if game.internship != null else null
	var bits := 0
	if game.intern_id != "":
		bits |= 1
		if game.intern_revealed:
			bits |= 2
		if ring != null and ring.started:
			bits |= 4
	b.put_u8(bits)
	if bits & 4:
		b.put_u16(clampi(roundi(ring.elapsed * 100.0), 0, 65535))
		b.put_u8(ring.mask)
	var with: Array = game.interns_with.filter(func(id: Variant) -> bool: return Interns.index_of(str(id)) >= 0)
	b.put_u8(mini(with.size(), 255))
	for k in mini(with.size(), 255):
		b.put_u8(Interns.index_of(str(with[k])))


## Der Merge-Request draußen (MergeSpot, MergeFund): Bits (1 liegt noch, 2 „?“ gezeigt) und ein Byte, wer einen gemerkt hat, der
## noch auf ein Paar wartet (Bit je Figur, Player.merges). Wo er liegt, würfelt das Abbild selbst (gleicher Seed, gleiche Karte,
## MergeSpot.place); die Fusion, die er bewirkt, kommt mit der Ausrüstung (KoopServer._gear) und der Ansage.
static func _encode_merge(b: StreamPeerBuffer, game: Game) -> void:
	var bits := 0
	if game.merge_spot != Vector2.INF:
		bits |= 1
		if game.merge_revealed:
			bits |= 2
	b.put_u8(bits)
	var stored := 0
	for figure in game.players:
		if figure.merges > 0:
			stored |= 1 << figure.index
	b.put_u8(stored)


## Rack 42 (RackSpot, Rack42): Bits (1 Tür steht, 2 „?“ gezeigt, 4 drinnen), Abschnitt, Leben als Anteil, Uhr in
## Hundertstel, nächster Schacht, Zeit bis zum Schub und auf der Tür (je in Fünfzigstel) und wer Rechenzeit hat (Bit je Figur).
## Wo die Tür steht, würfelt das Abbild selbst.
static func _encode_rack(b: StreamPeerBuffer, game: Game) -> void:
	var rack := game.rack
	var bits := 0
	if game.rack_spot != Vector2.INF:
		bits |= 1
		if game.rack_revealed:
			bits |= 2
	if rack != null and rack.inside:
		bits |= 4
	# Hinweis an der Tür (Rack42.HINT_*) in den Bits 3 und 4
	if rack != null:
		bits |= rack.hint_now() << 3
	b.put_u8(bits)
	b.put_u8(rack.phase if rack != null else Rack42.Phase.DONE)
	var life := clampf(rack.hp / rack.hp_max, 0.0, 1.0) if rack != null else 0.0
	b.put_u16(roundi(life * 65535.0))
	b.put_u16(clampi(roundi((rack.clock if rack != null else 0.0) * 100.0), 0, 65535))
	b.put_u8(rack.next_shaft if rack != null else 0)
	b.put_u8(clampi(roundi((rack.burst_left if rack != null else 0.0) * 50.0), 0, 255))
	b.put_u8(clampi(roundi((rack.hold if rack != null else 0.0) * 50.0), 0, 255))
	var paced := 0
	for figure in game.players:
		if figure.rack_pace:
			paced |= 1 << figure.index
	b.put_u8(paced)
	b.put_u8(clampi(ceili(rack.linger if rack != null else 0.0), 0, 255))
	# Beginn und Ende der Verteidigung in Spielsekunden (+1, 0 heißt noch nicht), für summary im Abbild
	b.put_u16(clampi(int(rack.started_at) + 1 if rack != null and rack.started_at >= 0.0 else 0, 0, 65535))
	b.put_u16(clampi(int(rack.ended_at) + 1 if rack != null and rack.ended_at >= 0.0 else 0, 0, 65535))


static func _patch_u16(b: StreamPeerBuffer, at: int, value: int) -> void:
	var end := b.get_position()
	b.seek(at)
	b.put_u16(value)
	b.seek(end)


## Laufende Nummer eines Spielstands (gleich nach der Kennung), ohne ihn zu entpacken.
static func tick_of(data: PackedByteArray) -> int:
	return data.decode_u32(1) if data.size() >= 5 else -1


## Übernimmt einen Spielstand ins Abbild. Liefert Zustand, Wahl, eigene Lage samt bestätigter
## Eingabe und die Lagen der Mitspieler.
static func apply(game: Game, data: PackedByteArray, mark: int) -> Dictionary:
	var b := StreamPeerBuffer.new()
	b.data_array = data
	b.get_u8()
	var info := {"tick": b.get_u32()}
	game.time = b.get_float()
	game.level = b.get_u16()
	game.xp = b.get_float()
	game.xp_next = b.get_float()
	game.kills = b.get_u32()
	game.tokens = b.get_float()
	game.token_cache = b.get_float()
	info["state"] = b.get_u8()
	info["chooser"] = b.get_8()
	game.shake = maxf(game.shake, b.get_float())
	var center := Vector2(b.get_float(), b.get_float())
	var boss := b.get_16()
	# Figuren
	var others := {}
	for k in b.get_u8():
		var at := Vector2(b.get_float(), b.get_float())
		var hp := b.get_float()
		var max_hp := b.get_float()
		var bits := b.get_u8()
		var rescue := b.get_u8()
		var ack := b.get_u16()
		if k >= game.players.size():
			continue
		var figure := game.players[k]
		figure.hp = hp
		figure.max_hp = max_hp
		figure.downed = bits & 4 != 0
		figure.rescue = rescue / 255.0 * Game.RESCUE_TIME
		if bits & 8:
			figure.hurt_time = maxf(figure.hurt_time, 0.1)
		if bits & 16:
			figure.heal_time = maxf(figure.heal_time, 0.1)
		figure.safe_time = 0.2 if bits & 32 else 0.0
		figure.choosing = bits & 64 != 0
		figure.away = bits & 128 != 0
		if k == game.me:
			info["own"] = at
			info["ack"] = ack
			info["own_bits"] = bits
		else:
			figure.facing_x = -1.0 if bits & 1 else 1.0
			figure.moving = bits & 2 != 0
			others[k] = at
	info["others"] = others
	# Gegner
	var e := game.enemies
	for k in b.get_u16():
		var slot := b.get_u16()
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var kind := b.get_u8()
		var bits := b.get_u8()
		var lift := float(b.get_u8())
		var share := b.get_u8() / 255.0 if bits & 8 else 1.0
		var size := b.get_u8() / 40.0 if bits & 32 else 0.0
		var code := b.get_u8() if bits & 64 else 0
		var extra := b.get_u8() if kind & 128 else 0
		kind &= 127
		if slot < Enemies.CAP and kind < EnemyTypes.TYPES.size():
			e.replicate(slot, kind, x, y, bits, lift, share, size, mark, code, extra)
	e.replica_prune(mark)
	e.boss_slot = boss if boss >= 0 and e.is_alive(boss) else -1
	# Tokens und anderes am Boden
	var p := game.pickups
	for k in b.get_u16():
		var slot := b.get_u16()
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var code := b.get_u8()
		if slot < Pickups.CAP:
			p.replicate(slot, code & 15, x, y, code >> 4, mark)
	p.replica_prune(mark)
	# Bosse
	var marks: Array = []
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var age := b.get_u8() / 100.0
		marks.append([x, y, age, b.get_u8()])
	game.bosses.marks = marks
	var beams: Array = []
	for k in b.get_u8():
		beams.append([b.get_u16(), b.get_u16(), b.get_u8()])
	game.bosses.replica_beams = beams
	var chutes := PackedInt32Array()
	for k in b.get_u8():
		chutes.append(b.get_u16())
	game.bosses.replica_chutes = chutes
	var areas: Array = []
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var r := float(b.get_u8())
		var age := b.get_u16() / 100.0
		var warn := b.get_u8() / 100.0
		var life := b.get_u16() / 100.0
		areas.append([x, y, r, age, warn, life, b.get_u8(), 0, 0.0, true, 0.0, 0])
	game.bosses.zones = areas
	game.bosses.dark_phase = b.get_u8()
	game.bosses.dark_left = b.get_u16() / 100.0
	var freezes: Array = []
	for k in b.get_u8():
		var who := b.get_u8()
		var place := b.get_u8()
		var step := b.get_u8()
		freezes.append([who, null, place, step, b.get_u16() / 100.0])
	game.bosses.freezes = freezes
	game.bosses.phases.decode(b)
	var duty_bits := b.get_u8()
	game.duty_lap = duty_bits & 1 != 0
	if duty_bits & 2 == 0:
		game.duty_down_at = -1.0
	elif game.duty_down_at < 0.0:
		game.duty_down_at = game.time
	for k in b.get_u8():
		var size := b.get_u16()
		var blob := PackedByteArray()
		if size > 0:
			blob = b.get_data(size)[1]
		if k < game.map_rules.size():
			game.map_rules[k].decode(blob, center)
	game.bosses.decode_extra(b, center)
	# Finance Bros: Bahnen, Meetings, Geschosse
	var lanes: Array = []
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var dir := Vector2.from_angle(b.get_u8() / 256.0 * TAU)
		var length := float(b.get_u16())
		var width := float(b.get_u8())
		var age := b.get_u8() / 100.0
		var warn := b.get_u8() / 100.0
		var active := b.get_u8() / 100.0
		var lane_kind := b.get_u8()
		var owner := b.get_16()
		lanes.append([x, y, dir.x, dir.y, length, width, age, warn, active, lane_kind, owner, 0, 0.0])
	game.hazards.lanes = lanes
	var zones: Array = []
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var r := float(b.get_u8())
		var age := b.get_u16() / 100.0
		var warn := b.get_u8() / 100.0
		var life := b.get_u16() / 100.0
		zones.append([x, y, r, age, warn, life, b.get_u8()])
	game.hazards.zones = zones
	var shots: Array = []
	for k in b.get_u8():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		var vx := float(b.get_16())
		var vy := float(b.get_16())
		var shot_kind := b.get_u8()
		shots.append([shot_kind, x, y, vx, vy, b.get_u8() / 50.0])
	game.hazards.replica_shots(shots)
	# Schadenszahlen und Töne
	for k in b.get_u16():
		var x := center.x + b.get_16()
		var y := center.y + b.get_16()
		game.effects.number(x, y, b.get_float())
	for k in b.get_u8():
		var id := b.get_u8()
		var pitch := b.get_u8() / 100.0
		var volume := float(b.get_8())
		if id < Sfx.NAMES.size():
			Sfx.play(Sfx.NAMES[id], pitch, volume)
	# Risikomatrix: die Bewertung des Servers
	for k in b.get_u8():
		var index := b.get_u8()
		var shown := b.get_u32()
		var left := b.get_u16() / 100.0
		var size := b.get_u8()
		var now: PackedByteArray = b.get_data(size)[1] if size > 0 else PackedByteArray()
		size = b.get_u8()
		var next: PackedByteArray = b.get_data(size)[1] if size > 0 else PackedByteArray()
		if index < game.players.size() and game.players[index].inventory != null:
			var matrix := game.players[index].inventory.weapon("risikomatrix") as Risikomatrix
			if matrix != null:
				matrix.take(shown, now, next, left)
	# Der Praktikant draußen
	var intern_bits := b.get_u8()
	var elapsed := 0.0
	var mask := 0
	if intern_bits & 4:
		elapsed = b.get_u16() / 100.0
		mask = b.get_u8()
	var with: Array = []
	for k in b.get_u8():
		var id := Interns.id_at(b.get_u8())
		if id != "":
			with.append(id)
	if game.internship != null:
		game.internship.replicate(intern_bits & 1 != 0, intern_bits & 2 != 0, intern_bits & 4 != 0, elapsed, mask, with)
	# Der Merge-Request draußen
	var merge_bits := b.get_u8()
	var stored := b.get_u8()
	if game.merge_fund != null:
		game.merge_fund.replicate(merge_bits & 1 != 0, merge_bits & 2 != 0, stored)
	# Rack 42
	var rack_bits := b.get_u8()
	var rack_phase := b.get_u8()
	var rack_life := b.get_u16() / 65535.0
	var rack_clock := b.get_u16() / 100.0
	var rack_shaft := b.get_u8()
	var rack_burst := b.get_u8() / 50.0
	var rack_hold := b.get_u8() / 50.0
	var paced := b.get_u8()
	var rack_linger := float(b.get_u8())
	var rack_from := b.get_u16() - 1.0
	var rack_to := b.get_u16() - 1.0
	for figure in game.players:
		figure.rack_pace = paced & (1 << figure.index) != 0
	if rack_bits & 1 == 0:
		game.rack_spot = Vector2.INF
	game.rack_revealed = rack_bits & 2 != 0
	if game.rack != null:
		game.rack.replicate(rack_phase, rack_bits & 4 != 0, rack_life, rack_clock, rack_shaft, rack_burst, (rack_bits >> 3) & 3,
			rack_linger)
		game.rack.hold = rack_hold
		game.rack.started_at = rack_from
		game.rack.ended_at = rack_to
	# Saugroboter: Lage vom Server
	_decode_robots(b, game, center)
	# Hype-Train: Waggons, Hype, Raid vom Server
	_decode_trains(b, game, center)
	# Abwerben: belegte Plätze vom Server
	_decode_recruiters(b, game)
	# Feueralarm: Vorwarnung, Ringe und Sammelplätze vom Server
	_decode_alarms(b, game, center)
	return info
