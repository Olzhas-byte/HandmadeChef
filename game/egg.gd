extends Node3D
## An egg broken into the pan. It spreads, sets and browns; the yolk stays round.

const Shapes := preload("res://game/shapes.gd")
const SIZE := 0.46

## What three forkfuls take: the edge, the middle with the yolk, the rest. x, z and how wide.
const BITES := [Vector3(0.33, 0.10, 0.27), Vector3(0.02, -0.02, 0.30), Vector3(-0.24, 0.0, 0.50)]

const kind := "egg"
## 0 raw, 1 just right, 2 burnt: the same scale as for pieces.
var done := 0.0
var _white: ShaderMaterial
var _yolk: StandardMaterial3D
var _cake: MeshInstance3D
var _ball: Node3D
var _bitten := 0


func _init(random: RandomNumberGenerator) -> void:
	_white = Shapes.shaded(preload("res://game/shaders/egg.gdshader"))
	_yolk = Shapes.paint(Color("f29a12"), 0.10)
	_yolk.emission_enabled = true
	_yolk.emission = Color("e06a00")
	_yolk.emission_energy_multiplier = 0.12
	_cake = _puddle(random)
	add_child(_cake)
	var yolk := Shapes.ball(0.155, _yolk, Vector3(1.0, 0.62, 1.0))
	yolk.position = Vector3(random.randf_range(-0.05, 0.05), 0.075, random.randf_range(-0.05, 0.05))
	add_child(yolk)
	_ball = yolk


## A thin uneven cake. UV.x says how near the rim a point is.
func _puddle(random: RandomNumberGenerator) -> MeshInstance3D:
	var turn := [random.randf() * TAU, random.randf() * TAU, random.randf() * TAU]
	var reach := func(angle: float) -> float:
		return SIZE * (1.0 + 0.10 * sin(angle * 2.0 + turn[0]) + 0.07 * sin(angle * 3.0 + turn[1]) + 0.04 * sin(angle * 7.0 + turn[2]))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var sides := 56
	for i in rings + 1:
		var t := float(i) / rings
		for j in sides:
			var angle := TAU * j / sides
			var r: float = reach.call(angle) * t
			var height := 0.012 + 0.034 * sqrt(maxf(1.0 - pow(t, 5.0), 0.0)) + 0.035 * exp(-pow(t / 0.42, 2.0)) + 0.006 * sin(angle * 5.0 + t * 9.0) * t * (1.0 - t) * 4.0
			tool.set_uv(Vector2(t, 0))
			tool.add_vertex(Vector3(cos(angle) * r, height, sin(angle) * r))
	for i in rings:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			for index in [a, a + sides, b, b, a + sides, b + sides]:
				tool.add_index(index)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _white
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func cook(more: float) -> void:
	done += more
	_white.set_shader_parameter("done", done)
	_yolk.roughness = lerpf(0.10, 0.42, clampf(done - 0.6, 0.0, 1.0))
	_yolk.albedo_color = Color("f29a12").lerp(Color("e8b04a"), clampf(done - 0.8, 0.0, 1.0))


## The middle of the next forkful, in the egg's own space.
func next_bite() -> Vector3:
	var at: Vector3 = BITES[mini(_bitten, 2)]
	return Vector3(at.x, 0.05, at.y)


## Takes the next forkful out of this very egg and returns it.
func bite() -> Node3D:
	var at: Vector3 = BITES[mini(_bitten, 2)]
	var lump := Node3D.new()
	var cake := MeshInstance3D.new()
	cake.mesh = _cake.mesh
	cake.material_override = _white.duplicate()
	cake.material_override.set_shader_parameter("lump", at)
	cake.position = Vector3(-at.x, -0.03, -at.y)
	lump.add_child(cake)
	_bitten += 1
	if _bitten == 2:
		_ball.reparent(lump, false)
		_ball.position -= Vector3(at.x, 0.03, at.y)
		# Some of the yolk stays behind.
		var smear := Shapes.blob(Vector2(0.62, 0.40), 1.0, 0.3)
		smear.material_override.set_shader_parameter("tone", Color(0.90, 0.46, 0.05, 0.75 if done < 1.3 else 0.25))
		smear.position = Vector3(0.03, 0.004, 0.02)
		smear.rotation.y = 0.5
		add_child(smear)
	if _bitten >= 3:
		_cake.visible = false
	_white.set_shader_parameter("bitten", _bitten)
	_white.set_shader_parameter("bites", PackedVector3Array(BITES))
	return lump
