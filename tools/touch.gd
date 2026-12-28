extends RefCounted
## Finds what goes through what. Hands are taken as they are drawn, corner by corner;
## the things round them as simple bodies that fill the same place. Depths are in units, one is about 7 cm.

const Produce := preload("res://game/produce.gd")
const Hands := preload("res://game/hands.gd")
const Kitchen := preload("res://game/kitchen.gd")
const Counter := preload("res://game/counter.gd")

const DEEPEST := 0.02

## pair -> [deepest, where and when]
var worst := {}
var _corners := {}


## About 500 corners of a hand, without the forearm that is hidden in the sleeve.
func corners(mesh: Mesh) -> PackedVector3Array:
	if not _corners.has(mesh):
		var some := PackedVector3Array()
		var all: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, all.size(), maxi(all.size() / 700, 1)):
			if all[i].z < 1.7:
				some.append(all[i])
		_corners[mesh] = some
	return _corners[mesh]


func note(pair: String, deep: float, where: Variant) -> void:
	if not worst.has(pair) or deep > worst[pair][0]:
		worst[pair] = [deep, where]


static func in_box(p: Vector3, middle: Vector3, size: Vector3, turn := 0.0) -> float:
	var q := ((p - middle).rotated(Vector3.UP, -turn)).abs()
	return minf(minf(size.x / 2 - q.x, size.y / 2 - q.y), size.z / 2 - q.z)


static func in_drum(p: Vector3, foot: Vector3, radius: float, height: float) -> float:
	return minf(radius - Vector2(p.x - foot.x, p.z - foot.z).length(), minf(foot.y + height - p.y, p.y - foot.y + 0.3))


## One frame of the kitchen.
func kitchen(cooking: Node3D, when: String) -> void:
	var hands: Node3D = cooking.hands
	if not hands.visible:
		return
	var blade := PackedVector3Array()
	for i in 12:
		var t := i / 11.0
		blade.append(Vector3(0, Hands.EDGE + 0.20 * pow(clampf((t - 0.35) / 0.65, 0.0, 1.0), 2.2), 0.03 - t * Hands.BLADE))
	var to_knife: Transform3D = hands.right.transform.affine_inverse()
	for side in [["left hand", hands.left], ["right hand", hands.right], ["knife", hands.right]]:
		var points: PackedVector3Array = blade if side[0] == "knife" else corners(side[1].get_child(0).mesh)
		for local in points:
			var p: Vector3 = side[1].transform * local
			_things(side[0], p, when)
			if side[0] == "left hand":
				var q := to_knife * p
				if q.z < 0.03 and q.z > -Hands.BLADE and q.y > Hands.EDGE and q.y < 0.17:
					note("left hand / blade", 0.03 - absf(q.x), [when, p])
			if side[0] != "knife" and is_instance_valid(cooking.held):
				_food(cooking.held, side[0], p, when)


func _things(who: String, p: Vector3, when: String) -> void:
	note(who + " / counter", -p.y, [when, p])
	note(who + " / board", in_box(p, Kitchen.BOARD_AT + Vector3(0, 0.11, 0), Kitchen.BOARD_SIZE), [when, p])
	note(who + " / tray", in_box(p, Vector3(4.75, 0.23, 0.42), Vector3(2.62, 0.47, 2.06)), [when, p])
	note(who + " / towel", in_box(p, Vector3(4.42, 0.15, -0.92), Vector3(1.36, 0.30, 0.86), deg_to_rad(-14)), [when, p])
	note(who + " / pot", in_drum(p, Kitchen.POT_AT, 1.24, 1.0), [when, p])
	note(who + " / steel bowl", in_drum(p, Vector3(-3.45, 0, -0.95), 0.98, 0.78), [when, p])
	note(who + " / garlic", 0.36 - p.distance_to(Vector3(-3.28, 0.3, 0.36)), [when, p])


func _food(held: Node3D, who: String, p: Vector3, when: String) -> void:
	var from: Vector3 = held.place().origin
	var x := p.x - from.x
	var ends := Vector2(INF, -INF)
	for c in held.corners:
		ends = Vector2(minf(ends.x, c.x + held.centre.x), maxf(ends.y, c.x + held.centre.x))
	if x < ends.x or x > ends.y:
		return
	var r := Produce.radius(held.kind, x)
	var deep := r - Vector2(p.y - from.y, p.z - from.z).length()
	if held.kind == "dough":
		deep = minf(r - absf(p.y - from.y), Produce.depth(held.kind, x) - absf(p.z - from.z))
	note("%s / %s" % [who, held.kind], minf(deep, minf(x - ends.x, ends.y - x) + 0.02), [when, p])


## One frame at the counter.
func counter(bar: Node3D, when: String) -> void:
	var who: String = bar.who
	var body: Transform3D = bar.guest.transform
	var parts := [["left", bar._left], ["right", bar._fork_hand if bar._fork_hand.visible else bar._calm_right]]
	var middles := []
	for part in parts:
		var hand: Node3D = part[1]
		var mesh: MeshInstance3D = hand.get_child(0)
		var place: Transform3D = body * hand.transform * mesh.transform
		var name := "%s %s" % [who, part[0]]
		var all := PackedVector3Array()
		for local in corners(mesh.mesh):
			var p := place * local
			all.append(p)
			if p.z > -2.55:
				note(name + " / counter", minf(minf(-p.y, p.y + 0.42), p.z + 2.50), [when, p])
			note(name + " / glass", in_drum(p, Vector3(-4.95, 0, -1.30), 0.48, 1.29), [when, p])
			for i in 2:
				note(name + " / salt", in_drum(p, bar._look.salt + Vector3(i * 0.48, 0, i * 0.10), 0.18, 0.65), [when, p])
			for plate: Node3D in bar.plates:
				note(name + " / plate", in_dish(plate.transform.affine_inverse() * p, plate.get_meta("deep", false)), [when, p])
			var q: Vector3 = bar.belongings.transform.affine_inverse() * p
			if bar.belongings.visible and bar._carry == 0.0:
				for solid: Array in bar.belongings.get_meta("solid", []):
					note("%s / thing at %.1f" % [name, solid[0].x], in_box(q, solid[0], solid[1], solid[2]), [when, p])
			if bar.belongings.visible and who == "thomas":
				# Crown and brim of the hat.
				note(name + " / hat", maxf(minf(1.0 - Vector2(q.x / 1.1, q.z / 0.92).length(), 1.15 - q.y), minf(1.6 - Vector2(q.x, q.z).length(), minf(0.13 - q.y, q.y))) if q.y > 0.0 else -1.0, [when, p])
			if bar.belongings.visible and who == "emma" and bar._carry == 0.0:
				note(name + " / phone", in_box(q, Vector3(3.72, 0.055, 1.02), Vector3(0.94, 0.11, 1.92), deg_to_rad(-13)), [when, p])
				note(name + " / stethoscope", 0.33 - Vector2(q.x - 1.5, q.z - 0.62).length() if q.y < 0.2 else -1.0, [when, p])
		middles.append(all)
	var near := INF
	for a in range(0, middles[0].size(), 3):
		for b in range(0, middles[1].size(), 3):
			near = minf(near, middles[0][a].distance_squared_to(middles[1][b]))
	note(who + " left / right", 0.06 - sqrt(near), [when])
	if bar._fork_hand.visible:
		var held: Transform3D = body * bar._fork_hand.transform
		for local: Vector3 in [bar.tip, bar.tip + Vector3(0.09, 0, 0), bar.tip - Vector3(0.09, 0, 0), bar.tip * 0.6]:
			var p := held * local
			note(who + " fork / counter", -p.y, [when, p])
			for plate: Node3D in bar.plates:
				note(who + " fork / plate", in_dish(plate.transform.affine_inverse() * p, plate.get_meta("deep", false)), [when, p])


## Pieces that lie in a pot or on a dish: how deep any two are inside each other, as the physics itself sees it.
func pieces(all: Array) -> Array:
	var deepest := [0.0, []]
	for piece in all:
		var ask := PhysicsShapeQueryParameters3D.new()
		ask.shape = piece.hull
		ask.transform = piece.global_transform
		ask.exclude = [piece.get_rid()]
		var found: PackedVector3Array = piece.get_world_3d().direct_space_state.collide_shape(ask, 32)
		for i in range(0, found.size(), 2):
			var deep := found[i].distance_to(found[i + 1])
			if deep > deepest[0]:
				deepest = [deep, [piece.kind, piece.global_position]]
	return deepest


## A plate rises towards its rim.
static func in_dish(p: Vector3, deep := false) -> float:
	var far := Vector2(p.x, p.z).length()
	if deep:
		# The wall of a bowl is thin: outside, inside, and the bottom.
		if far > 1.06 or p.y < 0.0 or p.y > 0.64:
			return -1.0
		var inner := Counter._bowl_at(maxf(p.y, 0.10)) if p.y > 0.10 else 0.0
		return minf(far - inner, minf(inner + 0.10 - far, 0.62 - p.y)) if p.y > 0.10 else minf(0.10 - p.y, 0.5 - far)
	if far > 1.24 or p.y < -0.1:
		return -1.0
	var top := 0.07 if far < 0.86 else lerpf(0.085, 0.21, (far - 0.86) / 0.38)
	return top - p.y


## Prints how near everything came. True if nothing went deeper into anything than a millimetre and a half.
func report() -> bool:
	var names := worst.keys()
	names.sort()
	for name in names:
		if worst[name][0] > -0.05:
			print("%-5s %-34s %6.3f  %s" % ["ok" if worst[name][0] < DEEPEST else "FAIL", name, worst[name][0], worst[name][1]])
	return names.size() > 0 and names.all(func(name: String) -> bool: return worst[name][0] < DEEPEST)
