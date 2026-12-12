class_name Namensschild
extends Weapon
## Namensschild am Lanyard (Leonie, Werkstudentin): ein Bumerang. Das Schild fliegt hinaus und wird dabei gleichmäßig
## langsamer, kehrt nach seiner Flugzeit (duration) um und kommt zu Leonie zurück, auch wenn sie inzwischen woanders steht
## (es fliegt immer auf sie zu und holt sie ein). Es trifft auf beiden Wegen, je Weg jeden Finance Bro höchstens einmal:
## Jedes Schild merkt sich, wen es auf diesem Weg getroffen hat (Platz und Enemies.serial, damit ein neu belegter Platz
## wieder zählt), und vergisst es an der Wende. Mehrere Schilder fliegen kurz nacheinander in einem schmalen Fächer.
## Reichweite: Abwurftempo mal Flugzeit durch zwei (reach), Stufen und Gegenstände wirken wie sonst: mehr Schilder
## (Zweiter Monitor), Schaden (Admin-Rechte), Abklingzeit (Tastatur), Fläche (RAM-Upgrade: größere Schilder), Wirkdauer
## (Uptime: länger in der Luft, also weiter).
##
## Zielrichtung, damit es am Handy ohne Zielen trifft: zur dichtesten Gruppe in Reichweite (Weapon.crowd_direction,
## nähere zählen etwas mehr), etwas über die Reichweite hinaus, weil die Horde während des Flugs herankommt; ist niemand
## da, in Laufrichtung. Laufrichtung allein taugt am Touch nicht (wer vor der Horde wegläuft, wirft ins Leere), der nächste
## Gegner allein ist oft ein Nachzügler am Rand, und ein Bumerang lohnt sich dort, wo viele auf einer Linie stehen. Die
## Richtung steht beim Abwurf fest, man sieht also, wohin es fliegt.
##
## Mit Uptime wird daraus der Generalschlüssel: ein ganzer Schlüsselbund, alle Schlüssel auf einmal in einem weiten
## Fächer (FAN) um die Richtung der Gruppe, jeder ein eigener Bumerang.
##
## Online-Koop: Gäste rechnen die Schilder nur fürs Auge mit (Enemies.hit trifft dort nicht), mit denselben Regeln. Die
## Waffe zieht keinen Zufall aus game.rng (Richtung aus der Lage der Gegner, Fächer fest), nur Leonies Sprüche (_chat).

const BASE := {"damage": 10.0, "cooldown": 1.6, "amount": 1, "speed": 1.0, "duration": 0.7, "area": 1.0, "knock": 10.0}
const UPGRADES := [{"amount": 1}, {"damage": 4.0}, {"speed": 0.15, "duration": 0.1}, {"amount": 1},
	{"damage": 4.0, "cooldown": -0.2}, {"area": 0.25, "speed": 0.1}, {"amount": 1, "damage": 4.0}]
const EVOLVED := {"damage": 22.0, "cooldown": 1.3, "amount": 6, "speed": 1.25, "duration": 0.85, "area": 1.3, "knock": 12.0}
## Einzahl und Mehrzahl auf Deutsch, Englisch, Spanisch und Chinesisch
const WORDS := ["Namensschild", "Namensschilder", "badge", "badges", "acreditación", "acreditaciones", "张工牌", "张工牌", "crachá", "crachás", "名札", "名札"]
## Abwurftempo in Pixeln je Sekunde (mal Tempo); bis zur Wende bremst es gleichmäßig, die Reichweite ist also Tempo mal
## Flugzeit durch zwei (Stufe 1: 140 Pixel; so weit flog es bei 30 Schritten je Sekunde auch, solange der Hinweg noch
## schrittweise gerechnet war, mit 420)
const SPEED := 400.0
## Trefferradius in Pixeln (mal Fläche)
const RADIUS := 8.0
## Zurück beschleunigt es so, wie es hinaus gebremst hat, bis höchstens so viel schneller als beim Abwurf (holt Leonie
## auch ein, wenn sie wegläuft: Figuren laufen rund 80 bis 130 Pixel je Sekunde)
const RETURN := 1.3
## Gefangen, sobald es so nahe bei der Figur ist
const CATCH := 9.0
## Spätestens nach so vielen Flugzeiten verschwindet ein Schild (falls es die Figur nie erreicht)
const MAX_FLIGHTS := 6.0
## Zeit zwischen zwei Schildern einer Salve und Abstand ihrer Richtungen (Bogenmaß, abwechselnd links und rechts)
const GAP := 0.12
const SPREAD := 0.22
## Generalschlüssel: Breite des Fächers (Bogenmaß, rund 140 Grad), alle Schlüssel auf einmal
const FAN := 2.4
## Sperrzeit je Treffer (Enemies.hit): kurz, das Gedächtnis je Schild sorgt für „einmal je Weg“
const LOCK := 0.05
## Drehung im Flug (Bogenmaß je Sekunde)
const SPIN := 10.0
## Zielen: so viel weiter als die Reichweite sieht es nach Gegnern, nähere zählen bis zu so viel mehr
const LOOK := 1.5
const NEAR := 1.0
## Was Leonie ab und zu sagt
const LINES := ["Ich bin nur die Werkstudentin.", "Zählt das als Praxiserfahrung?", "Kommt das in mein Zeugnis?",
	"Mein Ausweis kommt überall rein."]


## Ein Schild (entwickelt ein Schlüssel) im Flug.
class Badge:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	## Richtung des Wurfs (der Hinweg ist eine Gerade)
	var dir := Vector2.RIGHT
	## Abwurftempo und Flugzeit bis zur Wende (beim Abwurf festgelegt)
	var top := 0.0
	var out := 0.0
	var age := 0.0
	## Auf dem Rückweg?
	var back := false
	var spin := 0.0
	var turn := 1.0
	## Wen es auf diesem Weg schon getroffen hat (Schlüssel aus Platz und Enemies.serial)
	var hits := {}


var badges: Array = []
## Salve: noch zu werfende Schilder, ihre Nummer, Zeit bis zum nächsten und die Richtung der Salve
var burst := 0
var burst_index := 0
var gap := 0.0
var aim := Vector2.RIGHT
var talk := 25.0


func get_base() -> Dictionary:
	return BASE


func get_upgrades() -> Array:
	return UPGRADES


func get_evolved() -> Dictionary:
	return EVOLVED


static func describe(next_level: int) -> String:
	return Weapon.describe_delta(UPGRADES[next_level - 2], WORDS)


## Wie weit ein Schild fliegt, bevor es umkehrt (Pixel).
func reach() -> float:
	return SPEED * speed() * maxf(0.1, duration()) * 0.5


## Richtung der Salve nach Schild k: das erste geradeaus, dann abwechselnd rechts und links daneben.
static func offset(k: int) -> float:
	var step := (k + 1) / 2
	return SPREAD * step * (1.0 if k % 2 == 1 else -1.0)


func update(dt: float) -> void:
	timer -= dt
	if timer <= 0.0 and burst == 0:
		timer = cooldown()
		aim = _aim()
		if evolved:
			_fan()
		else:
			burst = amount()
			burst_index = 0
			gap = 0.0
	if burst > 0:
		gap -= dt
		while burst > 0 and gap <= 0.0:
			_throw(aim.rotated(offset(burst_index)))
			Sfx.play("throw", 1.25)
			burst_index += 1
			burst -= 1
			gap += GAP
	_fly(dt)
	_chat(dt)
	queue_redraw()


## Zur dichtesten Gruppe, sonst in Laufrichtung.
func _aim() -> Vector2:
	var toward := crowd_direction(reach() * LOOK, NEAR)
	if toward == Vector2.ZERO:
		toward = holder.facing
	return toward.normalized() if toward.length() > 0.01 else Vector2.RIGHT


## Generalschlüssel: der ganze Bund auf einmal, gleichmäßig über den Fächer.
func _fan() -> void:
	var count := amount()
	for k in count:
		_throw(aim.rotated(FAN * ((k + 0.5) / count - 0.5)))
	Sfx.play("throw", 0.9)


func _throw(direction: Vector2) -> void:
	var badge := Badge.new()
	badge.pos = holder.position
	badge.top = SPEED * speed()
	badge.out = maxf(0.1, duration())
	badge.dir = direction
	badge.vel = direction * badge.top
	badge.turn = 1.0 if direction.x >= 0.0 else -1.0
	badges.append(badge)


## Fliegen, wenden, zurück und fangen; trifft unterwegs. Der Hinweg ist genau gerechnet (gleichmäßig gebremst, Strecke
## top·t − top/out·t²/2): Die Reichweite hängt nicht von der Schrittweite ab (30 Schritte je Sekunde auf dem Server und bei
## den Bots, im Browser je nach Bildrate). Was vom Schritt an der Wende übrig ist, fliegt es schon zurück.
func _fly(dt: float) -> void:
	var home := holder.position
	var radius := RADIUS * area()
	var walls := game.walls
	var walled := walls != null and walls.active()
	var k := 0
	while k < badges.size():
		var badge: Badge = badges[k]
		badge.spin += SPIN * badge.turn * dt
		var rest := dt
		if not badge.back:
			var t0 := badge.age
			var t1 := minf(t0 + dt, badge.out)
			var from := badge.pos
			badge.pos += badge.dir * (badge.top * (t1 - t0) - 0.5 * badge.top / badge.out * (t1 * t1 - t0 * t0))
			badge.vel = badge.dir * badge.top * (1.0 - t1 / badge.out)
			badge.age = t1
			rest = dt - (t1 - t0)
			# Mauern: An einer Wand kehrt es um (Bumerang am Lanyard), von der Wand aus zurück
			var bounced := false
			if walled:
				var stop := walls.shot_stop(from, badge.pos)
				if stop <= 1.0:
					badge.pos = from.lerp(badge.pos, stop) - badge.dir * 0.5
					bounced = true
			_strike(badge, from, radius, home)
			if t1 < badge.out and not bounced:
				k += 1
				continue
			# Wende: Ab hier ist es ein neuer Weg, jeder darf wieder einmal getroffen werden
			badge.back = true
			badge.hits.clear()
			badge.vel = Vector2.ZERO
			if bounced:
				rest = 0.0
		badge.age += rest
		var to := home - badge.pos
		var distance := to.length()
		var pace := minf(badge.top * RETURN, badge.vel.length() + badge.top / badge.out * rest)
		if distance <= CATCH + pace * rest:
			# Gefangen: Das letzte Stück bis zu Leonie trifft noch (wer an ihr klebt, bekommt den Rückweg ab)
			var last := badge.pos
			badge.pos = home
			_strike(badge, last, radius, home)
			badges.remove_at(k)
			continue
		if badge.age > badge.out * MAX_FLIGHTS:
			badges.remove_at(k)
			continue
		badge.vel = to / distance * pace
		var from := badge.pos
		badge.pos += badge.vel * rest
		# Auf dem Rückweg endet es an einer Wand (Leonie wirft das nächste)
		if walled and walls.shot_stop(from, badge.pos) <= 1.0:
			badges.remove_at(k)
			continue
		_strike(badge, from, radius, home)
		k += 1


## Treffer eines Schilds auf seiner Strecke seit dem letzten Schritt (Weapon.swept_hits): jeden, der auf diesem Weg noch
## nicht getroffen ist; Rückstoß weg von Leonie.
func _strike(badge: Badge, from: Vector2, radius: float, home: Vector2) -> void:
	var enemies := game.enemies
	var hit_damage := damage()
	var push := knock()
	for n in swept_hits(from, badge.pos, radius):
		var slot := swept_slots[n]
		var key := (int(enemies.serial[slot]) << 9) | slot
		if badge.hits.has(key):
			continue
		if enemies.hit(slot, hit_damage, source, home.x, home.y, push, LOCK):
			badge.hits[key] = true


## Ab und zu ein Spruch über Leonie. Nur im Spiel selbst: Gäste bekommen den Text über den Spielstand.
func _chat(dt: float) -> void:
	if game.replica:
		return
	talk -= dt
	if talk <= 0.0:
		talk = game.rng.randf_range(35.0, 55.0)
		var words := Lang.t(LINES[game.rng.randi() % LINES.size()])
		game.effects.text(holder.position.x, holder.position.y - 30.0, words, Color(0.75, 0.9, 1.0))


func _draw() -> void:
	if badges.is_empty():
		return
	var rect := Art.item_rect("key" if evolved else "badge")
	var size := 1.0 + (area() - 1.0) * 0.5
	for badge: Badge in badges:
		draw_set_transform(badge.pos, badge.spin, Vector2(size, size))
		draw_texture_rect_region(Art.ITEMS, Rect2(-8, -8, 16, 16), rect)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
