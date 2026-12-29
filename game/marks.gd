extends Control
## Small drawn signs: tick boxes, a pin, stars, the fire slider and the scale of readiness.

enum { BOX, PIN, STARS, FIRE, SCALE, HAT, BOOK, CROWN, LAURELS, BAR, MOON, COIN, LOCK, TICK, HEART, CROSS, SAME }

const Taste := preload("res://game/taste.gd")
const Words := preload("res://game/words.gd")

const TONES := {"carrot": Color("ff8a24"), "beet": Color("c2214f"), "potato": Color("f0cd72"), "onion": Color("eef0d2"), "tomato": Color("ee3322"), "cucumber": Color("7fc04a"), "cabbage": Color("c4dd8a"), "dough": Color("eec684"), "egg": Color("fff6d8"),
	"scallion": Color("a6d45a"), "strawberry": Color("ee3350"), "banana": Color("f5de8c"), "naruto": Color("f7a8c0"), "boiled": Color("fff1dc"), "omelet": Color("ffd24a"), "pancake": Color("eebb66"), "noodles": Color("f3d98a")}
const GOLD := Color("ffc53d")

var kind := BOX
var on := false
var stars := 0
var follow: Range
var font: Font
## [how done, vegetable] for every piece in the pot.
var dots := []
var over := "разварилось"
## BAR: how far to the next rank, 0 to 1.
var part := 0.0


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
		HAT:
			_hat(size / 2, size.x / 2)
		BOOK:
			_book(size / 2, size.x / 2)
		CROWN:
			_crown(size / 2, size.x / 2)
		LAURELS:
			_laurels()
		MOON:
			_moon(size / 2, size.x / 2)
		COIN:
			_coin(size / 2, size.x / 2)
		LOCK:
			_lock(size / 2, size.x / 2)
		TICK:
			_tick(size / 2, size.x / 2)
		HEART:
			_heart(size / 2, size.x / 2)
		CROSS, SAME:
			draw_circle(size / 2, size.x / 2, Color("a83226") if kind == CROSS else Color("8d7a66"), true, -1.0, true)
			for way in [Vector2(0.4, 0.4), Vector2(0.4, -0.4)] if kind == CROSS else [Vector2(0.5, 0.0)]:
				draw_line(size / 2 - way * size.x / 2, size / 2 + way * size.x / 2, Color.WHITE, size.x * 0.11, true)
		BAR:
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(int(size.y / 2))
			box.bg_color = Color(1, 1, 1, 0.14)
			draw_style_box(box, Rect2(Vector2.ZERO, size))
			box.bg_color = GOLD
			draw_style_box(box, Rect2(Vector2.ZERO, Vector2(maxf(size.y, size.x * part), size.y)))


func _star(at: Vector2, r: float, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI / 2 + TAU * i / 10) * (r if i % 2 == 0 else r * 0.5))
	draw_colored_polygon(points, tone)
	points.append(points[0])
	draw_polyline(points, tone.darkened(0.12), 3.0, true)


func _hat(at: Vector2, r: float) -> void:
	var white := Color("fff6e6")
	var shade := Color("d9c3a2")
	for lump in [Vector3(-0.50, -0.18, 0.40), Vector3(0.50, -0.18, 0.40), Vector3(0, -0.42, 0.46)]:
		draw_circle(at + Vector2(lump.x, lump.y) * r, lump.z * r, white, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.62, 0.0) * r, at + Vector2(0.62, 0.0) * r, at + Vector2(0.52, 0.80) * r, at + Vector2(-0.52, 0.80) * r]), white)
	draw_line(at + Vector2(-0.55, 0.50) * r, at + Vector2(0.55, 0.50) * r, shade, r * 0.09, true)
	for x in [-0.24, 0.0, 0.24]:
		draw_line(at + Vector2(x, 0.02) * r, at + Vector2(x * 0.9, 0.36) * r, shade, r * 0.07, true)


func _book(at: Vector2, r: float) -> void:
	for side in [-1.0, 1.0]:
		var page := PackedVector2Array([at + Vector2(0, -0.50) * r, at + Vector2(side * 0.45, -0.66) * r, at + Vector2(side * 0.95, -0.55) * r, at + Vector2(side * 0.95, 0.52) * r, at + Vector2(side * 0.45, 0.42) * r, at + Vector2(0, 0.62) * r])
		draw_colored_polygon(page, Color("f2d9a4") if side < 0 else Color("fbe8c2"))
		page.append(page[0])
		draw_polyline(page, Color("a8742c"), r * 0.10, true)
		for y in [-0.22, 0.04, 0.28]:
			draw_line(at + Vector2(side * 0.24, y - 0.03) * r, at + Vector2(side * 0.72, y - 0.09) * r, Color("b98a48"), r * 0.08, true)


func _crown(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("8a5a14"), true, -1.0, true)
	draw_circle(at, r * 0.90, GOLD, true, -1.0, true)
	draw_circle(at, r * 0.76, Color("4a2c10"), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-0.48, 0.32) * r, at + Vector2(-0.54, -0.24) * r, at + Vector2(-0.24, 0.02) * r, at + Vector2(0, -0.44) * r, at + Vector2(0.24, 0.02) * r, at + Vector2(0.54, -0.24) * r, at + Vector2(0.48, 0.32) * r]), GOLD)


func _coin(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("8a5a14"), true, -1.0, true)
	draw_circle(at, r * 0.88, GOLD, true, -1.0, true)
	draw_arc(at, r * 0.62, 0, TAU, 40, Color("c98a1c"), r * 0.12, true)
	draw_line(at + Vector2(0, -0.30) * r, at + Vector2(0, 0.30) * r, Color("c98a1c"), r * 0.18, true)


func _lock(at: Vector2, r: float) -> void:
	draw_arc(at + Vector2(0, -0.12) * r, r * 0.40, PI, TAU, 24, Color("e9d9bd"), r * 0.18, true)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("e9d9bd")
	box.set_corner_radius_all(int(r * 0.16))
	draw_style_box(box, Rect2(at + Vector2(-0.60, -0.14) * r, Vector2(1.20, 0.94) * r))
	draw_circle(at + Vector2(0, 0.24) * r, r * 0.15, Color("4a3018"), true, -1.0, true)
	draw_line(at + Vector2(0, 0.24) * r, at + Vector2(0, 0.52) * r, Color("4a3018"), r * 0.12, true)


## Empty when `on` is false.
func _heart(at: Vector2, r: float) -> void:
	var edge := PackedVector2Array()
	for i in 40:
		var t := TAU * i / 40.0
		edge.append(at + Vector2(pow(sin(t), 3.0) * 16.0, -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) - 1.5) * r / 17.0)
	draw_colored_polygon(edge, Color("ff5a4a") if on else Color(1, 1, 1, 0.10))
	edge.append(edge[0])
	draw_polyline(edge, Color("ffb0a0") if on else Color(1, 1, 1, 0.45), r * 0.10, true)


func _tick(at: Vector2, r: float) -> void:
	draw_circle(at, r, Color("4c9a34"), true, -1.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(-0.42, 0.02) * r, at + Vector2(-0.10, 0.36) * r, at + Vector2(0.46, -0.34) * r]), Color.WHITE, r * 0.22, true)


## A moon and three threads of rain.
func _moon(at: Vector2, r: float) -> void:
	var edge := PackedVector2Array()
	for i in 25:
		edge.append(at + Vector2.from_angle(lerpf(-2.35, 1.75, i / 24.0) + PI) * r * 0.82)
	for i in 25:
		var t := lerpf(1.0, -1.0, i / 24.0)
		var a := edge[24].lerp(edge[0], i / 24.0)
		if i > 0 and i < 24:
			edge.append(a + (edge[24] - edge[0]).orthogonal().normalized() * r * 0.42 * sqrt(1.0 - t * t))
	draw_colored_polygon(edge, GOLD)
	for i in 3:
		var from := at + Vector2(0.30 + i * 0.26, -0.45 + i * 0.30) * r
		draw_line(from, from + Vector2(-0.12, 0.38) * r, Color("8fb4ff"), r * 0.10, true)


## Two golden branches at the sides and a thin line between them, as on an old menu.
func _laurels() -> void:
	var tone := Color("dba94e")
	for side in [-1.0, 1.0]:
		var middle := Vector2(size.x / 2 + side * (size.x / 2 - 46), size.y / 2)
		for i in 6:
			var angle := lerpf(-1.15, 1.15, i / 5.0)
			var root := middle + Vector2(side * cos(angle) * 21.0, sin(angle) * 29.0)
			for lean in [-0.75, 0.75]:
				var way := Vector2(side * sin(angle) * 1.0, -cos(angle)).rotated(lean * side)
				var across := way.orthogonal() * 3.4
				draw_colored_polygon(PackedVector2Array([root, root + way * 6 + across, root + way * 13, root + way * 6 - across]), tone)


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
		word[0] = Words.of(word[0])
		var width := font.get_string_size(word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		var spot := Vector2(clampf(word[1] - width / 2, 0, size.x - width), 92)
		draw_string_outline(font, spot, word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.1, 0.05, 0.02, 0.8))
		draw_string(font, spot, word[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("fff3df"))
