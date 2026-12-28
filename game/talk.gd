extends CanvasLayer
## What is said at the counter: one line at a time, a choice of answers, and the dark between two scenes.

signal _answered(which: int)

const Interface := preload("res://game/interface.gd")
const Sound := preload("res://game/sound.gd")
const LETTERS := 38.0

## Set by night.gd.
var sound: Sound
## Something waits for the player: a tap or one of the answers.
var waiting := false
var answers: Array[Button] = []

var _area := Control.new()
var _dark := ColorRect.new()
var _big := Label.new()
var _small := Label.new()
var _tap := Button.new()
var _panel := PanelContainer.new()
var _name := Label.new()
var _words := Label.new()
var _more := Label.new()
var _row := GridContainer.new()
## The answers stand in the middle of the screen and not at its foot.
var _middle := false
var _typing: Tween


func _ready() -> void:
	layer = 3
	var theme := Theme.new()
	theme.default_font = preload("res://game/fonts/Nunito-ExtraBold.ttf")
	_area.theme = theme
	_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_area)
	var none := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		_tap.add_theme_stylebox_override(state, none)
	_tap.focus_mode = Control.FOCUS_NONE
	_tap.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tap.pressed.connect(_tapped)
	_tap.visible = false
	add_child(_tap)
	move_child(_tap, 0)
	_panel.add_theme_stylebox_override("panel", Interface._glass(30))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	_dress(_name, 26, Interface.GOLD)
	_dress(_words, 36, Interface.CREAM)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	column.add_child(_name)
	_words.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_words)
	_panel.add_child(column)
	_area.add_child(_panel)
	_dress(_more, 24, Color("d8b98c"))
	_more.text = "дальше"
	_area.add_child(_more)
	_row.add_theme_constant_override("h_separation", 24)
	_row.add_theme_constant_override("v_separation", 20)
	_area.add_child(_row)
	_dark.color = Color(0.02, 0.012, 0.010, 0.0)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_dark)
	for label in [_big, _small]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.modulate.a = 0.0
		label.theme = theme
		add_child(label)
	_dress(_big, 76, Interface.CREAM)
	_dress(_small, 34, Color("d8b98c"))
	hush()
	get_viewport().size_changed.connect(_arrange)
	_arrange()


func _dress(label: Label, size: int, tone: Color) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", tone)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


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
	var wide := minf(safe.size.x, 1180.0)
	# Room for "дальше" stays free on the right.
	_words.custom_minimum_size = Vector2(wide - 170, 0)
	_panel.custom_minimum_size = Vector2(wide, 0)
	_panel.reset_size()
	# Above, where his face would be: the plates below stay in sight.
	_panel.position = Vector2((safe.size.x - _panel.size.x) / 2, 0)
	_more.reset_size()
	_more.position = _panel.position + _panel.size - _more.size - Vector2(26, 12)
	_row.reset_size()
	_row.position = Vector2((safe.size.x - _row.size.x) / 2, (safe.size.y - _row.size.y) / 2 if _middle else safe.size.y - _row.size.y - 4)
	_big.position = Vector2(0, full.y / 2 - 90)
	_big.size = Vector2(full.x, 100)
	_small.position = Vector2(0, full.y / 2 + 22)
	_small.size = Vector2(full.x, 50)


func hush() -> void:
	_panel.visible = false
	_more.visible = false
	_row.visible = false


func _tapped() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		_words.visible_ratio = 1.0
		_more.visible = true
		return
	if waiting:
		_answered.emit(0)


## Shows a line and goes on when the player taps. The first tap only finishes the writing.
func say(who: String, words: String, stay := false) -> void:
	_name.text = who
	_name.visible = who != ""
	_words.text = words
	_words.visible_ratio = 0.0
	_panel.visible = true
	_row.visible = false
	_more.visible = false
	_arrange()
	_tap.visible = true
	waiting = true
	_typing = create_tween()
	_typing.tween_property(_words, "visible_ratio", 1.0, words.length() / LETTERS)
	_typing.tween_callback(func() -> void: _more.visible = true)
	await _answered
	waiting = false
	_tap.visible = false
	_more.visible = false
	if not stay:
		hush()


## Buttons instead of a line. Returns which one was pressed. More than four stand in rows; `closed` cannot be pressed.
func choose(options: Array, closed: Array = []) -> int:
	hush()
	answers.clear()
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_row.columns = 4 if options.size() > 4 else maxi(options.size(), 1)
	_middle = options.size() > 4
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(340, 104)
		button.add_theme_font_size_override("font_size", 34)
		if _middle:
			button.add_theme_font_size_override("font_size", 27)
			button.custom_minimum_size = Vector2(370, 124)
		if i in closed:
			button.disabled = true
			button.modulate.a = 0.62
		for state in ["normal", "hover", "pressed", "disabled"]:
			var box := Interface._glass(34, Interface.GOLD if options.size() == 1 else Interface.LINE, Color("5a3410") if state == "pressed" else Interface.GLASS, 3)
			button.add_theme_stylebox_override(state, box)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			button.add_theme_color_override(state, Interface.CREAM)
		button.pressed.connect(func() -> void:
			sound.play(Sound.TAP, -6.0)
			_answered.emit(i))
		_row.add_child(button)
		answers.append(button)
	_row.visible = true
	_arrange()
	await get_tree().process_frame
	_arrange()
	waiting = true
	var which: int = await _answered
	waiting = false
	answers.clear()
	hush()
	return which


## Waits for a touch anywhere without showing a line.
func touch() -> void:
	_tap.visible = true
	waiting = true
	await _answered
	waiting = false
	_tap.visible = false


func dark(seconds := 0.7) -> void:
	var tween := create_tween()
	tween.tween_property(_dark, "color:a", 1.0, seconds)
	await tween.finished


func light(seconds := 0.9) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_dark, "color:a", 0.0, seconds)
	for label in [_big, _small]:
		tween.tween_property(label, "modulate:a", 0.0, seconds * 0.5)
	await tween.finished


## White words on the dark: the head of a chapter.
func chapter(big: String, small: String, seconds := 1.8) -> void:
	_big.text = big
	_small.text = small
	var tween := create_tween()
	tween.tween_property(_big, "modulate:a", 1.0, 0.6)
	tween.tween_property(_small, "modulate:a", 1.0, 0.5)
	tween.tween_interval(seconds)
	await tween.finished
