extends Node3D
## What is not cut but poured or thrown in while it cooks: beaten egg that the spoon tears, batter that is turned over in the air, noodles.
## recipe.adds says which: "beaten", "batter" or "noodles". cooking.gd passes on the finger; everything lands in its lists.

const Shapes := preload("res://game/shapes.gd")
const Produce := preload("res://game/produce.gd")
const Kitchen := preload("res://game/kitchen.gd")
const Sound := preload("res://game/sound.gd")
const Pancake := preload("res://game/pancake.gd")
const Noodles := preload("res://game/noodles.gd")
const Steel := preload("res://game/shaders/steel.gdshader")

const MOST := {"beaten": 3, "batter": 3, "noodles": 1}
## The plate beside the pan where pancakes wait.
const REST := Vector3(-1.66, 0.42, -1.80)
const REST_SIZE := 0.80
## An egg holds together before this and tears after it.
const SET := 0.28
const MOST_CURDS := 30
const SMALLEST_CURD := 0.007
## Batter spreads so fast, in units a second, and slower the wider it is.
const POUR := 0.55
## This side is firm enough to be turned over.
const FIRM := 0.30
## How far up the screen the finger flicks to turn it, and how hard the phone is tossed, as a share of the earth's pull.
const FLICK := 74.0
const TOSS := 1.0

## Set by cooking.gd.
var cooking: Node3D
var pancake: Pancake
var pouring := false
## How many were poured or thrown in.
var added := 0
var plate := Node3D.new()
var _ladle := Node3D.new()
var _stream: MeshInstance3D
var _from := Vector2.ZERO
var _flicked := false
var _ripped := 0.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	var china := Shapes.paint(Color("b8ada0"), 0.12)
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.66, 0), Vector2(0.72, 0.03), Vector2(0.98, 0.10), Vector2(1.20, 0.17), Vector2(1.22, 0.185), Vector2(1.19, 0.195), Vector2(0.98, 0.135), Vector2(0.86, 0.085), Vector2(0.5, 0.07), Vector2(0, 0.07)]
	plate.add_child(Shapes.lathe(Shapes.smooth(outline), china, 72))
	plate.position = REST
	plate.scale = Vector3.ONE * REST_SIZE
	plate.visible = false
	add_child(plate)
	var steel := Shapes.shaded(Steel, {"tone": Color("c9c2bb"), "rough": 0.17, "brushing": 0.35})
	var cup: Array[Vector2] = [Vector2(0, -0.20), Vector2(0.14, -0.17), Vector2(0.24, -0.07), Vector2(0.27, 0.06), Vector2(0.25, 0.06), Vector2(0.22, -0.05), Vector2(0.12, -0.14), Vector2(0, -0.17)]
	_ladle.add_child(Shapes.lathe(Shapes.smooth(cup), steel, 40))
	var batter: Array[Vector2] = [Vector2(0.24, 0.02), Vector2(0.12, 0.02), Vector2(0, 0.02)]
	_ladle.add_child(Shapes.lathe(PackedVector2Array(batter), Shapes.paint(Color("ecd6a4"), 0.15), 32))
	var handle: Array[Vector3] = [Vector3(0.25, 0.04, 0.02), Vector3(0.36, 0.30, 0.10), Vector3(0.62, 1.0, 0.45), Vector3(1.0, 1.9, 1.1)]
	_ladle.add_child(Shapes.rope(handle, 0.04, steel))
	_ladle.visible = false
	add_child(_ladle)
	var fall: Array[Vector3] = [Vector3(0, 1.0, 0), Vector3(0.01, 0.5, 0.0), Vector3(0, 0, 0)]
	_stream = Shapes.rope(fall, 0.045, Shapes.paint(Color("ecd6a4"), 0.15), 0.028)
	_stream.visible = false
	add_child(_stream)


func clear() -> void:
	pancake = null
	pouring = false
	added = 0
	_ladle.visible = false
	_stream.visible = false
	plate.visible = false


## The dish is about to be cooked.
func begin() -> void:
	plate.visible = cooking.recipe.adds == "batter"


func most() -> int:
	return MOST[cooking.recipe.adds]


func _spot(at: Vector2, height: float, within: float) -> Variant:
	var spot: Vector3 = cooking._under(at, height) - Vector3(Kitchen.POT_AT.x, 0, Kitchen.POT_AT.z)
	var flat := Vector2(spot.x, spot.z)
	return null if flat.length() > 1.3 else flat.limit_length(within)


## A short touch. True if something came of it.
func tap(at: Vector2) -> void:
	if added >= most():
		return
	match cooking.recipe.adds:
		"beaten":
			_pour_egg(at)
		"noodles":
			_throw_noodles(at)


# --- Beaten egg ---------------------------------------------------------------------------------

func _pour_egg(at: Vector2) -> void:
	var flat: Variant = _spot(at, Kitchen.PAN_FLOOR, 0.30)
	if flat == null:
		return
	var half: float = Produce.LENGTH.omelet / 2.0
	var turn := Basis(Vector3.UP, _random.randf() * TAU)
	var middle := Vector3(Kitchen.POT_AT.x + flat.x, Kitchen.PAN_FLOOR + 0.062 + added * 0.014, Kitchen.POT_AT.z + flat.y)
	var layer: Node3D = cooking._piece("omelet", Produce.whole("omelet"), Transform3D(turn, middle - turn * Vector3(half, 0, 0)), true)
	cooking.pieces.erase(layer)
	cooking.in_pot.append(layer)
	# Liquid: nothing is pushed by it, everything stands in it.
	layer.collision_layer = 0
	layer.collision_mask = 0
	layer.cook(0.0)
	var body: Node3D = layer.body
	create_tween().tween_method(func(t: float) -> void:
		if is_instance_valid(body) and layer.freeze:
			body.scale = Vector3(t, 1.0, t)
			body.position = -layer.centre * body.scale, 0.15, 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	added += 1
	cooking.sound.play(Sound.EGG, -3.0)
	cooking.ui.put_in("Ещё яйцо? Или жди, пока схватится" if added < most() else "Схватится — рви лопаткой: веди пальцем", 4.0)


## The spoon goes through a layer that has set and tears it where it goes: these pieces are as real as those of the knife.
func tear(from: Vector3, to: Vector3) -> void:
	var way := to - from
	way.y = 0.0
	_ripped += way.length()
	if _ripped < 0.12 or way.length() < 0.004:
		return
	var curds: Array = cooking.in_pot.filter(func(one: Node) -> bool: return one.kind == "omelet")
	for piece: Node3D in curds:
		if piece.done < SET or piece.volume < SMALLEST_CURD * 2.0 or curds.size() >= MOST_CURDS:
			continue
		if not Geometry2D.is_point_in_polygon(Vector2(to.x, to.z), piece.footprint()):
			continue
		_ripped = 0.0
		var side := way.normalized().rotated(Vector3.UP, PI / 2.0 + _random.randf_range(-0.7, 0.7))
		var place: Transform3D = piece.place()
		# A long strip breaks across.
		var long := Vector2.ZERO
		var outline: PackedVector2Array = piece.footprint()
		var least := INF
		for i in 12:
			var turn := Vector2.from_angle(i * PI / 12.0)
			var low := INF
			var high := -INF
			for p in outline:
				low = minf(low, p.dot(turn))
				high = maxf(high, p.dot(turn))
			least = minf(least, high - low)
			if high - low > long.length():
				long = turn * (high - low)
		if long.length() > least * 1.5:
			side = Vector3(long.x, 0, long.y).normalized().rotated(Vector3.UP, _random.randf_range(-0.3, 0.3))
		var parts: Array = piece.solid.split(place.affine_inverse() * Plane(side, to))
		if parts[0].is_empty() or parts[1].is_empty() or minf(parts[0].volume(), parts[1].volume()) < SMALLEST_CURD:
			continue
		var born := []
		for i in 2:
			var part: Node3D = cooking._piece("omelet", parts[i], place, false)
			cooking.pieces.erase(part)
			cooking.in_pot.append(part)
			part.cook(piece.done)
			part.soup_level = Kitchen.PAN_FLOOR
			part.vessel = Vector3(Kitchen.POT_AT.x, Kitchen.POT_AT.z, cooking.WARES.pan.radius)
			part.firm = true
			part.linear_damp = 1.4
			part.angular_damp = 3.0
			part.linear_velocity = side * (0.45 if i == 0 else -0.45) + Vector3(0, 0.25, 0)
			part.angular_velocity = way.normalized() * _random.randf_range(-3.0, 3.0)
			born.append(part)
		cooking.in_pot.erase(piece)
		piece.queue_free()
		for part: Node3D in born:
			_lift(part, born + [piece])
		cooking.sound.play(Sound.CREAM, -14.0, 1.2)
		return


## Layers are poured into one another. A piece torn off begins on top of what it lay in, or the two could stay stuck for good.
func _lift(part: Node3D, but: Array) -> void:
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = part.hull
	ask.exclude = but.map(func(one: Node3D) -> RID: return one.get_rid())
	var up := 0.0
	for i in 6:
		ask.transform = part.global_transform.translated(Vector3(0, up, 0))
		var found: PackedVector3Array = part.get_world_3d().direct_space_state.collide_shape(ask, 8)
		var deep := 0.0
		for j in range(0, found.size(), 2):
			deep = maxf(deep, found[j].distance_to(found[j + 1]))
		if deep < 0.01:
			break
		up += minf(deep + 0.005, 0.06)
	part.global_position.y += up


# --- Noodles ------------------------------------------------------------------------------------

func _throw_noodles(at: Vector2) -> void:
	if _spot(at, Kitchen.SOUP_LEVEL, 0.1) == null:
		return
	var nest := Noodles.new(_random)
	var goal := Vector3(Kitchen.POT_AT.x, Kitchen.SOUP_LEVEL - 0.055, Kitchen.POT_AT.z)
	nest.position = goal + Vector3(0.3, 1.8, 0.9)
	cooking.add_child(nest)
	cooking.eggs.append(nest)
	added += 1
	var tween := create_tween()
	tween.tween_property(nest, "position", goal, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		cooking._splash(goal, Vector3(goal.x, Kitchen.SOUP_LEVEL, goal.z)))
	cooking.ui.put_in("Лапша варится быстро. Не упусти!", 4.0)


# --- Pancakes -----------------------------------------------------------------------------------

func touch(at: Vector2) -> void:
	_from = at
	_flicked = false
	if pancake or added >= most():
		return
	var flat: Variant = _spot(at, Kitchen.PAN_FLOOR, 0.16)
	if flat == null:
		return
	pancake = Pancake.new(_random)
	pancake.position = Vector3(Kitchen.POT_AT.x + flat.x, Kitchen.PAN_FLOOR + 0.004, Kitchen.POT_AT.z + flat.y)
	cooking.add_child(pancake)
	cooking.eggs.append(pancake)
	pouring = true
	added += 1
	cooking.ui.say("")
	cooking.sound.play(Sound.CREAM, -6.0)


func drag(at: Vector2) -> void:
	if not pouring and not _flicked and _from.y - at.y > FLICK:
		_flicked = true
		toss()


func lift() -> void:
	if pouring:
		# A drop is no pancake: it runs on until it is one.
		while pancake.radius < Pancake.LEAST:
			pancake.pour(0.02)
		_stop_pouring()


func _stop_pouring() -> void:
	pouring = false
	cooking.ui.say("Ждём пузырьков. Потом смахни вверх" if added == 1 else "", 5.0)


func _process(delta: float) -> void:
	if pouring and is_instance_valid(pancake):
		pancake.pour(delta * POUR * (1.25 - pancake.radius))
		if pancake.radius >= Pancake.MOST - 0.01:
			_stop_pouring()
	_ladle.visible = pouring
	_stream.visible = pouring
	if pouring:
		var at := pancake.position + Vector3(0, 0.02, 0)
		_stream.position = at
		_ladle.position = at + Vector3(0.20, 1.12, 0.03)
		_ladle.rotation.z = 0.75


## The finger has flicked up or the phone was tossed: turned over, or off to the plate when both sides are done.
func toss() -> void:
	if pancake == null or pouring or pancake.flying:
		return
	if pancake.sides[pancake.low] < FIRM:
		cooking.ui.say("Рано: ещё жидкий. Дай ему схватиться", 2.5)
		return
	if pancake.turns:
		_to_plate()
		return
	var cake := pancake
	cake.flying = true
	var from := cake.position
	var up := cake.rotation.x
	cooking.sound.play(Sound.THUD, -9.0, 1.4)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		cake.position = from + Vector3(0, sin(t * PI) * 1.35 + Pancake.THICK * smoothstep(0.4, 0.9, t), sin(t * PI) * 0.12)
		cake.rotation.x = up - PI * smoothstep(0.08, 0.92, t), 0.0, 1.0, 0.72)
	tween.tween_callback(func() -> void:
		cake.flying = false
		cake.turn_over()
		cooking.sound.play(Sound.THUD, -5.0, 0.9)
		cooking.sound.play(Sound.SPILL, -16.0, 1.5)
		cooking.sound.buzz(26, 0.8)
		cooking.ui.say("Ещё чуть-чуть, и смахни на тарелку" if added == 1 else "", 5.0))


func _to_plate() -> void:
	var cake := pancake
	pancake = null
	cake.flying = true
	var from := cake.position
	var before: int = cooking.eggs.size() - 1
	var goal := REST + Vector3(_random.randf_range(-0.03, 0.03), (0.075 + before * (Pancake.THICK + 0.004) + Pancake.THICK) * REST_SIZE, _random.randf_range(-0.03, 0.03))
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		cake.position = from.lerp(goal, t) + Vector3(0, sin(t * PI) * 1.0, 0)
		cake.scale = Vector3.ONE * lerpf(1.0, REST_SIZE, t), 0.0, 1.0, 0.6)
	tween.tween_callback(func() -> void:
		cake.flying = false
		cake.on_plate = true
		cooking.sound.play(Sound.PLATE, -8.0)
		var left := most() - added
		cooking.ui.put_in("Лей следующий" if left else "Все готовы. Зови к столу!", 4.0))
