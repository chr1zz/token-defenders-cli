class_name Fusion
extends Weapon
## Zwei Waffen in einem Platz (Items.FUSIONS): Beide laufen weiter wie bisher, stärker
## (Weapon.fused) und leicht golden getönt; der zweite Platz wird frei. Eine Fusion selbst trifft
## nichts und hat keine Trefferquelle, ihr Schaden ist der ihrer Teile.
##
## Aus dem Aktenkoffer kommt sie fertig: beide Teile ausgebaut, keine Stufen, keine Entwicklung mehr. Der Merge-Request weit
## draußen (MergeFund, Wunsch von chrizz, 30.11.2026) verschmilzt auch Waffen, die noch nicht ausgebaut sind (early): Deren
## Teile würden sonst für den Rest der Runde auf ihrer Stufe stehen bleiben (die Fusion gäbe keine Stufen mehr, Inventory
## bot nur Waffen in eigenen Plätzen an), eine Fusion aus zwei Waffen auf Stufe 1 wäre schwächer als jedes Paar, das man
## stehen lässt. Deshalb wachsen die Teile einer unfertigen Fusion weiter (Inventory.choices, chest_rewards) und lassen sich
## noch entwickeln (Inventory.available_evolution), bis auch sie ausgebaut sind. Die Stärke der Fusion (Weapon.FUSION_DAMAGE,
## FUSION_COOLDOWN) bleibt dieselbe: Sie ist ein Faktor auf die Werte der Teile und folgt deren Stufen ohnehin, ein kleinerer
## Faktor für schwache Teile machte die frühe Fusion schlechter als die späte, ein größerer zählte doppelt.

const TINT := Color(1.0, 0.92, 0.66)

var parts: Array[Weapon] = []
## Aus unfertigen Teilen verschmolzen (Merge-Request): Die Teile wachsen und entwickeln sich weiter. Eine Fusion aus dem
## Aktenkoffer ist fertig (false).
var early := false


func join(first: Weapon, second: Weapon) -> void:
	parts = [first, second]
	early = not (first.complete() and second.complete())
	for part in parts:
		part.fused = true
		part.modulate = TINT


func max_level() -> int:
	return 1


func display_id() -> String:
	return id


func display_name() -> String:
	return Lang.t(Items.FUSIONS[id]["name"])


func total_damage() -> float:
	var sum := 0.0
	for part in parts:
		sum += part.total_damage()
	return sum


func complete() -> bool:
	return true


func update(dt: float) -> void:
	for part in parts:
		part.update(dt)
