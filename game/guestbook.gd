extends RefCounted
## The cook's notebook: everybody who sits at the counter, what they have told, what they thought of the last plate,
## and what has been tried for them. From here a guest is waited for.

const Progress := preload("res://game/progress.gd")
const Regulars := preload("res://game/regulars.gd")
const Recipes := preload("res://game/recipes.gd")
const Story := preload("res://game/story.gd")
const Marks := preload("res://game/marks.gd")
const Sound := preload("res://game/sound.gd")
const Words := preload("res://game/words.gd")

const TAN := Color("d8b98c")
const PALE := Color("b9aa98")


## All eight side by side. `ui` is the interface: it owns the sheets and the way things look.
static func open(ui: CanvasLayer) -> void:
	var sheet: Control = ui._open_sheet(0.86)
	var full: Vector2 = ui.get_viewport().get_visible_rect().size
	var corner: Vector2 = ui._area.position
	ui._text_on(sheet, "Кто сегодня придёт?", 46, ui.CREAM, Rect2(corner + Vector2(8, 0), Vector2(900, 60)))
	ui._text_on(sheet, "Гости помнят прошлый раз. Блокнот помогает и тебе.", 26, TAN, Rect2(corner + Vector2(10, 62), Vector2(1000, 40)))
	ui._button_on(sheet, "Назад", Rect2(full.x - corner.x - 220, corner.y, 220, 96), true, ui._close_sheet)
	var feast := Progress.feast()
	var table: Button = ui._button_on(sheet, "", Rect2(full.x - corner.x - 700, corner.y, 456, 96), feast.open and not feast.seen, func() -> void:
		ui._close_sheet()
		ui.night.emit("feast"))
	table.name = "feast"
	table.disabled = not feast.open
	table.add_child(ui._mark(Marks.CROWN if feast.open else Marks.LOCK, Rect2(20, 24, 48, 48)))
	ui._text_on(table, "Праздничный ужин", 28, ui.CREAM if feast.open else PALE, Rect2(84, 12, 360, 40))
	ui._text_on(table, feast.why if feast.why else "ещё раз" if feast.seen else "сегодня готовят для тебя", 22, ui.GOLD, Rect2(84, 50, 364, 34)).max_lines_visible = 1
	var row: HBoxContainer = ui._row_on(sheet, Rect2(corner.x, 136, full.x - corner.x * 2, full.y - 150))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	row.add_child(grid)
	var wide := maxf((full.x - corner.x * 2 - 48) / 4.0, 380.0)
	for guest: String in Regulars.ALL:
		_card(ui, grid, guest, Vector2(wide, 302))


static func _card(ui: CanvasLayer, grid: Container, guest: String, size: Vector2) -> void:
	var one: Dictionary = Regulars.ALL[guest]
	var coming := Progress.next(guest)
	var closed: bool = coming.kind == "closed"
	var waits: bool = coming.kind in ["night", "chapter"]
	var card := Button.new()
	card.name = guest
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.custom_minimum_size = size
	for state in ["normal", "hover", "pressed", "disabled"]:
		card.add_theme_stylebox_override(state, ui._glass(26, ui.GOLD if waits else ui.LINE, Color("5a3410") if state == "pressed" else Color(0.15, 0.095, 0.06, 0.96) if not closed else Color(0.07, 0.06, 0.07, 0.92), 4 if waits else 2))
	grid.add_child(card)
	var dish: Control = ui._picture(one.dish, Rect2(size.x - 176, 16, 158, 106))
	dish.modulate = Color.WHITE if not closed else Color(0.12, 0.10, 0.12, 0.9)
	card.add_child(dish)
	ui._text_on(card, one.name, 38, ui.CREAM if not closed else PALE, Rect2(24, 16, 220, 50))
	ui._text_on(card, one.who, 23, TAN if not closed else PALE, Rect2(24, 66, size.x - 200, 62))
	if not closed:
		_hearts(ui, card, guest, Vector2(24, 140), 32.0)
	var last: Dictionary = Regulars.record(guest).last
	var words := ""
	if last.get("words", "") != "":
		words = Words.put("«%s»", last.words)
	elif not closed:
		words = "Ещё ничего у вас не пробовал." if guest in ["leo", "thomas", "oscar"] else "Ещё ничего у вас не пробовала."
	var said: Label = ui._text_on(card, words, 22, ui.CREAM, Rect2(24, 182, size.x - 48, 66))
	said.max_lines_visible = 2
	said.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var tail: String = "ждёт сегодня" if waits else coming.why if closed else "зайдёт просто поесть"
	ui._text_on(card, tail, 25, ui.GOLD if waits or closed else TAN, Rect2(24, 256, size.x - 48, 36))
	if closed:
		card.add_child(ui._mark(Marks.LOCK, Rect2(size.x - 116, 44, 48, 48)))
		card.disabled = true
		return
	card.pressed.connect(func() -> void:
		ui.sound.play(Sound.TAP, -6.0)
		page(ui, guest))


## One heart for every evening that has told something.
static func _hearts(ui: CanvasLayer, parent: Control, guest: String, at: Vector2, size: float) -> void:
	var told := Progress.told_of(guest)
	for i in told[1]:
		var heart: Control = ui._mark(Marks.HEART, Rect2(at + Vector2(i * size * 1.25, 0), Vector2.ONE * size))
		heart.on = i < told[0]
		parent.add_child(heart)


## Everything that the cook knows about one of them.
static func page(ui: CanvasLayer, guest: String) -> void:
	var one: Dictionary = Regulars.ALL[guest]
	var known := Regulars.record(guest)
	var coming := Progress.next(guest)
	var panel: Panel = ui._open_panel(Vector2(1380, 700), 0.86)
	panel.add_child(ui._picture(one.dish, Rect2(36, 30, 330, 226)))
	ui._text_on(panel, one.name, 50, ui.CREAM, Rect2(36, 262, 330, 62), true)
	ui._text_on(panel, one.who, 25, TAN, Rect2(36, 326, 330, 66), true)
	var hearts := Progress.told_of(guest)
	_hearts(ui, panel, guest, Vector2(201 - hearts[1] * 25, 396), 40.0)
	ui._text_on(panel, Words.of("Всегда берёт: ") + Words.low(Recipes.find(one.dish).name), 25, ui.CREAM, Rect2(26, 452, 350, 36), true)
	if one.has("hates"):
		ui._text_on(panel, "Лук не ест!", 25, Color("ff8a70"), Rect2(26, 488, 350, 36), true)

	ui._text_on(panel, "В прошлый раз", 25, ui.GOLD, Rect2(420, 30, 900, 34))
	var last: Dictionary = known.last
	ui._text_on(panel, Words.put("«%s»", last.words) if last.get("words", "") else "Ещё ни разу не пробовали.", 29, ui.CREAM, Rect2(420, 64, 920, 84))
	ui._text_on(panel, "Любимый вкус", 25, ui.GOLD, Rect2(420, 158, 900, 34))
	var hint := "Пока ни одной подсказки. Послушай, что скажет за стойкой."
	if known.found:
		hint = Words.of("Найден: %s.") % Words.low(Regulars.spice(Regulars.secret(guest)).name)
	elif known.tried.has(Regulars.secret(guest)):
		hint = Words.of("Кажется, это %s. Угости ещё раз вечером.") % Words.low(Regulars.spice(Regulars.secret(guest)).name)
	elif known.clues > 0:
		hint = Words.put("«%s»", one.clues[known.clues - 1])
	ui._text_on(panel, hint, 29, ui.CREAM, Rect2(420, 192, 920, 84))
	ui._text_on(panel, "Что пробовали", 25, ui.GOLD, Rect2(420, 288, 900, 34))
	var x := 420.0
	for spice in Regulars.SPICES:
		var tried: bool = known.tried.has(spice.id)
		var picture: Control = ui._picture("spice_" + spice.id, Rect2(x, 334, 66, 58))
		picture.modulate = Color.WHITE if tried else Color(0.25, 0.20, 0.17, 0.75)
		panel.add_child(picture)
		if tried:
			panel.add_child(ui._grade(int(known.tried[spice.id]), Rect2(x + 18, 400, 30, 30)))
		x += 84.0

	var waits: bool = coming.kind in ["night", "chapter"]
	var why: String = "Сегодня есть что рассказать."
	if coming.kind == "casual":
		why = {"": "История рассказана. Осталась дружба.", "найди любимый вкус": "Чтобы узнать, чем всё кончится, найди любимый вкус."}.get(coming.why, Words.put("Продолжение истории: %s. А поесть зайти можно всегда.", coming.why))
	ui._text_on(panel, why, 26, ui.GOLD if waits else TAN, Rect2(420, 452, 920, 72))
	ui._button_on(panel, "Ждать гостя", Rect2(1000, 556, 344, 112), true, func() -> void:
		ui._close_sheet()
		ui.night.emit(guest))
	ui._button_on(panel, "Назад", Rect2(36, 566, 220, 96), false, func() -> void: open(ui))
	x = 420.0
	var seen := Story.seen()
	for night in Story.NIGHTS:
		if Regulars.who(night.id) == guest and night.id in seen:
			var again: Button = ui._button_on(panel, "Первая ночь" if x < 430.0 else "Вторая ночь", Rect2(x, 566, 262, 96), false, func() -> void:
				ui._close_sheet()
				ui.night.emit("again " + night.id))
			again.add_theme_font_size_override("font_size", 28)
			x += 278.0
