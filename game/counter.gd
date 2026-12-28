extends Node3D
## The other side of the kitchen: a wooden counter at the window, where the guest sits. The top is at y = 0,
## the cook looks towards -Z, the guest faces the cook. Faces are never shown: hands, clothes and things tell enough, see looks.gd.

signal bitten

const Shapes := preload("res://game/shapes.gd")
const Looks := preload("res://game/looks.gd")
const Wood := preload("res://game/shaders/wood.gdshader")
const Steel := preload("res://game/shaders/steel.gdshader")
const Cloth := preload("res://game/shaders/cloth.gdshader")

## Position, what it looks at, how wide it sees.
const VIEWS := {
	"empty": [Vector3(0.35, 3.05, 6.5), Vector3(0.35, 0.95, -1.6), 40.0],
	"guest": [Vector3(0.10, 3.45, 5.70), Vector3(0.10, 0.72, -0.9), 41.0],
	"first": [Vector3(-1.70, 3.10, 3.05), Vector3(-1.70, 0.15, 0.55), 40.0],
	"second": [Vector3(2.10, 2.55, 3.55), Vector3(2.10, 0.35, 0.40), 42.0],
	"badge": [Vector3(1.75, 2.75, 3.35), Vector3(1.75, 0.0, 0.95), 34.0],
}
const PLACES := [Vector3(-1.70, 0, 0.75), Vector3(2.10, 0, 0.75)]
const SEAT := Vector3(-1.70, 0, -2.3)
## In the guest's own space, where he looks towards -Z: hands on the wood, shoulders, and lengths of his arms.
const LEFT_REST := Vector3(-1.80, 0.0, -1.95)
const RIGHT_REST := Vector3(1.80, 0.0, -1.85)
const SHOULDER := Vector3(2.55, 4.3, 2.5)
const UPPER := 4.0
const FORE := 3.5
## A point on the forearm of tools/pose_hands.py, where the sleeve begins.
const REST_ARM := Vector3(-0.42, 0.47, 2.22)
const FORK_ARM := Vector3(0.62, 0.62, 2.18)
const MOUTH := Vector3(0.35, 4.6, 0.2)
const BITES := 7
const BADGE := Vector3(2.30, 0, 1.22)
## From the hand that holds the fork to its tines.
const TINES := Vector3(-0.02, -0.30, -1.55)

var plates: Array[Node3D] = []
var guest := Node3D.new()
## What the guest has laid on the counter, and what is left there when the guest has gone.
var belongings := Node3D.new()
var badge: Node3D
var who := ""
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
var _left_goal := LEFT_REST
var _right_goal := RIGHT_REST
var _fork_turn := Vector3.ZERO
var _down := 1.0
var _steam: Array[ShaderMaterial] = []
var _tween: Tween
var _time := 0.0


func _ready() -> void:
	_room()
	_things()
	invite("thomas")
	_fork_home = _fork.transform
	guest.visible = false


func _put(node: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO, parent: Node3D = self) -> Node3D:
	node.position += at
	if turn != Vector3.ZERO:
		node.rotation_degrees = turn
	parent.add_child(node)
	return node


# --- The place ----------------------------------------------------------------------------------

func _room() -> void:
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(22.0, 11.0)
	glass.mesh = quad
	glass.material_override = Shapes.shaded(preload("res://game/shaders/rain.gdshader"), {"picture": preload("res://game/textures/street.webp"), "bright": 0.62})
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_put(glass, Vector3(0.6, 1.9, -8.2))
	_glass = glass
	var frame := Shapes.shaded(Wood, {"light_tone": Color("2b1a11"), "dark_tone": Color("170d08"), "gloss": 0.4})
	for x: float in [-6.2, 0.35, 6.9]:
		_put(Shapes.rounded_box(Vector3(0.34, 12.0, 0.4), 0.05, frame), Vector3(x, 2.0, -7.9))
	_put(Shapes.rounded_box(Vector3(24.0, 0.5, 1.5), 0.08, frame), Vector3(0.6, -1.65, -7.6))
	var top := Shapes.shaded(Wood, {"light_tone": Color("8a532c"), "dark_tone": Color("4c2812"), "plank": 1.27, "gloss": 0.26})
	_put(Shapes.stack([[8.0, 2.55, 0.25, -0.42], [8.05, 2.60, 0.28, -0.36], [8.05, 2.60, 0.28, -0.07], [8.02, 2.57, 0.26, -0.02], [7.95, 2.50, 0.22, 0.0]], top), Vector3(0, 0, 0.05))
	# The stool beside him: nobody sits there.
	var dark := Shapes.shaded(Wood, {"light_tone": Color("6b3d20"), "dark_tone": Color("351b0c"), "gloss": 0.3})
	for x: float in [2.35, 6.2, -6.6]:
		var rail: Array[Vector3] = [Vector3(-1.25, 1.35, 0.45), Vector3(-0.95, 1.55, 0.05), Vector3(0, 1.62, -0.18), Vector3(0.95, 1.55, 0.05), Vector3(1.25, 1.35, 0.45)]
		var stool := _put(Shapes.rope(rail, 0.17, dark), Vector3(x, 0, -4.6))
		var low: Array[Vector3] = [Vector3(-1.1, 0.72, 0.30), Vector3(0, 0.86, -0.12), Vector3(1.1, 0.72, 0.30)]
		stool.add_child(Shapes.rope(low, 0.09, dark))
		for side: float in [-1.0, 1.0]:
			stool.add_child(Shapes.limb(Vector3(side * 1.12, 1.42, 0.30), Vector3(side * 1.0, -2.0, 0.5), 0.10, dark))
	# A warm lamp over the counter and the neon of the sign on the wet glass.
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffc58a")
	lamp.light_energy = 5.0
	lamp.spot_range = 15.0
	lamp.spot_angle = 46.0
	lamp.spot_angle_attenuation = 1.3
	lamp.light_specular = 0.7
	add_child(lamp)
	lamp.position = Vector3(0.4, 7.6, 0.2)
	lamp.rotation_degrees = Vector3(-90, 0, 0)
	var neon := OmniLight3D.new()
	neon.light_color = Color("ff7a2a")
	neon.light_energy = 2.6
	neon.omni_range = 9.0
	_put(neon, Vector3(4.6, 3.6, -6.4))
	var street := OmniLight3D.new()
	street.light_color = Color("6f9dff")
	street.light_energy = 2.4
	street.omni_range = 9.0
	_put(street, Vector3(-5.6, 3.8, -6.2))


func _things() -> void:
	for i in 2:
		var at: Vector3 = PLACES[i]
		var linen := Shapes.shaded(Cloth, {"tone": Color("6d6a68")})
		var napkin := _put(Shapes.stack([[0.36, 1.05, 0.05, 0.0], [0.37, 1.06, 0.05, 0.03], [0.36, 1.05, 0.05, 0.045]], linen), at + Vector3(1.62 if i == 1 else -1.62, 0, 0.28), Vector3(0, -3, 0))
		if i == 1:
			_second.append(napkin)
	# Forks lie as the cook has laid them. The second one stays where it is.
	_put(_fork, PLACES[0] + Vector3(-1.62, 0.13, -0.05), Vector3(0, 177, 0))
	_second.append(_put(Looks.fork(), PLACES[1] + Vector3(1.62, 0.13, -0.05), Vector3(0, 177, 0)))
	# Water, salt and pepper between the two places.
	var clear := Shapes.paint(Color(0.80, 0.88, 1.0, 0.20), 0.03)
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.metallic_specular = 0.9
	clear.rim_enabled = true
	clear.rim = 0.7
	for at: Vector3 in [Vector3(-4.25, 0, -0.55)]:
		_put(Shapes.blob(Vector2(1.5, 1.4), 0.6, 0.3), at + Vector3(0.04, 0.006, 0.04))
		var side: Array[Vector2] = [Vector2(0, 0.02), Vector2(0.36, 0.02), Vector2(0.42, 0.08), Vector2(0.47, 1.25), Vector2(0.485, 1.27), Vector2(0.47, 1.29), Vector2(0.44, 1.25), Vector2(0.39, 0.12), Vector2(0, 0.10)]
		_put(Shapes.lathe(Shapes.smooth(side), clear, 48), at)
		var water: Array[Vector2] = [Vector2(0.43, 0.88), Vector2(0.2, 0.88), Vector2(0, 0.88)]
		var surface := Shapes.paint(Color(0.75, 0.86, 1.0, 0.35), 0.02)
		surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_put(Shapes.lathe(PackedVector2Array(water), surface, 40), at)
	var tin := Shapes.shaded(Steel, {"tone": Color("cfc8c1"), "rough": 0.2, "brushing": 0.2})
	for i in 2:
		var at := Vector3(1.55 + i * 0.48, 0, -1.75 + i * 0.10)
		_put(Shapes.blob(Vector2(0.8, 0.75), 0.6, 0.3), at + Vector3(0.03, 0.006, 0.03))
		var jar: Array[Vector2] = [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.19, 0.05), Vector2(0.15, 0.46)]
		_put(Shapes.lathe(Shapes.smooth(jar), Shapes.paint(Color("e6ddcf") if i == 0 else Color("2c211b"), 0.25), 40), at)
		var cap: Array[Vector2] = [Vector2(0.16, 0.46), Vector2(0.165, 0.52), Vector2(0.12, 0.62), Vector2(0, 0.65)]
		_put(Shapes.lathe(Shapes.smooth(cap), tin, 40), at)


# --- The guest ----------------------------------------------------------------------------------

## Another guest: other hands, clothes and things, and another street behind the window.
func invite(name: String) -> void:
	if who == name:
		return
	who = name
	_look = Looks.GUESTS[who]
	for child in guest.get_children():
		child.free()
	_hands.clear()
	belongings.free()
	if badge:
		badge.free()
		badge = null
	_glass.material_override.set_shader_parameter("picture", _look.street)
	for thing in _second:
		thing.visible = _look.places > 1
	belongings = Looks.belongings(who)
	add_child(belongings)
	if who == "emma":
		badge = _put(Looks.badge(), BADGE, Vector3(0, 9, 0))
	_make_guest()


func _make_guest() -> void:
	guest.position = SEAT
	guest.rotation.y = PI
	if not guest.is_inside_tree():
		add_child(guest)
	var skin := Shapes.shaded(preload("res://game/shaders/skin.gdshader"), {"age": _look.age, "gloss": 0.62 if _look.age > 0.5 else 0.55})
	_left = Node3D.new()
	_calm_right = Node3D.new()
	_fork_hand = Node3D.new()
	for part in [[_left, _look.rest, 1.0], [_calm_right, _look.rest, -1.0], [_fork_hand, _look.fork, 1.0]]:
		var hand := MeshInstance3D.new()
		hand.mesh = part[1]
		hand.set_surface_override_material(0, skin)
		hand.scale.x = part[2]
		part[0].scale = Vector3.ONE * _look.size
		part[0].add_child(hand)
		guest.add_child(part[0])
	_fork_hand.visible = false
	var held := Looks.fork()
	held.position = Vector3(-0.02, 0.0, 0.05)
	held.rotation_degrees = Vector3(-6, 0, 180)
	_fork_hand.add_child(held)
	if _look.ring:
		_left.add_child(_ring())
	for side: float in [-1.0, 1.0]:
		var sleeve := Looks.sleeve(who, FORE)
		guest.add_child(sleeve)
		var upper := Shapes.tube(-0.3, UPPER + 0.2, func(z: float, angle: float) -> float:
			return (0.60 + 0.05 * z + 0.05 * sin(z * 5.0 + sin(angle) * 2.0)) * lerpf(1.0, _look.broad, 0.5), Shapes.shaded(Cloth, {"tone": _look.coat, "knit": Vector2(50, 46) if who == "emma" else Vector2.ZERO}), 60, 48)
		guest.add_child(upper)
		_hands.append([side, sleeve, upper])
	guest.add_child(Looks.body(who))
	_place_arms()


## An old wedding ring on the left hand.
func _ring() -> Node3D:
	var ring := MeshInstance3D.new()
	var band := TorusMesh.new()
	band.inner_radius = 0.108
	band.outer_radius = 0.142
	ring.mesh = band
	ring.material_override = Shapes.shaded(Steel, {"tone": Color("e0a94a"), "rough": 0.18, "brushing": 0.1})
	var from := Vector3(-0.168, 0.508, 0.186)
	var to := Vector3(-0.200, 0.441, -0.156)
	ring.position = from.lerp(to, 0.52) + Vector3(0, -0.015, 0)
	ring.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	return ring


## Elbows are found from shoulders and wrists, as in a real arm.
func _place_arms() -> void:
	for item in _hands:
		var side: float = item[0]
		var hand: Node3D = _left if side < 0.0 else (_fork_hand if _fork_hand.visible else _calm_right)
		var arm := REST_ARM if side < 0.0 else (FORK_ARM if _fork_hand.visible else REST_ARM * Vector3(-1, 1, 1))
		var wrist: Vector3 = hand.transform * arm
		var shoulder := SHOULDER * Vector3(side * _look.broad, 1, 1) - Vector3(0, 0.55, 0.25) * _asleep
		var way := wrist - shoulder
		var far := clampf(way.length(), 0.6, UPPER + FORE - 0.02)
		way = way.normalized()
		var along := (UPPER * UPPER - FORE * FORE + far * far) / (2.0 * far)
		var pole := Vector3(side * 0.55, -1.0, 0.35)
		var out := (pole - way * pole.dot(way)).normalized()
		var elbow := shoulder + way * along + out * sqrt(maxf(UPPER * UPPER - along * along, 0.0))
		var sleeve: Node3D = item[1]
		sleeve.transform = Transform3D(Basis.IDENTITY, wrist).looking_at(wrist + (wrist - elbow), Vector3.UP)
		var upper: Node3D = item[2]
		upper.transform = Transform3D(Basis.IDENTITY, elbow).looking_at(elbow + (elbow - shoulder), Vector3.RIGHT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta * lerpf(1.0, 0.55, _asleep)
	# He breathes, and his hands never lie quite still.
	var sway := Vector3(0.012 * sin(_time * 0.9), 0.010 * maxf(sin(_time * 1.3), 0.0), 0.02 * sin(_time * 0.7))
	var hidden := Vector3(0, -2.4, 2.9)
	var rise := Vector3(0, 0.9 * sin(clampf(_down, 0.0, 1.0) * PI), 0)
	var ease := 1.0 - exp(-delta * 7.0)
	_left.position = _left.position.lerp(_left_goal + hidden * _down + rise + sway, ease)
	_calm_right.position = _calm_right.position.lerp(RIGHT_REST + hidden * _down + rise - sway, ease)
	_fork_hand.position = _fork_hand.position.lerp(_right_goal, 1.0 - exp(-delta * 6.5))
	_fork_hand.rotation = _fork_hand.rotation.lerp(_fork_turn, 1.0 - exp(-delta * 8.0))
	guest.get_child(-1).position = Vector3(0, -2.2 + 0.02 * sin(_time * 1.3) - 0.30 * _asleep, 2.75 - 0.30 * _asleep)
	guest.get_child(-1).rotation.x = -0.05 * _asleep
	_place_arms()


# --- What happens -------------------------------------------------------------------------------

func see(camera: Camera3D, view: String, seconds := 0.0) -> void:
	var to: Array = VIEWS[view]
	var target := global_transform * Transform3D(Basis.IDENTITY, to[0]).looking_at(to[1])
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
	if badge:
		badge.visible = false
	_fork.visible = true
	_fork_hand.visible = false
	_calm_right.visible = true


## He walks along the window, sits down and lays his hands on the counter.
func come() -> void:
	guest.visible = true
	_down = 1.0
	_left_goal = LEFT_REST
	_left.position = LEFT_REST + Vector3(0, -2.4, 2.9)
	_calm_right.position = RIGHT_REST + Vector3(0, -2.4, 2.9)
	guest.position = SEAT + Vector3(-9.0, 0, -0.9)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		guest.position = SEAT + Vector3(-9.0 * (1.0 - t), 0.10 * absf(sin(t * PI * 4.0)), -0.9 * (1.0 - smoothstep(0.7, 1.0, t))), 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		belongings.visible = true
		belongings.position.y = 1.2
		if badge:
			badge.visible = true
			badge.position.y = 1.2
			create_tween().tween_property(badge, "position:y", 0.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		create_tween().tween_property(belongings, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN))
	tween.tween_interval(0.5)
	tween.tween_property(self, "_down", 0.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


## Already at the table, for the second half of the night.
func sit() -> void:
	guest.visible = true
	belongings.visible = true
	belongings.position.y = 0.0
	if badge:
		badge.visible = true
		badge.position.y = 0.0
	guest.position = SEAT
	_down = 0.0
	_left_goal = LEFT_REST
	_left.position = LEFT_REST
	_calm_right.position = RIGHT_REST


func leave() -> void:
	_fork_hand.visible = false
	_calm_right.visible = true
	_calm_right.position = RIGHT_REST
	_left_goal = LEFT_REST
	_asleep = 0.0
	var tween := create_tween()
	tween.tween_property(self, "_down", 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: belongings.visible = false)
	tween.tween_interval(0.3)
	tween.tween_method(func(t: float) -> void:
		guest.position = SEAT + Vector3(-9.0 * t, 0.10 * absf(sin(t * PI * 4.0)), -0.9 * smoothstep(0.0, 0.3, t)), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
	guest.visible = false


## The hand with the ring pats the empty place beside him.
func point_beside() -> void:
	var tween := create_tween()
	_patting = tween
	tween.tween_callback(func() -> void: _left_goal = Vector3(-2.75, 0.25, -2.2))
	tween.tween_interval(0.5)
	for i in 2:
		tween.tween_callback(func() -> void: _left_goal = Vector3(-2.75, 0.0, -2.2))
		tween.tween_interval(0.28)
		tween.tween_callback(func() -> void: _left_goal = Vector3(-2.75, 0.20, -2.2))
		tween.tween_interval(0.28)
	tween.tween_callback(func() -> void: _left_goal = LEFT_REST)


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
	quad.size = Vector2(1.7, 2.5)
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
## was asked not to be there at once, raw and huge pieces in the end. `appetite` is how much is eaten.
func eat(appetite := 1.0) -> void:
	var plate := plates[0]
	var food: Array[Node3D] = []
	var picked: Array[Node3D] = []
	var left: Array[Node3D] = []
	for node: Node3D in plate.get_meta("pieces", []):
		var why: String = node.get_meta("why", "")
		(food if why == "" else picked if why == "hated" else left).append(node)
	food.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _middle(a).y > _middle(b).y)
	var eggs: Array = plate.get_meta("eggs", [])
	var forkfuls := ceili(eggs.size() * 3 * appetite)
	var bites := BITES if eggs.is_empty() else clampi(forkfuls, 3, 5)
	var count := ceili(food.size() * appetite)
	var eaten := 0
	_calm_right.visible = false
	_fork.visible = false
	_fork_hand.visible = true
	_fork_hand.position = RIGHT_REST + Vector3(0, 0.6, 0)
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


## The fork is laid down on the plate: enough.
func lay_fork() -> void:
	var plate := plates[0]
	_right_goal = guest.global_transform.affine_inverse() * plate.global_transform * Vector3(-0.55, 0, 0.2) - TINES * _look.size + Vector3(0, 0.15, 0)
	_fork_turn = Vector3(0, 0.25, 0)
	await get_tree().create_timer(0.75).timeout
	_calm_right.position = _fork_hand.position
	_fork_hand.visible = false
	_calm_right.visible = true
	_fork.visible = true
	_fork.reparent(plate, false)
	# Tines on the bottom of the plate, the neck over its rim.
	var tip := Vector3(0.12, 0.19, 0.30)
	var way := Vector3(-0.80, 0.13, -0.62).normalized()
	_fork.transform = Transform3D(Basis.IDENTITY, tip + way * 1.58).looking_at(tip, Vector3.UP)


## The fork pushes what the guest does not eat over to the rim, before the first bite.
func _pick_out(plate: Node3D, picked: Array[Node3D]) -> void:
	var here := guest.global_transform.affine_inverse() * plate.global_transform
	_fork_turn = Vector3(-0.16, 0.42, 0)
	for turn in 2:
		_right_goal = here * Vector3(0.05, 0.22, -0.15 + turn * 0.3) - Basis.from_euler(_fork_turn) * TINES * _look.size
		await get_tree().create_timer(0.60).timeout
		var half := picked.slice(0, ceili(picked.size() / 2.0)) if turn == 0 else picked.slice(ceili(picked.size() / 2.0))
		_push_aside(plate, half, 0.55, 0 if turn == 0 else ceili(picked.size() / 2.0))
		_right_goal = here * Vector3(0.62, 0.26, 0.35 + turn * 0.25) - Basis.from_euler(_fork_turn) * TINES * _look.size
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
	_right_goal = here * (_middle(last) if last else Vector3(0.2, 0.2, 0)) - Basis.from_euler(_fork_turn) * TINES * _look.size
	await get_tree().create_timer(0.75).timeout
	if last:
		last.reparent(_fork_hand, true)
		create_tween().tween_property(last, "position", TINES + Vector3(0, 0.12, 0.02) + _off(last), 0.25)
	# Half way up the hand forgets where it was going.
	_fork_turn = Vector3(0.16, 0.45, 0)
	_right_goal = here * Vector3(0.45, 1.45, -0.55) - Basis.from_euler(_fork_turn) * TINES * _look.size
	await get_tree().create_timer(1.5).timeout
	var sleep := create_tween().set_parallel()
	sleep.tween_property(self, "_asleep", 1.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Then it sinks to the wood beside the plate, still holding the fork.
	var bed := Vector3(0.62, 0.30, -2.05)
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


static func _middle(node: Node3D) -> Vector3:
	return node.position - _off(node)


func _bite_at(plate: Node3D, spot: Vector3, taken: Array[Node3D], egg: Node3D = null) -> void:
	var here := guest.global_transform.affine_inverse() * plate.global_transform * spot
	_fork_turn = Vector3(-0.22, 0.42, 0)
	_right_goal = here - Basis.from_euler(_fork_turn) * TINES * _look.size + Vector3(0, 0.45, 0)
	await get_tree().create_timer(0.50).timeout
	_right_goal.y -= 0.40
	await get_tree().create_timer(0.35).timeout
	# The fork turns in the fingers and winds the strands up.
	var twirl := _twirl(plate)
	if egg:
		twirl = egg.bite()
		_wipe(plate, spot, 0.28)
		_fork_hand.add_child(twirl)
		twirl.position = TINES + Vector3(0, 0.07, 0.08)
		twirl.rotation = Vector3(0.12, 0.4, 0)
		twirl.scale = egg.scale * 0.9
	elif twirl:
		twirl.scale = Vector3.ONE * 0.2
		create_tween().tween_property(twirl, "scale", Vector3.ONE, 0.45)
	for i in taken.size():
		taken[i].reparent(_fork_hand, true)
		create_tween().tween_property(taken[i], "position", TINES + Vector3(0.03 * i, 0.10 + 0.05 * (i % 2), 0.10 * (i % 3) - 0.05) + _off(taken[i]), 0.30)
	for roll: float in [0.45, -0.25]:
		_fork_turn.z = roll
		_right_goal = here - Basis.from_euler(_fork_turn) * TINES * _look.size + Vector3(0, 0.05, 0)
		await get_tree().create_timer(0.24).timeout
	_fork_turn = Vector3(0.30, 0.55, 0)
	_right_goal = MOUTH - Basis.from_euler(_fork_turn) * TINES * _look.size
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
	ball.position = TINES + Vector3(0, 0.02, 0.12)
	_fork_hand.add_child(ball)
	return ball


## The nest gets lower, the sauce thinner, until only a red trace is left.
func _emptier(plate: Node3D, share: float) -> void:
	for strand: MultiMeshInstance3D in plate.get_meta("strands", []):
		var all := strand.multimesh.instance_count
		strand.multimesh.visible_instance_count = 0 if share >= 1.0 else int(all * (1.0 - share))
	var sauce: Node3D = plate.get_meta("sauce", null)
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
	for node: Node3D in plate.get_meta("toppings", []):
		if share >= 0.45:
			node.visible = false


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
		var goal := Vector3(cos(angle) * out, 0.17, sin(angle) * out) + _off(left[i])
		create_tween().tween_property(left[i], "position", goal, seconds).set_trans(Tween.TRANS_SINE)
