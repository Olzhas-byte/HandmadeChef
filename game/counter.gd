extends Node3D
## The other side of the kitchen: a wooden counter at the window, where the guest sits. The top is at y = 0,
## the cook looks towards -Z, the guest faces the cook. Faces are never shown: hands, clothes and things tell enough, see looks.gd.

signal bitten
## A finger has knocked on the wood.
signal tapped

const Shapes := preload("res://game/shapes.gd")
const Looks := preload("res://game/looks.gd")
const Wear := preload("res://game/wear.gd")
const Hands := preload("res://game/hands.gd")
const Arm := preload("res://game/arm.gd")
const Wood := preload("res://game/shaders/wood.gdshader")
const Steel := preload("res://game/shaders/steel.gdshader")
const Cloth := preload("res://game/shaders/cloth.gdshader")

## Position, what it looks at, how wide it sees.
const VIEWS := {
	"empty": [Vector3(0.35, 3.05, 6.5), Vector3(0.35, 0.95, -1.6), 40.0],
	"guest": [Vector3(0.10, 3.45, 5.70), Vector3(0.10, 0.72, -0.9), 41.0],
	"first": [Vector3(-1.70, 3.10, 3.05), Vector3(-1.70, 0.15, 0.55), 40.0],
	"second": [Vector3(2.10, 2.55, 3.55), Vector3(2.10, 0.35, 0.40), 42.0],
	"behind": [Vector3(-0.55, 2.75, 2.13), Vector3(-0.55, 0.0, -0.27), 34.0],
	# The cook sits here too, and there are three of them on the other side.
	"feast": [Vector3(0.0, 3.60, 6.80), Vector3(0.0, 0.95, -0.9), 47.0],
	"bowl": [Vector3(0.0, 2.95, 4.35), Vector3(0.0, 0.20, 1.35), 40.0],
	"street": [Vector3(4.40, 2.95, 1.90), Vector3(7.40, 2.30, -13.7), 25.0],
	"outside": [Vector3(4.60, 3.30, 1.60), Vector3(5.60, 1.90, -13.7), 27.0],
	"window": [Vector3(2.35, 2.85, 1.90), Vector3(5.60, 1.90, -13.7), 25.0],
}
const PLACES := [Vector3(-1.70, 0, 0.75), Vector3(2.10, 0, 0.75), Vector3(0.0, 0, 1.30)]
## Where the middle of the guest's body is on the seat, and how much higher it is when the guest stands.
const SEAT := Vector3(-1.70, 0, -5.05)
const STANDING := 1.5
## From the guest's zero point to the middle of the body.
const BODY := Vector3(0, -2.2, 2.75)
## From the door along the window, behind the chairs, and between them to the seat: [place, way in, way out].
const PATH := [[Vector3(-15.5, 0, -9.2), Vector3.ZERO, Vector3(3, 0, 0)], [Vector3(-6.6, 0, -9.2), Vector3(-2.4, 0, 0), Vector3(2.6, 0, 0)], [Vector3(-1.70, 0, -5.05), Vector3(-1.5, 0, -2.4), Vector3.ZERO]]
const STEP := 3.3
## The guest's chair waits pulled out, and is drawn in under the guest: place and turn.
const CHAIR_OUT := [Vector3(0.75, 0, -7.9), -34.0]
const CHAIR_IN := [Vector3(-1.70, 0, -6.95), 0.0]
## In the guest's own space, where he looks towards -Z: hands on the wood, shoulders, and lengths of his arms.
const LEFT_REST := Vector3(-1.80, 0.0, -1.95)
const RIGHT_REST := Vector3(1.80, 0.0, -1.85)
const SHOULDER := Vector3(2.55, 4.3, 2.5)
## The wrist of a hand that hangs down beside the body, for shoulders of 1 (and a hand's breadth more, clear of the clothes), and the point that draws it up and over the edge of the counter.
const HANG := Vector3(2.47, -3.25, 1.90)
const OVER := Vector3(3.2, 3.6, 2.6)
const UPPER := 4.0
## The edge of the counter on the side of the guest.
const EDGE_BEHIND := -2.58
const FORE := 4.2
## A glass of water, always there.
const GLASS := Vector3(-5.14, 0, -0.82)
const MOUTH := Vector3(0.35, 4.6, 0.2)
const BITES := 7
## From the hand that holds the fork to its tines.
const TINES := Vector3(-0.02, -0.30, -1.55)
const SPOON := Vector3(-0.02, -0.24, -1.33)
## Where thumb and fingers meet in a hand that eats without either.
const PINCH := Vector3(-0.13, -0.10, -0.06)
## So many bites are eaten with the fingers.
const BY_HAND := 7
## The inside of a bowl: height and radius.
const BOWL := [Vector2(0.10, 0.42), Vector2(0.27, 0.80), Vector2(0.60, 0.985)]
## Where somebody stands behind the glass, across the window.
const OUTSIDE := 0.665

var plates: Array[Node3D] = []
var guest := Node3D.new()
## What the guest has laid on the counter, and what is left there when the guest has gone.
var belongings := Node3D.new()
var behind: Node3D
## Whether it is left tonight.
var leaves := true
var _salt := Node3D.new()
var who := ""
## Places all over the left hand that must not go through the edge of the counter. The other hand is its mirror.
var _outline: Array[Vector3] = []
## How many pieces have been eaten, and where the food is held, seen from the hand.
var eaten := 0
var tip := TINES
## For each arm: its side, the two halves of its sleeve, and [shoulder, elbow, wrist].
var _hands := []
var _glass: MeshInstance3D
var _second: Array[Node3D] = []
## What has rolled off a plate and lies on the wood.
var _loose: Array[Node3D] = []
var _look: Dictionary
## The guest has fallen asleep: slow breath, no small movements.
var _asleep := 0.0
var _fork_hand: Node3D
var _fork := Looks.fork()
var _fork_home := Transform3D.IDENTITY
var _patting: Tween
var _calm_right: Node3D
var _left: Node3D
## Where the hands have got to on the way to their goals.
var _left_at := LEFT_REST
var _right_at := RIGHT_REST
var _left_goal := LEFT_REST
var _right_goal := RIGHT_REST
var _fork_turn := Vector3.ZERO
var _window: ShaderMaterial
var _chair: Node3D
var _chairs: Array[Node3D] = []
var _trunk: Node3D
var _path := Curve3D.new()
## How far the left and the right arm hang: 1 at the side, 0 on the counter.
var _hang_left := 1.0
var _hang_right := 1.0
## The left hand turns outwards to reach what lies beside the plate.
var _left_turn := 0.0
## 1 while the things move with the left hand, 0 when they lie on the wood.
var _carry := 0.0
var _things_home := Transform3D.IDENTITY
var _where := SEAT
var _yaw := 0.0
var _rise := 0.0
var _lean := 0.0
## Where the legs are in their stride, and how wide the stride is.
var _stride := 0.0
var _pace := 0.0
var _steam: Array[ShaderMaterial] = []
var _tween: Tween
var _time := 0.0
## Only a guest and a chair, without the room: one of many at the feast.
var bare := false
var company: Array[Node3D] = []
## The cook's own right hand with a spoon.
var _mine: Node3D
var _my_sleeve: Node3D
var _napkin: Node3D
var _tumbler: Array[Node3D] = []
var _outside := Vector2(OUTSIDE, 0)


func _ready() -> void:
	if bare:
		_chair = _put(_stool(Shapes.shaded(Wood, {"light_tone": Color("6b3d20"), "dark_tone": Color("351b0c"), "gloss": 0.3})), CHAIR_IN[0])
		add_child(_fork)
		return
	_room()
	_things()
	for spot in PATH:
		_path.add_point(spot[0], spot[1], spot[2])
	_fork_home = _fork.transform
	invite("thomas")
	guest.visible = false


func _put(node: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	node.position += at
	if turn != Vector3.ZERO:
		node.rotation_degrees = turn
	parent.add_child(node)
	return node


# --- The place ----------------------------------------------------------------------------------

## The window stands so far behind the chairs that a guest can walk there. Seen from the cook it is as big as if it were near.
const FAR := 1.40


func _far(at: Vector3) -> Vector3:
	var eye: Vector3 = VIEWS.guest[0]
	return eye + (at - eye) * FAR


func _room() -> void:
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(22.0, 11.0) * FAR
	glass.mesh = quad
	glass.material_override = Shapes.shaded(preload("res://game/shaders/rain.gdshader"), {"picture": preload("res://game/textures/street.webp"), "bright": 0.62})
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put(glass, _far(Vector3(0.6, 1.9, -8.2)))
	_glass = glass
	_window = glass.material_override
	var frame := Shapes.shaded(Wood, {"light_tone": Color("2b1a11"), "dark_tone": Color("170d08"), "gloss": 0.4})
	for x: float in [-6.2, 0.35, 6.9]:
		_put(Shapes.rounded_box(Vector3(0.34 * FAR, 12.0 * FAR, 0.4), 0.05, frame), _far(Vector3(x, 2.0, -7.9)))
	_put(Shapes.rounded_box(Vector3(24.0 * FAR, 0.5 * FAR, 1.0), 0.08, frame), _far(Vector3(0.6, -1.65, -7.9)))
	var panel := Shapes.shaded(Wood, {"light_tone": Color("6a4630"), "dark_tone": Color("3f2618"), "plank": 1.4, "gloss": 0.5})
	_put(Shapes.rounded_box(Vector3(24.0 * FAR, 8.0, 0.4), 0.08, panel), _far(Vector3(0.6, -1.9, -8.2)) - Vector3(0, 4.0, 0))
	var top := Shapes.shaded(Wood, {"light_tone": Color("8a532c"), "dark_tone": Color("4c2812"), "plank": 1.27, "gloss": 0.26})
	_put(Shapes.stack([[8.0, 2.55, 0.25, -0.42], [8.05, 2.60, 0.28, -0.36], [8.05, 2.60, 0.28, -0.07], [8.02, 2.57, 0.26, -0.02], [7.95, 2.50, 0.22, 0.0]], top), Vector3(0, 0, 0.05))
	# The stool beside him: nobody sits there.
	var dark := Shapes.shaded(Wood, {"light_tone": Color("6b3d20"), "dark_tone": Color("351b0c"), "gloss": 0.3})
	for x: float in [5.2, 9.0, -8.75, 0.0]:
		var stool := _put(_stool(dark), Vector3(x, 0, -4.8))
		_chairs.append(stool)
		if x == 0.0:
			_chair = stool
	# A warm lamp over the counter and the neon of the sign on the wet glass.
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffd6ae")
	lamp.light_energy = 3.3
	lamp.spot_range = 15.0
	lamp.spot_angle = 46.0
	lamp.spot_angle_attenuation = 1.3
	# More, and the inside of an empty bowl would shine like a lamp itself.
	lamp.light_specular = 0.12
	add_child(lamp)
	lamp.position = Vector3(0.4, 7.6, 0.2)
	lamp.rotation_degrees = Vector3(-90, 0, 0)
	var neon := OmniLight3D.new()
	neon.light_color = Color("ff7a2a")
	neon.light_energy = 0.7
	neon.omni_range = 9.0
	_put(neon, Vector3(4.6, 3.6, -7.4))
	var street := OmniLight3D.new()
	street.light_color = Color("6f9dff")
	street.light_energy = 0.7
	street.omni_range = 9.0
	_put(street, Vector3(-5.6, 4.6, -6.6))


func _stool(dark: Material) -> Node3D:
	var rail: Array[Vector3] = [Vector3(-1.25, 1.35, 0.45), Vector3(-0.95, 1.55, 0.05), Vector3(0, 1.62, -0.18), Vector3(0.95, 1.55, 0.05), Vector3(1.25, 1.35, 0.45)]
	var stool := Shapes.rope(rail, 0.17, dark)
	var low: Array[Vector3] = [Vector3(-1.1, 0.72, 0.30), Vector3(0, 0.86, -0.12), Vector3(1.1, 0.72, 0.30)]
	stool.add_child(Shapes.rope(low, 0.09, dark))
	for side: float in [-1.0, 1.0]:
		stool.add_child(Shapes.limb(Vector3(side * 1.12, 1.42, 0.30), Vector3(side * 1.0, -2.0, 0.5), 0.10, dark))
	return stool


func _things() -> void:
	for i in 2:
		var at: Vector3 = PLACES[i]
		var linen := Shapes.shaded(Cloth, {"tone": Color("6d6a68")})
		var napkin := _put(Shapes.stack([[0.36, 1.05, 0.05, 0.0], [0.37, 1.06, 0.05, 0.03], [0.36, 1.05, 0.05, 0.045]], linen), at + Vector3(1.62 if i == 1 else -1.62, 0, 0.28), Vector3(0, -3, 0))
		if i == 1:
			_second.append(napkin)
		else:
			_napkin = napkin
	# Forks lie as the cook has laid them. The second one stays where it is.
	_put(_fork, PLACES[0] + Vector3(-1.62, 0.13, -0.05), Vector3(0, 177, 0))
	_second.append(_put(Looks.fork(), PLACES[1] + Vector3(1.62, 0.13, -0.05), Vector3(0, 177, 0)))
	# Water, salt and pepper between the two places.
	var clear := Shapes.paint(Color(0.80, 0.88, 1.0, 0.20), 0.03)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.metallic_specular = 0.9
	clear.rim_enabled = true
	clear.rim = 0.7
	for at: Vector3 in [GLASS]:
		_tumbler.append(_put(Shapes.blob(Vector2(1.5, 1.4), 0.6, 0.3), at + Vector3(0.04, 0.006, 0.04)))
		var side: Array[Vector2] = [Vector2(0, 0.02), Vector2(0.36, 0.02), Vector2(0.42, 0.08), Vector2(0.47, 1.25), Vector2(0.485, 1.27), Vector2(0.47, 1.29), Vector2(0.44, 1.25), Vector2(0.39, 0.12), Vector2(0, 0.10)]
		_tumbler.append(_put(Shapes.lathe(Shapes.smooth(side), clear, 48), at))
		var water: Array[Vector2] = [Vector2(0.43, 0.88), Vector2(0.2, 0.88), Vector2(0, 0.88)]
		var surface := Shapes.paint(Color(0.75, 0.86, 1.0, 0.35), 0.02)
		surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_tumbler.append(_put(Shapes.lathe(PackedVector2Array(water), surface, 40), at))
	var tin := Shapes.shaded(Steel, {"tone": Color("cfc8c1"), "rough": 0.2, "brushing": 0.2})
	add_child(_salt)
	for i in 2:
		var at := Vector3(i * 0.48, 0, i * 0.10)
		Wear.on(Shapes.blob(Vector2(0.8, 0.75), 0.6, 0.3), at + Vector3(0.03, 0.006, 0.03), _salt)
		var jar: Array[Vector2] = [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.19, 0.05), Vector2(0.15, 0.46)]
		Wear.on(Shapes.lathe(Shapes.smooth(jar), Shapes.paint(Color("e6ddcf") if i == 0 else Color("2c211b"), 0.25), 40), at, _salt)
		var cap: Array[Vector2] = [Vector2(0.16, 0.46), Vector2(0.165, 0.52), Vector2(0.12, 0.62), Vector2(0, 0.65)]
		Wear.on(Shapes.lathe(Shapes.smooth(cap), tin, 40), at, _salt)


# --- The guest ----------------------------------------------------------------------------------

## Another guest: other hands, clothes and things, and another street behind the window.
func invite(name: String, leaves_ := true) -> void:
	leaves = leaves_
	if who == name:
		return
	who = name
	_look = Looks.of(who)
	_salt.position = _look.salt
	tip = {"fork": TINES, "spoon": SPOON, "hand": PINCH}[_look.tool]
	for child in guest.get_children():
		child.free()
	_hands.clear()
	belongings.free()
	if behind:
		behind.free()
		behind = null
	var laid := _fork.get_parent()
	_fork.free()
	_fork = Looks.tool(_look.tool)
	_fork.transform = _fork_home
	laid.add_child(_fork)
	_fork.visible = not bare
	if not bare:
		_glass.material_override.set_shader_parameter("picture", _look.street)
	for thing in _second:
		thing.visible = _look.places > 1
	belongings = Looks.belongings(who)
	add_child(belongings)
	_things_home = belongings.transform
	behind = Looks.left(who)
	if behind:
		behind.visible = false
		add_child(behind)
	_make_guest()


func _make_guest() -> void:
	if not guest.is_inside_tree():
		add_child(guest)
	# Every wrist bends in its own way, so every hand has its own paint.
	var skin := Shapes.shaded(preload("res://game/shaders/skin.gdshader"), {"age": _look.age, "gloss": 0.62 if _look.age > 0.5 else 0.55, "young": _look.skin, "nail": _look.nail, "polish": _look.polish if _look.polish else Color(0, 0, 0, 0)})
	_left = Node3D.new()
	_calm_right = Node3D.new()
	_fork_hand = Node3D.new()
	_outline = _outermost(_look.rest)
	# Long fingers must not sink into the wood.
	var lift := maxf(-0.004 - _outline.map(func(p: Vector3) -> float: return p.y).min(), 0.0)
	for i in _outline.size():
		_outline[i].y += lift
	for part in [[_left, _look.rest, 1.0], [_calm_right, _look.rest, -1.0], [_fork_hand, _look.fork, 1.0]]:
		var hand := MeshInstance3D.new()
		hand.mesh = part[1]
		hand.set_surface_override_material(0, skin.duplicate())
		hand.scale.x = part[2]
		hand.position.y = lift if part[0] != _fork_hand else 0.0
		part[0].scale = Vector3.ONE * _look.size
		part[0].add_child(hand)
		guest.add_child(part[0])
	_fork_hand.visible = false
	var held := Looks.tool(_look.tool)
	held.position = Vector3(-0.02, 0.0, 0.05)
	held.rotation_degrees = Vector3(-6, 0, 180 if _look.tool == "fork" else 0)
	_fork_hand.add_child(held)
	if _look.ring:
		_left.add_child(_ring())
	for side: float in [-1.0, 1.0]:
		var half: Vector2 = Arm.measure(_look.rest).half
		if side > 0.0:
			half = half.max(Arm.measure(_look.fork).half)
		var sleeve := Looks.sleeve(who, FORE, half * _look.size)
		guest.add_child(sleeve)
		var upper := Shapes.tube(-0.3, UPPER + 0.2, func(z: float, angle: float) -> float:
			return (0.60 + 0.05 * z + 0.05 * sin(z * 5.0 + sin(angle) * 2.0)) * lerpf(1.0, _look.broad, 0.5), Shapes.shaded(Cloth, {"tone": _look.coat, "knit": Vector2(50, 46) if _look.soft else Vector2.ZERO}), 60, 48)
		# A round elbow closes the seam between the two halves, however the arm bends.
		var elbow := Shapes.ball(0.60 * lerpf(1.0, _look.broad, 0.5) + 0.03, upper.material_override if upper.material_override else upper.mesh.surface_get_material(0))
		upper.add_child(elbow)
		guest.add_child(upper)
		_hands.append([side, sleeve, upper, []])
	_trunk = Looks.body(who)
	guest.add_child(_trunk)
	_place(0.0)


## An old wedding ring on the left hand.
func _ring() -> Node3D:
	var ring := MeshInstance3D.new()
	var band := TorusMesh.new()
	band.inner_radius = 0.108
	band.outer_radius = 0.142
	ring.mesh = band
	ring.material_override = Shapes.shaded(Steel, {"tone": _look.ring, "rough": 0.18, "brushing": 0.1})
	var from := Vector3(-0.168, 0.508, 0.186)
	var to := Vector3(-0.200, 0.441, -0.156)
	ring.position = from.lerp(to, 0.52) + Vector3(0, -0.015, 0)
	ring.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	return ring


## Elbows are found from shoulders and wrists, as in a real arm.
func _place_arms(swing: float) -> void:
	for item in _hands:
		var side: float = item[0]
		var hand: Node3D = _left if side < 0.0 else (_fork_hand if _fork_hand.visible else _calm_right)
		var model: MeshInstance3D = hand.get_child(0)
		var joint := Arm.measure(model.mesh)
		var arm: Vector3 = model.transform * joint.at
		# Where the forearm goes on from the wrist, seen from the hand.
		var along: Vector3 = model.transform.basis * joint.along
		var wrist: Vector3 = hand.transform * arm
		var hang := _hang_left if side < 0.0 else _hang_right
		if hand == _fork_hand:
			hang = 0.0
		if hang > 0.0:
			wrist = _reach(side, wrist, hang, -side * swing)
		# The shoulders go with the body.
		var shoulder := _trunk.transform * (SHOULDER * Vector3(side * _look.broad, 1, 1) - BODY) - Vector3(0, 0.25, -0.05) * _asleep
		var way := wrist - shoulder
		var far := clampf(way.length(), 0.6, UPPER + FORE - 0.02)
		way = way.normalized()
		var share := (UPPER * UPPER - FORE * FORE + far * far) / (2.0 * far)
		var middle := shoulder + way * share
		var elbow := middle + _elbow(side, middle, way, sqrt(maxf(UPPER * UPPER - share * share, 0.0)), wrist, (hand.basis * along).normalized(), hang)
		if hang > 0.0:
			# A raised or hanging hand goes on where the arm ends, so that the cuff never leaves the wrist.
			var ahead := (wrist - elbow).normalized()
			var across := (Vector3.RIGHT - ahead * ahead.x).normalized()
			if not (side < 0.0 and _look.has("hold")):
				# Beside the body the back of the hand looks outwards.
				across = across.rotated(ahead, side * 1.05 * smoothstep(0.3, 1.0, hang))
			var straight := (Basis(across, across.cross(ahead), -ahead) * Basis(Quaternion(along.normalized(), Vector3.BACK).slerp(Quaternion.IDENTITY, 0.35))).get_rotation_quaternion()
			var flat := hand.basis.get_rotation_quaternion()
			hand.basis = Basis(flat.slerp(straight, smoothstep(0.0, 0.45, hang))).scaled(Vector3.ONE * _look.size)
			hand.position = wrist - hand.basis * arm
			# Between the height of the wood and what is under it no finger is nearer than the edge.
			var past := 0.0
			var low := 0.0
			for point in _outline:
				var spot: Vector3 = guest.transform * hand.transform * (point * Vector3(-side, 1, 1))
				var level := smoothstep(0.14, 0.0, spot.y) * smoothstep(-0.80, -0.44, spot.y)
				past = maxf(past, (spot.z - EDGE_BEHIND) * level)
				# And over the wood none goes under it.
				if spot.y > -0.4:
					low = maxf(low, -spot.y * smoothstep(0.2, 0.5, spot.z - EDGE_BEHIND))
			var back := guest.basis.inverse() * Vector3(0, low, -past)
			hand.position += back
			wrist += back
		item[3] = [shoulder, elbow, wrist]
		var sleeve: Node3D = item[1]
		sleeve.set_meta("hand", hand)
		sleeve.transform = Arm.bend(model, model.get_surface_override_material(0), hand.transform * model.transform, elbow)
		var upper: Node3D = item[2]
		upper.transform = Transform3D(Basis.IDENTITY, elbow).looking_at(elbow + (elbow - shoulder), Vector3.RIGHT)


## Which way the elbow goes from the line between shoulder and wrist: every way round is weighed, so that it moves evenly.
func _elbow(side: float, middle: Vector3, way: Vector3, far: float, wrist: Vector3, along: Vector3, hang: float) -> Vector3:
	# On the counter the elbows look down, along the body they look back.
	var pole := Vector3(side * 0.75, -1.0, 0.35).lerp(Vector3(side * 0.45, 0.0, 1.0), hang).normalized()
	if bare:
		# Shoulder to shoulder at the feast: everybody keeps the elbows to themselves.
		pole = Vector3(-side * 0.10, -1.0, 0.75).normalized()
	var u := way.cross(Vector3.UP).normalized()
	var v := u.cross(way)
	var sum := Vector3.ZERO
	var place := guest.transform
	for i in 24:
		var out := u * cos(i * TAU / 24.0) + v * sin(i * TAU / 24.0)
		var cost := (4.0 if bare else 0.9) * (1.0 - out.dot(pole))
		var fore := middle + out * far - wrist
		if hang < 1.0:
			# A wrist bends a little easily and much not at all.
			var bend := along.angle_to(fore)
			var bad := 0.10 * bend * bend + 14.0 * pow(maxf(bend - 0.96, 0.0), 2.0)
			# The sleeve lies on the wood and not in it, and beside the glass and the salt.
			for k in 5:
				var p := place * (wrist + fore * (0.2 + 0.2 * k))
				if p.z > EDGE_BEHIND - 0.1:
					bad += 16.0 * pow(maxf(0.56 - p.y, 0.0), 2.0)
				for thing: Vector3 in [] if bare else [Vector3(GLASS.x, GLASS.z, 1.05), Vector3(_look.salt.x + 0.24, _look.salt.z + 0.05, 0.85)]:
					if p.y < 1.8:
						bad += 5.0 * pow(maxf(thing.z - Vector2(p.x, p.z).distance_to(Vector2(thing.x, thing.y)), 0.0), 2.0)
			cost += bad * (1.0 - hang)
		sum += out * exp(-9.0 * cost)
	return sum.normalized() * far


## The outermost points of a hand in many directions, up to the sleeve.
static func _outermost(mesh: Mesh) -> Array[Vector3]:
	var all: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var some := PackedVector3Array()
	for i in range(0, all.size(), maxi(all.size() / 900, 1)):
		if all[i].z < 1.25:
			some.append(all[i])
	var found := {}
	for i in 40:
		var y := 1.0 - (i + 0.5) / 20.0
		var way := Vector3(cos(i * 2.4) * sqrt(1.0 - y * y), y, sin(i * 2.4) * sqrt(1.0 - y * y))
		var best := some[0]
		for p in some:
			if p.dot(way) > best.dot(way):
				best = p
		found[best] = true
	var points: Array[Vector3] = []
	points.assign(found.keys())
	return points


func _process(delta: float) -> void:
	# An empty chair has nobody to move.
	if _trunk == null or not is_visible_in_tree():
		return
	_time += delta * lerpf(1.0, 0.55, _asleep)
	_place(delta)


## Everything about the body for this moment: where it stands, how it sways, where the hands are.
func _place(delta: float) -> void:
	var swing := sin(_stride) * _pace
	guest.basis = Basis(Vector3.UP, PI + _yaw + 0.05 * swing)
	var up := STANDING * _rise + 0.13 * _pace * cos(_stride * 2.0)
	guest.position = _where + Vector3(0, up, 0) - guest.basis * Vector3(0, 0, BODY.z)
	# He breathes, and his hands never lie quite still.
	var breath := Vector3(0, 0.02 * sin(_time * 1.3) - 0.30 * _asleep, -0.30 * _asleep)
	_trunk.transform = Transform3D(Basis.from_euler(Vector3(-_lean - 0.05 * _asleep - 0.03 * _pace, -0.10 * swing, 0.035 * swing)), BODY + breath)
	Looks.sway(_trunk, swing)
	var sway := Vector3(0.012 * sin(_time * 0.9), 0.010 * maxf(sin(_time * 1.3), 0.0), 0.02 * sin(_time * 0.7))
	# A hand on the counter takes its time.
	var slow := 1.0 - exp(-delta * 7.0) if delta > 0.0 else 1.0
	_left_at = _left_at.lerp(_left_goal + sway, slow)
	_left.position = _left_at
	_right_at = _right_at.lerp(RIGHT_REST - sway, slow)
	_calm_right.position = _right_at
	# Elbows that are kept close turn the fingers inwards.
	var inwards := 0.34 if bare else 0.0
	_left.rotation = Vector3(0, _left_turn + inwards, 0)
	_calm_right.rotation = Vector3(0, -inwards, 0)
	_fork_hand.position = _fork_hand.position.lerp(_right_goal, 1.0 - exp(-delta * 6.5))
	_fork_hand.rotation = _fork_hand.rotation.lerp(_fork_turn, 1.0 - exp(-delta * 8.0))
	_place_arms(swing)
	if _carry > 0.0:
		var home := Transform3D(Basis.IDENTITY, Vector3.ZERO)
		# The fingers close on what they lift.
		var up_to_hand := Vector3(0, 0.16 * _hang_left, 0) if _look.has("hold") else Vector3.ZERO
		var held := guest.transform * Transform3D(_left.basis.orthonormalized(), _left.position + up_to_hand) * _grip().affine_inverse()
		belongings.transform = held.interpolate_with(home, 1.0 - _carry) * _things_home


## The way of a wrist from the side of the body, up along it and over the edge of the counter to its goal.
func _reach(side: float, goal: Vector3, hang: float, swing: float) -> Vector3:
	var from := HANG * Vector3(side * _look.broad, 1, 1) + Vector3(side * 0.55, 0.35 * absf(swing), -1.5 * swing)
	var over := OVER * Vector3(side * _look.broad, 1, 1)
	if side < 0.0:
		# Full hands go higher.
		over.y += 0.9 * _carry
	if side < 0.0 and _look.has("hold"):
		# What is seen on the way is held before the body, clear of the clothes and of the wood.
		# It stays as high while the guest still sits or already sits down.
		from = _look.hold + Vector3(0.10 * swing, 0.06 * absf(swing) + 0.12 * _pace + STANDING * (1.0 - _rise), 0.65 * _pace)
		over = Vector3(lerpf(from.x, goal.x, 0.85), 4.4, -0.3)
	var t := 1.0 - hang
	return from * hang * hang + over * 2.0 * t * hang + goal * t * t


## Where the left hand is, seen from the counter, when it lays the things down.
func _grip() -> Transform3D:
	var seat := Transform3D(Basis(Vector3.UP, PI), SEAT + Vector3(0, 0, -BODY.z).rotated(Vector3.UP, PI))
	return seat * Transform3D(Basis(Vector3.UP, _look.grip_turn), _look.grip)


# --- The feast ----------------------------------------------------------------------------------

## The counter is laid for the cook: no single guest, no fork and napkins, snow behind the glass. And back again.
func lay_feast(on: bool) -> void:
	_window.set_shader_parameter("snow", 1.0 if on else 0.0)
	for thing: Node3D in [_napkin, _fork] + _chairs + _tumbler:
		thing.visible = not on
	for thing in _second:
		thing.visible = not on and _look.places > 1
	_salt.position = Vector3(2.7, 0, 1.75) if on else _look.salt
	if on:
		guest.visible = false
		belongings.visible = false
	else:
		seat([])
		if _mine:
			_mine.queue_free()
			_my_sleeve.queue_free()
			_mine = null


## Who sits opposite the cook, from the left to the right. An empty name is an empty chair.
func seat(names: Array) -> void:
	for one in company:
		one.queue_free()
	company.clear()
	for i in names.size():
		var other: Node3D = get_script().new()
		other.bare = true
		other.position = Vector3((i - (names.size() - 1) / 2.0) * 6.6 - SEAT.x, 0, 0)
		add_child(other)
		company.append(other)
		if names[i] != "":
			other.invite(names[i])
			other._time = i * 1.7
			other.sit()
			other.belongings.visible = false


## The one who speaks leans over a little and lifts a hand from the wood.
func speak(name: String) -> void:
	for one in company:
		if one.who != name:
			continue
		one._say_with_hand()


func _say_with_hand() -> void:
	create_tween().tween_method(func(t: float) -> void:
		_lean = 0.09 * sin(t * PI)
		_left_goal = LEFT_REST + Vector3(0.35, 0.55, -0.25) * sin(t * PI), 0.0, 1.0, 1.7)


## The cook's spoon goes into the bowl and comes back full: `share` of the plate has been eaten then.
func taste(share: float, many: int) -> void:
	var plate := plates[0]
	if _mine == null:
		_take_spoon()
	_mine.visible = true
	var food: Array = plate.get_meta("pieces", []).filter(func(node: Variant) -> bool: return is_instance_valid(node) and node.get_parent() == plate)
	food.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _middle(a).y - 0.4 * _middle(a).length() > _middle(b).y - 0.4 * _middle(b).length())
	var taken := food.slice(0, many)
	var spot := Vector3(0.1, 0.3, 0.1)
	if taken.size():
		spot = _middle(taken[0])
	spot = Vector3(0, minf(spot.y, 0.42), 0) + Vector3(spot.x, 0, spot.z).limit_length(0.45)
	var turn := Basis.from_euler(Vector3(-0.42, 0.30, 0))
	var over := plate.position + spot - turn * SPOON
	var out := Vector3(3.4, -0.4, 8.2)
	var mouth := Vector3(0.75, 2.15, 6.9)
	_mine.transform = Transform3D(turn, out)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_hold_spoon.bind(turn, turn, out, over + Vector3(0, 0.75, 0.35)), 0.0, 1.0, 0.60)
	tween.tween_method(_hold_spoon.bind(turn, turn, over + Vector3(0, 0.75, 0.35), over + Vector3(0, 0.06, 0)), 0.0, 1.0, 0.32)
	tween.tween_callback(func() -> void:
		for i in taken.size():
			taken[i].reparent(_mine, true)
			create_tween().tween_property(taken[i], "position", SPOON + Vector3(0.05 * (i % 2) - 0.02, 0.10 + 0.05 * i, 0.10 * (i % 3) - 0.08) + _off(taken[i]), 0.25)
		_emptier(plate, share)
		bitten.emit())
	tween.tween_interval(0.28)
	var level := Basis.from_euler(Vector3(0.05, 0.35, 0))
	tween.tween_method(_hold_spoon.bind(turn, level, over + Vector3(0, 0.06, 0), over + Vector3(0.1, 1.0, 0.6)), 0.0, 1.0, 0.45)
	tween.tween_method(_hold_spoon.bind(level, level, over + Vector3(0.1, 1.0, 0.6), mouth), 0.0, 1.0, 0.65)
	await tween.finished
	for node: Node3D in taken:
		node.queue_free()
	_mine.visible = false
	_my_sleeve.visible = false


func _hold_spoon(t: float, a: Basis, b: Basis, from: Vector3, to: Vector3) -> void:
	_mine.transform = Transform3D(Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), t)), from.lerp(to, t))
	var hand: MeshInstance3D = _mine.get_child(0)
	_my_sleeve.visible = true
	_my_sleeve.transform = Arm.bend(hand, hand.get_surface_override_material(0), _mine.transform, Vector3(3.3, 1.0, 7.0)).translated_local(Vector3(0, 0, Arm.MOUTH + 0.22))


func _take_spoon() -> void:
	_mine = Node3D.new()
	add_child(_mine)
	var hand := MeshInstance3D.new()
	hand.mesh = preload("res://game/models/leo_right_hand.res")
	hand.set_surface_override_material(0, Shapes.shaded(preload("res://game/shaders/skin.gdshader")))
	_mine.add_child(hand)
	var spoon := Looks.tool("spoon")
	spoon.position = Vector3(-0.02, 0.0, 0.05)
	spoon.rotation_degrees = Vector3(-6, 0, 0)
	_mine.add_child(spoon)
	_my_sleeve = Hands.sleeve(Shapes.shaded(Cloth), Shapes.shaded(Cloth, {"tone": Color("a59c9c")}))
	add_child(_my_sleeve)


# --- What happens -------------------------------------------------------------------------------

func see(camera: Camera3D, view: String, seconds := 0.0) -> void:
	var to: Array = VIEWS[view]
	var by := behind.position if view == "behind" and behind else Vector3.ZERO
	var target := global_transform * Transform3D(Basis.IDENTITY, to[0] + by).looking_at(to[1] + by)
	if _tween:
		_tween.kill()
	if seconds <= 0.0:
		camera.global_transform = target
		camera.fov = to[2]
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(camera, "global_position", target.origin, seconds)
	_tween.tween_property(camera, "quaternion", target.basis.get_rotation_quaternion(), seconds)
	_tween.tween_property(camera, "fov", to[2], seconds)


## Nobody here yet.
func clear() -> void:
	_fork.reparent(self, false)
	_fork.transform = _fork_home
	for plate in plates:
		plate.queue_free()
	plates.clear()
	for piece in _loose:
		piece.queue_free()
	_loose.clear()
	_steam.clear()
	guest.visible = false
	belongings.visible = false
	_asleep = 0.0
	_carry = 0.0
	_chair.position = CHAIR_OUT[0]
	_chair.rotation_degrees.y = CHAIR_OUT[1]
	_window.set_shader_parameter("passer", Vector3.ZERO)
	_window.set_shader_parameter("drawn", 0.0)
	if behind:
		behind.visible = false
	_fork.visible = true
	_fork_hand.visible = false
	_calm_right.visible = true


## Somebody goes by behind the wet glass, towards the door.
func pass_by(seconds: float) -> void:
	_window.set_shader_parameter("hat", 1.0 if _look.brim else 0.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_window.set_shader_parameter("passer", Vector3(lerpf(1.05, -0.12, t), 0.012 * absf(sin(t * 16.0)), 1.0)), 0.0, 1.0, seconds)
	tween.tween_callback(func() -> void: _window.set_shader_parameter("passer", Vector3.ZERO))
	await tween.finished


## A step of the way between the door and the seat, 0 to 1.
func _walk(way: float, yaw: float) -> void:
	var long := _path.get_baked_length()
	_where = _path.sample_baked(long * way, true)
	_yaw = yaw
	_stride = long * way / STEP * PI


## The guest comes along the window, turns in between the chairs, sits down and lays the things on the counter.
func come() -> void:
	guest.visible = true
	_rise = 1.0
	_hang_left = 1.0
	_hang_right = 1.0
	_left_goal = _look.grip
	_left_turn = _look.grip_turn
	_carry = 1.0
	belongings.visible = _look.in_hand
	_chair.position = CHAIR_OUT[0]
	_chair.rotation_degrees.y = CHAIR_OUT[1]
	_pace = 1.0
	_walk(0.0, PI / 2.0)
	_place(0.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		# He slows down before the seat.
		var way := minf(t * (1.6 - 0.6 * t * t), 1.0)
		_pace = smoothstep(1.0, 0.72, t)
		_walk(way, PI / 2.0 * smoothstep(1.0, 0.62, way)), 0.0, 1.0, _look.walk)
	# Down onto the chair, leaning on the right hand.
	tween.tween_callback(func() -> void: _draw_chair(CHAIR_IN, 0.9))
	tween.tween_property(self, "_rise", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(func(t: float) -> void: _lean = 0.13 * sin(t * PI), 0.0, 1.0, 1.2)
	tween.parallel().tween_property(self, "_hang_right", 0.0, 0.85).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_callback(func() -> void: belongings.visible = true).set_delay(0.55)
	tween.parallel().tween_property(self, "_hang_left", 0.0, 1.0).set_delay(0.30 if _look.in_hand else 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.30)
	tween.tween_property(self, "_carry", 0.0, 0.15)
	tween.tween_callback(_let_go)
	tween.tween_interval(0.75)
	await tween.finished


func _draw_chair(to: Array, seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_chair, "position", to[0], seconds)
	tween.tween_property(_chair, "rotation_degrees:y", to[1], seconds)


## The hand rises from the things and goes back to its place.
func _let_go() -> void:
	belongings.transform = _things_home
	if behind:
		behind.visible = leaves and _look.left_early
	var from := _left_goal
	create_tween().tween_property(self, "_left_turn", 0.0, 0.6)
	create_tween().tween_method(func(t: float) -> void:
		_left_goal = from.lerp(LEFT_REST, t) + Vector3(0, 1.05 * sin(t * PI), 0), 0.0, 1.0, 0.6)


## Already at the table, for the second half of the night.
func sit() -> void:
	guest.visible = true
	belongings.visible = true
	belongings.transform = _things_home
	if behind:
		behind.visible = leaves and _look.left_early
	_chair.position = CHAIR_IN[0]
	_chair.rotation_degrees.y = CHAIR_IN[1]
	_where = SEAT
	_yaw = 0.0
	_rise = 0.0
	_pace = 0.0
	_carry = 0.0
	_hang_left = 0.0
	_hang_right = 0.0
	_left_turn = 0.0
	_left_goal = LEFT_REST
	_place(0.0)


## Takes the things, stands up, turns to the door and goes. What is forgotten stays.
func leave() -> void:
	_fork_hand.visible = false
	_calm_right.visible = true
	_right_at = RIGHT_REST
	_asleep = 0.0
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		# Up first, over the salt, and then down on the things.
		_left_goal = LEFT_REST.lerp(_look.grip, smoothstep(0.0, 1.0, t)) + Vector3(0, 1.7 * sin(pow(t, 0.75) * PI), 0)
		_left_turn = _look.grip_turn * t, 0.0, 1.0, 0.7)
	tween.tween_interval(0.35)
	# What stays has lain under the things.
	tween.tween_callback(func() -> void:
		if behind:
			behind.visible = leaves)
	tween.tween_property(self, "_carry", 1.0, 0.12)
	tween.tween_property(self, "_hang_left", 1.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_callback(func() -> void:
		belongings.visible = _look.in_hand
		_draw_chair(CHAIR_OUT, 0.8)).set_delay(0.85)
	tween.parallel().tween_property(self, "_rise", 1.0, 1.0).set_delay(0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_method(func(t: float) -> void: _lean = 0.15 * sin(t * PI), 0.0, 1.0, 1.2).set_delay(0.35)
	tween.parallel().tween_property(self, "_hang_right", 1.0, 0.8).set_delay(0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float) -> void:
		var way := t * t * (1.6 - 0.6 * t)
		_pace = smoothstep(0.0, 0.3, t)
		_walk(1.0 - way, -PI / 2.0 * smoothstep(0.08, 0.50, t)), 0.0, 1.0, _look.walk * 0.95)
	await tween.finished
	guest.visible = false
	belongings.visible = false


## The hand with the ring pats the empty place beside him.
func point_beside() -> void:
	var tween := create_tween()
	_patting = tween
	tween.tween_callback(func() -> void: _left_goal = Vector3(-2.50, 0.25, -2.2))
	tween.tween_interval(0.5)
	for i in 2:
		tween.tween_callback(func() -> void: _left_goal = Vector3(-2.50, 0.0, -2.2))
		tween.tween_interval(0.28)
		tween.tween_callback(func() -> void: _left_goal = Vector3(-2.50, 0.20, -2.2))
		tween.tween_interval(0.28)
	tween.tween_callback(func() -> void: _left_goal = LEFT_REST)


## The fingers drum on the wood: a song without a guitar.
func drum() -> void:
	var tween := create_tween()
	for i in 10:
		var strong := i % 4 == 0
		tween.tween_callback(func() -> void: _left_goal = LEFT_REST + Vector3(0, 0.34 if strong else 0.20, 0.05))
		tween.tween_interval(0.13)
		tween.tween_callback(func() -> void:
			_left_goal = LEFT_REST + Vector3(0, 0.01, 0)
			tapped.emit())
		tween.tween_interval(0.23 if i % 4 < 3 else 0.36)
	tween.tween_callback(func() -> void: _left_goal = LEFT_REST)


## Somebody stops outside, under the neon, and looks in.
func stand_outside(place := Vector2(OUTSIDE, 0)) -> void:
	_outside = place
	_window.set_shader_parameter("hat", 0.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_window.set_shader_parameter("passer", Vector3(lerpf(1.05, place.x, t), place.y + 0.012 * absf(sin(t * 9.0)) * (1.0 - t), 1.0)), 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished


func nod() -> void:
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_window.set_shader_parameter("passer", Vector3(_outside.x, _outside.y - 0.020 * maxf(sin(t * TAU), 0.0), 1.0)), 0.0, 1.0, 1.0)


## He goes away and leaves something that he has drawn on the glass with a finger.
func go_away() -> void:
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _window.set_shader_parameter("drawn", t), 0.0, 1.0, 1.6)
	tween.tween_method(func(t: float) -> void:
		_window.set_shader_parameter("passer", Vector3(lerpf(OUTSIDE, 1.08, t), 0.012 * absf(sin(t * 9.0)), 1.0)), 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: _window.set_shader_parameter("passer", Vector3.ZERO))
	await tween.finished


## The red lamp of the recorder.
func record(on: bool) -> void:
	var lamp: MeshInstance3D = belongings.get_node("recorder/lamp")
	lamp.material_override.albedo_color = Color("ff3b2a") if on else Color("4a1512")


## The hands draw together for a moment: the question was too near.
func flinch() -> void:
	var tween := create_tween()
	tween.tween_callback(func() -> void: _left_goal = LEFT_REST + Vector3(0.75, 0.0, 0.35))
	tween.tween_interval(1.8)
	tween.tween_callback(func() -> void: _left_goal = LEFT_REST)


## Puts a served dish, exactly as it was made, before him or before the empty stool.
func serve(plate: Node3D, place: int, from_above := true) -> void:
	if _patting:
		_patting.kill()
		_left_goal = LEFT_REST
	add_child(plate)
	plates.append(plate)
	plate.position = PLACES[place]
	plate.rotation.y = 0.25 * place
	var quad := QuadMesh.new()
	quad.size = Vector2(1.7, 2.5) if place < 2 else Vector2(1.4, 1.5)
	for i in 2:
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		var paint := Shapes.shaded(preload("res://game/shaders/steam.gdshader"), {"seed": place * 5.1 + i * 2.7, "strength": 1.0})
		puff.material_override = paint
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.position = Vector3((i - 0.5) * 0.4, 1.5, -0.1 - i * 0.2)
		puff.rotation_degrees.x = -14
		plate.add_child(puff)
		_steam.append(paint)
	if from_above:
		plate.position += Vector3(0, 0.9, 1.6)
		create_tween().tween_property(plate, "position", PLACES[place], 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Everything cools down in the end.
func cool(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		for paint in _steam:
			paint.set_shader_parameter("strength", t), 1.0, 0.0, seconds)


## The guest eats what was really cut, bite after bite. What is refused goes to the rim: onion that
## was asked not to be there at once, raw and huge pieces in the end. `appetite` is how much is eaten,
## `keep` are pieces that the guest leaves on purpose.
func eat(appetite := 1.0, keep: Array = []) -> void:
	var plate := plates[0]
	var food: Array[Node3D] = []
	var picked: Array[Node3D] = []
	var left: Array[Node3D] = []
	for node: Node3D in plate.get_meta("pieces", []):
		if node in keep:
			continue
		var why: String = node.get_meta("why", "")
		(food if why == "" else picked if why == "hated" else left).append(node)
	food.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _middle(a).y > _middle(b).y)
	var eggs: Array = plate.get_meta("eggs", [])
	var forkfuls := ceili(eggs.size() * 3 * appetite)
	var bites := BITES if eggs.is_empty() else clampi(forkfuls, 3, 9)
	var count := ceili(food.size() * appetite)
	if _look.tool == "hand":
		count = mini(count, BY_HAND)
		bites = count
	eaten = 0
	_calm_right.visible = false
	_fork.visible = false
	_fork_hand.visible = true
	_fork_hand.position = RIGHT_REST + Vector3(0, 0.95 if plate.get_meta("deep", false) else 0.6, 0)
	if picked.size():
		await _pick_out(plate, picked)
	for bite in bites:
		var share := float(bite + 1) / bites
		var egg: Node3D = eggs[bite / 3] if bite < forkfuls else null
		var spot := Vector3(cos(bite * 2.4) * 0.4, 0.2, sin(bite * 2.4) * 0.4)
		if egg:
			# With an egg goes what lies on it or near it.
			spot = egg.transform * egg.next_bite()
			food.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _middle(a).distance_to(spot) < _middle(b).distance_to(spot))
		var taken: Array[Node3D] = []
		while eaten < ceili(count * share) and food.size():
			taken.append(food.pop_front())
			eaten += 1
		if egg == null and taken.size():
			spot = _middle(taken[0])
		await _bite_at(plate, spot, taken, egg)
		if eggs.is_empty():
			_emptier(plate, share)
		bitten.emit()
	_push_aside(plate, left, 0.5, picked.size())


## Pieces that the guest has kept find their places on the plate, one after another.
func arrange(nodes: Array, spots: Array) -> void:
	var plate := plates[0]
	var here := guest.global_transform.affine_inverse() * plate.global_transform
	_fork_turn = Vector3(-0.16, 0.42, 0)
	for i in mini(nodes.size(), spots.size()):
		var node: Node3D = nodes[i]
		var spot: Vector3 = spots[i] + Vector3(0, 0.085 + _half_height(node), 0)
		_right_goal = here * (_middle(node) + Vector3(0, 0.06, 0)) - Basis.from_euler(_fork_turn) * tip * _look.size
		await get_tree().create_timer(0.34).timeout
		_right_goal = here * (spot + Vector3(0, 0.08, 0)) - Basis.from_euler(_fork_turn) * tip * _look.size
		create_tween().tween_property(node, "position", spot + _off(node), 0.30).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.34).timeout


## The last spaghetti become a word. She writes it upside down, so that the cook can read it.
func write_more() -> void:
	var plate := plates[0]
	var word := Wear.more()
	word.position = Vector3(0, 0.125, 0.02)
	word.scale = Vector3.ONE * 0.92
	plate.add_child(word)
	for letter: Node3D in word.get_children():
		letter.visible = false
	var here := guest.global_transform.affine_inverse() * plate.global_transform
	_fork_turn = Vector3(-0.16, 0.42, 0)
	for i in word.get_child_count():
		var letter: Node3D = word.get_child(i)
		for way: Vector3 in [Vector3(-0.15, 0.12, -0.15), Vector3(0.15, 0.12, 0.15)]:
			_right_goal = here * (word.position + letter.position + way) - Basis.from_euler(_fork_turn) * tip * _look.size
			await get_tree().create_timer(0.34).timeout
		letter.visible = true


## Everything that is left but `keep` goes into the helmet. Returns how many pieces that is.
func pack(keep: Array) -> int:
	var plate := plates[0]
	var helmet: Node3D = belongings.get_node("helmet")
	var count := 0
	for node: Variant in plate.get_meta("pieces", []):
		if not is_instance_valid(node) or node in keep or node.is_queued_for_deletion() or node.get_parent() != plate:
			continue
		node.reparent(helmet, true)
		var angle := count * 2.4
		var out := 0.42 * sqrt((count % 7) / 7.0)
		var to := Vector3(cos(angle) * out, 0.32 + 0.20 * (count / 7), sin(angle) * out) + _off(node)
		var from: Vector3 = node.position
		var hop := create_tween()
		hop.tween_interval(0.10 * count)
		hop.tween_method(func(t: float) -> void: node.position = from.lerp(to, t) + Vector3(0, 1.3 * sin(t * PI), 0), 0.0, 1.0, 0.5)
		hop.tween_callback(func() -> void: tapped.emit())
		count += 1
	await get_tree().create_timer(0.10 * count + 0.6).timeout
	return count


## The cook has eaten the plate that stood beside.
func empty_second() -> void:
	var plate := plates[1]
	for node: Node3D in plate.get_meta("pieces", []):
		node.queue_free()
	plate.set_meta("pieces", [])
	_emptier(plate, 1.0)


## The fork is laid down on the plate: enough. `beside`: on the napkin, when the plate has something to say.
func lay_fork(beside := false) -> void:
	if _look.tool == "hand":
		_right_goal = RIGHT_REST + Vector3(0, 0.3, 0)
		await get_tree().create_timer(0.45).timeout
		_right_at = _fork_hand.position
		_fork_hand.visible = false
		_calm_right.visible = true
		return
	if beside:
		_right_goal.y += 0.55
		await get_tree().create_timer(0.25).timeout
		_right_goal = RIGHT_REST + Vector3(0, 0.45, 0)
		_fork_turn = Vector3(0, 0.25, 0)
		await get_tree().create_timer(0.75).timeout
		_right_at = _fork_hand.position
		_fork_hand.visible = false
		_calm_right.visible = true
		_fork.visible = true
		return
	var plate := plates[0]
	_right_goal = guest.global_transform.affine_inverse() * plate.global_transform * (Vector3(-0.95, 0.42, -0.10) if plate.get_meta("deep", false) else Vector3(-0.55, 0, 0.2)) - tip * _look.size + Vector3(0, 0.15, 0)
	_fork_turn = Vector3(0, 0.25, 0)
	await get_tree().create_timer(0.75).timeout
	_right_at = _fork_hand.position
	_fork_hand.visible = false
	_calm_right.visible = true
	_fork.visible = true
	_fork.reparent(plate, false)
	# Tines on the bottom of the plate, the neck over its rim.
	var end := Vector3(0.12, 0.19, 0.30)
	var way := Vector3(-0.80, 0.13, -0.62).normalized()
	if plate.get_meta("deep", false):
		# Over the high rim of a bowl.
		end = Vector3(0.10, 0.30, 0.10)
		way = Vector3(-0.80, 0.42, -0.62).normalized()
	_fork.transform = Transform3D(Basis.IDENTITY, end + way * 1.58).looking_at(end, Vector3.UP)


## The fork pushes what the guest does not eat over to the rim, before the first bite.
func _pick_out(plate: Node3D, picked: Array[Node3D]) -> void:
	var here := guest.global_transform.affine_inverse() * plate.global_transform
	_fork_turn = Vector3(-0.16, 0.42, 0)
	for turn in 2:
		_right_goal = here * Vector3(0.05, 0.22, -0.15 + turn * 0.3) - Basis.from_euler(_fork_turn) * tip * _look.size
		await get_tree().create_timer(0.60).timeout
		var half := picked.slice(0, ceili(picked.size() / 2.0)) if turn == 0 else picked.slice(ceili(picked.size() / 2.0))
		_push_aside(plate, half, 0.55, 0 if turn == 0 else ceili(picked.size() / 2.0))
		_right_goal = here * Vector3(0.62, 0.26, 0.35 + turn * 0.25) - Basis.from_euler(_fork_turn) * tip * _look.size
		await get_tree().create_timer(0.62).timeout


## Asleep with the fork in the hand. The bite that was on it drops and rolls away over the counter.
func doze() -> void:
	var plate := plates[0]
	var rest: Array = plate.get_meta("pieces", []).filter(func(node: Variant) -> bool: return is_instance_valid(node) and node.get_parent() == plate and node.get_meta("why") == "")
	# A tomato rolls best.
	rest.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.get_meta("kind") == "tomato" and b.get_meta("kind") != "tomato")
	var here := guest.global_transform.affine_inverse() * plate.global_transform
	var last: Node3D = rest[0] if rest.size() else null
	_fork_turn = Vector3(-0.22, 0.42, 0)
	_right_goal = here * (_middle(last) if last else Vector3(0.2, 0.2, 0)) - Basis.from_euler(_fork_turn) * tip * _look.size
	await get_tree().create_timer(0.75).timeout
	if last:
		last.reparent(_fork_hand, true)
		create_tween().tween_property(last, "position", tip + Vector3(0, 0.12, 0.02) + _off(last), 0.25)
	# Half way up the hand forgets where it was going.
	_fork_turn = Vector3(0.16, 0.45, 0)
	_right_goal = here * Vector3(0.45, 1.45, -0.55) - Basis.from_euler(_fork_turn) * tip * _look.size
	await get_tree().create_timer(1.5).timeout
	var sleep := create_tween().set_parallel()
	sleep.tween_property(self, "_asleep", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Then it sinks to the wood beside the plate, still holding the fork.
	var bed := Vector3(0.62, 0.40, -2.05)
	var from := _right_goal
	sleep.tween_method(func(t: float) -> void: _right_goal = from.lerp(bed, t), 0.0, 1.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sleep.tween_property(self, "_fork_turn", Vector3(-0.02, 0.30, -0.35), 2.0)
	await get_tree().create_timer(0.9).timeout
	if last:
		await _roll(last, Vector3(0.62, 0, 1.55))
	await get_tree().create_timer(1.2).timeout


func wake() -> void:
	create_tween().tween_property(self, "_asleep", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_right_goal += Vector3(0, 0.5, 0.2)


## The phone lights up and creeps over the wood.
func ring() -> void:
	var phone: Node3D = belongings.get_node("phone")
	var screen: Node3D = phone.get_node("screen")
	screen.visible = true
	var home := phone.rotation.y
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var on := 1.0 if fmod(t, 0.75) < 0.5 else 0.0
		phone.rotation.y = home + (0.014 * sin(t * 90.0) + 0.02 * t) * on, 0.0, 1.25, 1.25)
	tween.tween_interval(3.0)
	tween.tween_callback(func() -> void: screen.visible = false)


## A piece falls, bounces once and rolls. It always touches the wood with its lowest corner, whatever its shape.
func _roll(piece: Node3D, to: Vector3) -> void:
	piece.reparent(self, true)
	_loose.append(piece)
	var centre: Vector3 = piece.get_meta("centre", Vector3.ZERO)
	var size := piece.transform.basis.get_scale().x
	var start := _middle(piece)
	var first := piece.transform.basis.orthonormalized()
	var corners: PackedVector3Array = piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var way := Vector3(to.x - start.x, 0, to.z - start.z)
	var axis := Vector3.UP.cross(way.normalized())
	var height := start.y
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var turned := Basis(axis, way.length() / 0.30 * t) * first
		var low := 0.0
		for corner in corners:
			low = minf(low, (turned * (corner - centre)).y * size)
		var air := maxf(1.0 - pow(t / 0.22, 2.0), 0.0) * (height + low) if t < 0.22 else 0.16 * maxf(sin((t - 0.22) / 0.16 * PI), 0.0) if t < 0.38 else 0.0
		var middle := Vector3(start.x + way.x * t, air - low, start.z + way.z * t)
		piece.transform = Transform3D(turned.scaled(Vector3.ONE * size), middle - turned * centre * size), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tween.finished


## A piece keeps the zero point of its vegetable, which lies far from its own middle.
static func _off(node: Node3D) -> Vector3:
	return node.transform.basis * -node.get_meta("centre", Vector3.ZERO)


## How far a piece reaches below its middle, as it lies now.
static func _half_height(node: Node3D) -> float:
	var low := 0.0
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = child.get_aabb()
		var place: Transform3D = node.global_transform.affine_inverse() * child.global_transform
		for i in 8:
			low = minf(low, (node.transform.basis * (place * box.get_endpoint(i) - node.get_meta("centre", Vector3.ZERO))).y)
	return minf(-low, 0.3)


static func _middle(node: Node3D) -> Vector3:
	return node.position - _off(node)


func _bite_at(plate: Node3D, spot: Vector3, taken: Array[Node3D], egg: Node3D = null) -> void:
	if plate.get_meta("deep", false):
		# Spoon and fingers stay clear of the rim.
		spot = Vector3(0, spot.y, 0) + (Vector3(spot.x, 0, spot.z)).limit_length(0.42)
	var here := guest.global_transform.affine_inverse() * plate.global_transform * spot
	# Over the rim of a bowl the hand is held higher.
	_fork_turn = Vector3(-0.50 if plate.get_meta("deep", false) else -0.22, 0.42, 0)
	_right_goal = here - Basis.from_euler(_fork_turn) * tip * _look.size + Vector3(0, 0.45, 0)
	await get_tree().create_timer(0.50).timeout
	_right_goal.y -= 0.40
	await get_tree().create_timer(0.35).timeout
	# The fork turns in the fingers and winds the strands up.
	var twirl := _twirl(plate)
	if egg:
		twirl = egg.bite()
		_wipe(plate, spot, 0.28)
		_fork_hand.add_child(twirl)
		twirl.position = tip + Vector3(0, 0.07, 0.08)
		twirl.rotation = Vector3(0.12, 0.4, 0)
		twirl.scale = egg.scale * 0.9
	elif twirl:
		twirl.scale = Vector3.ONE * 0.2
		create_tween().tween_property(twirl, "scale", Vector3.ONE, 0.45)
	for i in taken.size():
		taken[i].reparent(_fork_hand, true)
		create_tween().tween_property(taken[i], "position", tip + Vector3(0.03 * i, 0.10 + 0.05 * (i % 2), 0.10 * (i % 3) - 0.05) + _off(taken[i]), 0.30)
	for roll: float in [0.45, -0.25]:
		_fork_turn.z = roll
		_right_goal = here - Basis.from_euler(_fork_turn) * tip * _look.size + Vector3(0, 0.05, 0)
		await get_tree().create_timer(0.24).timeout
	_fork_turn = Vector3(0.30, 0.55, 0)
	_right_goal = MOUTH - Basis.from_euler(_fork_turn) * tip * _look.size
	await get_tree().create_timer(0.72).timeout
	for node in taken:
		node.queue_free()
	if twirl:
		twirl.queue_free()
	await get_tree().create_timer(0.12).timeout


## A few strands wound round the fork.
func _twirl(plate: Node3D) -> Node3D:
	var strands: Array = plate.get_meta("strands", [])
	if strands.is_empty():
		return null
	var many: MultiMesh = strands[0].multimesh
	var places: Array[Transform3D] = []
	for i in 7:
		places.append(Transform3D(Basis.from_euler(Vector3(1.35 + 0.2 * sin(i * 2.0), i * 0.9, 0.15 * cos(i * 3.0))).scaled_local(Vector3(0.17, 0.5, 0.17)), Vector3(0, 0, 0.05 * i - 0.12)))
	var tones: Array[Color] = [Color("d9ab5e"), Color("d08a3e"), Color("cc7a3a")]
	var ball := Shapes.crowd(many.mesh, places, strands[0].material_override, tones)
	ball.position = tip + Vector3(0, 0.02, 0.12)
	_fork_hand.add_child(ball)
	return ball


## The nest gets lower, the sauce thinner, until only a red trace is left.
func _emptier(plate: Node3D, share: float) -> void:
	for strand: MultiMeshInstance3D in plate.get_meta("strands", []):
		var all := strand.multimesh.instance_count
		strand.multimesh.visible_instance_count = 0 if share >= 1.0 else int(all * (1.0 - share))
	var sauce: Node3D = plate.get_meta("sauce") if plate.has_meta("sauce") else null
	if sauce:
		sauce.scale = Vector3(lerpf(1.0, 0.42, share * share), lerpf(1.0, 0.02, share), lerpf(1.0, 0.30, share * share))
		sauce.position = Vector3(0.12, 0.073, -0.08) * share
	if share >= 1.0 and sauce:
		# A few red traces are all that is left.
		sauce.visible = false
		for spot in [[Vector2(1.5, 1.3), Vector3(0.05, 0.077, 0.0), 20.0, 0.30], [Vector2(1.1, 0.30), Vector3(-0.10, 0.079, 0.34), -24.0, 0.42], [Vector2(0.9, 0.22), Vector3(0.22, 0.081, -0.36), 14.0, 0.42]]:
			var film := Shapes.blob(spot[0], 1.0, 0.25)
			film.material_override.set_shader_parameter("tone", Color(0.62, 0.10, 0.03, spot[3]))
			film.position = spot[1]
			film.rotation_degrees.y = spot[2]
			plate.add_child(film)
	for node: Variant in plate.get_meta("toppings", []):
		if share >= 0.45 and is_instance_valid(node):
			node.visible = false
	for node: Variant in plate.get_meta("cream", []):
		if not is_instance_valid(node):
			continue
		node.scale = Vector3.ONE * maxf(1.0 - share * 1.6, 0.0)
		node.visible = share < 0.6
	var broth: Node3D = plate.get_meta("broth") if plate.has_meta("broth") else null
	if broth == null:
		return
	# The soup goes down, and what swims in it goes down with it.
	if not plate.has_meta("full"):
		plate.set_meta("full", broth.position.y)
	var full: float = plate.get_meta("full")
	var level := lerpf(full, BOWL[0].x + 0.02, share)
	var narrow := _bowl_at(level) / _bowl_at(full)
	broth.position.y = level
	broth.scale = Vector3(narrow, 1, narrow)
	broth.visible = share < 1.0
	if share >= 1.0:
		# A red trace is left at the very bottom.
		for spot in [[Vector2(0.95, 0.40), Vector3(0.03, 0.118, 0.05), 24.0, 0.40], [Vector2(0.60, 0.42), Vector3(-0.06, 0.119, -0.02), -38.0, 0.36], [Vector2(0.30, 0.12), Vector3(0.24, 0.13, 0.24), 40.0, 0.45]]:
			var film := Shapes.blob(spot[0], 1.0, 0.25)
			film.material_override.set_shader_parameter("tone", Color(0.62, 0.10, 0.03, spot[3]))
			film.position = spot[1]
			film.rotation_degrees.y = spot[2]
			plate.add_child(film)
	for node: Variant in plate.get_meta("pieces", []) + plate.get_meta("cream", []):
		if not is_instance_valid(node) or node.get_parent() != plate:
			continue
		if not node.has_meta("home"):
			node.set_meta("home", _middle(node))
		var home: Vector3 = node.get_meta("home")
		node.position = Vector3(home.x * narrow, maxf(home.y - full + level, 0.20), home.z * narrow) + _off(node)


static func _bowl_at(height: float) -> float:
	for i in range(1, BOWL.size()):
		if height <= BOWL[i].x or i == BOWL.size() - 1:
			return lerpf(BOWL[i - 1].y, BOWL[i].y, clampf((height - BOWL[i - 1].x) / (BOWL[i].x - BOWL[i - 1].x), 0.0, 1.0))
	return 1.0


## Herbs go together with the bite they lay on.
func _wipe(plate: Node3D, spot: Vector3, around: float) -> void:
	for node: MultiMeshInstance3D in plate.get_meta("toppings", []):
		for i in node.multimesh.instance_count:
			var at := node.multimesh.get_instance_transform(i)
			if Vector2(at.origin.x - spot.x, at.origin.z - spot.z).length() < around:
				node.multimesh.set_instance_transform(i, at.scaled_local(Vector3.ONE * 0.001))


## Raw and huge pieces are laid in a row on the rim, where the cook cannot miss them.
func _push_aside(plate: Node3D, left: Array[Node3D], seconds: float, before := 0) -> void:
	for i in left.size():
		var place := i + before
		var angle := 0.55 + place * 0.30
		var out := 0.80 if place < 12 else 0.55
		if plate.get_meta("deep", false):
			out = 0.62 if place < 12 else 0.30
		var goal := Vector3(cos(angle) * out, 0.30 if plate.get_meta("deep", false) else 0.17, sin(angle) * out) + _off(left[i])
		create_tween().tween_property(left[i], "position", goal, seconds).set_trans(Tween.TRANS_SINE)
