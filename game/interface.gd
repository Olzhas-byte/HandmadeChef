extends CanvasLayer
## Everything flat on top of the kitchen: the order note, hints, buttons, the fire slider, the recipe book.
## 2 units of this layout are 1 pt on an iPhone, so nothing to press is smaller than 88 units.

signal into_pot
signal leave_out
signal done_boiling
signal give
signal again
signal chosen(id: String, fresh: int)
signal play(kind: String)
signal night(guest: String)
## Something from the shelf goes on the plate.
signal add(spice: String)
signal fire_changed(value: float)

const Book := preload("res://game/book.gd")
const Marks := preload("res://game/marks.gd")
const Taste := preload("res://game/taste.gd")
const Guests := preload("res://game/guests.gd")
const Recipes := preload("res://game/recipes.gd")
const Sound := preload("res://game/sound.gd")
const Story := preload("res://game/story.gd")
const Progress := preload("res://game/progress.gd")
const Regulars := preload("res://game/regulars.gd")
const Guestbook := preload("res://game/guestbook.gd")
const Words := preload("res://game/words.gd")

const NAMES := {"carrot": "Морковь", "beet": "Свёкла", "potato": "Картошка", "onion": "Лук", "tomato": "Помидор", "cucumber": "Огурец", "cabbage": "Капуста", "dough": "Тесто",
	"scallion": "Зелёный лук", "strawberry": "Клубника", "banana": "Банан", "naruto": "Наруто", "boiled": "Яйцо", "omelet": "Яйца"}
const TOPPINGS := {"cream": "Коснись тарелки — положи сметану", "dill": "Теперь посыпь укропом", "cheese": "Коснись тарелки — натри сыра", "sugar": "Коснись тарелки — посыпь сахарной пудрой",
	"sesame": "Коснись тарелки — посыпь кунжутом", "nori": "Коснись тарелки — поставь лист нори"}
## The licence of the sampled instruments. Its words have to go with them.
const MIT := """Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."""
const PRIVACY := "https://github.com/Olzhas-byte/HandmadeChef/blob/main/docs/privacy.md"
const SUPPORT := "https://github.com/Olzhas-byte/HandmadeChef/blob/main/docs/support.md"
const GLASS := Color(0.055, 0.040, 0.032, 0.88)
const LINE := Color(0.86, 0.66, 0.36, 0.62)
const GOLD := Color("ffc53d")
const INK := Color("3b2415")
const CREAM := Color("fff3df")
const SLIP := 254
## So far the pictures of the dishes stick out over their cards.
const MENU_HEAD := 60
const DISHES := {"borscht": preload("res://game/textures/dishes/borscht.webp"), "soup": preload("res://game/textures/dishes/soup.webp"), "salad": preload("res://game/textures/dishes/salad.webp"),
	"eggs": preload("res://game/textures/dishes/eggs.webp"), "pasta": preload("res://game/textures/dishes/pasta.webp"), "baursak": preload("res://game/textures/dishes/baursak.webp"),
	"tomato_eggs": preload("res://game/textures/dishes/tomato_eggs.webp"), "pancakes": preload("res://game/textures/dishes/pancakes.webp"), "ramen": preload("res://game/textures/dishes/ramen.webp")}
const PRODUCE := {"carrot": preload("res://game/textures/produce/carrot.webp"), "beet": preload("res://game/textures/produce/beet.webp"), "potato": preload("res://game/textures/produce/potato.webp"),
	"onion": preload("res://game/textures/produce/onion.webp"), "tomato": preload("res://game/textures/produce/tomato.webp"), "cucumber": preload("res://game/textures/produce/cucumber.webp"), "cabbage": preload("res://game/textures/produce/cabbage.webp"),
	"scallion": preload("res://game/textures/produce/scallion.webp"), "strawberry": preload("res://game/textures/produce/strawberry.webp"), "banana": preload("res://game/textures/produce/banana.webp"), "naruto": preload("res://game/textures/produce/naruto.webp"), "boiled": preload("res://game/textures/produce/boiled.webp")}
const THINGS := {"knife0": preload("res://game/textures/things/knife0.webp"), "knife1": preload("res://game/textures/things/knife1.webp"), "knife2": preload("res://game/textures/things/knife2.webp"),
	"pot0": preload("res://game/textures/things/pot0.webp"), "pot1": preload("res://game/textures/things/pot1.webp"), "pan0": preload("res://game/textures/things/pan0.webp"), "pan1": preload("res://game/textures/things/pan1.webp"),
	"spice_salt": preload("res://game/textures/things/spice_salt.webp"), "spice_pepper": preload("res://game/textures/things/spice_pepper.webp"), "spice_lemon": preload("res://game/textures/things/spice_lemon.webp"), "spice_butter": preload("res://game/textures/things/spice_butter.webp"), "spice_sugar": preload("res://game/textures/things/spice_sugar.webp"), "spice_garlic": preload("res://game/textures/things/spice_garlic.webp"), "spice_basil": preload("res://game/textures/things/spice_basil.webp"), "spice_chili": preload("res://game/textures/things/spice_chili.webp"), "spice_smoke": preload("res://game/textures/things/spice_smoke.webp"), "spice_ginger": preload("res://game/textures/things/spice_ginger.webp"), "spice_honey": preload("res://game/textures/things/spice_honey.webp")}
const PAPER := Color("f3dfb8")
const FAINT := Color("7d5a3a")
const RED := Color("b3261c")

## Set by cooking.gd.
var sound: Sound
## The drawn finger that shows a beginner what to do, see lessons.gd.
var lessons: Control

var _font: Font = preload("res://game/fonts/Nunito-ExtraBold.ttf")
var _area := Control.new()
var _note := Control.new()
var _rows: Array[Control] = []
var _plates := 1
var _hint := PanelContainer.new()
var _hint_text := Label.new()
var _action := Button.new()
## Only for guests at the counter: this vegetable does not go into the dish.
var _without := Button.new()
var _may_leave_out := false
var _book_button := Button.new()
## Who the player is by now: the level, the way to the next one, the tips. A touch opens the whole way.
var _rank := Button.new()
## How to cut this vegetable, said once the finger knows how.
var _advice := ""
var _title := Control.new()
var _boil := Control.new()
var _slider := VSlider.new()
var _scale: Control
var _sheet: Control
var _menu: HBoxContainer
## Nine dishes are wider than the screen, so their row can be pushed along.
var _menu_scroll: ScrollContainer
var _into := ""
var _pending := Signal()
var _hint_tween: Tween
## Cutting for pleasure: the button that leads there, the row of vegetables, and how many pieces lie on the board.
var _play_button := Button.new()
var _store_button := Button.new()
## Jars at the foot of the screen while a plate is being finished.
var shelf: ScrollContainer
var _for_guest := ""
var _night_button := Button.new()
var _night_words: Label
var _tray: HBoxContainer
var _tray_scroll: ScrollContainer
var _count := PanelContainer.new()
var _count_text := Label.new()


func _ready() -> void:
	var theme := Theme.new()
	theme.default_font = _font
	theme.default_font_size = 30
	_area.theme = theme
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_area)
	_make_vignette()
	_make_hint()
	_make_boil()
	_area.add_child(_note)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_button(_action, true)
	_action.custom_minimum_size = Vector2(300, 112)
	_area.add_child(_action)
	_action.pressed.connect(func() -> void: _pending.emit())
	_style_button(_without, false)
	_without.text = "Не класть"
	_without.custom_minimum_size = Vector2(230, 92)
	_without.visible = false
	_area.add_child(_without)
	_without.pressed.connect(func() -> void: leave_out.emit())
	_style_button(_book_button, false)
	_book_button.text = "Мои блюда"
	_book_button.custom_minimum_size = Vector2(296, 88)
	_book_button.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var sign := _mark(Marks.BOOK, Rect2(26, 22, 44, 44))
	_book_button.add_child(sign)
	_make_title()
	_area.add_child(_book_button)
	_book_button.pressed.connect(_open_book)
	_style_button(_play_button, false)
	_play_button.text = "Просто порезать"
	_play_button.custom_minimum_size = Vector2(296, 88)
	_area.add_child(_play_button)
	_play_button.pressed.connect(func() -> void: play.emit("carrot"))
	_style_button(_store_button, false)
	_store_button.text = "Кладовая"
	_store_button.custom_minimum_size = Vector2(296, 88)
	_area.add_child(_store_button)
	_store_button.pressed.connect(func() -> void:
		sound.play(Sound.TAP, -6.0)
		_open_store())
	_make_night_button()
	_count.add_theme_stylebox_override("panel", _glass(24))
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count_text.add_theme_color_override("font_color", CREAM)
	_count_text.add_theme_font_size_override("font_size", 28)
	_count.add_child(_count_text)
	_count.visible = false
	_area.add_child(_count)
	get_viewport().size_changed.connect(_arrange)
	_arrange()


## Keeps everything away from the notch and the home bar.
func _arrange() -> void:
	var full := get_viewport().get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(Vector2.ZERO, full)
	if OS.has_feature("mobile") and window.x > 0:
		var real := DisplayServer.get_display_safe_area()
		safe = Rect2(Vector2(real.position) * full / window, Vector2(real.size) * full / window).intersection(safe)
	safe = safe.grow(-24)
	_area.position = safe.position
	_area.size = safe.size
	_note.position = Vector2(4, 8)
	_hint.reset_size()
	_hint.position = Vector2((safe.size.x - _hint.size.x) / 2, 0.0 if _tray == null else safe.size.y - _hint.size.y - 6)
	_title.position = Vector2((safe.size.x - _title.size.x) / 2, 14)
	_action.reset_size()
	_action.position = safe.size - _action.size - Vector2(8, 6)
	_without.reset_size()
	_without.position = Vector2(4, safe.size.y - _without.size.y - 6)
	_book_button.reset_size()
	_book_button.position = Vector2(safe.size.x - _book_button.size.x, 0)
	_play_button.reset_size()
	_play_button.position = Vector2(safe.size.x - _play_button.size.x, 104)
	_store_button.reset_size()
	_store_button.position = Vector2(safe.size.x - _store_button.size.x, 208)
	if shelf:
		shelf.position = Vector2(0, safe.size.y - shelf.size.y)
		shelf.size.x = minf(safe.size.x - 330, shelf.get_child(0).get_combined_minimum_size().x)
	_night_button.reset_size()
	_night_button.position = Vector2(0, 104)
	_count.reset_size()
	_count.position = Vector2(4, safe.size.y - _count.size.y - 6)
	if _tray:
		_tray_scroll.position = Vector2(-safe.position.x, 0)
		_tray_scroll.size = Vector2(full.x, 132)
	_boil.position = Vector2.ZERO
	_boil.size = safe.size
	_slider.position = Vector2(safe.size.x - 128, 118)
	_slider.size = Vector2(96, safe.size.y - 330)
	_scale.position = Vector2((safe.size.x - 760) / 2, safe.size.y - 118)
	_scale.size = Vector2(760, 112)
	if _menu:
		var wide := _menu.get_combined_minimum_size().x
		# From edge to edge of the glass: nothing hides that the row goes on.
		_menu_scroll.size = Vector2(minf(wide, full.x), 176 + MENU_HEAD + 12)
		_menu_scroll.position = Vector2(maxf((safe.size.x - wide) / 2, -safe.position.x), safe.size.y - _menu_scroll.size.y + 2)
	if _sheet:
		_sheet.position = -_area.position
		_sheet.size = full


# --- Looks --------------------------------------------------------------------------------------

static func _glass(radius := 26, border := LINE, fill := GLASS, width := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.set_border_width_all(width)
	box.border_color = border
	box.set_content_margin_all(18)
	box.content_margin_left = 30
	box.content_margin_right = 30
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 12
	box.shadow_offset = Vector2(0, 5)
	box.anti_aliasing_size = 1.2
	return box


func _style_button(button: Button, main: bool) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: sound.play(Sound.TAP, -6.0))
	button.add_theme_font_size_override("font_size", 36 if main else 28)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := _glass(36 if main else 28, GOLD if main else LINE, GLASS, 4 if main else 2)
		if state == "pressed":
			box.bg_color = Color("5a3410")
		button.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, CREAM)


## Darker corners, as through a lens: the eye goes to the board.
func _make_vignette() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment() { vec2 p = UV * 2.0 - 1.0; float d = dot(p * vec2(0.80, 0.86), p * vec2(0.80, 0.86)); COLOR = vec4(0.06, 0.02, 0.01, smoothstep(0.45, 1.6, d) * (UV.y < 0.5 ? mix(0.35, 0.68, UV.y * 2.0) : 0.68)); }"
	var paint := ShaderMaterial.new()
	paint.shader = shader
	shade.material = paint
	add_child(shade)
	move_child(shade, 0)


func _make_hint() -> void:
	_hint.add_theme_stylebox_override("panel", _glass(30))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_text.add_theme_color_override("font_color", CREAM)
	_hint_text.add_theme_font_size_override("font_size", 32)
	_hint.add_child(_hint_text)
	_area.add_child(_hint)


func say(words: String, seconds := 0.0) -> void:
	if _hint_tween:
		_hint_tween.kill()
	_hint.visible = words != ""
	_hint.modulate.a = 1.0
	_hint_text.text = words
	_arrange()
	if seconds > 0.0:
		_hint_tween = create_tween()
		_hint_tween.tween_interval(seconds)
		_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.5)


func _offer(words: String, then: Signal) -> void:
	_action.visible = words != ""
	_action.text = words
	_pending = then
	_arrange()


# --- The order ----------------------------------------------------------------------------------

## "What shall we cook?" over the quiet kitchen. Every dish is somebody's order on a slip of paper.
func ask(recipes: Array, orders: Dictionary) -> void:
	_close_sheet()
	visible = true
	_note.visible = false
	_boil.visible = false
	_book_button.visible = true
	_play_button.visible = true
	_night_button.visible = true
	_store_button.visible = true
	var coming: Array = Regulars.ALL.keys().map(func(who: String) -> Dictionary: return Progress.next(who).merged({"who": who}))
	var fresh := coming.filter(func(one: Dictionary) -> bool: return one.kind in ["night", "chapter"]).map(func(one: Dictionary) -> String: return Regulars.ALL[one.who].name)
	var quiet := coming.all(func(one: Dictionary) -> bool: return one.kind == "closed")
	_night_words.text = "Первый гость: уровень 2" if quiet else "Гости зайдут поесть" if fresh.is_empty() else Words.of("Ждут: %s") % Words.row(fresh.slice(0, 2)) + (Words.put(" и ещё %d", fresh.size() - 2) if fresh.size() > 2 else "")
	var feast := Progress.feast()
	if feast.open and not feast.seen:
		_night_words.text = "Все восемь собрались. Ждут тебя"
	_night_button.disabled = quiet
	_night_button.modulate.a = 0.75 if quiet else 1.0
	_count.visible = false
	if _tray:
		_tray_scroll.queue_free()
		_tray = null
	_offer("", Signal())
	say("")
	_title.visible = true
	_show_rank()
	if _menu:
		_menu_scroll.queue_free()
	_menu_scroll = ScrollContainer.new()
	_menu_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	# The pictures stick out over their cards.
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_top", MENU_HEAD)
	room.add_theme_constant_override("margin_bottom", 12)
	room.add_theme_constant_override("margin_left", 28)
	room.add_theme_constant_override("margin_right", 28)
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	_menu_scroll.add_child(room)
	_menu = HBoxContainer.new()
	_menu.add_theme_constant_override("separation", 16)
	_menu.mouse_filter = Control.MOUSE_FILTER_PASS
	room.add_child(_menu)
	var ready := recipes.filter(func(recipe: Dictionary) -> bool: return Progress.open(recipe))
	for recipe in recipes:
		_menu.add_child(_slip(recipe, orders[recipe.id], recipe == ready[-1]) if recipe in ready else _locked(recipe))
	for card: Control in _menu.get_children():
		card.mouse_filter = Control.MOUSE_FILTER_PASS
	_area.add_child(_menu_scroll)
	_arrange()
	_show_best.call_deferred(ready.size() - 1)
	if Progress.news() and Progress.pretend == 0:
		_tell_level()


## The newest dish is in sight, with something on both sides of it.
func _show_best(which: int) -> void:
	await get_tree().process_frame
	if not is_instance_valid(_menu) or which >= _menu.get_child_count():
		return
	var card: Control = _menu.get_child(which)
	_menu_scroll.scroll_horizontal = int(card.position.x + 28 + card.size.x / 2 - _menu_scroll.size.x / 2)


func _mark(kind: int, place: Rect2) -> Control:
	var mark := Marks.new()
	mark.kind = kind
	mark.position = place.position
	mark.size = place.size
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark


## The question over the kitchen, dressed as the head of a menu.
func _make_title() -> void:
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size = Vector2(500, 84)
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", _glass(22, LINE, GLASS, 2))
	plate.size = _title.size
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(plate)
	_title.add_child(_mark(Marks.LAURELS, Rect2(Vector2.ZERO, _title.size)))
	var words := _label("Чей заказ возьмём?", 33, CREAM)
	words.size = Vector2(500, 90)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_child(words)
	_title.add_child(_mark(Marks.HAT, Rect2(228, -24, 44, 44)))
	_area.add_child(_title)
	_style_button(_rank, false)
	_rank.custom_minimum_size = Vector2(430, 92)
	_rank.pressed.connect(_open_way)
	_area.add_child(_rank)


func _show_rank() -> void:
	for child in _rank.get_children():
		child.queue_free()
	_rank.add_child(_mark(Marks.HAT, Rect2(20, 20, 52, 52)))
	var words := _label(Words.put("Уровень %d", Progress.level()), 28, CREAM)
	words.position = Vector2(88, 10)
	_rank.add_child(words)
	var bar := _mark(Marks.BAR, Rect2(88, 58, 206, 14))
	bar.part = Progress.way_up(Book.stars())
	_rank.add_child(bar)
	_rank.add_child(_mark(Marks.COIN, Rect2(318, 28, 36, 36)))
	var coins := _label(str(Progress.coins()), 28, GOLD)
	coins.position = Vector2(362, 26)
	_rank.add_child(coins)
	_rank.position = Vector2.ZERO
	_rank.reset_size()
	_rank.visible = true


func _slip(recipe: Dictionary, order: Dictionary, best := false) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _card(best, state == "pressed"))
	button.custom_minimum_size = Vector2(SLIP, 176)
	var picture := TextureRect.new()
	picture.texture = DISHES[recipe.id]
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size = Vector2(170, 112)
	picture.position = Vector2((SLIP - 170) / 2.0, -52)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(picture)
	button.pressed.connect(_open_order.bind(recipe, order))
	var y := 56
	for line in [[recipe.name, _fitting(recipe.name, 32), CREAM if best else INK], [order.guest, 23, Color("d8b98c") if best else FAINT], [Words.put("«%s»", Guests.WISHES[order.wish].slip), 24, GOLD if best else RED]]:
		var words := _label(line[0], line[1], line[2])
		words.position = Vector2(0, y)
		words.size = Vector2(SLIP, 40)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(words)
		y += 43 if y == 56 else 32
	if best:
		button.add_child(_mark(Marks.CROWN, Rect2(SLIP - 40, -20, 50, 50)))
	return button


## Long names are written smaller, so that they stay on their slip.
static func _fitting(words: String, size: int) -> int:
	return mini(size, int(SLIP * 1.62 / Words.of(words).length()))


## A dish that is still ahead: only its shape and the level that opens it.
func _locked(recipe: Dictionary) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	var look := _glass(18, Color(1, 1, 1, 0.14), Color(0.09, 0.07, 0.09, 0.80))
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, look)
	button.custom_minimum_size = Vector2(SLIP, 176)
	var picture := _picture(recipe.id, Rect2((SLIP - 170) / 2.0, -52, 170, 112))
	picture.modulate = Color(0.10, 0.08, 0.10, 0.92)
	button.add_child(picture)
	button.add_child(_mark(Marks.LOCK, Rect2(SLIP / 2.0 - 24, -20, 48, 48)))
	var y := 62
	for line in [[recipe.name, _fitting(recipe.name, 30), Color("b9aa98")], [Words.put("с %d уровня", recipe.level), 25, GOLD]]:
		var words := _label(line[0], line[1], line[2])
		words.position = Vector2(0, y)
		words.size = Vector2(SLIP, 40)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(words)
		y += 48
	button.pressed.connect(_open_way)
	return button


## A dish by its name, or one of the drawn signs.
func _picture(what: String, place: Rect2) -> Control:
	if what == "hat":
		return _mark(Marks.HAT, Rect2(place.get_center() - Vector2.ONE * place.size.y / 2, Vector2.ONE * place.size.y))
	if what == "basket":
		var heap := Control.new()
		heap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heap.position = place.position
		for one in [["cabbage", 0.52, 0.02, 0.34], ["tomato", 0.12, 0.20, 0.32], ["carrot", 0.22, 0.46, 0.60]]:
			heap.add_child(_picture(one[0], Rect2(Vector2(one[1], one[2]) * place.size, Vector2(one[3] * place.size.x, 0.62 * place.size.y))))
		return heap
	var picture := TextureRect.new()
	picture.texture = DISHES[what] if DISHES.has(what) else THINGS.get(what, PRODUCE.get(what))
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.position = place.position
	picture.size = place.size
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


## A panel in the middle of the screen, everything else goes dark.
func _open_panel(size: Vector2, dark := 0.62) -> Panel:
	var sheet := _open_sheet(dark)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _glass(34, GOLD, Color(0.085, 0.060, 0.050, 0.97), 3))
	panel.size = size
	panel.position = (get_viewport().get_visible_rect().size - size) / 2
	sheet.add_child(panel)
	return panel


func _button_on(panel: Control, words: String, place: Rect2, main: bool, then: Callable) -> Button:
	var button := Button.new()
	_style_button(button, main)
	button.text = words
	button.custom_minimum_size = place.size
	button.position = place.position
	button.pressed.connect(then)
	panel.add_child(button)
	return button


func _text_on(panel: Control, words: String, size: int, tone: Color, place: Rect2, middle := false) -> Label:
	var label := _label(words, size, tone)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = place.position
	label.size = place.size
	if middle:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return label


## The order itself: who asks and for what, what the dish needs, and which produce goes into it.
func _open_order(recipe: Dictionary, order: Dictionary) -> void:
	# The very first dish begins at once.
	if Book.dishes().is_empty():
		chosen.emit(recipe.id, 0)
		return
	var panel := _open_panel(Vector2(1240, 610))
	panel.add_child(_picture(recipe.id, Rect2(40, 40, 380, 260)))
	_text_on(panel, recipe.name, 50, CREAM, Rect2(40, 312, 380, 64), true)
	_text_on(panel, Words.of("Просит: ") + Words.of(Guests.WISHES[order.wish].slip), 28, GOLD, Rect2(40, 380, 380, 40), true)
	_text_on(panel, Words.row([order.guest, order.who]), 28, Color("d8b98c"), Rect2(470, 36, 640, 40))
	_text_on(panel, Words.put("«%s»", order.ask) if order.ask else "Сегодня без историй. Просто хочется есть.", 32, CREAM, Rect2(470, 80, 720, 140))
	var y := 236
	var grade := Progress.knife()
	var needs := [["knife%d" % grade, Words.of("Нож: ") + Words.of(Progress.KNIVES[grade]), grade >= recipe.knife, Words.of("нужен ") + Words.of(Progress.KNIVES[recipe.knife])]]
	if recipe.ware in ["pot", "pan"]:
		var heavy := Progress.heavy(recipe.ware)
		needs.append([recipe.ware + str(int(heavy)), {"pot": ["Тонкая кастрюля", "Толстая кастрюля"], "pan": ["Тонкая сковорода", "Чугунная сковорода"]}[recipe.ware][int(heavy)], heavy, "следи за огнём"])
	var x := 470
	for need in needs:
		panel.add_child(_picture(need[0], Rect2(x, y - 6, 76, 66)))
		_text_on(panel, need[1], 26, CREAM, Rect2(x + 90, y - 4, 280, 34))
		_text_on(panel, "подходит" if need[2] else need[3], 22, Color("9ad07c") if need[2] else GOLD, Rect2(x + 90, y + 28, 280, 30))
		x += 372
	_text_on(panel, Words.of("Продукты") + ("" if recipe.fresh == 0 else Words.of(": лучше ") + Words.low(Progress.FRESH[recipe.fresh])), 26, CREAM, Rect2(470, 318, 700, 36))
	var picked := [0]
	var buttons: Array[Button] = []
	var cook := _button_on(panel, "Готовить", Rect2(820, 482, 380, 104), true, func() -> void: chosen.emit(recipe.id, picked[0]))
	var show := func() -> void:
		for i in buttons.size():
			var box := _glass(24, GOLD if i == picked[0] else LINE, Color("5a3410") if i == picked[0] else GLASS, 4 if i == picked[0] else 2)
			for state in ["normal", "hover", "pressed", "disabled"]:
				buttons[i].add_theme_stylebox_override(state, box)
		cook.text = "Готовить" if Progress.PRICE[picked[0]] == 0 else Words.put("Готовить за %d", Progress.PRICE[picked[0]])
	for i in 3:
		var can: bool = Progress.level() >= Progress.FRESH_LEVEL[i]
		var button := _button_on(panel, "", Rect2(470 + i * 246, 360, 234, 104), false, func() -> void:
			picked[0] = i
			show.call())
		button.disabled = not can or Progress.coins() < Progress.PRICE[i]
		button.modulate.a = 0.5 if button.disabled else 1.0
		_text_on(button, Progress.FRESH[i], 25, CREAM, Rect2(0, 16, 234, 34), true)
		_text_on(button, Words.put("с %d уровня", Progress.FRESH_LEVEL[i]) if not can else ("бесплатно" if i == 0 else Words.put("%d чаевых", Progress.PRICE[i])), 22, GOLD, Rect2(0, 54, 234, 30), true)
		buttons.append(button)
	show.call()
	_button_on(panel, "Назад", Rect2(470, 490, 220, 92), false, _close_sheet)
	panel.add_child(_mark(Marks.COIN, Rect2(712, 518, 36, 36)))
	_text_on(panel, str(Progress.coins()), 28, GOLD, Rect2(756, 516, 70, 40))


## A new level: what it brings. Several at once for those who have played before.
func _tell_level() -> void:
	var news := Progress.news()
	var all := []
	for level in range(news[0], news[1] + 1):
		all.append_array(Progress.gifts(level))
	var wide := maxf(all.size() * 300.0 + 80.0, 760.0)
	var panel := _open_panel(Vector2(minf(wide, 1560.0), 600), 0.72)
	_text_on(panel, Words.put("Уровень %d", news[1]), 56, GOLD, Rect2(0, 26, panel.size.x, 70), true)
	_text_on(panel, Progress.TITLES[news[1] - 1], 32, CREAM, Rect2(0, 98, panel.size.x, 44), true)
	var row := _row_on(panel, Rect2(40, 156, panel.size.x - 80, 304))
	if row.get_parent().size.x > all.size() * 300.0:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.custom_minimum_size.x = panel.size.x - 80
	for gift in all:
		row.add_child(_gift(gift, 284))
	_button_on(panel, "Отлично", Rect2(panel.size.x / 2 - 170, 464, 340, 108), true, _close_sheet)
	Progress.told()
	sound.play(Sound.PRAISE, -5.0)


func _gift(gift: Array, wide: float) -> Control:
	var card := Control.new()
	card.custom_minimum_size = Vector2(wide, 292)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(_picture(gift[0], Rect2(20, 6, wide - 40, 130)))
	_text_on(card, gift[1], 27, CREAM, Rect2(6, 146, wide - 12, 40), true)
	_text_on(card, gift[2], 22, Color("d8b98c"), Rect2(6, 222 if Words.of(gift[1]).length() > 16 else 184, wide - 12, 60), true)
	return card


func _row_on(parent: Control, place: Rect2) -> HBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = place.position
	scroll.size = place.size
	parent.add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	scroll.add_child(row)
	return row


## All ten levels side by side: what is behind and what is still ahead.
func _open_way() -> void:
	var sheet := _open_sheet(0.86)
	var full := get_viewport().get_visible_rect().size
	var stars := Book.stars()
	var now := Progress.level()
	_text_on(sheet, Words.put("Уровень %d · %s", [now, Progress.TITLES[now - 1]]), 46, CREAM, Rect2(_area.position + Vector2(8, 0), Vector2(1100, 60)))
	_text_on(sheet, Words.put("Звёзд: %d. До следующего уровня: %d", [stars, Progress.STARS[now] - stars]) if now < Progress.STARS.size() and Progress.pretend == 0 else Words.put("Звёзд: %d", stars), 28, GOLD, Rect2(_area.position + Vector2(10, 62), Vector2(1100, 40)))
	_button_on(sheet, "Назад", Rect2(full.x - _area.position.x - 220, _area.position.y, 220, 96), true, _close_sheet)
	var row := _row_on(sheet, Rect2(_area.position.x, 160, full.x - _area.position.x * 2, full.y - 190))
	var here: Control
	for level in range(1, Progress.STARS.size() + 1):
		var gifts := Progress.gifts(level)
		var card := Panel.new()
		var done := level <= now
		card.add_theme_stylebox_override("panel", _glass(26, GOLD if level == now else LINE, Color(0.15, 0.095, 0.06, 0.96) if done else Color(0.07, 0.06, 0.07, 0.92), 4 if level == now else 2))
		card.custom_minimum_size = Vector2(maxf(gifts.size() * 260.0, 260.0) + 40, 540)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(card)
		if level == now:
			here = card
		_text_on(card, Words.put("Уровень %d", level), 34, GOLD if done else Color("b9aa98"), Rect2(0, 20, card.custom_minimum_size.x, 46), true)
		card.add_child(_mark(Marks.TICK if done else Marks.LOCK, Rect2(card.custom_minimum_size.x / 2 - 22, 72, 44, 44)))
		for i in gifts.size():
			var gift := _gift(gifts[i], 260)
			gift.position = Vector2(20 + i * 260, 140)
			gift.modulate.a = 1.0 if done else 0.55
			card.add_child(gift)
		var who: Array = Recipes.ALL.filter(func(recipe: Dictionary) -> bool: return recipe.level == level).map(func(recipe: Dictionary) -> String: return Words.row([Guests.STORIES[recipe.id].guest, Guests.STORIES[recipe.id].who]))
		var late := Story.NIGHTS.filter(func(one: Dictionary) -> bool: return one.level == level).map(func(one: Dictionary) -> String: return one.story.title)
		if late.size():
			who.append(Words.of("ночью: ") + Words.row(late))
		_text_on(card, "\n".join(who), 24, CREAM if done else Color("b9aa98"), Rect2(12, 448, card.custom_minimum_size.x - 24, 80), true)
	# The present level comes into sight by itself, with a bit of the one before it.
	await get_tree().process_frame
	if is_instance_valid(here):
		(row.get_parent() as ScrollContainer).scroll_horizontal = int(here.position.x - 120)


## A card of thick paper; the first one is dark with a golden edge that glows.
func _card(best: bool, pressed: bool) -> StyleBoxFlat:
	var box := _glass(18, GOLD if best else Color("fff3d6"), Color(0.16, 0.085, 0.045, 0.94) if best else PAPER, 4 if best else 2)
	if pressed:
		box.bg_color = box.bg_color.darkened(0.15)
	if best:
		box.shadow_color = Color(1.0, 0.62, 0.14, 0.42)
		box.shadow_size = 18
		box.shadow_offset = Vector2.ZERO
	return box


func _hide_choice() -> void:
	_close_sheet()
	_title.visible = false
	_rank.visible = false
	_play_button.visible = false
	_night_button.visible = false
	_store_button.visible = false
	if _menu:
		# The whole strip goes, not only the cards: left behind it would take every touch in the lower part of the screen.
		_menu_scroll.queue_free()
		_menu = null


## The board without an order: vegetables to choose from, and nobody who judges.
func start_free(kinds: Array) -> void:
	_hide_choice()
	_book_button.visible = false
	_tray_scroll = ScrollContainer.new()
	_tray_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tray_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var room := MarginContainer.new()
	room.add_theme_constant_override("margin_left", 28)
	room.add_theme_constant_override("margin_right", 28)
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	_tray_scroll.add_child(room)
	_tray = HBoxContainer.new()
	_tray.add_theme_constant_override("separation", 12)
	_tray.mouse_filter = Control.MOUSE_FILTER_PASS
	room.add_child(_tray)
	for kind: String in kinds:
		var button := Button.new()
		_style_button(button, false)
		button.custom_minimum_size = Vector2(150, 124)
		var picture := TextureRect.new()
		picture.texture = PRODUCE[kind]
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.position = Vector2(12, 8)
		picture.size = Vector2(126, 78)
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(picture)
		var words := _label(NAMES[kind], 23 if Words.of(NAMES[kind]).length() < 10 else 20, CREAM)
		words.position = Vector2(0, 84)
		words.size = Vector2(150, 34)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(words)
		button.pressed.connect(func() -> void: play.emit(kind))
		button.set_meta("kind", kind)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		_tray.add_child(button)
	_area.add_child(_tray_scroll)
	_offer("Готово", again)
	say("Режь как хочешь. Никто не торопит", 4.0)


## 1 unit of the kitchen is about 7 cm: the carrot is 17 cm long.
func free_board(kind: String, pieces: int, thinnest: float) -> void:
	for button in _tray.get_children():
		button.modulate = Color.WHITE if button.get_meta("kind") == kind else Color(1, 1, 1, 0.72)
	_count.visible = pieces > 1
	if pieces > 1:
		say("")
	_count_text.text = Words.put("Кусочков: %d   ·   самый тонкий: %s мм", [pieces, Words.tenths(thinnest * 70.0)])
	_arrange()


## The door to the story: a lit window with rain on it.
func _make_night_button() -> void:
	_night_button.focus_mode = Control.FOCUS_NONE
	_night_button.custom_minimum_size = Vector2(430, 108)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := _glass(28, GOLD, Color(0.05, 0.07, 0.13, 0.92) if state != "pressed" else Color("5a3410"), 3)
		box.shadow_color = Color(1.0, 0.62, 0.14, 0.42)
		box.shadow_size = 16
		box.shadow_offset = Vector2.ZERO
		_night_button.add_theme_stylebox_override(state, box)
	_night_button.add_child(_mark(Marks.MOON, Rect2(22, 26, 56, 56)))
	var head := _label("Полуночная кухня", 32, CREAM)
	head.position = Vector2(94, 12)
	_night_button.add_child(head)
	_night_words = _label("", 24, GOLD)
	_night_words.position = Vector2(94, 56)
	_night_button.add_child(_night_words)
	_area.add_child(_night_button)
	_night_button.pressed.connect(func() -> void:
		sound.play(Sound.TAP, -6.0)
		Guestbook.open(self))


## The scene is somewhere else.
func leave() -> void:
	_hide_choice()
	_hide_shelf()
	_without.visible = false
	visible = false


func start(recipe: Dictionary, guest: Dictionary, portions := 1) -> void:
	var order: Array = recipe.order
	_for_guest = Regulars.by_name(guest.guest.split(" ")[0])
	_hide_choice()
	for child in _note.get_children():
		child.queue_free()
	_rows.clear()
	var paper := Panel.new()
	var look := _glass(6, Color(0.55, 0.38, 0.2, 0.35), PAPER, 1)
	paper.add_theme_stylebox_override("panel", look)
	var serving := ["Подать"] if portions == 1 else ["Первая тарелка", "Вторая тарелка"]
	_plates = serving.size()
	paper.size = Vector2(330, 178 + 42 * (order.size() + 1 + _plates))
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.rotation_degrees = -1.6
	_note.scale = Vector2.ONE * 0.84
	_note.add_child(paper)
	var title := _label(recipe.name, 42 if Words.of(recipe.name).length() < 8 else 34 if Words.of(recipe.name).length() < 14 else 25, INK)
	title.position = Vector2(26, 14)
	paper.add_child(title)
	var y := 76
	for words in order.map(func(kind: String) -> String: return NAMES[kind]) + [recipe.task] + serving:
		var row := Marks.new()
		row.kind = Marks.BOX
		row.position = Vector2(26, y)
		row.size = Vector2(30, 30)
		paper.add_child(row)
		var label := _label(words, 28, INK)
		label.position = Vector2(70, y - 5)
		paper.add_child(label)
		row.set_meta("words", label)
		_rows.append(row)
		y += 42
	for line in [[Words.of(guest.guest) + ":", FAINT], [Words.put("«%s»", guest.get("slip", Guests.WISHES[guest.wish].slip)), RED]]:
		var words := _label(line[0], 26, line[1])
		words.position = Vector2(26, y + 8)
		paper.add_child(words)
		y += 34
	var pin := Marks.new()
	pin.kind = Marks.PIN
	pin.position = Vector2(150, -12)
	pin.size = Vector2(28, 28)
	paper.add_child(pin)
	_note.visible = true
	_boil.visible = false
	_book_button.visible = true
	_into = recipe.into
	_may_leave_out = guest.get("choosy", false)
	_without.visible = false


func _label(words: String, size: int, tone: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", _font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tone)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _tick(count: int) -> void:
	for i in _rows.size():
		_rows[i].on = i < count
		_rows[i].queue_redraw()


func show_cutting(step: int, first: bool, advice := "") -> void:
	_advice = advice
	_tick(step)
	_offer("", Signal())
	_without.visible = _may_leave_out
	if first:
		say("Проведи пальцем поперёк — там и разрежет")
	else:
		say(advice if advice else "Режь как хочешь", 4.5 if advice else 2.5)
		_advice = ""


func cut_done(_pieces: int) -> void:
	say(_advice, 4.5)
	_advice = ""
	if not _action.visible:
		_offer(_into, into_pot)


## The line on the order is crossed out.
func left_out(step: int) -> void:
	_rows[step].visible = false
	var words: Label = _rows[step].get_meta("words")
	words.modulate.a = 0.40
	var line := ColorRect.new()
	line.color = INK
	line.position = Vector2(-4, words.size.y * 0.54)
	line.size = Vector2(words.size.x + 8, 3)
	words.add_child(line)
	_without.visible = false


func show_dropping() -> void:
	_without.visible = false
	_offer("", Signal())
	say("")


# --- Boiling ------------------------------------------------------------------------------------

func _make_boil() -> void:
	_boil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boil.visible = false
	_area.add_child(_boil)
	_slider.min_value = 0.0
	_slider.max_value = 1.0
	_slider.step = 0.01
	_slider.value = 0.6
	_slider.focus_mode = Control.FOCUS_NONE
	var knob := Marks.new()
	knob.kind = Marks.FIRE
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.follow = _slider
	knob.set_anchors_preset(Control.PRESET_FULL_RECT)
	var empty := StyleBoxEmpty.new()
	for part in ["slider", "grabber_area", "grabber_area_highlight"]:
		_slider.add_theme_stylebox_override(part, empty)
	var clear := ImageTexture.create_from_image(Image.create(96, 96, false, Image.FORMAT_RGBA8))
	for part in ["grabber", "grabber_highlight", "grabber_disabled"]:
		_slider.add_theme_icon_override(part, clear)
	_slider.add_child(knob)
	_slider.value_changed.connect(func(value: float) -> void:
		fire_changed.emit(value)
		knob.queue_redraw())
	_boil.add_child(_slider)
	_scale = Marks.new()
	_scale.kind = Marks.SCALE
	_scale.font = _font
	_scale.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boil.add_child(_scale)


func show_cooking(recipe: Dictionary, fire: float) -> void:
	_tick(_rows.size() - 1 - _plates)
	_boil.visible = recipe.heat
	_slider.value = fire
	_scale.over = recipe.over
	# There is nothing to serve before the first egg, pancake or noodle.
	var empty: bool = recipe.eggs or recipe.adds != ""
	_offer("" if empty else "Готово", done_boiling)
	say(recipe.hint, 0.0 if empty else 6.0)


## Something has been poured or thrown in, see stove.gd: from now on the dish may be served.
func put_in(words: String, seconds: float) -> void:
	_offer("Готово", done_boiling)
	say(words, seconds)


func egg_broken(count: int, most: int) -> void:
	_offer("Готово", done_boiling)
	say("Можно ещё одно" if count < most else "Хватит! Теперь следи за огнём", 3.0)


func show_pot(pieces: Array, foam: float) -> void:
	var dots := []
	for piece in pieces:
		dots.append([piece.done, piece.kind])
	_scale.dots = dots
	_scale.queue_redraw()
	if foam > 0.6 and (not _hint.visible or _hint.modulate.a < 0.1):
		say("Пена поднимается! Помешай или убавь огонь", 2.5)


# --- Serving ------------------------------------------------------------------------------------

func show_serving(recipe: Dictionary, ready := 0) -> void:
	_tick(_rows.size() - _plates + ready)
	_boil.visible = false
	_offer("", Signal())
	say(TOPPINGS[recipe.garnish[0]] if recipe.garnish[0] != "dill" else "Коснись тарелки — посыпь укропом")
	_show_shelf()


## One thing of the cook's own goes on every plate, or nothing. The signs remind what this guest thought of it.
func _show_shelf() -> void:
	_hide_shelf()
	shelf = ScrollContainer.new()
	shelf.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	shelf.size = Vector2(100, 176)
	_area.add_child(shelf)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _glass(24))
	shelf.add_child(frame)
	var column := VBoxContainer.new()
	frame.add_child(column)
	column.add_child(_label("Добавь одно от себя. Или ничего.", 23, GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	var tried: Dictionary = Regulars.record(_for_guest).tried if _for_guest else {}
	for one in Regulars.SPICES:
		var left := Progress.stock(one.id)
		if left == 0:
			continue
		var jar := Button.new()
		jar.name = one.id
		jar.focus_mode = Control.FOCUS_NONE
		jar.custom_minimum_size = Vector2(108, 108)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := _glass(18, GOLD if state == "pressed" else Color(1, 1, 1, 0.12), Color("5a3410") if state == "pressed" else Color(0.20, 0.13, 0.09, 0.9))
			box.set_content_margin_all(0)
			jar.add_theme_stylebox_override(state, box)
		jar.mouse_filter = Control.MOUSE_FILTER_PASS
		jar.add_child(_picture("spice_" + one.id, Rect2(16, 8, 76, 62)))
		_text_on(jar, one.name, 20, CREAM, Rect2(0, 74, 108, 28), true)
		if left > 0:
			_text_on(jar, "%d" % left, 20, GOLD, Rect2(82, 2, 22, 24))
		if tried.has(one.id):
			jar.add_child(_grade(int(tried[one.id]), Rect2(4, 4, 28, 28)))
		jar.pressed.connect(func() -> void: add.emit(one.id))
		row.add_child(jar)
	_arrange()
	await get_tree().process_frame
	_arrange()


## The very taste, liked, neither, or never again.
func _grade(grade: int, place: Rect2) -> Control:
	var mark := _mark({2: Marks.HEART, 1: Marks.TICK, 0: Marks.SAME, -1: Marks.CROSS}[grade], place)
	mark.on = true
	return mark


func _hide_shelf() -> void:
	if shelf:
		shelf.queue_free()
		shelf = null


## A jar has been opened: the shelf goes away, and the plate may be given even without herbs.
func added(spice: String) -> void:
	_hide_shelf()
	say(Words.of("Добавлено: %s") % Words.low(Regulars.spice(spice).name), 2.0)
	_offer("Подать", give)


## Everything that the cook owns: knives, pots, and what stands on the shelf.
func _open_store() -> void:
	var sheet := _open_sheet(0.86)
	var full := get_viewport().get_visible_rect().size
	_text_on(sheet, "Кладовая", 46, CREAM, Rect2(_area.position + Vector2(8, 0), Vector2(600, 60)))
	_text_on(sheet, Words.put("Добавки кладут на готовую тарелку, по одной. Горсти хватает на %d блюда.", Progress.HANDFUL), 26, Color("d8b98c"), Rect2(_area.position + Vector2(10, 62), Vector2(1000, 40)))
	sheet.add_child(_mark(Marks.COIN, Rect2(full.x - _area.position.x - 400, _area.position.y + 26, 44, 44)))
	_text_on(sheet, str(Progress.coins()), 36, GOLD, Rect2(full.x - _area.position.x - 346, _area.position.y + 22, 110, 50))
	_button_on(sheet, "Назад", Rect2(full.x - _area.position.x - 220, _area.position.y, 220, 96), true, _close_sheet)
	var row := _row_on(sheet, Rect2(_area.position.x, 140, full.x - _area.position.x * 2, full.y - 160))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	row.add_child(grid)
	var now := Progress.level()
	var knife := Progress.knife()
	var things := [["knife%d" % knife, "Нож", Progress.KNIVES[knife], "" if knife == 2 else Words.put("лучше: с %d уровня", [4, 9][knife])]]
	for ware in [["pot", "Кастрюля", ["тонкая", "толстая"], 6], ["pan", "Сковорода", ["тонкая", "чугунная"], 7]]:
		var heavy := int(Progress.heavy(ware[0]))
		things.append([ware[0] + str(heavy), ware[1], ware[2][heavy], "" if heavy else Words.put("лучше: с %d уровня", ware[3])])
	for thing in things:
		var card := _store_card(grid, thing[0], thing[1], true)
		_text_on(card, thing[2], 24, GOLD, Rect2(0, 190, 222, 34), true)
		_text_on(card, thing[3], 21, Color("d8b98c"), Rect2(0, 226, 222, 34), true)
	for one in Regulars.SPICES:
		var have: bool = now >= one.level
		var card := _store_card(grid, "spice_" + one.id, one.name, have)
		var left := Progress.stock(one.id)
		if not have:
			_text_on(card, Words.put("с %d уровня", one.level), 24, GOLD, Rect2(0, 206, 222, 34), true)
		elif left < 0:
			_text_on(card, "всегда есть", 24, GOLD, Rect2(0, 206, 222, 34), true)
		else:
			_text_on(card, Words.put("осталось: %d", left), 22, Color("d8b98c"), Rect2(0, 176, 222, 30), true)
			var more := _button_on(card, Words.put("+%d за %d   ", [Progress.HANDFUL, Progress.SPICE_PRICE]), Rect2(16, 210, 190, 88), false, func() -> void:
				if Progress.buy(one.id):
					sound.play(Sound.TAP, -4.0)
					var at: int = (row.get_parent() as ScrollContainer).scroll_horizontal
					_show_rank()
					_open_store()
					await get_tree().process_frame
					for scroll in _sheet.find_children("*", "ScrollContainer", true, false):
						scroll.scroll_horizontal = at)
			more.add_theme_font_size_override("font_size", 27)
			more.add_child(_mark(Marks.COIN, Rect2(136, 30, 28, 28)))
			more.mouse_filter = Control.MOUSE_FILTER_PASS
			more.disabled = Progress.coins() < Progress.SPICE_PRICE
			more.modulate.a = 0.5 if more.disabled else 1.0


func _store_card(grid: Container, picture: String, words: String, have: bool) -> Panel:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", _glass(24, LINE, Color(0.15, 0.095, 0.06, 0.96) if have else Color(0.07, 0.06, 0.07, 0.92)))
	card.custom_minimum_size = Vector2(222, 304)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(card)
	var drawn := _picture(picture, Rect2(26, 14, 170, 118))
	drawn.modulate = Color.WHITE if have else Color(0.12, 0.10, 0.12, 0.9)
	card.add_child(drawn)
	_text_on(card, words, 26, CREAM if have else Color("b9aa98"), Rect2(0, 138, 222, 36), true)
	return card


func garnished(recipe: Dictionary, times: int) -> void:
	if times == 1:
		_offer("Подать", give)
	say(TOPPINGS[recipe.garnish[times]] if times < recipe.garnish.size() else "")


## The guest speaks: everything flat goes away.
func hush() -> void:
	_tick(_rows.size())
	_offer("", Signal())
	say("")
	_hide_shelf()
	_note.visible = false
	_book_button.visible = false


func show_praise(opinion: Dictionary, photo: Image, recipe: Dictionary) -> void:
	_book_button.visible = false
	var number := Book.add(photo, opinion.stars, recipe.name)
	var sheet := _open_sheet()
	var card := _polaroid(photo, Words.put("%s №%d", [recipe.name, number]), opinion.stars, 440)
	card.rotation_degrees = -3
	sheet.add_child(card)
	var side := Vector2(card.size.x + 70, 0)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _glass(30))
	var speech := Words.put("%s:\n«%s»", [opinion.guest, opinion.after if opinion.get("after", "") != "" else opinion.words])
	if opinion.get("note", "") != "":
		speech += "\n\n" + opinion.note
	var words := _label(speech, 30 if speech.length() > 90 else 36, CREAM)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(620, 0)
	panel.add_child(words)
	panel.position = side
	sheet.add_child(panel)
	var coin := _mark(Marks.COIN, Rect2(0, 0, 38, 38))
	sheet.add_child(coin)
	var tips := _label("+%d" % opinion.get("tips", 0), 32, GOLD)
	sheet.add_child(tips)
	var more := Button.new()
	_style_button(more, true)
	more.text = "Готовить ещё"
	more.custom_minimum_size = Vector2(330, 112)
	more.pressed.connect(func() -> void: again.emit())
	sheet.add_child(more)
	var album := Button.new()
	_style_button(album, false)
	album.text = "Мои блюда"
	album.custom_minimum_size = Vector2(250, 112)
	album.pressed.connect(func() -> void:
		_close_sheet()
		_open_book(true))
	sheet.add_child(album)
	var full := get_viewport().get_visible_rect().size
	var width := side.x + 620.0
	var origin := Vector2((full.x - width) / 2, (full.y - card.size.y) / 2)
	card.position = origin
	panel.position = origin + side
	coin.position = panel.position + Vector2(548, 22)
	tips.position = panel.position + Vector2(594, 18)
	more.position = origin + Vector2(side.x, card.size.y - 150)
	album.position = more.position + Vector2(360, 0)
	card.pivot_offset = card.size / 2
	card.scale = Vector2.ONE * 0.6
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _polaroid(photo: Image, words: String, stars: int, side: int) -> Panel:
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", _glass(8, Color(0, 0, 0, 0.08), Color("fbf4e6"), 1))
	card.size = Vector2(side + 40, side + 132)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.position = Vector2(20, 20)
	picture.size = Vector2(side, side)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if photo:
		picture.texture = ImageTexture.create_from_image(photo)
	card.add_child(picture)
	var label := _label(words, int(side * 0.085), INK)
	label.position = Vector2(20, side + 24)
	label.size = Vector2(side, 40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(label)
	var row := Marks.new()
	row.kind = Marks.STARS
	row.stars = stars
	row.position = Vector2(20, side + 34 + side * 0.10)
	row.size = Vector2(side, 48)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	return card


func _open_sheet(dark := 0.62) -> Control:
	_close_sheet()
	_sheet = Control.new()
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.01, dark)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.add_child(shade)
	_area.add_child(_sheet)
	_arrange()
	return _sheet


func _close_sheet() -> void:
	if _sheet:
		_sheet.queue_free()
		_sheet = null


## The dishes the cook has made, first to last: this is where progress can be seen.
func _open_book(finished := false) -> void:
	var sheet := _open_sheet()
	var full := get_viewport().get_visible_rect().size
	var title := _label("Мои блюда", 46, CREAM)
	title.position = _area.position + Vector2(8, 2)
	var rank := _label(Words.put("%s · звёзд: %d", [Progress.TITLES[Progress.level() - 1], Book.stars()]), 28, GOLD)
	rank.position = _area.position + Vector2(10, 62)
	sheet.add_child(rank)
	sheet.add_child(title)
	var back := Button.new()
	_style_button(back, true)
	back.text = "Готовить ещё" if finished else "Назад"
	back.custom_minimum_size = Vector2(260, 96)
	back.pressed.connect(func() -> void:
		if finished:
			again.emit()
		else:
			_close_sheet())
	sheet.add_child(back)
	back.reset_size()
	back.position = Vector2(full.x - _area.position.x - back.size.x, _area.position.y)
	var about := Button.new()
	_style_button(about, false)
	about.text = "Настройки"
	about.custom_minimum_size = Vector2(220, 96)
	about.pressed.connect(_open_about.bind(finished))
	sheet.add_child(about)
	about.reset_size()
	about.position = back.position - Vector2(about.size.x + 24, 0)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = Vector2(_area.position.x, 150)
	scroll.size = Vector2(full.x - _area.position.x * 2, full.y - 180)
	sheet.add_child(scroll)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 34)
	scroll.add_child(line)
	var dishes := Book.dishes()
	if dishes.is_empty():
		var empty := _label("Здесь появятся снимки твоих блюд", 36, CREAM)
		empty.position = Vector2(_area.position.x + 8, 170)
		sheet.add_child(empty)
	for i in dishes.size():
		var photo := Book.photo(dishes[i])
		var card := _polaroid(photo, Words.put("%s №%d", [dishes[i].get("dish", "Блюдо"), int(dishes[i].get("number", i + 1))]), int(dishes[i].stars), 360)
		var holder := Control.new()
		holder.custom_minimum_size = card.size + Vector2(20, 30)
		holder.mouse_filter = Control.MOUSE_FILTER_PASS
		card.position = Vector2(10, 16)
		card.rotation_degrees = [-1.5, 1.2, -0.6][i % 3]
		holder.add_child(card)
		line.add_child(holder)


## Sound, privacy in plain words, help, and the licences that must be shown.
func _open_about(finished: bool) -> void:
	var sheet := _open_sheet(0.88)
	var full := get_viewport().get_visible_rect().size
	var back := Button.new()
	_style_button(back, true)
	back.text = "Назад"
	back.custom_minimum_size = Vector2(220, 96)
	back.pressed.connect(func() -> void: _open_book(finished))
	sheet.add_child(back)
	back.reset_size()
	back.position = Vector2(full.x - _area.position.x - back.size.x, _area.position.y)
	var title := _label("Настройки", 46, CREAM)
	title.position = _area.position + Vector2(8, 14)
	sheet.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = Vector2(_area.position.x + 8, 140)
	scroll.size = Vector2(full.x - _area.position.x * 2 - 16, full.y - 170)
	sheet.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)
	scroll.add_child(column)
	for part in [["Игра ничего о тебе не собирает и никуда не отправляет. Снимки блюд лежат только на этом устройстве и исчезнут вместе с игрой.", 30],
			["Шрифт Nunito, авторы The Nunito Project, лицензия SIL Open Font License 1.1.", 26],
			[Words.of("Музыка написана для игры. Инструменты: FluidR3 GM, © 2000–2002, 2008 Frank Wen, © 2008 Toby Smithe, лицензия MIT.\n") + MIT, 20],
			[Words.of("Движок Godot Engine:\n") + Engine.get_license_text(), 20]]:
		var words := _label(part[0], part[1], CREAM)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_child(words)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 24)
	row.add_theme_constant_override("v_separation", 18)
	for i in 4:
		var button := Button.new()
		_style_button(button, false)
		button.custom_minimum_size = Vector2([360, 360, 560, 400][i], 92)
		var write := func() -> void: button.text = [["Звук выключен", "Звук включён"], ["Вибрация выключена", "Вибрация включена"], ["Мешать только пальцем", "Мешать, качая телефон: да"], ["Музыка выключена", "Музыка включена"]][i][int([sound.sound_on, sound.buzz_on, sound.rock_on, sound.music_on][i])]
		write.call()
		button.pressed.connect(func() -> void:
			sound.choose(sound.sound_on != (i == 0), sound.buzz_on != (i == 1), sound.rock_on != (i == 2), sound.music_on != (i == 3))
			write.call())
		row.add_child(button)
		if i == 3:
			# Next to the sound.
			row.move_child(button, 1)
	var tongue := Button.new()
	tongue.name = "language"
	_style_button(tongue, false)
	tongue.custom_minimum_size = Vector2(360, 92)
	tongue.text = "Язык (Language): русский"
	tongue.pressed.connect(func() -> void:
		Words.choose("en" if Words.tongue == "ru" else "ru")
		# The menu is written anew. A dish that is being cooked stays, its labels change by themselves.
		if lessons.cooking.phase == lessons.cooking.Phase.LOOK:
			lessons.cooking.restart()
		_open_about(finished))
	row.add_child(tongue)
	row.move_child(tongue, 0)
	var teach := Button.new()
	_style_button(teach, false)
	teach.custom_minimum_size = Vector2(420, 92)
	teach.text = "Показать обучение снова"
	teach.pressed.connect(func() -> void:
		lessons.again()
		teach.text = "Покажу по ходу игры"
		teach.disabled = true)
	row.add_child(teach)
	if Progress.trial:
		var last := Button.new()
		last.name = "rehearsal"
		_style_button(last, false)
		last.custom_minimum_size = Vector2(560, 92)
		# A dish that is being cooked is not thrown away.
		last.disabled = lessons.cooking.phase != lessons.cooking.Phase.LOOK
		last.text = "Финал: только из главного меню" if last.disabled else "Пробная сборка: сразу к финалу"
		last.pressed.connect(func() -> void:
			_close_sheet()
			night.emit("rehearsal"))
		row.add_child(last)
	column.add_child(row)
	column.move_child(row, 0)
	for link in [["Политика конфиденциальности", PRIVACY], ["Помощь и вопросы", SUPPORT]]:
		var button := Button.new()
		_style_button(button, false)
		button.text = link[0]
		button.custom_minimum_size = Vector2(0, 92)
		button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		button.pressed.connect(func() -> void: OS.shell_open(link[1]))
		column.add_child(button)
		column.move_child(button, 2)
