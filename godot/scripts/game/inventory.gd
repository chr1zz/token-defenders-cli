class_name Inventory
extends RefCounted
## Waffen und Gegenstände einer Figur: was sie hat, was ein Stufenaufstieg anbietet, was im
## Aktenkoffer steckt, und die Werte, die daraus für die Figur folgen. Jede Figur hat ihr eigenes.

const WEAPON_SCRIPTS := {
	"lan_kabel": preload("res://scripts/weapons/lan_kabel.gd"),
	"funkmaus": preload("res://scripts/weapons/funkmaus.gd"),
	"ping": preload("res://scripts/weapons/ping.gd"),
	"firewall": preload("res://scripts/weapons/firewall.gd"),
	"disketten": preload("res://scripts/weapons/disketten.gd"),
	"kaffeetasse": preload("res://scripts/weapons/kaffeetasse.gd"),
	"bluescreen": preload("res://scripts/weapons/bluescreen.gd"),
	"zwangsupdate": preload("res://scripts/weapons/zwangsupdate.gd"),
	"shell_skript": preload("res://scripts/weapons/shell_skript.gd"),
	"abschreibung": preload("res://scripts/weapons/abschreibung.gd"),
	"aktenordner": preload("res://scripts/weapons/aktenordner.gd"),
	"grafikkarte": preload("res://scripts/weapons/grafikkarte.gd"),
	"risikomatrix": preload("res://scripts/weapons/risikomatrix.gd"),
	"namensschild": preload("res://scripts/weapons/namensschild.gd"),
	"tacker": preload("res://scripts/weapons/tacker.gd"),
	"laserpointer": preload("res://scripts/weapons/laserpointer.gd"),
	"haftnotizen": preload("res://scripts/weapons/haftnotizen.gd"),
	"phishing": preload("res://scripts/weapons/phishing.gd"),
	"standup": preload("res://scripts/weapons/standup.gd"),
	"deadline": preload("res://scripts/weapons/deadline.gd"),
	"saugroboter": preload("res://scripts/weapons/saugroboter.gd"),
	"hypetrain": preload("res://scripts/weapons/hypetrain.gd"),
	"stechuhr": preload("res://scripts/weapons/stechuhr.gd"),
	"abwerben": preload("res://scripts/weapons/abwerben.gd"),
	"tonerspur": preload("res://scripts/weapons/tonerspur.gd"),
	"sprinkleranlage": preload("res://scripts/weapons/sprinkleranlage.gd"),
	"feueralarm": preload("res://scripts/weapons/feueralarm.gd"),
	"stressball": preload("res://scripts/weapons/stressball.gd"),
}

## Was es beim Aufstieg gibt, wenn nichts mehr auszubauen ist; man kann es immer wieder nehmen
const EXTRAS := {
	"ueberstunden": {"name": "Mehrarbeit", "text": "+4 % Schaden für diese Runde", "icon": "uhr"},
	"teamevent": {"name": "Teamevent", "text": "+10 % max. Leben für diese Runde", "icon": "herz"},
	"cache": {"name": "Spesenabrechnung", "text": "+%d Token-Cache", "icon": "cache"},
	"pizza": {"name": "Pizza", "text": "+30 Leben", "icon": "pizza"},
}

var game: Game
var player: Player
var weapons: Array[Weapon] = []
## Gegenstand → Stufe
var passives := {}


func _init(game_: Game, player_: Player) -> void:
	game = game_
	player = player_


## Trefferquellen je Figur: mehr als Plätze, weil eine Fusion zwei Waffen in einem Platz hält
const BLOCK := 12


## Trefferquelle einer Waffe: je Figur ein eigener Block, damit sich die Waffen verschiedener Figuren
## nicht gegenseitig sperren.
static func source_for(player_index: int, slot: int) -> int:
	return player_index * BLOCK + slot


func add_weapon(id: String) -> Weapon:
	var weapon: Weapon = WEAPON_SCRIPTS[id].new()
	weapon.setup(game, id, _free_source(), player)
	weapons.append(weapon)
	game.add_weapon_node(weapon)
	return weapon


## Die erste Quelle im Block der Figur, die keine ihrer Waffen benutzt (auch nicht in einer Fusion).
func _free_source() -> int:
	var used := {}
	for owned in all_weapons():
		used[owned.source] = true
	for slot in BLOCK:
		if not used.has(source_for(player.index, slot)):
			return source_for(player.index, slot)
	return source_for(player.index, BLOCK - 1)


## Eine Waffe, die die Figur hat, auch wenn sie in einer Fusion steckt.
func weapon(id: String) -> Weapon:
	for owned in all_weapons():
		if owned.id == id:
			return owned
	return null


## Eine Waffe in einem eigenen Platz (nicht in einer Fusion).
func _slot_weapon(id: String) -> Weapon:
	for owned in weapons:
		if owned.id == id and not owned is Fusion:
			return owned
	return null


## Alle Waffen der Figur, die in Fusionen eingeschlossen.
func all_weapons() -> Array[Weapon]:
	var result: Array[Weapon] = []
	for owned in weapons:
		if owned is Fusion:
			result.append_array((owned as Fusion).parts)
		else:
			result.append(owned)
	return result


func passive_level(id: String) -> int:
	return int(passives.get(id, 0))


## Kann diese Waffe beim Aufstieg neu dazukommen? Die eigene Startwaffe immer, sonst je nach Game.arsenal: alle,
## nur die offenen von Anfang an (Skills.OPEN_WEAPONS) oder dazu, was die Figur beschafft hat (in ihren skills).
## Jede Figur hat ihren eigenen Pool, im Koop also auch verschiedene.
func in_pool(id: String) -> bool:
	return id == str(player.hero.get("weapon", "")) or Skills.in_arsenal(id, player.skills, game.arsenal)


## Kann dieser Gegenstand beim Aufstieg neu dazukommen? Alle bis auf die geheimen; das Offshore-Konto nur, wenn es
## gefunden ist und die Runde echt ist (Game.offshore_open, main.gd).
func passive_in_pool(id: String) -> bool:
	if id in Items.SECRET_PASSIVES:
		return game.offshore_open
	return true


## Angebote für einen Stufenaufstieg: Upgrades für Vorhandenes und Neues aus dem Pool der Figur (in_pool), solange
## Plätze frei sind; reicht das nicht, füllen Extras auf (am Ende einer Runde also nicht nur Pizza). Die Extras stehen
## immer unten (upgrades_first, seit 0.33).
func choices(count: int) -> Array[Dictionary]:
	var pool := _pool()
	var picked: Array[Dictionary] = []
	# Solange die Figur weniger als drei Waffen hat, ist immer eine neue dabei
	if weapons.size() < 3:
		var fresh: Array[int] = []
		for k in pool.size():
			if pool[k]["type"] == "weapon" and int(pool[k]["level"]) == 1:
				fresh.append(k)
		if not fresh.is_empty():
			var k := fresh[game.rng.randi_range(0, fresh.size() - 1)]
			picked.append(pool[k])
			pool.remove_at(k)
	while picked.size() < count and not pool.is_empty():
		var total := 0.0
		for option in pool:
			total += float(option["weight"])
		var roll := game.rng.randf() * total
		for k in pool.size():
			roll -= float(pool[k]["weight"])
			if roll <= 0.0 or k == pool.size() - 1:
				picked.append(pool[k])
				pool.remove_at(k)
				break
	var extras: Array = extra_ids()
	while picked.size() < count and not extras.is_empty():
		picked.append({"type": "extra", "id": extras.pop_at(game.rng.randi_range(0, extras.size() - 1)), "level": 0})
	for k in range(picked.size() - 1, 0, -1):
		var other := game.rng.randi_range(0, k)
		var swap := picked[k]
		picked[k] = picked[other]
		picked[other] = swap
	picked = upgrades_first(picked)
	for option in picked:
		describe(option)
	_dream(picked)
	for option in picked:
		if option.has("dream"):
			describe(option)
	return picked


## Singularität ab Temperatur 1,5 (TemperatureRule.fake_offer): ein Angebot (keins der Extras) ist halluziniert. Eigener
## Zufall der Regel, der Rundenzufall bleibt, wie er war.
func _dream(picked: Array[Dictionary]) -> void:
	var temperature := game.temperature
	if temperature == null or picked.size() < 2 or not temperature.fake_offer():
		return
	var real: Array[int] = []
	for k in picked.size():
		if picked[k]["type"] != "extra":
			real.append(k)
	if real.is_empty():
		return
	picked[real[temperature.rng.randi_range(0, real.size() - 1)]]["dream"] = true
	temperature.offers += 1


## Was ein halluziniertes Angebot wirklich bringt: ein zufälliges anderes Upgrade aus dem Pool (gewichtet wie choices),
## ohne das angebotene; gibt es keins, ein Extra. Nie leer.
func surprise(offered: Dictionary) -> Dictionary:
	var rng := game.temperature.rng if game.temperature != null else game.rng
	var pool: Array[Dictionary] = []
	for option in _pool():
		if option["type"] != offered["type"] or option["id"] != offered["id"]:
			pool.append(option)
	var real: Dictionary = {}
	if not pool.is_empty():
		var total := 0.0
		for option in pool:
			total += float(option["weight"])
		var roll := rng.randf() * total
		for k in pool.size():
			roll -= float(pool[k]["weight"])
			if roll <= 0.0 or k == pool.size() - 1:
				real = pool[k]
				break
	else:
		var extras: Array = extra_ids().filter(func(id: String) -> bool: return id != offered["id"])
		if extras.is_empty():
			extras = extra_ids()
		real = {"type": "extra", "id": extras[rng.randi_range(0, extras.size() - 1)], "level": 0}
	return describe(real)


## Pool der Angebote: Upgrades für Vorhandenes und Neues (in_pool), solange Plätze frei sind, je mit Gewicht. Würfelt nicht.
func _pool() -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	# Auch die Teile einer Fusion: Die aus dem Aktenkoffer sind ausgebaut (nichts zu bieten), die aus einem Merge-Request
	# (Fusion.early) wachsen weiter
	for owned in all_weapons():
		if not owned.evolved and owned.level < owned.max_level():
			pool.append({"type": "weapon", "id": owned.id, "level": owned.level + 1, "weight": 1.3})
	for id in passives:
		if passive_level(id) < int(Items.PASSIVES[id]["max"]):
			pool.append({"type": "passive", "id": id, "level": passive_level(id) + 1, "weight": 1.0})
	if weapons.size() < weapon_slots():
		for id in Items.WEAPONS:
			if weapon(id) == null and in_pool(id):
				pool.append({"type": "weapon", "id": id, "level": 1, "weight": 1.0})
	if passives.size() < Items.PASSIVE_SLOTS:
		for id in Items.PASSIVES:
			if not passives.has(id) and passive_in_pool(id):
				pool.append({"type": "passive", "id": id, "level": 1, "weight": 0.8})
	return pool


## Waffen und Gegenstände oben, Extras (Füllsel wie Pizza) unten (Wunsch von chrizz, 0.33); innerhalb jeder Gruppe bleibt
## die gewürfelte Reihenfolge. Würfelt selbst nichts, der Spielzufall läuft wie vorher.
static func upgrades_first(offers: Array[Dictionary]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for option in offers:
		if option["type"] != "extra":
			result.append(option)
	for option in offers:
		if option["type"] == "extra":
			result.append(option)
	return result


## Name, Bildzeichen, Hinweis (neu oder Stufe) und Text für die Anzeige.
func describe(option: Dictionary) -> Dictionary:
	var id: String = option["id"]
	var level: int = option["level"]
	match option["type"]:
		"weapon":
			option["name"] = Lang.t(Items.WEAPONS[id]["name"])
			option["icon"] = id
			option["badge"] = Lang.t("Neu!") if level == 1 else Lang.t("Stufe %d") % level
			option["text"] = Lang.t(Items.WEAPONS[id]["text"]) if level == 1 else WEAPON_SCRIPTS[id].describe(level)
			var partner := _fusion_partner(id)
			if partner != "" and _slot_weapon(partner) != null:
				option["text"] += Lang.t(" · Fusion mit %s") % Lang.t(Items.WEAPONS[partner]["name"])
		"passive":
			option["name"] = Lang.t(Items.PASSIVES[id]["name"])
			option["icon"] = id
			option["badge"] = Lang.t("Neu!") if level == 1 else Lang.t("Stufe %d") % level
			option["text"] = Lang.t(Items.PASSIVES[id]["text"])
			# Entwickelt er eine eigene Waffe (das RAM-Upgrade etwa die Kaffeetasse und die Risikomatrix): die erste
			for partner in Items.passive_partners_of(id):
				var owner := _slot_weapon(partner)
				if level == 1 and owner != null and not owner.evolved:
					option["text"] += Lang.t(" · entwickelt %s") % Lang.t(Items.WEAPONS[partner]["name"])
					break
			var set_id := Items.set_of(id)
			if level == 1 and set_id != "":
				option["text"] += " · %s %d/3" % [Lang.t(Items.SETS[set_id]["name"]), set_count(set_id) + 1]
		"fusion":
			option["name"] = Lang.t(Items.FUSIONS[id]["name"])
			option["icon"] = id
			option["badge"] = Lang.t("Fusion!")
			option["text"] = Lang.t(Items.FUSIONS[id]["text"])
		"evolution":
			option["name"] = Lang.t(Items.EVOLUTIONS[id]["name"])
			option["icon"] = id
			option["badge"] = Lang.t("Entwicklung!")
			option["text"] = Lang.t(Items.EVOLUTIONS[id]["text"])
		"extra":
			var info: Dictionary = EXTRAS[id]
			option["name"] = Lang.t(info["name"])
			option["icon"] = info["icon"]
			option["badge"] = Lang.t("Extra")
			option["text"] = Lang.t(info["text"])
			if id == "cache":
				option["amount"] = option.get("amount", cache_bonus())
				option["text"] = Lang.t(info["text"]) % int(option["amount"])
	# Singularität: halluziniertes Angebot (_dream), mit „?“ markiert; was es bringt, entscheidet erst apply (surprise)
	if option.get("dream", false):
		option["name"] = "? %s ?" % option["name"]
		option["badge"] = Lang.t("Halluziniert?")
		option["text"] = Lang.t("Vielleicht gibt es das gar nicht. Gewählt bekommst du ein zufälliges anderes Upgrade.")
	return option


## Wie viele Waffen die Figur tragen kann: Items.WEAPON_SLOTS, im Tagesauftrag „Nur eine Waffe“ nur die Startwaffe.
func weapon_slots() -> int:
	return 1 if game.rule("eine_waffe") else Items.WEAPON_SLOTS


## Extras, die es geben kann (Aufstieg, Koffer); im Tagesauftrag „Diät“ ohne Pizza.
func extra_ids() -> Array:
	return EXTRAS.keys().filter(func(id: String) -> bool: return not (id == "pizza" and game.rule("keine_pizza")))


## Spesenabrechnung beim Aufstieg: je später in der Runde, desto mehr Token-Cache; in Überstunden bleibt es beim Betrag
## von 17 Uhr (sonst brächte jede Spesenabrechnung nach einer Stunde Überstunden 65 und lohnte das Bleiben).
func cache_bonus() -> int:
	return 5 + int(minf(game.time, Game.RUN_LENGTH) / 60.0)


## Gilt ein Angebot noch? Online läuft die Runde beim Wählen weiter, ein Koffer kann inzwischen ausgebaut haben, was
## angeboten war. Bringt die Stufe auf den neuesten Stand (eine über der jetzigen); false, wenn es nichts mehr
## auszubauen gibt oder kein Platz mehr frei ist.
func refresh(option: Dictionary) -> bool:
	var id: String = option["id"]
	match option["type"]:
		"weapon":
			var owned := weapon(id)
			if owned == null:
				if weapons.size() >= weapon_slots():
					return false
				option["level"] = 1
			elif owned.evolved or owned.level >= owned.max_level():
				return false
			else:
				option["level"] = owned.level + 1
		"passive":
			if passives.has(id):
				if passive_level(id) >= int(Items.PASSIVES[id]["max"]):
					return false
				option["level"] = passive_level(id) + 1
			elif passives.size() >= Items.PASSIVE_SLOTS:
				return false
			else:
				option["level"] = 1
	return true


func apply(option: Dictionary) -> void:
	# Singularität: Ein halluziniertes Angebot bringt ein zufälliges anderes Upgrade (surprise)
	if option.get("dream", false):
		var real := surprise(option)
		if game.temperature != null:
			game.temperature.taken += 1
		game.announce(Lang.t("Halluziniert! Stattdessen: %s") % str(real["name"]))
		apply(real)
		return
	var id: String = option["id"]
	match option["type"]:
		"weapon":
			if int(option["level"]) == 1:
				add_weapon(id)
			else:
				weapon(id).level_up()
		"passive":
			passives[id] = int(option["level"])
			# Offshore-Konto: Ab jetzt laufen die Zinsen (Game.offshore_interest)
			if id == "offshore" and game.offshore_from < 0.0:
				game.offshore_from = game.time
				game.announce(Lang.t("Offshore-Konto eröffnet: Die Zinsen laufen."))
			var set_id := Items.set_of(id)
			if int(option["level"]) == 1 and set_id != "" and set_count(set_id) == 3:
				game.announce_fmt("Set komplett: %s!", [Items.SETS[set_id]["name"]])
				game.flash(Color(0.35, 0.85, 1.0, 0.3))
				Sfx.play("levelup", 1.25)
		"evolution":
			weapon(Items.EVOLUTIONS[id]["from"]).evolve()
		"fusion":
			fuse(id)
		"extra":
			match id:
				"pizza":
					game.counters["pizzas"] += 1
					game.heal(30.0, true, player)
				"cache":
					game.add_cache(float(option.get("amount", cache_bonus())))
				_:
					player.extras[id] = int(player.extras.get(id, 0)) + 1
	recompute()


## Aktenkoffer: zuerst eine mögliche Entwicklung, dann eine Fusion, sonst Upgrades für Vorhandenes (neue Waffen
## bringt er nie, also auch keine außerhalb des Pools).
func chest_rewards(count: int) -> Array[Dictionary]:
	var rewards: Array[Dictionary] = []
	for k in count:
		var evolution := available_evolution()
		var fusion := available_fusion()
		var option: Dictionary
		if evolution != "":
			option = {"type": "evolution", "id": evolution, "level": 1}
		elif fusion != "":
			option = {"type": "fusion", "id": fusion, "level": 1}
		else:
			var pool: Array[Dictionary] = []
			for owned in all_weapons():
				if not owned.evolved and owned.level < owned.max_level():
					pool.append({"type": "weapon", "id": owned.id, "level": owned.level + 1})
			for id in passives:
				if passive_level(id) < int(Items.PASSIVES[id]["max"]):
					pool.append({"type": "passive", "id": id, "level": passive_level(id) + 1})
			if pool.is_empty():
				var extras: Array = extra_ids()
				option = {"type": "extra", "id": extras[game.rng.randi_range(0, extras.size() - 1)], "level": 0}
				# Ohne eigene Wahl: zählt nicht gegen den Erfolg „Diät“
				if option["id"] == "pizza":
					game.counters["pizzas_auto"] += 1
			else:
				option = pool[game.rng.randi_range(0, pool.size() - 1)]
		describe(option)
		apply(option)
		rewards.append(option)
	return rewards


## Eine Waffe auf höchster Stufe, deren Partner die Figur hat und die noch nicht entwickelt ist. Die Teile einer Fusion aus
## dem Aktenkoffer bleiben, wie sie sind (die Fusion ist fertig); die einer unfertigen Fusion (Fusion.early, Merge-Request)
## lassen sich entwickeln, sobald sie ausgebaut sind.
func available_evolution() -> String:
	for owned in all_weapons():
		if owned.evolved or owned.level < owned.max_level() or (owned.fused and not _in_early_fusion(owned)):
			continue
		var info: Dictionary = Items.WEAPONS[owned.id]
		if passives.has(info["partner"]):
			return info["evolution"]
	return ""


## Zwei ausgebaute Waffen in eigenen Plätzen, die zusammen eine Fusion ergeben.
func available_fusion() -> String:
	for id in Items.FUSIONS:
		var pair: Array = Items.FUSIONS[id]["from"]
		var first := _slot_weapon(pair[0])
		var second := _slot_weapon(pair[1])
		if first != null and second != null and first.complete() and second.complete():
			return id
	return ""


## Zwei Waffen in eigenen Plätzen, die zusammen eine Fusion ergeben, ausgebaut oder nicht (der Merge-Request, MergeFund, braucht
## kein ausgebautes Paar). Gibt es mehrere Paare, das mit den höchsten Stufen (pair_score), bei Gleichstand das erste in
## Items.FUSIONS; leer ohne Paar.
func available_pair() -> String:
	var best := ""
	var best_score := -1.0
	for id in Items.FUSIONS:
		var pair: Array = Items.FUSIONS[id]["from"]
		var first := _slot_weapon(pair[0])
		var second := _slot_weapon(pair[1])
		if first == null or second == null:
			continue
		var score := pair_score(first) + pair_score(second)
		if score > best_score:
			best_score = score
			best = id
	return best


## Wie weit eine Waffe ist, für die Wahl des Paares (available_pair): die Stufe, eine Entwicklung zählt einen halben Schritt
## mehr als die höchste Stufe.
static func pair_score(weapon: Weapon) -> float:
	return float(weapon.level) + (0.5 if weapon.evolved else 0.0)


## Steckt diese Waffe in einer unfertigen Fusion (Fusion.early)?
func _in_early_fusion(weapon: Weapon) -> bool:
	for owned in weapons:
		if owned is Fusion and weapon in (owned as Fusion).parts:
			return (owned as Fusion).early
	return false


## Zwei Waffen verschmelzen: Sie verlassen ihre Plätze und laufen in der Fusion weiter, die den Platz
## der ersten bekommt; der zweite wird frei.
func fuse(id: String) -> Fusion:
	var pair: Array = Items.FUSIONS[id]["from"]
	var first := _slot_weapon(pair[0])
	var second := _slot_weapon(pair[1])
	if first == null or second == null:
		return null
	var fusion := Fusion.new()
	fusion.setup(game, id, -1, player)
	fusion.join(first, second)
	var at := weapons.find(first)
	weapons.erase(first)
	weapons.erase(second)
	weapons.insert(mini(at, weapons.size()), fusion)
	game.add_weapon_node(fusion)
	return fusion


func _fusion_partner(weapon_id: String) -> String:
	var fusion := Items.fusion_of(weapon_id)
	if fusion == "":
		return ""
	for other in Items.FUSIONS[fusion]["from"]:
		if other != weapon_id:
			return other
	return ""


## Wie viele Gegenstände eines Sets die Figur hat.
func set_count(set_id: String) -> int:
	var count := 0
	for part in Items.SETS[set_id]["parts"]:
		if passives.has(part):
			count += 1
	return count


## Vollständige Büro-Sets.
func complete_sets() -> Array:
	return Items.SETS.keys().filter(func(id: String) -> bool: return set_count(id) == 3)


## Zuschlag auf einen Wert aus allen vollständigen Sets.
func set_bonus(stat: String) -> float:
	var total := 0.0
	for id in complete_sets():
		total += float(Items.SETS[id]["bonus"].get(stat, 0.0))
	return total


## Werte der Spielfigur: Startwerte (Characters) plus Gegenstände plus Vorteile der Karte plus
## Weiterbildung (Skills) plus Extras aus dieser Runde plus vollständige Büro-Sets plus Auren der Praktikanten (InternAura).
func recompute() -> void:
	var p := player
	var hero := player.hero
	var s := player.skills
	var overtime := int(player.extras.get("ueberstunden", 0))
	var team := int(player.extras.get("teamevent", 0))
	p.might = 1.0 + float(hero.get("might", 0.0)) + 0.1 * passive_level("admin_rechte") + Skills.bonus(s, "might") + 0.04 * overtime + set_bonus("might")
	# Untergrenze, sonst feuern Waffen mit allem zusammen mehr als dreimal so oft
	p.cooldown = maxf(0.4, 1.0 - float(hero.get("cooldown", 0.0)) - 0.08 * passive_level("tastatur") - Skills.bonus(s, "cooldown") - set_bonus("cooldown") - InternAura.bonus(game, "cooldown"))
	p.amount = int(hero.get("amount", 0)) + passive_level("zweiter_monitor")
	p.area = 1.0 + float(hero.get("area", 0.0)) + 0.1 * passive_level("ram") + Skills.bonus(s, "area") + set_bonus("area")
	p.move_mult = float(hero.get("move", 1.0)) + 0.1 * passive_level("mate") + Skills.bonus(s, "move") + InternAura.bonus(game, "speed")
	p.armor = float(hero.get("armor", 0.0)) + passive_level("kopfhoerer") + Skills.bonus(s, "armor") + set_bonus("armor")
	var old_max := p.max_hp
	p.max_hp = float(hero.get("hp", Player.BASE_HP)) * (1.0 + 0.2 * passive_level("ergo_stuhl") + Skills.bonus(s, "max_hp") + 0.1 * team)
	if p.max_hp > old_max:
		p.hp += p.max_hp - old_max
	p.hp = minf(p.hp, p.max_hp)
	p.recovery = float(hero.get("recovery", 0.0)) + 0.2 * passive_level("kaffeemaschine") + Skills.bonus(s, "recovery") + set_bonus("recovery") + InternAura.bonus(game, "heal")
	p.magnet = Player.BASE_MAGNET * (1.0 + float(hero.get("magnet", 0.0)) + 0.25 * passive_level("wlan_repeater") + Skills.bonus(s, "magnet") + InternAura.bonus(game, "magnet"))
	p.luck = 1.0 + float(hero.get("luck", 0.0)) + float(game.map.get("luck", 0.0)) + 0.1 * passive_level("quietscheente") + Skills.bonus(s, "luck") + set_bonus("luck") + InternAura.bonus(game, "luck")
	p.growth = 1.0 + float(hero.get("growth", 0.0)) + float(game.map.get("growth", 0.0)) + 0.08 * passive_level("prompt") + Skills.bonus(s, "growth") + set_bonus("growth")
	p.duration = 1.0 + float(hero.get("duration", 0.0)) + 0.1 * passive_level("uptime") + set_bonus("duration")
