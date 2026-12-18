class_name Sfx
extends Node
## Töne und Musik. Ein kleiner Vorrat an Spielern; je Ton ein Mindestabstand, damit hundert
## Treffer im selben Augenblick nicht dröhnen. Töne und Musik erzeugt tools/sounds.py, die Musik in
## mehreren Fassungen zum Umschalten (MusicIndex). Nur die Chiptune steckt im Spielpaket, die anderen
## liegen in musik/ neben dem Spiel und kommen erst, wenn jemand sie wählt: im Browser per HTTP,
## sonst aus dem Projektordner. Bis ein Stück da ist, läuft das bisherige weiter.
##
## Der Musik-Player (die Playlist heißt Vibes): weiterschalten und zurück (N und B, Schultertasten),
## Musik aus und an (L, seit 0.32; M gehört der Karte), Wiedergabe als Stück wiederholen, Playlist der Reihe nach oder Zufall. In der
## Playlist und im Zufall wechselt das Stück am Ende einer Schleife, sobald es PLAYLIST_SECONDS lief.
## Lange Fassungen (seit 0.30, Einstellung „musik_lang“): statt der Spielschleife die Stücke des Albums mit Intro und
## Schluss (MusicIndex, long; tools/lang_spiel.py). Wiederholen spielt sie von vorn, Playlist und Zufall blenden mit
## ihrem Schluss ins nächste Stück über. Fehlt die Datei, läuft die Spielfassung desselben Stücks.
## Lautstärke von Musik und Effekten getrennt über eigene Busse, gemerkt in den Einstellungen. Für große
## Momente (Koffer-Show) gleitet die Musik leiser (duck) und danach zurück; stop bricht einen Ton ab.
##
## Vibes zum Freischalten (Unlocks.VIBES): Weiterschalten, zurück, Playlist und Zufall nehmen nur offene Stücke
## (_neighbour, _skip); bleibt das Stück, weil sonst keins offen ist, meldet ein Tastendruck oder Knopf
## skip_blocked. Gespeichertes spielt es ohne Prüfung (_ready, _use_track, set_music_track): Sfx entsteht vor den
## Erfolgen und dem Charakter-Code, eine Frage an Unlocks dort sähe einen leeren Stand (main.gd ruft
## Unlocks.migrate erst danach).

const NAMES := ["hit", "kill", "token", "levelup", "hurt", "whip", "ping", "throw", "zap", "chest",
	"pickup", "boom", "select", "boss", "win", "lose", "magnet", "latch", "choir", "reveal",
	# Fähigkeiten der Finance Bros (Tactics): ausholen, Ansturm, Wurf, Meeting
	"windup", "charge", "slide", "meeting",
	# Endbosse der anderen Models (Bosses): Verlagerung, Stromausfall, Lichtschalter, Sitzungshammer
	"teleport", "brownout", "lights", "gavel",
	# Koffer-Show: Münzen, wenn ein Gegenstand landet (neue Töne immer hinten anhängen, online zählt die Stelle)
	"klimper",
	# Cloud-Campus: Fan-out, Bericht, Kompaktierung, Abo; Hyperscaler: Migration, Lock-in, Krone, Region-Ausfall
	"delegate", "report", "compact", "subscribe", "migrate", "lockin", "crown", "outage",
	# Mining-Halle: Werkzeug des Miners, Rug Pull eines NFT, Hitzewarnung, Kasse beim Zerschlagen eines Rigs
	"build", "rugpull", "overheat", "kasse",
	# Mining-Halle, Teil 2: Pump und Dump des Krypto-Wals (eine Sekunde vor dem Wechsel), Teppich des Rug Pull, Fallschirm
	# des Airdrops; Auftritt (Keynote) und abgelegte Lederjacke des CEO in Leather Jacket
	"pump", "dump", "teppich", "fallschirm", "keynote", "jacke",
	# Backofen-Show (erster Sieg über den CEO in Leather Jacket): Küchenuhr, Ofentür
	"ding", "ofentuer",
	# Steueroase: Warnung vor der Flut (Welle und Möwen), Schilde des Steuerberaters, ein Strohmann platzt, Jetski
	"flut", "schild", "puff", "jetski",
	# Steueroase, Teil 2: die Holding platzt, Betriebsprüfung, Geldwäsche, Yacht legt an, Champagnerkorken
	"tresor", "pruefung", "waesche", "horn", "korken",
	# Koffer-Jackpot: Aufdecken mit drei Sachen (lila) und mit fünf (Gold-Lila)
	"jackpot3", "jackpot5",
	# Singularität, Überstunden: der Hausmeister kündigt sich mit dem Staubsauger an
	"staubsauger"]
## Kürzester Abstand je Ton in Sekunden
const GAP := {"hit": 0.05, "kill": 0.045, "token": 0.035, "whip": 0.08, "ping": 0.06, "throw": 0.06,
	"zap": 0.08, "hurt": 0.12, "windup": 0.12, "charge": 0.2, "slide": 0.1, "meeting": 0.4, "teleport": 0.2,
	"brownout": 0.5, "lights": 0.3, "gavel": 0.3, "klimper": 0.05, "delegate": 0.3, "report": 0.2, "compact": 0.5,
	"subscribe": 0.4, "migrate": 0.4, "lockin": 0.3, "crown": 0.4, "outage": 0.5, "build": 0.9, "rugpull": 0.15,
	"overheat": 1.5, "kasse": 0.3, "pump": 0.5, "dump": 0.5, "teppich": 0.2, "fallschirm": 0.25, "keynote": 2.0,
	"jacke": 1.0, "ding": 0.5, "ofentuer": 0.5, "flut": 2.0, "schild": 0.4, "puff": 0.08, "jetski": 0.6,
	"tresor": 1.0, "pruefung": 1.0, "waesche": 0.5, "horn": 2.0, "korken": 0.1, "jackpot3": 1.0, "jackpot5": 1.0, "staubsauger": 1.5}
## Grundlautstärke je Ton in dB
const VOLUME := {"hit": -9.0, "kill": -8.0, "token": -10.0, "whip": -8.0, "ping": -12.0, "throw": -10.0,
	"zap": -7.0, "hurt": -4.0, "select": -8.0, "boss": -6.0, "chest": -4.0, "levelup": -4.0, "latch": -1.0,
	"choir": -7.0, "reveal": -3.0, "windup": -9.0, "charge": -6.0, "slide": -10.0, "meeting": -8.0, "teleport": -7.0,
	"brownout": -6.0, "lights": -4.0, "gavel": -5.0, "klimper": -4.0, "delegate": -8.0, "report": -8.0, "compact": -7.0,
	"subscribe": -7.0, "migrate": -6.0, "lockin": -7.0, "crown": -7.0, "outage": -6.0, "build": -11.0, "rugpull": -8.0,
	"overheat": -6.0, "kasse": -7.0, "pump": -6.0, "dump": -6.0, "teppich": -6.0, "fallschirm": -9.0, "keynote": -3.0,
	"jacke": -4.0, "ding": -5.0, "ofentuer": -3.0, "flut": -5.0, "schild": -10.0, "puff": -9.0, "jetski": -7.0,
	"tresor": -4.0, "pruefung": -5.0, "waesche": -9.0, "horn": -4.0, "korken": -8.0, "jackpot3": -2.0, "jackpot5": -2.0, "staubsauger": -6.0}
const VOICES := 12
const MUSIC_DB := -11.0
## Musikwechsel: das alte Stück so lange ausblenden, das neue so lange einblenden (Sekunden)
const FADE_OUT := 0.5
const FADE_IN := 0.8
## Wiedergabe: Stück wiederholen, Playlist der Reihe nach, Zufall
const MODES := ["stueck", "playlist", "zufall"]
const MODE_NAMES := {"stueck": "Wiederholen", "playlist": "Playlist", "zufall": "Zufällig"}
## In Playlist und Zufall: so lange läuft ein Stück mindestens, gewechselt wird am Ende der Schleife
const PLAYLIST_SECONDS := 100.0
## Busse für die Lautstärke und unter welchem Namen sie in den Einstellungen steht
const MUSIC_BUS := "Musik"
const EFFECTS_BUS := "Effekte"
const VOLUME_KEYS := {"Musik": "lautstaerke_musik", "Effekte": "lautstaerke_effekte"}
## So schnell gleitet die Musik beim Leiserstellen für einen großen Moment (duck), in dB je Sekunde
const DUCK_SPEED := 24.0
## Wie viele Stücke „zurück“ kennt
const HISTORY := 16
## Kennung der langen Fassung im Zwischenspeicher (hinter der des Stücks)
const LONG_SUFFIX := "/lang"

## Anderes Stück: gewählt, weitergeschaltet oder von der Playlist
signal track_changed
## Lautstärke oder Wiedergabe geändert
signal settings_changed
## Weiterschalten gewünscht (Taste, Knopf), aber außer dem laufenden ist kein Stück offen
signal skip_blocked

static var main: Sfx
## Auf dem Koop-Server: Töne nicht spielen, sondern für die Browser mitschreiben
static var recorder: KoopRecorder
## Im Browser beim Online-Koop: Töne der nur fürs Auge laufenden Waffen schlucken
static var quiet := false

var streams := {}
var players: Array[AudioStreamPlayer] = []
var next_voice := 0
var last_played := {}
var music: AudioStreamPlayer
var track := ""
var muted := false
## Soll Musik laufen (Titel und Runde), auch wenn das gewählte Stück noch lädt
var wants_music := false
## Fertig geladene Musik je Kennung, damit jedes Stück nur einmal je Sitzung kommt
var loaded := {}
var http: HTTPRequest
var loading := ""
var mode := "stueck"
## Lange Fassungen statt der Spielschleife (Einstellung „musik_lang“) und Stücke, deren lange Fassung nicht zu holen war
var long_mode := false
var long_missing := {}
## Kennung des Stroms, der gerade spielt (Zwischenspeicher): Während ein anderes Stück nachlädt, ist es noch das alte
var playing_key := ""
## Zuletzt gespielte Stücke, für „zurück“
var history: Array = []
## Wie lange das Stück schon läuft und wo es zuletzt war (die Schleife springt zurück)
var played := 0.0
var last_position := 0.0
## Lautstärke je Bus (0 bis 1) und die Musik vor dem Ausschalten mit L
var volumes := {"Musik": 1.0, "Effekte": 1.0}
var music_before_mute := 1.0
## Stand der Blende von 0 (still) bis 1 (volle Lautstärke) und das Stück, das nach dem Ausblenden kommt
var fade := 1.0
var fade_next: AudioStream = null
## Musik leiser für einen großen Moment (Koffer-Show): so viele dB unter normal, und wohin es gleitet
var duck_db := 0.0
var duck_target := 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	main = self
	for sound in NAMES:
		streams[sound] = load("res://assets/sounds/%s.wav" % sound)
	_ensure_bus(MUSIC_BUS)
	_ensure_bus(EFFECTS_BUS)
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = EFFECTS_BUS
		add_child(player)
		players.append(player)
	music = AudioStreamPlayer.new()
	music.volume_db = MUSIC_DB
	music.bus = MUSIC_BUS
	# Im Browser spielt Godot Töne als Web-Audio-Samples: Das ganze Stück wird vor dem ersten Abspielen auf einmal
	# umgewandelt (je nach Stück und Gerät 0,5 bis 2,5 s Stillstand, bis 0.17.5 bei jedem Wechsel) und bleibt
	# ausgepackt im Speicher (rund 25 MB je Stück). Musik daher als Strom, Stück für Stück beim Abspielen; die
	# Töne bleiben Samples (kurz, sofort da). Gegen Aussetzer bei kurzem Ruckeln hat der Strom im Browser mehr
	# Puffer (audio/driver/output_latency.web).
	music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(music)
	rng.randomize()
	var saved_mode := str(Settings.read("musik_modus", "stueck"))
	mode = saved_mode if saved_mode in MODES else "stueck"
	long_mode = bool(Settings.read("musik_lang", false))
	for bus in VOLUME_KEYS:
		_apply_volume(bus, float(Settings.read(VOLUME_KEYS[bus], 1.0)))
	music_before_mute = float(Settings.read("lautstaerke_musik_vorher", 1.0))
	http = HTTPRequest.new()
	http.timeout = 60.0
	add_child(http)
	http.request_completed.connect(_on_track_loaded)
	# Die gespeicherte Wahl ohne Frage an Unlocks: Erfolge und Charakter-Code sind hier noch nicht geladen
	_use_track(str(Settings.read("musik", "")))
	set_muted(bool(Settings.read("leise", false)), false)


static func play(sound: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if recorder != null:
		recorder.sound(NAMES.find(sound), pitch, volume_db)
	elif main != null and not quiet:
		main._play(sound, pitch, volume_db)


## Einen Ton sofort verstummen lassen, etwa den Chor, wenn jemand die Koffer-Show überspringt.
static func stop(sound: String) -> void:
	if main == null or not main.streams.has(sound):
		return
	for player in main.players:
		if player.playing and player.stream == main.streams[sound]:
			player.stop()


## Musik für einen großen Moment leiser (db unter 0) oder wieder normal (0); gleitet dorthin.
static func duck(db: float) -> void:
	if main != null:
		main.duck_target = minf(db, 0.0)


static func start_music() -> void:
	if main != null:
		main.wants_music = true
		if not main.music.playing and main.music.stream != null:
			main.music.play()


## soft: in einer halben Sekunde ausblenden statt hart abzubrechen (Ende der Runde).
static func stop_music(soft: bool = false) -> void:
	if main == null:
		return
	main.wants_music = false
	if not soft or not main.music.playing:
		main.music.stop()
		return
	var tween: Tween = main.create_tween()
	tween.tween_property(main.music, "volume_db", MUSIC_DB - 40.0, 0.6)
	tween.tween_callback(func() -> void:
		if not main.wants_music:
			main.music.stop()
		main.music.volume_db = MUSIC_DB)


## Gewählte Musik, eine Kennung aus MusicIndex.TRACKS (etwa „chiptune“ oder „metal“).
static func music_track() -> String:
	if main != null:
		return main.track
	var name := str(Settings.read("musik", ""))
	return name if MusicIndex.TRACKS.has(name) else MusicIndex.TRACKS.keys()[0]


## Andere Musik wählen, gemerkt fürs nächste Mal; läuft gerade Musik, spielt gleich die neue. Prüft nicht, ob das
## Stück offen ist (gespeicherte Wahl, Tests): Das tun das Titelbild und _skip.
static func set_music_track(name: String) -> void:
	if not MusicIndex.TRACKS.has(name):
		name = MusicIndex.TRACKS.keys()[0]
	Settings.write("musik", name)
	if main != null and main.track != name:
		main._use_track(name)


## Ein Stück leihen (Abspann, CreditsShow): spielt es von vorn, ohne die gewählte Musik zu ändern (die Einstellung
## „musik“ bleibt); give_back stellt die gewählte wieder ein.
static func lend(name: String) -> void:
	if main == null or not MusicIndex.TRACKS.has(name):
		return
	main.music.stop()
	main.duck_target = 0.0
	main.duck_db = 0.0
	# Abspielen nur im Baum (Tests ohne Baum stellen nur das Stück ein)
	main.wants_music = main.is_inside_tree()
	main._use_track(name)
	if main.wants_music and not main.music.playing and main.music.stream != null and main.loading == "":
		main.music.play()


## Das geliehene Stück zurück: Musik aus, die gewählte wieder eingestellt (spielt beim nächsten start_music).
static func give_back() -> void:
	if main == null:
		return
	main.wants_music = false
	main.music.stop()
	main.duck_target = 0.0
	main.duck_db = 0.0
	main.music.volume_db = MUSIC_DB
	main._use_track(str(Settings.read("musik", "")))


## Die nächste offene Musik in der Liste, für den Knopf zum Umschalten (nach dem letzten wieder die Chiptune).
static func next_music_track() -> String:
	return _neighbour(music_track(), 1)


static func music_label() -> String:
	return Lang.t("Vibes: %s") % track_title()


## Name eines Stücks zum Anzeigen, mit Künstler, falls angegeben (für Stücke von anderen).
static func track_title(name: String = "") -> String:
	var entry: Dictionary = MusicIndex.TRACKS.get(name if name != "" else music_track(), {})
	if entry.is_empty():
		return ""
	var title := Lang.t(str(entry["name"]))
	return "%s · %s" % [title, entry["artist"]] if entry.has("artist") else title


## Weiterschalten (step 1) oder zurück (step -1), je nach Wiedergabe: der Reihe nach oder zufällig,
## zurück zuerst durch die zuletzt gespielten; gesperrte Vibes überspringt es. Geht das nicht, weil nur das laufende
## Stück offen ist, kommt skip_blocked (der Player sagt dann, wo es mehr gibt).
static func skip(step: int = 1) -> void:
	if main != null:
		if not main._skip(step):
			main.skip_blocked.emit()
	else:
		set_music_track(next_music_track() if step > 0 else _neighbour(music_track(), -1))


## Das nächste (step 1) oder vorige (step -1) offene Stück in der Reihenfolge von MusicIndex, gesperrte
## (Unlocks.vibe_open) übersprungen; ist sonst keins offen, name selbst.
static func _neighbour(name: String, step: int) -> String:
	var names: Array = MusicIndex.TRACKS.keys()
	var start := names.find(name)
	for k in range(1, names.size() + 1):
		var other: String = names[posmod(start + step * k, names.size())]
		if other != name and Unlocks.vibe_open(other):
			return other
	return name


static func music_mode() -> String:
	return main.mode if main != null else "stueck"


static func mode_label() -> String:
	return Lang.t(MODE_NAMES[music_mode()])


## Spielen die langen Fassungen?
static func long_versions() -> bool:
	return main.long_mode if main != null else bool(Settings.read("musik_lang", false))


## Lange Fassungen an oder aus, gemerkt fürs nächste Mal; das laufende Stück wechselt gleich in die andere Fassung.
static func set_long_versions(on: bool) -> void:
	Settings.write("musik_lang", on)
	if main == null or main.long_mode == on:
		return
	main.long_mode = on
	main._use_track(main.track)
	main.settings_changed.emit()


## Nächste Art der Wiedergabe, gemerkt fürs nächste Mal.
static func cycle_mode() -> void:
	if main == null:
		return
	main.mode = MODES[(MODES.find(main.mode) + 1) % MODES.size()]
	main.played = 0.0
	Settings.write("musik_modus", main.mode)
	main.settings_changed.emit()


## Lautstärke von Musik oder Effekten (MUSIC_BUS, EFFECTS_BUS) von 0 bis 1, gemerkt fürs nächste Mal (keep; beim
## Ziehen am Regler erst beim Loslassen).
static func set_volume(bus: String, value: float, keep: bool = true) -> void:
	if main == null or not VOLUME_KEYS.has(bus):
		return
	main._apply_volume(bus, value)
	if keep:
		Settings.write(VOLUME_KEYS[bus], main.volumes[bus])
	main.settings_changed.emit()


static func volume(bus: String) -> float:
	return float(main.volumes.get(bus, 1.0)) if main != null else 1.0


## Musik aus (Lautstärke 0) oder wieder auf die Lautstärke von vorher.
static func toggle_music() -> void:
	if main == null:
		return
	if volume(MUSIC_BUS) > 0.0:
		main.music_before_mute = volume(MUSIC_BUS)
		Settings.write("lautstaerke_musik_vorher", main.music_before_mute)
		set_volume(MUSIC_BUS, 0.0)
	else:
		set_volume(MUSIC_BUS, maxf(main.music_before_mute, 0.1))


## Ton an oder aus (alle Töne und Musik), gemerkt fürs nächste Mal.
static func set_muted(value: bool, remember: bool = true) -> void:
	if main != null:
		main.muted = value
	AudioServer.set_bus_mute(0, value)
	if remember:
		Settings.write("leise", value)


static func is_muted() -> bool:
	return main != null and main.muted


## Tasten für den Player, überall außer in Textfeldern (die schlucken die Buchstaben vorher).
func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey and not event is InputEventJoypadButton:
		return
	if event.is_action_pressed("music_next"):
		skip(1)
	elif event.is_action_pressed("music_prev"):
		skip(-1)
	elif event.is_action_pressed("music_mute"):
		toggle_music()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if music.playing:
		_tick(delta, music.get_playback_position())
	if duck_db != duck_target:
		duck_db = move_toward(duck_db, duck_target, DUCK_SPEED * minf(delta, 0.05))
		if fade_next == null and fade >= 1.0:
			music.volume_db = MUSIC_DB + duck_db
	if fade_next != null or fade < 1.0:
		# Höchstens 50 ms je Bild: Nach einem Hänger (etwa beim Umwandeln eines Stücks) läuft die Blende
		# weiter, statt auf einmal zu springen
		_fade(minf(delta, 0.05))


## Blende weiterrechnen: erst aus, dann das neue Stück, dann wieder ein.
func _fade(delta: float) -> void:
	if fade_next != null:
		fade = maxf(0.0, fade - delta / FADE_OUT)
		if fade == 0.0:
			_switch(fade_next)
	else:
		fade = minf(1.0, fade + delta / FADE_IN)
	# Linear in der Lautstärke (wie die Standardblende in Audioprogrammen): Das neue Stück ist gleich da
	music.volume_db = MUSIC_DB + duck_db + (-80.0 if fade <= 0.0 else linear_to_db(fade))


## Playlist und Zufall: läuft das Stück lange genug und springt die Schleife zurück an den Anfang,
## kommt das nächste. Ist nur eins offen, läuft es einfach weiter (ohne skip_blocked, das ist nur für Tasten).
func _tick(delta: float, position: float) -> void:
	played += delta
	var wrapped := position < last_position - 1.0
	last_position = position
	# Nur nach dem Stück, das wirklich spielt, und nicht, während das nächste nachlädt (sonst übersprang es mehrere)
	if mode == "stueck" or fade_next != null or loading != "":
		return
	if playing_key.ends_with(LONG_SUFFIX):
		# Lange Fassung: mit ihrem Schluss ins nächste Stück überblenden, nicht wieder ins Intro
		if position >= float(MusicIndex.TRACKS[playing_key.trim_suffix(LONG_SUFFIX)]["long_length"]) - FADE_OUT:
			_skip(1)
	elif wrapped and played >= PLAYLIST_SECONDS:
		_skip(1)


## Nur offene Stücke: zurück durch den Verlauf bis zum ersten offenen (sonst das vorige in der Liste), Zufall unter den
## offenen außer dem laufenden, sonst das nächste offene. false, wenn das Stück bleibt; der Verlauf wächst nur bei
## einem echten Wechsel.
func _skip(step: int) -> bool:
	var name := ""
	if step < 0:
		while name == "" and not history.is_empty():
			var last: String = history.pop_back()
			if last != track and Unlocks.vibe_open(last):
				name = last
		if name == "":
			name = _neighbour(track, -1)
	elif mode == "zufall":
		var others: Array = MusicIndex.TRACKS.keys().filter(func(other: String) -> bool: return other != track and Unlocks.vibe_open(other))
		name = others[rng.randi_range(0, others.size() - 1)] if not others.is_empty() else track
	else:
		name = _neighbour(track, 1)
	if name == track:
		return false
	if step > 0:
		history.append(track)
		if history.size() > HISTORY:
			history.pop_front()
	set_music_track(name)
	return true


## Die Busse stehen in default_bus_layout.tres, das hier greift nur, falls die Vorgabe fehlt.
## Nicht über add_bus(): Im Browser schiebt Godot einen so angehängten Bus vor Master,
## danach schicken sich die Busse den Ton im Kreis zu und alles bleibt stumm (seit 0.10.1).
static func _ensure_bus(bus: String) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	var index := AudioServer.bus_count
	AudioServer.bus_count = index + 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, "Master")


## Lautstärke setzen: im Quadrat, damit die Hälfte auch etwa halb so laut klingt; 0 schaltet stumm.
func _apply_volume(bus: String, value: float) -> void:
	value = clampf(snappedf(value, 0.01), 0.0, 1.0)
	volumes[bus] = value
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value * value, 0.0001)))
		AudioServer.set_bus_mute(index, value <= 0.0)


## Musik wechseln: aus dem Spielpaket, aus dem Zwischenspeicher, im Browser nachladen oder aus dem
## Projektordner lesen.
func _use_track(name: String) -> void:
	var before := track
	track = name if MusicIndex.TRACKS.has(name) else MusicIndex.TRACKS.keys()[0]
	played = 0.0
	last_position = 0.0
	_load_track()
	# Erst danach melden: Fehlt das Stück, läuft die Chiptune, und so heißt es dann auch
	if track != before:
		track_changed.emit()


## Kennung im Zwischenspeicher: das Stück, mit LONG_SUFFIX seine lange Fassung (wenn sie gilt und es sie gibt).
func _version(name: String) -> String:
	if long_mode and MusicIndex.TRACKS[name].has("long") and not long_missing.has(name):
		return name + LONG_SUFFIX
	return name


func _load_track() -> void:
	var key := _version(track)
	var path: String = MusicIndex.TRACKS[track]["long" if key.ends_with(LONG_SUFFIX) else "path"]
	if loaded.has(key):
		_cancel_loading()
		_play_track(loaded[key])
	elif path.begins_with("res://"):
		_cancel_loading()
		_play_track(_prepared(key, load(path)))
	elif OS.has_feature("web"):
		loading = key
		http.cancel_request()
		var url: Variant = JavaScriptBridge.eval("new URL('%s', location.href).href" % path, true)
		if http.request(str(url)) != OK:
			_on_track_loaded(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())
	else:
		# Im Projekt (Editor, Tests) und auf dem iPhone liegt die Musik als importierte Ressource unter
		# res://, in den Desktop-Fassungen im Ordner musik/ neben dem Programm (nicht im Spielpaket)
		_cancel_loading()
		var stream: AudioStreamOggVorbis = null
		if ResourceLoader.exists("res://" + path):
			stream = load("res://" + path) as AudioStreamOggVorbis
		else:
			var bytes := FileAccess.get_file_as_bytes(music_dir().path_join(path))
			stream = AudioStreamOggVorbis.load_from_buffer(bytes) if not bytes.is_empty() else null
		if stream == null and key.ends_with(LONG_SUFFIX):
			# Lange Fassung fehlt: die Spielfassung desselben Stücks
			long_missing[track] = true
			_load_track()
			return
		if stream == null:
			var first: String = MusicIndex.TRACKS.keys()[0]
			track = first
			key = first
			stream = load(MusicIndex.TRACKS[first]["path"])
		_play_track(_prepared(key, stream))


## Ordner, in dem in den Desktop-Fassungen musik/ liegt: neben dem Programm, auf dem Mac neben „Token Defenders.app“
## (das Programm steckt dort in Contents/MacOS, und was in der signierten App dazukäme, bräche ihre Signatur).
static func music_dir() -> String:
	return music_dir_for(OS.get_executable_path(), OS.has_feature("macos"))


static func music_dir_for(executable: String, mac: bool) -> String:
	var dir := executable.get_base_dir()
	if mac and dir.ends_with(".app/Contents/MacOS"):
		return dir.get_base_dir().get_base_dir().get_base_dir()
	return dir


## Ein Stück, das noch nachlädt, ist überholt (ein anderes kommt aus dem Zwischenspeicher oder von hier): Download
## abbrechen, sonst hielte loading die Playlist bis zu seinem Ende an (_tick)
func _cancel_loading() -> void:
	if loading != "":
		http.cancel_request()
		loading = ""


func _on_track_loaded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var key := loading
	var name := key.trim_suffix(LONG_SUFFIX)
	loading = ""
	var stream: AudioStreamOggVorbis = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		stream = AudioStreamOggVorbis.load_from_buffer(body)
	if stream != null and key != "":
		stream = _prepared(key, stream)
		if key == _version(track):
			_play_track(stream)
	elif key.ends_with(LONG_SUFFIX) and name == track:
		# Lange Fassung nicht zu holen: die Spielfassung desselben Stücks
		long_missing[name] = true
		_load_track()
	elif name == track or music.stream == null:
		# Nicht zu holen: die Chiptune aus dem Spielpaket, und so heißt es dann auch
		var first: String = MusicIndex.TRACKS.keys()[0]
		track = first
		_play_track(_prepared(first, load(MusicIndex.TRACKS[first]["path"])))
		track_changed.emit()


## Schleife einstellen (Stücke mit Intro wiederholen ab dessen Ende, lange Fassungen von vorn) und für später merken.
func _prepared(key: String, stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	stream.loop = true
	stream.loop_offset = 0.0 if key.ends_with(LONG_SUFFIX) else float(MusicIndex.TRACKS[key]["loop_from"])
	loaded[key] = stream
	return stream


## Läuft schon Musik, blendet sie erst aus (_fade); kommt währenddessen noch ein Wechsel, gilt der letzte.
func _play_track(stream: AudioStreamOggVorbis) -> void:
	if stream == music.stream and music.playing:
		# Zurück zum Stück, das gerade ausgeblendet wird: weiterspielen und wieder einblenden
		fade_next = null
		return
	if wants_music and music.playing and music.stream != null and music.stream != stream:
		fade_next = stream
		return
	_switch(stream)


func _switch(stream: AudioStream) -> void:
	fade_next = null
	music.stream = stream
	var key: Variant = loaded.find_key(stream)
	playing_key = str(key) if key != null else ""
	played = 0.0
	last_position = 0.0
	if wants_music:
		music.play()


func _play(sound: String, pitch: float, volume_db: float) -> void:
	if muted or not streams.has(sound):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(last_played.get(sound, -1.0)) < float(GAP.get(sound, 0.0)):
		return
	last_played[sound] = now
	var player := players[next_voice]
	next_voice = (next_voice + 1) % VOICES
	player.stream = streams[sound]
	player.pitch_scale = pitch
	player.volume_db = float(VOLUME.get(sound, -6.0)) + volume_db
	player.play()
