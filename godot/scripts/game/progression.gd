class_name Progression
## Tokens bis zur nächsten Stufe, wie in Vampire Survivors: 5 für die erste, dann je Stufe 8,5 mehr,
## später stärker (siehe unten). Seit 0.15 sind die ersten fünf Stufen billiger (EARLY), damit in
## der ersten Minute vier bis fünf Aufstiege kommen statt drei. Ab Stufe 6 je Stufe 9,5 mehr, ab 20 je 12, ab 40 je
## 15 (seit 0.17.20, Wunsch chrizz: „wieder etwas steiler“; 0.17 bis 0.17.19: 8,5, 11 und 14, bis 0.16: 10, 13 und 16,
## damals stieg der Autopilot nach Minute 6 kaum noch auf, weil Gegner auf Abstand fielen und mehr liegen blieb).

const EARLY := [4.0, 9.0, 15.0, 25.0, 38.0]


static func needed(level: int) -> float:
	if level <= EARLY.size():
		return EARLY[maxi(level, 1) - 1]
	if level < 20:
		return 5.0 + 9.5 * (level - 1)
	if level < 40:
		return needed(19) + 12.0 * (level - 19)
	return needed(39) + 15.0 * (level - 39)
