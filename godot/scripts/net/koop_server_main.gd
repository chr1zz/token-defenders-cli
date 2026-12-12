extends SceneTree
## Startet den Koop-Server ohne Bildschirm:
##   godot --headless --path godot -s res://scripts/net/koop_server_main.gd -- [--port 9101] [--alle] [--offen]
## Das Geheimnis für die Tickets kommt aus der Umgebungsvariablen KOOP_GEHEIMNIS. Ohne geht es nur
## mit --offen, zum Entwickeln. --alle lauscht auf allen Adressen (im Container), sonst nur lokal.

var server: KoopServer


func _initialize() -> void:
	# Nicht im Leerlauf kreiseln: 120 Durchläufe je Sekunde reichen für 30 Schritte
	Engine.max_fps = 120
	var args := OS.get_cmdline_user_args()
	var port := KoopProtocol.PORT
	var at := args.find("--port")
	if at >= 0 and at + 1 < args.size():
		port = int(args[at + 1])
	var secret := OS.get_environment("KOOP_GEHEIMNIS")
	if secret == "" and not "--offen" in args:
		printerr("KOOP_GEHEIMNIS fehlt (oder --offen zum Entwickeln).")
		quit(1)
		return
	server = KoopServer.new()
	var error := server.start(port, secret, "0.0.0.0" if "--alle" in args else "127.0.0.1")
	if error != OK:
		printerr("Koop-Server kann nicht auf Port %d lauschen (%s)." % [port, error_string(error)])
		quit(1)
		return
	print("Koop-Server %s auf Port %d%s" % [server.version, port, " ohne Anmeldung" if secret == "" else ""])


func _process(delta: float) -> bool:
	if server != null:
		server.poll(delta)
	return false
