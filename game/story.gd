extends RefCounted
## The words of «Полуночная кухня» and what the guests remember. The staging is in night.gd.

const MEMORY := "user://story.json"
const Taste := preload("res://game/taste.gd")

const THOMAS := {
	"title": "Томас", "when": "Пятница, 00:40. Дождь.", "later": "Пятница, 01:25", "guest": "Томас", "dish": "pasta", "slip": "две порции",
	"hello": ["Не закрыто ещё? Я увидел ваш неон.", "Меню, говорят, нет. Вот и хорошо: я всё равно всегда беру одно и то же.", "Две пасты. С помидорами."],
	"ask": ["Ждёте кого-то?", "Две так две"],
	"answer": ["…Две, пожалуйста. Обе сразу.", "Спасибо, что не спрашиваете."],
	"beside": "А эту сюда. Рядом.",
	"memory": ["Вы спросили, жду ли я кого-то. Привычка, скорее.", "Обычно спрашивают, зачем две. Вы не спросили. Я заметил."],
	"bye": ["Сколько с меня? За обе, конечно.", "Я по пятницам. Если будет гореть неон — зайду."],
	"second": ["Остыла. Вилка чистая, к ней никто не притронулся.", "А заплатил он за обе."],
	"end": "Погасить неон", "after": "Томас вернётся в следующую пятницу",
}


const EMMA := {
	"title": "Эмма", "when": "Понедельник, 03:20. Напротив горят окна больницы.", "guest": "Эмма", "dish": "eggs", "slip": "самое простое", "hates": ["onion"],
	"hello": ["Открыто! На всей улице — вы да наш приёмный покой.", "В столовой сегодня был луковый пирог. А лук я не ем. Так что ужинала я кофе.", "Можно яичницу? Самую простую."],
	"ask": ["Тяжёлая смена?", "Сейчас будет"],
	"answer": ["Двадцать шесть часов. Дальше я перестала считать.", "Самое понятное, что мне сказали за сутки."],
	"yawn": "Я только на секунду закрою глаза…",
	"sleep": "Уснула. Вилку не выпустила.",
	"care": ["Разбудить", "Пусть поспит"],
	"woken": ["Я не сплю! Я медленно моргаю.", "Спасибо. Если бы проспала вызов, моргал бы заведующий."],
	"slept": "Сорок минут спустя",
	"after_sleep": ["Который час?! …Сорок минут. И вы меня не разбудили.", "За эти сутки меня впервые никто не дёргал. Я запомню."],
	"bye": ["Половину не осилила. Это не вы. Это я уже не помню, как едят.", "Мне пора обратно. Сколько с меня?"],
	"forgot": "А бейдж забыла. Вместо фото на нём яичница.",
	"end": "Оставить на полке", "after": "Эмма вернётся за бейджем",
}


## Why a piece is left on the plate, or "" when it is eaten.
static func refusal(done: float, thick: float, kind := "", hates := []) -> String:
	if kind in hates:
		return "hated"
	if done < Taste.RAW:
		return "raw"
	return "big" if thick > 0.8 else ""


## What Emma says after the first bites. `eggs` are how far each egg is done.
static func emma_says(opinion: Dictionary, reasons: Array, eggs: Array) -> String:
	if "hated" in reasons:
		return "Лук… Ничего. Я его в сторонку, он не обидится."
	if eggs.any(func(done: float) -> bool: return done < Taste.RAW):
		return "Белок ещё живой. Пульс есть. Ем."
	if eggs.any(func(done: float) -> bool: return done > Taste.SOFT):
		return "Корочка! В столовой за такую дерутся."
	if reasons.count("raw") > 2:
		return "Помидор бодрый. Бодрее меня."
	return "Без лука. Я же сказала это между делом… А вы запомнили."


## What Thomas says about the cooking while he eats: his own words, not the usual ones of the guests.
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


## Half of Emma's supper is left, and the onion lies apart.
static func half_left(reasons: Array) -> String:
	var onion := reasons.count("hated")
	if onion == 0:
		return "Осталась ровно половина. Сил хватило только на неё."
	return "Половина осталась. И лук отдельно, на краю: %s." % _pieces(onion)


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


## Whose night has been played already.
static func seen() -> Array:
	var all := memory()
	return all.get("seen", (["thomas"] if int(all.get("nights", 0)) > 0 else []) + (["emma"] if int(all.get("nights", 0)) > 1 else []))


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
