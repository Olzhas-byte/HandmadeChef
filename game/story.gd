extends RefCounted
## The words of «Полуночная кухня» and what the guests remember. The staging is in night.gd.

const MEMORY := "user://story.json"
const Taste := preload("res://game/taste.gd")

const THOMAS := {
	"title": "Ночь первая", "when": "Пятница, 00:40. Дождь.", "later": "Пятница, 01:25", "guest": "Томас", "dish": "pasta", "slip": "две порции",
	"hello": ["Не закрыто ещё? Я увидел ваш неон.", "Меню, говорят, нет. Вот и хорошо: я всё равно всегда беру одно и то же.", "Две пасты. С помидорами."],
	"ask": ["Ждёте кого-то?", "Две так две"],
	"answer": ["…Две, пожалуйста. Обе сразу.", "Спасибо, что не спрашиваете."],
	"beside": "А эту сюда. Рядом.",
	"memory": ["Вы спросили, жду ли я кого-то. Привычка, скорее.", "Обычно спрашивают, зачем две. Вы не спросили. Я заметил."],
	"bye": ["Сколько с меня? За обе, конечно.", "Я по пятницам. Если будет гореть неон — зайду."],
	"second": ["Остыла. Вилка чистая, к ней никто не притронулся.", "А заплатил он за обе."],
	"end": "Погасить неон", "after": "Томас вернётся в следующую пятницу",
}


## Why a piece is left on the plate, or "" when it is eaten.
static func refusal(done: float, thick: float) -> String:
	if done < Taste.RAW:
		return "raw"
	return "big" if thick > 0.8 else ""


## What he says about the cooking while he eats: his own words, not the usual ones of the guests.
static func verdict(opinion: Dictionary, reasons: Array) -> String:
	if reasons.count("raw") > 2:
		return "Хрустит. Ничего, зубы пока свои."
	if reasons.count("big") > 0:
		return "Вот это кусок. Тут без ножа не обойтись."
	if opinion.good < 0.6:
		return "Мягко. В моём возрасте это почти забота."
	if opinion.even < 0.6:
		return "Кусочки все разные. Как люди за этой стойкой."
	if opinion.even > 0.78:
		return "Ровно режете. Значит, не спешите. Редкость в этом городе."
	return "Вот это уже похоже на ужин."


## What the cook sees on the first plate afterwards.
static func leftovers(reasons: Array) -> String:
	var raw := reasons.count("raw")
	var big := reasons.count("big")
	if raw + big == 0:
		return "Пусто. До последнего кусочка."
	var words := "Съел почти всё. На краю %s" % _pieces(raw + big)
	if big == 0:
		return words + (": сырой." if raw == 1 else ": сырые.")
	if raw == 0:
		return words + (": слишком крупный." if big == 1 else ": слишком крупные.")
	return words + ": сырые и слишком крупные."


static func _pieces(count: int) -> String:
	if count % 10 == 1 and count % 100 != 11:
		return "%d кусочек" % count
	if count % 10 in [2, 3, 4] and not count % 100 in [12, 13, 14]:
		return "%d кусочка" % count
	return "%d кусочков" % count


static func memory() -> Dictionary:
	if not FileAccess.file_exists(MEMORY):
		return {}
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(MEMORY))
	return read if read is Dictionary else {}


static func remember(what: Dictionary) -> void:
	var all := memory()
	all.merge(what, true)
	var file := FileAccess.open(MEMORY, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(all))
