class_name MarketFoes
extends RefCounted
## Die eigenen Gegner des Handelssaals (Kartenbaum, Ebene 3; docs/konzept-handelssaal.md). Beide sind gewöhnliche Gegner
## ohne Zustand in Bosses; alles Nötige steht in den Feldern von Enemies.
##
## Daytrader (Nachschub ab 9:24 über Maps „mix“, Gruppen über das Ereignis „daytrader“): läuft geradewegs heran, sein Tempo
## folgt dem gemeinsamen Marktindex (MarketRule.trader_pace, in Enemies.update), stärker als bei allen anderen.
##
## Algo-Bot (Ereignis „algo“, vor 12 Uhr einzeln, danach in Gruppen): fährt nur auf den Linien eines Rasters von GRID
## Pixeln, waagerecht oder senkrecht (Style.GRID; die Richtung steht in Enemies.ax/ay). An jeder Kreuzung biegt er zur
## nächsten Figur ab, wenn sie quer weiter weg ist als voraus, und kehrt um, wenn er an ihr vorbei ist. Steht vor ihm ein
## Hindernis, kehrt er um und biegt an der nächsten Kreuzung ab (Enemies.turn = 1). Sehr schnell und gerade, wenig
## Leben: vorhersehbar, aber gefährlich in der Masse. Die Bots brauchen nichts Eigenes, er ist ein Gegner wie andere.

## Abstand der Rasterlinien (Pixel), so weit voraus prüft er Hindernisse, so stark zieht es ihn auf die Linie zurück
const GRID := 64.0
const LOOK := 14.0
const SNAP := 6.0
## Quer weiter weg als so viel: an der Kreuzung abbiegen, auch wenn die Figur voraus noch weiter weg ist (sonst führe er
## eine ganze Zeile an ihr vorbei)
const TURN_SIDE := 48.0
## Abstand der Algo-Bots einer Gruppe beim Erscheinen (hintereinander auf derselben Linie)
const TRAIN_GAP := 22.0


## Algo-Bot: Geschwindigkeit für diesen Schritt (Enemies.update, Style.GRID). ox, oy: Weg zur nächsten Figur, sp: Tempo.
static func grid_step(e: Enemies, i: int, ox: float, oy: float, sp: float, dt: float) -> Vector2:
	var x := e.px[i]
	var y := e.py[i]
	var hx := e.ax[i]
	var hy := e.ay[i]
	if hx == 0.0 and hy == 0.0:
		# Neu (oder neu aufgestellt): auf der Achse mit dem größeren Abstand los
		if absf(ox) >= absf(oy):
			hx = 1.0 if ox >= 0.0 else -1.0
		else:
			hy = 1.0 if oy >= 0.0 else -1.0
		e.turn[i] = 0
	var step := sp * dt
	var crossing := false
	if hx != 0.0:
		crossing = floorf(x / GRID) != floorf((x + hx * step) / GRID)
	else:
		crossing = floorf(y / GRID) != floorf((y + hy * step) / GRID)
	var obstacles := e.game.obstacles
	if obstacles.active() and obstacles.blocked(x + hx * (LOOK + e.radius[i]), y + hy * (LOOK + e.radius[i]), e.radius[i]):
		# Vor einem Hindernis: umkehren, an der nächsten Kreuzung abbiegen
		hx = -hx
		hy = -hy
		e.turn[i] = 1
	elif crossing:
		var along := ox * hx + oy * hy
		var side := oy if hx != 0.0 else ox
		if e.turn[i] == 1 or absf(side) > maxf(absf(along), TURN_SIDE) or (along < 0.0 and absf(side) > GRID * 0.5):
			# Abbiegen zur Figur (nach einem Hindernis auch, wenn sie genau voraus liegt)
			var sign := 1.0 if side >= 0.0 else -1.0
			if hx != 0.0:
				hy = sign
				hx = 0.0
			else:
				hx = sign
				hy = 0.0
			e.turn[i] = 0
		elif along < 0.0:
			# Vorbei: umkehren
			hx = -hx
			hy = -hy
	e.ax[i] = hx
	e.ay[i] = hy
	# Auf die Linie quer zur Fahrtrichtung zurückziehen (nach Abbiegen, Gedränge, Rückstoß)
	if hx != 0.0:
		var line := roundf(y / GRID) * GRID
		return Vector2(hx * sp, clampf((line - y) * SNAP, -sp * 0.6, sp * 0.6))
	var column := roundf(x / GRID) * GRID
	return Vector2(clampf((column - x) * SNAP, -sp * 0.6, sp * 0.6), hy * sp)
