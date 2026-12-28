extends Node3D
## Noodles for ramen: a dry nest thrown into the pot that loosens, softens and at last swells. Also what spaghetti is wound of.

const Shapes := preload("res://game/shapes.gd")

const kind := "noodles"
var done := 0.0
var _paint: StandardMaterial3D
var _strands := []


func _init(random: RandomNumberGenerator) -> void:
	_paint = strand_paint()
	_strands = wind(self, random, _paint, [Color("e2b75c"), Color("eac878"), Color("d6a548")], 0.031, 20, func(t: float) -> Vector2: return Vector2(lerpf(0.84, 0.22, t), 0.02 + 0.10 * sqrt(t)), 0.16)
	_show()


func cook(more: float) -> void:
	done += more
	_show()


func _show() -> void:
	# Dry it is tight and high, then it lies down and spreads.
	var soft := smoothstep(0.0, 0.7, done)
	for strand: Node3D in _strands:
		strand.scale = Vector3(lerpf(0.66, 1.0, soft), lerpf(1.8, 1.0, soft), lerpf(0.66, 1.0, soft))
	_paint.albedo_color = Color("ffffff").lerp(Color("fff3d8"), soft).lerp(Color("e9e2d4"), smoothstep(1.4, 2.1, done))


static func strand_paint() -> StandardMaterial3D:
	var paint := Shapes.paint(Color.WHITE, 0.32)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


## Three strands are wound by hand, the rest are their copies. `lay` says for 0 to 1 how wide a loop is and how high it lies.
static func wind(into: Node3D, random: RandomNumberGenerator, paint: Material, tones: Array[Color], thick: float, many: int, lay: Callable, curl := 0.0) -> Array:
	var strands := []
	for kind_of in 3:
		var line: Array[Vector3] = []
		var steps := 17 if curl == 0.0 else 41
		for i in steps:
			var angle := i / float(steps - 1) * TAU * 1.25
			var out := 1.0 + 0.10 * sin(angle * 2.0 + kind_of * 2.1) + 0.05 * sin(angle * 5.0 + kind_of) + curl * 0.32 * sin(angle * 15.0 + kind_of)
			line.append(Vector3(cos(angle) * out, 0.10 * sin(angle * 3.0 + kind_of * 1.7) + curl * 0.35 * cos(angle * 15.0 + kind_of * 2.0), sin(angle) * out))
		var strand := Shapes.rope(line, thick, paint, -1.0, 6 if curl == 0.0 else 3, 12 if curl == 0.0 else 8).mesh
		var places: Array[Transform3D] = []
		for i in many:
			var t := (i + kind_of / 3.0) / float(many)
			var at: Vector2 = lay.call(t)
			var turn := Basis.from_euler(Vector3(random.randf_range(-0.13, 0.13), random.randf() * TAU, random.randf_range(-0.13, 0.13)))
			places.append(Transform3D(turn.scaled_local(Vector3(at.x, 0.62, at.x)), Vector3(random.randf_range(-0.06, 0.06), at.y, random.randf_range(-0.06, 0.06))))
		into.add_child(Shapes.crowd(strand, places, paint, tones))
		strands.append(into.get_child(-1))
	return strands
