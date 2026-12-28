extends RefCounted
## What can be cooked. `order` is what the player cuts. `ware` stands on the stove, `dish` is what it is served in.
## `heat`: it cooks on the fire. `foam`: it can run over. The rest are words and what is sprinkled on top.
## `aside`: this is cut for the top and never cooks. `adds`: what is poured or thrown in while it cooks, see stove.gd.
## `juicy`: tomatoes make a sauce in the pan. `soy`: clear brown broth. `level` opens the dish. `knife` and `fresh` are what it asks for, see progress.gd.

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
	{"id": "tomato_eggs", "name": "Яичница по-китайски", "level": 5, "knife": 1, "fresh": 1, "order": ["tomato", "scallion"], "ware": "pan", "dish": "rice", "heat": true, "adds": "beaten", "juicy": true,
		"into": "На сковороду", "task": "Влить яйца", "hint": "Коснись сковороды — влей яйцо", "over": "подгорело", "garnish": ["sesame"], "china": Color("7d2b2f"), "rim": Color("d9b25c"),
		"raw": "Яйцо ещё убегает от ложки! Подержать бы чуть дольше.", "burnt": "Хрустит! Я и не знала, что яйцо так умеет."},
	{"id": "borscht", "name": "Борщ", "level": 6, "knife": 1, "fresh": 1, "order": ["carrot", "beet", "potato", "cabbage"], "like": SOUP},
	{"id": "pancakes", "name": "Блинчики", "level": 7, "knife": 1, "fresh": 1, "order": ["strawberry", "banana"], "aside": ["strawberry", "banana"], "ware": "pan", "dish": "stack", "heat": true, "adds": "batter",
		"into": "В миску", "task": "Испечь три", "hint": "Держи палец на сковороде — льётся тесто", "over": "подгорело", "garnish": ["cream", "sugar"], "china": Color("3f6f86"), "rim": Color("efe6d6"),
		"raw": "Внутри тесто ещё жидкое! Чуть подольше с каждой стороны.", "burnt": "С одной стороны день, с другой ночь. Но съем обе."},
	{"id": "baursak", "name": "Баурсаки", "level": 8, "knife": 1, "fresh": 2, "order": ["dough"], "ware": "kazan", "dish": "bowl", "heat": true, "foam": true, "size": 0.66,
		"into": "В казан", "task": "Пожарить", "hint": "Мешай, чтобы зарумянились со всех сторон", "over": "подгорело", "garnish": ["sugar"], "china": Color("234a6e"), "rim": Color("cfa24a"),
		"raw": "Внутри ещё тесто! Подержать бы в казане подольше.", "burnt": "Подгорели! Зато хрустят на всю улицу."},
	{"id": "ramen", "name": "Рамен", "level": 9, "knife": 1, "fresh": 2, "order": ["carrot", "scallion", "naruto", "boiled"], "aside": ["scallion", "naruto", "boiled"], "ware": "pot", "dish": "bowl", "heat": true, "foam": true, "broth": true, "soy": true, "adds": "noodles",
		"into": "В кастрюлю", "task": "Сварить лапшу", "hint": "Морковь почти готова? Коснись кастрюли — положи лапшу", "over": "разварилось", "garnish": ["nori", "sesame"], "china": Color("262329"), "rim": Color("c23a2a"),
		"raw": "Лапша ещё думает, вариться ли ей. Чуть дольше.", "burnt": "Лапша разбухла. Её стало больше, а толку меньше."},
]

## What the guests cook for the cook, see feast.gd. It is on no menu.
const FEAST := {"id": "feast", "name": "Праздничный ужин", "level": 10, "order": ["carrot", "beet", "potato", "onion", "cabbage", "tomato"], "like": SOUP}


## A dish with everything it shares with its kind filled in.
static func find(id: String) -> Dictionary:
	for dish in ALL + [FEAST]:
		if dish.id == id:
			var whole: Dictionary = {"knife": 0, "fresh": 0, "heat": false, "foam": false, "broth": false, "eggs": false, "sauce": false, "aside": [], "adds": "", "juicy": false, "soy": false, "over": "", "china": Color("c9c0b3"), "rim": Color("b4322a")}
			whole.merge(dish.get("like", {}), true)
			whole.merge(dish, true)
			return whole
	return find(ALL[0].id)
