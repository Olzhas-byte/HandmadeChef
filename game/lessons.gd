extends Control
## The first five minutes. A drawn finger shows what to do right where it is done, and goes away as soon as the player has done it.
## Nothing is ever stopped for it, and every lesson is given once. What is going on is read from the kitchen itself, see _now().

const Progress := preload("res://game/progress.gd")
const Book := preload("res://game/book.gd")
const Recipes := preload("res://game/recipes.gd")
const Story := preload("res://game/story.gd")
const Taste := preload("res://game/taste.gd")
const Kitchen := preload("res://game/kitchen.gd")
const Regulars := preload("res://game/regulars.gd")
const Words := preload("res://game/words.gd")

const ALL := ["order", "cut", "along", "into", "stir", "egg", "pour", "flip", "noodles", "tear", "fire", "scale", "foam", "done", "garnish", "shelf", "give", "stars", "night", "book"]
const SKIN := Color("f7c9a4")
const SHADE := Color("dd9a75")
const INK := Color("4a2616")
const GOLD := Color("ffc53d")
## So long a lesson stays that only tells something.
const TELL := 7.0

## Set by cooking.gd.
var cooking: Node3D
var ui: CanvasLayer
## For the checks and the pictures: teach although the level is pretended.
var drill := false
## The lesson that is on the screen, or "".
var lesson := ""

var _learned := {}
var _way := PackedVector2Array()
var _words := ""
## The hand comes from the middle of the screen when it points at a button.
var _button := false
var _bubble := PanelContainer.new()
var _text := Label.new()
var _time := 0.0
var _look := 0.0
var _shown := 0.0
var _idle := 0.0
var _fire := -1.0
var _cuts := 0
var _tip := Vector2.ZERO
var _press := 0.0
var _seen := 0.0
var _trail := PackedVector2Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", ui._glass(26, GOLD, Color(0.085, 0.060, 0.050, 0.95), 3))
	_text = ui._label("", 28, ui.CREAM)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.add_child(_text)
	_bubble.visible = false
	add_child(_bubble)
	load_learned()


## Whoever has cooked before there were lessons is not taught what they know.
func load_learned() -> void:
	_learned.clear()
	var all := Progress._read()
	if not all.has("learned"):
		var made := Book.dishes().map(func(one: Dictionary) -> String: return one.get("dish", ""))
		var known := []
		if made.size():
			known += ["order", "cut", "along", "into", "stir", "garnish", "give", "stars"]
		for recipe in Recipes.ALL:
			if recipe.name in made and recipe.id != "salad":
				known += ["fire", "scale", "foam", "done"] + (["egg"] if recipe.get("eggs", false) else [])
		if Story.seen().size():
			known += ["night", "book"]
		if Regulars.ALL.keys().any(func(who: String) -> bool: return not Regulars.record(who).tried.is_empty()):
			known.append("shelf")
		if known.size():
			Progress._write({"learned": known})
		all = {"learned": known}
	for id in all.learned:
		_learned[id] = true


## From the settings: everything once more.
func again() -> void:
	Progress._write({"learned": []})
	_learned.clear()


func knows(id: String) -> bool:
	return _learned.has(id) or Progress.pretend > 0 and not drill


func learn(id: String) -> void:
	if _learned.has(id) or knows(id):
		return
	_learned[id] = true
	Progress._write({"learned": _learned.keys()})
	if lesson == id:
		_show([])


func _process(delta: float) -> void:
	_time += delta
	_look += delta
	_idle = 0.0 if cooking._finger >= 0 else _idle + delta
	if _look > 0.1:
		_look = 0.0
		# What the guests do at the feast has not been learned by the player.
		if not cooking.watching and not cooking.get_parent().night.feast.rehearsal:
			_notice()
		_show(_now() if ui.visible and not cooking.watching else [])
	if lesson != "":
		_shown += delta
	_move(delta)


# --- What has been learned ----------------------------------------------------------------------

## The player has done something, with or without a lesson: that need not be taught any more.
func _notice() -> void:
	var phase: int = cooking.phase
	var Phase: Dictionary = cooking.Phase
	if phase != Phase.LOOK and not cooking.free and phase != Phase.AWAY:
		learn("order")
	if phase == Phase.AWAY:
		learn("night")
	if phase == Phase.CUT:
		if cooking.cuts >= 3:
			learn("cut")
		if cooking.cuts - _cuts >= 2:
			learn("along")
	_cuts = cooking.cuts
	if phase == Phase.DROP:
		learn("into")
	if phase == Phase.BOIL:
		if cooking.stirred > 0.25:
			learn("foam" if cooking.recipe.heat else "stir")
		if cooking.recipe.eggs and cooking.eggs.size():
			learn("egg")
		if cooking.recipe.adds == "batter" and cooking.eggs.any(func(cake: Node) -> bool: return cake.turns > 0):
			learn("flip")
		if cooking.recipe.adds == "batter" and cooking.eggs.size() and not cooking.stove.pouring:
			learn("pour")
		if cooking.recipe.adds == "noodles" and cooking.eggs.size():
			learn("noodles")
		if cooking.recipe.adds == "beaten" and cooking.in_pot.filter(func(piece: Node) -> bool: return piece.kind == "omelet").size() > cooking.stove.added + 2:
			learn("tear")
		if _fire < 0.0:
			_fire = cooking.fire
		elif absf(cooking.fire - _fire) > 0.08:
			learn("fire")
	else:
		_fire = -1.0
	if phase == Phase.SERVE:
		if cooking._sour > 0:
			learn("garnish")
		if cooking.spice != "":
			learn("shelf")
	if phase == Phase.PRAISE:
		learn("give")
	if _shown > TELL and lesson in ["along", "fire", "scale", "shelf", "stars", "book"]:
		learn(lesson)


# --- What is to be learned now ------------------------------------------------------------------

## [lesson, way of the finger over the screen, words, whether it points at something flat], or nothing.
func _now() -> Array:
	var Phase: Dictionary = cooking.Phase
	var recipe: Dictionary = cooking.recipe
	match cooking.phase:
		Phase.LOOK:
			return _at_the_menu()
		Phase.CUT:
			if cooking.held == null:
				return []
			if not knows("cut"):
				if cooking.cuts > 0 and _idle < 1.0:
					return []
				var line: PackedVector3Array = cooking._guide_points()
				if line.is_empty():
					return []
				return ["cut", _screen(line), "" if cooking.cuts == 0 else "Ещё! Линия только подсказывает. Режь где хочешь", false]
			if cooking.free:
				return []
			if not knows("into"):
				return ["into", _on(ui._action), "Хватит? Жми. А хочешь мельче — режь ещё", true] if ui._action.visible and _idle > 0.8 else []
			if not knows("along") and cooking.step > 0 and cooking.cuts >= 0:
				var row := _loose()
				if row.size() and _idle > 0.6:
					return ["along", _screen(row), "А вот так разрежет сразу все ломтики", false]
		Phase.BOIL:
			return _at_the_stove(recipe)
		Phase.SERVE:
			if not knows("garnish") and cooking.bowl and _idle > 0.6:
				return ["garnish", _screen(PackedVector3Array([cooking.bowl.position + Vector3(0.1, cooking._serving_level(), 0)])), "", false]
			if not knows("shelf") and is_instance_valid(ui.shelf) and cooking._sour > 0:
				var jar: Rect2 = ui.shelf.get_global_rect()
				return ["shelf", PackedVector2Array([jar.position + Vector2(minf(jar.size.x * 0.5, 330), jar.size.y * 0.45)]), "Добавь одно от себя: понравится или нет. Гость это запомнит", true]
			if not knows("give") and ui._action.visible:
				return ["give", _on(ui._action), "Готово! Зови гостя", true]
	return []


func _at_the_menu() -> Array:
	if ui._sheet:
		if knows("night"):
			return []
		# In the notebook: the card of whoever waits, and then the button on the page.
		for button: Button in ui._sheet.find_children("*", "Button", true, false):
			if button.text == "Ждать гостя":
				return ["night", _on(button), "Гость придёт, когда стемнеет", true]
		for guest: String in Regulars.ALL:
			var card: Node = ui._sheet.find_child(guest, true, false)
			if card is Button and not card.disabled and Progress.next(guest).kind == "night":
				return ["night", _on(card), "Этого гостя ты ещё не знаешь", true]
		return []
	if not knows("order"):
		if ui._menu == null or ui._menu.get_child_count() == 0:
			return []
		var first: Control = ui._menu.get_child(0)
		return ["order", _on(first), "Это первый заказ. Возьмём?", true]
	if Book.dishes().is_empty():
		return []
	if not knows("stars"):
		return ["stars", _on(ui._rank), "Гости ставят звёзды. За них приходят новые блюда, ножи и люди", true]
	if not knows("night") and not ui._night_button.disabled:
		return ["night", _on(ui._night_button), "Кто-то пришёл поужинать. Ночью за стойкой рассказывают истории", true]
	if not knows("book") and Story.seen().size():
		return ["book", _on(ui._night_button), "Гость запомнил твоё блюдо. В блокноте записано, что ему понравилось", true]
	return []


func _at_the_stove(recipe: Dictionary) -> Array:
	var level: float = cooking._level()
	var middle := Vector3(Kitchen.POT_AT.x, level, Kitchen.POT_AT.z)
	var ring := PackedVector3Array()
	for i in 25:
		ring.append(middle + Vector3(cos(i * TAU / 24.0 - 0.6), 0, sin(i * TAU / 24.0 - 0.6)) * 0.62)
	if not recipe.heat:
		return ["stir", _screen(ring), "Веди ложку по кругу. Или покачай телефон" if cooking.rocks() else "", false] if not knows("stir") else ["done", _on(ui._action), "", true] if not knows("done") else []
	if cooking.foam > 0.45 and not knows("foam"):
		return ["foam", _screen(ring), "Пена! Мешай, качай телефон или убавь огонь" if cooking.rocks() else "Пена! Помешай или убавь огонь", false]
	if recipe.eggs and cooking.eggs.is_empty():
		return ["egg", _screen(PackedVector3Array([middle + Vector3(0.25, 0, 0.1)])), "", false] if not knows("egg") else []
	match recipe.adds:
		"batter":
			if cooking.stove.pancake == null and cooking.eggs.is_empty() and not knows("pour"):
				return ["pour", _screen(PackedVector3Array([middle])), "Держи палец: тесто льётся. Отпусти — хватит", false]
			var cake: Node3D = cooking.stove.pancake
			if cake and not cooking.stove.pouring and not cake.flying and cake.sides[0] > 0.72 and not knows("flip"):
				var foot := _screen(PackedVector3Array([middle + Vector3(0, 0, 0.35)]))[0]
				return ["flip", PackedVector2Array([foot, foot + Vector2(0, -230)]), "Пузырьки! Смахни вверх — перевернётся", false]
		"noodles":
			if cooking.eggs.is_empty() and not knows("noodles") and cooking.in_pot.filter(cooking._cooks).all(func(piece: Node) -> bool: return piece.done > 0.45):
				return ["noodles", _screen(PackedVector3Array([middle])), "Пора! Коснись — положи лапшу", false]
		"beaten":
			if cooking.stove.added == 0 and not knows("tear"):
				return ["tear", _screen(PackedVector3Array([middle])), "", false]
			if cooking.stove.added and not knows("tear") and cooking.in_pot.any(func(piece: Node) -> bool: return piece.kind == "omelet" and piece.done > cooking.Stove.SET):
				return ["tear", _screen(ring), "Схватилось! Рви яйцо лопаткой: веди пальцем", false]
	if not knows("fire"):
		var slider: Rect2 = ui._slider.get_global_rect()
		var x := slider.get_center().x
		var y := lerpf(slider.end.y - 48, slider.position.y + 48, ui._slider.value)
		return ["fire", PackedVector2Array([Vector2(x, y), Vector2(x, maxf(y - 130, slider.position.y + 48))]), Words.put("Это огонь. Сильнее — быстрее, но легко %s", "упустить" if recipe.foam else "пережарить"), true]
	if not knows("scale"):
		var scale: Rect2 = ui._scale.get_global_rect()
		return ["scale", PackedVector2Array([scale.position + Vector2(scale.size.x * 0.5, 30)]), "Точки — это твои кусочки. Жди, пока все будут в зелёном", true]
	if not knows("done"):
		var all: Array = cooking.in_pot + cooking.eggs
		var least: float = all.map(func(one: Node) -> float: return one.done).min() if all.size() else 0.0
		var most: float = all.map(func(one: Node) -> float: return one.done).max() if all.size() else 0.0
		if least >= Taste.RAW or most > Taste.SOFT * 0.92:
			return ["done", _on(ui._action), "Всё в зелёном. Снимай!" if least >= Taste.RAW else "Мелкое уже готово. Снимай, а то переварится", true]
	return []


## The row of slices that lies beside what is still held: from its near end to its far one.
func _loose() -> PackedVector3Array:
	var ends := Vector2(INF, -INF)
	var many := 0
	for piece in cooking.pieces:
		if piece != cooking.held and absf(piece.position.z - 0.42) < 0.5:
			many += 1
			ends = Vector2(minf(ends.x, piece.position.x), maxf(ends.y, piece.position.x))
	if many < 3 or ends.y - ends.x < 0.4:
		return PackedVector3Array()
	var line := PackedVector3Array()
	for i in 12:
		line.append(Vector3(lerpf(ends.y + 0.45, ends.x - 0.12, i / 11.0), cooking.BOARD_TOP + 0.3, 0.44))
	return line


func _screen(points: PackedVector3Array) -> PackedVector2Array:
	var all := PackedVector2Array()
	for p in points:
		all.append(cooking.camera.unproject_position(p))
	return all


func _on(control: Control) -> PackedVector2Array:
	# Its nearest edge, so that the hand does not hide the words on it.
	var place := control.get_global_rect().grow(-16.0)
	var from := _screen_size() * Vector2(0.5, 0.52)
	var middle := place.get_center()
	var at := from.clamp(place.position, place.end)
	return PackedVector2Array([at.lerp(middle, 0.12)])


func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size


# --- How it looks -------------------------------------------------------------------------------

func _show(what: Array) -> void:
	var name: String = what[0] if what.size() else ""
	if name != lesson:
		lesson = name
		_shown = 0.0
		_time = 0.0
		_trail.clear()
	if name == "":
		return
	if what[2] != _words:
		_words = what[2]
		_text.text = _words
	_way = what[1]
	_button = what[3]


func _move(delta: float) -> void:
	var there := lesson != "" and _way.size() > 0
	# A finger on the glass takes over from the drawn one.
	var clear: bool = there and (cooking._finger < 0 or _button)
	_seen = move_toward(_seen, 1.0 if clear else 0.0, delta * (4.0 if clear else 9.0))
	self_modulate.a = _seen
	if not there:
		_bubble.visible = _bubble.visible and _seen > 0.0
		_bubble.modulate.a = _seen
		if _seen > 0.0:
			queue_redraw()
		return
	var long := 0.0
	for i in range(1, _way.size()):
		long += _way[i].distance_to(_way[i - 1])
	var glide := clampf(long / 620.0, 0.55, 1.5) if _way.size() > 1 else 0.25
	var whole := 0.45 + glide + 0.75
	var t := fmod(_time, whole)
	var lift := 1.0
	if t < 0.45:
		_tip = _way[0]
		lift = 1.0 - smoothstep(0.15, 0.45, t)
		_trail.clear()
	elif t < 0.45 + glide:
		lift = 0.0
		_tip = _along(smoothstep(0.0, 1.0, (t - 0.45) / glide) * long)
		if _way.size() > 1:
			_trail.append(_tip)
	else:
		_tip = _way[-1]
		lift = smoothstep(0.45 + glide, 0.45 + glide + 0.25, t)
	_press = 1.0 - lift
	_bubble.visible = _words != "" and lesson != ""
	_bubble.modulate.a = _seen
	if _bubble.visible:
		_place_bubble()
	queue_redraw()


func _along(far: float) -> Vector2:
	for i in range(1, _way.size()):
		var part := _way[i].distance_to(_way[i - 1])
		if far <= part:
			return _way[i - 1].lerp(_way[i], far / maxf(part, 0.001))
		far -= part
	return _way[-1]


## Which way the wrist lies from the fingertip.
func _lean() -> float:
	if not _button:
		return -0.42
	var middle := _screen_size() * Vector2(0.5, 0.52)
	return clampf(Vector2.DOWN.angle_to(middle - _way[0]), -3.14, 3.14)


## Beside the hand, never over it or over the place it points at, and always whole.
func _place_bubble() -> void:
	var wide := clampf(_words.length() * 9.5, 260.0, 470.0)
	_text.custom_minimum_size = Vector2(wide, 0)
	_bubble.reset_size()
	var box := _bubble.size
	var at: Vector2
	if _button:
		var way := Vector2.DOWN.rotated(_lean())
		var end := _way[0] + way * 225.0
		at = end + Vector2(way.x * box.x / 2.0, way.y * box.y / 2.0) - box / 2.0
	else:
		var low := _way[0]
		var left := _way[0].x
		for p in _way:
			left = minf(left, p.x)
			low = p if p.y < low.y else low
		at = Vector2(left - box.x - 70.0, low.y - 20.0)
		if at.x < 40.0:
			at = Vector2(_way[0].x - box.x / 2.0, low.y - box.y - 60.0)
	var edge := 44.0
	_bubble.position = at.clamp(Vector2(edge, edge), _screen_size() - box - Vector2(edge, edge))


func _draw() -> void:
	if _seen <= 0.0 or _way.is_empty():
		return
	var a := 1.0
	if _trail.size() > 1:
		var tones := PackedColorArray()
		for i in _trail.size():
			tones.append(Color(GOLD, a * 0.85 * i / _trail.size()))
		draw_polyline_colors(_trail, tones, 9.0, true)
	# Where it touches, a ring spreads.
	if _press > 0.0:
		var spread := fmod(_time * 1.1, 1.0)
		draw_arc(_tip, 16.0 + 34.0 * spread, 0, TAU, 40, Color(GOLD, a * (1.0 - spread) * _press), 5.0, true)
		draw_circle(_tip, 15.0, Color(GOLD, a * 0.55 * _press), true, -1.0, true)
	var away := Vector2.DOWN.rotated(_lean())
	draw_set_transform(_tip + away * 20.0 * (1.0 - _press), _lean(), Vector2.ONE * lerpf(1.05, 0.98, _press))
	_hand(a)
	draw_set_transform(Vector2.ZERO)


## A pointing hand in a white sleeve, fingertip at zero, wrist below. First all of it a little bigger in ink, then in colour.
func _hand(a: float) -> void:
	var fingers := [[Vector2(0, 13), Vector2(3, 92), 13.0], [Vector2(27, 78), Vector2(26, 108), 13.5], [Vector2(50, 84), Vector2(47, 112), 13.0], [Vector2(70, 95), Vector2(64, 118), 11.5],
		[Vector2(-27, 100), Vector2(-4, 130), 12.0], [Vector2(12, 112), Vector2(52, 118), 22.0], [Vector2(18, 128), Vector2(44, 138), 26.0], [Vector2(24, 140), Vector2(38, 176), 23.0]]
	draw_colored_polygon(PackedVector2Array([Vector2(-6, 168), Vector2(70, 168), Vector2(76, 222), Vector2(-14, 222)]), Color(INK, a))
	for one in fingers:
		_limb(one[0], one[1], one[2] + 4.5, Color(INK, a))
	for one in fingers:
		_limb(one[0], one[1], one[2], Color(SKIN, a))
	# The bent fingers lie in the shade of one another, the nail catches the light.
	for x in [[Vector2(13.5, 74), Vector2(14, 104)], [Vector2(39, 82), Vector2(38, 108)], [Vector2(60.5, 92), Vector2(58, 114)]]:
		draw_line(x[0], x[1], Color(SHADE, a), 4.0, true)
	draw_polyline(PackedVector2Array([Vector2(-14, 112), Vector2(0, 118), Vector2(8, 128)]), Color(SHADE, a), 4.0, true)
	_limb(Vector2(0, 11), Vector2(0.5, 17), 6.5, Color("ffe6d3", a))
	draw_colored_polygon(PackedVector2Array([Vector2(-1, 173), Vector2(65, 173), Vector2(70, 217), Vector2(-8, 217)]), Color("f4efe6", a))
	draw_colored_polygon(PackedVector2Array([Vector2(46, 173), Vector2(65, 173), Vector2(70, 217), Vector2(52, 217)]), Color("cfc4b8", a))


func _limb(from: Vector2, to: Vector2, r: float, tone: Color) -> void:
	draw_line(from, to, tone, r * 2.0, true)
	draw_circle(from, r, tone, true, -1.0, true)
	draw_circle(to, r, tone, true, -1.0, true)
