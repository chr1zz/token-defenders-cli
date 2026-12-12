class_name KoopHost
extends Node
## Gastgeber im eigenen Spiel (Steam-Fassung; zum Ausprobieren auch übers lokale Netz): Ein KoopServer
## mit genau einem Raum läuft hier mit (start_embedded). Die eigene Verbindung geht im Programm
## (LocalLink), Freunde kommen über Steam (SteamNet) oder WebSocket (port). Der Server rechnet die Runde
## wie coop.test.wtf, das eigene Spiel zeigt wie bei allen anderen das Abbild. Geht der Gastgeber, ist
## die Runde für alle vorbei.

var server := KoopServer.new()


## Server starten und client als Gastgeber verbinden; mit port zusätzlich WebSocket auf allen Adressen.
func start(client: KoopClient, player_name: String, port: int = 0) -> int:
	server.start_embedded()
	if port > 0:
		var error := server.listen(port, "0.0.0.0")
		if error != OK:
			return error
	var ends := LocalLink.pair()
	server.add_link(ends[0])
	client.open_link(ends[1], player_name)
	return OK


## Verbindungen über Steam annehmen, von wem accepts zustimmt (den Mitgliedern der Lobby).
func attach_steam(net: SteamNet, accepts: Callable) -> void:
	net.accepts = accepts
	net.arrived = func(link: KoopLink) -> void: server.add_link(link)


## Der Server rechnet wie coop.test.wtf auf Deutsch (übersetzt wird beim Empfänger, sonst sähen Freunde
## die Sprache des Gastgebers) und ohne Töne beim Gastgeber (Töne gehen aufgezeichnet an alle).
func _process(delta: float) -> void:
	var language := Lang.use("de")
	var quiet := Sfx.quiet
	Sfx.quiet = true
	server.poll(delta)
	Lang.use(language)
	Sfx.quiet = quiet


func stop() -> void:
	server.stop()
