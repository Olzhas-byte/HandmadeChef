extends RigidBody3D
## One real piece of a vegetable. The body sits in the middle of the piece,
## while the mesh keeps the vegetable's own coordinates, so the pattern inside stays where it grew.

const Solid := preload("res://game/solid.gd")

const Produce := preload("res://game/produce.gd")

var kind: String
var solid: Solid
var body: MeshInstance3D
var hull: ConvexPolygonShape3D
var centre: Vector3
var corners: PackedVector3Array
var held := false
## How far it has cooked: 0 raw, 1 just right, 2 falling apart.
var done := 0.0
## Size compared with the piece on the board.
var size := 1.0
var _thick := -1.0
var flying := false
## Height of the soup around the piece, or -INF on the board.
var soup_level := -INF
var _probes: PackedVector3Array


## `place` is where the vegetable's own zero point stands in the world.
func shape(what: String, from: Solid, at: Transform3D) -> void:
	kind = what
	solid = from
	centre = solid.centre()
	corners = solid.hull(centre)
	transform = at * Transform3D(Basis.IDENTITY, centre)
	body = MeshInstance3D.new()
	var paints := Produce.paints(kind)
	body.mesh = solid.mesh(paints[0], paints[1])
	body.position = -centre
	add_child(body)
	hull = ConvexPolygonShape3D.new()
	hull.points = corners
	hull.margin = 0.01
	var collision := CollisionShape3D.new()
	collision.shape = hull
	add_child(collision)
	mass = maxf(solid.volume(), 0.002) * 10.0
	var rough := PhysicsMaterial.new()
	rough.friction = 0.8
	rough.bounce = 0.05
	physics_material_override = rough
	linear_damp = 0.6
	angular_damp = 2.2
	_probes = solid.hull(centre, 10)


## Everything shrinks a little on the way to the pot, all sides alike, so that a whole recipe fits in.
func shrink(to: float) -> void:
	var change := to / size
	size = to
	body.scale = Vector3.ONE * size
	body.position = -centre * size
	var small := PackedVector3Array()
	for p in corners:
		small.append(p * size)
	hull.points = small
	for i in _probes.size():
		_probes[i] *= change
	mass *= pow(change, 3)


## Where the vegetable's own zero point stands now.
func place() -> Transform3D:
	return transform * Transform3D(Basis.IDENTITY, -centre)


## The outline seen from above, as (x, z) points.
func footprint() -> PackedVector2Array:
	var flat := PackedVector2Array()
	for p in transform * corners:
		flat.append(Vector2(p.x, p.z))
	return Geometry2D.convex_hull(flat)


## The smallest size of the piece: how thick the cook has cut it.
func thickness() -> float:
	var least := INF
	for i in 60:
		var y := (i + 0.5) / 60.0
		var angle := i * 2.399963
		var way := Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y))
		var low := INF
		var high := -INF
		for p in corners:
			low = minf(low, p.dot(way))
			high = maxf(high, p.dot(way))
		least = minf(least, high - low)
	return least


func thick() -> float:
	if _thick < 0.0:
		_thick = thickness()
	return _thick


## Floats by itself: every probe under the surface is pushed up, so thin slices lie flat
## and heavy lumps sit deeper.
func _physics_process(_delta: float) -> void:
	if soup_level == -INF or flying:
		return
	var share := mass * 9.8 * 1.7 / _probes.size()
	for probe in _probes:
		var arm := global_basis * probe
		var depth := soup_level - (global_position.y + arm.y)
		if depth > 0.0:
			var speed := linear_velocity + angular_velocity.cross(arm)
			var push := share * clampf(depth / 0.09, 0.0, 1.0)
			apply_force(Vector3(-speed.x * 1.2, -speed.y * 5.0, -speed.z * 1.2) * mass / _probes.size() + Vector3.UP * push, arm)
