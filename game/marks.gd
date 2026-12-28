extends Control
## Small drawn signs: tick boxes, a pin, stars, the fire slider and the scale of readiness.

enum { BOX, PIN, STARS, FIRE, SCALE }

const Taste := preload("res://game/taste.gd")

const TONES := {"carrot": Color("ff8a24"), "beet": Color("c2214f"), "potato": Color("f0cd72"), "onion": Color("eef0d2"), "tomato": Color("ee3322"), "cucumber": Color("7fc04a"), "cabbage": Color("c4dd8a"), "dough": Color("eec684"), "egg": Color("fff6d8")}
const GOLD := Color("ffc53d")

var kind := BOX
var on := false
var stars := 0
var follow: Range
var font: Font
## [how done, vegetable] for every piece in the pot.
var dots := []
var over := "разварилось"


func _draw() -> void:
	match kind:
		BOX:
			draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), Color("6a4527"), false, 3.0, true)
			if on:
				var line := PackedVector2Array([Vector2(6, 15), Vector2(13, 23), Vector2(29, 1)])
				draw_polyline(line, Color("3f8f2a"), 6.0, true)
		PIN:
			draw_circle(size / 2 + Vector2(2, 4), 12, Color(0, 0, 0, 0.25), true, -1.0, true)
			draw_circle(size / 2, 12, Color("c9281f"), true, -1.0, true)
			draw_circle(size / 2 - Vector2(3, 4), 4, Color("ff9a8a"), true, -1.0, true)
		STARS:
			for i in 3:
				_star(Vector2(size.x / 2 + (i - 1) * 62, size.y / 2), 27, GOLD if i < stars else Color("d8c9ae"))
		FIRE:
			_fire()
		SCALE:
			_readiness()


func _star(at: Vector2, r: float, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + TAU * i / 10) * (r if i % 2 == 0 else r * 0.5))
	draw_colored_polygon(points, tone)
	points.append(points[0])
	draw_polyline(points, tone.darkened(0.12), 3.0, true)


func _track(area: Rect2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.09, 0.065, 0.05, 0.82)
	box.set_corner_radius_all(int(minf(area.size.x, area.size.y) / 2))
	box.set_border_width_all(2)
	box.border_color = Color(1.0, 0.86, 0.66, 0.24)
	draw_style_box(box, area)


func _fire() -> void:
	_track(Rect2(Vector2(size.x / 2 - 26, 0), Vector2(52, size.y)))
	var y := lerpf(size.y - 48, 48, follow.value)
	var glow := StyleBoxFlat.new()
	glow.bg_color = Color("ff8a1f").lerp(Color("ff3d12"), follow.value)
	glow.set_corner_radius_all(18)
	draw_style_box(glow, Rect2(Vector2(size.x / 2 - 18, y), Vector2(36, size.y - 8 - y)))
	var at := Vector2(size.x / 2, y)
	draw_circle(at, 46, Color("2a1a10"), true, -1.0, true)
	draw_arc(at, 45, 0, TAU, 48, GOLD, 4.0, true)
	for layer in [[1.0, Color("ff7a1a")], [0.58, Color("ffd34d")]]:
		var flame := PackedVector2Array()
		for i in 25:
			var t := i / 24.0
			var angle := t * TAU
			var r: float = 22.0 * layer[0]
			var tall := 1.0 + 0.75 * pow(maxf(-sin(angle), 0.0), 6.0)
			flame.append(at + Vector2(cos(angle) * r * 0.82, sin(angle) * r * tall + 9 + (1.0 - layer[0]) * 9))
		draw_colored_polygon(flame.slice(0, 24), layer[1])


func _readiness() -> void:
	var bar := Rect2(Vector2(0, 0), Vector2(size.x, 58))
	_track(bar)
	var span := func(done: float) -> float: return 30.0 + clampf(done / 2.4, 0.0, 1.0) * (size.x - 60.0)
	var good := StyleBoxFlat.new()
	good.bg_color = Color("5fae35")
	good.bg_color.a = 0.75
	good.set_corner_radius_all(16)
	var left: float = span.call(Taste.RAW)
	draw_style_box(good, Rect2(Vector2(left, 9), Vector2(span.call(Taste.SOFT) - left, 40)))
	for i in dots.size():
		var at := Vector2(span.call(dots[i][0]), 29 + ((i * 7) % 5 - 2) * 5)
		var r := 7.5 if dots[i][1] != "egg" else 13.0
		draw_circle(at, r + 1.5, Color(0, 0, 0, 0.45), true, -1.0, true)
		draw_circle(at, r, TONES[dots[i][1]], true, -1.0, true)
	for word in [["сырое", span.call(Taste.RAW / 2)], ["готово", span.call((Taste.RAW + Taste.SOFT) / 2)], [over, span.call((Taste.SOFT + 2.4) / 2)]]:
		var width := font.get_string_size(word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var spot := Vector2(clampf(word[1] - width / 2, 0, size.x - width), 92)
		draw_string_outline(font, spot, word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.1, 0.05, 0.02, 0.8))
		draw_string(font, spot, word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("fff3df"))
