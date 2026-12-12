class_name MergeFund
extends Node
## Der Merge-Request einer Runde (Fusions-Fund, docs/konzept-fusions-fund.md; Wunsch von chrizz, 30.11.2026: „fusions sollen
## auch weit weg auf karten sammelbar sein“): ein Fund weit draußen (Game.merge_spot, von MergeSpot gesetzt), der zwei
## Partnerwaffen der Figur verschmilzt, die ihn einsammelt, auch wenn sie noch nicht ausgebaut sind. Game.step ruft update:
## einmal auf REVEAL heran, zeigen Karte und Minimap das „?“, ab POINT zeigt ein Pfeil am Bildrand zu ihm (ChestPointer); eine
## Figur, die bis REACH an ihn herankommt, sammelt ihn ein. Mehr gibt es nicht: kein Kreis, keine Zeit, keine Zusatzgegner
## (Wunsch von chrizz: „wie bei den Praktikanten, ohne Ring“).
##
## Mit Paar (Inventory.available_pair: zwei Waffen in eigenen Plätzen, die zusammen eine Fusion ergeben, ausgebaut oder nicht)
## verschmilzt es sofort; das Paar mit den höchsten Stufen zuerst. Ohne Paar bleibt der Fund bei der Figur gemerkt
## (Player.merges, im Hud ein kleines Zeichen neben den Waffen) und wirkt, sobald ein Paar zusammenkommt: update schaut in
## jedem Spielschritt nach, gleich ob die Waffe aus einem Aufstieg, einem Koffer oder dem Gerät kommt. Wer ihn einsammelt,
## bekommt ihn (im Koop die Figur, die ihn berührt; mehrere zugleich: die erste).
##
## Bild: ein Knoten in Game.under mit Schein am Boden, dem Bild aus dem Atlas der Fundstücke („merge“) und einem „?“
## darüber, nur gezeichnet, solange die Stelle nahe am Bild liegt.
##
## Im Abbild des Online-Koops (Game.replica) rechnet niemand: Das Abbild würfelt die Stelle selbst (MergeSpot.place, gleicher
## Seed, gleiche Karte), der Spielstand sagt nur, ob er noch liegt, ob das „?“ gezeigt wird und wer einen gemerkt hat
## (KoopSnapshot); replicate setzt es ein, replica_frame lässt das Bild laufen. Die Fusion selbst kommt mit der Ausrüstung.

## Ab hier zeigen Karte und Minimap das „?“ und kommt die Ansage; ab hier zeigt der Pfeil am Bildrand zu ihm (wie beim
## Praktikanten, Internship.REVEAL und POINT: bei bis zu 10.000 Pixeln Abstand und höchstens 8 Grad Abweichung der Stelle von
## der Himmelsrichtung des Gerüchts kommt man, wer sie hält, auf rund 1.400 Pixel heran)
const REVEAL := 2500.0
const POINT := 1200.0
## So nahe an ihn heran (Pixel zwischen den Körpermitten) gilt er als eingesammelt: der Sammelradius der Funde am Boden
## (Pizza, Koffer, Pickups.update)
const REACH := 16.0
## Das Bild zeichnet der Knoten nur, solange die Stelle so weit (Pixel) über den Rand des Bildes hinaus liegt
const DRAW_MARGIN := 80.0
## Fusionslila wie die Karte der Fusion (OptionCard.LILA)
const GLOW := Color("#d08cff")

var game: Game
## Das Bild des Fundes am Boden (in Game.under)
var canvas: Node2D
## Spielzeit, zu der er eingesammelt wurde (−1: liegt noch oder keiner), von welcher Figur (−1) und die erste Fusion, die er
## bewirkt hat ("" bis dahin), für Zusammenfassung, Bots und Tests. Maßgeblich nur dort, wo die Runde gerechnet wird (Einzelrunde,
## Koop an einem Gerät, Koop-Server): Im Abbild steht nur taken_at (die Zeit, zu der der Spielstand ihn als weg meldete); wer
## ihn nahm und welche Fusion daraus wurde, überträgt der Spielstand nicht (Befund von Codex: die Zusammenfassung des Abbilds
## kennt es darum nicht). Niemand liest es dort: Die Rundenstatistik und das Ergebnis am Ende kommen online vom Server, und
## RunLog kennt das Feld „merge“ nicht (Game.summary).
var taken_at := -1.0
var taken_by := -1
var fused_id := ""
var fused_at := -1.0
var _clock := 0.0
var _rect := Rect2()


func setup(game_: Game) -> void:
	game = game_
	_rect = Art.item_rect("merge")
	canvas = Node2D.new()
	canvas.draw.connect(_draw_item)
	canvas.visible = false
	game.under.add_child(canvas)


## Jeden Spielschritt (Game.step), nur auf dem Rechner, der rechnet: Nähe, Einsammeln, gemerkte Funde einlösen.
func update(delta: float) -> void:
	_clock += delta
	if game.players.is_empty():
		return
	if game.merge_spot != Vector2.INF:
		# Jede Figur zählt: schon die nächste, die nah genug kommt, zeigt das „?“
		var near := game.nearest_player(game.merge_spot)
		if not game.merge_revealed and near.position.distance_to(game.merge_spot) < REVEAL:
			game.merge_revealed = true
			game.announce(Lang.t("Ein Merge-Request ist nicht mehr weit!"))
		for figure in game.players:
			if not figure.downed and figure.position.distance_to(game.merge_spot) < REACH:
				take(figure)
				break
	redeem()
	_show()


## Im Abbild des Online-Koops (KoopClient.frame): nichts rechnen, das Bild läuft weiter.
func replica_frame(delta: float) -> void:
	_clock += delta
	_show()


## Eine Figur sammelt ihn ein: Er ist weg (für alle), die Figur hat ihn gemerkt. Ohne Paar sagt die Ansage, dass er wartet; mit
## Paar folgt gleich die Fusion (redeem, mit eigener Ansage).
func take(figure: Player) -> void:
	if game.merge_spot == Vector2.INF:
		return
	game.effects.poof(game.merge_spot.x, game.merge_spot.y)
	game.merge_spot = Vector2.INF
	game.merge_revealed = false
	taken_at = game.time
	taken_by = figure.index
	figure.merges += 1
	Sfx.play("pickup", 1.3)
	if figure.inventory.available_pair() == "":
		if game.players.size() > 1:
			game.announce_fmt("%s: Merge-Request eingesammelt. Wirkt, sobald ein Paar da ist.", [figure.label()], true)
		else:
			game.announce(Lang.t("Merge-Request eingesammelt: Wirkt, sobald du ein Paar hast."), true)
	_show()


## Gemerkte Funde einlösen: Hat eine Figur einen und ein Paar (auch eben erst zusammengekommen), verschmilzt es.
func redeem() -> void:
	for figure in game.players:
		if figure.merges <= 0:
			continue
		var id := figure.inventory.available_pair()
		if id == "":
			continue
		figure.merges -= 1
		var fusion := figure.inventory.fuse(id)
		if fusion == null:
			continue
		if fused_id == "":
			fused_id = id
			fused_at = game.time
		game.merge_fused(figure, fusion)


## Im Abbild: was der Server vom Merge-Request weiß (KoopSnapshot.apply): ob er noch liegt, ob das „?“ gezeigt wird und wer
## einen gemerkt hat (Bit je Figur). Liegt er nicht mehr, ist er hier auch weg (der Server hat immer einen, wo er sich je einen
## aufbaut; fand er keine gültige Stelle, ist er von Anfang an „weg“, und taken_at zeigt dann die erste Meldung).
func replicate(lying: bool, revealed: bool, stored: int) -> void:
	if not lying and game.merge_spot != Vector2.INF:
		game.merge_spot = Vector2.INF
		taken_at = game.time
	game.merge_revealed = revealed and lying and game.merge_spot != Vector2.INF
	for figure in game.players:
		figure.merges = 1 if stored & (1 << figure.index) != 0 else 0
	_show()


## Knoten zeigen und neu zeichnen, solange die Stelle nahe am Bild liegt.
func _show() -> void:
	var near := game.merge_spot != Vector2.INF and game.view_rect().grow(DRAW_MARGIN).has_point(game.merge_spot)
	canvas.visible = near
	if near:
		canvas.queue_redraw()


func _draw_item() -> void:
	var at := game.merge_spot
	if at == Vector2.INF:
		return
	var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
	var bob := 1.5 * sin(_clock * 2.4)
	# Schein und Schatten am Boden, dann das Bild, darüber ein sacht wippendes „?“ (wie beim Praktikanten)
	canvas.draw_circle(at + Vector2(0.0, 4.0), 14.0 + 2.0 * pulse, Color(GLOW, 0.12 + 0.1 * pulse))
	canvas.draw_arc(at + Vector2(0.0, 4.0), 15.0 + 3.0 * pulse, 0.0, TAU, 32, Color(GLOW, 0.45), 1.0)
	canvas.draw_circle(at + Vector2(0.0, 8.0), 6.0, Color(0.04, 0.03, 0.08, 0.35))
	canvas.draw_texture_rect_region(Art.ITEMS, Rect2(at + Vector2(-8.0, -8.0 + bob), Vector2(16.0, 16.0)), _rect)
	var mark := at + Vector2(0.0, -22.0 + 1.5 * sin(_clock * 4.0))
	canvas.draw_circle(mark, 6.0, Color(0.1, 0.08, 0.2, 0.85))
	canvas.draw_string(ThemeDB.fallback_font, mark + Vector2(-3.5, 4.5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GLOW)
