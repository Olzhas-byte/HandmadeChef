extends SceneTree
## Plays with a pretend finger and looks at every moment whether something goes through something, see touch.gd.
## godot --headless --fixed-fps 60 --path . --script res://tools/touching.gd -- <vegetables to cut | dishes to cook | guests>

const Touch := preload("res://tools/touch.gd")
const Recipes := preload("res://game/recipes.gd")
const Adding := preload("res://tools/adding.gd")
var touch_ := Touch.new()
var cooking: Node3D
func finger(a: Vector2, kind: int) -> void:
	var e: InputEvent = InputEventScreenDrag.new() if kind == 1 else InputEventScreenTouch.new()
	e.position = a
	if kind != 1:
		e.pressed = kind == 0
	root.push_input(e, true)
func frames(n: int, when: String) -> void:
	for i in n:
		await process_frame
		if i % 2 == 0:
			touch_.kitchen(cooking, when)
func swipe(from: Vector3, to: Vector3, when: String) -> void:
	var a: Vector2 = cooking.camera.unproject_position(from)
	var b: Vector2 = cooking.camera.unproject_position(to)
	finger(a, 0)
	for i in range(1, 13):
		finger(a.lerp(b, i / 12.0), 1)
		await frames(1, when)
	finger(b, 2)
	await frames(24, when)
func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	load("res://game/progress.gd").pretend = 10
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args[0] == "feast":
		await feast()
	elif load("res://game/looks.gd").GUESTS.has(args[0]):
		for who in args:
			await guest(who)
	elif Recipes.ALL.any(func(dish: Dictionary) -> bool: return dish.id == args[0]):
		for dish in args:
			await cook(dish)
	else:
		var room: Node = load("res://game/kitchen.tscn").instantiate()
		root.add_child(room)
		await process_frame
		cooking = room.cooking
		await frames(30, "start")
		for kind in args:
			cooking.start_free(kind)
			await frames(90, kind + " laid")
			for n in 5:
				var ends: Vector2 = cooking._reach(cooking.held)
				if ends.y - ends.x < 0.3: break
				var x := ends.y - (ends.y - ends.x) / (6 - n)
				await swipe(Vector3(x, 0.4, 1.5), Vector3(x + 0.1 * (n % 3 - 1), 0.4, -0.5), "%s cut %d" % [kind, n])
			var ends: Vector2 = cooking._reach(cooking.held)
			await swipe(Vector3(ends.y + 0.4, 0.4, 0.45), Vector3(ends.x - 0.5, 0.4, 0.40), kind + " along")
	var ok := touch_.report()
	print("All checks passed" if ok else "FAILED")
	quit(0 if ok else 1)
func cook(dish: String) -> void:
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	cooking = room.cooking
	cooking.start(dish)
	for kind in cooking.recipe.order:
		await frames(80, "order")
		for n in 7:
			var ends: Vector2 = cooking._reach(cooking.held)
			var x := lerpf(ends.x, ends.y, 1.0 - 1.0 / (8 - n))
			for piece in cooking.pieces.duplicate():
				cooking.cut(piece, Vector3(x, 0.5, 1.6), Vector3(x, 0.5, -0.6))
		cooking.send_to_pot()
		await frames(260, "drop")
	if cooking.recipe.adds != "":
		await Adding.all(cooking, self)
		if cooking.recipe.adds == "beaten":
			await stir(120)
			# Forty thin pieces in one pan: two may rest in each other until the spoon comes by again.
			# A cook stirs on, so what the spoon parts is fine, and what it does not is stuck for good.
			if touch_.pieces(cooking.in_pot)[0] >= Touch.DEEPEST:
				await stir(60)
	await lie(cooking.in_pot, dish + ", pot")
	for piece in cooking.in_pot:
		piece.done = 1.0
	cooking.serve()
	await frames(420, "serve")
	await lie(cooking.in_bowl, dish + ", dish")
	room.free()


func stir(moves: int) -> void:
	for i in moves:
		var a := Vector2.from_angle(i * 0.17) * (0.2 + 0.6 * fmod(i * 0.023, 1.0))
		var b := Vector2.from_angle(i * 0.17 + 0.17) * (0.2 + 0.6 * fmod(i * 0.023, 1.0))
		cooking._stir(cooking.camera.unproject_position(Vector3(0.75 + a.x, cooking._level(), -1.95 + a.y)), cooking.camera.unproject_position(Vector3(0.75 + b.x, cooking._level(), -1.95 + b.y)))
		await frames(1, "tear")
	await frames(90, "rest")


## Pieces push each other while they find their places, and for a moment that goes a little deeper.
## So they are looked at for two seconds: what never comes apart is stuck.
func lie(all: Array, where: String) -> void:
	var least := [INF, []]
	for look in 8:
		var now := touch_.pieces(all)
		if now[0] < least[0]:
			least = now
		await frames(15, where)
	touch_.note("%s, %d pieces / each other" % [where, all.size()], least[0], least[1])


## Everybody at the last supper, side by side, while each of them speaks.
func feast() -> void:
	var bar: Node3D = load("res://game/counter.gd").new()
	root.add_child(bar)
	bar.invite("thomas")
	bar.clear()
	bar.lay_feast(true)
	var bowl := Node3D.new()
	bowl.set_meta("pieces", [])
	bowl.set_meta("deep", true)
	bar.serve(bowl, 2)
	await create_timer(1.2).timeout
	for names in load("res://game/feast.gd").ROUNDS:
		bar.seat(names)
		for who in names:
			if who == "":
				continue
			bar.speak(who)
			for i in 110:
				await process_frame
				if i % 5 == 4:
					touch_.company(bar, who + " speaks")
	bar.free()


func guest(who: String) -> void:
	touch_.clothes(who)
	var bar: Node3D = load("res://game/counter.gd").new()
	root.add_child(bar)
	bar.invite(who)
	bar.clear()
	var state := {"now": "come", "over": false}
	var play := func() -> void:
		await bar.come()
		state.now = "sit"
		await create_timer(0.5).timeout
		if who == "thomas":
			state.now = "pat"
			bar.point_beside()
			await create_timer(2.5).timeout
			state.now = "flinch"
			bar.flinch()
			await create_timer(2.6).timeout
		var plate := Node3D.new()
		var pieces := []
		for i in 12:
			var bit := MeshInstance3D.new()
			bit.mesh = BoxMesh.new()
			bit.mesh.size = Vector3.ONE * 0.2
			bit.position = Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.75 * sqrt(i / 12.0) + Vector3(0, 0.19, 0)
			bit.set_meta("why", "" if i < 9 else "hated" if who == "emma" else "raw")
			bit.set_meta("kind", "tomato")
			plate.add_child(bit)
			pieces.append(bit)
		plate.set_meta("pieces", pieces)
		if who in ["leo", "oscar", "aya"]:
			plate.set_meta("deep", true)
			for bit: Node3D in pieces:
				bit.position = Vector3(bit.position.x * 0.8, 0.45, bit.position.z * 0.8)
		else:
			plate.set_meta("sauce", Node3D.new())
		state.now = "serve"
		bar.serve(plate, 0)
		await create_timer(1.2).timeout
		state.now = "eat"
		await bar.eat(0.5 if who == "emma" else 1.0)
		if who == "emma":
			state.now = "doze"
			await bar.doze()
			await create_timer(1.0).timeout
			state.now = "wake"
			bar.wake()
			await create_timer(0.8).timeout
		if who == "leo":
			state.now = "drum"
			bar.drum()
			await create_timer(4.0).timeout
		if who == "sofi":
			state.now = "arrange"
			await bar.arrange(pieces.slice(9), [Vector3(-0.5, 0, 0.14), Vector3(0.5, 0, 0.14), Vector3(0.1, 0, 0.63)])
		if who == "nora":
			state.now = "write"
			await bar.write_more()
		state.now = "lay fork"
		await bar.lay_fork(who in ["sofi", "nora"])
		await create_timer(0.8).timeout
		state.now = "leave"
		await bar.leave()
		state.over = true
	play.call()
	var count := 0
	while not state.over:
		await process_frame
		count += 1
		if count % 3 == 0 and bar.guest.visible:
			touch_.counter(bar, state.now)
	bar.free()
