extends Node3D
## The cook's two hands with forearms and sleeves, and the knife.
## The hands follow their targets softly; elbows stay beside the camera.

const Shapes := preload("res://game/shapes.gd")
const Produce := preload("res://game/produce.gd")
const Steel := preload("res://game/shaders/steel.gdshader")

## Where the sleeves begin; a point on the forearms of tools/pose_hands.py.
const LEFT_ARM := Vector3(-1.17, 0.67, 1.80)
const RIGHT_ARM := Vector3(0.50, 0.555, 1.97)
const BLADE := 2.05
## The hand keeps this far from the blade, and the tip of the knife stays this side of the stove.
const CLEAR := 0.16
const STOVE := -0.56
const EDGE := -0.33
const BOARD := 0.22

var left := Node3D.new()
var right := Node3D.new()
var left_goal := Vector3(-0.6, 0.6, 0.6)
var right_goal := Vector3(1.9, 1.2, 1.5)
var right_turn := Vector3(0.12, -0.25, 0)
## 0: the knife hovers, 1: it stands on the board.
var chop := 0.0
var chop_to := 0.565
## The knife is at work: it stays right under the finger.
var busy := false
var _arms := []
var _knife: Node3D
var _grade := -1
## A few hundred points of the left hand: enough to feel what it touches.
var _skin := PackedVector3Array()
## What the left hand holds: the vegetable, the place of its zero point, and for steps along it where the hand rests.
var _held := ""
var _held_at := Vector3.ZERO
var _rests := PackedVector3Array()


## The paints of the skin and of the sleeves, for dress().
var _skin_paint := Shapes.shaded(preload("res://game/shaders/skin.gdshader"))
var _sleeves: Array[ShaderMaterial] = []
var _linings: Array[ShaderMaterial] = []


func _ready() -> void:
	var skin := _skin_paint
	for side in [[left, preload("res://game/models/left_hand.res"), LEFT_ARM, Vector3(-2.6, 1.0, 5.4)], [right, preload("res://game/models/right_hand.res"), RIGHT_ARM, Vector3(3.3, 1.1, 5.9)]]:
		add_child(side[0])
		var hand := MeshInstance3D.new()
		hand.mesh = side[1]
		hand.set_surface_override_material(0, skin)
		side[0].add_child(hand)
		var arm := _arm()
		add_child(arm)
		_arms.append([side[0], side[2], side[3], arm])
	take(1)
	var all: PackedVector3Array = left.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0, all.size(), maxi(all.size() / 260, 1)):
		if all[i].z < 1.4:
			_skin.append(all[i])
	left.position = left_goal
	right.position = right_goal
	right.rotation = right_turn
	_follow_elbows()


## Somebody else stands at the board: skin, nails and sleeves of this guest, see looks.gd. An empty look: the cook again.
func dress(look: Dictionary) -> void:
	var skin := {"age": look.age, "young": look.skin, "nail": look.nail, "polish": look.polish if look.polish else Color(0, 0, 0, 0)} if look.size() else {"age": null, "young": null, "nail": null, "polish": null}
	for key: String in skin:
		_skin_paint.set_shader_parameter(key, skin[key])
	for cloth in _sleeves:
		cloth.set_shader_parameter("tone", look.coat if look.size() else null)
		cloth.set_shader_parameter("knit", Vector2(50, 46) if look.get("soft", false) else null)
	for cloth in _linings:
		cloth.set_shader_parameter("tone", look.cuff if look.size() else Color("a59c9c"))


## Another knife into the right hand: 0 plain, 1 the cook's, 2 Japanese.
func take(grade: int) -> void:
	if grade == _grade:
		return
	_grade = grade
	if _knife:
		_knife.queue_free()
	_knife = knife(grade)
	right.add_child(_knife)


func _process(delta: float) -> void:
	var ease := 1.0 - exp(-delta * (48.0 if busy else 16.0))
	left.position = left.position.lerp(left_goal, 1.0 - exp(-delta * 9.0))
	if _held != "":
		# On its way too the hand slides over the vegetable and never through it.
		var rest := resting(left.position.x)
		if absf(left.position.z - rest.z) < 0.5:
			left.position.y = maxf(left.position.y, rest.y)
			left.position.z = maxf(left.position.z, rest.z)
	var goal := right_goal
	goal.y = lerpf(goal.y, chop_to, chop)
	right.position = right.position.lerp(goal, maxf(ease, chop))
	right.rotation.x = lerp_angle(right.rotation.x, right_turn.x * (1.0 - chop), maxf(ease, chop))
	right.rotation.y = lerp_angle(right.rotation.y, right_turn.y, ease)
	# The tip stops before the stove, the blade goes on with the part nearer to the hand.
	right.position.z = maxf(right.position.z, STOVE + BLADE * cos(right.rotation.y))
	_keep_clear()
	_follow_elbows()


## From now on the left hand feels this vegetable. An empty name: nothing.
func hold(kind: String, at := Vector3.ZERO) -> void:
	if kind == _held and at.is_equal_approx(_held_at):
		return
	_held = kind
	_held_at = at
	_rests.clear()
	if kind != "":
		_rests.resize(STEPS + 1)
		_rests.fill(Vector3.INF)


const STEPS := 14


## Where the hand lies on the vegetable when it is at this place along it.
func resting(x: float) -> Vector3:
	var t := clampf((x - _held_at.x + 1.1) / (Produce.LENGTH[_held] + 1.2), 0.0, 1.0) * STEPS
	var i := mini(int(t), STEPS - 1)
	return _rest_at(i).lerp(_rest_at(i + 1), t - i)


## Found once for every step: the hand comes down from above, and is pushed out wherever it would go inside.
func _rest_at(i: int) -> Vector3:
	if _rests[i] != Vector3.INF:
		return _rests[i]
	var along: float = (Produce.LENGTH[_held] + 1.2) * i / STEPS - 1.1
	var at := Vector3(_held_at.x + along, _held_at.y + Produce.widest(_held) - 0.34, _held_at.z)
	for turn in 24:
		var push := Vector3.ZERO
		for point in _skin:
			var p := at + point - _held_at
			var r := Produce.radius(_held, p.x) if p.x > 0.0 and p.x < Produce.LENGTH[_held] else 0.0
			var deep := 0.0
			var way := Vector3.UP
			if _held == "dough":
				# Its ends are steep, so the hand is over them a little earlier.
				if p.x > -0.28 and p.x < Produce.LENGTH.dough + 0.28 and absf(p.z) < Produce.SLABS.dough.y + 0.02:
					deep = Produce.SLABS.dough.x + 0.01 - p.y
			elif r > 0.0:
				var far := Vector2(p.y, p.z).length()
				deep = r + 0.01 - far
				# From above and from the cook's side, never down or away from the cook.
				way = Vector3(0, maxf(p.y, 0.25 * far), clampf(p.z, 0.0, far)).normalized()
			# Nor into the board.
			var under := BOARD + 0.015 - at.y - point.y
			if under > deep:
				deep = under
				way = Vector3.UP
			if deep > push.length():
				push = way * deep
		if push == Vector3.ZERO:
			break
		at += push
	_rests[i] = at
	return at


## Fingers move out of the way of the blade.
func _keep_clear() -> void:
	var to_knife := right.transform.affine_inverse() * left.transform
	var side := signf((to_knife * Vector3(0.0, 0.3, 0.7)).x)
	var push := 0.0
	for i in range(0, _skin.size(), 3):
		var p := to_knife * _skin[i]
		if p.z > -BLADE - 0.1 and p.z < 0.05 and p.y > EDGE - 0.05 and p.y < 0.25:
			push = maxf(push, CLEAR - p.x * side)
	if push > 0.0:
		left.position += right.basis.x.normalized() * side * push


func _follow_elbows() -> void:
	for item in _arms:
		var wrist: Vector3 = item[0].transform * item[1]
		var elbow: Vector3 = item[2]
		var arm: Node3D = item[3]
		arm.look_at_from_position(wrist, wrist + (wrist - elbow), Vector3.UP)


## Folded cuff and sleeve along +Z, starting where the bare arm ends.
func _arm() -> Node3D:
	var cloth := Shapes.shaded(preload("res://game/shaders/cloth.gdshader"))
	var lining := Shapes.shaded(preload("res://game/shaders/cloth.gdshader"), {"tone": Color("a59c9c")})
	_sleeves.append(cloth)
	_linings.append(lining)
	return sleeve(cloth, lining)


static func sleeve(cloth: ShaderMaterial, lining: ShaderMaterial) -> Node3D:
	var arm := Node3D.new()
	var folds := func(z: float, angle: float, much: float) -> float:
		return much * (sin(z * 9.0 + sin(angle + 0.6) * 2.2) * 0.5 + sin(z * 15.0 - sin(angle * 2.0) * 1.4 + 1.0) * 0.3 + sin(angle * 3.0 + z * 4.0) * 0.35)
	arm.add_child(Shapes.tube(0.05, 4.2, func(z: float, angle: float) -> float:
		return 0.40 + z * 0.085 + folds.call(z, angle, 0.055 * smoothstep(0.25, 0.7, z)), cloth, 90, 56))
	# Turned-up cuff: a thick rolled edge, open towards the hand.
	arm.add_child(Shapes.tube(-0.20, 0.32, func(z: float, angle: float) -> float:
		var t := (z + 0.20) / 0.52
		return 0.365 + 0.075 * sqrt(clampf(1.0 - pow(t * 2.0 - 1.0, 6.0), 0.0, 1.0)) + folds.call(z, angle, 0.016) + 0.012 * t, cloth, 24, 56))
	arm.add_child(Shapes.tube(-0.22, -0.14, func(z: float, _angle: float) -> float:
		return lerpf(0.30, 0.38, smoothstep(-0.22, -0.17, z)), lining, 6, 40))
	return arm


## A knife. The handle runs along +Z from the origin, the blade along -Z with its edge down.
## All three have the same length and edge, so the hand works the same with each of them.
static func knife(grade := 1) -> Node3D:
	var node := Node3D.new()
	var look: Dictionary = [{"tone": Color("9fa3a8"), "hammered": 0.0, "brushing": 0.55}, {"tone": Color("bfc0c5"), "hammered": 1.0, "brushing": 0.30}, {"tone": Color("dfe3ea"), "hammered": 0.0, "brushing": 0.15}][grade]
	var steel := Shapes.shaded(Steel, {"tone": look.tone, "rough": 0.24, "brushing": look.brushing, "metal": 0.62, "along": Vector2(0, 1), "hammered": look.hammered})
	# The Japanese one keeps the dark skin of the forge above its bright edge.
	var forged := Shapes.shaded(Steel, {"tone": Color("4a4c56"), "rough": 0.40, "brushing": 0.2, "metal": 0.4, "along": Vector2(0, 1), "hammered": 1.0}) if grade == 2 else steel
	var tools: Array[SurfaceTool] = [SurfaceTool.new(), SurfaceTool.new()]
	for tool in tools:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 28
	# Across the blade: spine, the line where the grind starts, the edge.
	var spot := func(i: int, level: int, side: float) -> Vector3:
		var t := float(i) / rows
		var z := 0.03 - t * BLADE
		var top: float = 0.17 - 0.30 * pow(t, 2.4)
		if grade == 0:
			top = 0.08 - 0.21 * pow(t, 1.5)
		elif grade == 2:
			top = 0.18 - 0.04 * t - 0.27 * smoothstep(0.80, 1.0, t)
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
				var tool := tools[1 if level == 2 else 0]
				for tri in [[a, b, c], [a, c, d]]:
					var front: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
					for k in ([0, 1, 2] if front.dot(out) > 0.0 else [0, 2, 1]):
						tool.set_normal(out)
						tool.add_vertex(tri[k])
	node.add_child(Shapes._instance(tools[0], forged))
	node.add_child(Shapes._instance(tools[1], steel))
	if grade == 0: # stamped from a sheet, with a plastic handle
		var plastic := Shapes.paint(Color("2f7f86"), 0.5)
		node.add_child(_at(Shapes.stack([[0.05, 0.10, 0.03, 0.0], [0.080, 0.125, 0.06, 0.06], [0.075, 0.105, 0.06, 0.45], [0.082, 0.135, 0.06, 0.88], [0.05, 0.10, 0.04, 0.96]], plastic), Vector3(0, 0.0, -0.02)))
		return node
	if grade == 2: # pale wood behind a dark ring
		node.add_child(_at(Shapes.stack([[0.075, 0.115, 0.03, 0.0], [0.082, 0.125, 0.03, 0.03], [0.082, 0.125, 0.03, 0.20]], Shapes.paint(Color("2a1a1c"), 0.3)), Vector3(0, 0.02, -0.06)))
		node.add_child(_at(Shapes.stack([[0.080, 0.122, 0.03, 0.0], [0.080, 0.120, 0.03, 0.40], [0.088, 0.132, 0.03, 0.88], [0.07, 0.11, 0.03, 0.92]], Shapes.shaded(preload("res://game/shaders/wood.gdshader"), {"light_tone": Color("e3bd84"), "dark_tone": Color("bd8a50"), "gloss": 0.3})), Vector3(0, 0.02, 0.14)))
		return node
	node.add_child(_at(Shapes.stack([[0.05, 0.10, 0.05, -0.05], [0.075, 0.13, 0.06, 0.02], [0.075, 0.13, 0.06, 0.10]], steel), Vector3(0, 0.02, -0.06)))
	var black := Shapes.paint(Color("17130f"), 0.32)
	node.add_child(_at(Shapes.stack([[0.07, 0.125, 0.06, 0.0], [0.082, 0.135, 0.07, 0.15], [0.078, 0.115, 0.07, 0.45], [0.085, 0.14, 0.07, 0.82], [0.08, 0.15, 0.07, 0.94], [0.05, 0.11, 0.05, 1.0]], black), Vector3(0, 0.02, 0.04)))
	return node


## stack() grows along Y; the handle grows along Z.
static func _at(part: Node3D, at: Vector3) -> Node3D:
	part.basis = Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	part.position = at
	return part
