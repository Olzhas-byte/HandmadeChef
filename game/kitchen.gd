extends Node3D
## The kitchen through the cook's eyes, on a warm evening. The counter top is at y = 0,
## the cook stands at +Z and looks towards -Z. This file only builds the room;
## what the cook does there is in cooking.gd.

const Shapes := preload("res://game/shapes.gd")
const Produce := preload("res://game/produce.gd")
const Cooking := preload("res://game/cooking.gd")
const Wood := preload("res://game/shaders/wood.gdshader")
const Steel := preload("res://game/shaders/steel.gdshader")

const BOARD_AT := Vector3(0.45, 0, 0.55)
const BOARD_SIZE := Vector3(4.7, 0.22, 2.35)
const POT_AT := Vector3(0.75, 0.40, -1.95)
const POT_RADIUS := 1.14
const SOUP_LEVEL := 1.17
## Where things lie in the frying pan.
const PAN_FLOOR := 0.47

var cooking: Node3D
var flames: Array[ShaderMaterial] = []
## What can stand on the middle burner. Only one is seen at a time, see use().
var wares := {"pot": Node3D.new(), "wooden": Node3D.new(), "pan": Node3D.new(), "kazan": Node3D.new()}
var gas := Node3D.new()
## A pot with spaghetti on the left burner, for pasta only.
var side_pot := Node3D.new()


func _ready() -> void:
	_light()
	_room()
	_stove()
	_board()
	_left_side()
	_right_side()
	cooking = Cooking.new()
	cooking.name = "Cooking"
	add_child(cooking)


## Puts the right thing on the stove for this dish.
func use(recipe: Dictionary) -> void:
	for name in wares:
		wares[name].visible = name == recipe.ware
	gas.visible = recipe.heat
	side_pot.visible = recipe.sauce


func _put(node: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	node.position += at
	if turn != Vector3.ZERO:
		node.rotation_degrees = turn
	parent.add_child(node)
	return node


func _light() -> void:
	# The lamp over the table: warm, from behind on the left, so things get a bright edge.
	var lamp := DirectionalLight3D.new()
	lamp.light_color = Color("ffe0bd")
	lamp.light_energy = 1.3
	lamp.light_specular = 0.6
	lamp.shadow_enabled = true
	lamp.shadow_blur = 2.2
	lamp.shadow_opacity = 0.88
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_max_distance = 12.0
	add_child(lamp)
	lamp.look_at_from_position(Vector3(-2.7, 6.0, -0.35), Vector3.ZERO)
	# A little light from the cook's side, or hands would be black against it.
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("ffe2cc")
	fill.light_energy = 0.40
	fill.light_specular = 0.3
	add_child(fill)
	fill.look_at_from_position(Vector3(2.0, 3.4, 5.0), Vector3.ZERO)
	# Blue evening from the window.
	var dusk := DirectionalLight3D.new()
	dusk.light_color = Color("7fa8ff")
	dusk.light_energy = 0.30
	add_child(dusk)
	dusk.look_at_from_position(Vector3(-6.0, 2.4, -3.0), Vector3.ZERO)

	var sky := Sky.new()
	sky.sky_material = Shapes.shaded(preload("res://game/shaders/sky.gdshader"))
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d8b8a6")
	environment.ambient_light_energy = 0.40
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.62
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.03
	environment.glow_hdr_threshold = 0.9
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


func _room() -> void:
	var picture := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(25.0, 8.79)
	picture.mesh = quad
	picture.material_override = Shapes.shaded(preload("res://game/shaders/room.gdshader"), {"picture": preload("res://game/textures/room.webp")})
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put(picture, Vector3(0.6, -2.35, -7.6))
	var steel := Shapes.shaded(Steel, {"tone": Color("8f8b88"), "rough": 0.31, "brushing": 0.55})
	_put(Shapes.stack([[9.0, 3.2, 0.1, -0.5], [9.0, 3.2, 0.1, -0.05], [8.96, 3.16, 0.1, -0.01], [8.92, 3.12, 0.1, 0.0]], steel), Vector3(0, 0, -0.35))
	_put(Shapes.stack([[9.0, 0.09, 0.03, 0.0], [9.0, 0.09, 0.03, 0.2], [8.97, 0.06, 0.03, 0.23]], steel), Vector3(0, 0, -3.42))


func _stove() -> void:
	var at := Vector3(0.75, 0, -1.95)
	_put(Shapes.blob(Vector2(6.4, 2.9), 0.55, 0.75), at + Vector3(0, 0.006, 0))
	var dark := Shapes.shaded(Steel, {"tone": Color("3a3431"), "rough": 0.30})
	_put(Shapes.stack([[2.95, 1.24, 0.12, 0.0], [2.95, 1.24, 0.12, 0.09], [2.91, 1.20, 0.1, 0.12], [2.80, 1.09, 0.08, 0.12], [2.76, 1.05, 0.08, 0.07]], dark), at)
	var iron := Shapes.paint(Color("1b1a1b"), 0.55)
	for centre: float in [-1.95, 0.0, 1.95]:
		var spot := at + Vector3(centre, 0, 0)
		for side in [-1.0, 1.0]:
			_put(Shapes.rounded_box(Vector3(0.075, 0.09, 2.1), 0.02, iron), spot + Vector3(side * 0.9, 0.34, 0))
			_put(Shapes.rounded_box(Vector3(1.86, 0.09, 0.075), 0.02, iron), spot + Vector3(0, 0.34, side * 1.02))
			_put(Shapes.rounded_box(Vector3(0.62, 0.08, 0.065), 0.02, iron), spot + Vector3(side * 0.62, 0.345, 0))
			_put(Shapes.rounded_box(Vector3(0.065, 0.08, 0.7), 0.02, iron), spot + Vector3(0, 0.345, side * 0.68))
			for end in [-1.0, 1.0]:
				_put(Shapes.rounded_box(Vector3(0.09, 0.3, 0.09), 0.02, iron), spot + Vector3(side * 0.9, 0.2, end * 1.0))
		var cap: Array[Vector2] = [Vector2(0.44, 0), Vector2(0.44, 0.1), Vector2(0.36, 0.14), Vector2(0.30, 0.19), Vector2(0, 0.2)]
		_put(Shapes.lathe(Shapes.smooth(cap), iron), spot + Vector3(0, 0.07, 0))
	for name in wares:
		add_child(wares[name])
	var pot: Node3D = wares.pot
	add_child(gas)
	_wooden_bowl()
	_pan()
	_kazan()
	_spaghetti_pot()
	# Gas under the pot.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.06
	cone.height = 0.42
	cone.radial_segments = 8
	var blue := Shapes.shaded(preload("res://game/shaders/flame.gdshader"))
	flames.append(blue)
	for i in 34:
		var angle := TAU * i / 34
		var flame := MeshInstance3D.new()
		flame.mesh = cone
		flame.material_override = blue
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.rotation = Vector3(sin(angle) * 0.75, 0, -cos(angle) * 0.75)
		_put(flame, at + Vector3(cos(angle) * 0.98, 0.31, sin(angle) * 0.98), Vector3.ZERO, gas)
	var shine := OmniLight3D.new()
	shine.light_color = Color("4f86ff")
	shine.light_energy = 1.1
	shine.omni_range = 1.7
	_put(shine, at + Vector3(0, 0.3, 0.9), Vector3.ZERO, gas)

	# The pot is wide so that the cook can see what floats in it.
	var enamel := Shapes.paint(Color("7a120c"), 0.10)
	enamel.clearcoat_enabled = true
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.98, 0), Vector2(1.13, 0.10), Vector2(1.19, 0.4), Vector2(1.20, 0.90), Vector2(1.205, 0.95)]
	_put(Shapes.lathe(Shapes.smooth(body), enamel, 96), POT_AT, Vector3.ZERO, pot)
	var rim := Shapes.shaded(Steel, {"tone": Color("d8d2cc"), "rough": 0.16, "brushing": 0.2})
	var edge: Array[Vector2] = [Vector2(1.205, 0.93), Vector2(1.235, 0.95), Vector2(1.24, 0.985), Vector2(1.21, 1.01), Vector2(1.16, 1.0), Vector2(1.145, 0.96)]
	_put(Shapes.lathe(Shapes.smooth(edge), rim, 96), POT_AT, Vector3.ZERO, pot)
	var lining: Array[Vector2] = [Vector2(1.148, 0.97), Vector2(1.142, 0.8), Vector2(1.14, 0.4)]
	_put(Shapes.lathe(Shapes.smooth(lining), Shapes.paint(Color("e2cdb0"), 0.18), 96), POT_AT, Vector3.ZERO, pot)
	for side in [-1.0, 1.0]:
		var bend: Array[Vector3] = [Vector3(1.15, 0.74, -0.42), Vector3(1.42, 0.80, -0.36), Vector3(1.56, 0.83, 0), Vector3(1.42, 0.80, 0.36), Vector3(1.15, 0.74, 0.42)]
		for i in bend.size():
			bend[i] = bend[i] * Vector3(side, 1, 1) + POT_AT
		_put(Shapes.rope(bend, 0.08, enamel), Vector3.ZERO, Vector3.ZERO, pot)


func _wooden_bowl() -> void:
	var wood := Shapes.shaded(Wood, {"light_tone": Color("a8693a"), "dark_tone": Color("6b3a1b"), "gloss": 0.35})
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.62, 0), Vector2(0.70, 0.08), Vector2(1.08, 0.38), Vector2(1.27, 0.80), Vector2(1.28, 0.90), Vector2(1.22, 0.93),
		Vector2(1.16, 0.86), Vector2(1.02, 0.55), Vector2(0.6, 0.36), Vector2(0, 0.33)]
	wares.wooden.add_child(Shapes.lathe(Shapes.smooth(outline), wood, 96))
	wares.wooden.position = POT_AT


func _pan() -> void:
	var pan: Node3D = wares.pan
	pan.position = POT_AT
	var iron := Shapes.shaded(Steel, {"tone": Color("3b3737"), "rough": 0.27, "brushing": 0.25})
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(1.02, 0), Vector2(1.13, 0.05), Vector2(1.33, 0.36), Vector2(1.37, 0.385), Vector2(1.35, 0.41), Vector2(1.30, 0.38),
		Vector2(1.15, 0.12), Vector2(1.06, 0.075), Vector2(0.6, 0.068), Vector2(0, 0.068)]
	pan.add_child(Shapes.lathe(Shapes.smooth(outline), iron, 96))
	var way := Vector3(0.83, 0.0, 0.56).normalized()
	var neck: Array[Vector3] = [way * 1.24 + Vector3(0, 0.27, 0), way * 1.55 + Vector3(0, 0.40, 0), way * 1.85 + Vector3(0, 0.46, 0)]
	pan.add_child(Shapes.rope(neck, 0.085, Shapes.shaded(Steel, {"tone": Color("bdb5ad"), "rough": 0.2, "brushing": 0.3})))
	var grip: Array[Vector3] = [way * 1.80 + Vector3(0, 0.45, 0), way * 2.4 + Vector3(0, 0.54, 0), way * 3.15 + Vector3(0, 0.58, 0)]
	pan.add_child(Shapes.rope(grip, 0.125, Shapes.shaded(Wood, {"light_tone": Color("7a4a28"), "dark_tone": Color("452413"), "gloss": 0.4}), 0.15))
	pan.add_child(Shapes.ball(0.15, Shapes.paint(Color("4d2a16"), 0.35)))
	pan.get_child(-1).position = grip[2]


## A cast iron cauldron, round as it should be. Inside it is as wide as the pot.
func _kazan() -> void:
	var kazan: Node3D = wares.kazan
	kazan.position = POT_AT
	var iron := Shapes.shaded(Steel, {"tone": Color("35302f"), "rough": 0.42, "brushing": 0.1})
	var outline: Array[Vector2] = [Vector2(0, -0.10), Vector2(0.55, -0.04), Vector2(0.98, 0.22), Vector2(1.20, 0.60), Vector2(1.25, 0.92), Vector2(1.36, 0.96), Vector2(1.37, 1.01), Vector2(1.24, 1.03),
		Vector2(1.155, 0.98), Vector2(1.145, 0.8), Vector2(1.14, 0.4)]
	kazan.add_child(Shapes.lathe(Shapes.smooth(outline), iron, 96))
	for side in [-1.0, 1.0]:
		var ear: Array[Vector3] = [Vector3(side * 1.30, 0.98, -0.26), Vector3(side * 1.56, 1.02, -0.20), Vector3(side * 1.63, 1.03, 0), Vector3(side * 1.56, 1.02, 0.20), Vector3(side * 1.30, 0.98, 0.26)]
		kazan.add_child(Shapes.rope(ear, 0.062, iron))


func _spaghetti_pot() -> void:
	side_pot.position = Vector3(-1.2, 0.40, -1.95)
	add_child(side_pot)
	var steel := Shapes.shaded(Steel, {"tone": Color("cfc8c1"), "rough": 0.18, "brushing": 0.3})
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.66, 0), Vector2(0.74, 0.08), Vector2(0.75, 0.84), Vector2(0.80, 0.87), Vector2(0.78, 0.90), Vector2(0.71, 0.86), Vector2(0.70, 0.3)]
	side_pot.add_child(Shapes.lathe(Shapes.smooth(outline), steel, 64))
	var water: Array[Vector2] = [Vector2(0.70, 0.66), Vector2(0.35, 0.66), Vector2(0, 0.66)]
	side_pot.add_child(Shapes.lathe(PackedVector2Array(water), Shapes.shaded(preload("res://game/shaders/soup.gdshader"), {"radius": 0.70, "boil": 0.6, "water": 1.0, "drops": PackedVector3Array([Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1)])}), 48))
	var pasta := Shapes.paint(Color("d9a746"), 0.45)
	for i in 26:
		var angle := i * 2.4
		var out := sqrt((i + 0.5) / 26.0)
		var foot := Vector3(cos(angle) * out * 0.3, 0.55, sin(angle) * out * 0.3)
		var head := Vector3(cos(angle) * out * 0.78, 1.38 + 0.10 * sin(i * 5.1), sin(angle) * out * 0.78)
		side_pot.add_child(Shapes.limb(foot, head, 0.016, pasta))


func _board() -> void:
	_put(Shapes.blob(Vector2(BOARD_SIZE.x + 0.7, BOARD_SIZE.z + 0.7), 0.85, 0.8), BOARD_AT + Vector3(0.07, 0.008, 0.05))
	var wood := Shapes.shaded(Wood, {"light_tone": Color("bd8048"), "dark_tone": Color("85491f"), "plank": 0.47, "gloss": 0.42})
	var w := BOARD_SIZE.x / 2
	var d := BOARD_SIZE.z / 2
	var h := BOARD_SIZE.y
	_put(Shapes.stack([[w - 0.03, d - 0.03, 0.17, 0.0], [w, d, 0.2, 0.04], [w, d, 0.2, h - 0.05], [w - 0.015, d - 0.015, 0.19, h - 0.015], [w - 0.05, d - 0.05, 0.16, h]], wood), BOARD_AT)


func _left_side() -> void:
	_salt_and_pepper()
	_oil(Vector3(-2.62, 0, -2.45))
	_herb(Vector3(-3.95, 0, -2.75))
	# A steel bowl with potatoes that wait for their turn.
	var bowl := Vector3(-3.15, 0, -0.75)
	_steel_bowl(bowl)
	for p in [Vector3(-0.28, 0.42, 0.12), Vector3(0.26, 0.44, 0.2), Vector3(0.05, 0.46, -0.3), Vector3(0.02, 0.66, 0.0)]:
		_whole("potato", bowl + p, Vector3(p.x * 40, p.z * 260 + 30, p.x * 60), 0.52)
	_whole("carrot", Vector3(-3.35, 0.24, 0.62), Vector3(0, 24, 0), 0.66)
	_whole("carrot", Vector3(-3.2, 0.24, 1.18), Vector3(0, 15, 0), 0.66)
	_put(Shapes.blob(Vector2(2.4, 1.6), 0.5, 0.3), Vector3(-3.2, 0.007, 0.92), Vector3(0, 20, 0))


func _whole(kind: String, at: Vector3, turn: Vector3, size: float) -> void:
	var paints := Produce.paints(kind)
	var node := MeshInstance3D.new()
	node.mesh = Produce.whole(kind).mesh(paints[0], paints[1])
	var holder := Node3D.new()
	node.position = Vector3(-Produce.LENGTH[kind] / 2, 0, 0)
	holder.add_child(node)
	holder.scale = Vector3.ONE * size
	_put(holder, at, turn)
	if kind == "carrot":
		_put(greens(1), Vector3(-Produce.LENGTH[kind] / 2, 0, 0), Vector3.ZERO, holder)


## Carrot tops: a few stems with small feathery leaves.
static func greens(seed_value: int) -> Node3D:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var top := Node3D.new()
	var stem := Shapes.paint(Color("6f9a3a"), 0.5)
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 8
	leaf.rings = 5
	var places: Array[Transform3D] = []
	for i in 7:
		var way := Vector3(-1.0, random.randf_range(-0.05, 0.75), random.randf_range(-0.8, 0.8))
		var reach := random.randf_range(0.42, 0.72)
		var line: Array[Vector3] = [Vector3(0.04, 0.0, 0.0), way * reach * 0.5 + Vector3(0, 0.06, 0), way * reach + Vector3(-0.08, -0.05, 0)]
		top.add_child(Shapes.rope(line, 0.032, stem, 0.012))
		for k in 13:
			var t := 0.32 + 0.68 * k / 12.0
			var at := line[0].lerp(line[2], t) + Vector3(0, 0.07 * sin(t * PI), 0)
			var out := Vector3(random.randf_range(-1.0, 0.2), random.randf_range(-0.4, 0.8), 1.0 if k % 2 else -1.0).normalized()
			var size := random.randf_range(0.10, 0.17) * (1.25 - t * 0.5)
			var side := out.cross(Vector3.UP).normalized()
			places.append(Transform3D(Basis(side * size * 0.55, out.cross(side) * size * 0.16, out * size), at + out * size * 0.5))
	var paint := Shapes.paint(Color.WHITE, 0.55)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("4f8a2f"), Color("6ea63c"), Color("3d7428"), Color("83b84a")]
	top.add_child(Shapes.crowd(leaf, places, paint, tones))
	return top


func _steel_bowl(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(2.3, 2.2), 0.75, 0.3), at + Vector3(0.06, 0.006, 0.05))
	var steel := Shapes.shaded(Steel, {"tone": Color("c9c2bb"), "rough": 0.17, "brushing": 0.35})
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.42, 0), Vector2(0.66, 0.16), Vector2(0.82, 0.46), Vector2(0.86, 0.62), Vector2(0.905, 0.64),
		Vector2(0.90, 0.665), Vector2(0.84, 0.655), Vector2(0.79, 0.46), Vector2(0.62, 0.18), Vector2(0, 0.05)]
	_put(Shapes.lathe(Shapes.smooth(body), steel, 72), at)


func _glass(tone: Color) -> StandardMaterial3D:
	var glass := Shapes.paint(tone, 0.04)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 0.8
	glass.rim_enabled = true
	glass.rim = 0.5
	return glass


func _salt_and_pepper() -> void:
	var at := Vector3(-3.42, 0, -1.95)
	_put(Shapes.blob(Vector2(1.1, 1.0), 0.7, 0.3), at + Vector3(0.04, 0.006, 0.03))
	var salt: Array[Vector2] = [Vector2(0, 0.03), Vector2(0.25, 0.03), Vector2(0.27, 0.1), Vector2(0.27, 0.55), Vector2(0.2, 0.57), Vector2(0, 0.6)]
	_put(Shapes.lathe(Shapes.smooth(salt), Shapes.paint(Color("e9e2d6"), 0.9)), at)
	var glass: Array[Vector2] = [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.30, 0.06), Vector2(0.30, 0.78), Vector2(0.24, 0.9)]
	_put(Shapes.lathe(Shapes.smooth(glass), _glass(Color(0.9, 0.95, 1.0, 0.18))), at)
	var steel := Shapes.shaded(Steel, {"tone": Color("bdb5ad"), "rough": 0.2, "brushing": 0.3})
	var lid: Array[Vector2] = [Vector2(0.25, 0.86), Vector2(0.28, 0.88), Vector2(0.28, 1.03), Vector2(0.22, 1.12), Vector2(0.06, 1.16), Vector2(0.05, 1.2), Vector2(0.07, 1.25), Vector2(0, 1.28)]
	_put(Shapes.lathe(Shapes.smooth(lid), steel), at)
	var mill := Vector3(-1.98, 0, -2.75)
	_put(Shapes.blob(Vector2(0.95, 0.9), 0.7, 0.3), mill + Vector3(0.03, 0.006, 0.03))
	var turned: Array[Vector2] = [Vector2(0, 0), Vector2(0.27, 0), Vector2(0.28, 0.12), Vector2(0.19, 0.3), Vector2(0.17, 0.55), Vector2(0.23, 0.8), Vector2(0.24, 0.92), Vector2(0.15, 0.98),
		Vector2(0.16, 1.02), Vector2(0.24, 1.14), Vector2(0.2, 1.32), Vector2(0.07, 1.4), Vector2(0.07, 1.45), Vector2(0.05, 1.5), Vector2(0, 1.51)]
	_put(Shapes.lathe(Shapes.smooth(turned), Shapes.paint(Color("5a2411"), 0.18)), mill)


func _oil(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.05, 1.0), 0.65, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var oil := Shapes.paint(Color(0.80, 0.50, 0.05, 0.86), 0.05)
	oil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	oil.emission_enabled = true
	oil.emission = Color("8a4c00")
	oil.emission_energy_multiplier = 0.5
	var fill: Array[Vector2] = [Vector2(0, 0.03), Vector2(0.28, 0.03), Vector2(0.31, 0.08), Vector2(0.31, 0.72), Vector2(0, 0.725)]
	_put(Shapes.lathe(Shapes.smooth(fill), oil), at)
	var glass: Array[Vector2] = [Vector2(0, 0), Vector2(0.29, 0), Vector2(0.32, 0.06), Vector2(0.32, 0.82), Vector2(0.24, 1.04), Vector2(0.11, 1.2), Vector2(0.10, 1.5), Vector2(0.14, 1.52), Vector2(0.14, 1.6), Vector2(0.09, 1.61)]
	_put(Shapes.lathe(Shapes.smooth(glass), _glass(Color(0.85, 0.95, 0.85, 0.20))), at)
	var cork: Array[Vector2] = [Vector2(0.08, 1.5), Vector2(0.09, 1.72), Vector2(0.07, 1.76), Vector2(0, 1.76)]
	_put(Shapes.lathe(Shapes.smooth(cork), Shapes.paint(Color("a5713f"), 0.9)), at)


func _herb(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.5, 1.4), 0.65, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.34, 0), Vector2(0.44, 0.55), Vector2(0.50, 0.56), Vector2(0.51, 0.72), Vector2(0.45, 0.73), Vector2(0.43, 0.65), Vector2(0, 0.64)]
	_put(Shapes.lathe(Shapes.smooth(body, 5), Shapes.paint(Color("b0603c"), 0.8)), at)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var leaf := SphereMesh.new()
	leaf.radius = 0.5
	leaf.height = 1.0
	leaf.radial_segments = 8
	leaf.rings = 4
	var places: Array[Transform3D] = []
	var stem := Shapes.paint(Color("6b9a3c"), 0.6)
	for i in 26:
		var angle := i * 2.4
		var spread := sqrt(random.randf()) * 0.62
		var foot := at + Vector3(cos(angle) * 0.2, 0.62, sin(angle) * 0.2)
		var head := at + Vector3(cos(angle) * spread, random.randf_range(1.25, 1.95) - spread * 0.35, sin(angle) * spread)
		var line: Array[Vector3] = [foot, foot.lerp(head, 0.55) + Vector3(0, 0.08, 0), head]
		_put(Shapes.rope(line, 0.018, stem, 0.01))
		for k in 9:
			var out := Vector3(random.randf_range(-1, 1), random.randf_range(-0.3, 0.8), random.randf_range(-1, 1)).normalized()
			var size := random.randf_range(0.13, 0.22)
			var side := out.cross(Vector3.UP).normalized()
			places.append(Transform3D(Basis(side * size * 0.75, out.cross(side) * size * 0.14, out * size), head.lerp(foot, random.randf() * 0.45) + out * size * 0.5))
	var paint := Shapes.paint(Color.WHITE, 0.5)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("4c8a2c"), Color("6fae3e"), Color("39701f"), Color("8bc152"), Color("5b9a34")]
	_put(Shapes.crowd(leaf, places, paint, tones))


func _right_side() -> void:
	_cabbage(Vector3(4.15, 0, 0.15))
	# Soup plates and beets.
	var plates := Vector3(4.75, 0, -2.1)
	_put(Shapes.blob(Vector2(2.4, 2.3), 0.7, 0.4), plates + Vector3(0.05, 0.006, 0.05))
	var china := Shapes.paint(Color("b9b0a3"), 0.12)
	for i in 5:
		var plate: Array[Vector2] = [Vector2(0, 0), Vector2(0.5, 0), Vector2(0.62, 0.05), Vector2(0.92, 0.13), Vector2(0.925, 0.155), Vector2(0.62, 0.09), Vector2(0, 0.05)]
		_put(Shapes.lathe(Shapes.smooth(plate), china, 64), plates + Vector3(0.012 * (i % 3), i * 0.09, 0.01 * (i % 2)))
	_put(Shapes.blob(Vector2(1.5, 1.3), 0.6, 0.3), Vector3(3.55, 0.007, 1.5))
	_whole("onion", Vector3(3.52, 0.31, 1.48), Vector3(0, 60, 18), 0.6)


func _cabbage(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(2.6, 2.1), 0.7, 0.3), at + Vector3(0.05, 0.007, 0.04))
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var line: Array[Vector3] = [Vector3(-0.46, -0.04, 0.10), Vector3(-0.24, 0.12, -0.05), Vector3(0.02, 0.02, -0.10), Vector3(0.24, 0.13, 0.02), Vector3(0.44, -0.02, 0.14)]
	var strip := Shapes.rope(line, 0.085, Shapes.paint(Color.WHITE), 0.05).mesh
	var places: Array[Transform3D] = []
	for i in 420:
		var angle := random.randf() * TAU
		var out := sqrt(random.randf())
		var height := (1.0 - out * out) * 0.62 * random.randf_range(0.55, 1.0)
		var turn := Basis.from_euler(Vector3(random.randf_range(-0.5, 0.5), random.randf() * TAU, random.randf_range(-0.5, 0.5)))
		var size := random.randf_range(0.34, 0.62)
		places.append(Transform3D(turn.scaled_local(Vector3(size, size * 0.9, size * 0.26)), at + Vector3(cos(angle) * out * 0.95, 0.04 + height, sin(angle) * out * 0.72)))
	var paint := Shapes.paint(Color.WHITE, 0.4)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("d3da98"), Color("e6e9c4"), Color("b3c86f"), Color("dfe2b0"), Color("c2d184")]
	_put(Shapes.crowd(strip, places, paint, tones))
