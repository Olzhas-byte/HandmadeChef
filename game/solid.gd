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
## Neighbouring triangles go together in patches, so that the knife looks only at those it passes through
## and moves the rest whole. A patch: [kind, first corner, corners, middle, radius, volume, volume times centre].
var patches: Array[Array] = []
## The outermost point in each of WAYS directions. A half inherits them from the whole.
var _outer := PackedVector3Array()

const WAYS := 72
static var _ways := _spread(WAYS)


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


## Ends a patch: everything of this kind that was added after the last one.
func patch(kind: int, from: int) -> void:
	var p := points[kind]
	if p.size() == from:
		return
	var low := p[from]
	var high := low
	for i in range(from, p.size()):
		low = low.min(p[i])
		high = high.max(p[i])
	var much := _weigh(kind, from)
	patches.append([kind, from, p.size() - from, (low + high) / 2.0, (high - low).length() / 2.0, much[0], much[1]])


## Volume between these triangles and the zero point, and the same times its centre.
func _weigh(kind: int, from: int) -> Array:
	var p := points[kind]
	var sum := 0.0
	var weighted := Vector3.ZERO
	for t in range(from, p.size(), 3):
		var a := p[t]
		var b := p[t + 1]
		var c := p[t + 2]
		var part := a.dot(c.cross(b)) / 6.0
		sum += part
		weighted += (a + b + c) * part / 4.0
	return [sum, weighted]


## Returns [the part in front of the plane, the part behind it]. An empty side means the plane missed.
func split(plane: Plane) -> Array:
	var sides := [get_script().new(), get_script().new()]
	var edge := PackedVector3Array()
	for one in patches:
		var kind: int = one[0]
		var first: int = one[1]
		var last: int = first + one[2]
		var away := plane.distance_to(one[3])
		if absf(away) > one[4] + EPSILON * 2.0:
			var whole: RefCounted = sides[0] if away > 0.0 else sides[1]
			whole.patches.append([kind, whole.points[kind].size(), one[2], one[3], one[4], one[5], one[6]])
			whole.points[kind].append_array(points[kind].slice(first, last))
			whole.normals[kind].append_array(normals[kind].slice(first, last))
			continue
		var starts := [sides[0].points[kind].size(), sides[1].points[kind].size()]
		_split_patch(sides, edge, plane, kind, first, last)
		# Only the lighter half is weighed, the other one is what remains.
		var counts := [sides[0].points[kind].size() - starts[0], sides[1].points[kind].size() - starts[1]]
		var small := 0 if counts[0] < counts[1] else 1
		var much: Array = sides[small]._weigh(kind, starts[small])
		for side in 2:
			if counts[side]:
				sides[side].patches.append([kind, starts[side], counts[side], one[3], one[4], much[0] if side == small else one[5] - much[0], much[1] if side == small else one[6] - much[1]])
	if not sides[0].is_empty() and not sides[1].is_empty():
		_close(sides, edge, plane)
	return sides


func _split_patch(sides: Array, edge: PackedVector3Array, plane: Plane, kind: int, first: int, last: int) -> void:
	var p := points[kind].slice(first, last)
	var n := normals[kind].slice(first, last)
	# All distances to the plane at once: they come out as the heights.
	var up := plane.normal
	var heights := Transform3D(Vector3(0, up.x, 0), Vector3(0, up.y, 0), Vector3(0, up.z, 0), Vector3(0, -plane.d, 0)) * p
	var spots := [sides[0].points[kind], sides[1].points[kind]]
	var outs := [sides[0].normals[kind], sides[1].normals[kind]]
	# Triangles that stay whole wait here until the side changes: [side, first corner].
	var run := -1
	var since := 0
	for t in range(0, p.size(), 3):
		var a := heights[t].y
		var b := heights[t + 1].y
		var c := heights[t + 2].y
		var low := minf(minf(a, b), c)
		var high := maxf(maxf(a, b), c)
		var side := 0 if low >= -EPSILON and high >= EPSILON else 1 if high <= EPSILON else -1
		if side != run:
			if run >= 0:
				spots[run].append_array(p.slice(since, t))
				outs[run].append_array(n.slice(since, t))
			run = side
			since = t
		if side >= 0:
			if absf(a) < EPSILON:
				edge.append(p[t])
			if absf(b) < EPSILON:
				edge.append(p[t + 1])
			if absf(c) < EPSILON:
				edge.append(p[t + 2])
			continue
		# One corner lies alone on its side of the knife; another one may lie on the plane itself.
		var alone := 0
		if absf(a) < EPSILON:
			alone = 1
		elif absf(b) < EPSILON:
			alone = 2
		elif absf(c) < EPSILON:
			alone = 0
		elif (a > 0.0) == (c > 0.0):
			alone = 1
		elif (a > 0.0) == (b > 0.0):
			alone = 2
		var i := t + alone
		var j := t + (alone + 1) % 3
		var k := t + (alone + 2) % 3
		var hi := heights[i].y
		var hj := heights[j].y
		var hk := heights[k].y
		var here := 0 if hi > 0.0 else 1
		var there := 1 - here
		var to_j := hi / (hi - hj)
		var pj := p[i].lerp(p[j], to_j)
		var nj := n[i].lerp(n[j], to_j).normalized()
		edge.append(pj)
		if absf(hk) < EPSILON:
			edge.append(p[k])
			spots[here].append_array([p[i], pj, p[k]])
			outs[here].append_array([n[i], nj, n[k]])
			spots[there].append_array([pj, p[j], p[k]])
			outs[there].append_array([nj, n[j], n[k]])
			continue
		var to_k := hi / (hi - hk)
		var pk := p[i].lerp(p[k], to_k)
		var nk := n[i].lerp(n[k], to_k).normalized()
		edge.append(pk)
		spots[here].append_array([p[i], pj, pk])
		outs[here].append_array([n[i], nj, nk])
		spots[there].append_array([pj, p[j], p[k], pj, p[k], pk])
		outs[there].append_array([nj, n[j], n[k], nj, n[k], nk])
	if run >= 0:
		spots[run].append_array(p.slice(since))
		outs[run].append_array(n.slice(since))
	for side in 2:
		sides[side].points[kind] = spots[side]
		sides[side].normals[kind] = outs[side]


## Closes both halves with the face that the knife has opened. Our shapes only curve outwards,
## so walking round the middle by angle gives the outline of the face.
func _close(sides: Array, edge: PackedVector3Array, plane: Plane) -> void:
	var middle := Vector3.ZERO
	for p in edge:
		middle += p
	middle /= edge.size()
	var u := plane.normal.cross(Vector3.UP if absf(plane.normal.y) < 0.9 else Vector3.RIGHT).normalized()
	var v := plane.normal.cross(u)
	# The angle goes first, so the plain order of vectors is the order round the middle; the second number leads back.
	var ring := PackedVector2Array()
	for i in edge.size():
		ring.append(Vector2(atan2((edge[i] - middle).dot(v), (edge[i] - middle).dot(u)), i))
	ring.sort()
	var outline := PackedVector3Array()
	for item in ring:
		var spot := edge[int(item.y)]
		if outline.is_empty() or outline[-1].distance_squared_to(spot) > 1e-9:
			outline.append(spot)
	# The same fan for both halves, only turned the other way round.
	var count := outline.size()
	var turned := (outline[count / 3] - middle).cross(outline[0] - middle).dot(plane.normal) > 0.0
	for start in range(0, count, 12):
		var near := PackedVector3Array()
		var far := PackedVector3Array()
		var around := 0.0
		for i in range(start, mini(start + 12, count)):
			var a := outline[i]
			var b := outline[(i + 1) % count]
			near.append(middle)
			near.append(a)
			near.append(b)
			far.append(middle)
			far.append(b)
			far.append(a)
			around = maxf(around, middle.distance_to(a))
		around = maxf(around, middle.distance_to(near[-1]))
		var fans := [far, near] if turned else [near, far]
		var out := PackedVector3Array()
		out.resize(near.size())
		var much := []
		for side in 2:
			var half: RefCounted = sides[side]
			var from: int = half.points[FLESH].size()
			half.points[FLESH].append_array(fans[side])
			out.fill(plane.normal * (-1.0 if side == 0 else 1.0))
			half.normals[FLESH].append_array(out)
			much = half._weigh(FLESH, from) if side == 0 else [-much[0], -much[1]]
			half.patches.append([FLESH, from, near.size(), middle, around, much[0], much[1]])
	_inherit(sides, outline, plane)


## What was outermost stays so on its own side; on the other one the farthest point now lies on the edge of the cut.
func _inherit(sides: Array, outline: PackedVector3Array, plane: Plane) -> void:
	var outer := outermost()
	for i in WAYS:
		var spot := outer[i]
		var far := outline[0]
		var best := -INF
		var way := _ways[i]
		for p in outline:
			var reach := p.dot(way)
			if reach > best:
				best = reach
				far = p
		var front := plane.distance_to(spot) >= 0.0
		sides[0]._outer.append(spot if front else far)
		sides[1]._outer.append(far if front else spot)


func is_empty() -> bool:
	return points[SKIN].size() + points[FLESH].size() < 12


func volume() -> float:
	return _measure()[0]


func centre() -> Vector3:
	return _measure()[1]


func _measure() -> Array:
	var sum := 0.0
	var weighted := Vector3.ZERO
	for one in patches:
		sum += one[5]
		weighted += one[6]
	return [sum, weighted / sum if sum > 1e-9 else Vector3.ZERO]


static func _spread(count: int) -> PackedVector3Array:
	var ways := PackedVector3Array()
	for i in count:
		var y := 1.0 - 2.0 * (i + 0.5) / count
		var angle := i * 2.399963
		ways.append(Vector3(cos(angle) * sqrt(1.0 - y * y), y, sin(angle) * sqrt(1.0 - y * y)))
	return ways


static func _farthest(from: PackedVector3Array, ways: PackedVector3Array) -> PackedVector3Array:
	var found := PackedVector3Array()
	for way in ways:
		var best := -INF
		var farthest := Vector3.ZERO
		for p in from:
			var reach := p.dot(way)
			if reach > best:
				best = reach
				farthest = p
		found.append(farthest)
	return found


func outermost() -> PackedVector3Array:
	if _outer.is_empty():
		var unique := {}
		for p in points:
			for spot in p:
				unique[spot] = true
		_outer = _farthest(PackedVector3Array(unique.keys()), _ways)
	return _outer


## The outermost points in many directions: enough for physics, light for the phone.
func hull(origin: Vector3, directions := WAYS) -> PackedVector3Array:
	var found := {}
	for p in outermost() if directions == WAYS else _farthest(outermost(), _spread(directions)):
		found[p - origin] = true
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
