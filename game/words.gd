extends RefCounted
## The language of the game. The Russian line stands in the code and is the key, words/en.po holds the English for it.
## Labels and buttons translate themselves. What is put together from pieces, counted or measured goes through here.

const ENGLISH := preload("res://game/words/en.po")
const FILE := "user://language.cfg"
## Where Russian is read more easily than English.
const NEAR := ["ru", "be", "kk", "ky", "uz", "tg"]

static var tongue := "ru"


static func _static_init() -> void:
	var file := ConfigFile.new()
	file.load(FILE)
	speak(file.get_value("language", "is", "ru" if OS.get_locale_language() in NEAR else "en"))


static func speak(which: String) -> void:
	tongue = which
	# Without a phrase book the lines stay as they are in the code.
	TranslationServer.remove_translation(ENGLISH)
	if which == "en":
		TranslationServer.add_translation(ENGLISH)
	TranslationServer.set_locale(which)


## The player's own choice, kept for the next time.
static func choose(which: String) -> void:
	var file := ConfigFile.new()
	file.set_value("language", "is", which)
	file.save(FILE)
	speak(which)


static func of(line: String) -> String:
	return TranslationServer.translate(line) if tongue != "ru" and line != "" else line


## A line with gaps. The words that go into them are translated too.
static func put(line: String, gaps: Variant) -> String:
	if gaps is Array:
		return of(line) % gaps.map(func(one: Variant) -> Variant: return of(one) if one is String else one)
	return of(line) % (of(gaps) if gaps is String else gaps)


## In the middle of a sentence.
static func low(line: String) -> String:
	return of(line).to_lower()


static func row(lines: Array) -> String:
	return ", ".join(lines.map(of))


## 1 кусочек, 2 кусочка, 5 кусочков; 1 piece, 2 pieces.
static func count(many: int, one: String, few: String, lots: String) -> String:
	var form := lots
	if tongue == "ru":
		if many % 10 == 1 and many % 100 != 11:
			form = one
		elif many % 10 in [2, 3, 4] and not many % 100 in [12, 13, 14]:
			form = few
	elif many == 1:
		form = one
	return of(form) % many


## 1,5 in Russian and 1.5 in English.
static func tenths(much: float) -> String:
	return ("%.1f" % much).replace(".", "," if tongue == "ru" else ".")
