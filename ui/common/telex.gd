class_name Telex
## Vietnamese Telex typing done by the game itself, so text fields never need
## the OS input method (ibus/Unikey via XIM swallows game keys on Linux).
##   aa=â  aw=ă  ee=ê  oo=ô  ow=ơ  uw=ư  w=ư  dd=đ
##   s=sắc  f=huyền  r=hỏi  x=ngã  j=nặng  z=remove tone
## Typing the same tone key twice undoes it and keeps the letter ("ross" -> "ros").

const VOWELS := "aăâeêioôơuưy"
const MARKED := "ăâêôơư"
const TONE_KEYS := "sfrxj"
## base vowel -> [sắc, huyền, hỏi, ngã, nặng]
const TONED := {
	"a": "áàảãạ", "ă": "ắằẳẵặ", "â": "ấầẩẫậ", "e": "éèẻẽẹ", "ê": "ếềểễệ",
	"i": "íìỉĩị", "o": "óòỏõọ", "ô": "ốồổỗộ", "ơ": "ớờởỡợ", "u": "úùủũụ",
	"ư": "ứừửữự", "y": "ýỳỷỹỵ",
}


## Converts the keystrokes of ONE word ("vieejt") into text ("việt").
static func convert_word(keys: String) -> String:
	var letters: Array[String] = []
	var tone := 0  # 0 none, 1..5 = s f r x j
	for k in keys:
		var lower := k.to_lower()
		var upper := k != lower
		var last := letters[-1].to_lower() if not letters.is_empty() else ""
		if lower == "d" and last == "d":
			letters[-1] = _case("đ", letters[-1] != "d")
		elif lower in ["a", "e", "o"] and last == lower:
			letters[-1] = _case({"a": "â", "e": "ê", "o": "ô"}[lower], letters[-1] != last)
		elif lower == "w" and _apply_w(letters):
			pass
		elif lower == "w":
			letters.append(_case("ư", upper))
		elif TONE_KEYS.contains(lower) and _has_vowel(letters):
			var t := TONE_KEYS.find(lower) + 1
			if tone == t:
				tone = 0
				letters.append(k)
			else:
				tone = t
		elif lower == "z" and tone != 0:
			tone = 0
		else:
			letters.append(k)
	var out := letters
	if tone != 0:
		var i := _tone_index(letters)
		if i >= 0:
			out = letters.duplicate()
			var base := letters[i].to_lower()
			out[i] = _case(TONED[base][tone - 1], letters[i] != base)
	return "".join(out)


## Converts a whole line, word by word (spaces kept).
static func convert_text(keys: String) -> String:
	var parts := keys.split(" ")
	for i in parts.size():
		parts[i] = convert_word(parts[i])
	return " ".join(parts)


static func _case(c: String, upper: bool) -> String:
	return c.to_upper() if upper else c


static func _has_vowel(letters: Array[String]) -> bool:
	for l in letters:
		if VOWELS.contains(l.to_lower()):
			return true
	return false


## 'w' marks the last vowel group: u+o -> ươ, else the nearest a / o / u.
## False when there is nothing to mark (then 'w' itself becomes ư).
static func _apply_w(letters: Array[String]) -> bool:
	var i := letters.size() - 1
	while i >= 0 and not VOWELS.contains(letters[i].to_lower()):
		i -= 1  # skip final consonants: "tranw" -> "trăn"
	while i >= 0 and VOWELS.contains(letters[i].to_lower()):
		var l := letters[i].to_lower()
		if l == "o" and i > 0 and letters[i - 1].to_lower() == "u":
			letters[i - 1] = _case("ư", letters[i - 1] != "u")
			letters[i] = _case("ơ", letters[i] != "o")
			return true
		if l in ["a", "o", "u"]:
			letters[i] = _case({"a": "ă", "o": "ơ", "u": "ư"}[l], letters[i] != l)
			return true
		i -= 1
	return false


## Where the tone mark goes (modern rules, simplified).
static func _tone_index(letters: Array[String]) -> int:
	var lower: Array[String] = []
	for l in letters:
		lower.append(l.to_lower())
	# vowel cluster
	var start := -1
	var end := -1
	for i in lower.size():
		if VOWELS.contains(lower[i]):
			if start < 0:
				start = i
			end = i
		elif start >= 0:
			break
	if start < 0:
		return -1
	# "qu" / "gi" + vowel: the u / i belongs to the consonant
	if end > start and start > 0 and ((lower[start] == "u" and lower[start - 1] == "q") or (lower[start] == "i" and lower[start - 1] == "g")):
		start += 1
	for i in range(end, start - 1, -1):
		if MARKED.contains(lower[i]):
			return i
	if start == end:
		return start
	if end < lower.size() - 1:
		return end  # final consonant: "toán", "hoàng"
	var n := end - start + 1
	return start + 1 if n >= 3 else start
