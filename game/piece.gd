extends RigidBody3D
## One real piece of a vegetable. The body sits in the middle of the piece,
## while the mesh keeps the vegetable's own coordinates, so the pattern inside stays where it grew.

const Solid := preload("res://game/solid.gd")

const Produce := preload("res://game/produce.gd")

const FASTEST := 2.6
## A layer of egg bigger than this has not been torn yet.
const WHOLE_LAYER := 0.10

var kind: String
var solid: Solid
var body: MeshInstance3D
var hull: ConvexPolygonShape3D
var centre: Vector3
var volume := 0.0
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
## Middle and radius of the pot or bowl, as x, z, r.
var vessel := Vector3.ZERO
## The level is a hard floor (a pan, a plate) and not something to float in.
var firm := false
## Walls that lean outwards: height and radius of the foot, height of the rim. Zero for a straight pot.
var basin := Vector3.ZERO
var _reach := 0.0
var _probes: PackedVector3Array
var _footprint: PackedVector2Array
var _footprint_at: Transform3D
var _crust: Array[ShaderMaterial] = []
## How far it was fried when its body last took the shape of the picture.
var _swollen := 0.0
## Paints of its own while the knife is in it.
var _open: Array[ShaderMaterial] = []


## `place` is where the vegetable's own zero point stands in the world.
func shape(what: String, from: Solid, at: Transform3D) -> void:
	kind = what
	solid = from
	centre = solid.centre()
	volume = solid.volume()
	corners = solid.hull(centre)
	transform = at * Transform3D(Basis.IDENTITY, centre)
	body = MeshInstance3D.new()
	var paints := Produce.paints(kind)
	body.mesh = solid.mesh(paints[0], paints[1])
	if kind in Produce.MADE:
		_own_crust(paints)
	body.position = -centre
	add_child(body)
	hull = ConvexPolygonShape3D.new()
	hull.points = corners
	hull.margin = 0.01
	var collision := CollisionShape3D.new()
	collision.shape = hull
	add_child(collision)
	mass = maxf(volume, 0.002) * 10.0
	var rough := PhysicsMaterial.new()
	rough.friction = 0.8
	rough.bounce = 0.05
	physics_material_override = rough
	linear_damp = 0.6
	angular_damp = 2.2
	_probes = solid.hull(centre, 8)


## Everything shrinks a little on the way to the pot, all sides alike, so that a whole recipe fits in.
func shrink(to: float) -> void:
	var change := to / size
	size = to
	body.scale = Vector3.ONE * size
	body.position = -centre * size
	var small := PackedVector3Array()
	for p in solid.hull(centre, 18):
		small.append(p * size)
	hull.points = small
	_reach = 0.0
	for p in small:
		_reach = maxf(_reach, p.length())
	_reach *= 0.97
	for i in _probes.size():
		_probes[i] *= change
	mass *= pow(change, 3)
	if kind == "dough" and done > 0.0:
		_swell()


## Every bit of dough browns and swells by itself, so it needs paints of its own.
func _own_crust(paints: Array) -> void:
	body.mesh = solid.mesh(paints[0], paints[1], true)
	_crust = []
	var ball := pow(solid.volume() * 0.75 / PI, 1.0 / 3.0) * 1.16
	for i in body.mesh.get_surface_count():
		var paint: ShaderMaterial = body.mesh.surface_get_material(i).duplicate()
		paint.set_shader_parameter("centre", centre)
		# Torn egg curls up into soft lumps; a whole layer stays flat.
		paint.set_shader_parameter("ball", ball if kind == "dough" or solid.volume() < WHOLE_LAYER else 0.0)
		paint.set_shader_parameter("puff", 0.80 if kind == "dough" else 0.42)
		body.set_surface_override_material(i, paint)
		_crust.append(paint)


func cook(more: float) -> void:
	done += more
	for paint in _crust:
		paint.set_shader_parameter("fry", done)
	if kind == "dough" and not flying and absf(done - _swollen) > 0.06 and _swollen < 0.8:
		_swollen = done
		_swell()


## The body swells together with the picture of it, by the formula of produce.gdshaderinc, or neighbours would grow into each other.
func _swell() -> void:
	var much := smoothstep(0.05, 0.75, done) * 0.80
	var ball := pow(solid.volume() * 0.75 / PI, 1.0 / 3.0) * 1.16
	var points := PackedVector3Array()
	for p in solid.hull(centre, 18):
		points.append(p * lerpf(1.0, ball / maxf(p.length(), 0.001), much) * size)
	hull.points = points


func dust(sugar: float) -> void:
	for paint in _crust:
		paint.set_shader_parameter("sugar", sugar)


## The knife is on its way through. `blade` is its upright plane and `edge` the height of its edge in the world.
func open(blade: Plane, edge: float, dent: float) -> void:
	if _open.is_empty():
		for i in body.mesh.get_surface_count():
			var paint: ShaderMaterial = _crust[i] if _crust.size() else body.mesh.surface_get_material(i).duplicate()
			body.set_surface_override_material(i, paint)
			_open.append(paint)
	var at := place()
	var here := at.affine_inverse() * blade
	for paint in _open:
		paint.set_shader_parameter("knife", Vector4(here.normal.x, here.normal.y, here.normal.z, here.d))
		paint.set_shader_parameter("sky_way", at.basis.inverse() * Vector3.UP)
		paint.set_shader_parameter("edge", edge - at.origin.y)
		paint.set_shader_parameter("dent", dent)


## The knife went away without cutting.
func shut() -> void:
	for paint in _open:
		paint.set_shader_parameter("edge", 1000.0)
		paint.set_shader_parameter("dent", 0.0)


## Soft food trembles for a moment after the cut.
func tremble() -> void:
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if flying or size != 1.0:
			return
		var wave := sin(t * 19.0) * (1.0 - t) * 0.05
		body.scale = Vector3(1.0 + wave, 1.0 - wave, 1.0 + wave)
		body.position = -centre * body.scale, 0.0, 1.0, 0.45)


## Which way its widest cut face looks, in its own space. Zero when nothing of it was cut.
func face() -> Vector3:
	var p: PackedVector3Array = solid.points[Solid.FLESH]
	var n: PackedVector3Array = solid.normals[Solid.FLESH]
	var sums := {}
	for t in range(0, p.size(), 3):
		var key := (n[t] * 20.0).round()
		sums[key] = sums.get(key, 0.0) + (p[t + 1] - p[t]).cross(p[t + 2] - p[t]).length()
	var best := Vector3.ZERO
	var most := 0.0
	for key: Vector3 in sums:
		if sums[key] > most:
			most = sums[key]
			best = key
	return best.normalized()


## Where the vegetable's own zero point stands now.
func place() -> Transform3D:
	return transform * Transform3D(Basis.IDENTITY, -centre)


## The outline seen from above, as (x, z) points.
func footprint() -> PackedVector2Array:
	if _footprint.size() and _footprint_at == transform:
		return _footprint
	var flat := PackedVector2Array()
	for p in transform * corners:
		flat.append(Vector2(p.x, p.z))
	_footprint = Geometry2D.convex_hull(flat)
	_footprint_at = transform
	return _footprint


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


func known() -> bool:
	return _thick >= 0.0


func thick() -> float:
	if _thick < 0.0:
		# Dough is rolled evenly, so there the size of the piece counts.
		# A layer of egg cooks as fast wherever it was torn.
		_thick = 0.30 if kind == "omelet" else thickness() if kind != "dough" else pow(solid.volume(), 1.0 / 3.0) * 0.7
	return _thick


## Floats by itself: every probe under the surface is pushed up, so thin slices lie flat and heavy
## lumps sit deeper. The round side of the pot is a formula as well: real walls cost a phone too much.
func _physics_process(_delta: float) -> void:
	if soup_level == -INF or flying:
		return
	var count := _probes.size()
	var share := mass * 9.8 * 1.7 / count
	var up := 0.0
	var turn := Vector3.ZERO
	# Soup is thick: however fast the finger goes, nothing races through it.
	var flat_speed := Vector2(linear_velocity.x, linear_velocity.z).limit_length(FASTEST)
	var speed := Vector3(flat_speed.x, linear_velocity.y, flat_speed.y)
	linear_velocity = speed
	angular_velocity = angular_velocity.limit_length(FASTEST * 2.0)
	var turning := angular_velocity
	var frame := global_basis
	var depth_here := soup_level - global_position.y
	for probe in _probes:
		var arm := frame * probe
		var depth := depth_here - arm.y
		if depth > 0.0:
			var push := share * (minf(depth / 0.09, 1.0) if not firm else minf(depth / 0.04, 7.0)) - (speed.y + turning.cross(arm).y) * (12.0 if firm else 5.0) * mass / count
			up += push
			turn += arm.cross(Vector3(0, push, 0))
	var force := Vector3(-speed.x * 1.2 * mass, up, -speed.z * 1.2 * mass)
	var out := Vector3(global_position.x - vessel.x, 0, global_position.z - vessel.y)
	var away := out.length()
	out = out / away if away > 0.001 else Vector3.RIGHT
	# How far from the middle its farthest corner is, the way it lies now.
	var farthest := 0.0
	var middle := Vector2(global_position.x - vessel.x, global_position.z - vessel.y)
	for corner in hull.points:
		var arm := frame * corner
		farthest = maxf(farthest, (middle + Vector2(arm.x, arm.z)).length())
	var wall := vessel.z
	if basin != Vector3.ZERO:
		var rise := clampf((global_position.y - _reach * 0.4 - basin.x) / (basin.z - basin.x), 0.0, 1.0)
		wall = lerpf(basin.y, vessel.z, sqrt(rise))
	var over := farthest - wall
	if over > 0.0:
		var outwards := speed.dot(out)
		if outwards > 0.0:
			linear_velocity = speed - out * outwards
		force -= out * mass * minf(over, 0.3) * 130.0
		# A push from the spoon or from the neighbours never gets a piece through the wall.
		if over > 0.01:
			global_position -= out * (over - 0.01)
	apply_central_force(force)
	apply_torque(turn)
