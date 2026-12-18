class_name Companies
## Firmen (Spielstände, seit 0.28, docs/konzept-firmen.md): bis zu MAX Firmen mit Namen, jede mit eigenem Fortschritt
## (Settings.COMPANY, Records, Erfolgsstand in Achievements). Firma 1 liegt, wo der Spielstand vor den Firmen lag;
## Steam-Erfolge (Achievements, globale Ebene) und Einstellungen gelten für alle. Die Liste steht in der Einstellung
## „firmen“ (Platz → Name, gegründet, zuletzt gespielt, ob sie den Stand von Steam mitnimmt), die aktive in „firma“.

const MAX := 3
const NAME_MAX := 24
## Vorschläge für den Namen (Knopf „Vorschlag“, mit Gamepad ohne Tastatur): Firmennamen, keine Übersetzung nötig
const IDEAS := ["Token & Partner", "Prompt Partners", "Agentic Solutions", "Synergie Consulting", "Overhead Holding",
	"Backlog AG", "Deadline GmbH", "Pivot & Co.", "Context Window Labs", "Feierabend Holding", "Tokenfabrik",
	"Hallucination Labs"]
## Vorschläge in den anderen Sprachen (Rechtsformen und Wortspiele des Landes), sonst IDEAS
const IDEAS_BY_LANG := {
	"en": ["Token & Partners", "Prompt Partners", "Agentic Solutions", "Synergy Consulting", "Overhead Holdings",
		"Backlog Inc.", "Deadline Ltd.", "Pivot & Co.", "Context Window Labs", "Quitting Time Holdings", "Token Factory",
		"Hallucination Labs"],
	"es": ["Token & Asociados", "Prompt Partners", "Soluciones Agénticas", "Sinergia Consulting", "Overhead Holding",
		"Backlog S.A.", "Deadline S.L.", "Pivot y Cía.", "Context Window Labs", "Hora de Salida Holding",
		"Fábrica de Tokens", "Alucinación Labs"],
	"pt": ["Token & Associados", "Prompt Partners", "Soluções Agênticas", "Sinergia Consultoria", "Overhead Holding",
		"Backlog S.A.", "Deadline Ltda.", "Pivot & Cia.", "Context Window Labs", "Expediente Holding",
		"Fábrica de Tokens", "Alucinação Labs"],
	"ja": ["トークン＆パートナーズ", "プロンプト・パートナーズ", "エージェント・ソリューションズ", "シナジー・コンサルティング", "間接費ホールディングス", "株式会社バックログ",
		"有限会社デッドライン", "ピボット商事", "コンテキストウィンドウ研究所", "定時退社ホールディングス", "株式会社トークン工業", "ハルシネーション・ラボ"],
	"zh": ["Token 合伙人", "提示词伙伴", "智能体方案", "协同咨询", "管理费控股", "待办事项股份", "截止日期有限公司",
		"转型公司", "上下文窗口实验室", "下班控股", "Token 工厂", "幻觉实验室"],
}


static func all() -> Dictionary:
	var data: Variant = Settings.read("firmen", {})
	return data if data is Dictionary else {}


static func active() -> int:
	return Settings.slot()


static func info(n: int = active()) -> Dictionary:
	return all().get(n, {})


static func name_of(n: int = active()) -> String:
	return str(info(n).get("name", ""))


static func exists(n: int) -> bool:
	return all().has(n)


## Beim Start (main.gd): Gibt es noch keine Firmen, wird der bisherige Spielstand (oder ein neuer) zu Firma 1. Sie nimmt
## wie vor den Firmen den Stand von Steam mit; ihr Name fehlt noch, das Titelbild fragt danach (needs_name). Zeigt die
## aktive auf einen leeren Platz (etwa nach einem Abbruch beim Löschen), gilt die erste, die es gibt.
static func ensure() -> void:
	var firms := all()
	if firms.is_empty():
		Settings.write("firmen", {1: _entry("", true)})
		Settings.write("firma", 1)
	elif not firms.has(active()):
		Settings.write("firma", int(firms.keys().min()))


## Hat die aktive Firma noch keinen Namen? Ohne Firmenliste (vor ensure, Tests) nicht.
static func needs_name() -> bool:
	return exists(active()) and name_of() == ""


## Namensvorschläge in der eingestellten Sprache.
static func ideas() -> Array:
	return IDEAS_BY_LANG.get(Lang.current, IDEAS)


static func clean_name(text: String) -> String:
	return text.strip_edges().replace("\n", " ").left(NAME_MAX)


static func rename(n: int, text: String) -> void:
	var firms := all()
	if not firms.has(n):
		return
	var entry: Dictionary = firms[n]
	entry["name"] = clean_name(text)
	firms[n] = entry
	Settings.write("firmen", firms)


## Nimmt diese Firma den Stand von Steam mit (Achievements.merge_steam)? Nur die erste, mit der die Firmen begannen, nur
## beim ersten Abgleich (steam_restored) und nur, solange keine zweite gegründet ist (create); ohne Firmenliste (vor
## ensure, Tests) wie vor den Firmen.
static func steam_restores(n: int = active()) -> bool:
	return bool(info(n).get("steam", all().is_empty()))


## Der Stand von Steam ist in der aktiven Firma: künftig nicht mehr, sonst erbte sie über Steam, was andere Firmen
## verdienen (Steam kennt nur die Summe aller).
static func steam_restored() -> void:
	var firms := all()
	if firms.has(active()):
		var entry: Dictionary = firms[active()]
		entry["steam"] = false
		firms[active()] = entry
		Settings.write("firmen", firms)


## Erster freier Platz, 0 wenn alle belegt sind
static func free_slot() -> int:
	for n in range(1, MAX + 1):
		if not exists(n):
			return n
	return 0


## Neue Firma auf Platz n (frei oder dort neu gegründet): leerer Fortschritt; das Gesehene gilt als nach allen
## Altregeln übernommen, sonst trüge Unlocks.migrate Stände von vor 0.17 ein. Danach ist sie aktiv. Die bisherige Firma
## behält ihren Stand und die globale Ebene alles Verdiente (vorher gespeichert).
static func create(n: int, text: String) -> void:
	if exists(active()):
		Achievements.save_cached()
	Settings.erase_company(n)
	SafeConfig.remove(Records.path(n))
	var firms := all()
	# Ab jetzt mischt Steam die Firmen: keine nimmt seinen Stand mehr mit (auch Firma 1 nicht, falls ihr erster Abgleich
	# noch aussteht, etwa weil Steam beim ersten Start nicht lief)
	for k in firms:
		var entry: Dictionary = firms[k]
		entry["steam"] = false
		firms[k] = entry
	firms[n] = _entry(clean_name(text), false)
	Settings.write("firmen", firms)
	Settings.write("firma", n)
	Settings.write("gesehen", [])
	Settings.write("gesehen_regeln", Unlocks.RULES)
	reload()


## Zu Firma n wechseln; die bisherige speichert vorher alles (auch was Unlocks ohne Speichern notiert hat).
static func select(n: int) -> void:
	if not exists(n):
		return
	if n != active():
		Achievements.save_cached()
		Settings.write("firma", n)
	_touch(n)
	reload()


## Stand der aktiven Firma neu laden: Erfolge, Profil, Gesehenes
static func reload() -> void:
	Achievements.load_cached()
	Achievements.run_fresh = []
	Achievements.run_frames = []
	Unlocks.seen_list = null
	Unlocks.at_run_start = []
	if Profile.main != null:
		Profile.main.switch_company()
	else:
		Profile.load_cached()
	Achievements.check_meta()
	Unlocks.migrate()


## Firma n löschen (Rückfrage macht die Oberfläche). War sie aktiv, wird eine andere aktiv; war es die letzte, beginnt
## Platz 1 leer und ohne Namen (das Titelbild fragt dann).
static func remove(n: int) -> void:
	if not exists(n):
		return
	if n == active():
		for k in range(1, MAX + 1):
			if k != n and exists(k):
				select(k)
				break
	Settings.erase_company(n)
	SafeConfig.remove(Records.path(n))
	var firms := all()
	firms.erase(n)
	Settings.write("firmen", firms)
	if firms.is_empty():
		create(1, "")


## Kurzfassung für die Firmen-Tafel, ohne die Firma zu laden: Runden, Feierabende, Erfolge, Spielminuten, Token-Cache
static func summary(n: int) -> Dictionary:
	var numbers: Dictionary = {}
	var earned := 0
	var cache := 0
	if n == active():
		numbers = Achievements.stats
		earned = Achievements.count()
		cache = Profile.cache
	else:
		var file := ConfigFile.new()
		if SafeConfig.load_into(file, Settings.company_path(n)) == OK:
			var progress: Variant = file.get_value("spiel", Achievements.SETTING, {})
			if progress is Dictionary and progress.get("zahlen") is Dictionary:
				numbers = progress["zahlen"]
			# Unter „frei“ stehen auch frühere Erfolge (Achievements.to_dict); gezählt wird, was es heute gibt
			if progress is Dictionary and progress.get("frei") is Array:
				for raw in progress["frei"]:
					var id := str(Achievements.RENAMED.get(str(raw), str(raw)))
					if not Achievements.get_entry(id).is_empty() and Achievements.is_shown(id):
						earned += 1
			var profile: Variant = file.get_value("spiel", Profile.SETTING, {})
			if profile is Dictionary:
				cache = int(profile.get("cache", 0))
	return {"runden": int(numbers.get("RUNS", 0)), "siege": int(numbers.get("WINS", 0)), "erfolge": earned,
		"minuten": int(numbers.get("MINUTEN", 0)), "cache": cache}


static func _entry(text: String, steam: bool) -> Dictionary:
	return {"name": text, "gegruendet": Time.get_date_string_from_system(), "gespielt": int(Time.get_unix_time_from_system()),
		"steam": steam}


static func _touch(n: int) -> void:
	var firms := all()
	if firms.has(n):
		var entry: Dictionary = firms[n]
		entry["gespielt"] = int(Time.get_unix_time_from_system())
		firms[n] = entry
		Settings.write("firmen", firms)
