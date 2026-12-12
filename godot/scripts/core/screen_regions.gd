class_name ScreenRegions
extends Node
## Reservierte Bereiche des Bildschirms (iPhone Duo, iOS 27.1): die Faltzone, die den inneren Bildschirm bei halb
## geöffnetem Gerät teilt (Apple: division), und die Frontkamera in einer Ecke (occlusion). Sie kommen vom iOS-Plugin
## TdScreen (ios/plugins/td_screen), das sie als Umgebungsvariable TOKENDEFENDERS_REGIONEN ablegt; ohne Plugin (Web,
## Desktop, ältere iPhones, Bau mit älterem SDK) gibt es keine, und alles bleibt wie vorher. Gespeichert als Anteile
## des Fensters (0 bis 1), abgefragt in Spielpixeln der Oberfläche. Ein Knoten von main.gd fragt auf iOS vier Mal je
## Sekunde nach und meldet Änderungen über changed; Tests und Werkzeuge setzen Bereiche über set_regions/simulate.

signal changed

const ENV := "TOKENDEFENDERS_REGIONEN"
const POLL := 0.25
## Abstand, den Wichtiges zur Faltzone und zur Kamera hält, in Spielpixeln
const GAP := 4.0
## Faltzone und Kamera für simulate (Fotos, Tests ohne Gerät), in Pixeln des Fensters. Die Kamera wie im Simulator iPhone
## Duo außen quer (22.10.2026, in Punkten mal 3): das Loch (29, 29, 37 × 37) und die Aussparung darum (0, 0, 84 × 82),
## oben links. Die Breite der Faltzone ist geschätzt (der Simulator meldete zugeklappt keine).
const SIM_FOLD := 120.0
## Eine Faltzone liegt in der Mitte: links und rechts davon mindestens dieser Anteil des Fensters (parse). So sehen alle,
## die um sie herum ordnen (FoldRow, LevelUpPanel.fit_cards, SideCenter, Hud), dieselben Faltzonen (Befund von Codex)
const INNER := 0.3
const SIM_CAMERAS: Array[Rect2] = [Rect2(87, 87, 111, 111), Rect2(0, 0, 252, 246)]

## Der Knoten in main.gd (für changed); ohne ihn (Tests ohne Main) bleiben nur die statischen Werte
static var main: ScreenRegions
## Faltzonen und Kameras als Rechtecke in Anteilen des Fensters
static var folds: Array[Rect2] = []
static var cameras: Array[Rect2] = []
static var _raw := ""
var _poll := 0.0


func _ready() -> void:
	main = self
	set_process(OS.has_feature("ios"))
	_read()


func _exit_tree() -> void:
	if main == self:
		main = null


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL
		_read()


func _read() -> void:
	var raw := OS.get_environment(ENV)
	if raw != _raw:
		_raw = raw
		var parsed := parse(raw)
		set_regions(parsed[0], parsed[1])


## Text des Plugins: „B H;d x y b h;o x y b h“ (Fenster, dann je Bereich Art und Rechteck, alles in Pixeln). Ergibt
## [Faltzonen, Kameras] als Anteile des Fensters; Unlesbares fällt weg.
static func parse(raw: String) -> Array:
	var found_folds: Array[Rect2] = []
	var found_cameras: Array[Rect2] = []
	var parts := raw.strip_edges().split(";", false)
	if parts.is_empty():
		return [found_folds, found_cameras]
	var window := parts[0].split_floats(" ", false)
	if window.size() != 2 or window[0] <= 0.0 or window[1] <= 0.0:
		return [found_folds, found_cameras]
	for k in range(1, parts.size()):
		var fields := parts[k].strip_edges().split(" ", false)
		if fields.size() != 5 or not fields[0] in ["d", "o"]:
			continue
		var rect := Rect2(float(fields[1]) / window[0], float(fields[2]) / window[1],
			float(fields[3]) / window[0], float(fields[4]) / window[1])
		rect = rect.intersection(Rect2(0.0, 0.0, 1.0, 1.0))
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		# Eine Faltzone teilt das Bild in der Mitte (iPhone Duo), mit Platz auf beiden Seiten. Ein Streifen am Rand ist
		# keine (Fund von chrizz, 30.11.2026, normales iPhone quer: Das Plugin meldet den Streifen um Kamera und Dynamic
		# Island als „d“, weil er fast die ganze Höhe hat; die Aufstiegskarten fielen daneben auf null Breite zusammen).
		# Den Streifen hält schon der sichere Bereich frei (ScreenFit), er fällt weg; ebenso ein Band über die ganze Breite.
		if fields[0] == "d" and (rect.position.x < INNER or rect.end.x > 1.0 - INNER):
			continue
		(found_folds if fields[0] == "d" else found_cameras).append(rect)
	return [found_folds, found_cameras]


static func set_regions(new_folds: Array[Rect2], new_cameras: Array[Rect2]) -> void:
	if new_folds == folds and new_cameras == cameras:
		return
	folds = new_folds
	cameras = new_cameras
	if main != null:
		main.changed.emit()


## Wie ein iPhone Duo quer: Kamera oben links, mit fold dazu die senkrechte Faltzone in der Mitte (halb geöffnet). Mit Größe
## null alles weg.
static func simulate(window: Vector2i, fold := true) -> void:
	if window.x <= 0:
		set_regions([], [])
		return
	var size := Vector2(window)
	var found_folds: Array[Rect2] = []
	if fold:
		found_folds.append(Rect2((size.x - SIM_FOLD) * 0.5 / size.x, 0.0, SIM_FOLD / size.x, 1.0))
	var found_cameras: Array[Rect2] = []
	for camera in SIM_CAMERAS:
		found_cameras.append(Rect2(camera.position / size, camera.size / size))
	set_regions(found_folds, found_cameras)


static func active() -> bool:
	return not folds.is_empty() or not cameras.is_empty()


## Ruft callback bei jeder Änderung der Bereiche und jeder Größenänderung von control auf (und einmal gleich). Die
## Verbindungen hängen an control und gehen mit ihm.
static func watch(control: Control, callback: Callable) -> void:
	if main != null:
		main.changed.connect(callback)
	control.resized.connect(callback)
	callback.call()


## Faltzone im Koordinatensystem von control (Spielpixel), leer, wenn keine. Bei mehreren die erste.
static func fold_in(control: Control) -> Rect2:
	if folds.is_empty() or not control.is_inside_tree():
		return Rect2()
	return _local(folds[0], control)


static func cameras_in(control: Control) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if control.is_inside_tree():
		for rect in cameras:
			out.append(_local(rect, control))
	return out


static func _local(rect: Rect2, control: Control) -> Rect2:
	var view := control.get_viewport_rect().size
	return Rect2(rect.position * view - control.get_global_rect().position, rect.size * view)


## Platz für ein Fenster in control (lokal): ohne Faltzone die ganze Fläche, sonst die Hälfte links der Falte (die rechte,
## wenn sie breiter ist), mit Abstand GAP zur Falte.
static func side_in(control: Control) -> Rect2:
	return side(Rect2(Vector2.ZERO, control.size), fold_in(control))


static func side(area: Rect2, fold: Rect2) -> Rect2:
	if not fold.has_area():
		return area
	var left := Rect2(area.position, Vector2(maxf(0.0, fold.position.x - GAP - area.position.x), area.size.y))
	var right_x := fold.end.x + GAP
	var right := Rect2(right_x, area.position.y, maxf(0.0, area.end.x - right_x), area.size.y)
	return right if right.size.x > left.size.x else left


## Waagerechte Lage für ein Element der Breite width, das sonst bei x stünde: Ragt es in die Faltzone, rückt es knapp
## daneben, auf die Seite, auf der seine Mitte liegt (genau mittig nach links), sonst bleibt es. limit ist die Breite der
## Fläche. Für Uhr, Hinweis und Boss-Balken („beim Falten nur wenig verschieben“).
static func dodge_x(x: float, width: float, fold: Rect2, limit: float) -> float:
	if not fold.has_area():
		return x
	var left := fold.position.x - GAP
	var right := fold.end.x + GAP
	if x + width <= left or x >= right:
		return x
	var go_left := x + width * 0.5 <= fold.get_center().x
	if go_left and left - width >= 0.0:
		return left - width
	if right + width <= limit:
		return right
	return maxf(0.0, left - width)


## Verschiebung, mit der ein Rechteck (lokal) aus allen Kameras herauskommt: waagerecht zur Mitte hin (Ecken oben und
## unten bleiben in ihrer Zeile). Ohne Überschneidung null.
static func camera_shift(rect: Rect2, cameras_local: Array[Rect2], limit: float) -> float:
	var shift := 0.0
	for camera in cameras_local:
		var moved := Rect2(rect.position + Vector2(shift, 0.0), rect.size).grow(GAP)
		if not moved.intersects(camera):
			continue
		if camera.get_center().x > limit * 0.5:
			shift += camera.position.x - moved.end.x
		else:
			shift += camera.end.x - moved.position.x
	return shift
