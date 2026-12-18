class_name MapRule
extends RefCounted
## Kartenregel als Baustein (Kartenbaum ab Ebene 2, docs/kartenbaum.md): Was ein Model anders macht als die anderen,
## etwa Latenzfelder, die über die Karte ziehen (Cloud-Campus), Hitze beim Stehen (Mining-Halle) oder Ebbe und Flut
## (Steueroase). Eine Karte nennt ihre Regeln unter „rules“ (Maps), Game.build legt sie über make an (Game.map_rules).
## Jede Regel ist eine Unterklasse und überschreibt nur, was sie braucht; die Grundfassung tut nichts.
##
## Haken: update je Schritt (Game.step, nach dem Spawner), replica_frame im Browser beim Online-Koop (KoopClient.frame),
## drag Tempo der Figuren an einer Stelle (Player, auch die Vorausrechnung im Browser), weapon_pace Takt einer Waffe
## (Game.weapon_pace, im Browser KoopClient), spawn_point wo ein Gegner entsteht (Enemies.spawn für jeden, dazu
## Spawner.spawn_point für Stellen, die der Spawner noch prüft), blocks und danger für die Bots (AutoPilot._blocked,
## HumanPilot._danger), draw_ground zeichnet am Boden (Game.rule_layer), encode und decode für den Spielstand
## (KoopSnapshot, je Regel mit Länge davor), clear am Feierabend. Gefahren werden wie alles andere vorher gezeigt und sind
## für die Bots sichtbar (blocks, danger).
##
## In der Feierabendrunde nach dem Pflichttermin ruhen die Regeln (Game.rules_live): Game ruft update nicht, und drag,
## weapon_pace, blocks und danger gelten als neutral, damit nach dem Sieg nichts mehr trifft oder bremst. clear kommt
## davor (Game._begin_lap); in Überstunden laufen sie wieder.
##
## Ränder ohne Ende (Metaverse, WrapRule) halten alles im Abbild nächst der Bildmitte; was eine Regel selbst an Lagen führt,
## verschiebt sie dafür in wrap.
## Ohne Regeln bleibt jeder Haken in Game ungenutzt (Game.map_rules leer), auf Ebene 1 ändert sich also nichts. Gebaut:
## Latenz (LatencyRule, Cloud-Campus), Hitze (HeatRule, Mining-Halle), Ebbe und Flut (TideRule, Steueroase; dazu escape für
## den Autopiloten), im Metaverse Keine Ränder (WrapRule) und Render-Nebel mit Grafikfehlern (GlitchRule), im Handelssaal
## der Marktindex (MarketRule) und die Flut mit achteckigen Pits, in der Singularität die Temperatur mit Halluzinationen
## (TemperatureRule).

## Kennung → Pfad zum Skript der Regel (Unterklasse); die Karten tragen ihre Regeln hier ein, wenn sie gebaut werden.
## Pfade statt preload: Lüde dieses Skript seine Unterklassen vor, hingen sie im Kreis voneinander ab (die Unterklasse
## erbt von hier); make lädt erst, wenn eine Runde die Regel braucht.
const SCRIPTS := {"latenz": "res://scripts/game/latency_rule.gd", "hitze": "res://scripts/game/heat_rule.gd",
	"flut": "res://scripts/game/tide_rule.gd", "raender": "res://scripts/game/wrap_rule.gd",
	"glitch": "res://scripts/game/glitch_rule.gd", "markt": "res://scripts/game/market_rule.gd",
	"temperatur": "res://scripts/game/temperature_rule.gd"}

var game: Game
var id := ""


## Die Regel mit dieser Kennung für eine Runde, null für unbekannte (still: Tests werten jede Fehlermeldung als Fehler).
static func make(rule_id: String, game_: Game) -> MapRule:
	var path := str(SCRIPTS.get(rule_id, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var script: Variant = load(path)
	if not script is GDScript:
		return null
	var rule: MapRule = (script as GDScript).new()
	rule.id = rule_id
	rule.setup(game_)
	return rule


func setup(game_: Game) -> void:
	game = game_


## Je Schritt auf dem Server bzw. an einem Gerät.
func update(_dt: float) -> void:
	pass


## Im Browser beim Online-Koop je Bild: nur fürs Auge weiterlaufen lassen (den Stand bringt decode).
func replica_frame(_dt: float) -> void:
	pass


## Faktor auf das Tempo einer Figur an dieser Stelle (Wasser: halb so schnell).
func drag(_p: Vector2) -> float:
	return 1.0


## Faktor auf den Takt einer Waffe (Latenzfelder: verzögert), 0 legt sie still.
func weapon_pace(_figure: Player, _weapon: Weapon) -> float:
	return 1.0


## Wo ein Gegner entsteht, statt an dieser Stelle (etwa nicht im Wasser). Eine Abbildung auf erlaubte Stellen: Zweimal
## angewandt muss dasselbe herauskommen wie einmal (Spawner.spawn_point und Enemies.spawn rufen sie beide).
func spawn_point(p: Vector2) -> Vector2:
	return p


## Für den Autopiloten: Soll er diese Stelle meiden?
func blocks(_p: Vector2) -> bool:
	return false


## Für den Autopiloten: Wohin raus, wenn blocks an dieser Stelle gilt und es dort ringsum weit so bleibt (etwa der
## Streifen, den die Flut erreicht); Vector2.ZERO, wenn nichts drängt.
func escape(_p: Vector2) -> Vector2:
	return Vector2.ZERO


## Für das Spielermodell: Gefahr an dieser Stelle in at Sekunden, im Maß von HumanPilot._danger (ein Meeting zählt 6).
func danger(_p: Vector2, _at: float) -> float:
	return 0.0


## Am Boden zeichnen (Game.rule_layer, unter Tokens und Figuren); canvas ist die Ebene.
func draw_ground(_canvas: CanvasItem) -> void:
	pass


## Zustand für den Spielstand, Lagen relativ zu center (die Mitte des Spielstands).
func encode(_center: Vector2) -> PackedByteArray:
	return PackedByteArray()


func decode(_data: PackedByteArray, _center: Vector2) -> void:
	pass


## Keine Ränder (WrapRule.apply, je Schritt): eigene Lagen in ihr Abbild nächst center bringen (WrapRule.near), etwa die
## Latenzfelder. period ist die Größe der Welt.
func wrap(_center: Vector2, _period: Vector2) -> void:
	pass


## Feierabend: nichts mehr, was ins Endbild oder in die Überstunden ragt.
func clear() -> void:
	pass


## Die Figuren sind gerade in Rack 42 gegangen (Game.rack_switched): Drinnen ruht die Regel (Game.rules_live, update läuft
## nicht), was sie am Bildschirm zeigt, einmal nachziehen, ohne ihren Zustand zu löschen.
func rack_switched() -> void:
	pass
