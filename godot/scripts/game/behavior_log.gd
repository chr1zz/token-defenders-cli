class_name BehaviorLog
extends RefCounted
## Verhalten einer Figur in einer Runde, für die Rundenstatistik und den Vergleich mit dem Spielermodell: dieselben
## Kennzahlen wie die Videoanalyse (tools/videoanalyse/kennzahlen.py), damit echte Spieler, Bots und YouTube
## vergleichbar sind. Mitgeschrieben wird nur, solange die Runde läuft (Menüs und Pausen fallen weg) und die
## Figur steht (nicht am Boden): 15-mal je Sekunde die Lage, 5-mal je Sekunde die Horde im Bildausschnitt.
## Dazu, wie lange jede Aufstiegswahl dauert (echte Zeit). Geschwindigkeiten über 0,2 s gemessen wie im Video,
## in Einheiten der eigenen Laufgeschwindigkeit. Seit Schema 5 der Rundenstatistik dieselben Kennzahlen auch je Phase
## der Runde (phases: Spielminute 0 bis 3, 3 bis 8, 8 bis 15), das Mittel über alles bleibt metrics().

const RATE := 15.0
const CROWD_EVERY := 3
## Bildausschnitt wie bei der Videoanalyse: 70 % von 640 x 360, ohne Ring um die Figur
const HALF_W := 224.0
const HALF_H := 126.0
const RING := 22.4
const SPAN := 3
## Grenzen der Phasen in Spielsekunden: früh, mittendrin, spät bis 17 Uhr (Überstunden zählen in keine)
const PHASES := [0.0, 180.0, 480.0, 900.0]
## Reihenfolge der Kennzahlen je Phase (phases), wie metrics() sie liefert; Werte der Rundenstatistik (RunLog
## „phasen“), deploy/runden.php und tools/runden.py kennen dieselbe Liste
const KEYS := ["minuten", "steht", "stopps_min", "stopp_median", "stopp_lang", "wechsel_min", "kehrt_min", "kleine_wechsel",
	"halten_median", "kreisen", "gerade_10s", "radius_30s", "naehe", "naehe25", "hin", "seit", "weg", "wahl_median", "wahlen"]

var positions := PackedVector2Array()
## Laufgeschwindigkeit in Pixeln je Sekunde zu jeder Lage (Tempo-Upgrades)
var speeds := PackedFloat32Array()
## Lücken (am Boden; in Menüs und Pausen steht die Spielzeit ohnehin): Index der Lage nach einer Lücke
var breaks := PackedInt32Array()
## Je Messung der Horde: [Index der Lage, Mitte x, Mitte y, 5. und 25. Perzentil des Abstands] in Pixeln
var crowd: Array = []
## Dauer der Aufstiegswahlen in Sekunden und bei welcher Lage jede fertig war
var choices := PackedFloat32Array()
var choice_at := PackedInt32Array()
## Je Grenze in PHASES: die erste Lage ab dieser Spielzeit (−1: noch nicht erreicht)
var phase_at := PackedInt32Array([0, -1, -1, -1])
var _clock := 0.0
var _gap := false
var _choice_started := -1


## Je Schritt der Runde (Game.step) für diese Figur.
func step(game: Game, figure: Player, dt: float) -> void:
	if figure.downed:
		_gap = true
		return
	_clock += dt
	if _clock < 1.0 / RATE:
		return
	_clock -= 1.0 / RATE
	if _gap:
		breaks.append(positions.size())
		_gap = false
	for b in range(1, PHASES.size()):
		if phase_at[b] < 0 and game.time >= PHASES[b]:
			phase_at[b] = positions.size()
	positions.append(figure.position)
	speeds.append(Player.BASE_SPEED * figure.move_mult)
	if positions.size() % CROWD_EVERY == 0:
		_sample_crowd(game, figure)


## Gerade läuft der Autopilot für die Figur (online beim Wählen und im Menü): zählt wie eine Lücke.
func skip() -> void:
	_gap = true


func choice_shown() -> void:
	_choice_started = Time.get_ticks_msec()


func choice_made() -> void:
	if _choice_started >= 0:
		choices.append((Time.get_ticks_msec() - _choice_started) / 1000.0)
		choice_at.append(positions.size())
		_choice_started = -1


func _sample_crowd(game: Game, figure: Player) -> void:
	var p := figure.position
	var e := game.enemies
	var sx := 0.0
	var sy := 0.0
	var sw := 0.0
	var dists := PackedFloat32Array()
	for i in e.query_rect(Rect2(p.x - HALF_W, p.y - HALF_H, 2.0 * HALF_W, 2.0 * HALF_H)):
		if e.flags[i] & EnemyTypes.F_PROP or e.lift[i] > 8.0:
			continue
		var off := Vector2(e.px[i], e.py[i]) - p
		var d := off.length()
		if d < RING:
			continue
		var w := e.radius[i] * e.radius[i]
		sx += off.x * w
		sy += off.y * w
		sw += w
		dists.append(d)
	if dists.is_empty():
		return
	dists.sort()
	var n := dists.size()
	crowd.append([positions.size() - 1, sx / sw, sy / sw, dists[int(0.05 * (n - 1))], dists[int(0.25 * (n - 1))]])


## Die Kennzahlen (Namen wie in kennzahlen.py); leer, wenn weniger als 20 s mitgeschrieben wurden.
func metrics() -> Dictionary:
	var n := positions.size()
	if n < int(20.0 * RATE) + SPAN:
		return {}
	# Geschwindigkeit über SPAN Lagen (0,2 s), relativ zur eigenen Laufgeschwindigkeit; nicht über Lücken hinweg.
	# Heiße Schleifen ohne neue Felder je Lage (am Ende der Runde einmal fürs Ganze und je Phase)
	var gap := PackedByteArray()
	gap.resize(n)
	for b in breaks:
		if b >= 0 and b < n:
			gap[b] = 1
	var vel := PackedVector2Array()
	var rel := PackedFloat32Array()
	var valid := PackedByteArray()
	vel.resize(n)
	rel.resize(n)
	valid.resize(n)
	for k in range(SPAN, n):
		if gap[k] == 1 or gap[k - 1] == 1 or gap[k - 2] == 1:
			continue
		vel[k] = (positions[k] - positions[k - SPAN]) * (RATE / SPAN)
		valid[k] = 1
	# Gleitender Median über drei Messungen je Richtung, wie kennzahlen.py (glatt): von zweien das Mittel
	var raw := vel.duplicate()
	for k in range(SPAN, n):
		if valid[k] == 0:
			continue
		var x := raw[k].x
		var y := raw[k].y
		var before := valid[k - 1] == 1
		var after := k + 1 < n and valid[k + 1] == 1
		if before and after:
			var a := raw[k - 1]
			var c := raw[k + 1]
			x = maxf(minf(a.x, x), minf(maxf(a.x, x), c.x))
			y = maxf(minf(a.y, y), minf(maxf(a.y, y), c.y))
		elif before or after:
			var other := raw[k - 1] if before else raw[k + 1]
			x = (x + other.x) / 2.0
			y = (y + other.y) / 2.0
		vel[k] = Vector2(x, y)
		rel[k] = vel[k].length() / maxf(1.0, speeds[k])
	var counted := 0
	var still := 0
	for k in n:
		if valid[k] == 1:
			counted += 1
			if rel[k] < 0.15:
				still += 1
	if counted < int(20.0 * RATE):
		return {}
	var minutes := counted / RATE / 60.0
	# In Bewegung (über 35 % der Laufgeschwindigkeit) und die Richtung dann
	var moving := PackedByteArray()
	var heading := PackedFloat64Array()
	moving.resize(n)
	heading.resize(n)
	for k in n:
		if valid[k] == 1 and rel[k] > 0.35:
			moving[k] = 1
			heading[k] = vel[k].angle()
	# Stopps
	var stops: Array = []
	var k := 0
	while k < n:
		if valid[k] == 1 and rel[k] < 0.15:
			var j := k
			while j < n and valid[j] == 1 and rel[j] < 0.15:
				j += 1
			stops.append((j - k) / RATE)
			k = j
		else:
			k += 1
	# Gehaltene Abschnitte: Richtung höchstens 25 Grad von der Mitte des Abschnitts, mindestens 3 Lagen
	var segments: Array = []
	k = 0
	while k < n:
		if moving[k] == 0:
			k += 1
			continue
		var sum := Vector2.ZERO
		var j := k
		while j < n and moving[j] == 1:
			var unit := vel[j].normalized()
			var mid := (sum + unit).angle()
			if j > k and absf(angle_difference(mid, heading[j])) > deg_to_rad(25.0):
				break
			sum += unit
			j += 1
		if j - k >= 3:
			segments.append([k, j, sum.angle()])
		k = maxi(j, k + 1)
	var turns := 0
	var reversals := 0
	var small := 0
	var holds := PackedFloat32Array()
	for s in segments:
		holds.append((s[1] - s[0]) / RATE)
	for i in range(1, segments.size()):
		if (segments[i][0] - segments[i - 1][1]) / RATE > 0.5:
			continue
		var d := absf(angle_difference(segments[i - 1][2], segments[i][2]))
		# Ab 30 Grad (wie kennzahlen.py): Der häufigste echte Schritt sind genau 45 Grad
		turns += 1 if d > deg_to_rad(30.0) else 0
		reversals += 1 if d > deg_to_rad(135.0) else 0
		small += 1 if d > deg_to_rad(30.0) and d < deg_to_rad(67.5) else 0
	# Kreisen: 4-s-Fenster (Schritt 1 s) mit aufsummierter Drehung über anderthalb Kreise. Die Drehung je Lage einmal
	# vorab (die Fenster überlappen viermal); summiert wird dasselbe in derselben Reihenfolge, also bitgleich
	var turn := PackedFloat64Array()
	var both := PackedByteArray()
	turn.resize(n)
	both.resize(n)
	for j in range(1, n):
		if moving[j] == 1 and moving[j - 1] == 1:
			turn[j] = angle_difference(heading[j - 1], heading[j])
			both[j] = 1
	var circles := 0
	var windows := 0
	var span4 := int(4.0 * RATE)
	for w in range(1, n - span4, int(RATE)):
		var total := 0.0
		var known := 0
		for j in range(w, w + span4):
			if both[j] == 1:
				total += turn[j]
				known += 1
		if known >= int(0.75 * span4):
			windows += 1
			circles += 1 if absf(total) > 1.5 * PI else 0
	# Geradlinigkeit (10 s) und Aktionsradius (30 s, in Sekunden Laufweg); Schrittlängen einmal vorab (bitgleich)
	var step_len := PackedFloat64Array()
	step_len.resize(n)
	for j in range(1, n):
		step_len[j] = positions[j].distance_to(positions[j - 1])
	var straight := PackedFloat32Array()
	var radius := PackedFloat32Array()
	for spec in [[int(10.0 * RATE), true], [int(30.0 * RATE), false]]:
		var length: int = spec[0]
		for w in range(0, n - length, length / 2):
			if _crosses_gap(breaks, w, w + length):
				continue
			if spec[1]:
				var path := 0.0
				for j in range(w + 1, w + length):
					path += step_len[j]
				if path > 1.0:
					straight.append(positions[w + length - 1].distance_to(positions[w]) / path)
			else:
				var center := Vector2.ZERO
				for j in range(w, w + length):
					center += positions[j]
				center /= length
				var spread := 0.0
				for j in range(w, w + length):
					spread += positions[j].distance_squared_to(center)
				radius.append(sqrt(spread / length) / maxf(1.0, speeds[w]))
	# Horde: Abstände in Sekunden Laufweg, Bewegung zur Horde hin, seitlich, weg
	var near5 := PackedFloat32Array()
	var near25 := PackedFloat32Array()
	var toward := 0
	var side := 0
	var away := 0
	for c in crowd:
		var idx: int = c[0]
		var speed := maxf(1.0, speeds[idx])
		near5.append(c[3] / speed)
		near25.append(c[4] / speed)
		var center := Vector2(c[1], c[2])
		if moving[idx] == 1 and center.length() > 12.8:
			var angle := rad_to_deg(absf(angle_difference(vel[idx].angle(), center.angle())))
			if angle < 60.0:
				toward += 1
			elif angle <= 120.0:
				side += 1
			else:
				away += 1
	var aimed := maxi(1, toward + side + away)
	return {
		"minuten": snappedf(minutes, 0.1),
		"steht": snappedf(float(still) / counted, 0.001),
		"stopps_min": snappedf(stops.size() / minutes, 0.1),
		"stopp_median": snappedf(median(PackedFloat32Array(stops)), 0.01),
		"stopp_lang": snappedf(_long_share(stops), 0.01),
		"wechsel_min": snappedf(turns / minutes, 0.1),
		"kehrt_min": snappedf(reversals / minutes, 0.1),
		"kleine_wechsel": snappedf(float(small) / turns, 0.001) if turns > 0 else -1.0,
		"halten_median": snappedf(median(holds), 0.01),
		"kreisen": snappedf(float(circles) / maxi(1, windows), 0.001),
		"gerade_10s": snappedf(median(straight), 0.001),
		"radius_30s": snappedf(median(radius), 0.01),
		"naehe": snappedf(median(near5), 0.01),
		"naehe25": snappedf(median(near25), 0.01),
		"hin": snappedf(float(toward) / aimed, 0.01),
		"seit": snappedf(float(side) / aimed, 0.01),
		"weg": snappedf(float(away) / aimed, 0.01),
		"wahl_median": snappedf(median(choices), 0.1),
		"wahlen": choices.size(),
	}


## Die Kennzahlen je Phase (PHASES) als Listen in der Reihenfolge von KEYS, leer, wo weniger als 20 s mitgeschrieben
## wurden. Wie metrics() teuer, erst am Ende der Runde.
func phases() -> Array:
	var out: Array = []
	var n := positions.size()
	for b in PHASES.size() - 1:
		var from := phase_at[b]
		var to := phase_at[b + 1] if phase_at[b + 1] >= 0 else n
		var m := _part(from, to).metrics() if from >= 0 and to > from else {}
		out.append([] if m.is_empty() else KEYS.map(func(key: String) -> Variant: return m[key]))
	return out


## Die Lagen from bis vor to als eigenes Protokoll (Lücken, Horde und Aufstiegswahlen darin).
func _part(from: int, to: int) -> BehaviorLog:
	var part := BehaviorLog.new()
	part.positions = positions.slice(from, to)
	part.speeds = speeds.slice(from, to)
	for b in breaks:
		if b > from and b < to:
			part.breaks.append(b - from)
	for c in crowd:
		var at: int = c[0]
		if at >= from and at < to:
			part.crowd.append([at - from, c[1], c[2], c[3], c[4]])
	# Eine Wahl nach der letzten Lage gehört noch zum letzten Abschnitt
	var last := to + 1 if to >= positions.size() else to
	for k in mini(choices.size(), choice_at.size()):
		if choice_at[k] >= from and choice_at[k] < last:
			part.choices.append(choices[k])
	return part


static func _crosses_gap(gaps: PackedInt32Array, from: int, to: int) -> bool:
	for b in gaps:
		if b > from and b < to:
			return true
	return false


## Median wie numpy (bei gerader Anzahl Mittel der beiden mittleren), −1 ohne Werte; auch für ReactionLog.
static func median(values: PackedFloat32Array) -> float:
	if values.is_empty():
		return -1.0
	var sorted := values.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if sorted.size() % 2 == 1 else (sorted[sorted.size() / 2 - 1] + sorted[sorted.size() / 2]) / 2.0


static func _long_share(stops: Array) -> float:
	var total := 0.0
	var long := 0.0
	for s in stops:
		total += s
		if s >= 2.0:
			long += s
	return long / total if total > 0.0 else 0.0
