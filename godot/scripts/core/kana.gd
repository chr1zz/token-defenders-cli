class_name Kana
## Romaji → Kana für die Bildschirmtastatur auf Japanisch (PadKeyboard), ohne Kanji: wie die Eingabe am PC, Buchstaben
## sammeln sich, bis sie eine Silbe ergeben (ka → か, kya → きゃ, shi und si → し). Doppelte Konsonanten geben ein kleines
## っ (kk → っk), n vor einem Konsonanten und n' geben ん, x oder l davor kleine Kana (xa → ぁ, xtu → っ). nn gibt ん, vor
## einem Vokal oder y aber ん und die Silbe mit n (konnichiha → こんにちは, sannin → さんにん; ん und あ: n'a). Was zu
## nichts passt, bleibt als Buchstabe stehen. Katakana entstehen aus Hiragana (katakana).

const VOWELS := "aiueo"
## Konsonanten, die sich verdoppelt zu っ machen (n nicht: nn ist ん)
const DOUBLE := "bcdfghjkmpqrstvwxyz"

const TABLE := {
	"a": "あ", "i": "い", "u": "う", "e": "え", "o": "お",
	"ka": "か", "ki": "き", "ku": "く", "ke": "け", "ko": "こ", "kya": "きゃ", "kyu": "きゅ", "kyo": "きょ",
	"ca": "か", "ci": "し", "cu": "く", "ce": "せ", "co": "こ",
	"qa": "くぁ", "qi": "くぃ", "qe": "くぇ", "qo": "くぉ",
	"ga": "が", "gi": "ぎ", "gu": "ぐ", "ge": "げ", "go": "ご", "gya": "ぎゃ", "gyu": "ぎゅ", "gyo": "ぎょ",
	"sa": "さ", "si": "し", "shi": "し", "su": "す", "se": "せ", "so": "そ",
	"sha": "しゃ", "shu": "しゅ", "she": "しぇ", "sho": "しょ", "sya": "しゃ", "syu": "しゅ", "sye": "しぇ", "syo": "しょ",
	"za": "ざ", "zi": "じ", "ji": "じ", "zu": "ず", "ze": "ぜ", "zo": "ぞ",
	"ja": "じゃ", "ju": "じゅ", "je": "じぇ", "jo": "じょ", "jya": "じゃ", "jyu": "じゅ", "jye": "じぇ", "jyo": "じょ",
	"zya": "じゃ", "zyu": "じゅ", "zye": "じぇ", "zyo": "じょ",
	"ta": "た", "ti": "ち", "chi": "ち", "tu": "つ", "tsu": "つ", "te": "て", "to": "と",
	"cha": "ちゃ", "chu": "ちゅ", "che": "ちぇ", "cho": "ちょ", "tya": "ちゃ", "tyu": "ちゅ", "tye": "ちぇ", "tyo": "ちょ",
	"cya": "ちゃ", "cyu": "ちゅ", "cye": "ちぇ", "cyo": "ちょ",
	"tsa": "つぁ", "tsi": "つぃ", "tse": "つぇ", "tso": "つぉ", "thi": "てぃ", "thu": "てゅ", "twu": "とぅ",
	"da": "だ", "di": "ぢ", "du": "づ", "de": "で", "do": "ど", "dya": "ぢゃ", "dyu": "ぢゅ", "dyo": "ぢょ",
	"dhi": "でぃ", "dhu": "でゅ", "dwu": "どぅ",
	"na": "な", "ni": "に", "nu": "ぬ", "ne": "ね", "no": "の", "nya": "にゃ", "nyu": "にゅ", "nyo": "にょ",
	"xn": "ん",
	"ha": "は", "hi": "ひ", "hu": "ふ", "fu": "ふ", "he": "へ", "ho": "ほ", "hya": "ひゃ", "hyu": "ひゅ", "hyo": "ひょ",
	"fa": "ふぁ", "fi": "ふぃ", "fe": "ふぇ", "fo": "ふぉ", "fyu": "ふゅ",
	"ba": "ば", "bi": "び", "bu": "ぶ", "be": "べ", "bo": "ぼ", "bya": "びゃ", "byu": "びゅ", "byo": "びょ",
	"pa": "ぱ", "pi": "ぴ", "pu": "ぷ", "pe": "ぺ", "po": "ぽ", "pya": "ぴゃ", "pyu": "ぴゅ", "pyo": "ぴょ",
	"ma": "ま", "mi": "み", "mu": "む", "me": "め", "mo": "も", "mya": "みゃ", "myu": "みゅ", "myo": "みょ",
	"ya": "や", "yu": "ゆ", "ye": "いぇ", "yo": "よ",
	"ra": "ら", "ri": "り", "ru": "る", "re": "れ", "ro": "ろ", "rya": "りゃ", "ryu": "りゅ", "ryo": "りょ",
	"wa": "わ", "wi": "うぃ", "we": "うぇ", "wo": "を",
	"va": "ゔぁ", "vi": "ゔぃ", "vu": "ゔ", "ve": "ゔぇ", "vo": "ゔぉ",
	"xa": "ぁ", "xi": "ぃ", "xu": "ぅ", "xe": "ぇ", "xo": "ぉ", "xya": "ゃ", "xyu": "ゅ", "xyo": "ょ",
	"xtu": "っ", "xtsu": "っ", "xwa": "ゎ",
	"la": "ぁ", "li": "ぃ", "lu": "ぅ", "le": "ぇ", "lo": "ぉ", "lya": "ゃ", "lyu": "ゅ", "lyo": "ょ",
	"ltu": "っ", "ltsu": "っ", "lwa": "ゎ",
}
## Längster Schlüssel
const LONGEST := 4

## Alle echten Anfänge von Schlüsseln („ky“, „sh“, „xts“), einmal gebaut
static var _starts := {}


## Wandelt so viel vom Puffer wie möglich: [Kana, Rest]. Der Rest ist ein Anfang, der noch eine Silbe werden kann. Mit
## finish ist Schluss: ein einzelnes n wird ん, anderer Rest bleibt Buchstaben (beides im ersten Teil, Rest leer).
static func feed(buffer: String, finish := false) -> Array:
	if _starts.is_empty():
		for key: String in TABLE:
			for k in range(1, key.length()):
				_starts[key.left(k)] = true
	var out := ""
	var rest := buffer.to_lower()
	while not rest.is_empty():
		var matched := false
		for size in range(1, mini(LONGEST, rest.length()) + 1):
			if TABLE.has(rest.left(size)):
				out += TABLE[rest.left(size)]
				rest = rest.substr(size)
				matched = true
				break
		if matched:
			continue
		var first := rest[0]
		if rest.length() >= 2:
			var second := rest[1]
			if first == "n" and second == "'":
				out += "ん"
				rest = rest.substr(2)
				continue
			if first == "n" and second == "n":
				if rest.length() == 2:
					break
				out += "ん"
				var third := rest[2]
				rest = rest.substr(1 if VOWELS.contains(third) or third == "y" else 2)
				continue
			if first == "n" and not VOWELS.contains(second) and second != "y":
				out += "ん"
				rest = rest.substr(1)
				continue
			if first == second and DOUBLE.contains(first):
				out += "っ"
				rest = rest.substr(1)
				continue
		if _starts.has(rest):
			break
		# Passt zu nichts mehr: der erste Buchstabe bleibt, wie er ist
		out += first
		rest = rest.substr(1)
	if finish:
		out += "ん" if rest == "n" or rest == "nn" else rest
		rest = ""
	return [out, rest]


## Hiragana → Katakana (ぁ bis ゖ liegen 0x60 vor ァ bis ヶ), alles andere bleibt.
static func katakana(text: String) -> String:
	var out := ""
	for k in text.length():
		var code := text.unicode_at(k)
		out += String.chr(code + 0x60) if code >= 0x3041 and code <= 0x3096 else text[k]
	return out
