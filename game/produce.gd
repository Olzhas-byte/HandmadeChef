extends RefCounted
## Vegetables as whole Solids, ready for the knife. Each lies along X from 0 (left end) to its length.
## An outline only curves outwards, so every piece cut from it does too.

const Solid := preload("res://game/solid.gd")

const KINDS := ["carrot", "beet", "potato", "onion", "tomato", "cucumber", "cabbage", "dough"]
const LENGTH := {"carrot": 2.5, "beet": 1.24, "potato": 1.62, "onion": 1.06, "tomato": 0.96, "cucumber": 2.35, "cabbage": 1.18, "dough": 2.5}
## Rolled dough is a slab with rounded edges: half its height and half its depth.
const SLAB := Vector2(0.15, 0.74)
const SEGMENTS := 40

static var _paints := {}
static var _whole := {}


static func radius(kind: String, x: float) -> float:
	var length: float = LENGTH[kind]
	x = clampf(x, 0.0, length)
	match kind:
		"carrot":
			var shoulder := clampf(1.0 - x / 0.24, 0.0, 1.0)
			var tip := clampf(1.0 - (length - x) / 0.34, 0.0, 1.0)
			return lerpf(0.36, 0.19, x / length) * (1.0 - 0.55 * (1.0 - sqrt(1.0 - shoulder * shoulder))) * sqrt(1.0 - tip * tip)
		"beet":
			return _egg(x / length, 0.60, 0.02)
		"potato":
			return _egg(x / length, 0.52, 0.05)
		"tomato":
			return _egg(x / length, 0.54, 0.04)
		"dough":
			return SLAB.x * _slab(x)
		"cabbage":
			return _egg(x / length, 0.60, 0.03)
		"cucumber":
			var from_end := clampf(1.0 - minf(x, length - x) / 0.42, 0.0, 1.0)
			return 0.285 * sqrt(1.0 - from_end * from_end)
		_:
			return _egg(x / length, 0.52, -0.06)


static func _slab(x: float) -> float:
	return pow(maxf(1.0 - pow(absf(x / LENGTH.dough * 2.0 - 1.0), 4.0), 0.0), 0.25)


## Half of how deep it is from front to back at this place.
static func depth(kind: String, x: float) -> float:
	return SLAB.y * _slab(x) if kind == "dough" else radius(kind, x)


## Height of its upper side over its middle line.
static func top(kind: String, x: float, z: float) -> float:
	var r := radius(kind, x)
	var t := minf(absf(z) / maxf(depth(kind, x), 0.001), 1.0)
	return r * (pow(1.0 - pow(t, 4.0), 0.25) if kind == "dough" else sqrt(1.0 - t * t))


## A stretched ball, slightly heavier towards one end.
static func _egg(t: float, r: float, lean: float) -> float:
	var u := t * 2.0 - 1.0
	return r * sqrt(maxf(1.0 - u * u, 0.0)) * (1.0 - lean * u)


static func widest(kind: String) -> float:
	var most := 0.0
	for i in 41:
		most = maxf(most, radius(kind, LENGTH[kind] * i / 40.0))
	return most


## Made once: the knife never changes a Solid, it makes two new ones.
static func whole(kind: String) -> Solid:
	if not _whole.has(kind):
		_whole[kind] = _grow(kind)
	return _whole[kind]


static func _grow(kind: String) -> Solid:
	var length: float = LENGTH[kind]
	var stops := PackedFloat32Array()
	var rows := 26
	for i in rows + 1:
		stops.append(length * (0.5 - 0.5 * cos(PI * i / rows)))
	var solid := Solid.new()
	# Patches of a few rows and columns: small enough for the knife to miss most of them.
	for row in range(0, rows, 2):
		for column in range(0, SEGMENTS, 5):
			var from: int = solid.points[Solid.SKIN].size()
			for i in range(column, column + 5):
				var a := TAU * i / SEGMENTS
				var b := TAU * ((i + 1) % SEGMENTS) / SEGMENTS
				for j in range(row, row + 2):
					var x0 := stops[j]
					var x1 := stops[j + 1]
					var p := [_at(kind, x0, a), _at(kind, x1, a), _at(kind, x1, b), _at(kind, x0, b)]
					var n := [_out(kind, x0, a), _out(kind, x1, a), _out(kind, x1, b), _out(kind, x0, b)]
					solid.add(Solid.SKIN, p[0], p[1], p[2], n[0], n[1], n[2])
					solid.add(Solid.SKIN, p[0], p[2], p[3], n[0], n[2], n[3])
				if row == 0 and radius(kind, 0.0) > 0.0:
					solid.add(Solid.SKIN, Vector3.ZERO, _at(kind, 0.0, a), _at(kind, 0.0, b), Vector3.LEFT, Vector3.LEFT, Vector3.LEFT)
			solid.patch(Solid.SKIN, from)
	return solid


## [outside, cut side]. One pair per kind is enough: the pattern depends on the place only.
static func paints(kind: String) -> Array:
	if not _paints.has(kind):
		var steps := PackedFloat32Array()
		for i in 17:
			steps.append(radius(kind, LENGTH[kind] * i / 16.0))
		var pair := []
		for shader in [preload("res://game/shaders/skin_side.gdshader"), preload("res://game/shaders/cut_side.gdshader")]:
			var material := ShaderMaterial.new()
			material.shader = shader
			material.set_shader_parameter("kind", KINDS.find(kind))
			material.set_shader_parameter("span", LENGTH[kind])
			material.set_shader_parameter("outline", steps)
			pair.append(material)
		_paints[kind] = pair
	return _paints[kind]


## 0 usual, 1 from the farm, 2 the best there is: the colour tells.
static func freshen(kind: String, grade: int) -> void:
	for paint in paints(kind):
		paint.set_shader_parameter("fresh", grade * 0.5)


static func _at(kind: String, x: float, angle: float) -> Vector3:
	if kind == "dough":
		var way := Vector2(cos(angle), sin(angle))
		way /= pow(pow(way.x, 4.0) + pow(way.y, 4.0), 0.25)
		return Vector3(x, way.x * SLAB.x * _slab(x), way.y * SLAB.y * _slab(x))
	var r := radius(kind, x)
	return Vector3(x, cos(angle) * r, sin(angle) * r)


static func _out(kind: String, x: float, angle: float) -> Vector3:
	if kind == "dough":
		var p := _at(kind, x, angle)
		var half: float = LENGTH.dough / 2.0
		return Vector3(pow((p.x - half) / half, 3.0) / half, pow(p.y / SLAB.x, 3.0) / SLAB.x, pow(p.z / SLAB.y, 3.0) / SLAB.y).normalized()
	var e := 0.004
	var before := maxf(x - e, 0.0)
	var after := minf(x + e, LENGTH[kind])
	var slope := (radius(kind, after) - radius(kind, before)) / (after - before)
	return Vector3(-slope, cos(angle), sin(angle)).normalized()
