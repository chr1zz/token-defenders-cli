class_name TokenCounter
extends HBoxContainer
## Token-Cache oben rechts im Hauptmenü (seit 0.31, Wunsch von chrizz 25.11.2026): was man fürs Upskilling besitzt
## (Profile.balance, entsperrt das Testkonto), Zahl und Bild wie im Hud. Alle GLITTER_EVERY Sekunden pulsiert das Bild,
## ein Schein breitet sich aus und Funken sprühen (glitter); ebenso gleich, wenn seit dem letzten Mal etwas dazukam, auch
## über den Neuaufbau des Titelbilds nach jeder Runde hinweg (_seen). Verborgen (Untermenü, Lobby) glitzert nichts, was
## dazukam, kommt beim nächsten Einblenden.
## Steht rechts neben dem Schriftzug samt Token-Bild, gegenüber von „Alles entsperren“, auch im schmalsten Fenster
## (600 Pixel) bis zehn Millionen (test_title_menu; mehr erreicht niemand: alles auszubauen kostet 15.250, eine Runde
## bringt bis rund 1.000). Dafür ab einer Million kurz („1,2 Mio.“).

const GLITTER_EVERY := 15.0
const GLITTER_TIME := 0.8
const SPARKS := 8
## Bild des Token-Caches (wie im Hud), Funken (halb so groß, in Stufe 2 pixelgenau) und wie weit sie fliegen (Pixel,
## waagrecht; senkrecht die Hälfte, damit sie oben im Bild bleiben)
const ICON := 16.0
const SPARK := 8.0
const SPARK_REACH := Vector2(16.0, 28.0)
const SPARK_FLAT := 0.5
## Der Schein: weicher Kreis in Gold hinter dem Bild; die Funken heller als das Bild selbst, wie Glitzer
const GLOW_COLOR := Color(1.0, 0.85, 0.4)
const GLOW_SIZE := 32.0

var amount: Label
var holder: Control
var icon: TextureRect
var glow: TextureRect
var timer: Timer

## Was die Anzeige zuletzt sichtbar gezeigt hat, je Firma und Testkonto, über ein Titelbild hinaus (main.gd baut es nach
## jeder Runde neu auf). Verborgen bleibt der alte Stand stehen, bis sie wieder zu sehen ist.
static var _seen := {}


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	amount = UiTheme.label("", 13, UiTheme.INK, true, 4)
	amount.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(amount)
	holder = Control.new()
	holder.custom_minimum_size = Vector2(ICON, ICON)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	# Der Schein: ein weicher Kreis, hell dazugemischt, wächst und verblasst
	glow = Glitter.glow(GLOW_COLOR, Vector2(GLOW_SIZE, GLOW_SIZE), Vector2(ICON, ICON) / 2.0, int(GLOW_SIZE))
	glow.modulate.a = 0.0
	holder.add_child(glow)
	icon = _picture(Art.icon("cache"))
	holder.add_child(icon)
	timer = Timer.new()
	timer.wait_time = GLITTER_EVERY
	timer.autostart = true
	timer.timeout.connect(glitter)
	add_child(timer)
	visibility_changed.connect(_settle)
	refresh()


func _picture(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.size = Vector2(ICON, ICON)
	rect.pivot_offset = Vector2(ICON, ICON) / 2.0
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Stand neu zeigen; kam seit dem letzten Blick etwas dazu (etwa nach einer Runde), glitzert es gleich. Verglichen wird erst
## am Ende des Bilds: Ein neues Titelbild wählt seine Ansicht erst nach dem Aufbau, in der Lobby bleibt die Anzeige verborgen.
func refresh() -> void:
	amount.text = text_for(Profile.balance())
	_settle.call_deferred()


## Nur sichtbar: mit dem zuletzt gezeigten Stand vergleichen, bei Zuwachs glitzern, dann den neuen merken.
func _settle() -> void:
	if not is_visible_in_tree():
		return
	var value := Profile.balance()
	var key := "%d/%s" % [Companies.active(), Unlocks.all_open()]
	if _seen.has(key) and value > int(_seen[key]):
		glitter()
	_seen[key] = value


## Genau bis 999.999, darüber kurz wie die Tokens im Hud: „1,2 Mio.“ bzw. „1.2M“.
static func text_for(value: int) -> String:
	if value < 1000000:
		return Fmt.integer(value)
	return Fmt.tokens(value / 1000.0)


func glitter() -> void:
	if not is_visible_in_tree():
		return
	var pulse := create_tween()
	pulse.tween_property(icon, "scale", Vector2(1.35, 1.35), GLITTER_TIME * 0.25).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(icon, "scale", Vector2.ONE, GLITTER_TIME * 0.45).set_trans(Tween.TRANS_SINE)
	glow.scale = Vector2(0.6, 0.6)
	glow.modulate.a = 1.0
	var shine := create_tween().set_parallel()
	shine.tween_property(glow, "scale", Vector2(1.8, 1.8), GLITTER_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	shine.tween_property(glow, "modulate:a", 0.0, GLITTER_TIME).set_ease(Tween.EASE_IN)
	amount.modulate = UiTheme.GOLD
	create_tween().tween_property(amount, "modulate", Color.WHITE, GLITTER_TIME)
	Glitter.sparks(holder, Vector2(ICON, ICON) / 2.0, SPARKS, SPARK, SPARK_REACH, SPARK_FLAT, GLITTER_TIME)
