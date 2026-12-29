extends RefCounted
## How cutting and boiling turn into taste. Plain numbers, so they are easy to check and to tune.

const RAW := 0.65
const SOFT := 1.75

const Guests := preload("res://game/guests.gd")
const Words := preload("res://game/words.gd")


## How fast it cooks next to a potato of the same thickness.
const SPEED := {"beet": 0.70, "carrot": 0.80, "potato": 1.0, "onion": 1.2, "cabbage": 1.3, "tomato": 1.45, "scallion": 1.6,
	"omelet": 1.25, "pancake": 1.9, "noodles": 1.5}
const VERB := {"pot": "варится", "pan": "жарится"}


## Share of "just right" gained per second. Thin pieces cook faster than thick ones, and a beet is slower than a tomato.
static func speed(heat: float, thickness: float, kind := "") -> float:
	return smoothstep(0.25, 0.8, heat) * 0.052 * pow(0.32 / clampf(thickness, 0.06, 1.2), 1.15) * SPEED.get(kind, 1.0)


## A word about how to cut this, so that everything in the pot is ready together. Empty when any way will do.
static func advice(recipe: Dictionary, kind: String, name: String) -> String:
	if kind in recipe.get("aside", []):
		return ""
	var others: Array = recipe.order.filter(func(one: String) -> bool: return not one in recipe.get("aside", [])).map(func(one: String) -> float: return SPEED.get(one, 1.0))
	if not recipe.heat or others.size() < 2:
		return ""
	var much: float = SPEED.get(kind, 1.0)
	if much == others.min():
		return Words.put("%s %s дольше всех — режь потоньше", [name, VERB[recipe.ware]])
	if much == others.max():
		return Words.put("%s %s быстро — можно крупнее", [name, VERB[recipe.ware]])
	return ""


## `pieces` need `thick()` and `done`. `wish` is a key of Guests.WISHES. Returns stars (1 to 3) and what the guest says.
## `help` is what the knife and the produce add or take, see progress.gd.
static func judge(pieces: Array, spills: int, recipe := {"heat": true}, wish := "any", eggs := [], help := 0.0) -> Dictionary:
	# Torn egg is an egg, however unevenly it is torn.
	var curds := pieces.filter(func(piece: Object) -> bool: return piece.get("kind") == "omelet")
	if curds.size():
		pieces = pieces.filter(func(piece: Object) -> bool: return piece.get("kind") != "omelet")
		eggs = eggs + curds
	if pieces.is_empty() and eggs.is_empty():
		return {"stars": 1, "words": "Очень лёгкое блюдо. Почти воздух!", "even": 0.0, "good": 0.0, "mean": 0.0, "pleased": false}
	var mean := 0.0
	var raw := 0
	var soft := 0
	var thickest := 0.0
	for piece in pieces:
		mean += piece.thick()
		thickest = maxf(thickest, piece.thick())
		raw += 1 if piece.done < RAW else 0
		soft += 1 if piece.done > SOFT else 0
	# Plain eggs with nothing in them are a dish too.
	var many := maxi(pieces.size(), 1)
	mean = mean / many if pieces.size() else 0.3
	var spread := 0.0
	for piece in pieces:
		spread += absf(piece.thick() - mean) / mean
	var even := clampf(1.0 - spread / many, 0.0, 1.0)
	# Eggs matter as much as everything else in the pan.
	for egg in eggs:
		raw += maxi(roundi(many / float(eggs.size())), 1) if egg.done < RAW else 0
		soft += maxi(roundi(many / float(eggs.size())), 1) if egg.done > SOFT else 0
	var good := maxf(1.0 - float(raw + soft) / (many * (1 if eggs.is_empty() else 2)), 0.0) if recipe.heat else 1.0
	var score := good * 0.65 + even * 0.45 - spills * 0.12 + help
	var stars := 3 if score > 0.82 else (2 if score > 0.5 else 1)
	var pleased := Guests.pleased(wish, mean, even)
	if not pleased:
		stars = mini(stars, 2)
	var words := "Как у мамы! Можно добавки?"
	if thickest > 0.8:
		words = "Ого, тут целый овощ! Мне нужен нож и вилка."
	elif raw > soft and good < 0.6:
		words = recipe.get("raw", "Бодро хрустит! Ещё бы чуть-чуть подержать на огне.")
	elif good < 0.6:
		words = recipe.get("burnt", "Такое нежное, что жевать не надо!")
	elif not pleased:
		words = Guests.WISHES[wish].missed
	elif even < 0.6 and wish == "any":
		words = "Каждая ложка — сюрприз: то кроха, то великан!"
	elif spills > 0:
		words = "Вкусно! А плиту мы потом отмоем вместе."
	elif wish != "any":
		words = Guests.WISHES[wish].met
	elif stars < 3:
		words = "Вкусно и по-домашнему. Мне нравится!"
	return {"stars": stars, "words": words, "even": even, "good": good, "mean": mean, "pleased": pleased and wish != "any"}

