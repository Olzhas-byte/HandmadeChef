extends RefCounted
## How a hand goes on into its sleeve. The models are a hand with a short straight forearm, and the sleeve comes from the elbow,
## so the wrist is bent until the forearm lies in the middle of the sleeve. The bending itself is done in skin.gdshader.

## From here to there along the forearm, seen from the wrist, the bend goes from nothing to all of it.
const SOFT := Vector2(-0.30, 0.26)
## Where the mouth of a sleeve is, seen from the wrist.
const MOUTH := 0.13

static var _known := {}


## {at: the middle of the wrist, along: the way of the forearm, half: half its width and height there}, in the space of the model.
static func measure(mesh: Mesh) -> Dictionary:
	if _known.has(mesh):
		return _known[mesh]
	var all: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var end := mesh.get_aabb().end.z
	var at := _middle(all, end * 0.63).get_center()
	var along := (_middle(all, end * 0.63 + 0.35).get_center() - at).normalized()
	var up := (Vector3.UP - along * along.y).normalized()
	var across := up.cross(along)
	var half := Vector2.ZERO
	for p in all:
		var q := p - at
		if absf(q.dot(along) - 0.2) < 0.10:
			half = half.max(Vector2(absf(q.dot(across)), absf(q.dot(up))))
	_known[mesh] = {"at": at, "along": along, "half": half}
	return _known[mesh]


static func _middle(all: PackedVector3Array, z: float) -> AABB:
	var box := AABB()
	var some := false
	for p in all:
		if absf(p.z - z) < 0.07:
			box = box.expand(p) if some else AABB(p, Vector3.ZERO)
			some = true
	return box


## Bends the wrist of this hand towards the elbow. `place`: from the model to the space in which the elbow is given.
## Returns the place of the sleeve there: its zero is the wrist, +Z the way to the elbow, Y the back of the hand.
static func bend(hand: MeshInstance3D, paint: ShaderMaterial, place: Transform3D, elbow: Vector3) -> Transform3D:
	var wrist := measure(hand.mesh)
	var from: Vector3 = place * wrist.at
	var way: Vector3 = (place.basis.inverse() * (elbow - from)).normalized()
	var axis: Vector3 = wrist.along.cross(way)
	var angle := atan2(axis.length(), wrist.along.dot(way))
	axis = axis.normalized() if axis.length() > 0.0001 else Vector3.RIGHT
	paint.set_shader_parameter("wrist", wrist.at)
	paint.set_shader_parameter("along", wrist.along)
	paint.set_shader_parameter("bend", Vector4(axis.x, axis.y, axis.z, angle))
	hand.set_meta("bend", [axis, angle])
	var up: Vector3 = (Vector3.UP - wrist.along * wrist.along.y).normalized().rotated(axis, angle)
	var z := (elbow - from).normalized()
	var y := place.basis * up
	y = (y - z * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), from)


## The same as the shader does, for the checks: where a corner of the model has got to.
static func bent(hand: MeshInstance3D, p: Vector3) -> Vector3:
	if not hand.has_meta("bend"):
		return p
	var wrist := measure(hand.mesh)
	var q: Vector3 = p - wrist.at
	var much := smoothstep(SOFT.x, SOFT.y, q.dot(wrist.along))
	return wrist.at + q.rotated(hand.get_meta("bend")[0], hand.get_meta("bend")[1] * much)


## Radius of an ellipse at this angle: a wrist is wider than high.
static func oval(half: Vector2, angle: float) -> float:
	return half.x * half.y / Vector2(half.y * cos(angle), half.x * sin(angle)).length()
