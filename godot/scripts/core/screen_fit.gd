class_name ScreenFit
## Ganzzahlige Vergrößerung der Pixelgrafik: die größte Stufe, bei der noch mindestens 320 Pixel
## Spielwelt in die Höhe und 600 in die Breite passen. So bleiben alle Pixel gleich groß, die Sicht etwa gleich weit
## und die Fenster passen auf den Schirm. Zusammen mit Streckmodus canvas_items und Seitenverhältnis expand: Die
## Grundgröße ist das Fenster selbst, die Stufe kommt als content_scale_factor dazu. So bleibt die Vergrößerung auch
## bei ungeraden Fenstergrößen genau ganzzahlig, und nach jeder Größenänderung füllt das Bild das Fenster. (Bis
## 0.17.3 war die Grundgröße Fenster durch Stufe bei Godots ganzzahliger Skalierung: Nach einer Größenänderung im
## Browser zeichnete Godot dann nur noch in der alten Größe, ringsum blieb es schwarz.)

const MIN_HEIGHT := 320.0
## Pause und Titelbild brauchen 600 Pixel Breite; schmaler (Handy hochkant) heißt kleinere Stufe, und auf Touchgeräten
## zeigt die Seite den Hinweis, das Gerät zu drehen (portrait_touch)
const MIN_WIDTH := 600.0
## So breit bleibt die sichere Fläche mindestens (Spielpixel): Upskilling ist 614 breit, Pause und Ende 600. Beim iPhone Duo
## außen ist der sichere Rand quer 84 von 678 Spielpixeln breit (Kamera-Aussparung links, Simulator 22.10.2026); dann rückt
## die Fläche ein Stück unter den Rand, und das Hud weicht der Kamera dort gezielt aus (ScreenRegions.camera_shift).
const SAFE_MIN_WIDTH := 616.0
## Für Werkzeuge und Tests: sichere Ränder wie auf einem Gerät (Spielpixel: links, oben, rechts, unten), sonst null
static var simulated_margins := Vector4.ZERO
## Für Tests und Fotos: so tun, als liefe das Spiel auf dem iPhone (world_zoom)
static var simulated_ios := false
## Für Tests: so tun, als wäre das iOS-Gerät ein iPad (seit 0.33 eigene Fassung, kein Zoom wie auf dem iPhone)
static var simulated_ipad := false


static func attach(window: Window) -> void:
	window.size_changed.connect(apply.bind(window))
	apply(window)


static func scale_for(size: Vector2i) -> int:
	var best := 1
	for step in range(2, 9):
		if size.y / float(step) >= MIN_HEIGHT and size.x / float(step) >= MIN_WIDTH:
			best = step
	return best


## Ränder, die auf Handys frei bleiben müssen (Notch, Dynamic Island, Home-Leiste), in Spielpixeln:
## links, oben, rechts, unten. Auf PC und im Browser null.
static func safe_margins(window: Window) -> Vector4:
	if window == null:
		return Vector4.ZERO
	var view := Vector2(window.size) / maxf(window.content_scale_factor, 1.0)
	if simulated_margins != Vector4.ZERO:
		return limit_margins(simulated_margins, view)
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var screen := DisplayServer.window_get_size()
	if safe.size.x <= 0 or screen.x <= 0 or window.content_scale_size.x <= 0:
		return Vector4.ZERO
	var scale := float(screen.x) / float(window.content_scale_size.x) * window.content_scale_factor
	return limit_margins(Vector4(safe.position.x, safe.position.y, screen.x - safe.end.x, screen.y - safe.end.y) / scale, view)


## Ränder links und rechts so weit kürzen (anteilig), dass mindestens SAFE_MIN_WIDTH breit bleibt; view in Spielpixeln.
static func limit_margins(margins: Vector4, view: Vector2) -> Vector4:
	var sides := margins.x + margins.z
	var missing := SAFE_MIN_WIDTH - (view.x - sides)
	if missing <= 0.0 or sides <= 0.0:
		return margins
	var cut := minf(missing, sides)
	return Vector4(margins.x - cut * margins.x / sides, margins.y, margins.z - cut * margins.z / sides, margins.w)


## Eine Fläche über das ganze Fenster auf den sicheren Bereich einrücken, auch nach jeder Größenänderung,
## nur auf Mobilgeräten. Die Verbindung zum Fenster hält ein kleiner Knoten unter der Fläche: Er geht mit
## ihr, und mit ihm die Verbindung (eine Lambda aus einer statischen Funktion bliebe am Fenster hängen).
static func keep_safe(control: Control) -> void:
	if OS.has_feature("mobile") or simulated_margins != Vector4.ZERO:
		control.add_child(SafeArea.new())


class SafeArea extends Node:
	func _ready() -> void:
		get_window().size_changed.connect(_fit)
		_fit()

	func _fit() -> void:
		var control := get_parent() as Control
		var margins := ScreenFit.safe_margins(get_window())
		control.offset_left = margins.x
		control.offset_top = margins.y
		control.offset_right = -margins.z
		control.offset_bottom = -margins.w


static func apply(window: Window) -> void:
	var size := Vector2i(maxi(1, window.size.x), maxi(1, window.size.y))
	if window.content_scale_size != size:
		window.content_scale_size = size
	var step := float(scale_for(size))
	if not is_equal_approx(window.content_scale_factor, step):
		window.content_scale_factor = step


## Faktor für Daumenstick und Touch-Knöpfe: Sie sind in pt bemessen (bei 1 pt je Spielpixel, wie nativ auf dem iPhone), nicht
## in Spielpixeln. Ein Spielpixel ist Stufe / Bildschirmskalierung pt groß, je nach Fenster und Pixeldichte 0,5 bis 1,5 pt
## (im Safari mit Leisten auf kleinen iPhones bis 0,5, dann wären Stick und Knöpfe halb so groß; Apple verlangt 44 pt für
## häufig genutzte Knöpfe, Recherche zur iOS-Steuerung vom 20.10.2026). Auf dem PC ohne Touch 1.
static func touch_scale(window: Window) -> float:
	if window == null or not (OS.has_feature("mobile") or coarse_pointer()):
		return 1.0
	var points_per_pixel := window.content_scale_factor / maxf(DisplayServer.screen_get_scale(), 1.0)
	return clampf(1.0 / maxf(points_per_pixel, 0.01), 0.67, 2.0)


## Im Browser mit Finger statt Maus (grober Zeiger).
static func coarse_pointer() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))


## Im Browser auf einem Touchgerät hochkant: Dann zeigt die Seite den Hinweis, es quer zu halten (head_include im
## Export), und eine laufende Runde hält an (Main). Gleiche Bedingung wie in der Seite: grober Zeiger, höher als breit.
static func portrait_touch(window: Window) -> bool:
	if window == null or window.size.y <= window.size.x or not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true))


## Vergrößerung der Spielwelt über der Stufe der Oberfläche: Auf dem iPhone (Wunsch chrizz, 04.11.2026: „ein wenig mehr
## reingezoomt, nur auf iOS“; seit 0.33 nicht auf dem iPad, dessen Schirm groß genug ist) zeichnet die Kamera die Welt eine ganze Stufe größer als Hud und Fenster, also
## (Stufe + 1) / Stufe; ein Weltpixel bleibt so eine ganze Zahl von Bildschirmpixeln (scharf). Überall sonst 1.
static func world_zoom(window: Window) -> float:
	if window == null or not (simulated_ios or OS.get_name() == "iOS") or is_ipad():
		return 1.0
	var step := maxf(window.content_scale_factor, 1.0)
	return (step + 1.0) / step


## Ein iPad (seit 0.33 ist die App für iPhone und iPad gebaut): Modellname „iPad…“ (OS.get_model_name), in Tests simulated_ipad.
static func is_ipad() -> bool:
	return simulated_ipad or (OS.get_name() == "iOS" and OS.get_model_name().begins_with("iPad"))
