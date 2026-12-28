extends RefCounted
## What a guest at the counter looks like: clothes and the things laid beside the plate. Faces are never shown.
## Everything is a formula. The body stands at the guest's own zero point and looks towards -Z.

const Shapes := preload("res://game/shapes.gd")
const Steel := preload("res://game/shaders/steel.gdshader")
const Cloth := preload("res://game/shaders/cloth.gdshader")
const Wear := preload("res://game/wear.gd")
const Arm := preload("res://game/arm.gd")
const Letters := preload("res://game/fonts/Nunito-ExtraBold.ttf")

## `size` is that of the hands, `broad` that of the shoulders, `age` is for the skin. `places`: how many are laid.
## `skin`: its colour in linear light, `polish`: of the nails. `tool`: what the guest eats with. `wear`: clothes, see wear.gd; `cuff` shows under the sleeve.
## `left_early`: what stays behind has lain there from the beginning. `brim`: a hat is seen through the wet glass.
## `grip`, `grip_turn`: the left hand on the things it lays down, in the guest's own space; `in_hand`: they are seen on the way; `hold`: where the wrist is then; `walk`: seconds from the door.
const GUESTS := {
	"thomas": {"rest": preload("res://game/models/thomas_left_hand.res"), "fork": preload("res://game/models/thomas_right_hand.res"), "street": preload("res://game/textures/street.webp"),
		"size": 1.0, "broad": 1.0, "age": 1.0, "ring": Color("e0a94a"), "coat": Color("2a303c"), "places": 2, "brim": true,
		"grip": Vector3(-5.85, 1.22, -0.72), "grip_turn": 0.62, "in_hand": true, "hold": Vector3(-2.5, 0.70, 0.45), "walk": 3.3},
	"emma": {"salt": Vector3(4.60, 0, -2.00), "rest": preload("res://game/models/emma_left_hand.res"), "fork": preload("res://game/models/emma_right_hand.res"), "street": preload("res://game/textures/hospital.webp"),
		"size": 0.88, "broad": 0.84, "age": 0.0, "coat": Color("85704f"), "soft": true, "places": 1, "left_early": true,
		"grip": Vector3(-4.65, 0.12, -2.20), "grip_turn": 0.42, "in_hand": false, "walk": 2.9},
	"emma2": {"like": "emma", "coat": Color("c08a2c"), "wear": {"shirt": Color("c08a2c"), "knit": true, "legs": Color("39465e")}, "grip": Vector3(-4.33, 0.13, -2.05)},
	"sofi": {"like": "emma", "street": preload("res://game/textures/dark.webp"), "size": 0.90, "skin": Vector3(0.93, 0.64, 0.53), "polish": Color("2a2c38"), "soft": false, "coat": Color("d9d2c4"), "cuff": Color("ebe5da"),
		"wear": {"shirt": Color("2b2d36"), "over": Color("d9d2c4"), "lapel": Color("ebe5da"), "legs": Color("3b4660")}, "extra": "pendant", "grip": Vector3(-4.43, 0.14, -1.95)},
	"mei": {"like": "emma", "street": preload("res://game/textures/campus.webp"), "size": 0.84, "broad": 0.80, "skin": Vector3(0.91, 0.62, 0.46), "polish": Color("e58aa6"), "coat": Color("8a7cc4"),
		"wear": {"shirt": Color("8a7cc4"), "legs": Color("2f3340")}, "extra": "hoodie", "grip": Vector3(-4.13, 0.14, -1.95), "left_early": false, "walk": 2.7},
	"leo": {"like": "thomas", "street": preload("res://game/textures/station.webp"), "rest": preload("res://game/models/leo_left_hand.res"), "fork": preload("res://game/models/leo_right_hand.res"), "age": 0.0, "broad": 0.94, "skin": Vector3(0.36, 0.175, 0.105), "nail": Vector3(0.66, 0.40, 0.31), "ring": Color("cfd3da"),
		"coat": Color("45628a"), "cuff": Color("d98a35"), "wear": {"shirt": Color("d98a35"), "over": Color("45628a"), "lapel": Color("5a7aa6"), "legs": Color("23252c")}, "extra": "guitar", "tool": "spoon", "places": 1, "brim": false,
		"grip": Vector3(-4.28, 0.58, -1.75), "grip_turn": 0.42, "in_hand": false, "walk": 3.0},
	"nora": {"like": "emma", "street": preload("res://game/textures/tower.webp"), "size": 0.89, "broad": 0.86, "skin": Vector3(0.74, 0.44, 0.31), "polish": Color("8a1a30"), "soft": false, "coat": Color("7a2438"), "cuff": Color("23222a"),
		"wear": {"shirt": Color("23222a"), "over": Color("7a2438"), "lapel": Color("8f2f45"), "legs": Color("23222a")}, "extra": "turtle", "salt": Vector3(4.25, 0, -2.10), "grip": Vector3(-4.23, 0.14, -1.95), "left_early": false, "walk": 3.0},
	"oscar": {"like": "thomas", "street": preload("res://game/textures/taxi.webp"), "rest": preload("res://game/models/oscar_left_hand.res"), "fork": preload("res://game/models/oscar_right_hand.res"), "size": 1.06, "broad": 1.06, "age": 0.35, "skin": Vector3(0.84, 0.50, 0.38),
		"coat": Color("5a3524"), "cuff": Color("3a4a44"), "wear": {"shirt": Color("7d8f86"), "over": Color("5a3524"), "lapel": Color("6d4430"), "legs": Color("2b3140"), "belly": 0.30}, "tool": "spoon", "places": 1, "brim": false, "ring": null,
		"grip": Vector3(-4.08, 0.56, -1.75), "grip_turn": 0.42, "in_hand": false, "walk": 3.4},
	"aya": {"like": "emma", "street": preload("res://game/textures/hill.webp"), "fork": preload("res://game/models/aya_right_hand.res"), "size": 0.86, "skin": Vector3(0.74, 0.43, 0.285), "polish": Color("f2c230"), "soft": false, "coat": Color("1b8f88"), "cuff": Color("22262c"),
		"wear": {"shirt": Color("22262c"), "over": Color("1b8f88"), "edge": Color("22262c"), "open": 0.0, "stripe": Color("f3f0dc"), "legs": Color("22262c")}, "tool": "hand", "grip": Vector3(-4.16, 1.08, -1.75), "left_early": false, "walk": 2.4},
}


## Everything about a guest, with what is taken over from another one filled in.
static func of(who: String) -> Dictionary:
	var look: Dictionary = GUESTS[who]
	var whole := {"skin": Vector3(0.90, 0.585, 0.465), "polish": null, "nail": Vector3(1.0, 0.66, 0.56), "ring": null, "tool": "fork", "soft": false, "brim": false, "left_early": false, "salt": Vector3(-0.02, 0, 1.00), "cuff": Color("a39c90")}
	if look.has("like"):
		whole.merge(of(look.like), true)
		# The hands of the later guests go where the salt stood.
		whole.salt = Vector3(4.10, 0, -1.75)
		if not look.get("in_hand", true):
			whole.erase("hold")
	whole.merge(look, true)
	return whole


static func body(who: String) -> Node3D:
	var trunk := Node3D.new()
	trunk.position = Vector3(0, -2.2, 2.75)
	var look := of(who)
	if look.has("wear"):
		Wear.dress(trunk, look)
	elif who == "emma":
		_scrubs(trunk, Shapes.shaded(Cloth, {"tone": GUESTS[who].coat, "knit": Vector2(72, 66)}))
	else:
		_coat(trunk, Shapes.shaded(Cloth, {"tone": GUESTS[who].coat}))
	return trunk


## What a guest lays on the counter and takes away again.
static func belongings(who: String) -> Node3D:
	if who == "emma":
		return _stethoscope()
	return _hat() if who == "thomas" else Wear.things(who)


## What is left behind, or null.
static func left(who: String) -> Node3D:
	return badge() if who == "emma" else Wear.left(who)


## A felt hat that has seen some rain: a crease along the crown, two pinches in front, the brim turned down before the eyes.
static func _hat() -> Node3D:
	var hat := Node3D.new()
	var felt := Shapes.shaded(Cloth, {"tone": Color("5c4a3e")})
	var brim := func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var under := v > 0.5
		var t := 1.0 - absf(v * 2.0 - 1.0)
		var r := lerpf(1.02, 1.78, t)
		var y := 0.13 + t * t * (0.13 * pow(sin(angle), 2.0) - 0.10 * maxf(cos(angle), 0.0) + 0.10 * maxf(-cos(angle), 0.0))
		return Vector3(cos(angle) * r * 1.08, y - (0.035 if under else 0.0), sin(angle) * r * 0.94)
	hat.add_child(sheet(brim, felt, 96, 30))
	var crown := func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var side := minf(v / 0.62, 1.0)
		var over := clampf((v - 0.62) / 0.38, 0.0, 1.0)
		var r := (1.08 - 0.20 * side) * cos(over * PI / 2)
		var x := cos(angle) * r * 1.10
		var z := sin(angle) * r * 0.92
		var y := 0.12 + side * 1.02 + 0.26 * sin(over * PI / 2)
		# The crease, and the pinches on both sides of the front.
		y -= 0.34 * smoothstep(0.55, 1.0, v) * exp(-pow(z / 0.30, 2.0)) * smoothstep(-1.1, -0.3, x)
		z *= 1.0 - 0.30 * exp(-pow((x - 0.62) / 0.30, 2.0)) * smoothstep(0.25, 0.75, v)
		return Vector3(x, y, z)
	hat.add_child(sheet(crown, felt, 96, 70))
	var band := func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var r := 1.10 - 0.055 * v + 0.012 * sin(v * PI)
		return Vector3(cos(angle) * r * 1.10, 0.14 + v * 0.27, sin(angle) * r * 0.93)
	hat.add_child(sheet(band, Shapes.shaded(Cloth, {"tone": Color("17110f")}), 96, 6))
	hat.scale = Vector3.ONE * 0.90
	hat.add_child(Shapes.blob(Vector2(4.8, 4.2), 0.8, 0.5))
	hat.get_child(-1).position = Vector3(0.05, 0.01, 0.1)
	hat.position = Vector3(4.45, 0, -1.25)
	hat.rotation_degrees.y = -118
	return hat


## Where the legs begin to swing.
const HIP := 0.1


## Everything of cloth that hangs over the legs goes with them. Leans are what stride() gives.
static func sway(trunk: Node3D, swing: float) -> void:
	var legs: Array = trunk.get_meta("legs", [])
	for i in legs.size():
		legs[i].rotation.x = swing * (0.42 if i == 0 else -0.42)
	if not trunk.has_meta("cloth"):
		var paints := []
		for node in trunk.get_children():
			if node is MeshInstance3D and node.material_override is ShaderMaterial and node.material_override.shader == Cloth and not node.material_override in paints:
				paints.append(node.material_override)
		trunk.set_meta("cloth", paints)
	var lean := stride(swing)
	for paint: ShaderMaterial in trunk.get_meta("cloth"):
		paint.set_shader_parameter("stride", lean)


static func stride(swing: float) -> Vector3:
	return Vector3(-tan(swing * 0.42), tan(swing * 0.42), HIP)


## The same as cloth.gdshader does, for the checks.
static func swayed(p: Vector3, lean: Vector3) -> Vector3:
	var much := lerpf(lean.x, lean.y, smoothstep(-0.45, 0.45, p.x)) * maxf(lean.z - p.y, 0.0)
	return p + Vector3(0, 0, minf(much, 0.0) * smoothstep(0.0, 0.40, -p.z) + maxf(much, 0.0) * smoothstep(0.0, 0.40, p.z))


## Trousers, seen only while the guest walks. The body moves them: see sway().
static func _legs(trunk: Node3D, tone: Color, apart: float, thick: float) -> void:
	var cloth := Shapes.shaded(Cloth, {"tone": tone})
	var legs := []
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		var tube := Shapes.tube(-0.05, 6.5, func(z: float, angle: float) -> float:
			return thick * (1.0 - 0.045 * z) + 0.04 * sin(z * 2.6 + sin(angle + side) * 2.0), cloth, 40, 36)
		tube.rotation.x = PI / 2.0
		leg.add_child(tube)
		leg.position = Vector3(side * apart, HIP, 0)
		trunk.add_child(leg)
		legs.append(leg)
	trunk.set_meta("legs", legs)


## Coat, jersey and buttons. Everything above the chest stays outside the picture.
static func _coat(trunk: Node3D, coat: Material) -> void:
	var wide := func(y: float) -> float:
		return lerpf(2.15, 2.75, smoothstep(0.0, 5.5, y)) - 1.7 * smoothstep(6.0, 8.2, y)
	var knit := Shapes.shaded(Cloth, {"tone": Color("a39c90")})
	trunk.add_child(sheet(func(u: float, v: float) -> Vector3:
		var angle := lerpf(-0.95, 0.95, u)
		var r: float = wide.call(v * 8.0) * 0.93 + 0.014 * sin(angle * 88.0)
		return Vector3(sin(angle) * r, v * 8.0, -cos(angle) * r * 0.56), knit, 340, 40))
	# How far from the middle of the chest the coat begins: closed below, open above.
	var gap := func(y: float) -> float:
		return 0.03 + 0.46 * pow(smoothstep(2.3, 7.4, y), 0.9)
	_legs(trunk, Color("1d1f26"), 0.80, 0.78)
	for side: float in [-1.0, 1.0]:
		var front := func(u: float, v: float) -> Vector3:
			# It ends at the knees and opens a little towards the hem.
			var y := lerpf(-4.6, 8.0, v)
			var off := lerpf(gap.call(y) + 0.10 * smoothstep(-0.5, -4.6, y), PI, pow(u, 1.5))
			var r: float = (wide.call(y) + 0.07 * maxf(-y, 0.0)) * (1.0 - 0.10 * pow(1.0 - minf(u / 0.05, 1.0), 2.0))
			r += 0.045 * sin(off * 6.0 + y * 0.8 + side) * smoothstep(0.6, 1.3, off) + 0.03 * sin(y * 2.4 + off * 3.0 * side)
			return Vector3(side * sin(off) * r * 1.05, y, -cos(off) * r * 0.62)
		trunk.add_child(sheet(front, coat, 90, 90, side < 0.0))
		# The lapel is a second layer that is folded back.
		var lapel := func(u: float, v: float) -> Vector3:
			var y := lerpf(2.45, 7.4, v)
			var much := 0.50 * smoothstep(0.0, 0.62, v) * (1.0 - 0.45 * smoothstep(0.80, 0.84, v))
			var off: float = gap.call(y) - 0.015 + much * u
			var r: float = wide.call(y) + 0.02 + 0.10 * sqrt(sin(clampf(u, 0.0, 1.0) * PI * 0.93 + 0.05)) * smoothstep(0.0, 0.15, v)
			return Vector3(side * sin(off) * r * 1.05, y, -cos(off) * r * 0.62)
		trunk.add_child(sheet(lapel, Shapes.shaded(Cloth, {"tone": Color("323947")}), 30, 90, side < 0.0))
	for y: float in [2.35, 1.15]:
		var button := Shapes.ball(0.13, Shapes.paint(Color("1a1412"), 0.25), Vector3(1, 1, 0.35))
		button.position = Vector3(0.24, y, -wide.call(y) * 0.62 - 0.02)
		trunk.add_child(button)


## A loose hospital shirt with a pocket under an open cardigan.
static func _scrubs(trunk: Node3D, knit: Material) -> void:
	var shirt := Shapes.shaded(Cloth, {"tone": Color("2c7178")})
	var seam := Shapes.shaded(Cloth, {"tone": Color("4a959b")})
	var wide := func(y: float) -> float:
		return lerpf(1.85, 2.10, smoothstep(0.0, 5.5, y)) - 1.4 * smoothstep(6.0, 8.2, y)
	# Loose cloth falls in long folds from the shoulders.
	var front := func(angle: float, y: float) -> Vector3:
		var r: float = wide.call(y) * 0.95 + 0.035 * sin(angle * 7.0 + y * 0.35) * smoothstep(5.5, 1.5, y) + 0.02 * sin(y * 1.7 + angle * 4.0)
		return Vector3(sin(angle) * r, y, -cos(angle) * r * 0.58)
	trunk.add_child(sheet(func(u: float, v: float) -> Vector3: return front.call(lerpf(-PI, PI, u), lerpf(-1.3, 8.0, v)), shirt, 150, 66))
	_legs(trunk, Color("2c7178"), 0.74, 0.72)
	# The pocket on her left side, with a pen in it.
	var pocket := func(u: float, v: float) -> Vector3:
		var spot: Vector3 = front.call(lerpf(-0.47, -0.12, u), lerpf(3.60, 4.75, v))
		var lift := 0.02 + 0.05 * sin(u * PI) * v
		return spot + Vector3(0, -0.06 * pow(absf(u * 2.0 - 1.0), 6.0) * (1.0 - v) * -1.0, -lift)
	trunk.add_child(sheet(pocket, shirt, 24, 24))
	var hem := func(u: float, v: float) -> Vector3:
		var spot: Vector3 = front.call(lerpf(-0.475, -0.115, u), lerpf(4.66, 4.80, v))
		return spot + Vector3(0, 0, -0.045 - 0.05 * sin(u * PI) - 0.02 * sin(v * PI))
	trunk.add_child(sheet(hem, seam, 24, 8))
	# Stitches round it: without them it would melt into the shirt.
	for line in [[Vector2(0, 1), Vector2(0, 0)], [Vector2(0, 0), Vector2(1, 0)], [Vector2(1, 0), Vector2(1, 1)]]:
		var thread: Array[Vector3] = []
		for i in 7:
			var at: Vector2 = line[0].lerp(line[1], i / 6.0)
			thread.append(pocket.call(at.x, at.y) + Vector3(0, 0, -0.012))
		trunk.add_child(Shapes.rope(thread, 0.014, seam))
	var top: Vector3 = front.call(-0.36, 4.55)
	trunk.add_child(Shapes.limb(top + Vector3(0, -0.2, -0.07), top + Vector3(0, 0.62, -0.09), 0.045, Shapes.paint(Color("d8d3cb"), 0.25)))
	trunk.add_child(Shapes.limb(top + Vector3(0, 0.25, -0.135), top + Vector3(0, 0.58, -0.145), 0.016, Shapes.shaded(Steel, {"tone": Color("cfc8c1"), "rough": 0.2, "brushing": 0.2})))
	var gap := func(y: float) -> float:
		return 0.62 + 0.10 * sin(y * 0.8 + 0.6) - 0.10 * smoothstep(4.0, 7.5, y)
	for side: float in [-1.0, 1.0]:
		var wool := func(u: float, v: float) -> Vector3:
			var y := lerpf(-1.9, 8.0, v)
			var off := lerpf(gap.call(y), PI, u)
			var r: float = wide.call(y) * 1.12 + 0.07 * sin(off * 5.0 + y * 0.9 + side) * smoothstep(0.7, 1.4, off) + 0.05 * sin(y * 2.1 + off * 3.0 * side)
			return Vector3(side * sin(off) * r, y, -cos(off) * r * 0.64)
		trunk.add_child(sheet(wool, knit, 90, 70, side < 0.0))
		# The ribbed band along the edge.
		var band := func(u: float, v: float) -> Vector3:
			var y := lerpf(-1.9, 8.0, v)
			var off: float = gap.call(y) - 0.02 + 0.17 * u
			var r: float = wide.call(y) * 1.12 + 0.05 * sin(y * 2.1 + off * 3.0 * side) + 0.015 + 0.10 * sqrt(sin(clampf(u, 0.02, 0.98) * PI)) + 0.014 * sin(u * 34.0)
			return Vector3(side * sin(off) * r, y, -cos(off) * r * 0.64)
		trunk.add_child(sheet(band, Shapes.shaded(Cloth, {"tone": GUESTS.emma.coat}), 60, 70, side < 0.0))


static func _on(node: Node3D, at: Vector3, parent: Node3D, turn := Vector3.ZERO) -> Node3D:
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)
	return node


static func _words(words: String, size: int, tone: Color, at: Vector3, parent: Node3D) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font = Letters
	label.font_size = size
	label.pixel_size = 0.0025
	label.modulate = tone
	label.outline_size = 0
	label.no_depth_test = false
	label.position = at
	label.rotation_degrees.x = -90
	parent.add_child(label)
	return label


## Her stethoscope and her phone. The phone is the child called "phone".
static func _stethoscope() -> Node3D:
	var all := Node3D.new()
	var rubber := Shapes.paint(Color("2a3558"), 0.42)
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.14, "brushing": 0.1})
	var tail: Array[Vector3] = [Vector3(1.62, 0.13, 0.42), Vector3(1.86, 0.075, 0.02), Vector3(2.40, 0.075, -0.55), Vector3(3.20, 0.075, -0.62), Vector3(3.55, 0.075, -0.05), Vector3(3.12, 0.075, 0.42), Vector3(2.52, 0.08, 0.30), Vector3(2.38, 0.16, -0.18), Vector3(2.72, 0.20, -0.66), Vector3(3.30, 0.08, -1.05), Vector3(3.75, 0.075, -1.02)]
	all.add_child(Shapes.rope(tail, 0.072, rubber, -1.0, 12, 16))
	for side: float in [-1.0, 1.0]:
		var arm: Array[Vector3] = [Vector3(3.72, 0.075, -1.02), Vector3(3.98, 0.08, -1.00 + side * 0.10), Vector3(4.18, 0.08, -0.92 + side * 0.30)]
		all.add_child(Shapes.rope(arm, 0.066, rubber, 0.058, 10, 16))
		var bow: Array[Vector3] = [Vector3(4.14, 0.08, -0.94 + side * 0.27), Vector3(4.55, 0.08, -0.72 + side * 0.50), Vector3(5.02, 0.09, -0.42 + side * 0.44), Vector3(5.22, 0.09, -0.32 + side * 0.24)]
		all.add_child(Shapes.rope(bow, 0.034, steel, -1.0, 10, 14))
		_on(Shapes.ball(0.085, Shapes.paint(Color("15161c"), 0.5), Vector3(1, 1, 1.15)), Vector3(5.24, 0.09, -0.32 + side * 0.20), all)
	# The part that listens.
	var chest: Array[Vector2] = [Vector2(0, 0), Vector2(0.30, 0), Vector2(0.335, 0.03), Vector2(0.335, 0.075), Vector2(0.30, 0.10), Vector2(0.17, 0.12), Vector2(0.12, 0.17), Vector2(0.13, 0.22), Vector2(0.10, 0.25), Vector2(0, 0.255)]
	_on(Shapes.lathe(Shapes.smooth(chest), steel, 56), Vector3(1.50, 0.0, 0.62), all)
	var rim: Array[Vector2] = [Vector2(0.325, 0.02), Vector2(0.352, 0.045), Vector2(0.325, 0.075)]
	_on(Shapes.lathe(Shapes.smooth(rim), rubber, 56), Vector3(1.50, 0.0, 0.62), all)
	_on(Shapes.blob(Vector2(1.1, 1.0), 0.6, 0.4), Vector3(1.54, 0.006, 0.66), all)
	_on(Shapes.blob(Vector2(2.4, 1.9), 0.35, 0.2), Vector3(2.80, 0.005, -0.10), all)
	var phone := phone("Приёмный\nпокой", "вызов")
	phone.name = "phone"
	_on(phone, Vector3(3.72, 0, 1.02), all, Vector3(0, -13, 0))
	return all


static func phone(name: String, what: String) -> Node3D:
	var phone := Node3D.new()
	phone.add_child(Shapes.blob(Vector2(1.4, 2.4), 0.7, 0.6))
	phone.get_child(0).position = Vector3(0.03, 0.005, 0.04)
	_on(Shapes.rounded_box(Vector3(0.94, 0.11, 1.92), 0.05, Shapes.paint(Color("d9a5a0"), 0.35)), Vector3(0, 0.055, 0), phone)
	_on(Shapes.rounded_box(Vector3(0.89, 0.03, 1.87), 0.015, Shapes.paint(Color("08090c"), 0.06)), Vector3(0, 0.102, 0), phone)
	var screen := MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.82, 1.78)
	screen.mesh = quad
	screen.name = "screen"
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("14233f")
	screen.material_override = glow
	screen.visible = false
	_on(screen, Vector3(0, 0.1185, 0), phone)
	_words(name, 44, Color("eef4ff"), Vector3(0, 0.004, -0.42), screen)
	_words(what, 30, Color("8fb4ff"), Vector3(0, 0.004, -0.08), screen)
	for part in [[-0.21, Color("d8453a")], [0.21, Color("3fae5a")]]:
		var dot := Shapes.ball(0.11, Shapes.paint(part[1], 0.5), Vector3(1, 0.03, 1))
		dot.material_override = dot.material_override if dot.material_override else null
		_on(dot, Vector3(part[0], 0.004, 0.56), screen)
	return phone


## The badge that she forgets: her name, and a fried egg stuck over the photograph.
static func badge() -> Node3D:
	var all := Node3D.new()
	all.position = Vector3(2.30, 0, 1.22)
	all.rotation_degrees.y = 9
	all.add_child(Shapes.blob(Vector2(1.25, 1.75), 0.6, 0.5))
	all.get_child(0).position = Vector3(0.03, 0.005, 0.03)
	_on(Shapes.rounded_box(Vector3(0.90, 0.035, 1.36), 0.016, Shapes.paint(Color("e9e6e0"), 0.22)), Vector3(0, 0.02, 0), all)
	_on(Shapes.rounded_box(Vector3(0.90, 0.006, 0.26), 0.003, Shapes.paint(Color("2f6fb5"), 0.3)), Vector3(0, 0.038, -0.50), all)
	_on(Shapes.rounded_box(Vector3(0.44, 0.004, 0.48), 0.002, Shapes.paint(Color("b9c6d2"), 0.4)), Vector3(0, 0.039, -0.08), all)
	_words("ПРИЁМНЫЙ ПОКОЙ", 34, Color("f4f7fb"), Vector3(0, 0.0425, -0.48), all).pixel_size = 0.0022
	_words("Эмма", 66, Color("20242c"), Vector3(0, 0.0395, 0.33), all)
	_words("врач-ординатор", 34, Color("4a525e"), Vector3(0, 0.0395, 0.54), all).pixel_size = 0.0024
	var white := sheet(func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var r := v * (0.235 + 0.030 * sin(angle * 3.0 + 0.6) + 0.016 * sin(angle * 5.0))
		return Vector3(cos(angle) * r, 0.012 * sqrt(1.0 - v * v), sin(angle) * r), Shapes.paint(Color("f8f5ee"), 0.3), 64, 10, true)
	_on(white, Vector3(0.0, 0.042, -0.07), all)
	_on(Shapes.ball(0.092, Shapes.paint(Color("f2a01c"), 0.2), Vector3(1, 0.22, 1)), Vector3(0.015, 0.052, -0.08), all)
	# The ribbon it hung on.
	var ribbon := Shapes.shaded(Cloth, {"tone": Color("2f6fb5")})
	var line: Array[Vector3] = [Vector3(-0.05, 0.05, -0.62), Vector3(-0.20, 0.04, -0.92), Vector3(-0.62, 0.035, -1.02), Vector3(-0.90, 0.035, -0.70), Vector3(-0.82, 0.035, -0.22), Vector3(-0.66, 0.035, 0.18), Vector3(-0.78, 0.035, 0.55)]
	var strap := Shapes.rope(line, 0.060, ribbon, -1.0, 10, 14)
	strap.scale.y = 0.30
	all.add_child(strap)
	return all


## A sleeve from the wrist (z = 0) to the elbow, with the cuff that shows under it. `half`: of the wrist that it goes round.
static func sleeve(who: String, long: float, half: Vector2) -> Node3D:
	var arm := Node3D.new()
	var look := of(who)
	var cloth := Shapes.shaded(Cloth, {"tone": look.coat, "knit": Vector2(50, 46) if look.soft else Vector2.ZERO})
	var from := Arm.MOUTH
	# The cuff lies close round the wrist, whatever its shape, and gets round further on.
	var near := half + Vector2(0.015, 0.015)
	if look.soft:
		# A big soft cardigan: deep folds, a ribbed cuff that slides down to the hand.
		arm.add_child(Shapes.tube(from + 0.40, long, func(z: float, angle: float) -> float:
			var t := (z - from - 0.40) / (long - from - 0.40)
			return minf((0.40 + 0.05 * (z - from)) / maxf(-sin(angle), 0.01), 0.38 + 0.23 * smoothstep(0.0, 0.16, t) + 0.05 * t + 0.055 * smoothstep(0.03, 0.3, t) * (sin(z * 7.0 + sin(angle + 0.4) * 2.4) + 0.5 * sin(z * 13.0 - sin(angle * 2.0) * 1.5))), cloth, 90, 48))
		var ribs := Shapes.shaded(Cloth, {"tone": look.coat})
		arm.add_child(Shapes.tube(from, from + 0.56, func(z: float, angle: float) -> float:
			var t := z - from
			# The end turns inwards, so that no thin edge is seen.
			var end := smoothstep(0.0, 0.09, t)
			return lerpf(Arm.oval(near, angle), 0.41, smoothstep(0.08, 0.50, t)) - 0.055 * (1.0 - sqrt(end)) + 0.045 * end + 0.012 * sin(angle * 24.0) * end + 0.010 * sin(z * 9.0 + angle), ribs, 40, 168))
		arm.add_child(_plug(near, from + 0.10, look.coat))
		return arm
	arm.add_child(Shapes.tube(from + 0.20, long, func(z: float, angle: float) -> float:
		var t := (z - from - 0.20) / (long - from - 0.20)
		# Below it is flat, as cloth is that lies on a table.
		var flat := (0.37 + 0.06 * (z - from)) / maxf(-sin(angle), 0.01)
		return minf(flat, lerpf(Arm.oval(near + Vector2(0.13, 0.13), angle), 0.50, smoothstep(0.0, 0.12, t)) + 0.13 * t + 0.045 * smoothstep(0.05, 0.4, t) * (sin(z * 6.0 + sin(angle + 0.6) * 2.0) + 0.6 * sin(z * 11.0 - sin(angle * 2.0))) - 0.05 * smoothstep(0.03, 0.0, t)), cloth, 70, 48))
	# What is worn under the coat shows as a cuff.
	arm.add_child(Shapes.tube(from, from + 0.34, func(z: float, angle: float) -> float:
		var t := z - from
		return Arm.oval(near, angle) - 0.05 * (1.0 - sqrt(smoothstep(0.0, 0.07, t))) + 0.035 + 0.007 * sin(angle * 30.0), Shapes.shaded(Cloth, {"tone": look.cuff}), 16, 140))
	arm.add_child(_plug(near, from + 0.10, look.cuff))
	arm.add_child(_plug(near + Vector2(0.13, 0.13), from + 0.30, look.coat))
	return arm


## Inside a sleeve there is cloth, not a hole, from wherever one looks in.
static func _plug(half: Vector2, z: float, tone: Color) -> Node3D:
	var both := Node3D.new()
	for flip: bool in [false, true]:
		both.add_child(sheet(func(u: float, v: float) -> Vector3:
			var angle := u * TAU
			var r := Arm.oval(half + Vector2(0.03, 0.03), angle) * lerpf(0.3, 1.0, v)
			return Vector3(cos(angle) * r, sin(angle) * r, z), Shapes.shaded(Cloth, {"tone": tone.darkened(0.55)}), 40, 2, flip))
	return both


static func tool(what: String) -> Node3D:
	return Wear.spoon() if what == "spoon" else Node3D.new() if what == "hand" else fork()


## Its neck runs along -Z from the hand, the tines at the end.
static func fork() -> Node3D:
	var node := Node3D.new()
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.16, "brushing": 0.15})
	var neck: Array[Vector3] = [Vector3(0, 0.02, 0.85), Vector3(0, 0.03, 0.4), Vector3(0, 0.0, -0.3), Vector3(0, -0.02, -0.85)]
	node.add_child(Shapes.rope(neck, 0.055, steel, 0.035))
	var palm: Array[Vector3] = [Vector3(0, -0.02, -0.80), Vector3(0, -0.06, -0.98), Vector3(0, -0.10, -1.10)]
	var plate := Shapes.rope(palm, 0.05, steel, 0.13)
	node.add_child(plate)
	for i in 4:
		var x := (i - 1.5) * 0.075
		var tine: Array[Vector3] = [Vector3(x * 0.8, -0.09, -1.06), Vector3(x, -0.13, -1.25), Vector3(x, -0.12, -1.42), Vector3(x, -0.07, -1.58)]
		node.add_child(Shapes.rope(tine, 0.022, steel, 0.012))
	return node


## A soft sheet given by a formula: cloth that follows the body.
static func sheet(spot: Callable, material: Material, columns: int, rows: int, flip := false) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := 0.002
	for i in rows + 1:
		for j in columns + 1:
			var u := float(j) / columns
			var v := float(i) / rows
			var du: Vector3 = spot.call(minf(u + e, 1.0), v) - spot.call(maxf(u - e, 0.0), v)
			var dv: Vector3 = spot.call(u, minf(v + e, 1.0)) - spot.call(u, maxf(v - e, 0.0))
			var out := du.cross(dv).normalized()
			tool.set_normal(out if flip else -out)
			tool.set_uv(Vector2(u, v * 2.0))
			tool.add_vertex(spot.call(u, v))
	for i in rows:
		for j in columns:
			var a := i * (columns + 1) + j
			var corners := [a, a + 1, a + columns + 1, a + 1, a + columns + 2, a + columns + 1]
			if flip:
				corners.reverse()
			for index in corners:
				tool.add_index(index)
	return Shapes._instance(tool, material)
