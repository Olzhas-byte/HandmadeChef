extends Node3D
## The kitchen through the cook's eyes, on a warm evening. The counter top is at y = 0,
## the cook stands at +Z and looks towards -Z. This file only builds the room;
## what the cook does there is in cooking.gd.

const Shapes := preload("res://game/shapes.gd")
const Produce := preload("res://game/produce.gd")
const Solid := preload("res://game/solid.gd")
const Cooking := preload("res://game/cooking.gd")
const Night := preload("res://game/night.gd")
const Wood := preload("res://game/shaders/wood.gdshader")
const Steel := preload("res://game/shaders/steel.gdshader")
const Stone := preload("res://game/shaders/stone.gdshader")
const Cloth := preload("res://game/shaders/cloth.gdshader")

const BOARD_AT := Vector3(0.45, 0, 0.55)
const BOARD_SIZE := Vector3(4.7, 0.22, 2.35)
const POT_AT := Vector3(0.75, 0.40, -1.95)
const POT_RADIUS := 1.14
const SOUP_LEVEL := 1.17
## Where things lie in the frying pan.
const PAN_FLOOR := 0.47

var cooking: Node3D
var night: Node
var flames: Array[ShaderMaterial] = []
## What can stand on the middle burner. Only one is seen at a time, see use().
var wares := {"pot": Node3D.new(), "wooden": Node3D.new(), "pan": Node3D.new(), "kazan": Node3D.new()}
var gas := Node3D.new()
## The outside and the inside of the pot, and the pan.
var _enamel := Shapes.paint(Color("7a120c"), 0.10)
var _lining := Shapes.paint(Color("e2cdb0"), 0.18)
var _iron := Shapes.shaded(Steel, {"tone": Color("3b3737"), "rough": 0.27, "brushing": 0.25})
## A pot with spaghetti on the left burner, for pasta only.
var side_pot := Node3D.new()
## Potatoes in the steel bowl.
var _waiting: Array[Node3D] = []
## A ready borscht that greets the cook while he chooses what to make.
var feast := Node3D.new()
## Every sun-like light with its strength and what is left of it at the counter.
var _lights := []
var _world: Environment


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
	night = Night.new()
	night.name = "Night"
	night.kitchen = self
	night.cooking = cooking
	add_child(night)
	cooking.ui.night.connect(night.begin)


## At the counter by the window only a little of the kitchen's light is left.
func dim(much: bool) -> void:
	for item in _lights:
		item[0].light_energy = item[1] * (item[2] if much else 1.0)
	_world.ambient_light_energy = 0.56 if much else 0.74
	_world.ambient_light_color = Color("a9b0dc") if much else Color("dfd2ea")


## Puts the right thing on the stove for this dish: a thin grey one, or a heavy one of enamel or cast iron.
func use(recipe: Dictionary, heavy := true) -> void:
	_enamel.albedo_color = Color("7a120c") if heavy else Color("7f8790")
	_enamel.clearcoat_enabled = heavy
	_lining.albedo_color = Color("e2cdb0") if heavy else Color("a9adb3")
	_iron.set_shader_parameter("tone", Color("3b3737") if heavy else Color("83878e"))
	for name in wares:
		wares[name].visible = name == recipe.ware
	gas.visible = recipe.heat
	side_pot.visible = recipe.sauce
	# The steel bowl is needed for what is cut for the top.
	for potato in _waiting:
		potato.visible = recipe.aside.is_empty()


func _put(node: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	node.position += at
	if turn != Vector3.ZERO:
		node.rotation_degrees = turn
	parent.add_child(node)
	return node


func _light() -> void:
	# The lamp over the table: warm, from behind on the left, so things get a bright edge.
	var lamp := DirectionalLight3D.new()
	lamp.light_color = Color("fff0e2")
	lamp.light_energy = 0.42
	lamp.light_specular = 0.6
	lamp.shadow_enabled = true
	lamp.shadow_blur = 0.6
	lamp.shadow_opacity = 0.88
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_max_distance = 12.0
	add_child(lamp)
	lamp.look_at_from_position(Vector3(-2.7, 6.0, -0.35), Vector3.ZERO)
	# A little light from the cook's side, or hands would be black against it.
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("ffe2cc")
	fill.light_energy = 0.0
	fill.light_specular = 0.3
	add_child(fill)
	fill.look_at_from_position(Vector3(2.0, 3.4, 5.0), Vector3.ZERO)
	# Blue evening from the window.
	var dusk := DirectionalLight3D.new()
	dusk.light_color = Color("7fa8ff")
	dusk.light_energy = 0.0
	add_child(dusk)
	dusk.look_at_from_position(Vector3(-6.0, 2.4, -3.0), Vector3.ZERO)
	_lights = [[lamp, lamp.light_energy, 0.40], [fill, fill.light_energy, 0.55], [dusk, dusk.light_energy, 1.1]]

	var sky := Sky.new()
	sky.sky_material = Shapes.shaded(preload("res://game/shaders/sky.gdshader"))
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var environment := Environment.new()
	_world = environment
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("dfd2ea")
	environment.ambient_light_energy = 0.74
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 1.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_bloom = 0.0
	environment.glow_hdr_threshold = 1.05
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.05
	environment.adjustment_saturation = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var ink := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	ink.name = "Ink"
	ink.mesh = sheet
	ink.material_override = Shapes.shaded(preload("res://game/shaders/ink.gdshader"))
	ink.material_override.render_priority = 100
	ink.extra_cull_margin = 16384.0
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ink)


func _room() -> void:
	# The picture leans so that it faces the cook's eyes: round things in it stay round.
	var picture := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(26.0, 9.14)
	picture.mesh = quad
	picture.material_override = Shapes.shaded(preload("res://game/shaders/room.gdshader"), {"picture": preload("res://game/textures/room.webp")})
	picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put(picture, Vector3(0.45, -2.18, -6.95), Vector3(-30, 0, 0))
	var stone := Shapes.shaded(Stone, {"tone": Color("8c7a74")})
	_put(Shapes.stack([[9.0, 3.2, 0.1, -0.5], [9.0, 3.2, 0.1, -0.05], [8.96, 3.16, 0.1, -0.01], [8.92, 3.12, 0.1, 0.0]], stone), Vector3(0, 0, -0.35))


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
	_feast()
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
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.98, 0), Vector2(1.13, 0.10), Vector2(1.19, 0.4), Vector2(1.20, 0.90), Vector2(1.205, 0.95)]
	_put(Shapes.lathe(Shapes.smooth(body), _enamel, 96), POT_AT, Vector3.ZERO, pot)
	var rim := Shapes.shaded(Steel, {"tone": Color("d8d2cc"), "rough": 0.16, "brushing": 0.2})
	var edge: Array[Vector2] = [Vector2(1.205, 0.93), Vector2(1.235, 0.95), Vector2(1.24, 0.985), Vector2(1.21, 1.01), Vector2(1.16, 1.0), Vector2(1.145, 0.96)]
	_put(Shapes.lathe(Shapes.smooth(edge), rim, 96), POT_AT, Vector3.ZERO, pot)
	var lining: Array[Vector2] = [Vector2(1.148, 0.97), Vector2(1.142, 0.8), Vector2(1.14, 0.4)]
	_put(Shapes.lathe(Shapes.smooth(lining), _lining, 96), POT_AT, Vector3.ZERO, pot)
	for side in [-1.0, 1.0]:
		var bend: Array[Vector3] = [Vector3(1.15, 0.74, -0.42), Vector3(1.42, 0.80, -0.36), Vector3(1.56, 0.83, 0), Vector3(1.42, 0.80, 0.36), Vector3(1.15, 0.74, 0.42)]
		for i in bend.size():
			bend[i] = bend[i] * Vector3(side, 1, 1) + POT_AT
		_put(Shapes.rope(bend, 0.08, _enamel), Vector3.ZERO, Vector3.ZERO, pot)


func _wooden_bowl() -> void:
	var wood := Shapes.shaded(Wood, {"light_tone": Color("a8693a"), "dark_tone": Color("6b3a1b"), "gloss": 0.35})
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.62, 0), Vector2(0.70, 0.08), Vector2(1.08, 0.38), Vector2(1.27, 0.80), Vector2(1.28, 0.90), Vector2(1.22, 0.93),
		Vector2(1.16, 0.86), Vector2(1.02, 0.55), Vector2(0.6, 0.36), Vector2(0, 0.33)]
	wares.wooden.add_child(Shapes.lathe(Shapes.smooth(outline), wood, 96))
	wares.wooden.position = POT_AT


func _pan() -> void:
	var pan: Node3D = wares.pan
	pan.position = POT_AT
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(1.02, 0), Vector2(1.13, 0.05), Vector2(1.33, 0.36), Vector2(1.37, 0.385), Vector2(1.35, 0.41), Vector2(1.30, 0.38),
		Vector2(1.15, 0.12), Vector2(1.06, 0.075), Vector2(0.6, 0.068), Vector2(0, 0.068)]
	pan.add_child(Shapes.lathe(Shapes.smooth(outline), _iron, 96))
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


## Cubes of vegetables, beet strips and herbs that show above the broth.
func _feast() -> void:
	feast.position = Vector3(POT_AT.x, SOUP_LEVEL, POT_AT.z)
	add_child(feast)
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var paint := Shapes.paint(Color.WHITE, 0.22)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var cube := Shapes.rounded_box(Vector3(0.20, 0.13, 0.17), 0.035, paint).mesh
	var places: Array[Transform3D] = []
	var tones: Array[Color] = []
	for i in 70:
		var angle := i * 2.4
		var out := sqrt((i + 0.5) / 70.0) * 1.02
		var size := random.randf_range(0.65, 1.1)
		var turn := Basis.from_euler(Vector3(random.randf_range(-0.4, 0.4), random.randf() * TAU, random.randf_range(-0.4, 0.4)))
		places.append(Transform3D(turn.scaled(Vector3.ONE * size), Vector3(cos(angle) * out, random.randf_range(-0.075, -0.015), sin(angle) * out)))
		tones.append([Color("c98f4c"), Color("c4601f"), Color("7d1a1c"), Color("cf9c5c"), Color("9a2a1c"), Color("b84a1c")][random.randi() % 6])
	feast.add_child(Shapes.crowd(cube, places, paint, tones))
	var green: Array[Transform3D] = []
	for i in 230:
		var angle := random.randf() * TAU
		var out := random.randf() * (0.40 if i < 170 else 0.95)
		var way := Vector3(random.randf_range(-1, 1), random.randf_range(-0.1, 0.7), random.randf_range(-1, 1)).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var size := random.randf_range(0.07, 0.13)
		var heap := maxf(0.0, 1.0 - out / 0.42) * 0.13 * random.randf()
		green.append(Transform3D(Basis(side * size, side.cross(way) * size, way * size), Vector3(cos(angle) * out, 0.03 + heap, sin(angle) * out * 0.8)))
	feast.add_child(_leaves(green, [Color("3a7a20"), Color("5c9a34"), Color("2a6016")]))


func _board() -> void:
	_put(Shapes.blob(Vector2(BOARD_SIZE.x + 0.7, BOARD_SIZE.z + 0.7), 0.85, 0.8), BOARD_AT + Vector3(0.07, 0.008, 0.05))
	var wood := Shapes.shaded(Wood, {"light_tone": Color("dda268"), "dark_tone": Color("b87a45"), "plank": 0.294, "gloss": 0.40, "used": 1.0})
	var w := BOARD_SIZE.x / 2
	var d := BOARD_SIZE.z / 2
	var h := BOARD_SIZE.y
	_put(Shapes.stack([[w - 0.03, d - 0.03, 0.17, 0.0], [w, d, 0.2, 0.04], [w, d, 0.2, h - 0.05], [w - 0.015, d - 0.015, 0.19, h - 0.015], [w - 0.05, d - 0.05, 0.16, h]], wood), BOARD_AT)


func _left_side() -> void:
	_herb(Vector3(-4.75, 0, -2.25))
	_oil(Vector3(-3.55, 0, -2.75))
	_mill(Vector3(-2.88, 0, -2.45))
	_jar(Vector3(-2.52, 0, -1.72))
	# A steel bowl with potatoes that wait for their turn.
	var bowl := Vector3(-3.45, 0, -0.95)
	_steel_bowl(bowl)
	for p in [Vector3(-0.34, 0.50, 0.14), Vector3(0.31, 0.52, 0.22), Vector3(0.03, 0.58, -0.32), Vector3(0.02, 0.40, 0.05)]:
		_whole("potato", bowl + p, Vector3(p.x * 40, p.z * 200 + 20, p.x * 40), 0.52)
		_waiting.append(get_child(-1))
	_tomatoes(Vector3(-4.75, 0, -0.10))
	_garlic(Vector3(-3.28, 0, 0.36))
	_whole("carrot", Vector3(-4.05, 0.24, 0.86), Vector3(0, 22, 0), 0.66)
	_whole("carrot", Vector3(-3.72, 0.24, 1.32), Vector3(0, 17, 0), 0.66)
	_put(Shapes.blob(Vector2(2.4, 1.6), 0.5, 0.3), Vector3(-3.9, 0.007, 1.10), Vector3(0, 20, 0))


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
	var places: Array[Transform3D] = []
	for i in 9:
		var way := Vector3(-1.0, random.randf_range(-0.05, 0.60), random.randf_range(-0.75, 0.75))
		var reach := random.randf_range(0.50, 0.85)
		var line: Array[Vector3] = [Vector3(0.05, 0.0, way.z * 0.05), way * reach * 0.5 + Vector3(0, 0.06, 0), way * reach + Vector3(-0.08, -0.05, 0)]
		top.add_child(Shapes.rope(line, 0.036, stem, 0.014))
		for k in 9:
			var t := 0.42 + 0.58 * k / 8.0
			var at := line[0].lerp(line[2], t) + Vector3(0, 0.07 * sin(t * PI), 0)
			var out := Vector3(random.randf_range(-1.2, -0.3), random.randf_range(-0.3, 0.6), 1.0 if k % 2 else -1.0).normalized()
			var size := random.randf_range(0.12, 0.20) * (1.25 - t * 0.45)
			var side := out.cross(Vector3.UP).normalized()
			var up := side.cross(out)
			# A feathery leaf: small tongues along a thin stalk.
			for tongue in [-1.0, 0.0, 1.0]:
				var there := out.rotated(up, tongue * 0.75)
				places.append(Transform3D(Basis(side.rotated(up, tongue * 0.75) * size, up * size, there * size), at + out * size * (0.25 if tongue != 0.0 else 0.45)))
	var tones: Array[Color] = [Color("3f7a25"), Color("5c9632"), Color("2f661d"), Color("6fa83e")]
	top.add_child(_leaves(places, tones, 0.24))
	return top


## The leaves on top of a strawberry, as the berry lies along X.
static func crown() -> Node3D:
	var places: Array[Transform3D] = []
	for i in 9:
		var turn := i * TAU / 9.0 + 0.2 * sin(i * 5.0)
		var side := Vector3(0, cos(turn), sin(turn))
		var out := (side + Vector3(-0.10 + 0.22 * sin(i * 3.7), 0, 0)).normalized()
		var across := out.cross(Vector3.LEFT).normalized()
		var size := 0.40 + 0.06 * sin(i * 2.3)
		places.append(Transform3D(Basis(across * size, across.cross(out) * -size, out * size), Vector3(-0.015, 0, 0) + side * 0.04))
	var tones: Array[Color] = [Color("4f9430"), Color("69ad3e"), Color("3d7d25")]
	var top := _leaves(places, tones, 0.30, 6, 1)
	var stalk: Array[Vector3] = [Vector3(0.02, 0, 0), Vector3(-0.12, 0.03, 0.01), Vector3(-0.24, 0.09, 0.0)]
	var node := Node3D.new()
	node.add_child(top)
	node.add_child(Shapes.rope(stalk, 0.028, Shapes.paint(Color("6f9a3a"), 0.5), 0.022))
	return node


func _steel_bowl(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(2.3, 2.2), 0.75, 0.3), at + Vector3(0.06, 0.006, 0.05))
	var steel := Shapes.shaded(Steel, {"tone": Color("c9c2bb"), "rough": 0.17, "brushing": 0.35})
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.58, 0), Vector2(0.72, 0.10), Vector2(0.88, 0.48), Vector2(0.93, 0.74), Vector2(0.985, 0.76),
		Vector2(0.98, 0.785), Vector2(0.92, 0.775), Vector2(0.85, 0.48), Vector2(0.68, 0.13), Vector2(0, 0.06)]
	_put(Shapes.lathe(Shapes.smooth(body), steel, 72), at)


func _glass(tone: Color) -> StandardMaterial3D:
	var glass := Shapes.paint(tone, 0.04)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic_specular = 0.8
	glass.rim_enabled = true
	glass.rim = 0.5
	return glass


func _mill(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.0, 0.95), 0.75, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var turned: Array[Vector2] = [Vector2(0, 0), Vector2(0.29, 0), Vector2(0.30, 0.10), Vector2(0.25, 0.17), Vector2(0.27, 0.24), Vector2(0.20, 0.36), Vector2(0.17, 0.62), Vector2(0.22, 0.86), Vector2(0.27, 0.93),
		Vector2(0.26, 1.02), Vector2(0.17, 1.06), Vector2(0.18, 1.10), Vector2(0.27, 1.22), Vector2(0.26, 1.36), Vector2(0.14, 1.48), Vector2(0, 1.50)]
	var wood := Shapes.shaded(Wood, {"light_tone": Color("4f2814"), "dark_tone": Color("2a1209"), "gloss": 0.16})
	_put(Shapes.lathe(Shapes.smooth(turned), wood), at)
	_put(Shapes.ball(0.065, Shapes.shaded(Steel, {"tone": Color("d8d2cc"), "rough": 0.14, "brushing": 0.1})), at + Vector3(0, 1.55, 0))


## Peppercorns behind glass.
func _jar(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.0, 0.95), 0.7, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var random := RandomNumberGenerator.new()
	random.seed = 8
	var corn := SphereMesh.new()
	corn.radius = 0.035
	corn.height = 0.07
	corn.radial_segments = 8
	corn.rings = 4
	var places: Array[Transform3D] = []
	for i in 420:
		var angle := random.randf() * TAU
		# Mostly against the glass, where they are seen.
		var out := 0.205 * pow(random.randf(), 0.22)
		places.append(Transform3D(Basis(), at + Vector3(cos(angle) * out, 0.06 + random.randf() * 0.42, sin(angle) * out)))
	var paint := Shapes.paint(Color.WHITE, 0.5)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("2a1a14"), Color("5a2c1c"), Color("8a2f1f"), Color("3a221a"), Color("b08a5c"), Color("1d1310")]
	_put(Shapes.crowd(corn, places, paint, tones), Vector3.ZERO)
	var glass: Array[Vector2] = [Vector2(0, 0), Vector2(0.23, 0), Vector2(0.255, 0.05), Vector2(0.255, 0.58), Vector2(0.21, 0.66), Vector2(0.21, 0.70)]
	_put(Shapes.lathe(Shapes.smooth(glass), _glass(Color(0.9, 0.95, 1.0, 0.16))), at)
	var lid: Array[Vector2] = [Vector2(0.23, 0.66), Vector2(0.245, 0.68), Vector2(0.245, 0.83), Vector2(0.22, 0.85), Vector2(0, 0.855)]
	_put(Shapes.lathe(Shapes.smooth(lid), Shapes.shaded(Steel, {"tone": Color("b08d5e"), "rough": 0.24, "brushing": 0.3})), at)


## Four tomatoes on one branch.
func _tomatoes(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(2.6, 2.3), 0.7, 0.35), at + Vector3(0.05, 0.007, 0.05))
	var green := Shapes.paint(Color("4f7d2c"), 0.5)
	var branch: Array[Vector3] = [at + Vector3(-0.75, 0.86, -0.25), at + Vector3(-0.1, 0.96, 0.02), at + Vector3(0.50, 0.88, -0.10)]
	_put(Shapes.rope(branch, 0.035, green, 0.022))
	var item := 0
	for p in [Vector3(-0.46, 0.0, 0.32), Vector3(0.36, 0.0, 0.40), Vector3(-0.32, 0.0, -0.46), Vector3(0.44, 0.0, -0.40)]:
		var size: float = [0.76, 0.80, 0.74, 0.70][item]
		var lean := Vector3(p.z * -16.0, item * 70.0, -90.0 + p.x * 14.0)
		var high: float = Produce.LENGTH.tomato * size / 2
		_whole("tomato", at + p + Vector3(0, high, 0), lean, size)
		var top: Vector3 = at + p + Vector3(0, high * 1.93, 0)
		for k in 6:
			var way := Vector3(cos(TAU * k / 6 + item), 0, sin(TAU * k / 6 + item))
			var leaf: Array[Vector3] = [top, top + way * 0.13 + Vector3(0, 0.035, 0), top + way * 0.27 + Vector3(0, -0.02 + 0.04 * (k % 2), 0)]
			_put(Shapes.rope(leaf, 0.026, green, 0.006))
		var hook := branch[1].lerp(branch[0] if p.x < 0.0 else branch[2], absf(p.x) * 1.1)
		var stalk: Array[Vector3] = [top, top.lerp(hook, 0.5) + Vector3(0, 0.06, 0), hook]
		_put(Shapes.rope(stalk, 0.028, green, 0.026))
		item += 1


## A head of garlic and one clove.
func _garlic(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.1, 1.0), 0.65, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var skin := Shapes.paint(Color("cfc0b2"), 0.42)
	for i in 9:
		var angle := TAU * i / 9.0
		var clove := Shapes.ball(0.17, skin, Vector3(0.80, 1.30, 1.0))
		clove.rotation = Vector3(0, -angle, 0.0)
		_put(clove, at + Vector3(cos(angle) * 0.15, 0.215, sin(angle) * 0.15))
	var neck: Array[Vector2] = [Vector2(0.20, 0.26), Vector2(0.17, 0.38), Vector2(0.075, 0.47), Vector2(0.05, 0.56), Vector2(0.062, 0.63), Vector2(0, 0.635)]
	_put(Shapes.lathe(Shapes.smooth(neck), skin), at)
	var one := Shapes.ball(0.14, Shapes.paint(Color("d3bfb0"), 0.36), Vector3(1.75, 0.95, 0.95))
	_put(Shapes.blob(Vector2(0.75, 0.5), 0.6, 0.3), at + Vector3(0.66, 0.006, 0.36))
	_put(one, at + Vector3(0.64, 0.12, 0.34), Vector3(0, 35, 8))


func _oil(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.2, 1.15), 0.65, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var oil := Shapes.paint(Color(0.74, 0.47, 0.04, 0.90), 0.05)
	oil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	oil.emission_enabled = true
	oil.emission = Color("8a4c00")
	oil.emission_energy_multiplier = 0.35
	var fill: Array[Vector2] = [Vector2(0, 0.03), Vector2(0.33, 0.03), Vector2(0.385, 0.14), Vector2(0.37, 0.34), Vector2(0.31, 0.47), Vector2(0, 0.475)]
	_put(Shapes.lathe(Shapes.smooth(fill), oil), at)
	var clear := _glass(Color(0.90, 0.95, 0.95, 0.17))
	var glass: Array[Vector2] = [Vector2(0, 0), Vector2(0.34, 0), Vector2(0.41, 0.12), Vector2(0.395, 0.36), Vector2(0.29, 0.58), Vector2(0.15, 0.80), Vector2(0.115, 1.05), Vector2(0.13, 1.28), Vector2(0.18, 1.36), Vector2(0.15, 1.365)]
	_put(Shapes.lathe(Shapes.smooth(glass), clear), at)
	var ear: Array[Vector3] = [Vector3(-0.13, 1.24, 0.02), Vector3(-0.36, 1.27, 0.04), Vector3(-0.44, 1.02, 0.05), Vector3(-0.30, 0.62, 0.03)]
	_put(Shapes.rope(ear, 0.032, _glass(Color(0.92, 0.96, 0.96, 0.34))), at)
	var wood := Shapes.shaded(Wood, {"light_tone": Color("a5642f"), "dark_tone": Color("6d3716"), "gloss": 0.35})
	var cork: Array[Vector2] = [Vector2(0.10, 1.22), Vector2(0.115, 1.36), Vector2(0.17, 1.40), Vector2(0.16, 1.56), Vector2(0.10, 1.66), Vector2(0, 1.68)]
	_put(Shapes.lathe(Shapes.smooth(cork), wood), at)


## A big-leaved basil in a concrete pot.
func _herb(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.9, 1.8), 0.7, 0.3), at + Vector3(0.03, 0.006, 0.03))
	var body: Array[Vector2] = [Vector2(0, 0), Vector2(0.50, 0), Vector2(0.54, 0.04), Vector2(0.64, 0.86), Vector2(0.64, 0.92), Vector2(0.58, 0.92), Vector2(0.56, 0.82), Vector2(0, 0.80)]
	_put(Shapes.lathe(Shapes.smooth(body, 5), Shapes.shaded(Stone, {"tone": Color("a29b94"), "matt": 1.0})), at)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var places: Array[Transform3D] = []
	var stem := Shapes.paint(Color("5f8a34"), 0.6)
	for i in 19:
		var angle := i * 2.4
		var spread := sqrt((i + 0.4) / 19.0)
		var foot := at + Vector3(cos(angle) * 0.36 * spread, 0.80, sin(angle) * 0.36 * spread)
		var head := at + Vector3(cos(angle) * 0.86 * spread, 2.10 - 0.72 * spread * spread + random.randf_range(-0.1, 0.1), sin(angle) * 0.80 * spread)
		var line: Array[Vector3] = [foot, foot.lerp(head, 0.55) + Vector3(0, 0.10, 0), head]
		_put(Shapes.rope(line, 0.026, stem, 0.014))
		# Leaves in crossed pairs, the smallest at the top.
		for k in 4:
			var root := head.lerp(foot, k * 0.24)
			for side in [0.0, PI]:
				var turn: float = angle + side + k * PI / 2 + random.randf_range(-0.35, 0.35)
				var out := Vector3(cos(turn), random.randf_range(0.05, 0.55) - k * 0.12, sin(turn)).normalized()
				var size := (0.36 + 0.09 * k) * random.randf_range(0.85, 1.15)
				var across := out.cross(Vector3.UP).normalized()
				places.append(Transform3D(Basis(across * size, across.cross(out) * size, out * size), root))
	_put(_leaves(places, [Color("2f6b1c"), Color("44842a"), Color("245815"), Color("5c9a38"), Color("387623")], 0.36, 9, 3))


## Leaves of `places`: X across, Y up from the leaf, Z from the stalk to the tip.
## `rows` and `half`: how finely a leaf is made; small ones need little.
static func _leaves(places: Array[Transform3D], tones: Array[Color], wide := 0.36, rows := 4, half := 1) -> Node3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rows + 1:
		var t := float(i) / rows
		var w := wide * pow(sin(PI * pow(t, 0.72)), 0.8) if i > 0 and i < rows else 0.0
		for j in range(-half, half + 1):
			var s := float(j) / half
			# A full, domed leaf with a groove along the middle and a tip that hangs.
			var y := 0.16 * sin(PI * t) - 0.30 * t * t + (0.16 * absf(s) - 0.22 * s * s) * sin(PI * t) + 0.012 * sin(t * 30.0) * absf(s)
			tool.set_uv(Vector2(s, t))
			tool.set_color(Color.WHITE.lerp(Color(1.25, 1.25, 1.1), 1.0 - minf(absf(s) * 4.0, 1.0)))
			tool.add_vertex(Vector3(s * w, y, t))
	var columns := half * 2 + 1
	for i in rows:
		for j in columns - 1:
			var a := i * columns + j
			for index in [a, a + 1, a + columns, a + 1, a + columns + 1, a + columns]:
				tool.add_index(index)
	tool.generate_normals()
	var paint := Shapes.paint(Color.WHITE, 0.36)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.backlight_enabled = true
	paint.backlight = Color("1c3a0c")
	return Shapes.crowd(tool.commit(), places, paint, tones)


func _right_side() -> void:
	var plates := Vector3(5.0, 0, -2.25)
	_put(Shapes.blob(Vector2(2.8, 2.7), 0.7, 0.4), plates + Vector3(0.05, 0.006, 0.05))
	var china := Shapes.paint(Color("9d9a96"), 0.10)
	var gilt := Shapes.shaded(Steel, {"tone": Color("c9a25c"), "rough": 0.2, "brushing": 0.0})
	for i in 5:
		var plate: Array[Vector2] = [Vector2(0, 0), Vector2(0.58, 0), Vector2(0.72, 0.05), Vector2(1.08, 0.14), Vector2(1.085, 0.165), Vector2(0.72, 0.10), Vector2(0.60, 0.05), Vector2(0, 0.045)]
		var shift := plates + Vector3(0.014 * (i % 3), i * 0.105, 0.012 * (i % 2))
		_put(Shapes.lathe(Shapes.smooth(plate), china, 72), shift)
		var line: Array[Vector2] = [Vector2(1.078, 0.139), Vector2(1.092, 0.150), Vector2(1.090, 0.168), Vector2(1.072, 0.166)]
		_put(Shapes.lathe(PackedVector2Array(line), gilt, 72), shift)
	_towel(Vector3(4.42, 0, -0.92))
	_tray(Vector3(4.75, 0, 0.42))


## A folded kitchen towel.
func _towel(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(1.7, 1.2), 0.7, 0.5), at + Vector3(0.04, 0.006, 0.04), Vector3(0, -14, 0))
	var cloth := Shapes.shaded(Cloth, {"tone": Color("cfc8c4"), "stripes": 1.0})
	for i in 3:
		_put(Shapes.rounded_box(Vector3(1.36 - 0.03 * i, 0.105, 0.86 - 0.02 * i), 0.05, cloth), at + Vector3(0.012 * i, 0.055 + 0.095 * i, -0.01 * i), Vector3(0, -14 + 1.2 * i, 0))


## A steel tray with shredded cabbage, half a red onion and some parsley.
func _tray(at: Vector3) -> void:
	_put(Shapes.blob(Vector2(3.2, 2.5), 0.8, 0.6), at + Vector3(0.05, 0.007, 0.04))
	var steel := Shapes.shaded(Steel, {"tone": Color("b9b4b0"), "rough": 0.20, "brushing": 0.5})
	_put(Shapes.stack([[1.12, 0.84, 0.20, 0.0], [1.20, 0.92, 0.24, 0.06], [1.23, 0.95, 0.26, 0.42], [1.31, 1.03, 0.30, 0.44], [1.31, 1.03, 0.30, 0.465], [1.21, 0.93, 0.25, 0.45], [1.17, 0.89, 0.23, 0.08], [1.10, 0.82, 0.20, 0.05]], steel), at)
	_cabbage(at + Vector3(-0.10, 0.10, -0.18))
	var whole: Solid = Produce.whole("onion")
	var half: Solid = whole.split(Plane(Vector3(0, 0, 1), 0.0))[1]
	var paints := []
	for paint: ShaderMaterial in Produce.paints("onion"):
		paints.append(paint.duplicate())
		paints[-1].set_shader_parameter("red", 1.0)
	var onion := MeshInstance3D.new()
	onion.mesh = half.mesh(paints[0], paints[1])
	onion.scale = Vector3.ONE * 0.74
	_put(onion, at + Vector3(-0.42, 0.50, 0.62), Vector3(-42, -14, 14))
	var random := RandomNumberGenerator.new()
	random.seed = 12
	var places: Array[Transform3D] = []
	for i in 150:
		var turn := random.randf() * TAU
		var far := sqrt(random.randf())
		var root := at + Vector3(0.62 + cos(turn) * far * 0.50, 0.30 + (1.0 - far * far) * 0.42 * random.randf_range(0.6, 1.0), 0.42 + sin(turn) * far * 0.40)
		var out := Vector3(cos(turn) + random.randf_range(-0.7, 0.7), random.randf_range(0.0, 0.9), sin(turn) + random.randf_range(-0.7, 0.7)).normalized()
		var across := out.cross(Vector3.UP).normalized()
		# Parsley: every leaf is three small ones.
		for bend in [-0.8, 0.0, 0.8]:
			var way := out.rotated(across.cross(out), bend)
			var side := across.rotated(across.cross(out), bend)
			var size := random.randf_range(0.13, 0.19)
			places.append(Transform3D(Basis(side * size, side.cross(way) * size, way * size), root))
	_put(_leaves(places, [Color("2f6d1e"), Color("4a8d2b"), Color("255a17"), Color("5fa038")], 0.42))


func _cabbage(at: Vector3) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var line: Array[Vector3] = [Vector3(-0.46, -0.04, 0.10), Vector3(-0.24, 0.12, -0.05), Vector3(0.02, 0.02, -0.10), Vector3(0.24, 0.13, 0.02), Vector3(0.44, -0.02, 0.14)]
	var strip := Shapes.rope(line, 0.085, Shapes.paint(Color.WHITE), 0.05, 2, 5).mesh
	var places: Array[Transform3D] = []
	for i in 620:
		var angle := random.randf() * TAU
		var out := sqrt(random.randf())
		var height := (1.0 - out * out) * 0.62 * random.randf_range(0.55, 1.0)
		var turn := Basis.from_euler(Vector3(random.randf_range(-0.5, 0.5), random.randf() * TAU, random.randf_range(-0.5, 0.5)))
		var size := random.randf_range(0.34, 0.62)
		places.append(Transform3D(turn.scaled_local(Vector3(size * 1.1, size * 0.55, size * 0.19)), at + Vector3(cos(angle) * out * 0.84, 0.04 + height, sin(angle) * out * 0.56)))
	var paint := Shapes.paint(Color.WHITE, 0.4)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var tones: Array[Color] = [Color("c3cc84"), Color("d5d9ae"), Color("a3ba5c"), Color("ccd29a"), Color("b1c270")]
	_put(Shapes.crowd(strip, places, paint, tones))
