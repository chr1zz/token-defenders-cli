class_name Fmt
## Zahlen, Zeiten und Tokens in der eingestellten Sprache (Lang): Deutsch, Spanisch und Portugiesisch mit Tausenderpunkt,
## Dezimalkomma und 24-Stunden-Uhr, Englisch mit Tausenderkomma, Dezimalpunkt und AM/PM, Chinesisch mit Tausenderkomma,
## Dezimalpunkt und 24-Stunden-Uhr (Lang.point_numbers).

## Eine Spielsekunde sind 32 Sekunden Büro: 15 Minuten von 9 bis 17 Uhr.
const OFFICE_START := 9 * 3600
const OFFICE_PACE := 32.0


## Ganze Zahl mit Tausendertrennern: 12345 → „12.345“ bzw. „12,345“.
static func integer(value: float) -> String:
	var digits := str(int(value))
	var negative := digits.begins_with("-")
	if negative:
		digits = digits.substr(1)
	var separator := "," if Lang.point_numbers() else "."
	var out := ""
	while digits.length() > 3:
		out = separator + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if negative else "") + digits + out


## Kommazahl ohne überflüssige Nullen: 0.5 → „0,5“ bzw. „0.5“, 5.0 → „5“.
static func num(value: float, decimals: int = 2) -> String:
	var text := String.num(value, decimals)
	if text.contains("."):
		text = text.rstrip("0").rstrip(".")
	return text if Lang.point_numbers() else text.replace(".", ",")


## Vielfaches mit Malzeichen: 1.5 → „1,5×“ bzw. „1.5×“ (Tempo des Turbos).
static func factor(value: float) -> String:
	return num(value) + "×"


## Prozent mit Vorzeichen: 0.1 → „+10 %“ bzw. „+10%“, 0 → „±0 %“.
static func percent(share: float) -> String:
	var value := roundi(share * 100.0)
	var space := "" if Lang.point_numbers() else " "
	if value == 0:
		return "±0" + space + "%"
	return "%+d%s%%" % [value, space]


## Uhrzeit im Büro: 0 s → „09:00“ bzw. „9:00 AM“, 900 s → „17:00“ bzw. „5:00 PM“.
static func clock(seconds: float) -> String:
	var office := OFFICE_START + int(seconds * OFFICE_PACE)
	var hours := (office / 3600) % 24
	var minutes := (office / 60) % 60
	if Lang.english:
		var twelve := hours % 12
		return "%d:%02d %s" % [12 if twelve == 0 else twelve, minutes, "AM" if hours < 12 else "PM"]
	return "%02d:%02d" % [hours, minutes]


## Bürozeit bis Feierabend: 780 s (15:56 Uhr) → „1 Std. 4 Min.“ bzw. „1 h 4 min“, „1 小时 4 分钟“ oder „1時間4分“, unter einer Stunde
## nur Minuten.
static func office_left(seconds: float) -> String:
	var left := maxi(0, int((900.0 - seconds) * OFFICE_PACE) / 60)
	var hours := left / 60
	var minutes := left % 60
	if Lang.current == "zh":
		return "%d 小时 %d 分钟" % [hours, minutes] if hours > 0 else "%d 分钟" % maxi(1, minutes)
	if Lang.current == "ja":
		return "%d時間%d分" % [hours, minutes] if hours > 0 else "%d分" % maxi(1, minutes)
	if Lang.current != "de":
		return "%d h %d min" % [hours, minutes] if hours > 0 else "%d min" % maxi(1, minutes)
	return "%d Std. %d Min." % [hours, minutes] if hours > 0 else "%d Min." % maxi(1, minutes)


## Überstunden als Bürozeit nach 17 Uhr: 75 s → „40 Min.“ bzw. „40 min“, 300 s → „2 Std. 40 Min.“ bzw. „2 h 40 min“.
static func overtime(seconds: float) -> String:
	var total := maxi(0, int(seconds * OFFICE_PACE) / 60)
	var hours := total / 60
	var minutes := total % 60
	if Lang.current == "zh":
		return "%d 小时 %d 分钟" % [hours, minutes] if hours > 0 else "%d 分钟" % minutes
	if Lang.current == "ja":
		return "%d時間%d分" % [hours, minutes] if hours > 0 else "%d分" % minutes
	if Lang.current != "de":
		return "%d h %d min" % [hours, minutes] if hours > 0 else "%d min" % minutes
	return "%d Std. %d Min." % [hours, minutes] if hours > 0 else "%d Min." % minutes


## Spielzeit als Minuten und Sekunden: 75 → „01:15“.
static func elapsed(seconds: float) -> String:
	var whole := int(seconds)
	return "%02d:%02d" % [whole / 60, whole % 60]


## Gesammelte Tokens, ein Erfahrungspunkt sind tausend: 12.3 → „12K“, 1234 → „1,2 Mio.“ bzw. „1.2M“.
static func tokens(experience: float) -> String:
	var count := experience * 1000.0
	if count < 1000000.0:
		return "%sK" % integer(floorf(count / 1000.0))
	if count < 1000000000.0:
		var millions := num(floorf(count / 100000.0) / 10.0, 1)
		return {"de": millions + " Mio.", "es": millions + " M", "pt": millions + " mi"}.get(Lang.current, millions + "M")
	var billions := num(floorf(count / 100000000.0) / 10.0, 1)
	return {"de": billions + " Mrd.", "es": billions + " mil M", "pt": billions + " bi"}.get(Lang.current, billions + "B")
