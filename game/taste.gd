extends RefCounted
## How cutting and boiling turn into taste. Plain numbers, so they are easy to check and to tune.

const RAW := 0.65
const SOFT := 1.75

const Guests := preload("res://game/guests.gd")


## Share of "just right" gained per second. Thin pieces cook faster than thick ones.
static func speed(heat: float, thickness: float) -> float:
	return smoothstep(0.25, 0.8, heat) * 0.052 * pow(0.32 / clampf(thickness, 0.06, 1.2), 1.15)


## `pieces` need `thick()` and `done`. `wish` is a key of Guests.WISHES. Returns stars (1 to 3) and what the guest says.
static func judge(pieces: Array, spills: int, recipe := {"heat": true}, wish := "any", eggs := []) -> Dictionary:
	if pieces.is_empty() and eggs.is_empty():
		return {"stars": 1, "words": "Очень лёгкое блюдо. Почти воздух!", "even": 0.0, "good": 0.0, "mean": 0.0}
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
	var score := good * 0.65 + even * 0.45 - spills * 0.12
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
	return {"stars": stars, "words": words, "even": even, "good": good, "mean": mean}


const RANKS := [[0, "Новичок"], [6, "Помощник повара"], [18, "Повар"], [40, "Су-шеф"], [80, "Шеф"]]


## Every star counts towards the cook's rank.
static func rank(stars: int) -> String:
	var name := ""
	for level in RANKS:
		if stars >= level[0]:
			name = level[1]
	return name


## How much of the way to the next rank is behind, 0 to 1.
static func way_up(stars: int) -> float:
	for i in RANKS.size() - 1:
		if stars < RANKS[i + 1][0]:
			return float(stars - RANKS[i][0]) / (RANKS[i + 1][0] - RANKS[i][0])
	return 1.0
