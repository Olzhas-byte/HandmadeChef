extends Node3D
## What the knife leaves behind: crumbs, drops and seeds that fly off, and juice that stays on the board.
## Everything lives in two crowds of fixed size, so a hundred cuts cost the phone as much as one.

const Shapes := preload("res://game/shapes.gd")
const Kitchen := preload("res://game/kitchen.gd")

const MOST_BITS := 200
const MOST_STAINS := 44
const NOWHERE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0, -5, 0))

var top := 0.22
var _bits: MultiMesh
var _stains: MultiMesh
var _next_bit := 0
var _next_stain := 0
## index -> [place, speed, size, colour if it bursts into juice]
var _flying := {}
## index -> [place, turn, size, age]
var _spreading := {}
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	var grain := SphereMesh.new()
	grain.radius = 0.5
	grain.height = 1.0
	grain.radial_segments = 7
	grain.rings = 3
	var paint := Shapes.paint(Color.WHITE, 0.22)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	_bits = _crowd(grain, paint, MOST_BITS, true)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	_stains = _crowd(sheet, Shapes.shaded(preload("res://game/shaders/wet.gdshader")), MOST_STAINS, false)
	wipe()


func _crowd(mesh: Mesh, paint: Material, count: int, shadow: bool) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-3, -0.2, -2), Vector3(6, 3, 5))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return many


func wipe() -> void:
	_flying.clear()
	_spreading.clear()
	for i in MOST_BITS:
		_bits.set_instance_transform(i, NOWHERE)
	for i in MOST_STAINS:
		_stains.set_instance_transform(i, NOWHERE)


## Crumbs go into the pot with the pieces, the juice stays.
func sweep() -> void:
	_flying.clear()
	for i in MOST_BITS:
		_bits.set_instance_transform(i, NOWHERE)


## `from` and `to` are the ends of the cut, `share` tells how much of the usual comes off.
func splash(feel: Dictionary, from: Vector3, to: Vector3, height: float, share := 1.0) -> void:
	for sort in ["bits", "drops", "seeds"]:
		for i in roundi(feel[sort] * share * _random.randf_range(0.6, 1.3)):
			var at := from.lerp(to, _random.randf_range(0.15, 0.85))
			at.y = lerpf(top + 0.05, top + height, _random.randf())
			var speed := Vector3(_random.randf_range(-1.0, 1.0), _random.randf_range(0.5, 1.7), _random.randf_range(-0.6, 0.6))
			var size := Vector3.ONE * _random.randf_range(0.014, 0.030)
			var tone: Color = feel.bit
			match sort:
				"bits":
					size = Vector3(_random.randf_range(0.016, 0.045), _random.randf_range(0.010, 0.020), _random.randf_range(0.014, 0.030))
				"seeds":
					size = Vector3(0.034, 0.016, 0.024)
					tone = Color("efd58c") if feel.voice == "soft" else Color("eeeccb")
					speed *= 0.6
			var tint := tone.lightened(_random.randf_range(0.0, 0.18))
			_bits.set_instance_color(_next_bit, tint)
			_flying[_next_bit] = [at, speed, size, feel.stain if sort == "drops" else Color(0, 0, 0, 0)]
			_next_bit = (_next_bit + 1) % MOST_BITS


## Juice under the cut. The first cuts wet the board, later ones make the patch richer.
func stain(feel: Dictionary, at: Vector3, share := 1.0) -> void:
	if feel.stain.a <= 0.0:
		return
	_wet(at + Vector3(_random.randf_range(-0.10, 0.10), 0, _random.randf_range(-0.16, 0.16)), feel.wide * _random.randf_range(0.7, 1.25) * share, feel.stain)


func _wet(at: Vector3, size: float, tone: Color) -> void:
	var half := Kitchen.BOARD_SIZE / 2.0
	at.x = clampf(at.x, Kitchen.BOARD_AT.x - half.x + size / 2.0, Kitchen.BOARD_AT.x + half.x - size / 2.0)
	at.z = clampf(at.z, Kitchen.BOARD_AT.z - half.z + size / 2.0, Kitchen.BOARD_AT.z + half.z - size / 2.0)
	at.y = top + 0.003 + _next_stain * 0.00006
	_stains.set_instance_color(_next_stain, tone)
	_stains.set_instance_custom_data(_next_stain, Color(_random.randf() * TAU, 0, 0, 0))
	_spreading[_next_stain] = [at, _random.randf() * TAU, size, 0.0]
	_next_stain = (_next_stain + 1) % MOST_STAINS


func _process(delta: float) -> void:
	for i: int in _flying.keys():
		var bit: Array = _flying[i]
		bit[1].y -= 9.0 * delta
		bit[0] += bit[1] * delta
		var spot: Vector3 = bit[0]
		var ground := top if absf(spot.x - Kitchen.BOARD_AT.x) < Kitchen.BOARD_SIZE.x / 2 and absf(spot.z - Kitchen.BOARD_AT.z) < Kitchen.BOARD_SIZE.z / 2 else 0.0
		var landed: bool = spot.y <= ground + bit[2].y / 2
		if landed:
			spot.y = ground + bit[2].y / 2
			_flying.erase(i)
			if bit[3].a > 0.0:
				_bits.set_instance_transform(i, NOWHERE)
				if ground > 0.0:
					_wet(spot, _random.randf_range(0.05, 0.13), bit[3])
				continue
		_bits.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 2.4).scaled_local(bit[2]), spot))
	for i: int in _spreading.keys():
		var patch: Array = _spreading[i]
		patch[3] += delta
		var grown := 1.0 - pow(1.0 - minf(patch[3] / 0.7, 1.0), 3.0)
		_stains.set_instance_transform(i, Transform3D(Basis(Vector3.UP, patch[1]).scaled_local(Vector3(patch[2], 1, patch[2] * 0.82) * lerpf(0.35, 1.0, grown)), patch[0]))
		if patch[3] >= 0.7:
			_spreading.erase(i)
