extends RefCounted
## What can be cooked. `order` is what the player cuts. `ware` stands on the stove, `dish` is what it is served in.
## `heat`: it cooks on the fire. `foam`: it can run over. The rest are words and what is sprinkled on top.
## `level` opens the dish. `knife` and `fresh` are what it asks for, see progress.gd.

const SOUP := {"ware": "pot", "dish": "bowl", "heat": true, "foam": true, "broth": true, "into": "В кастрюлю", "task": "Сварить",
	"hint": "Мешай пальцем по кругу и следи за огнём", "over": "разварилось", "garnish": ["cream", "dill"]}

const ALL := [
	{"id": "salad", "name": "Салат", "level": 1, "order": ["tomato", "cucumber", "onion"], "ware": "wooden", "dish": "bowl",
		"into": "В миску", "task": "Перемешать", "hint": "Перемешай пальцем по кругу", "garnish": ["cream", "dill"]},
	{"id": "eggs", "name": "Яичница", "level": 2, "order": ["tomato", "onion"], "ware": "pan", "dish": "plate", "heat": true, "eggs": true,
		"into": "На сковороду", "task": "Залить яйцами", "hint": "Коснись сковороды — разбей яйцо", "over": "подгорело", "garnish": ["dill"], "china": Color("2c4a52"), "rim": Color("c9a45c"),
		"burnt": "Хрустит! Корочка вышла знатная."},
	{"id": "soup", "name": "Овощной суп", "level": 3, "order": ["tomato", "carrot", "potato", "onion"], "like": SOUP},
	{"id": "pasta", "name": "Паста", "level": 4, "knife": 1, "order": ["tomato", "onion", "carrot"], "ware": "pan", "dish": "nest", "heat": true, "sauce": true,
		"into": "На сковороду", "task": "Соус", "hint": "Мешай соус по кругу и следи за огнём", "over": "разварилось", "garnish": ["cheese", "dill"]},
	{"id": "borscht", "name": "Борщ", "level": 6, "knife": 1, "fresh": 1, "order": ["carrot", "beet", "potato", "cabbage"], "like": SOUP},
	{"id": "baursak", "name": "Баурсаки", "level": 8, "knife": 1, "fresh": 2, "order": ["dough"], "ware": "kazan", "dish": "bowl", "heat": true, "foam": true, "size": 0.66,
		"into": "В казан", "task": "Пожарить", "hint": "Мешай, чтобы зарумянились со всех сторон", "over": "подгорело", "garnish": ["sugar"], "china": Color("234a6e"), "rim": Color("cfa24a"),
		"raw": "Внутри ещё тесто! Подержать бы в казане подольше.", "burnt": "Подгорели! Зато хрустят на всю улицу."},
]

## What the guests cook for the cook, see feast.gd. It is on no menu.
const FEAST := {"id": "feast", "name": "Праздничный ужин", "level": 10, "order": ["carrot", "beet", "potato", "onion", "cabbage", "tomato"], "like": SOUP}


## A dish with everything it shares with its kind filled in.
static func find(id: String) -> Dictionary:
	for dish in ALL + [FEAST]:
		if dish.id == id:
			var whole: Dictionary = {"knife": 0, "fresh": 0, "heat": false, "foam": false, "broth": false, "eggs": false, "sauce": false, "over": "", "china": Color("c9c0b3"), "rim": Color("b4322a")}
			whole.merge(dish.get("like", {}), true)
			whole.merge(dish, true)
			return whole
	return find(ALL[0].id)
