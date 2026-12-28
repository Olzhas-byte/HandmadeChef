extends RefCounted
## The shelf of things that the cook may add on his own: how they look in the store room and how they lie on a plate.
## What the guests think of them is in regulars.gd.

const Shapes := preload("res://game/shapes.gd")

## Small things strewn over the dish: [how many, how wide, smallest, largest, flat, long, tones].
const STREWN := {
	"salt": [130, 0.64, 0.016, 0.032, 0.8, 1.0, [Color("f4efe6"), Color("e4ddd0")]],
	"pepper": [100, 0.64, 0.016, 0.036, 0.8, 1.0, [Color("2c211b"), Color("4a382c"), Color("1c1512")]],
	"sugar": [190, 0.64, 0.012, 0.026, 0.7, 1.0, [Color("f6f2ec"), Color("ffffff")]],
	"smoke": [260, 0.70, 0.018, 0.044, 0.4, 1.0, [Color("d8541a"), Color("ea7424"), Color("b8380e")]],
	"garlic": [15, 0.46, 0.080, 0.125, 0.24, 0.72, [Color("efe2bd"), Color("e5d3a4")]],
	"basil": [9, 0.42, 0.190, 0.290, 0.16, 0.55, [Color("3f8a34"), Color("57a042"), Color("2f7430")]],
	"ginger": [26, 0.46, 0.120, 0.190, 0.18, 0.20, [Color("e2b84e"), Color("d2a23a"), Color("ecc868")]],
}


## Lays it on the dish. `top` tells how high the food reaches at a place (x, z). What is strewn comes back in the first
## list, whole things in the second: the counter treats them as herbs and as sour cream.
static func add(id: String, plate: Node3D, top: Callable, random: RandomNumberGenerator) -> Array:
	var strewn := []
	var whole := []
	if STREWN.has(id):
		var how: Array = STREWN[id]
		var speck := SphereMesh.new()
		speck.radius = 0.5
		speck.height = 1.0
		speck.radial_segments = 6 if how[0] > 30 else 10
		speck.rings = 3 if how[0] > 30 else 5
		var places: Array[Transform3D] = []
		for i in how[0]:
			var flat: Vector2 = Vector2.from_angle(random.randf() * TAU if how[0] > 30 else i * 2.4) * how[1] * sqrt(random.randf() if how[0] > 30 else (i + 0.5) / how[0])
			var size: float = random.randf_range(how[2], how[3])
			var turn := Basis.from_euler(Vector3(random.randf_range(-0.35, 0.35), random.randf() * TAU, random.randf_range(-0.3, 0.3)))
			places.append(Transform3D(turn.scaled_local(Vector3(size * how[5], size * how[4], size)), Vector3(flat.x, top.call(flat) + 0.012, flat.y)))
		var tones: Array[Color] = []
		tones.assign(how[6])
		strewn.append(Shapes.crowd(speck, places, _coloured(), tones))
	elif id == "chili":
		var ring := TorusMesh.new()
		ring.inner_radius = 0.30
		ring.outer_radius = 0.50
		ring.rings = 14
		ring.ring_segments = 6
		var places: Array[Transform3D] = []
		for i in 16:
			var flat := Vector2.from_angle(i * 2.4) * 0.46 * sqrt((i + 0.5) / 16.0)
			var size := random.randf_range(0.09, 0.14)
			var turn := Basis.from_euler(Vector3(random.randf_range(-0.4, 0.4), random.randf() * TAU, random.randf_range(-0.4, 0.4)))
			places.append(Transform3D(turn.scaled_local(Vector3(size, size, size)), Vector3(flat.x, top.call(flat) + 0.02, flat.y)))
		strewn.append(Shapes.crowd(ring, places, _coloured(), [Color("d3221a"), Color("b8160f"), Color("e4402a")] as Array[Color]))
	elif id == "lemon":
		for at in [Vector3(-0.20, 0.30, 0.10), Vector3(0.14, -0.35, 0.22)]:
			# The counter changes the scale of whole things while they are eaten, so the slice lies in a holder.
			var slice := Node3D.new()
			slice.add_child(_lemon_slice())
			slice.position = Vector3(at.x, top.call(Vector2(at.x, at.z)) + 0.05, at.z)
			slice.rotation = Vector3(0.22, at.y * 3.0, at.y * 0.5)
			whole.append(slice)
	elif id == "butter":
		var pat := Node3D.new()
		pat.position = Vector3(0.0, top.call(Vector2.ZERO) + 0.03, 0.04)
		var pool := Shapes.ball(0.26, Shapes.paint(Color("f0c04a"), 0.2), Vector3(1.0, 0.09, 0.82))
		pat.add_child(pool)
		var block := Shapes.rounded_box(Vector3(0.30, 0.11, 0.24), 0.035, Shapes.paint(Color("f7dc7e"), 0.3))
		block.position = Vector3(0.01, 0.055, 0.0)
		block.rotation.y = 0.5
		pat.add_child(block)
		whole.append(pat)
	elif id == "honey":
		var gold := Shapes.paint(Color("cf7f10"), 0.1)
		for way in [0.0, 1.35]:
			var line: Array[Vector3] = []
			for i in 15:
				var flat := Vector2(lerpf(-0.42, 0.42, i / 14.0), 0.20 * sin(i * 1.5 + way)).rotated(way)
				# Thick as it is, it hangs from one piece to the next and does not fall into every gap.
				var high: float = top.call(flat) + 0.022
				line.append(Vector3(flat.x, maxf(high, line[-1].y - 0.05) if line.size() else high, flat.y))
			var thread := Node3D.new()
			thread.add_child(Shapes.rope(line, 0.021, gold))
			whole.append(thread)
	for node: Node3D in strewn + whole:
		plate.add_child(node)
	return [strewn, whole]


static func _coloured() -> StandardMaterial3D:
	var paint := Shapes.paint(Color.WHITE, 0.6)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	return paint


static func _lemon_slice(size := 0.19) -> Node3D:
	var slice := Node3D.new()
	var rind := Shapes.lathe(PackedVector2Array([Vector2(0, -0.10), Vector2(0.96, -0.10), Vector2(1.0, 0.0), Vector2(0.96, 0.10), Vector2(0, 0.10)]), Shapes.paint(Color("f2c21c"), 0.3), 28)
	slice.add_child(rind)
	var pith := Shapes.lathe(PackedVector2Array([Vector2(0.86, 0.10), Vector2(0.86, 0.125), Vector2(0, 0.125)]), Shapes.paint(Color("fbf3cf")), 28)
	slice.add_child(pith)
	var flesh := Shapes.paint(Color("f8d94a"), 0.3)
	for i in 8:
		var part := Shapes.ball(0.30, flesh, Vector3(1.18, 0.12, 0.62))
		var angle := TAU * i / 8.0
		part.position = Vector3(cos(angle) * 0.48, 0.115, -sin(angle) * 0.48)
		part.rotation.y = angle
		slice.add_child(part)
	slice.scale = Vector3.ONE * size
	return slice


## How it stands in the store room, about one unit high.
static func thing(id: String) -> Node3D:
	var node := Node3D.new()
	var put := func(part: Node3D, at := Vector3.ZERO, turn := Vector3.ZERO) -> Node3D:
		part.position = at
		part.rotation = turn
		node.add_child(part)
		return part
	var wood := Shapes.paint(Color("a8662f"))
	var dark := Shapes.paint(Color("6b3a1c"))
	var china := Shapes.paint(Color("e9e2d6"), 0.2)
	match id:
		"salt", "smoke":
			var rough := wood if id == "salt" else Shapes.paint(Color("2c4a52"), 0.2)
			put.call(Shapes.lathe(Shapes.smooth([Vector2(0, 0), Vector2(0.42, 0), Vector2(0.60, 0.16), Vector2(0.66, 0.44), Vector2(0.60, 0.46), Vector2(0.52, 0.36), Vector2(0, 0.36)] as Array[Vector2]), rough))
			var heap := Color("f3eee4") if id == "salt" else Color("c2481a")
			put.call(Shapes.lathe(Shapes.smooth([Vector2(0.54, 0.36), Vector2(0.40, 0.52), Vector2(0.16, 0.70), Vector2(0, 0.74)] as Array[Vector2]), Shapes.paint(heap)))
			if id == "salt":
				node.add_child(Shapes.limb(Vector3(0.12, 0.62, 0.16), Vector3(0.74, 0.98, 0.10), 0.05, dark))
				put.call(Shapes.ball(0.17, dark, Vector3(1.2, 0.5, 0.9)), Vector3(0.08, 0.58, 0.12))
		"pepper":
			put.call(Shapes.lathe(Shapes.smooth([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.36, 0.10), Vector2(0.22, 0.36), Vector2(0.20, 0.52), Vector2(0.30, 0.78), Vector2(0.28, 0.84), Vector2(0, 0.86)] as Array[Vector2]), dark))
			put.call(Shapes.lathe(PackedVector2Array([Vector2(0.24, 0.85), Vector2(0.26, 0.87), Vector2(0.24, 0.90), Vector2(0, 0.90)]), Shapes.paint(Color("d8b060"), 0.2)))
			put.call(Shapes.ball(0.27, dark, Vector3(1, 0.86, 1)), Vector3(0, 1.10, 0))
			put.call(Shapes.ball(0.07, Shapes.paint(Color("d8b060"), 0.2)), Vector3(0, 1.36, 0))
			for i in 5:
				put.call(Shapes.ball(0.06, Shapes.paint(Color("2c211b"))), Vector3(0.44 + 0.13 * (i % 3), 0.06, 0.30 - 0.14 * (i % 2) + 0.02 * i))
		"lemon":
			put.call(Shapes.ball(0.42, Shapes.paint(Color("f2c21c"), 0.3), Vector3(1.24, 1, 1)), Vector3(-0.12, 0.42, -0.2), Vector3(0, 0.4, 0.12))
			put.call(Shapes.ball(0.10, Shapes.paint(Color("e6b414"), 0.3), Vector3(1.4, 1, 1)), Vector3(0.36, 0.48, -0.40), Vector3(0, 0.4, 0))
			put.call(_lemon_slice(0.40), Vector3(0.30, 0.38, 0.34), Vector3(1.10, 0.25, 0))
		"butter":
			put.call(Shapes.rounded_box(Vector3(1.5, 0.10, 0.95), 0.05, china), Vector3(0, 0.05, 0))
			put.call(Shapes.rounded_box(Vector3(0.80, 0.42, 0.55), 0.05, Shapes.paint(Color("f7dc7e"), 0.3)), Vector3(-0.18, 0.31, 0))
			put.call(Shapes.rounded_box(Vector3(0.12, 0.40, 0.53), 0.04, Shapes.paint(Color("f9e494"), 0.3)), Vector3(0.42, 0.19, 0.02), Vector3(0, 0, -1.15))
		"sugar":
			for at in [Vector3(-0.36, 0.19, 0.12), Vector3(0.10, 0.19, 0.26), Vector3(0.44, 0.19, -0.10), Vector3(-0.04, 0.19, -0.26), Vector3(0.02, 0.56, 0.04)]:
				put.call(Shapes.rounded_box(Vector3.ONE * 0.37, 0.045, Shapes.paint(Color("f6f1e8"))), at, Vector3(0, at.x * 2.0 + at.z, 0))
		"garlic":
			var skin := Shapes.paint(Color("efe4d2"))
			for i in 7:
				var angle := TAU * i / 7.0
				put.call(Shapes.ball(0.30, skin, Vector3(0.86, 1.25, 0.86)), Vector3(cos(angle) * 0.24, 0.36, sin(angle) * 0.24), Vector3(sin(angle) * -0.35, 0, cos(angle) * 0.35))
			put.call(Shapes.rope([Vector3(0, 0.55, 0), Vector3(0.02, 0.80, 0), Vector3(0.07, 1.10, 0.02)] as Array[Vector3], 0.13, skin, 0.05))
			put.call(Shapes.ball(0.17, Shapes.paint(Color("e6d2c4")), Vector3(1.4, 0.9, 0.8)), Vector3(0.62, 0.15, 0.34), Vector3(0, 0.6, 0))
		"basil":
			var stem := Shapes.paint(Color("5f9c3c"))
			put.call(Shapes.rope([Vector3(0, 0, 0), Vector3(0.03, 0.45, 0), Vector3(-0.02, 0.95, 0)] as Array[Vector3], 0.045, stem, 0.03))
			for i in 9:
				var leaf := Shapes.ball(0.34, Shapes.paint([Color("3f8a34"), Color("57a042"), Color("4a9639")][i % 3]), Vector3(1.0, 0.20, 0.62))
				var angle := i * 2.4
				var holder := Node3D.new()
				leaf.position = Vector3(0.30 - 0.012 * i, 0, 0)
				holder.add_child(leaf)
				put.call(holder, Vector3(0, 0.30 + 0.085 * i, 0), Vector3(0, angle, 0.45 + 0.05 * i))
		"chili":
			for i in 2:
				var red := Shapes.paint([Color("d3221a"), Color("bd170f")][i], 0.2)
				var side := 1.0 - 2.0 * i
				var pod := Node3D.new()
				pod.add_child(Shapes.rope([Vector3(-0.62, 0.17, 0), Vector3(-0.2, 0.19, 0.10), Vector3(0.28, 0.16, 0.06), Vector3(0.74, 0.20, -0.14)] as Array[Vector3], 0.16, red, 0.02))
				pod.add_child(Shapes.ball(0.17, red, Vector3(0.8, 1, 1)))
				pod.get_child(1).position = Vector3(-0.62, 0.17, 0)
				pod.add_child(Shapes.rope([Vector3(-0.66, 0.18, 0), Vector3(-0.82, 0.24, 0.02), Vector3(-0.96, 0.38, 0.02)] as Array[Vector3], 0.075, Shapes.paint(Color("4c8a33")), 0.04))
				put.call(pod, Vector3(0, 0.12 * i, 0.20 * side), Vector3(0, 0.45 * side, 0))
		"ginger":
			var root := Shapes.paint(Color("d3a562"))
			for lump in [[-0.35, 0.24, 0.0, 0.26, 1.5, 0.2], [0.18, 0.26, 0.06, 0.25, 1.4, -0.3], [0.52, 0.46, 0.0, 0.17, 1.4, 0.9], [-0.12, 0.52, 0.02, 0.16, 1.3, 1.3], [-0.62, 0.42, 0.04, 0.15, 1.3, 2.1], [0.30, 0.14, 0.30, 0.15, 1.3, 0.0]]:
				put.call(Shapes.ball(lump[3], root, Vector3(lump[4], 1, 0.95)), Vector3(lump[0], lump[1], lump[2]), Vector3(0, 0, lump[5]))
			put.call(Shapes.lathe(PackedVector2Array([Vector2(0.17, 0), Vector2(0.17, 0.04), Vector2(0, 0.04)]), Shapes.paint(Color("efcf6a"))), Vector3(0.70, 0.58, 0.02), Vector3(0, 0, -0.75))
		"honey":
			var gold := Shapes.paint(Color("e8981c"), 0.1)
			put.call(Shapes.lathe(Shapes.smooth([Vector2(0, 0), Vector2(0.42, 0), Vector2(0.56, 0.14), Vector2(0.58, 0.46), Vector2(0.44, 0.72), Vector2(0.44, 0.78), Vector2(0.38, 0.78), Vector2(0, 0.76)] as Array[Vector2]), gold))
			put.call(Shapes.lathe(PackedVector2Array([Vector2(0.45, 0.70), Vector2(0.50, 0.74), Vector2(0.50, 0.82), Vector2(0.45, 0.86), Vector2(0.38, 0.84), Vector2(0.38, 0.78)]), Shapes.paint(Color("f6ead2"), 0.2)))
			node.add_child(Shapes.limb(Vector3(0.05, 0.72, 0), Vector3(0.52, 1.30, 0), 0.05, wood))
			put.call(Shapes.rounded_box(Vector3(0.52, 0.30, 0.03), 0.01, Shapes.paint(Color("f6ead2"))), Vector3(0, 0.32, 0.575))
	return node
