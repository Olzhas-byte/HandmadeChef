extends RefCounted
## Clothes and things of the guests who came after Thomas and Emma, see looks.gd. Everything is a formula.
## The body looks towards -Z and stands at its own zero point; things lie on the counter, whose top is at y = 0.

const Shapes := preload("res://game/shapes.gd")
const Steel := preload("res://game/shaders/steel.gdshader")
const Cloth := preload("res://game/shaders/cloth.gdshader")
const Looks := preload("res://game/looks.gd")
const Words := preload("res://game/words.gd")


static func cloth(tone: Color, knit := false) -> ShaderMaterial:
	return Shapes.shaded(Cloth, {"tone": tone, "knit": Vector2(72, 66) if knit else Vector2.ZERO})


static func on(node: Node3D, at: Vector3, parent: Node3D, turn := Vector3.ZERO) -> Node3D:
	node.position = at
	node.rotation_degrees = turn
	parent.add_child(node)
	return node


# --- Clothes ------------------------------------------------------------------------------------

## A shirt and, if there is `over`, something open or zipped above it. See `wear` in looks.gd.
static func dress(trunk: Node3D, look: Dictionary) -> void:
	var wear: Dictionary = look.wear
	var k: float = look.broad / 0.84
	var wide := func(y: float) -> float:
		var belly: float = wear.get("belly", 0.0) * exp(-pow((y - 2.2) / 1.6, 2.0))
		return (lerpf(1.85, 2.10, smoothstep(0.0, 5.5, y)) - 1.4 * smoothstep(6.0, 8.2, y) + belly) * k
	var shirt := cloth(wear.shirt, wear.get("knit", false))
	var front := func(angle: float, y: float) -> Vector3:
		var r: float = wide.call(y) * 0.95 + 0.035 * sin(angle * 7.0 + y * 0.35) * smoothstep(5.5, 1.5, y) + 0.02 * sin(y * 1.7 + angle * 4.0)
		return Vector3(sin(angle) * r, y, -cos(angle) * r * 0.58)
	trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3: return front.call(lerpf(-PI, PI, u), lerpf(-1.3, 8.0, v)), shirt, 150, 66))
	Looks._legs(trunk, wear.legs, 0.74 * k, 0.72 * lerpf(1.0, k, 0.6))
	if wear.has("over"):
		_over(trunk, wear, wide, front)
	match look.get("extra", ""):
		"hoodie":
			_hoodie(trunk, wear, front)
		"pendant":
			var line: Array[Vector3] = []
			for i in 13:
				var t := i / 6.0 - 1.0
				line.append(front.call(t * 0.36, 5.4 + 1.9 * pow(absf(t), 1.6)) + Vector3(0, 0, -0.05))
			var gold := Shapes.shaded(Steel, {"tone": Color("e0b050"), "rough": 0.2, "brushing": 0.1})
			trunk.add_child(Shapes.rope(line, 0.018, gold))
			on(Shapes.rounded_box(Vector3(0.20, 0.20, 0.05), 0.02, gold), front.call(0.0, 5.28) + Vector3(0, 0, -0.07), trunk, Vector3(0, 0, 45))
		"turtle":
			# Folds of the high collar, where the picture ends.
			for i in 3:
				var fold := TorusMesh.new()
				fold.inner_radius = 0.72
				fold.outer_radius = 1.02
				var ring := MeshInstance3D.new()
				ring.mesh = fold
				ring.material_override = shirt
				on(ring, Vector3(0, 7.3 + i * 0.26, 0), trunk)
		"guitar":
			_guitar(trunk)


## The layer above: open in the middle, or closed with a zip.
static func _over(trunk: Node3D, wear: Dictionary, wide: Callable, front: Callable) -> void:
	var stuff := cloth(wear.over, wear.get("over_knit", false))
	var open: float = wear.get("open", 0.55)
	var gap := func(y: float) -> float:
		return open + (0.10 * sin(y * 0.8 + 0.6) + 0.20 * smoothstep(3.0, 7.5, y) if open > 0.1 else 0.55 * pow(smoothstep(5.2, 7.6, y), 1.3))
	var out := func(side: float, off: float, y: float, more: float) -> Vector3:
		var r: float = wide.call(y) * 1.12 + 0.07 * sin(off * 5.0 + y * 0.9 + side) * smoothstep(0.7, 1.4, off) + 0.05 * sin(y * 2.1 + off * 3.0 * side) + more
		return Vector3(side * sin(off) * r, y, -cos(off) * r * 0.64)
	for side: float in [-1.0, 1.0]:
		trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
			var y := lerpf(-1.9, 8.0, v)
			return out.call(side, lerpf(gap.call(y), PI, u), y, 0.0), stuff, 90, 70, side < 0.0))
		if wear.has("lapel"):
			# A collar that is folded back.
			trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
				var y := lerpf(3.0, 7.6, v)
				var much := 0.42 * smoothstep(0.0, 0.62, v) * (1.0 - 0.40 * smoothstep(0.80, 0.84, v))
				return out.call(side, gap.call(y) - 0.02 + much * u, y, 0.03 + 0.09 * sqrt(sin(clampf(u, 0.0, 1.0) * PI * 0.93 + 0.05)) * smoothstep(0.0, 0.15, v)), cloth(wear.lapel), 30, 80, side < 0.0))
		else:
			trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
				var y := lerpf(-1.9, 8.0, v)
				return out.call(side, gap.call(y) - 0.02 + 0.10 * u, y, 0.015 + 0.06 * sqrt(sin(clampf(u, 0.02, 0.98) * PI))), cloth(wear.get("edge", wear.over)), 30, 70, side < 0.0))
		if wear.has("stripe"):
			# A band that shines in the headlights.
			trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
				var y := lerpf(4.35, 4.85, v)
				return out.call(side, lerpf(gap.call(y) + 0.06, PI, u), y, 0.025), _glow(wear.stripe), 90, 6, side < 0.0))
	if wear.get("open", 0.55) < 0.1:
		var line: Array[Vector3] = []
		for i in 24:
			var y := lerpf(-1.8, 5.2, i / 23.0)
			line.append(out.call(1.0, 0.0, y, 0.09))
		trunk.add_child(Shapes.rope(line, 0.035, cloth(Color("20242a"))))
		on(Shapes.rounded_box(Vector3(0.09, 0.26, 0.05), 0.02, Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.2, "brushing": 0.1})), line[-1] + Vector3(0, -0.16, -0.06), trunk)


static func _glow(tone: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tone
	return paint


## Two strings and a big pocket for cold hands.
static func _hoodie(trunk: Node3D, wear: Dictionary, front: Callable) -> void:
	var same := cloth(wear.shirt)
	trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var y := lerpf(0.9, 2.9, v)
		var half := lerpf(0.72, 0.42, v)
		return front.call(lerpf(-half, half, u), y) + Vector3(0, 0, -0.03 - 0.10 * sin(u * PI) * sin(v * PI)), same, 40, 20))
	for side: float in [-1.0, 1.0]:
		var line: Array[Vector3] = []
		for i in 9:
			var y := lerpf(6.6, 4.4 + 0.25 * side, i / 8.0)
			line.append(front.call(side * (0.17 - 0.03 * sin(i * 0.8)), y) + Vector3(0, 0, -0.07))
		trunk.add_child(Shapes.rope(line, 0.035, Shapes.paint(Color("efe9f5"), 0.8)))
		on(Shapes.ball(0.055, Shapes.paint(Color("efe9f5"), 0.8), Vector3(1, 1.8, 1)), line[-1], trunk)
	# The hood lies on the shoulders.
	trunk.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var angle := lerpf(0.20, TAU - 0.20, u)
		var tilt := v * TAU
		var r := 1.25 + 0.34 * cos(tilt)
		return Vector3(sin(angle) * r, 6.55 + 0.30 * sin(tilt) - 0.35 * cos(angle), -cos(angle) * r * 0.80), same, 70, 24, true))


## A soft black case on the back: the neck looks over the shoulder.
static func _guitar(trunk: Node3D) -> void:
	var case := Node3D.new()
	var black := cloth(Color("22242b"))
	var outline := func(y: float) -> float:
		# Two rounds and a waist, then the long neck.
		if y > 2.55:
			return 0.27 + 0.10 * smoothstep(5.2, 5.6, y) - 0.30 * smoothstep(6.05, 6.2, y)
		var body := 1.12 * sqrt(maxf(1.0 - pow((y - 0.75) / 1.08, 2.0), 0.0))
		var upper := 0.84 * sqrt(maxf(1.0 - pow((y - 1.95) / 0.86, 2.0), 0.0))
		return maxf(maxf(body, upper), 0.27 * smoothstep(1.9, 2.3, y))
	case.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var y := lerpf(-0.32, 6.2, v)
		var r: float = maxf(outline.call(y), 0.02)
		var angle := u * TAU
		var thick := 0.30 * minf(r / 0.27, 1.0)
		return Vector3(signf(cos(angle)) * pow(absf(cos(angle)), 0.5) * r, y, signf(sin(angle)) * pow(absf(sin(angle)), 0.5) * thick), black, 48, 130, true))
	on(Shapes.rounded_box(Vector3(0.40, 0.40, 0.04), 0.02, Shapes.paint(Color("e2b53a"), 0.6)), Vector3(0.0, 4.6, -0.32), case, Vector3(0, 0, 12))
	on(case, Vector3(-0.35, 4.2, 1.95), trunk, Vector3(-4, 0, -24))
	# Its strap across the chest.
	var line: Array[Vector3] = []
	for i in 24:
		# It goes on round the side, where the arm hides it.
		var t := i / 23.0
		var angle := lerpf(-1.90, 0.75, t)
		var y := lerpf(-0.1, 7.0, t)
		line.append(Vector3(sin(angle) * 2.62, y, -cos(angle) * 2.62 * 0.64 - 0.08))
	var strap := Shapes.rope(line, 0.13, cloth(Color("17181d")))
	trunk.add_child(strap)


# --- Things -------------------------------------------------------------------------------------

static func things(who: String) -> Node3D:
	var all := Node3D.new()
	match who:
		"sofi":
			_sketchbook(all)
		"mei":
			_lecture(all)
		"leo":
			_beanie(all)
		"nora":
			_radio(all)
		"oscar":
			_cap(all)
		"aya":
			_helmet(all)
		"emma2":
			_phone(all, "Приёмный\nпокой", "вызов", Vector3(3.40, 0, 0.35), -13)
	# All of it has to be seen on a narrow screen too.
	all.position.x = {"mei": -0.62, "oscar": -0.62, "aya": -0.74}.get(who, -0.42)
	return all


## What stays on the counter when the guest has gone.
static func left(who: String) -> Node3D:
	match who:
		"sofi":
			return _ruler()
		"mei":
			return _card("вот\nтакими!", Color("fbf7ea"), Color("c23a34"), Vector2(1.25, 0.85), 74)
		"leo":
			return _coins()
		"aya":
			return _card("АЙЯ\nдовезу что угодно*", Color("167f78"), Color("f7f3e4"), Vector2(1.45, 0.90), 40, "*кроме пианино")
		"emma2":
			return _plasters()
		"oscar":
			return _souvenir()
	return null


static func _solid(all: Node3D, middle: Vector3, size: Vector3, turn := 0.0) -> void:
	all.set_meta("solid", all.get_meta("solid", []) + [[middle, size, deg_to_rad(turn)]])


static func _shade(all: Node3D, at: Vector3, size: Vector2) -> void:
	on(Shapes.blob(size, 0.7, 0.5), at, all)


## A pile of paper with a cover: `line` draws on the upper sheet, from and to in the sheet's own measures.
static func _pad(all: Node3D, at: Vector3, size: Vector3, turn: float, cover: Color, paper: Color) -> Node3D:
	var pad := Node3D.new()
	on(pad, at, all, Vector3(0, turn, 0))
	_shade(pad, Vector3(0.04, 0.006, 0.05), Vector2(size.x, size.z) * 1.25)
	on(Shapes.rounded_box(Vector3(size.x, size.y * 0.5, size.z), 0.02, Shapes.paint(cover, 0.6)), Vector3(0, size.y * 0.25, 0), pad)
	on(Shapes.rounded_box(Vector3(size.x * 0.96, size.y * 0.5, size.z * 0.97), 0.015, Shapes.paint(paper, 0.9)), Vector3(0, size.y * 0.75, 0), pad)
	_solid(all, at + Vector3(0, size.y / 2, 0), size, turn)
	return pad


static func _line(pad: Node3D, a: Vector2, b: Vector2, high: float, tone: Color, thick := 0.014) -> void:
	var way := b - a
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = Vector3(way.length() + thick, 0.004, thick)
	box.material_override = _glow(tone)
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	on(box, Vector3((a.x + b.x) / 2, high, (a.y + b.y) / 2), pad, Vector3(0, -rad_to_deg(way.angle()), 0))


static func _pencil(all: Node3D, a: Vector3, b: Vector3, tone: Color) -> void:
	var way := (b - a).normalized()
	all.add_child(Shapes.limb(a, b, 0.05, Shapes.paint(tone, 0.4)))
	all.add_child(Shapes.rope([b, b + way * 0.08, b + way * 0.15] as Array[Vector3], 0.048, Shapes.paint(Color("e3bd8a"), 0.7), 0.014))
	all.add_child(Shapes.limb(b + way * 0.14, b + way * 0.18, 0.013, Shapes.paint(Color("22242a"), 0.6)))


## Somebody else's kitchen, drawn by Sofi.
static func _sketchbook(all: Node3D) -> void:
	var pad := _pad(all, Vector3(3.20, 0, 0.30), Vector3(1.40, 0.13, 1.60), -10, Color("23262e"), Color("e9e3d4"))
	var ink := Color("35507a")
	var room := [Vector2(-0.50, -0.55), Vector2(0.50, -0.55), Vector2(0.50, 0.30), Vector2(0.10, 0.30)]
	for i in 3:
		_line(pad, room[i], room[i + 1], 0.134, ink, 0.028)
	_line(pad, Vector2(-0.50, -0.55), Vector2(-0.50, 0.30), 0.134, ink, 0.028)
	_line(pad, Vector2(-0.50, 0.30), Vector2(-0.18, 0.30), 0.134, ink, 0.028)
	for box in [Rect2(-0.42, -0.47, 0.30, 0.20), Rect2(0.02, -0.47, 0.40, 0.20), Rect2(-0.18, -0.12, 0.40, 0.18)]:
		_line(pad, box.position, box.position + Vector2(box.size.x, 0), 0.134, ink)
		_line(pad, box.end, box.end - Vector2(box.size.x, 0), 0.134, ink)
		_line(pad, box.position, box.position + Vector2(0, box.size.y), 0.134, ink)
		_line(pad, box.end, box.end - Vector2(0, box.size.y), 0.134, ink)
	_line(pad, Vector2(-0.50, 0.46), Vector2(0.50, 0.46), 0.134, Color("b0413a"))
	for x: float in [-0.50, 0.10, 0.50]:
		_line(pad, Vector2(x - 0.03, 0.49), Vector2(x + 0.03, 0.43), 0.134, Color("b0413a"))
	_pencil(all, Vector3(4.25, 0.055, -0.35), Vector3(4.42, 0.055, 0.95), Color("d9a02e"))


## Fifteen centimetres of steel.
static func _ruler() -> Node3D:
	var all := Node3D.new()
	_shade(all, Vector3(0.03, 0.005, 0.03), Vector2(0.55, 2.55))
	on(Shapes.rounded_box(Vector3(0.36, 0.030, 2.22), 0.012, Shapes.paint(Color("d6dbe0"), 0.35)), Vector3(0, 0.018, 0), all)
	for i in 31:
		var z := -1.05 + i * 0.07
		_line(all, Vector2(-0.18, z), Vector2(-0.03 if i % 2 == 0 else -0.10, z), 0.0345, Color("20242c"), 0.010)
		if i % 4 == 0 and i > 0:
			Looks._words(str(i / 2), 40, Color("20242c"), Vector3(0.08, 0.036, z), all)
	all.position = Vector3(1.35, 0, 0.35)
	all.rotation_degrees.y = 6
	_solid(all, Vector3(0, 0.017, 0), Vector3(0.36, 0.034, 2.22))
	return all


## Notes on heat, a bright marker, and her mother on the phone.
static func _lecture(all: Node3D) -> void:
	var pad := _pad(all, Vector3(3.10, 0, 0.25), Vector3(1.30, 0.13, 1.65), -8, Color("e58aa6"), Color("f3f0e6"))
	for i in 12:
		_line(pad, Vector2(-0.56, -0.66 + i * 0.12), Vector2(0.56, -0.66 + i * 0.12), 0.133, Color("b9cbe0"), 0.007)
	var ink := Color("2b3a78")
	Looks._words("Q = c·m·(T2 − T1)", 42, ink, Vector3(-0.02, 0.138, -0.54), pad)
	Looks._words("тепло → туда,\nгде холодно", 38, ink, Vector3(-0.08, 0.138, -0.16), pad)
	Looks._words("яичница = 62 °C!", 40, Color("c23a34"), Vector3(0.0, 0.138, 0.34), pad)
	_line(pad, Vector2(-0.46, 0.47), Vector2(0.46, 0.47), 0.134, Color("ffd23c"), 0.05)
	all.add_child(Shapes.limb(Vector3(2.02, 0.09, -0.45), Vector3(2.14, 0.09, 0.45), 0.09, Shapes.paint(Color("ffd23c"), 0.4)))
	all.add_child(Shapes.limb(Vector3(2.14, 0.09, 0.45), Vector3(2.18, 0.09, 0.74), 0.095, Shapes.paint(Color("23262e"), 0.4)))
	_phone(all, "Мама", "видеозвонок", Vector3(4.42, 0, 0.62), -10)


static func _phone(all: Node3D, name: String, what: String, at: Vector3, turn: float) -> void:
	var phone := Looks.phone(name, what)
	phone.name = "phone"
	on(phone, at, all, Vector3(0, turn, 0))
	_solid(all, at + Vector3(0, 0.055, 0), Vector3(0.94, 0.12, 1.92), turn)


## A knitted hat with a thick folded edge.
static func _beanie(all: Node3D) -> void:
	var hat := Node3D.new()
	var wool := Shapes.shaded(Cloth, {"tone": Color("b5532a"), "knit": Vector2(60, 30)})
	hat.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var lean := v * PI / 2
		var r := 0.80 * pow(cos(lean), 0.62) * (1.0 + 0.05 * sin(angle * 3.0 + v * 4.0))
		# The top has sunk to one side.
		return Vector3(cos(angle) * r * 1.10 + 0.16 * v * v, 0.22 + 0.50 * sin(lean) - 0.07 * sin(angle * 2.0 + 1.0) * sin(lean * 2.0), sin(angle) * r * 0.92), wool, 64, 30))
	hat.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var tilt := v * TAU
		var r := 0.84 + 0.075 * cos(tilt)
		return Vector3(cos(angle) * r * 1.10, 0.17 + 0.17 * sin(tilt), sin(angle) * r * 0.92), Shapes.shaded(Cloth, {"tone": Color("8f3b1b"), "knit": Vector2(70, 5)}), 96, 16))
	_shade(hat, Vector3(0.05, 0.006, 0.06), Vector2(2.7, 2.3))
	on(hat, Vector3(3.12, 0, 0.10), all, Vector3(0, 24, 0))
	_solid(all, Vector3(3.12, 0.25, 0.10), Vector3(1.10, 0.46, 0.86), 24)


## Eleven coins and a button: a whole evening of songs.
static func _coins() -> Node3D:
	var all := Node3D.new()
	var tones := [Color("d8a13c"), Color("c9ccd2"), Color("b9713c")]
	for i in 12:
		var at := Vector3((i % 4 - 1.5) * 0.46, 0, (i / 4 - 1) * 0.46)
		if i == 11:
			var button := Shapes.lathe(Shapes.smooth([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.19, 0.03), Vector2(0.17, 0.06), Vector2(0.13, 0.045), Vector2(0, 0.04)] as Array[Vector2]), Shapes.paint(Color("2f7fae"), 0.25), 40)
			on(button, at, all)
			for hole: Vector2 in [Vector2(0.045, 0.045), Vector2(-0.045, 0.045), Vector2(0.045, -0.045), Vector2(-0.045, -0.045)]:
				on(Shapes.ball(0.022, _glow(Color("0c2230")), Vector3(1, 0.2, 1)), at + Vector3(hole.x, 0.042, hole.y), all)
			continue
		var r := 0.15 + 0.03 * ((i * 5) % 3)
		var outline: Array[Vector2] = [Vector2(0, 0), Vector2(r, 0), Vector2(r + 0.006, 0.022), Vector2(r, 0.045), Vector2(r * 0.86, 0.045), Vector2(r * 0.84, 0.034), Vector2(0, 0.034)]
		on(Shapes.lathe(PackedVector2Array(outline), Shapes.shaded(Steel, {"tone": tones[(i * 7) % 3], "rough": 0.25, "brushing": 0.1}), 36), at, all)
		_shade(all, at + Vector3(0.015, 0.004, 0.015), Vector2(r, r) * 2.6)
		var mark := Looks._words(["1", "2", "5"][(i * 7) % 3], 44, Color(0.16, 0.10, 0.05), at + Vector3(0, 0.037, 0), all)
		mark.rotation_degrees.y = i * 41 % 50 - 25
	all.position = Vector3(2.60, 0, 0.30)
	return all


## Headphones, a note pad to talk with, and a recorder with a red lamp.
static func _radio(all: Node3D) -> void:
	var pad := _pad(all, Vector3(2.95, 0, 0.35), Vector3(1.00, 0.13, 1.40), -9, Color("2b2f3a"), Color("f0e9d6"))
	var ink := Color("22304f")
	Looks._words("пасту!", 84, ink, Vector3(0, 0.138, -0.36), pad)
	Looks._words("(пожалуйста)", 36, ink, Vector3(0, 0.138, -0.02), pad)
	_line(pad, Vector2(-0.30, -0.18), Vector2(0.32, -0.21), 0.134, ink, 0.02)
	_pencil(all, Vector3(2.05, 0.055, -0.10), Vector3(2.22, 0.055, 0.98), Color("7c1f33"))
	var dark := Shapes.paint(Color("1b1c22"), 0.35)
	var soft := Shapes.paint(Color("3a3436"), 0.85)
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.16, "brushing": 0.1})
	# They lie flat: the bow behind, the cups in front.
	var bow: Array[Vector3] = []
	for i in 15:
		var angle := PI + PI * i / 14.0
		bow.append(Vector3(4.55 + cos(angle) * 0.78, 0.14 + 0.05 * sin(-angle), -0.20 + sin(angle) * 0.95))
	all.add_child(Shapes.rope(bow, 0.075, dark))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(4.55 + side * 0.72, 0.0, 0.02)
		on(Shapes.lathe(Shapes.smooth([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.42, 0.05), Vector2(0.42, 0.15), Vector2(0.36, 0.20)] as Array[Vector2]), dark, 44), at, all)
		on(Shapes.lathe(Shapes.smooth([Vector2(0.40, 0.16), Vector2(0.41, 0.26), Vector2(0.32, 0.31), Vector2(0.22, 0.27), Vector2(0.18, 0.20), Vector2(0, 0.19)] as Array[Vector2]), soft, 44), at, all)
		_shade(all, at + Vector3(0.03, 0.005, 0.04), Vector2(1.15, 1.1))
		all.add_child(Shapes.limb(at + Vector3(side * 0.05, 0.14, -0.30), at + Vector3(side * 0.05, 0.14, -0.52), 0.05, steel))
		_solid(all, at + Vector3(0, 0.15, 0), Vector3(0.62, 0.28, 0.62))
	var box := Node3D.new()
	box.name = "recorder"
	on(box, Vector3(1.35, 0, 0.55), all, Vector3(0, 8, 0))
	_shade(box, Vector3(0.03, 0.005, 0.04), Vector2(0.75, 1.45))
	on(Shapes.rounded_box(Vector3(0.50, 0.17, 1.15), 0.05, Shapes.paint(Color("c9ccd0"), 0.35)), Vector3(0, 0.085, 0), box)
	on(Shapes.rounded_box(Vector3(0.38, 0.02, 0.34), 0.008, _glow(Color("16323a"))), Vector3(0, 0.172, -0.10), box)
	for i in 3:
		on(Shapes.ball(0.055, dark, Vector3(1, 0.35, 1)), Vector3((i - 1) * 0.14, 0.172, 0.28), box)
	for side: float in [-1.0, 1.0]:
		on(Shapes.ball(0.115, Shapes.paint(Color("2c2e33"), 0.8), Vector3(1, 0.8, 1.2)), Vector3(side * 0.12, 0.10, -0.62), box)
	var lamp := Shapes.ball(0.05, _glow(Color("4a1512")), Vector3(1, 0.5, 1))
	lamp.name = "lamp"
	on(lamp, Vector3(0.16, 0.18, 0.46), box)
	_solid(all, Vector3(1.35, 0.09, 0.50), Vector3(0.50, 0.18, 1.30), 8)


## A flat cap, and the keys of the cab with a little plane on the ring.
static func _cap(all: Node3D) -> void:
	var cap := Node3D.new()
	var tweed := Shapes.shaded(Cloth, {"tone": Color("5d6152"), "knit": Vector2(90, 40)})
	cap.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var lean := v * PI / 2
		var front := maxf(cos(angle), 0.0)
		var r := pow(cos(lean), 0.7) * (0.92 + 0.10 * front)
		return Vector3(cos(angle) * r * 1.10, 0.07 + (0.56 - 0.26 * cos(angle) * cos(lean)) * sin(lean), sin(angle) * r), tweed, 72, 26))
	cap.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
		var angle := lerpf(-1.05, 1.05, u)
		var t := 1.0 - absf(v * 2.0 - 1.0)
		var r := lerpf(0.90, 1.32 - 0.22 * pow(absf(angle), 2.0), t)
		return Vector3(cos(angle) * r * 1.10, 0.10 - 0.05 * t + (0.0 if v < 0.5 else -0.035), sin(angle) * r), tweed, 40, 20))
	on(Shapes.ball(0.06, tweed, Vector3(1, 0.5, 1)), Vector3(-0.02, 0.635, 0), cap)
	# Seams run from the button to the edge.
	for k in 6:
		var seam: Array[Vector3] = []
		for i in 9:
			var lean := (i / 8.0) * PI / 2
			var angle := (k + 0.5) * TAU / 6
			var r := pow(cos(lean), 0.7) * (0.92 + 0.10 * maxf(cos(angle), 0.0))
			seam.append(Vector3(cos(angle) * r * 1.10, 0.075 + (0.56 - 0.26 * cos(angle) * cos(lean)) * sin(lean), sin(angle) * r))
		cap.add_child(Shapes.rope(seam, 0.012, cloth(Color("44483b"))))
	_shade(cap, Vector3(0.1, 0.006, 0.06), Vector2(3.0, 2.5))
	on(cap, Vector3(3.05, 0, 0.05), all, Vector3(0, -112, 0))
	_solid(all, Vector3(3.05, 0.22, 0.05), Vector3(1.30, 0.44, 1.20), -112)
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.16, "brushing": 0.1})
	var keys := Node3D.new()
	on(keys, Vector3(4.45, 0, 0.55), all, Vector3(0, 20, 0))
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 0.17
	ring.mesh.outer_radius = 0.205
	ring.material_override = steel
	on(ring, Vector3(0, 0.03, 0), keys)
	on(Shapes.rounded_box(Vector3(0.30, 0.13, 0.52), 0.06, Shapes.paint(Color("1b1d22"), 0.4)), Vector3(-0.22, 0.07, 0.42), keys, Vector3(0, -24, 0))
	on(Shapes.rounded_box(Vector3(0.10, 0.03, 0.55), 0.01, steel), Vector3(-0.42, 0.06, 0.88), keys, Vector3(0, -24, 0))
	on(_plane(), Vector3(0.42, 0.10, 0.26), keys, Vector3(0, 52, 0))
	_shade(keys, Vector3(0.0, 0.005, 0.35), Vector2(1.3, 1.3))


## He has not flown for eleven years.
static func _plane() -> Node3D:
	var white := Shapes.paint(Color("eef1f5"), 0.3)
	var plane := Node3D.new()
	on(Shapes.ball(0.095, white, Vector3(1, 0.9, 4.2)), Vector3.ZERO, plane)
	for side: float in [-1.0, 1.0]:
		on(Shapes.rounded_box(Vector3(0.42, 0.03, 0.15), 0.012, white), Vector3(side * 0.24, 0, 0.05), plane, Vector3(0, -side * 24, 0))
		on(Shapes.rounded_box(Vector3(0.17, 0.025, 0.08), 0.01, white), Vector3(side * 0.10, 0.02, 0.34), plane, Vector3(0, -side * 24, 0))
	on(Shapes.rounded_box(Vector3(0.025, 0.17, 0.11), 0.01, Shapes.paint(Color("d8453a"), 0.4)), Vector3(0, 0.10, 0.35), plane)
	return plane


## The plane without the keys: his last present.
static func _souvenir() -> Node3D:
	var all := Node3D.new()
	on(_plane(), Vector3(0, 0.10, 0), all).scale = Vector3.ONE * 1.5
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.16, "brushing": 0.1})
	on(Shapes.rope([Vector3(0, 0.06, 0.55), Vector3(0.10, 0.03, 0.72), Vector3(0.02, 0.03, 0.90)] as Array[Vector3], 0.02, steel), Vector3.ZERO, all)
	var ring := MeshInstance3D.new()
	ring.mesh = TorusMesh.new()
	ring.mesh.inner_radius = 0.17
	ring.mesh.outer_radius = 0.205
	ring.material_override = steel
	on(ring, Vector3(-0.02, 0.03, 1.08), all)
	_shade(all, Vector3(0, 0.005, 0.3), Vector2(1.6, 2.0))
	all.position = Vector3(2.35, 0, 0.10)
	all.rotation_degrees.y = -35
	_solid(all, Vector3(0, 0.12, 0.3), Vector3(1.2, 0.24, 1.9))
	return all


## A bicycle helmet lies on its back like a bowl. What she takes home goes in there.
static func _helmet(all: Node3D) -> void:
	var helmet := Node3D.new()
	helmet.name = "helmet"
	var shell := func(u: float, v: float, more: float) -> Vector3:
		var angle := u * TAU
		var lean := v * PI / 2
		var r := (0.98 + more) * sin(lean)
		return Vector3(cos(angle) * r * 1.12, 0.98 - (0.88 + more) * cos(lean) - 0.04 * cos(angle * 2.0) * sin(lean), sin(angle) * r * 0.90)
	helmet.add_child(Looks.sheet(func(u: float, v: float) -> Vector3: return shell.call(u, v, 0.09), Shapes.paint(Color("f2c230"), 0.25), 72, 26))
	helmet.add_child(Looks.sheet(func(u: float, v: float) -> Vector3: return shell.call(u, v, 0.0), Shapes.paint(Color("33363d"), 0.9), 72, 26, true))
	var rim: Array[Vector3] = []
	for i in 41:
		rim.append(shell.call(i / 40.0, 1.0, 0.045))
	helmet.add_child(Shapes.rope(rim, 0.055, Shapes.paint(Color("23262c"), 0.6)))
	for side: float in [-1.0, 1.0]:
		var strap: Array[Vector3] = [shell.call(0.25 * side + 0.5, 0.98, 0.05), Vector3(-0.15, 1.12, 1.02 * side), Vector3(0.05, 0.70, 1.22 * side), Vector3(0.10, 0.12, 1.30 * side), Vector3(0.45, 0.03, 1.38 * side)]
		helmet.add_child(Shapes.rope(strap, 0.035, Shapes.paint(Color("17181c"), 0.8)))
	for k in 3:
		# Reflecting stickers.
		helmet.add_child(Looks.sheet(func(u: float, v: float) -> Vector3: return shell.call(0.16 + 0.08 * k + 0.05 * u, lerpf(0.55, 0.80, v), 0.10), _glow(Color("fff6dc")), 8, 8))
	_shade(helmet, Vector3(0.05, 0.006, 0.05), Vector2(2.4, 2.1))
	on(helmet, Vector3(3.10, 0, 0.00), all, Vector3(0, 12, 0))
	_solid(all, Vector3(3.10, 0.45, 0.0), Vector3(1.20, 0.80, 0.95), 12)
	_phone(all, "Новый\nзаказ", "суши · на гору", Vector3(4.66, 0, 0.62), -10)


## A card on the wood.
static func _card(words: String, paper: Color, ink: Color, size: Vector2, letters: int, small := "") -> Node3D:
	var all := Node3D.new()
	_shade(all, Vector3(0.02, 0.004, 0.03), size * 1.3)
	on(Shapes.rounded_box(Vector3(size.x, 0.02, size.y), 0.008, Shapes.paint(paper, 0.6)), Vector3(0, 0.012, 0), all)
	var label := Looks._words(words, letters, ink, Vector3(0, 0.0245, -0.10 if small else 0.0), all)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if small:
		Looks._words(small, 26, ink, Vector3(0.20, 0.0245, size.y / 2 - 0.12), all)
	all.position = Vector3(2.52, 0, 0.40)
	all.rotation_degrees.y = 7
	return all


## Plasters for the cook's fingers.
static func _plasters() -> Node3D:
	var all := Node3D.new()
	_shade(all, Vector3(0.05, 0.005, 0.05), Vector2(1.8, 1.4))
	on(Shapes.rounded_box(Vector3(1.40, 0.34, 0.95), 0.03, Shapes.paint(Color("f4f1ea"), 0.45)), Vector3(0, 0.17, 0), all)
	on(Shapes.rounded_box(Vector3(1.405, 0.10, 0.955), 0.02, Shapes.paint(Color("cf3b36"), 0.45)), Vector3(0, 0.09, 0), all)
	for size: Vector3 in [Vector3(0.24, 0.006, 0.08), Vector3(0.08, 0.006, 0.24)]:
		on(Shapes.rounded_box(size, 0.002, Shapes.paint(Color("cf3b36"), 0.45)), Vector3(-0.48, 0.342, -0.24), all)
	Looks._words("Для повара", 58, Color("2a2f3a"), Vector3(0.13, 0.345, -0.22), all)
	Looks._words("режьте осторожно", 38, Color("2a2f3a"), Vector3(0.02, 0.345, 0.14), all)
	all.position = Vector3(1.35, 0, 0.55)
	all.rotation_degrees.y = 8
	_solid(all, Vector3(0, 0.17, 0), Vector3(1.40, 0.34, 0.95))
	return all


# --- To eat with --------------------------------------------------------------------------------

## A soup spoon, held like the fork: its bowl is where the tines would be.
static func spoon() -> Node3D:
	var node := Node3D.new()
	var steel := Shapes.shaded(Steel, {"tone": Color("d9d5d0"), "rough": 0.16, "brushing": 0.15})
	node.add_child(Shapes.rope([Vector3(0, 0.02, 0.85), Vector3(0, 0.03, 0.4), Vector3(0, 0.0, -0.3), Vector3(0, -0.03, -0.90), Vector3(0, -0.06, -1.12)] as Array[Vector3], 0.055, steel, 0.045))
	for under: float in [0.0, 1.0]:
		node.add_child(Looks.sheet(func(u: float, v: float) -> Vector3:
			var angle := u * TAU
			return Vector3(cos(angle) * v * 0.23, -0.07 - 0.13 * (1.0 - v * v) - 0.012 * under, -1.38 + sin(angle) * v * 0.33), steel, 40, 12, under < 0.5))
	return node


## «ещё» or "more", written on a plate with spaghetti. One child for every letter.
static func more() -> Node3D:
	var all := Node3D.new()
	var paint := Shapes.paint(Color("e2b86f"), 0.32)
	if Words.tongue != "ru":
		var m: Array[Vector3] = [Vector3(-0.30, 0, -0.20), Vector3(-0.29, 0, 0.24), Vector3(-0.28, 0, -0.02), Vector3(-0.15, 0, -0.20), Vector3(-0.02, 0, -0.04), Vector3(-0.01, 0, 0.23), Vector3(0.0, 0, -0.02), Vector3(0.14, 0, -0.20), Vector3(0.27, 0, -0.02), Vector3(0.29, 0, 0.24)]
		var o: Array[Vector3] = [Vector3(0.04, 0, -0.21), Vector3(-0.14, 0, -0.14), Vector3(-0.20, 0, 0.03), Vector3(-0.12, 0, 0.20), Vector3(0.04, 0, 0.23), Vector3(0.18, 0, 0.12), Vector3(0.19, 0, -0.07), Vector3(0.09, 0, -0.20), Vector3(-0.02, 0, -0.21)]
		var r: Array[Vector3] = [Vector3(-0.12, 0, -0.20), Vector3(-0.10, 0, 0.24), Vector3(-0.09, 0, 0.02), Vector3(0.0, 0, -0.15), Vector3(0.13, 0, -0.20)]
		var last: Array[Vector3] = [Vector3(-0.17, 0, 0.03), Vector3(0.0, 0, 0.0), Vector3(0.17, 0, -0.04), Vector3(0.10, 0, -0.19), Vector3(-0.06, 0, -0.19), Vector3(-0.18, 0, -0.04), Vector3(-0.15, 0, 0.14), Vector3(0.02, 0, 0.23), Vector3(0.20, 0, 0.15)]
		for one: Array in [[m, -0.62], [o, 0.0], [r, 0.40], [last, 0.80]]:
			var piece := Node3D.new()
			piece.add_child(Shapes.rope(one[0], 0.034, paint, -1.0, 8, 10))
			on(piece, Vector3(one[1] - 0.08, 0, 0), all)
		return all
	var e: Array[Vector3] = [Vector3(-0.24, 0, 0.02), Vector3(0.0, 0, -0.02), Vector3(0.20, 0, -0.08), Vector3(0.12, 0, -0.25), Vector3(-0.08, 0, -0.26), Vector3(-0.22, 0, -0.08), Vector3(-0.18, 0, 0.16), Vector3(0.02, 0, 0.24), Vector3(0.24, 0, 0.12)]
	var w: Array[Vector3] = [Vector3(-0.30, 0, -0.26), Vector3(-0.31, 0, 0.10), Vector3(-0.20, 0, 0.23), Vector3(-0.05, 0, 0.14), Vector3(-0.02, 0, -0.24), Vector3(-0.01, 0, 0.12), Vector3(0.10, 0, 0.23), Vector3(0.24, 0, 0.14), Vector3(0.27, 0, -0.26), Vector3(0.28, 0, 0.16), Vector3(0.36, 0, 0.26), Vector3(0.33, 0, 0.42)]
	for i in 3:
		var letter := Node3D.new()
		letter.add_child(Shapes.rope(w if i == 1 else e, 0.036, paint, -1.0, 8, 10))
		if i == 2:
			for x: float in [-0.10, 0.10]:
				letter.add_child(Shapes.limb(Vector3(x, 0, -0.42), Vector3(x + 0.03, 0, -0.38), 0.036, paint))
		on(letter, Vector3([-0.56, 0.02, 0.62][i], 0, 0), all)
	return all
