class_name SideCenter
extends CenterContainer
## Mitte für die Fenster aus UiTheme.center_panel. Mit Faltzone (iPhone Duo halb geöffnet, ScreenRegions) rücken schmale
## Fenster wie Aufstieg, Koffer und Turbo in eine Hälfte und werden höchstens so breit wie sie (ihre Texte brechen um);
## breite wie Pause und Ende bleiben mittig, ihre Knöpfe liegen ohnehin seitlich. Ohne Faltzone genau wie vorher.

## Bis zu dieser Breite gilt ein Fenster als schmal
const NARROW := 400.0

var width := 0.0
var panel: Control


func _ready() -> void:
	ScreenRegions.watch(get_parent() as Control, _fit)


func _fit() -> void:
	var parent := get_parent() as Control
	offset_left = 0.0
	offset_right = 0.0
	panel.custom_minimum_size.x = width
	var fold := ScreenRegions.fold_in(parent)
	if not fold.has_area() or width > NARROW:
		return
	var side := ScreenRegions.side(Rect2(Vector2.ZERO, parent.size), fold)
	offset_left = side.position.x
	offset_right = side.end.x - parent.size.x
	panel.custom_minimum_size.x = minf(width, side.size.x - 8.0)
