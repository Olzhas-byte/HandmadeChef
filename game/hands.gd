extends Node3D
## The cook's two hands with forearms and sleeves, and the knife.
## The hands follow their targets softly; elbows stay beside the camera.

const Shapes := preload("res://game/shapes.gd")
const Steel := preload("res://game/shaders/steel.gdshader")

## Where the sleeves begin; keep in step with "arm" in tools/bake_hands.gd.
const LEFT_ARM := Vector3(-1.40, 0.76, 2.30)
const RIGHT_ARM := Vector3(0.90, 0.50, 2.36)
const BLADE := 2.05
const EDGE := -0.33

var left := Node3D.new()
var right := Node3D.new()
var left_goal := Vector3(-0.6, 0.6, 0.6)
var right_goal := Vector3(1.9, 1.2, 1.5)
var right_turn := Vector3(0.12, -0.25, 0)
## 0: the knife hovers, 1: it stands on the board.
var chop := 0.0
var chop_from := 1.0
var chop_to := 0.55
var _arms := []


func _ready() -> void:
	var skin := Shapes.shaded(preload("res://game/shaders/skin.gdshader"))
	var nail := Shapes.shaded(preload("res://game/shaders/skin.gdshader"), {"gloss": 0.25, "shine": 0.45})
	for side in [[left, preload("res://game/models/left_hand.res"), LEFT_ARM, Vector3(-2.6, 1.0, 5.4)], [right, preload("res://game/models/right_hand.res"), RIGHT_ARM, Vector3(3.3, 1.1, 5.9)]]:
		add_child(side[0])
		var hand := MeshInstance3D.new()
		hand.mesh = side[1]
		hand.set_surface_override_material(0, skin)
		hand.set_surface_override_material(1, nail)
		side[0].add_child(hand)
		var arm := _arm()
		add_child(arm)
		_arms.append([side[0], side[2], side[3], arm])
	right.add_child(knife())
	left.position = left_goal
	right.position = right_goal
	right.rotation = right_turn
	_follow_elbows()


func _process(delta: float) -> void:
	var ease := 1.0 - exp(-delta * 16.0)
	left.position = left.position.lerp(left_goal, 1.0 - exp(-delta * 9.0))
	var goal := right_goal
	goal.y = lerpf(goal.y, chop_to, chop)
	right.position = right.position.lerp(goal, maxf(ease, chop))
	right.rotation.x = lerp_angle(right.rotation.x, right_turn.x * (1.0 - chop), maxf(ease, chop))
	right.rotation.y = lerp_angle(right.rotation.y, right_turn.y, ease)
	_follow_elbows()


func _follow_elbows() -> void:
	for item in _arms:
		var wrist: Vector3 = item[0].transform * item[1]
		var elbow: Vector3 = item[2]
		var arm: Node3D = item[3]
		arm.look_at_from_position(wrist, wrist + (wrist - elbow), Vector3.UP)


## Folded cuff and sleeve along +Z, starting where the bare arm ends.
func _arm() -> Node3D:
	var arm := Node3D.new()
	var cloth := Shapes.shaded(preload("res://game/shaders/cloth.gdshader"))
	var folds := func(z: float, angle: float, much: float) -> float:
		return much * (sin(z * 9.0 + sin(angle + 0.6) * 2.2) * 0.5 + sin(z * 15.0 - sin(angle * 2.0) * 1.4 + 1.0) * 0.3 + sin(angle * 3.0 + z * 4.0) * 0.35)
	arm.add_child(Shapes.tube(0.05, 4.2, func(z: float, angle: float) -> float:
		return 0.36 + z * 0.07 + folds.call(z, angle, 0.055 * smoothstep(0.25, 0.7, z)), cloth, 90, 56))
	# Turned-up cuff: a thick rolled edge, open towards the hand.
	arm.add_child(Shapes.tube(-0.20, 0.32, func(z: float, angle: float) -> float:
		var t := (z + 0.20) / 0.52
		return 0.33 + 0.085 * sqrt(clampf(1.0 - pow(t * 2.0 - 1.0, 6.0), 0.0, 1.0)) + folds.call(z, angle, 0.016) + 0.012 * t, cloth, 24, 56))
	arm.add_child(Shapes.tube(-0.22, -0.14, func(z: float, _angle: float) -> float:
		return lerpf(0.27, 0.35, smoothstep(-0.22, -0.17, z)), Shapes.shaded(preload("res://game/shaders/cloth.gdshader"), {"tone": Color("a59c9c")}), 6, 40))
	return arm


## A cook's knife. The handle runs along +Z from the origin, the blade along -Z with its edge down.
static func knife() -> Node3D:
	var node := Node3D.new()
	var steel := Shapes.shaded(Steel, {"tone": Color("e6e4e2"), "rough": 0.24, "brushing": 0.35, "metal": 0.7, "along": Vector2(0, 1)})
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 28
	# Across the blade: spine, the line where the grind starts, the edge.
	var spot := func(i: int, level: int, side: float) -> Vector3:
		var t := float(i) / rows
		var z := 0.03 - t * BLADE
		var top := 0.17 - 0.30 * pow(t, 2.4)
		var bottom := EDGE + 0.20 * pow(clampf((t - 0.35) / 0.65, 0.0, 1.0), 2.2)
		var thick := 0.026 * (1.0 - t * 0.75)
		match level:
			0: return Vector3(0, top, z)
			1: return Vector3(side * thick, top - 0.006, z)
			2: return Vector3(side * thick * 0.75, lerpf(top, bottom, 0.62), z)
			_: return Vector3(0, bottom, z)
	for side in [-1.0, 1.0]:
		for i in rows:
			for level in 3:
				var a: Vector3 = spot.call(i, level, side)
				var b: Vector3 = spot.call(i + 1, level, side)
				var c: Vector3 = spot.call(i + 1, level + 1, side)
				var d: Vector3 = spot.call(i, level + 1, side)
				var out := (c - a).cross(d - b).normalized()
				if out.x * side < 0.0 or level == 0 and out.y < 0.0:
					out = -out
				for tri in [[a, b, c], [a, c, d]]:
					var front: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
					for k in ([0, 1, 2] if front.dot(out) > 0.0 else [0, 2, 1]):
						tool.set_normal(out)
						tool.add_vertex(tri[k])
	node.add_child(Shapes._instance(tool, steel))
	node.add_child(_at(Shapes.stack([[0.05, 0.10, 0.05, -0.05], [0.075, 0.13, 0.06, 0.02], [0.075, 0.13, 0.06, 0.10]], steel), Vector3(0, 0.02, -0.06)))
	var black := Shapes.paint(Color("17130f"), 0.32)
	node.add_child(_at(Shapes.stack([[0.07, 0.125, 0.06, 0.0], [0.082, 0.135, 0.07, 0.15], [0.078, 0.115, 0.07, 0.5], [0.085, 0.14, 0.07, 0.95], [0.08, 0.15, 0.07, 1.08], [0.05, 0.11, 0.05, 1.14]], black), Vector3(0, 0.02, 0.04)))
	return node


## stack() grows along Y; the handle grows along Z.
static func _at(part: Node3D, at: Vector3) -> Node3D:
	part.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	part.position = at
	return part
