class_name SteamBridge
extends Node
## Steam über GodotSteam, falls es im Spiel steckt (nur in einer Desktop-Fassung mit App-ID; im Browser
## nie): Erfolge freischalten, Statistiken setzen, beim Start den Stand von Steam übernehmen und was nur
## hier freigeschaltet ist nachtragen. Ohne Steam tut nichts davon etwas. Erfolge und Statistiken müssen
## vorher in Steamworks angelegt sein, mit denselben Kennungen (steam/, von tools/steam_export.gd;
## Anleitung in steam/README.md).
##
## Steam nimmt Erfolge und Statistiken erst an, wenn es den Stand des Spielers geschickt hat
## (user_stats_received; ältere GodotSteam-Fassungen: current_stats_received). Seit Steamworks 1.61
## fordert Steam ihn beim Start selbst an. Bis dahin merkt sich das Spiel alles und trägt es dann nach.

## k_EResultOK
const RESULT_OK := 1
## App-ID bei Steam. Jede exportierte Desktop-Fassung, die nicht über Steam gestartet wurde, startet über
## Steam neu (restartAppIfNecessary), auch die aus dem GitHub-Release (chrizz 15.11.2026). Aus dem
## Projekt gestartet (Werkzeuge, Bots, Trailer) nie. Zum Ausprobieren ohne Steam-Start:
## steam_appid.txt neben das Programm legen (480 für Spacewar oder diese ID).
const APP_ID := 5630540

## Steam-Overlay auf oder zu (main hält dabei eine Runde allein an und zeichnet voll, ohne Leerlauf)
signal overlay_changed(active: bool)

static var steam: Object = null
static var running := false
## Stand von Steam ist da, Schreiben geht
static var synced := false


func _ready() -> void:
	if not Engine.has_singleton("Steam"):
		return
	steam = Engine.get_singleton("Steam")
	if APP_ID > 0 and OS.has_feature("template") and steam.has_method("restartAppIfNecessary") and steam.call("restartAppIfNecessary", APP_ID):
		get_tree().quit()
		return
	var result: Variant = steam.call("steamInitEx") if steam.has_method("steamInitEx") else null
	running = result is Dictionary and int(result.get("status", -1)) == 0
	if not running:
		push_warning("Steam läuft nicht: %s" % str(result))
		return
	if steam.has_signal("overlay_toggled"):
		steam.connect("overlay_toggled", func(active: bool, _user: bool, _app: int) -> void: overlay_changed.emit(active))
	for name in ["user_stats_received", "current_stats_received"]:
		if steam.has_signal(name):
			steam.connect(name, _on_stats_received)
	# Ältere Steamworks-Fassungen holen den Stand nicht von selbst
	if steam.has_method("requestCurrentStats"):
		steam.call("requestCurrentStats")


func _process(_delta: float) -> void:
	if running:
		steam.call("run_callbacks")


## Stand von Steam übernehmen (Erfolge vereinigen, bei Zahlen die größere), dann alles zurückschreiben,
## was hier mehr ist. Seit den Firmen (0.28) in die globale Ebene von Achievements: Eine neu gegründete Firma erbt die
## Steam-Erfolge nicht (Achievements.merge_steam), Steam bekommt die Vereinigung aller Firmen.
func _on_stats_received(_game: int, result: int, user: int) -> void:
	# Kommt auch für andere Spieler, wenn deren Stand angefordert wurde
	if synced or (steam.has_method("getSteamID") and user != 0 and user != int(steam.call("getSteamID"))):
		return
	if result != RESULT_OK:
		push_warning("Steam hat keinen Stand geschickt: %d" % result)
		return
	var known: Array = []
	# Ausgeblendete (Achievements.ONLINE_ONLY) sind in Steamworks gelöscht: nicht fragen, nicht setzen
	for entry in Achievements.shown():
		var state: Variant = steam.call("getAchievement", entry["id"])
		if state is Dictionary and state.get("achieved", false):
			known.append(entry["id"])
	var numbers := {}
	for stat in Achievements.STATS:
		numbers[stat] = int(steam.call("getStatInt", stat))
	Achievements.merge_steam({"frei": known, "zahlen": numbers})
	Achievements.save_cached()
	if Profile.main != null:
		Profile.main.sync_achievements()
	synced = true
	for id in Achievements.global_unlocked:
		if Achievements.is_shown(id):
			steam.call("setAchievement", id)
	store(Achievements.global_stats)


## Läuft das Spiel auf einem Steam Deck? SteamOS setzt SteamDeck=1, Steam weiß es auch selbst.
static func on_deck() -> bool:
	if OS.get_environment("SteamDeck") == "1":
		return true
	return running and steam.has_method("isSteamRunningOnSteamDeck") and bool(steam.call("isSteamRunningOnSteamDeck"))


static func unlock(id: String) -> void:
	if synced and Achievements.is_shown(id):
		steam.call("setAchievement", id)
		steam.call("storeStats")


## Statistiken setzen (Steam zeigt damit den Fortschritt bei Erfolgen mit Ziel) und alles speichern.
static func store(values: Dictionary) -> void:
	if not synced:
		return
	for stat in values:
		steam.call("setStatInt", stat, int(values[stat]))
	steam.call("storeStats")


## Was Freunde in Steam sehen: steam_display ist ein Token aus steam/rich_presence_*.vdf, values füllen
## dessen Platzhalter (etwa karte für {#Map_%karte%}).
static func presence(status: String, values: Dictionary = {}) -> void:
	if not running:
		return
	for key in values:
		steam.call("setRichPresence", key, str(values[key]))
	steam.call("setRichPresence", "steam_display", status)


## Gruppe in der Freundesliste (alle in derselben Lobby); leer nimmt sie weg.
static func group(lobby: int, size: int) -> void:
	if not running:
		return
	steam.call("setRichPresence", "steam_player_group", str(lobby) if lobby != 0 else "")
	steam.call("setRichPresence", "steam_player_group_size", str(size) if lobby != 0 else "")
