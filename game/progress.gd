extends RefCounted
## How the cook grows. Stars of all dishes make ten levels, and every level opens something:
## a dish with the guest who orders it, a better knife, a heavier pot, better produce. Nothing is ever taken away.

const Book := preload("res://game/book.gd")
const Recipes := preload("res://game/recipes.gd")
const Story := preload("res://game/story.gd")
const Regulars := preload("res://game/regulars.gd")
const Words := preload("res://game/words.gd")

const FILE := "user://progress.json"
## Stars needed for each level.
const STARS := [0, 3, 8, 15, 24, 35, 48, 63, 80, 100]
const TITLES := ["Новичок", "Ученик", "Помощник повара", "Повар", "Старший повар", "Су-шеф", "Шеф", "Шеф ночной смены", "Мастер ножа", "Легенда квартала"]
## What comes with a level besides the dish: [picture, name, what it is good for].
const GIFTS := {
	1: [["knife0", "Простой нож", "тонко не режет и мнёт помидор"]],
	3: [["pot0", "Тонкая кастрюля", "быстро закипает и легко убегает"]],
	4: [["knife1", "Поварской нож", "ломтики вдвое тоньше"]],
	5: [["basket", "Фермерские продукты", "ярче, сочнее и вкуснее"]],
	6: [["pot1", "Толстая кастрюля", "греет ровно и прощает ошибки"]],
	7: [["pan1", "Чугунная сковорода", "почти не пригорает"]],
	8: [["basket", "Отборные продукты", "лучшее, что есть на рынке"]],
	9: [["knife2", "Японский нож", "ломтики почти прозрачные, помидор не мнётся"]],
	10: [["hat", "Колпак легенды", "весь квартал знает, где поесть ночью"], ["borscht", "Праздничный ужин", "когда соберутся все восемь гостей"]],
}
const KNIVES := ["простой", "поварской", "японский"]
const FRESH := ["Обычные", "Фермерские", "Отборные"]
const FRESH_LEVEL := [1, 5, 8]
const PRICE := [0, 5, 12]
## The shelf: salt and pepper never run out, everything else comes by the handful.
const ALWAYS := ["salt", "pepper"]
const HANDFUL := 3
const SPICE_PRICE := 3
## For the checks and the pictures: as if this level was reached. 0: the real one.
static var pretend := 0
## A build for trying the game out: the settings offer a short way to the last evening.
## It comes from `custom_features` in export_presets.cfg and must not be in the App Store, see docs/app-review.md.
static var trial := OS.has_feature("trial")


static func _read() -> Dictionary:
	if not FileAccess.file_exists(FILE):
		return {}
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return read if read is Dictionary else {}


static func _write(what: Dictionary) -> void:
	var all := _read()
	all.merge(what, true)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all))


static func level_of(stars: int) -> int:
	var level := 1
	for i in STARS.size():
		if stars >= STARS[i]:
			level = i + 1
	return level


static func level() -> int:
	return pretend if pretend else level_of(Book.stars())


## How much of the way to the next level is behind, 0 to 1.
static func way_up(stars: int) -> float:
	var now := level_of(stars)
	if now == STARS.size():
		return 1.0
	return float(stars - STARS[now - 1]) / (STARS[now] - STARS[now - 1])


## Whoever cooked a dish before there were levels keeps it.
static func open(recipe: Dictionary) -> bool:
	return level() >= recipe.level or Book.dishes().any(func(old: Dictionary) -> bool: return old.get("dish", "") == recipe.name)


## What still has to happen before this night, or "" when the guest is ready to come.
static func missing(one: Dictionary, seen: Array) -> String:
	if one.id in seen:
		return ""
	if level() < one.level:
		return Words.put("с %d уровня", one.level)
	if one.has("night") and not one.night in seen:
		return "после первой ночи"
	if one.has("dish") and met(one.dish) == 0:
		return Words.of("сначала днём: %s") % Words.low(Recipes.find(one.dish).name)
	return ""


## 0 plain, 1 the cook's, 2 Japanese.
static func knife() -> int:
	var now := level()
	return 2 if now >= 9 else (1 if now >= 4 else 0)


## A heavy pot or pan warms evenly and forgives. A cauldron always was one.
static func heavy(ware: String) -> bool:
	return level() >= {"pot": 6, "pan": 7}.get(ware, 1)


static func coins() -> int:
	return int(_read().get("coins", 0))


static func earn(much: int) -> void:
	_write({"coins": coins() + much})


## Pays for the produce, or says no.
static func pay(grade: int) -> bool:
	if level() < FRESH_LEVEL[grade] or coins() < PRICE[grade]:
		return false
	if PRICE[grade]:
		earn(-PRICE[grade])
	return true


## What a guest leaves on the counter.
static func tips(stars: int, recipe: Dictionary, pleased: bool) -> int:
	return [0, 1, 3, 6][stars] + int(recipe.level) / 3 + (2 if pleased else 0)


## A knife or produce below what the dish asks for makes three stars harder, better produce makes them easier.
static func help(recipe: Dictionary, with_knife: int, fresh: int) -> float:
	var more: int = fresh - recipe.fresh
	return more * (0.06 if more > 0 else 0.12) - maxi(recipe.knife - with_knife, 0) * 0.12


## Levels that the player has not been told about yet: [from, to], or nothing.
static func news() -> Array:
	var seen := int(_read().get("seen", 1))
	var now := level_of(Book.stars())
	return [seen + 1, now] if now > seen else []


static func told() -> void:
	_write({"seen": level_of(Book.stars())})


## Everything that this level brings: [picture, name, what it is good for].
static func gifts(which: int) -> Array:
	var all := []
	for recipe in Recipes.ALL:
		if recipe.level == which:
			all.append([recipe.id, recipe.name, "новое блюдо"])
	all += GIFTS.get(which, [])
	for one in Regulars.SPICES:
		if one.level == which:
			all.append(["spice_" + one.id, one.name, "на полку добавок"])
	return all


## How many plates this will do for, -1 when it never runs out and 0 before its level. The first handful is a gift.
static func stock(spice: String) -> int:
	if level() < Regulars.spice(spice).level:
		return 0
	return -1 if spice in ALWAYS else HANDFUL + int(_read().get("shelf", {}).get(spice, 0))


static func _put(spice: String, much: int) -> void:
	var shelf: Dictionary = _read().get("shelf", {})
	shelf[spice] = int(shelf.get(spice, 0)) + much
	_write({"shelf": shelf})


static func use(spice: String) -> void:
	if not spice in ALWAYS:
		_put(spice, -1)


static func buy(spice: String) -> bool:
	if coins() < SPICE_PRICE or stock(spice) < 0 or level() < Regulars.spice(spice).level:
		return false
	earn(-SPICE_PRICE)
	_put(spice, HANDFUL)
	return true


## What this guest would come for tonight. `kind`: "night" with its `id`, "chapter", "casual" or "closed"; `why`: what the story still waits for.
static func next(guest: String) -> Dictionary:
	var seen := Story.seen()
	var been := false
	for one in Story.NIGHTS:
		if Regulars.who(one.id) != guest:
			continue
		if one.id in seen:
			been = true
			continue
		var why := missing(one, seen)
		if why == "":
			return {"kind": "night", "id": one.id, "why": ""}
		return {"kind": "casual" if been else "closed", "why": why}
	var known := Regulars.record(guest)
	var later: Array = Regulars.LATER[guest]
	if known.chapter >= later.size():
		return {"kind": "casual", "why": ""}
	var chapter: Dictionary = later[known.chapter]
	if level() < chapter.level:
		return {"kind": "casual", "why": Words.put("с %d уровня", chapter.level)}
	if chapter.has("final") and not known.found:
		return {"kind": "casual", "why": "найди любимый вкус"}
	return {"kind": "chapter", "why": ""}


## The evening when the guests cook for the cook: {open, seen, why}. Whoever has not been at the counter yet is waited for.
static func feast() -> Dictionary:
	var strangers := Regulars.ALL.keys().filter(func(who: String) -> bool: return told_of(who)[0] == 0)
	var why := "с 10 уровня" if level() < 10 else ""
	if why == "" and strangers.size():
		var names := strangers.map(func(who: String) -> String: return Regulars.ALL[who].name)
		why = Words.of("ещё не заходили: ") + Words.row(names.slice(0, 2)) + (Words.put(" и ещё %d", names.size() - 2) if names.size() > 2 else "")
	return {"open": why == "", "seen": Story.memory().get("feast", false), "why": why}


## How much of a story is behind: [chapters and nights, all of them].
static func told_of(guest: String) -> Array:
	var seen := Story.seen()
	var nights_: Array = Story.NIGHTS.filter(func(one: Dictionary) -> bool: return Regulars.who(one.id) == guest)
	return [nights_.filter(func(one: Dictionary) -> bool: return one.id in seen).size() + int(Regulars.record(guest).chapter), nights_.size() + Regulars.LATER[guest].size()]


static func met(guest: String) -> int:
	return int(_read().get("met", {}).get(guest, 0))


static func meet(guest: String) -> void:
	var all: Dictionary = _read().get("met", {})
	all[guest] = met(guest) + 1
	_write({"met": all})
