extends Node3D
## A pancake: poured as long as the finger holds, baked from below, turned over in the air, baked again.

const Shapes := preload("res://game/shapes.gd")
const THICK := 0.105
const LEAST := 0.36
const MOST := 0.84

const kind := "pancake"
## Both sides by themselves: 0 raw, 1 just right, 2 burnt, the same scale as for pieces.
var sides := [0.0, 0.0]
## Which of them lies on the iron now.
var low := 0
var turns := 0
var flying := false
var on_plate := false
var radius := 0.12
## While it lies in the pan the scale shows the side below; on the plate the worse of both counts.
var done: float:
	get:
		if on_plate:
			return minf(sides[0], sides[1]) if minf(sides[0], sides[1]) < 0.65 else maxf(sides[0], sides[1])
		return sides[low]
var _paint: ShaderMaterial
var _cake: MeshInstance3D


func _init(random: RandomNumberGenerator) -> void:
	_paint = Shapes.shaded(preload("res://game/shaders/batter.gdshader"), {"seed": random.randf() * 40.0})
	_cake = _disc(random)
	add_child(_cake)
	pour(0.0)


## More batter: it spreads.
func pour(more: float) -> void:
	radius = minf(radius + more, MOST)
	_cake.scale = Vector3(radius, 1.0, radius)


func cook(more: float) -> void:
	if flying or on_plate:
		return
	sides[low] += more
	# What looks up dries from the heat below, but never browns.
	sides[1 - low] = maxf(sides[1 - low], minf(sides[low] * 0.30, 0.28))
	_show()


func turn_over() -> void:
	low = 1 - low
	turns += 1
	_show()


func _show() -> void:
	# The disc itself is turned round, so "below" stays the side that was poured onto the iron.
	_paint.set_shader_parameter("below", sides[0])
	_paint.set_shader_parameter("above", sides[1])
	_paint.set_shader_parameter("turned", minf(turns, 1.0))


## Radius one, a little uneven. UV: how near the rim, and 1 on the upper side.
func _disc(random: RandomNumberGenerator) -> MeshInstance3D:
	var turn := [random.randf() * TAU, random.randf() * TAU]
	var profile := [Vector2(0.0, 0.0), Vector2(0.35, 0.0), Vector2(0.70, 0.0), Vector2(0.90, 0.006), Vector2(0.97, 0.022), Vector2(1.0, THICK * 0.45), Vector2(0.985, THICK * 0.72),
		Vector2(0.93, THICK * 0.93), Vector2(0.80, THICK), Vector2(0.50, THICK * 1.02), Vector2(0.25, THICK * 1.03), Vector2(0.0, THICK * 1.03)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 64
	for i in profile.size():
		for j in around:
			var angle := TAU * j / around
			var wide := 1.0 + 0.028 * sin(angle * 3.0 + turn[0]) + 0.018 * sin(angle * 5.0 + turn[1])
			tool.set_uv(Vector2(profile[i].x, 1.0 if i > 5 else 0.0))
			tool.add_vertex(Vector3(cos(angle) * profile[i].x * wide, profile[i].y, sin(angle) * profile[i].x * wide))
	for i in profile.size() - 1:
		for j in around:
			var a := i * around + j
			var b := i * around + (j + 1) % around
			for index in [a, b, a + around, b, b + around, a + around]:
				tool.add_index(index)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = _paint
	return node
