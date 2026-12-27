extends RefCounted
## Soft, rounded meshes built in code. Everything in the kitchen is made from these,
## so the look stays consistent and needs no 3D editor.


static func paint(color: Color, roughness := 0.65) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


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
