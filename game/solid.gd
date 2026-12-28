extends RefCounted
## A closed shape made of triangles that can be cut in two by a plane. This is the promise of the game:
## a piece is always what is really left on that side of the knife, never a ready-made model.
## Corners go clockwise when seen from outside, as Godot expects.

const SKIN := 0
const FLESH := 1
const EPSILON := 1e-5

## Three corners per triangle, separately for the outside and for the cut faces.
var points: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
var normals: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]


## Adds a triangle and turns it so that it faces the same way as its normals.
func add(kind: int, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var front := (c - a).cross(b - a)
	if front.length_squared() < 1e-14:
		return
	if front.dot(na + nb + nc) > 0.0:
		points[kind].append_array([a, b, c])
		normals[kind].append_array([na, nb, nc])
	else:
		points[kind].append_array([a, c, b])
		normals[kind].append_array([na, nc, nb])


## Returns [the part in front of the plane, the part behind it]. An empty side means the plane missed.
func split(plane: Plane) -> Array:
	var sides := [get_script().new(), get_script().new()]
	var edge := PackedVector3Array()
	for kind in 2:
		var p := points[kind]
		var n := normals[kind]
		for t in range(0, p.size(), 3):
			var d := [plane.distance_to(p[t]), plane.distance_to(p[t + 1]), plane.distance_to(p[t + 2])]
			for i in 3:
				if absf(d[i]) < EPSILON:
					d[i] = 0.0
			if d[0] >= 0.0 and d[1] >= 0.0 and d[2] >= 0.0 or d[0] <= 0.0 and d[1] <= 0.0 and d[2] <= 0.0:
				var whole: RefCounted = sides[0] if d[0] + d[1] + d[2] > 0.0 else sides[1]
				whole.points[kind].append_array(p.slice(t, t + 3))
				whole.normals[kind].append_array(n.slice(t, t + 3))
				for i in 3:
					if d[i] == 0.0:
						edge.append(p[t + i])
				continue
			var spots := [PackedVector3Array(), PackedVector3Array()]
			var outs := [PackedVector3Array(), PackedVector3Array()]
			for i in 3:
				var j := (i + 1) % 3
				for side in 2:
					if d[i] == 0.0 or (d[i] > 0.0) == (side == 0):
						spots[side].append(p[t + i])
						outs[side].append(n[t + i])
				if d[i] == 0.0:
					edge.append(p[t + i])
				elif d[i] * d[j] < 0.0:
					var where: float = d[i] / (d[i] - d[j])
					var cut := p[t + i].lerp(p[t + j], where)
					var out := n[t + i].lerp(n[t + j], where).normalized()
					edge.append(cut)
					for side in 2:
						spots[side].append(cut)
						outs[side].append(out)
			for side in 2:
				for i in range(1, spots[side].size() - 1):
					for corner in [0, i, i + 1]:
						sides[side].points[kind].append(spots[side][corner])
						sides[side].normals[kind].append(outs[side][corner])
	if not sides[0].is_empty() and not sides[1].is_empty():
		_close(sides, edge, plane)
	return sides


## Closes both halves with the face that the knife has opened. Our shapes only curve outwards,
## so walking round the middle by angle gives the outline of the face.
func _close(sides: Array, edge: PackedVector3Array, plane: Plane) -> void:
	var middle := Vector3.ZERO
	for p in edge:
		middle += p
	middle /= edge.size()
	var u := plane.normal.cross(Vector3.UP if absf(plane.normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := plane.normal.cross(u)
	var ring := []
	for p in edge:
		ring.append([atan2((p - middle).dot(v), (p - middle).dot(u)), p])
	ring.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var outline := PackedVector3Array()
	for item in ring:
		if outline.is_empty() or outline[-1].distance_squared_to(item[1]) > 1e-9:
			outline.append(item[1])
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for side in 2:
			var out := plane.normal * (-1.0 if side == 0 else 1.0)
			sides[side].add(FLESH, middle, a, b, out, out, out)


func is_empty() -> bool:
	return points[SKIN].size() + points[FLESH].size() < 12


func volume() -> float:
	return _measure()[0]


func centre() -> Vector3:
	return _measure()[1]


func _measure() -> Array:
	var sum := 0.0
	var weighted := Vector3.ZERO
	for p in points:
		for t in range(0, p.size(), 3):
			var part := p[t].dot(p[t + 2].cross(p[t + 1])) / 6.0
			sum += part
			weighted += (p[t] + p[t + 1] + p[t + 2]) * part / 4.0
	return [sum, weighted / sum if sum > 1e-9 else Vector3.ZERO]


## The outermost points in many directions: enough for physics, light for the phone.
func hull(origin: Vector3, directions := 72) -> PackedVector3Array:
	var unique := {}
	for p in points:
		for spot in p:
			unique[spot] = true
	var all := PackedVector3Array(unique.keys())
	var found := {}
	for i in directions:
		var y := 1.0 - 2.0 * (i + 0.5) / directions
		var angle := i * 2.399963
		var way := Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y))
		var best := -INF
		var farthest := Vector3.ZERO
		for p in all:
			var reach := p.dot(way)
			if reach > best:
				best = reach
				farthest = p
		found[farthest - origin] = true
	return PackedVector3Array(found.keys())


## `fine` splits every triangle in four, for shapes that swell later.
func mesh(skin: Material, flesh: Material, fine := false) -> ArrayMesh:
	var result := ArrayMesh.new()
	for kind in 2:
		if points[kind].is_empty():
			continue
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _finer(points[kind]) if fine else points[kind]
		arrays[Mesh.ARRAY_NORMAL] = _finer(normals[kind]) if fine else normals[kind]
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		result.surface_set_material(result.get_surface_count() - 1, skin if kind == SKIN else flesh)
	return result


static func _finer(from: PackedVector3Array) -> PackedVector3Array:
	var to := PackedVector3Array()
	for t in range(0, from.size(), 3):
		var a := from[t]
		var b := from[t + 1]
		var c := from[t + 2]
		var ab := (a + b) / 2.0
		var bc := (b + c) / 2.0
		var ca := (c + a) / 2.0
		to.append_array([a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca])
	return to
