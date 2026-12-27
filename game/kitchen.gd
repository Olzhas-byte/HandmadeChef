extends Node3D
## Starting scene: the kitchen through the cook's eyes. Nothing is playable yet.
## The table top is at y = 0, the cook stands at +Z and looks towards -Z.

const Shapes := preload("res://game/shapes.gd")

const WOOD := Color("d9985f")
const WOOD_LIGHT := Color("f0c68c")
const WOOD_DARK := Color("a8683d")
const CREAM := Color("fff4de")
const CORAL := Color("f2776b")
const MINT := Color("bfe3d4")
const CARROT := Color("ff8b2e")
const CARROT_CORE := Color("ffb45c")
const LEAF := Color("6dbb55")
const SKIN := Color("f7c39d")
const STEEL := Color("dfe8ee")
const DARK := Color("4a5560")

const CARROT_HEIGHT := 0.52


func _ready() -> void:
	_light()
	_camera()
	_room()
	_stove(Vector3(-1.25, 0, -1.75))
	_bowl(Vector3(1.3, 0, -1.6))
	_board()
	_carrot()
	_knife_and_right_hand()
	_left_hand()


func _put(node: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	node.position += at
	if turn != Vector3.ZERO:
		node.rotation_degrees = turn
	parent.add_child(node)
	return node


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0d6")
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 16.0
	sun.rotation_degrees = Vector3(-52, 38, 0)
	add_child(sun)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("ffe9cc")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ffe3cf")
	environment.ambient_light_energy = 0.42
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _camera() -> void:
	var camera := Camera3D.new()
	camera.name = "Eyes"
	camera.fov = 58.0
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 5.1, 4.9), Vector3(0, 0.25, -0.75))
	camera.make_current()


func _room() -> void:
	_put(Shapes.rounded_box(Vector3(9, 0.5, 7), 0.12, Shapes.paint(WOOD)), Vector3(0, -0.25, 0.6))
	_put(Shapes.rounded_box(Vector3(9, 7, 0.3), 0.05, Shapes.paint(CREAM, 0.9)), Vector3(0, 3, -3.1))
	var tiles := [Shapes.paint(MINT, 0.3), Shapes.paint(MINT.lightened(0.35), 0.3)]
	for row in 3:
		for column in 9:
			var x := (column - 4) * 0.82 + (0.41 if row % 2 else 0.0)
			var tile := Shapes.rounded_box(Vector3(0.76, 0.42, 0.12), 0.05, tiles[(row * 5 + column * 3) % 4 / 3])
			_put(tile, Vector3(x, 0.28 + row * 0.48, -2.92))
	_shelf(Vector3(-1.2, 1.95, -2.7))
	_window(Vector3(1.15, 2.8, -2.95))


func _shelf(at: Vector3) -> void:
	_put(Shapes.rounded_box(Vector3(1.9, 0.12, 0.5), 0.05, Shapes.paint(WOOD_DARK)), at)
	var fills := [Color("f4bd4a"), Color("e8604f"), Color("86bf62")]
	for i in 3:
		var height: float = [0.5, 0.66, 0.44][i]
		var spot := at + Vector3(-0.6 + i * 0.58, 0.06, 0)
		_put(Shapes.rounded_box(Vector3(0.44, height, 0.4), 0.12, Shapes.paint(fills[i], 0.3)), spot + Vector3(0, height / 2, 0))
		_put(Shapes.rounded_box(Vector3(0.36, 0.13, 0.34), 0.05, Shapes.paint(CREAM, 0.5)), spot + Vector3(0, height + 0.05, 0))


func _window(at: Vector3) -> void:
	var sky := Shapes.paint(Color("a9dcf2"))
	sky.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_put(Shapes.rounded_box(Vector3(1.6, 1.7, 0.06), 0.02, sky), at)
	var hill := Shapes.paint(Color("8ccb7e"))
	hill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_put(Shapes.ball(0.75, hill, Vector3(1.0, 0.6, 0.02)), at + Vector3(0, -0.62, 0.04))
	var frame := Shapes.paint(Color("ffffff"), 0.5)
	for side in [-1.0, 1.0]:
		_put(Shapes.rounded_box(Vector3(0.14, 1.9, 0.2), 0.05, frame), at + Vector3(side * 0.82, 0, 0.08))
		_put(Shapes.rounded_box(Vector3(1.78, 0.14, 0.2), 0.05, frame), at + Vector3(0, side * 0.88, 0.08))
	_put(Shapes.rounded_box(Vector3(0.09, 1.7, 0.14), 0.04, frame), at + Vector3(0, 0, 0.08))
	_put(Shapes.rounded_box(Vector3(1.6, 0.09, 0.14), 0.04, frame), at + Vector3(0, 0.1, 0.08))


func _stove(at: Vector3) -> void:
	var pot := Shapes.paint(CORAL, 0.35)
	_put(Shapes.rounded_box(Vector3(1.75, 0.14, 1.5), 0.06, Shapes.paint(DARK, 0.4)), at + Vector3(0, 0.07, 0))
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.62, 0.1), Vector2(0.64, 0.5), Vector2(0.64, 0.86),
		Vector2(0.69, 0.92), Vector2(0.62, 0.95), Vector2(0.58, 0.86), Vector2(0.57, 0.4)]
	_put(Shapes.lathe(Shapes.smooth(body), pot), at + Vector3(0, 0.14, 0))
	for side in [-1.0, 1.0]:
		_put(Shapes.limb(Vector3(side * 0.72, 0.84, -0.14), Vector3(side * 0.72, 0.84, 0.14), 0.085, pot), at)
	var soup: Array[Vector2] = [Vector2(0.6, 0), Vector2(0.3, 0.015), Vector2(0, 0.02)]
	_put(Shapes.lathe(Shapes.smooth(soup), Shapes.paint(Color("f6a53a"), 0.25)), at + Vector3(0, 0.88, 0))
	for piece in [Vector3(-0.2, 0.9, 0.1), Vector3(0.15, 0.9, 0.24), Vector3(0.24, 0.9, -0.14)]:
		_put(Shapes.ball(0.1, Shapes.paint(CARROT), Vector3(1, 0.5, 1)), at + piece)
	for piece in [Vector3(0.0, 0.9, -0.1), Vector3(-0.25, 0.9, -0.2)]:
		_put(Shapes.ball(0.07, Shapes.paint(LEAF), Vector3(1.3, 0.5, 0.8)), at + piece)


func _bowl(at: Vector3) -> void:
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.34, 0), Vector2(0.6, 0.22), Vector2(0.75, 0.55),
		Vector2(0.72, 0.6), Vector2(0.67, 0.54), Vector2(0.5, 0.22), Vector2(0, 0.1)]
	_put(Shapes.lathe(Shapes.smooth(body), Shapes.paint(Color("f7fbff"), 0.25)), at)
	for tomato in [Vector3(-0.26, 0.55, 0.12), Vector3(0.27, 0.55, 0.16), Vector3(0.02, 0.6, -0.28)]:
		_put(Shapes.ball(0.3, Shapes.paint(Color("ec4b3c"), 0.25), Vector3(1, 0.88, 1)), at + tomato)
		for leaf in 5:
			var angle := TAU * leaf / 5.0
			var tip: Vector3 = Vector3(cos(angle) * 0.13, 0.24, sin(angle) * 0.13)
			_put(Shapes.limb(Vector3(0, 0.27, 0), tip, 0.025, Shapes.paint(LEAF)), at + tomato)


func _board() -> void:
	_put(Shapes.rounded_box(Vector3(3.3, 0.2, 2.1), 0.1, Shapes.paint(WOOD_LIGHT)), Vector3(0, 0.1, 0.45))
	for line in [-0.55, 0.1, 0.7]:
		_put(Shapes.rounded_box(Vector3(2.7, 0.02, 0.025), 0.01, Shapes.paint(WOOD_LIGHT.darkened(0.12))), Vector3(0, 0.2, 0.45 + line))


func _carrot() -> void:
	var skin := Shapes.paint(CARROT, 0.5)
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.2, 0.05), Vector2(0.3, 0.3), Vector2(0.31, 0.9), Vector2(0.29, 1.5), Vector2(0.285, 1.52), Vector2(0, 1.53)]
	var carrot := _put(Shapes.lathe(Shapes.smooth(body), skin), Vector3(-1.4, CARROT_HEIGHT, 0.3), Vector3(0, 0, -90))
	var core: Array[Vector2] = [Vector2(0.17, 0), Vector2(0, 0.02)]
	_put(Shapes.lathe(Shapes.smooth(core), Shapes.paint(CARROT_CORE)), Vector3(0, 1.53, 0), Vector3.ZERO, carrot)
	for leaf in [Vector3(-0.42, 0.18, 0.05), Vector3(-0.48, 0.02, -0.14), Vector3(-0.4, -0.08, 0.2)]:
		_put(Shapes.limb(Vector3.ZERO, leaf, 0.07, Shapes.paint(LEAF)), Vector3(-1.38, CARROT_HEIGHT, 0.3))
	# Uneven on purpose: what you cut is what ends up on the plate.
	_slice(Vector3(0.72, 0.2, 0.02), 0.1, Vector3(0, 20, 0))
	_slice(Vector3(1.22, 0.2, 0.3), 0.3, Vector3(0, 60, 0))
	_slice(Vector3(0.78, 0.2, 0.68), 0.17, Vector3(0, 0, 0), 0.8)
	_slice(Vector3(1.24, 0.2, -0.28), 0.06, Vector3(0, 0, 0))
	_slice(Vector3(1.3, 0.2, 0.95), 0.12, Vector3(0, 0, 0), 0.7)


func _slice(at: Vector3, thickness: float, turn: Vector3, stretch := 1.0) -> void:
	var side: Array[Vector2] = [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.29, 0.02), Vector2(0.29, thickness), Vector2(0.27, thickness + 0.02), Vector2(0, thickness + 0.02)]
	var slice := Shapes.lathe(PackedVector2Array(side), Shapes.paint(CARROT, 0.5))
	slice.scale = Vector3(1, 1, stretch)
	_put(slice, at, turn)
	var core := Shapes.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0, 0.01)]), Shapes.paint(CARROT_CORE))
	_put(core, Vector3(0, thickness + 0.025, 0), Vector3.ZERO, slice)


func _knife_and_right_hand() -> void:
	var knife := Node3D.new()
	_put(knife, Vector3(0.3, 0.95, 1.25), Vector3(8, 6, 0))
	_put(Shapes.rounded_box(Vector3(0.05, 0.46, 1.75), 0.024, Shapes.paint(STEEL, 0.2)), Vector3(0, -0.12, -1.05), Vector3.ZERO, knife)
	_put(Shapes.limb(Vector3(0, 0, -0.1), Vector3(0, 0, 0.62), 0.12, Shapes.paint(WOOD_DARK)), Vector3.ZERO, Vector3.ZERO, knife)
	var skin := Shapes.paint(SKIN, 0.7)
	_put(Shapes.ball(0.36, skin, Vector3(0.85, 0.75, 1.0)), Vector3(0.14, 0.08, 0.36), Vector3.ZERO, knife)
	for finger in 4:
		var z := 0.04 + finger * 0.19
		_put(Shapes.limb(Vector3(0.12, 0.2, z), Vector3(-0.17, 0.12, z), 0.1, skin), Vector3.ZERO, Vector3.ZERO, knife)
		_put(Shapes.limb(Vector3(-0.17, 0.12, z), Vector3(-0.17, -0.1, z), 0.095, skin), Vector3.ZERO, Vector3.ZERO, knife)
	_put(Shapes.limb(Vector3(0.1, 0.22, 0.2), Vector3(0.0, 0.16, -0.22), 0.105, skin), Vector3.ZERO, Vector3.ZERO, knife)
	_sleeve(Vector3(0.52, 1.06, 1.88), Vector3(1.4, 0.95, 3.6))


func _left_hand() -> void:
	var skin := Shapes.paint(SKIN, 0.7)
	_put(Shapes.ball(0.42, skin, Vector3(1.05, 0.62, 0.95)), Vector3(-0.72, 1.0, 0.98))
	for finger in 4:
		var x := -1.06 + finger * 0.215
		var reach: float = [0.0, 0.08, 0.1, 0.03][finger]
		var knuckle := Vector3(x, 1.12, 0.72)
		var middle := Vector3(x + 0.02, 1.08, 0.36 - reach)
		_put(Shapes.limb(knuckle, middle, 0.115, skin))
		_put(Shapes.limb(middle, Vector3(x + 0.03, 0.84, 0.2 - reach), 0.105, skin))
	_put(Shapes.limb(Vector3(-0.4, 0.96, 0.95), Vector3(-0.24, 0.74, 0.62), 0.12, skin))
	_sleeve(Vector3(-0.92, 1.05, 1.5), Vector3(-1.6, 0.95, 3.6))


func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var along := (elbow - wrist).normalized()
	_put(Shapes.limb(wrist - along * 0.25, wrist + along * 0.1, 0.2, Shapes.paint(SKIN, 0.7)))
	_put(Shapes.limb(wrist + along * 0.05, wrist + along * 0.14, 0.28, Shapes.paint(CORAL, 0.8)))
	_put(Shapes.limb(wrist + along * 0.32, elbow, 0.31, Shapes.paint(Color("ffffff"), 0.9)))
