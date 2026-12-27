extends SceneTree
## Sculpts the cook's hands and saves them as meshes, so the phone does not have to:
##   godot --headless --path . --script res://tools/bake_hands.gd
## A hand is a list of joints. Around them lies one soft skin (a signed distance field),
## so fingers grow out of the palm instead of being stuck onto it.

const CELL := 0.020
const BLOCK := 6
const SKIN := Color("dcb097")
const BLUSH := Color("cd937f")

## Left hand. The carrot lies along X through the origin, fingers go over it, the thumb stays in front.
const LEFT := {
	"wrist": Vector3(-0.74, 0.66, 1.22),
	"arm": Vector3(-1.40, 0.76, 2.30),
	"fingers": [
		[Vector3(0.00, 0.76, 0.62), Vector3(0.22, 0.84, 0.24), Vector3(0.36, 0.62, -0.01), Vector3(0.42, 0.385, -0.09)],
		[Vector3(-0.16, 0.81, 0.51), Vector3(0.04, 0.91, 0.08), Vector3(0.17, 0.66, -0.19), Vector3(0.22, 0.375, -0.24)],
		[Vector3(-0.33, 0.79, 0.44), Vector3(-0.16, 0.87, 0.03), Vector3(-0.05, 0.62, -0.21), Vector3(-0.02, 0.37, -0.25)],
		[Vector3(-0.49, 0.71, 0.42), Vector3(-0.36, 0.76, 0.09), Vector3(-0.28, 0.55, -0.09), Vector3(-0.25, 0.37, -0.15)],
	],
	"thumb": [Vector3(-0.46, 0.52, 0.94), Vector3(-0.14, 0.36, 0.80), Vector3(0.12, 0.21, 0.64), Vector3(0.33, 0.13, 0.48)],
	"thumb_nail": Vector3(0.12, 0.72, 0.68),
}

## Right hand on the knife. The handle runs along Z, the blade points to -Z with its edge down.
const RIGHT := {
	"wrist": Vector3(0.34, 0.40, 1.22),
	"arm": Vector3(0.90, 0.50, 2.36),
	"fingers": [
		[Vector3(0.20, 0.36, 0.32), Vector3(0.12, 0.38, -0.04), Vector3(0.05, 0.31, -0.29), Vector3(0.01, 0.235, -0.48)],
		[Vector3(0.36, 0.30, 0.36), Vector3(0.38, 0.05, 0.14), Vector3(0.20, -0.15, 0.13), Vector3(-0.02, -0.17, 0.19)],
		[Vector3(0.45, 0.24, 0.50), Vector3(0.42, -0.02, 0.33), Vector3(0.22, -0.18, 0.33), Vector3(0.00, -0.18, 0.38)],
		[Vector3(0.49, 0.20, 0.66), Vector3(0.43, -0.03, 0.53), Vector3(0.25, -0.17, 0.53), Vector3(0.06, -0.17, 0.56)],
	],
	"thumb": [Vector3(0.12, 0.38, 0.98), Vector3(-0.10, 0.30, 0.68), Vector3(-0.17, 0.22, 0.38), Vector3(-0.15, 0.15, 0.14)],
	"thumb_nail": Vector3(-0.75, 0.62, 0.0),
}

## Radius at every joint, from the knuckle to the tip.
const FINGER_SIZE := [
	[0.104, 0.093, 0.082, 0.064],
	[0.106, 0.095, 0.084, 0.066],
	[0.104, 0.092, 0.081, 0.063],
	[0.094, 0.082, 0.072, 0.056],
]
const THUMB_SIZE := [0.140, 0.116, 0.100, 0.076]

var palm: Array = []
var fingers: Array = []
var blush: Array = []


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://game/models")
	_bake(LEFT, "res://game/models/left_hand.res")
	_bake(RIGHT, "res://game/models/right_hand.res")
	quit()


func _bake(pose: Dictionary, path: String) -> void:
	palm.clear()
	fingers.clear()
	blush.clear()
	var wrist: Vector3 = pose.wrist
	palm.append([wrist, pose.arm, 0.165, 0.255])
	var side: Vector3 = (pose.fingers[0][0] - pose.fingers[3][0]).normalized()
	for i in 4:
		var joints: Array = pose.fingers[i]
		palm.append([wrist + side * (0.085 - i * 0.057), joints[0], 0.135, 0.108])
		_finger(joints, FINGER_SIZE[i])
	palm.append([wrist, pose.thumb[0], 0.15, 0.15])
	palm.append([pose.thumb[0], pose.fingers[0][0].lerp(pose.thumb[1], 0.35), 0.14, 0.09])
	_finger(pose.thumb, THUMB_SIZE)

	var mesh := _skin()
	var nails := SurfaceTool.new()
	nails.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var j: Array = pose.fingers[i]
		var along: Vector3 = (j[3] - j[2]).normalized()
		var before: Vector3 = (j[2] - j[1]).normalized()
		_nail(nails, j[3], along, before - along * before.dot(along), FINGER_SIZE[i][3])
	var tip: Vector3 = (pose.thumb[3] - pose.thumb[2]).normalized()
	_nail(nails, pose.thumb[3], tip, pose.thumb_nail, THUMB_SIZE[3])
	nails.commit(mesh)
	var saved := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	print("%s: %d corners, %s" % [path, mesh.surface_get_array_len(0), error_string(saved)])


func _finger(joints: Array, size: Array) -> void:
	var bones: Array = []
	for i in 3:
		bones.append([joints[i], joints[i + 1], size[i], size[i + 1]])
	fingers.append(bones)
	blush.append([joints[3], 0.20, 0.55])
	blush.append([joints[1], 0.12, 0.34])
	blush.append([joints[0], 0.14, 0.26])


func _bone(p: Vector3, bone: Array) -> float:
	var a: Vector3 = bone[0]
	var ab: Vector3 = bone[1] - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t) - lerpf(bone[2], bone[3], t)


func _blend(a: float, b: float, soft: float) -> float:
	var h := maxf(soft - absf(a - b), 0.0) / soft
	return minf(a, b) - h * h * soft * 0.25


## Fingers melt into the palm, but barely into each other: the crease between them stays.
func _distance(p: Vector3) -> float:
	var hand := 1e6
	for bone in palm:
		hand = _blend(hand, _bone(p, bone), 0.11)
	var result := hand
	for bones in fingers:
		var finger := 1e6
		for bone in bones:
			finger = _blend(finger, _bone(p, bone), 0.035)
		result = _blend(result, _blend(hand, finger, 0.085), 0.045)
	return result


func _skin() -> ArrayMesh:
	var box := AABB(palm[0][0], Vector3.ZERO)
	for bones in fingers + [palm]:
		for bone in bones:
			box = box.expand(bone[0]).expand(bone[1])
	box = box.grow(0.36)
	var n := Vector3i((box.size / (CELL * BLOCK)).ceil()) * BLOCK + Vector3i.ONE
	var field := PackedFloat32Array()
	field.resize(n.x * n.y * n.z)
	var reach := CELL * BLOCK * 0.9 + 0.05
	for bz in range(0, n.z, BLOCK):
		for by in range(0, n.y, BLOCK):
			for bx in range(0, n.x, BLOCK):
				var middle := _distance(box.position + (Vector3(bx, by, bz) + Vector3.ONE * BLOCK * 0.5) * CELL)
				var near := absf(middle) < reach
				for z in range(bz, mini(bz + BLOCK, n.z)):
					for y in range(by, mini(by + BLOCK, n.y)):
						for x in range(bx, mini(bx + BLOCK, n.x)):
							field[x + n.x * (y + n.y * z)] = _distance(box.position + Vector3(x, y, z) * CELL) if near else middle

	# Surface nets: one point per cell that the skin crosses, one quad per crossed grid edge.
	var step := [1, n.x, n.x * n.y]
	var axis := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ids := {}
	var spots := PackedVector3Array()
	var outs := PackedVector3Array()
	for z in n.z - 1:
		for y in n.y - 1:
			for x in n.x - 1:
				var cell: int = x + n.x * (y + n.y * z)
				var sum := Vector3.ZERO
				var hits := 0
				for corner in 8:
					var from: int = cell + (corner & 1) + (corner >> 1 & 1) * step[1] + (corner >> 2) * step[2]
					for k in 3:
						if corner >> k & 1:
							continue
						var a := field[from]
						var b := field[from + step[k]]
						if (a < 0.0) != (b < 0.0):
							sum += Vector3(corner & 1, corner >> 1 & 1, corner >> 2) + axis[k] * (a / (a - b))
							hits += 1
				if hits == 0:
					continue
				var p := box.position + (Vector3(x, y, z) + sum / hits) * CELL
				var e := 0.02
				var out := Vector3.ZERO
				for k in 3:
					out[k] = _distance(p + axis[k] * e) - _distance(p - axis[k] * e)
				out = out.normalized()
				p -= out * _distance(p) * 0.5
				ids[cell] = spots.size()
				spots.append(p)
				outs.append(out)
				tool.set_normal(out)
				tool.set_color(_colour(p))
				tool.add_vertex(p)
	for cell in ids:
		for k in 3:
			var a := field[cell]
			var b := field[cell + step[k]]
			if (a < 0.0) == (b < 0.0):
				continue
			var u: int = step[(k + 1) % 3]
			var v: int = step[(k + 2) % 3]
			var quad := [ids[cell], ids[cell - u], ids[cell - u - v], ids[cell - v]]
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var i: int = quad[tri[0]]
				var j: int = quad[tri[1]]
				var l: int = quad[tri[2]]
				var front := (spots[l] - spots[i]).cross(spots[j] - spots[i])
				for index in ([i, j, l] if front.dot(outs[i] + outs[j] + outs[l]) > 0.0 else [i, l, j]):
					tool.add_index(index)
	return tool.commit()


func _colour(p: Vector3) -> Color:
	var amount := 0.0
	for spot in blush:
		amount = maxf(amount, spot[2] * smoothstep(spot[1], 0.03, p.distance_to(spot[0])))
	return SKIN.lerp(BLUSH, amount)


## A small glossy oval that hugs the back of the fingertip.
func _nail(tool: SurfaceTool, tip: Vector3, along: Vector3, back: Vector3, size: float) -> void:
	back = (back - along * back.dot(along)).normalized()
	var frame := Basis(along.cross(back), back, along)
	var centre := tip + along * size * 0.12 + back * size * 0.62
	var half := Vector3(size * 0.74, size * 0.46, size * 0.98)
	var rows := 10
	var columns := 20
	var points := []
	for r in rows + 1:
		for c in columns:
			var a := PI * r / rows
			var b := TAU * c / columns
			points.append(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)))
	for r in rows:
		for c in columns:
			var d := (c + 1) % columns
			for q in [r * columns + c, r * columns + d, (r + 1) * columns + c, r * columns + d, (r + 1) * columns + d, (r + 1) * columns + c]:
				var unit: Vector3 = points[q]
				tool.set_normal((frame * (unit / half)).normalized())
				tool.set_color(Color("efc3b2"))
				tool.add_vertex(centre + frame * (unit * half))
	tool.index()
