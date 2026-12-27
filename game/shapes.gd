extends RefCounted
## Soft, rounded meshes built in code. Everything in the kitchen is made from these,
## so the look stays consistent and needs no 3D editor.


static func paint(color: Color, roughness := 0.65) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	return material


static func shaded(shader: Shader, settings := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key in settings:
		material.set_shader_parameter(key, settings[key])
	return material


## A soft dark patch on the table under a thing. `size` is the full size, `core` the evenly dark part.
static func blob(size: Vector2, strength := 0.5, core := 0.45) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = shaded(preload("res://game/shaders/blob.gdshader"),
		{"tone": Color(0.30, 0.11, 0.04, strength), "core": Vector2(core, core)})
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## A box with rounded edges. `size` is the full outer size.
static func rounded_box(size: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var half := size / 2.0
	var r: float = min(radius, min(half.x, min(half.y, half.z)))
	var inner := half - Vector3.ONE * r
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for axis in 3:
		for side in [1.0, -1.0]:
			var normal := Vector3.ZERO
			normal[axis] = side
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := normal.cross(u)
			var us := _steps(absf(half.dot(u)), r)
			var vs := _steps(absf(half.dot(v.abs())), r)
			for a in us:
				for b in vs:
					var p: Vector3 = normal * half[axis] + u * a + v * b
					var core := p.clamp(-inner, inner)
					var direction := (p - core).normalized()
					tool.set_normal(direction)
					tool.add_vertex(core + direction * r)
			var row := vs.size()
			for i in us.size() - 1:
				for j in row - 1:
					var k := base + i * row + j
					for index in [k, k + 1, k + row, k + 1, k + row + 1, k + row]:
						tool.add_index(index)
			base += us.size() * row
	return _instance(tool, material)


static func _steps(half: float, r: float) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for t in [1.0, 0.75, 0.5, 0.25, 0.0]:
		result.append(-half + r - r * t)
	for t in [0.0, 0.25, 0.5, 0.75, 1.0]:
		result.append(half - r + r * t)
	return result


## Spins a profile of (radius, height) points around the Y axis.
## Go along the outside upwards; for a bowl continue over the rim and down the inside.
static func lathe(profile: PackedVector2Array, material: Material, segments := 48) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := profile.size()
	for i in segments:
		var angle := TAU * i / segments
		for j in count:
			var along := profile[mini(j + 1, count - 1)] - profile[maxi(j - 1, 0)]
			var n := Vector2(along.y, -along.x).normalized()
			tool.set_normal(Vector3(n.x * cos(angle), n.y, n.x * sin(angle)).normalized())
			tool.add_vertex(Vector3(profile[j].x * cos(angle), profile[j].y, profile[j].x * sin(angle)))
	for i in segments:
		var a := i * count
		var b := ((i + 1) % segments) * count
		for j in count - 1:
			for index in [a + j, b + j, a + j + 1, b + j, b + j + 1, a + j + 1]:
				tool.add_index(index)
	return _instance(tool, material)


## A smooth curve through a few (radius, height) points, ready for lathe().
static func smooth(points: Array[Vector2], per_segment := 8) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in points.size() - 1:
		var before := points[maxi(i - 1, 0)]
		var after := points[mini(i + 2, points.size() - 1)]
		for s in per_segment:
			var p := points[i].cubic_interpolate(points[i + 1], before, after, float(s) / per_segment)
			result.append(Vector2(maxf(p.x, 0.0), p.y))
	result.append(points[-1])
	return result


static func ball(radius: float, material: Material, stretch := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.scale = stretch
	return node


## A capsule from point `a` to point `b`: fingers, handles, sleeves.
static func limb(a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = a.distance_to(b) + radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = (a + b) / 2.0
	var direction := (b - a).normalized()
	if direction.dot(Vector3.UP) < -0.999:
		direction = Vector3.UP
	node.quaternion = Quaternion(Vector3.UP, direction)
	return node


static func _instance(tool: SurfaceTool, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	return node


## A flat pointed leaf from `a` to `b`, slightly cupped.
static func leaf(a: Vector3, b: Vector3, width: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	mesh.rings = 6
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	var along := b - a
	var side := along.cross(Vector3.UP if absf(along.normalized().y) < 0.95 else Vector3.RIGHT).normalized()
	node.transform = Transform3D(Basis(side * width * 2.0, side.cross(along).normalized() * width * 0.35, along), (a + b) / 2.0)
	return node


## A smooth round tube through the given points: pot handles, stems. Sizes may differ from point to point.
static func rope(through: Array[Vector3], radius: float, material: Material, end_radius := -1.0) -> MeshInstance3D:
	var path := PackedVector3Array()
	for i in through.size() - 1:
		for s in 6:
			path.append(through[i].cubic_interpolate(through[i + 1], through[maxi(i - 1, 0)], through[mini(i + 2, through.size() - 1)], s / 6.0))
	path.append(through[-1])
	var sides := 12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := Vector3.ZERO
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT)
		side = (side - along * side.dot(along)).normalized()
		var up := along.cross(side)
		var r := lerpf(radius, radius if end_radius < 0.0 else end_radius, float(i) / (path.size() - 1))
		for s in sides:
			var angle := TAU * s / sides
			var out := side * cos(angle) + up * sin(angle)
			tool.set_normal(out)
			tool.add_vertex(path[i] + out * r)
	for i in path.size() - 1:
		for s in sides:
			var a := i * sides + s
			var b := i * sides + (s + 1) % sides
			for index in [a, a + sides, b, b, a + sides, b + sides]:
				tool.add_index(index)
	return _instance(tool, material)


## Stacks rounded rectangles into one solid: boards, trays, stoves.
## Every ring is [half width, half depth, corner radius, height]. A first or last ring closes itself.
static func stack(rings: Array, material: Material, close_top := true) -> MeshInstance3D:
	var corner := 8
	var outlines := []
	for ring in rings:
		var points := PackedVector3Array()
		var r: float = minf(ring[2], minf(ring[0], ring[1]))
		for q in 4:
			var middle := Vector3((ring[0] - r) * (1.0 if q == 0 or q == 3 else -1.0), ring[3], (ring[1] - r) * (1.0 if q < 2 else -1.0))
			for s in corner + 1:
				var angle := PI / 2 * (q + float(s) / corner)
				points.append(middle + Vector3(cos(angle), 0, sin(angle)) * r)
		outlines.append(points)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count: int = outlines[0].size()
	for i in outlines.size() - 1:
		for s in count:
			var a: Vector3 = outlines[i][s]
			var b: Vector3 = outlines[i][(s + 1) % count]
			var c: Vector3 = outlines[i + 1][(s + 1) % count]
			var d: Vector3 = outlines[i + 1][s]
			for tri in [[a, b, c], [a, c, d]]:
				for p in tri:
					tool.set_smooth_group(0)
					tool.add_vertex(p)
	if close_top:
		var top: PackedVector3Array = outlines[-1]
		var middle := Vector3(0, rings[-1][3], 0)
		for s in count:
			for p in [middle, top[s], top[(s + 1) % count]]:
				tool.set_smooth_group(0)
				tool.add_vertex(p)
	tool.index()
	tool.generate_normals()
	return _instance(tool, material)


## A soft tube along Z from z0 to z1 whose radius is `size.call(z, angle)`: forearms and sleeves.
static func tube(z0: float, z1: float, size: Callable, material: Material, rows := 48, columns := 40) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spot := func(z: float, angle: float) -> Vector3:
		var r: float = size.call(z, angle)
		return Vector3(cos(angle) * r, sin(angle) * r, z)
	for i in rows + 1:
		var z := lerpf(z0, z1, float(i) / rows)
		for j in columns + 1:
			var angle := TAU * j / columns
			var e := 0.01
			var dz: Vector3 = spot.call(z + e, angle) - spot.call(z - e, angle)
			var da: Vector3 = spot.call(z, angle + e) - spot.call(z, angle - e)
			tool.set_normal(da.cross(dz).normalized())
			tool.set_uv(Vector2(float(j) / columns, z / 3.0))
			tool.add_vertex(spot.call(z, angle))
	for i in rows:
		for j in columns:
			var a := i * (columns + 1) + j
			for index in [a, a + columns + 1, a + 1, a + 1, a + columns + 1, a + columns + 2]:
				tool.add_index(index)
	return _instance(tool, material)


## Many copies of one mesh in a single draw: cabbage, herbs, cubes.
static func crowd(mesh: Mesh, places: Array[Transform3D], material: Material, colours: Array[Color] = []) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colours.is_empty()
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		if many.use_colors:
			many.set_instance_color(i, colours[i % colours.size()])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	return node
