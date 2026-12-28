extends RefCounted
## Vegetables as whole Solids, ready for the knife. Each lies along X from 0 (left end) to its length.
## An outline only curves outwards, so every piece cut from it does too.

const Solid := preload("res://game/solid.gd")

const KINDS := ["carrot", "beet", "potato", "onion", "tomato", "cucumber", "cabbage", "dough", "scallion", "strawberry", "banana", "naruto", "boiled", "omelet"]
## What only cooking makes: nobody lays it whole on the board.
const MADE := ["dough", "omelet"]
const LENGTH := {"carrot": 2.5, "beet": 1.24, "potato": 1.62, "onion": 1.06, "tomato": 0.96, "cucumber": 2.35, "cabbage": 1.18, "dough": 2.5, "scallion": 2.6, "strawberry": 1.02, "banana": 2.1, "naruto": 1.7, "boiled": 1.16, "omelet": 1.56}
## Rolled dough is a slab with rounded edges, and so is a layer of egg in the pan: half its height, half its depth, and how square its outline is.
const SLABS := {"dough": Vector3(0.15, 0.74, 4.0), "omelet": Vector3(0.055, 0.78, 2.2)}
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
		"dough", "omelet":
			return SLABS[kind].x * _slab(kind, x)
		"scallion": # white and a little thicker at the root, cut off straight at the green end
			var root := clampf(1.0 - x / 0.16, 0.0, 1.0)
			var end := clampf(1.0 - (length - x) / 0.05, 0.0, 1.0)
			return lerpf(0.185, 0.155, x / length) * sqrt(1.0 - root * root * 0.75) * sqrt(1.0 - end * end * 0.25)
		"strawberry":
			if x < 0.30:
				return 0.43 * sqrt(1.0 - 0.72 * pow(1.0 - x / 0.30, 2.0))
			return 0.43 * pow(1.0 - pow((x - 0.30) / (length - 0.30), 1.8), 0.72)
		"banana":
			var tip := clampf(1.0 - minf(x, length - x) / 0.46, 0.0, 1.0)
			return 0.26 * sqrt(1.0 - tip * tip)
		"naruto": # a roll with softly rounded rims
			var rim := clampf(1.0 - minf(x, length - x) / 0.07, 0.0, 1.0)
			return 0.36 - 0.07 * (1.0 - sqrt(1.0 - rim * rim))
		"boiled":
			return _egg(x / length, 0.44, 0.10)
		"cabbage":
			return _egg(x / length, 0.60, 0.03)
		"cucumber":
			var from_end := clampf(1.0 - minf(x, length - x) / 0.42, 0.0, 1.0)
			return 0.285 * sqrt(1.0 - from_end * from_end)
		_:
			return _egg(x / length, 0.52, -0.06)


static func _slab(kind: String, x: float) -> float:
	var square: float = SLABS[kind].z
	return pow(maxf(1.0 - pow(absf(x / LENGTH[kind] * 2.0 - 1.0), square), 0.0), 1.0 / square)


## Half of how deep it is from front to back at this place.
static func depth(kind: String, x: float) -> float:
	return SLABS[kind].y * _slab(kind, x) if SLABS.has(kind) else radius(kind, x)


## Height of its upper side over its middle line.
static func top(kind: String, x: float, z: float) -> float:
	var r := radius(kind, x)
	var t := minf(absf(z) / maxf(depth(kind, x), 0.001), 1.0)
	return r * (pow(1.0 - pow(t, 4.0), 0.25) if SLABS.has(kind) else sqrt(1.0 - t * t))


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
				if row == rows - 2 and radius(kind, length) > 0.01:
					solid.add(Solid.SKIN, Vector3(length, 0, 0), _at(kind, length, a), _at(kind, length, b), Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT)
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
	if SLABS.has(kind):
		var way := Vector2(cos(angle), sin(angle))
		way /= pow(pow(way.x, 4.0) + pow(way.y, 4.0), 0.25)
		return Vector3(x, way.x * radius(kind, x), way.y * depth(kind, x))
	var r := radius(kind, x)
	return Vector3(x, cos(angle) * r, sin(angle) * r)


static func _out(kind: String, x: float, angle: float) -> Vector3:
	if SLABS.has(kind):
		var p := _at(kind, x, angle)
		var half: float = LENGTH[kind] / 2.0
		var slab: Vector3 = SLABS[kind]
		var along := (p.x - half) / half
		return Vector3(signf(along) * pow(absf(along), slab.z - 1.0) / half, pow(p.y / slab.x, 3.0) / slab.x, pow(p.z / slab.y, 3.0) / slab.y).normalized()
	var e := 0.004
	var before := maxf(x - e, 0.0)
	var after := minf(x + e, LENGTH[kind])
	var slope := (radius(kind, after) - radius(kind, before)) / (after - before)
	return Vector3(-slope, cos(angle), sin(angle)).normalized()
