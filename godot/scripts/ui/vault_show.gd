class_name VaultShow
extends ChestShow
## Schließfach-Show: Beim ersten Sieg über den Yacht-Investor (Steueroase) lässt er statt des Koffers einen
## Schließfach-Koffer fallen (Game.vault_due, Pickups.VAULT), und statt der Koffer-Show läuft diese (Hud.show_chest mit
## vault). Derselbe Ablauf wie die Koffer-Show (Schlösser, Deckel, Goldlicht, Umdrehen), nur hält der Yacht-Investor in
## Kapitänsmütze den Koffer (yacht_show.png, gleiche Lagen wie chest_show.png), und als Erstes steigt der Schlüssel zum
## Bankschließfach auf: „Nummernkonto eröffnet!“, darunter, dass das Offshore-Konto ab jetzt im Pool der Gegenstände liegt.
## Danach der übrige Inhalt im Bogen links und rechts, dann das ChestPanel ohne den Schlüssel. Frei erfunden, keine Bank.

## Der Schlüssel in Bildpunkten, sein Platz in rewards (oben in der Mitte, die anderen links und rechts im Bogen)
const KEY := Vector2(28, 12)
const KEY_SLOT := 0
const SIDE_FROM := 40.0
const SIDE_TO := 90.0

## Was das Panel danach zeigt: der Inhalt des Koffers, ohne den Schlüssel
var contents: Array[Dictionary] = []


func _ready() -> void:
	super._ready()
	figure_sheet = Art.YACHT_SHOW


## Der Schlüssel vorn dazu, der Rest wie beim Koffer.
func play(rewards_: Array[Dictionary], who_: Player = null, cache_: int = 0) -> void:
	contents = rewards_
	var shown: Array[Dictionary] = [key_reward()]
	shown.append_array(rewards_)
	super.play(shown, who_, cache_)


## Das Offshore-Konto als Gegenstand der Show (nicht im Panel: Es liegt ab jetzt im Pool, nicht in der Ausrüstung).
static func key_reward() -> Dictionary:
	return {"type": "secret", "id": "offshore", "icon": "offshore", "name": Lang.t(Items.PASSIVES["offshore"]["name"]),
		"text": "", "badge": Lang.t("Ab jetzt im Pool der Gegenstände!")}


func _panel_rewards() -> Array[Dictionary]:
	return contents


## Unter dem Schlüssel steht, dass das Konto ab jetzt im Pool liegt, auch wenn die anderen Sachen ohne Zeile bleiben.
func _make_labels() -> void:
	super._make_labels()
	badges[KEY_SLOT].text = str(rewards[KEY_SLOT]["badge"])
	badges[KEY_SLOT].add_theme_color_override("font_color", UiTheme.GOLD)
	badges[KEY_SLOT].reset_size()


func _reveal() -> void:
	super._reveal()
	title.text = Lang.t("Nummernkonto eröffnet!")
	title_time = time


## Der Schlüssel landet mit Fanfare, die anderen wie beim Koffer.
func _land(k: int) -> void:
	if k != KEY_SLOT:
		super._land(k)
		return
	Sfx.play("levelup")
	Sfx.play("klimper")
	shake = maxf(shake, 0.7)
	flash = maxf(flash, 0.45)
	var unit := px / 3.0
	for n in 26:
		_spark(targets[k], Vector2.from_angle(TAU * n / 26.0) * rng.randf_range(80.0, 190.0) * unit, rng.randf_range(0.4, 0.8), 140.0 * unit, true)


func _special(k: int) -> bool:
	return k == KEY_SLOT or super._special(k)


## Der Schlüssel etwas kleiner als eine Entwicklung (er ist fast doppelt so breit wie ein Bildzeichen).
func _item_px(k: int) -> int:
	if k == KEY_SLOT:
		return px + 1 - (1 if size.y < 350.0 else 0)
	return super._item_px(k)


## Wie bei der Koffer-Show, nur der Schlüssel oben in der Mitte und die anderen Sachen links und rechts daneben im Bogen.
func _layout() -> void:
	super._layout()
	var rest := size.y - (FIGURE.y - CROP) * px
	var key_px := _item_px(KEY_SLOT)
	var top := maxf(44.0 + 7.0 * key_px, rest - 24.0 * px)
	targets[KEY_SLOT] = Vector2(roundf(stage_mid), roundf(top))
	var middle := rest + 30.0 * px
	var radius := Vector2(clampf(stage_wide * 0.5 - 16.0 * px - 30.0, 120.0, 90.0 * px), middle - top)
	var others := rewards.size() - 1
	var left := (others + 1) / 2
	for n in others:
		var on_left := n < left
		var count := left if on_left else others - left
		var index := n if on_left else n - left
		var share := 0.5 if count == 1 else float(index) / float(count - 1)
		var degrees := lerpf(SIDE_TO, SIDE_FROM, share) if on_left else lerpf(SIDE_FROM, SIDE_TO, share)
		var angle := deg_to_rad(degrees) * (-1.0 if on_left else 1.0)
		targets[n + 1] = Vector2(roundf(stage_mid + radius.x * sin(angle)), roundf(middle - radius.y * cos(angle)))


## Der Schlüssel steigt groß auf und glänzt; die anderen Sachen als Bildzeichen.
func _draw_reward(k: int, pose_: Array) -> void:
	if k != KEY_SLOT:
		super._draw_reward(k, pose_)
		return
	var since := time - item_times[k]
	var scale := lerpf(float(px), float(_item_px(k)), _ease_out(clampf(since / RISE, 0.0, 1.0)))
	if since >= RISE:
		scale = float(_item_px(k)) * float(pose_[2])
	var side := KEY * scale
	var rect := Rect2((Vector2(pose_[1]) - side * 0.5).round(), side.round())
	var glint := int(time * 2.5) % 2 == 0
	items.draw_texture_rect_region(Art.YACHT_SHOW, rect, Art.yacht_rect("schluessel_glanz" if glint else "schluessel"))
