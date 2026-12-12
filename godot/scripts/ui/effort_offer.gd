class_name EffortOffer
extends VBoxContainer
## Effort niedrig anbieten, wenn die Runden früh enden (Wunsch von chrizz, 29.10.2026). Befund der Grundmessung
## (docs/balancing.md, „Touch-Neuling“): Neulinge am Handy sehen auf mittel fast nie einen Feierabend, niedrig ist der
## größte Hebel (mit 4 Upskill-Stufen 0 → 15 %), aber keiner der 49 echten Spieler hatte ihn gewählt. Baut auf dem Tipp
## nach drei Niederlagen am Stück auf (seit 0.15, EndPanel._tip): Dessen zweiter Teil („Auf Effort niedrig geht es
## leichter.“) ist jetzt dieses Angebot mit Knöpfen, der erste (Upskilling) bleibt.
##
## Regeln: Gezählt werden frühe Tode in Folge (vor 12 Uhr Spieluhr) auf einem Effort über niedrig; ein Feierabend, ein
## späterer Tod oder eine Runde auf niedrig fangen von vorn an. Das erste Angebot kommt am Touch nach dem zweiten, an
## Tastatur und Gamepad nach dem dritten, jedes weitere (nach „Nein, danke“ oder übergangen) erst nach drei weiteren;
## nach zweimal „Nein, danke“ nie wieder. Nur wenn niedrig offen ist, nicht im Tagesauftrag (fester Effort), nicht
## online (dort wählt der Gastgeber den Effort) und nicht mit Testtasten: Solche Runden lassen den Zähler, wie er ist.
## Bots und Zuschauen kommen nie hierher (Game._finish verbucht mit Autopilot nichts), Messläufe bleiben also gleich.
## „Auf niedrig stellen“ stellt den Effort für die nächste Runde um (Einstellung „effort“, wie die Ortswahl).

## Angenommen (true) oder „Nein, danke“ (false)
signal answered(accepted: bool)

## Früher Tod: vor 12 Uhr Spieluhr, drei Bürostunden nach 9 Uhr (1 Spielsekunde = 32 Bürosekunden, Fmt)
const EARLY := 3.0 * 3600.0 / Fmt.OFFICE_PACE
## Frühe Tode in Folge bis zum ersten Angebot: am Touch nach dem zweiten, an Tastatur und Gamepad nach dem dritten
const FIRST_TOUCH := 2
const FIRST_KEYS := 3
## Jedes weitere Angebot erst nach so vielen weiteren frühen Toden in Folge
const AGAIN := 3
## Nach so vielen „Nein, danke“ nie wieder
const NO_MAX := 2
## Einstellungen: frühe Tode in Folge, wie oft das Angebot im Fenster stand, wie oft „Nein, danke“
const COUNT := "frueh_in_folge"
const SHOWN := "niedrig_angeboten"
const DECLINED := "niedrig_nein"
const NBSP := " "

var text: Label
var row: FoldRow
var yes: Button
var no: Button
## „“ (nicht im Fenster), „gezeigt“, „angenommen“, „abgelehnt“
var state := ""
## Ob ein Druck schon zählt (EndPanel: Schutzzeit nach dem Öffnen)
var guard := Callable()


func _init() -> void:
	add_theme_constant_override("separation", 4)
	text = UiTheme.label("", 13, UiTheme.CYAN)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(text)
	row = FoldRow.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	yes = UiTheme.button(Lang.t("Auf niedrig stellen"))
	yes.pressed.connect(_accept)
	row.add_child(yes)
	no = UiTheme.button(Lang.t("Nein, danke"))
	no.pressed.connect(_decline)
	row.add_child(no)
	visible = false


## Nach dem Ende einer Runde (EndPanel.commit, einmal je Runde): frühe Tode in Folge zählen und sagen, ob das Angebot
## jetzt kommt.
static func after_run(result: Dictionary) -> bool:
	if not counts(result):
		return false
	var early := is_early(result) and Efforts.clean(result.get("effort", Efforts.DEFAULT)) != "niedrig"
	var streak := int(Settings.read(COUNT, 0)) + 1 if early else 0
	Settings.write(COUNT, streak)
	return early and due(streak, str(result.get("input", "")))


## Zählt die Runde für das Angebot? Nicht im Tagesauftrag, nicht online, nicht mit Testtasten.
static func counts(result: Dictionary) -> bool:
	return (result.get("daily", {}) as Dictionary).is_empty() and not bool(result.get("online", false)) \
		and not bool(result.get("cheated", false))


## Niederlage vor 12 Uhr Spieluhr?
static func is_early(result: Dictionary) -> bool:
	return not bool(result.get("won", false)) and float(result.get("time", 0.0)) < EARLY


## Ist das Angebot nach so vielen frühen Toden in Folge fällig (input: Eingabe der Runde, Game._input_kind)?
static func due(streak: int, input: String) -> bool:
	if int(Settings.read(DECLINED, 0)) >= NO_MAX or not Unlocks.effort_open("niedrig"):
		return false
	var need := AGAIN if int(Settings.read(SHOWN, 0)) > 0 else (FIRST_TOUCH if input == "touch" else FIRST_KEYS)
	return streak >= need


## Das Angebot im Fenster zeigen, gemessen am Effort der Runde. Ab jetzt zählen frühe Tode von vorn.
func open(effort_id: String) -> void:
	Settings.write(SHOWN, int(Settings.read(SHOWN, 0)) + 1)
	Settings.write(COUNT, 0)
	state = "gezeigt"
	text.text = offer_text(effort_id)
	text.add_theme_color_override("font_color", UiTheme.CYAN)
	row.visible = true
	visible = true


## Kein Angebot (neues Fenster ohne).
func close() -> void:
	state = ""
	visible = false


## Kurz und ehrlich, mit den Zahlen aus Efforts gegen den Effort der Runde: weniger Finance Bros, weniger Leben und
## Schaden, dafür weniger Token-Cache und keine Bestenliste (Efforts, EndPanel.board_refusal).
static func offer_text(effort_id: String) -> String:
	var now := Efforts.get_effort(effort_id)
	var low := Efforts.get_effort("niedrig")
	return Lang.t("Knapper Tag? Auf Effort niedrig kommen %s weniger Finance Bros, mit %s weniger Leben und %s weniger Schaden. Dafür %s weniger Token-Cache und keine Bestenliste.") % [
		less(low["crowd"], now["crowd"]), less(low["hp"], now["hp"]), less(low["power"], now["power"]),
		less(low["cache"], now["cache"])]


## Um wie viel Prozent weniger, mit geschütztem Leerzeichen vor dem Prozentzeichen wie in Fmt (Englisch und Chinesisch
## ohne): „40 %“, „40%“.
static func less(low: float, now: float) -> String:
	return "%d%s%%" % [roundi(100.0 * (1.0 - low / maxf(now, 0.001))), "" if Lang.point_numbers() else NBSP]


## Für die Rundenstatistik (Nachtrag „urteil“): gezeigt (auch nach „Nein, danke“), angenommen, sonst null.
func tip_value() -> Variant:
	match state:
		"angenommen":
			return "angenommen"
		"gezeigt", "abgelehnt":
			return "gezeigt"
	return null


func _accept() -> void:
	if state != "gezeigt" or (guard.is_valid() and not bool(guard.call())):
		return
	Sfx.play("select")
	Settings.write("effort", "niedrig")
	state = "angenommen"
	text.text = Lang.t("Erledigt: Ab der nächsten Runde gilt Effort niedrig (zurück bei der Ortswahl).")
	text.add_theme_color_override("font_color", UiTheme.GREEN)
	row.visible = false
	answered.emit(true)


func _decline() -> void:
	if state != "gezeigt" or (guard.is_valid() and not bool(guard.call())):
		return
	Sfx.play("select")
	Settings.write(DECLINED, int(Settings.read(DECLINED, 0)) + 1)
	state = "abgelehnt"
	visible = false
	answered.emit(false)
