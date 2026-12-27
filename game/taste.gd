extends RefCounted
## How cutting and boiling turn into taste. Plain numbers, so they are easy to check and to tune.

const RAW := 0.65
const SOFT := 1.75
const GUESTS := ["Айгуль", "Тимур", "Бабушка Роза", "Марк"]


## Share of "just right" gained per second. Thin pieces cook faster than thick ones.
static func speed(heat: float, thickness: float) -> float:
	return smoothstep(0.25, 0.8, heat) * 0.052 * pow(0.32 / clampf(thickness, 0.06, 1.2), 1.15)


## `pieces` need `thick()` and `done`. Returns stars (1 to 3), guest, and what the guest says.
static func judge(pieces: Array, spills: int) -> Dictionary:
	if pieces.is_empty():
		return {"stars": 1, "guest": GUESTS[0], "words": "Очень лёгкий суп. Почти вода!", "even": 0.0, "good": 0.0}
	var mean := 0.0
	var raw := 0
	var soft := 0
	var thickest := 0.0
	for piece in pieces:
		mean += piece.thick()
		thickest = maxf(thickest, piece.thick())
		raw += 1 if piece.done < RAW else 0
		soft += 1 if piece.done > SOFT else 0
	mean /= pieces.size()
	var spread := 0.0
	for piece in pieces:
		spread += absf(piece.thick() - mean) / mean
	var even := clampf(1.0 - spread / pieces.size(), 0.0, 1.0)
	var good := 1.0 - float(raw + soft) / pieces.size()
	var score := good * 0.65 + even * 0.45 - spills * 0.12
	var stars := 3 if score > 0.82 else (2 if score > 0.5 else 1)
	var words := "Как у мамы! Можно добавки?"
	if thickest > 0.8:
		words = "Ого, тут целый овощ! Мне нужен нож и вилка."
	elif raw > soft and good < 0.6:
		words = "Бодро хрустит! Ещё бы чуть-чуть поварить."
	elif good < 0.6:
		words = "Такое нежное, что жевать не надо!"
	elif even < 0.6:
		words = "Каждая ложка — сюрприз: то кроха, то великан!"
	elif spills > 0:
		words = "Вкусно! А плиту мы потом отмоем вместе."
	elif stars < 3:
		words = "Вкусно и по-домашнему. Мне нравится!"
	return {"stars": stars, "guest": GUESTS[pieces.size() % GUESTS.size()], "words": words, "even": even, "good": good}
