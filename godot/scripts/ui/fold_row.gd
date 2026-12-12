class_name FoldRow
extends HBoxContainer
## Mittige Knopfreihe, die mit Faltzone (iPhone Duo halb geöffnet, ScreenRegions) eine Lücke über der Falte lässt: Ein
## unsichtbarer Abstandhalter zwischen zwei Knöpfen schiebt die einen nach links, die anderen nach rechts, keiner liegt in
## der Falte. Ohne Faltzone (oder wenn keiner hineinragt) wie ein gewöhnliches HBoxContainer mit ALIGNMENT_CENTER.
## Gerechnet wird von der Mitte des nächsten CenterContainer darüber aus (dort steht die Reihe mittig), nicht von der
## eigenen Lage: Die ändert sich mit dem Abstandhalter erst nach dem nächsten Umsortieren, und die Lücke schwänge hin und
## her.

var spacer := Control.new()


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.visible = false
	add_child(spacer)
	pre_sort_children.connect(_fit)


func _ready() -> void:
	if ScreenRegions.main != null:
		ScreenRegions.main.changed.connect(queue_sort)


func _fit() -> void:
	var fold := Rect2()
	if not ScreenRegions.folds.is_empty():
		var view := get_viewport_rect().size
		fold = Rect2(ScreenRegions.folds[0].position * view, ScreenRegions.folds[0].size * view)
	var width := gap_for(fold, _middle())
	if width < 0.0:
		if spacer.visible:
			spacer.visible = false
		return
	# Nur ändern, was sich ändert: Jede Änderung sortiert die Reihe neu, und das riefe dies hier gleich wieder auf
	if spacer.custom_minimum_size.x != width:
		spacer.custom_minimum_size.x = width
	if not spacer.visible:
		spacer.visible = true


## Waagerechte Mitte der Reihe auf dem Bildschirm: die des nächsten CenterContainer darüber, sonst die eigene.
func _middle() -> float:
	var parent := get_parent()
	while parent != null:
		if parent is CenterContainer:
			return (parent as Control).get_global_rect().get_center().x
		parent = parent.get_parent()
	return get_global_rect().get_center().x


## Breite des Abstandhalters für diese Faltzone, wenn die Reihe bei middle mittig steht (beides in Bildschirmpixeln), −1
## ohne. Setzt ihn vor den passenden Knopf. Ein einzelnes Teil (eine Karte im Koffer, Weiter allein) rückt ganz neben die
## Falte, auf die Seite, für die es weniger braucht: der Abstandhalter davor schiebt es nach rechts, dahinter nach links.
func gap_for(fold: Rect2, middle: float) -> float:
	if not fold.has_area():
		return -1.0
	var items: Array[Control] = []
	for child in get_children():
		if child != spacer and child is Control and (child as Control).visible:
			items.append(child)
	if items.size() == 1:
		return _single_gap(items[0], fold, middle)
	if items.size() < 2:
		return -1.0
	var separation := float(get_theme_constant("separation"))
	var total := -separation
	for item in items:
		total += item.get_combined_minimum_size().x + separation
	var starts: Array[float] = []
	var ends: Array[float] = []
	var x := middle - total * 0.5
	for item in items:
		starts.append(x)
		x += item.get_combined_minimum_size().x
		ends.append(x)
		x += separation
	var left := fold.position.x - ScreenRegions.GAP
	var right := fold.end.x + ScreenRegions.GAP
	var hit := false
	for k in items.size():
		hit = hit or (ends[k] > left and starts[k] < right)
	if not hit:
		return -1.0
	# Mit dem Abstandhalter (Breite w, dazu ein Abstand mehr) rückt alles davor um die Hälfte nach links, alles danach
	# nach rechts; gewählt wird die Stelle, die die kleinste Lücke braucht
	var best := INF
	var at := 1
	for k in range(1, items.size()):
		var need := 2.0 * maxf(ends[k - 1] - left, right - starts[k])
		if need < best:
			best = need
			at = k
	var width := ceilf(maxf(0.0, best - separation))
	# Breiter als der Bildschirm wird die Reihe nicht (sie darf über ihr Fenster hinauswachsen, das wächst dann mit)
	var screen := get_viewport_rect().size.x if is_inside_tree() else INF
	if total + width + separation > screen - 16.0:
		return -1.0
	var target := items[at].get_index()
	if spacer.get_index() < target:
		target -= 1
	if spacer.get_index() != target:
		move_child(spacer, target)
	return width


## Ein einzelnes Teil, das in die Falte ragt: so breiter Abstandhalter davor (das Teil rückt nach rechts) oder dahinter
## (nach links), dass es ScreenRegions.GAP neben der Falte steht; −1, wenn es nicht hineinragt oder so nicht ins Bild passt.
func _single_gap(item: Control, fold: Rect2, middle: float) -> float:
	var separation := float(get_theme_constant("separation"))
	var width := item.get_combined_minimum_size().x
	var start := middle - width * 0.5
	var left := fold.position.x - ScreenRegions.GAP
	var right := fold.end.x + ScreenRegions.GAP
	if start + width <= left or start >= right:
		return -1.0
	# Mit dem Abstandhalter (Breite w, dazu ein Abstand) rückt das Teil um (w + Abstand) / 2
	var to_right := ceilf(maxf(0.0, 2.0 * (right - start) - separation))
	var to_left := ceilf(maxf(0.0, 2.0 * (start + width - left) - separation))
	var width_gap := minf(to_right, to_left)
	var screen := get_viewport_rect().size.x if is_inside_tree() else INF
	if width + width_gap + separation > screen - 16.0:
		return -1.0
	var target := item.get_index() if to_right <= to_left else item.get_index() + 1
	if spacer.get_index() < target:
		target -= 1
	if spacer.get_index() != target:
		move_child(spacer, target)
	return width_gap
