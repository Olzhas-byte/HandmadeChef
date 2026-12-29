extends SceneTree
## Draws the kitchen and saves a picture. Run it through scripts/shot.sh.
## Second argument "play" plays a whole dish with a pretend finger and saves a picture of every step.
## Third argument: a dish (borscht, soup, salad), or a vegetable to stop after.
## Second argument "feel" cuts vegetables on the free board: third argument "carrot,tomato".
## Second argument "night" plays the first night of the story; third argument: which pictures, like "eat,plates"; "raw" leaves something to refuse.
## Second argument "produce" draws the little pictures of the vegetables, game/textures/produce.
## "icon" as the fourth argument draws the served dish for its card, see icon().
## Fourth argument: only the pictures whose names hold one of these words, like "knife,bowl". Faster.

const Progress := preload("res://game/progress.gd")

var target := "build/shot.png"
var cooking: Node3D
var only: PackedStringArray = []


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		target = args[0]
	# "level" plays from the very beginning of the game, with the levels as they are.
	Progress.pretend = 0 if args.size() > 1 and args[1] == "level" else 10
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	RenderingServer.render_loop_enabled = false
	root.add_child(kitchen)
	await process_frame
	cooking = kitchen.cooking
	await pause(0.5)
	await save("")
	if args.size() > 1 and args[1] == "play":
		if args.size() > 3:
			only = args[3].split(",")
		await _play(args[2] if args.size() > 2 else "all")
	if args.size() > 1 and args[1] == "feel":
		for kind in (args[2] if args.size() > 2 else "carrot,tomato,cucumber").split(","):
			await _feel(kind)
	if args.size() > 1 and args[1] == "night":
		if args.size() > 2:
			only = args[2].split(",")
		await _night(kitchen.night)
	if args.size() > 1 and args[1] == "level":
		await _levels()
	if args.size() > 1 and args[1] == "lessons":
		await _lessons(args[2] if args.size() > 2 else "salad")
	if args.size() > 1 and args[1] == "feast":
		if args.size() > 2:
			only = args[2].split(",")
		await _feast(kitchen.night)
	if args.size() > 1 and args[1] == "models":
		for who in (args[2] if args.size() > 2 else ",".join(cooking.Regulars.ALL.keys())).split(","):
			await _model(kitchen.night, who)
	if args.size() > 1 and args[1] == "guests":
		await _guests()
	if args.size() > 1 and args[1] == "spices":
		await _spices(args[2] if args.size() > 2 else "salad")
	if args.size() > 1 and args[1] == "knives":
		await _knives()
	if args.size() > 1 and args[1] == "things":
		await _things()
	if args.size() > 1 and args[1] == "produce":
		for kind in cooking.Produce.KINDS:
			if not kind in cooking.Produce.MADE and (args.size() < 3 or kind in args[2].split(",")):
				await _produce(kind)
	quit()


## One vegetable on the free board: the knife just in, half way, and what is left after many cuts.
func _feel(kind: String) -> void:
	cooking.start_free(kind)
	await pause(1.4)
	var ends: Vector2 = cooking._reach(cooking.held)
	var half: float = cooking.Produce.widest(kind)
	for shares in [["_1_in", 0.27], ["_2_half", 0.62]]:
		var x: float = cooking._reach(cooking.held).y - half * 0.55
		var a: Vector2 = cooking.camera.unproject_position(Vector3(x, 0.22 + half, 0.42 + half + 0.35))
		var b: Vector2 = cooking.camera.unproject_position(Vector3(x, 0.22 + half, 0.42 - half - 0.35))
		var stop: float = (0.35 + 2.0 * half * shares[1]) / (0.7 + 2.0 * half)
		touch(a, true)
		for i in range(1, 25):
			var event := InputEventScreenDrag.new()
			event.position = a.lerp(b, stop * i / 24.0)
			root.push_input(event, true)
			await process_frame
		await pause(0.2)
		await save("_%s%s" % [kind, shares[0]])
		for i in range(1, 9):
			var event := InputEventScreenDrag.new()
			event.position = a.lerp(b, lerpf(stop, 1.0, i / 8.0))
			root.push_input(event, true)
			await process_frame
		touch(b, false)
		await pause(0.3)
	var step := (ends.y - ends.x) / 9.0
	for i in 5:
		var x: float = cooking._reach(cooking.held).y - step
		await swipe(Vector3(x, 0.55, 1.25), Vector3(x + (0.1 if i == 2 else 0.0), 0.55, -0.35))
	await pause(0.8)
	await save("_%s_3_after" % kind)


## What the cook sees while growing: the menu, an order, a new level, the whole way.
func _levels() -> void:
	var ui: CanvasLayer = cooking.ui
	Progress.pretend = 1
	cooking.restart()
	await pause(1.0)
	await save("_l1_menu")
	Progress.pretend = 4
	cooking.restart()
	await pause(1.0)
	await save("_l2_menu")
	cooking.Book.add(null, 1, "Салат")
	Progress.earn(9)
	for id in ["borscht", "soup"]:
		var recipe: Dictionary = cooking.Recipes.find(id)
		ui._open_order(recipe, cooking.Guests.order(id, 0, 0))
		await save("_l3_order_" + id)
	ui._open_way()
	await save("_l4_way")
	Progress.pretend = 0
	Progress._write({"seen": 3})
	for i in 5:
		cooking.Book.add(null, 3, "Салат")
	ui._tell_level()
	await save("_l5_level")


## What a beginner is shown: every lesson once, on this dish. The pretend finger does what the drawn one shows.
func _lessons(dish: String) -> void:
	var ui: CanvasLayer = cooking.ui
	var lessons: Control = cooking.lessons
	Progress.pretend = 0
	lessons.load_learned()
	if dish != "salad":
		Progress.pretend = 6
		lessons.drill = true
	cooking.restart()
	await pause(1.4)
	await save("_t_1_order")
	cooking.start(dish)
	await pause(1.9)
	await save("_t_2_cut")
	for i in cooking.recipe.order.size():
		for k in 4:
			var ends: Vector2 = cooking._reach(cooking.held)
			var x: float = ends.y - (ends.y - ends.x) * 0.2
			await swipe(Vector3(x, 0.52, 1.2), Vector3(x, 0.52, -0.4))
			if i == 0 and k == 0:
				await pause(1.6)
				await save("_t_3_more")
		await pause(1.7)
		if i < 2:
			await save("_t_4_after_%d" % i)
		cooking.send_to_pot()
		await pause(4.6)
	if cooking.recipe.eggs:
		await save("_t_5_egg")
		cooking._break_egg(cooking.camera.unproject_position(Vector3(0.9, 0.3, -1.9)))
	await pause(0.9)
	await save("_t_5_stove")
	if cooking.recipe.heat:
		await pause(7.0)
		await save("_t_6_scale")
		if cooking.recipe.foam:
			cooking.foam = 0.7
			await pause(1.0)
			await save("_t_6_foam")
			lessons.learn("foam")
		for one in cooking.in_pot + cooking.eggs:
			one.done = 1.0
		lessons.learn("scale")
		await pause(0.8)
		await save("_t_7_done")
	else:
		lessons.learn("stir")
		await pause(0.8)
		await save("_t_7_done")
	cooking.serve()
	await pause(3.0)
	await save("_t_8_garnish")
	cooking._garnish(cooking.camera.unproject_position(cooking.bowl.position + Vector3(0, 0.5, 0)))
	await pause(1.2)
	await save("_t_9_shelf")
	lessons.learn("shelf")
	await pause(0.8)
	await save("_t_9_give")
	cooking.Book.add(null, 3, "Салат")
	Progress.told()
	cooking.restart()
	await pause(1.4)
	await save("_t_a_stars")
	Progress.pretend = 4
	lessons.drill = true
	lessons.learn("stars")
	cooking.restart()
	await pause(1.4)
	await save("_t_b_night")
	ui._night_button.pressed.emit()
	await pause(0.8)
	await save("_t_c_notebook")
	load("res://game/guestbook.gd").page(ui, "emma")
	await pause(0.8)
	await save("_t_d_page")
	ui._close_sheet()
	lessons.learn("night")
	cooking.Story.remember({"seen": ["emma"]})
	cooking.restart()
	await pause(1.4)
	await save("_t_e_book")


## The guests cook for the cook. Third argument: which pictures, like "cut,round".
func _feast(night: Node) -> void:
	var talk: Node = night.talk
	var all := {}
	for who: String in cooking.Regulars.ALL:
		all[who] = {"chapter": 3, "found": true, "visits": 5}
	cooking.Story.remember({"seen": cooking.Story.NIGHTS.map(func(one: Dictionary) -> String: return one.id), "guests": all, "sat": true, "let_sleep": true})
	for i in 36:
		cooking.Book.add(null, 3, "Салат")
	cooking.restart()
	await pause(1.0)
	cooking.ui._night_button.pressed.emit()
	await pause(0.2)
	await save("_f_0_notebook")
	cooking.ui.find_child("feast", true, false).pressed.emit()
	var cut := -1
	var spoon := 0
	var last := ""
	var words := ""
	for i in 90000:
		await process_frame
		if night.scene != last:
			last = night.scene
			print(last)
			await pause(0.6)
		if night.scene == "cook" and cooking.phase == cooking.Phase.CUT and cut < cooking.step and cooking.cuts >= (cooking.step + 1) * 4:
			cut = cooking.step
			await pause(0.25)
			await save("_f_1_cut_%d" % cut)
		if talk.waiting:
			if talk.answers.size():
				if night.scene == "eat" and only_wants("spoon"):
					var button: Button = talk.answers[0]
					button.pressed.emit()
					spoon += 1
					for k in 4:
						await pause(0.52)
						await save("_f_3_spoon_%d_%d" % [spoon, k])
					continue
				await save("_f_%s_choice" % last)
				talk.answers[0].pressed.emit()
				continue
			talk._tapped()
			if talk._words.text != words:
				words = talk._words.text
				await pause(0.5)
				await save("_f_2_%s_%s" % [last, words.left(14).replace(" ", "-").replace("«", "").replace("?", "").replace("…", "")])
			talk._tapped()
		# The photo is taken from a frame that has to be drawn.
		RenderingServer.render_loop_enabled = last == "bye" and not talk.waiting and i % 20 == 0
		if last == "bye" and cooking.phase == cooking.Phase.LOOK:
			break
	await pause(1.0)
	await save("_f_9_menu")


func only_wants(part: String) -> bool:
	return only.is_empty() or Array(only).any(func(word: String) -> bool: return word.begins_with(part))


## The notebook, a page of it and the store room, half way through the game.
func _guests() -> void:
	var ui: CanvasLayer = cooking.ui
	var regulars: GDScript = cooking.Regulars
	Progress.pretend = 6
	Progress.earn(20)
	cooking.Story.remember({"seen": ["emma", "thomas", "mei", "sofi", "emma2"], "guests": {}})
	regulars.tasted("thomas", {"even": 0.5, "raw": 0.2, "soft": 0.0}, "honey", regulars.taste("thomas", "honey")[1])
	regulars.tasted("thomas", {"even": 0.8, "raw": 0.0, "soft": 0.0}, "basil", regulars.taste("thomas", "basil")[1])
	regulars.clue("thomas")
	regulars.clue("thomas")
	regulars.tasted("mei", {"even": 0.8, "raw": 0.0, "soft": 0.0}, "sugar", regulars.taste("mei", "sugar")[1])
	regulars.keep("mei", {"found": true, "chapter": 1})
	cooking.restart()
	await pause(1.0)
	await save("_g0_menu")
	ui.Guestbook.open(ui)
	await pause(0.2)
	await save("_g1_all")
	ui.Guestbook.page(ui, "thomas")
	await pause(0.2)
	await save("_g2_thomas")
	ui._open_store()
	await pause(0.2)
	await save("_g3_store")
	ui._open_about(false)
	await pause(0.2)
	await save("_g4_settings")


## Every spice on the same plate, one after another.
func _spices(dish: String) -> void:
	for one in cooking.Regulars.SPICES:
		cooking.restart()
		cooking.start(dish)
		for kind in cooking.recipe.order:
			var ends: Vector2 = cooking._reach(cooking.held)
			for i in 5:
				for piece in cooking.pieces.duplicate():
					var x := lerpf(ends.x, ends.y, (i + 1) / 6.0)
					cooking.cut(piece, Vector3(x, 0.5, 1.6), Vector3(x, 0.5, -0.6))
			cooking.send_to_pot()
			while cooking.phase == cooking.Phase.DROP:
				await process_frame
		for piece in cooking.in_pot:
			piece.done = 1.0
		cooking.serve()
		await pause(2.8)
		cooking.add_spice(one.id)
		await pause(0.6)
		await save("_s_%s_%s" % [dish, one.id])


## The little pictures of knives, pots and pans, game/textures/things.
func _things() -> void:
	var kitchen: Node3D = cooking.get_parent()
	_alone([])
	RenderingServer.render_loop_enabled = true
	for i in 3:
		var knife: Node3D = cooking.hands.knife(i)
		cooking.add_child(knife)
		knife.position = Vector3(0, 40, 0)
		knife.rotation = Vector3(0.0, 0.9, -1.25)
		await _thing("knife%d" % i, Vector3(-0.3, 40, -0.25), Vector3(0, 6.0, 3.0))
		knife.queue_free()
	for one in cooking.Regulars.SPICES:
		var thing: Node3D = cooking.Shelf.thing(one.id)
		cooking.add_child(thing)
		thing.position = Vector3(0, 40, 0)
		await _thing("spice_" + one.id, Vector3(0, 40.52, 0), Vector3(0, 1.9, 3.9))
		thing.queue_free()
	for ware in ["pot", "pan"]:
		kitchen.wares[ware].visible = true
		for heavy in 2:
			kitchen.use(cooking.Recipes.find("soup" if ware == "pot" else "eggs"), heavy == 1)
			kitchen.gas.visible = false
			cooking.soup.visible = ware == "pot"
			await _thing(ware + str(heavy), cooking.Kitchen.POT_AT + Vector3(0, 0.5, 0), Vector3(0, 3.6, 6.4))
		kitchen.wares[ware].visible = false


## Nothing but the given things on a clear ground, with the ink line round them.
func _alone(left: Array) -> void:
	for node in cooking.get_parent().get_children():
		if node is WorldEnvironment:
			node.environment.background_mode = Environment.BG_CLEAR_COLOR
			node.environment.glow_enabled = false
		elif node is Light3D:
			node.light_energy *= 0.88
		elif node is Node3D and node != cooking and node.name != "Ink":
			node.visible = false
	for node in cooking.get_children():
		if node is Node3D and not node is Camera3D and not node in left:
			node.visible = false
	cooking.ui.visible = false
	root.transparent_bg = true


func _thing(name: String, at: Vector3, from: Vector3) -> void:
	if cooking._camera_tween:
		cooking._camera_tween.kill()
	cooking.camera.fov = 26.0
	cooking.camera.look_at_from_position(at + from, at)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture = picture.get_region(picture.get_used_rect())
	picture.resize(300, int(300.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("res://game/textures/things")
	picture.save_webp("res://game/textures/things/%s.webp" % name, true, 0.92)
	print("Saved ", name, " ", picture.get_size())


## The three knives in the hand, and what the first and the last do to a tomato.
func _knives() -> void:
	for grade in 3:
		cooking.start_free("tomato")
		cooking.knife = grade
		cooking.hands.take(grade)
		await pause(1.4)
		var ends: Vector2 = cooking._reach(cooking.held)
		var x := ends.y - 0.3
		var a: Vector2 = cooking.camera.unproject_position(Vector3(x, 0.75, 1.3))
		var b: Vector2 = cooking.camera.unproject_position(Vector3(x, 0.75, -0.4))
		touch(a, true)
		for i in range(1, 25):
			var event := InputEventScreenDrag.new()
			event.position = a.lerp(b, (0.55 if grade == 0 else 0.40) * i / 24.0)
			root.push_input(event, true)
			await process_frame
		await pause(0.2)
		await save("_k%d_in" % grade)
		touch(b, false)
		await pause(0.4)
		for i in 9:
			var end: float = cooking._reach(cooking.held).y - [0.10, 0.055, 0.025][grade]
			cooking.cut(cooking.held, Vector3(end, 0.5, 1.6), Vector3(end, 0.5, -0.6))
			await pause(0.12)
		await pause(0.6)
		await save("_k%d_out" % grade)


## The whole first night with a finger that taps and cuts. "seat" stops as soon as the guest sits.
func _night(night: Node) -> void:
	var talk: Node = night.talk
	if "walk" in only:
		var who := Array(only).filter(func(word: String) -> bool: return night.counter.Looks.GUESTS.has(word))
		await _walk(night, who[0] if who.size() else "thomas")
		return
	if "back" in only:
		await _visit(night, talk, only[0])
		return
	if "emma" in only:
		await _emma(night, talk)
		return
	for one in night.Story.NIGHTS:
		if one.id in only and one.id != "thomas":
			await _visit(night, talk, one.id)
			return
	await save("_n0_menu")
	night.begin("again thomas")
	while night.scene != "hello" or talk._dark.color.a > 0.9:
		await process_frame
		if talk._big.modulate.a > 0.95 and talk._dark.color.a >= 1.0 and not talk.has_meta("shot"):
			talk.set_meta("shot", true)
			await save("_n1_title")
	await pause(1.3)
	await save("_n2_empty")
	await _line(talk)
	await pause(2.0)
	await save("_n3_seat")
	if "seat" in only:
		return
	while talk.answers.is_empty():
		await _next(talk)
	await save("_n4_choice")
	talk.answers[0].pressed.emit()
	await _line(talk)
	await pause(0.9)
	await save("_n5_answer")
	await _next(talk)
	while night.scene != "cook" or talk._dark.color.a > 0.1:
		await process_frame
	await pause(1.0)
	await save("_n6_order")
	# The cooking itself is shown by "play"; here it goes quickly, and two pieces stay raw on purpose.
	for kind in cooking.recipe.order:
		var ends: Vector2 = cooking._reach(cooking.held)
		for i in 5:
			for piece in cooking.pieces.duplicate():
				var x := lerpf(ends.x, ends.y, (i + 1) / 6.0)
				cooking.cut(piece, Vector3(x, 0.5, 1.6), Vector3(x + 0.02 * i, 0.5, -0.6))
		if kind != "carrot":
			for z in [0.58, 0.26]:
				for piece in cooking.pieces.duplicate():
					cooking.cut(piece, Vector3(2.6, 0.5, z), Vector3(-1.6, 0.5, z))
		cooking.send_to_pot()
		while cooking.phase == cooking.Phase.DROP:
			await process_frame
	await pause(0.5)
	for i in cooking.in_pot.size():
		cooking.in_pot[i].done = 0.4 if "raw" in only and i % 9 == 4 else 1.05
	cooking._boil(0.2)
	cooking.serve()
	for plate in 2:
		await pause(3.4)
		for spot in [Vector3(0.25, 0.7, 0.35), Vector3(0.7, 0.7, 0.6), Vector3(0.35, 0.7, 0.75)]:
			var at: Vector2 = cooking.camera.unproject_position(spot)
			touch(at, true)
			touch(at, false)
			await pause(0.3)
		await save("_n7_plate_%d" % (plate + 1))
		cooking.praise()
	while night.scene != "serve" or talk._dark.color.a > 0.05:
		await process_frame
	await _line(talk)
	await pause(0.5)
	await save("_n8_beside")
	await _next(talk)
	while night.scene != "eat":
		await process_frame
	await save("_n9_two")
	for i in 9:
		await pause(0.22)
		await save("_n10_bite_%d" % i)
	await _line(talk)
	await pause(1.4)
	await save("_n11_eat_words")
	await _next(talk)
	await _line(talk)
	await _next(talk)
	while night.scene != "bye":
		await process_frame
	await pause(1.6)
	await save("_n12_bye")
	await _next(talk)
	await _next(talk)
	while night.scene != "plates":
		await process_frame
	for part in ["_n13_first", "_n14_second"]:
		# The night takes its photo here, and that needs a drawn frame.
		if part == "_n14_second":
			await pause(2.3)
			RenderingServer.render_loop_enabled = true
		await _line(talk)
		RenderingServer.render_loop_enabled = false
		await pause(1.6)
		await save(part)
		await _next(talk)
	while talk.answers.is_empty():
		await _next(talk)
	await pause(2.2)
	await save("_n15_plates")
	talk.answers[0].pressed.emit()
	await pause(2.4)
	await save("_n16_end")


## One guest from places where the player never looks: how clothes, sleeves and hands hold together.
## Walking from the front, the side and behind at two moments of a step, hands that hang, and both cuffs at the counter.
func _model(night: Node, who: String) -> void:
	var counter: Node3D = night.counter
	cooking.leave_kitchen()
	night._move(true)
	counter.invite(who)
	counter.clear()
	counter.guest.visible = true
	counter._chair.visible = false
	var camera: Camera3D = cooking.camera
	var look := func(from: Vector3, to: Vector3, fov: float) -> void:
		camera.fov = fov
		camera.global_transform = counter.global_transform * Transform3D(Basis.IDENTITY, from).looking_at(to)
	counter.set_process(false)
	counter._rise = 1.0
	counter._hang_left = 1.0
	counter._hang_right = 1.0
	counter._pace = 1.0
	counter._yaw = 0.0
	counter._where = Vector3(-1.7, 6.0, 4.0)
	for moment in 2:
		counter._stride = PI / 2.0 + moment * PI
		counter._place(0.0)
		var middle: Vector3 = counter.guest.position + counter.guest.basis * Vector3(0, -1.6, 2.75)
		for side in [["front", Vector3(0.8, 1.0, 11.0)], ["side", Vector3(11.0, 1.0, 1.0)], ["back", Vector3(-0.8, 1.0, -11.0)]]:
			look.call(middle + side[1], middle, 44.0)
			await save("_m_%s_%d_%s" % [who, moment, side[0]])
	for hand in [["left", counter._left], ["right", counter._calm_right]]:
		var at: Vector3 = counter.guest.transform * hand[1].transform * Vector3(0, 0.4, 1.6)
		look.call(at + Vector3(2.6, 0.5, 4.2), at, 34.0)
		await save("_m_%s_hang_%s" % [who, hand[0]])
	counter.sit()
	counter._place(0.0)
	for hand in [["left", counter._left, -1.0], ["right", counter._calm_right, 1.0]]:
		var at: Vector3 = counter.guest.transform * hand[1].transform * Vector3(0, 0.4, 1.6)
		look.call(at + Vector3(0.4, 1.4, 5.0), at, 34.0)
		await save("_m_%s_rest_%s" % [who, hand[0]])
		look.call(at + Vector3(hand[2] * -4.6, 1.2, 1.6), at, 34.0)
		await save("_m_%s_rest_%s_side" % [who, hand[0]])
	counter._calm_right.visible = false
	counter._fork_hand.visible = true
	for moment in 2:
		counter._right_goal = [Vector3(1.0, 0.7, -3.4), counter.MOUTH][moment]
		counter._fork_turn = [Vector3(-0.22, 0.42, 0), Vector3(0.30, 0.55, 0)][moment]
		for i in 90:
			counter._place(1.0 / 60.0)
		var at: Vector3 = counter.guest.transform * counter._fork_hand.transform * Vector3(0, 0.4, 1.6)
		look.call(at + Vector3(0.4, 1.2, 5.6), at, 34.0)
		await save("_m_%s_eat_%d" % [who, moment])
	counter.set_process(true)
	counter._chair.visible = true


## How a guest comes in and goes: a picture every 0.4 seconds. "leave" shows the way out,
## "close" looks at how the guest sits down or gets up, a picture every 0.12 seconds.
func _walk(night: Node, who: String) -> void:
	var leaving := "leave" in only
	var close := "close" in only
	only = []
	var counter: Node3D = night.counter
	cooking.leave_kitchen()
	night._move(true)
	counter.invite(who)
	counter.clear()
	var every := 0.12 if close else 0.40
	if leaving:
		counter.sit()
		counter.see(cooking.camera, "guest")
		await pause(0.5)
		counter.leave()
		if close:
			await pause(0.9)
	else:
		counter.see(cooking.camera, "empty")
		await pause(0.3)
		counter.see(cooking.camera, "guest", 6.5)
		if close:
			await pause(2.6)
		else:
			counter.pass_by(2.3)
			await pause(1.1)
			await save("_w_%s_passer" % who)
			await pause(1.5)
		counter.come()
		if close:
			await pause(counter._look.walk)
	for i in 15:
		await pause(every)
		await save("_w_%s_%s_%02d" % [who, "out" if leaving else "in", i])


## Any of the later nights. The word "seat" stops as soon as the guest sits, "other" gives the second answer everywhere.
func _visit(night: Node, talk: Node, id: String) -> void:
	var pick := 1 if "other" in only else 0
	# "back" is a later evening, "final" the last of them, and the name of a spice goes on the plate.
	var words := Array(only)
	var back := "back" in words
	var spices := words.filter(func(word: String) -> bool: return not night.Regulars.spice(word).is_empty())
	var spice: String = spices[0] if spices.size() else ""
	var name := "_v_%s%s_" % [id, "_back" if back else ""]
	var short := "seat" in only
	only = []
	# Nothing is drawn but the pictures, see save().
	RenderingServer.render_loop_enabled = false
	if back:
		# Everybody has been here before, and the last plate was a poor one.
		var regulars: GDScript = night.Regulars
		night.Story.remember({"seen": night.Story.NIGHTS.map(func(one: Dictionary) -> String: return one.id), "guests": {}})
		regulars.tasted(id, {"even": 0.3, "raw": 0.7 if id != "sofi" else 0.0, "soft": 0.0}, "honey" if id != "aya" else "garlic", "")
		var final := "final" in words
		regulars.keep(id, {"chapter": 2 if final else 0, "found": final and spice != regulars.secret(id)})
		night.begin(id)
	else:
		night.begin("again " + id)
	await _line(talk)
	await pause(1.6)
	await save(name + "01_seat")
	if short:
		return
	while talk.answers.is_empty():
		await _next(talk)
	talk.answers[pick].pressed.emit()
	await _next(talk)
	while night.scene != "cook" or talk._dark.color.a > 0.1:
		await process_frame
	for kind in cooking.recipe.order:
		var ends: Vector2 = cooking._reach(cooking.held)
		for i in 4:
			for piece in cooking.pieces.duplicate():
				var x := lerpf(ends.x, ends.y, (i + 1) / 5.0)
				cooking.cut(piece, Vector3(x, 0.5, 1.6), Vector3(x + 0.02 * i, 0.5, -0.6))
		for piece in cooking.pieces.duplicate():
			cooking.cut(piece, Vector3(2.6, 0.5, 0.42), Vector3(-1.6, 0.5, 0.42))
		cooking.send_to_pot()
		while cooking.phase == cooking.Phase.DROP:
			await process_frame
	await pause(0.8)
	if cooking.recipe.eggs:
		var pan := Vector3(cooking.Kitchen.POT_AT.x, cooking.Kitchen.PAN_FLOOR, cooking.Kitchen.POT_AT.z)
		for x: float in [-0.45, 0.45]:
			cooking._break_egg(cooking.camera.unproject_position(pan + Vector3(x, 0, 0)))
			await pause(0.6)
	for step in 10:
		for piece in cooking.in_pot:
			piece.cook(0.1)
		await pause(0.1)
	for piece in cooking.in_pot:
		piece.done = 1.0
	for egg in cooking.eggs:
		egg.cook(1.05 - egg.done)
	cooking.serve()
	while night.scene != "serve":
		await pause(3.4)
		for spot in [Vector3(0.25, 0.7, 0.35), Vector3(0.7, 0.7, 0.6)]:
			var at: Vector2 = cooking.camera.unproject_position(spot)
			touch(at, true)
			touch(at, false)
			await pause(0.3)
		if spice != "":
			await save(name + "015_shelf")
			cooking.add_spice(spice)
			await pause(0.7)
			await save(name + "016_spice")
		cooking.praise()
		await process_frame
		if cooking.phase == cooking.Phase.AWAY:
			break
	while night.scene != "eat":
		if talk.waiting:
			await _next(talk)
		await process_frame
	await pause(0.3)
	await save(name + "02_served")
	var last := ""
	var count := 0
	var photographed := false
	# From here on a picture of every line that is said, and one now and then between them.
	for i in 400:
		if night.scene == "plates" and not photographed:
			# The night takes its photo of the plate here and waits for a drawn frame.
			photographed = true
			await pause(1.5)
			RenderingServer.render_loop_enabled = true
			await _line(talk)
			RenderingServer.render_loop_enabled = false
		if talk.answers.size():
			RenderingServer.render_loop_enabled = false
			await pause(0.5)
			await save("%s1%02d_choice" % [name, count])
			count += 1
			var end: bool = talk.answers.size() == 1
			talk.answers[mini(pick, talk.answers.size() - 1)].pressed.emit()
			if end:
				break
		elif talk.waiting and talk._words.text != last:
			last = talk._words.text
			await pause(1.8)
			RenderingServer.render_loop_enabled = false
			await save("%s1%02d_%s" % [name, count, night.scene])
			count += 1
			await _next(talk)
		else:
			await pause(0.35)
			if i % 14 == 13:
				RenderingServer.render_loop_enabled = false
				await save("%s1%02d_%s" % [name, count, night.scene])
				count += 1
	RenderingServer.render_loop_enabled = true


## The second night. The word "onion" forgets what she has said about it, "wake" does not let her sleep.
func _emma(night: Node, talk: Node) -> void:
	night.begin("again emma")
	await _line(talk)
	await pause(2.0)
	await save("_e1_seat")
	if "seat" in only:
		return
	while talk.answers.is_empty():
		await _next(talk)
	await save("_e2_choice")
	talk.answers[0].pressed.emit()
	await _next(talk)
	while night.scene != "cook" or talk._dark.color.a > 0.1:
		await process_frame
	for kind in cooking.recipe.order:
		if kind == "onion" and not "onion" in only:
			await pause(1.4)
			await save("_e3_onion")
			cooking.ui._without.pressed.emit()
			await pause(1.2)
			await save("_e4_pan")
			continue
		var ends: Vector2 = cooking._reach(cooking.held)
		for i in 5:
			for piece in cooking.pieces.duplicate():
				var x := lerpf(ends.x, ends.y, (i + 1) / 6.0)
				cooking.cut(piece, Vector3(x, 0.5, 1.6), Vector3(x + 0.02 * i, 0.5, -0.6))
		for z in [0.58, 0.26]:
			for piece in cooking.pieces.duplicate():
				cooking.cut(piece, Vector3(2.6, 0.5, z), Vector3(-1.6, 0.5, z))
		cooking.send_to_pot()
		while cooking.phase == cooking.Phase.DROP:
			await process_frame
	await pause(1.2)
	for spot in [Vector3(-0.45, 0, 0.1), Vector3(0.45, 0, 0.0)]:
		var pan: Vector3 = Vector3(cooking.Kitchen.POT_AT.x, cooking.Kitchen.PAN_FLOOR, cooking.Kitchen.POT_AT.z)
		cooking._break_egg(cooking.camera.unproject_position(pan + spot))
		await pause(0.6)
	for piece in cooking.in_pot:
		piece.done = 1.0
	for egg in cooking.eggs:
		egg.cook(1.05 - egg.done)
	cooking._boil(0.2)
	await save("_e5_eggs")
	cooking.serve()
	await pause(3.4)
	for spot in [Vector3(0.25, 0.7, 0.35), Vector3(0.7, 0.7, 0.6)]:
		var at: Vector2 = cooking.camera.unproject_position(spot)
		touch(at, true)
		touch(at, false)
		await pause(0.3)
	await save("_e6_plate")
	cooking.praise()
	while night.scene != "eat":
		await process_frame
	await pause(0.3)
	await save("_e7_served")
	for i in 7:
		await pause(0.30)
		await save("_e8_bite_%d" % i)
	await _next(talk)
	await _line(talk)
	await pause(1.2)
	await save("_e9_half")
	await _next(talk)
	for i in 6:
		await pause(0.75)
		await save("_e10_doze_%d" % i)
	await _line(talk)
	await pause(1.0)
	await save("_e11_asleep")
	while talk.answers.is_empty():
		await _next(talk)
	await save("_e12_care")
	talk.answers[0 if "wake" in only else 1].pressed.emit()
	while not night.counter.belongings.get_node("phone/screen").visible:
		await process_frame
	await pause(0.4)
	await save("_e13_phone")
	await _line(talk)
	await pause(1.4)
	await save("_e14_awake")
	await _next(talk)
	await _next(talk)
	while night.scene != "bye":
		await process_frame
	await _line(talk)
	await pause(1.4)
	await save("_e15_bye")
	await _next(talk)
	await _next(talk)
	while night.scene != "plates":
		await process_frame
	await pause(1.6)
	RenderingServer.render_loop_enabled = true
	await _line(talk)
	RenderingServer.render_loop_enabled = false
	await pause(1.4)
	await save("_e16_half")
	await _next(talk)
	await _line(talk)
	await pause(1.4)
	await save("_e17_badge")


## Waits until something is said, and answers with a tap.
func _line(talk: Node) -> void:
	while not talk.waiting:
		await process_frame


func _next(talk: Node) -> void:
	await _line(talk)
	if talk.answers.size():
		return
	talk._tap.pressed.emit()
	await process_frame
	if talk.waiting and talk.answers.is_empty():
		talk._tap.pressed.emit()
	await process_frame


func _produce(kind: String) -> void:
	cooking.start_free(kind)
	_alone([cooking.world])
	cooking.held.rotation = Vector3(0.1, 0.45 if kind != "naruto" else -0.75, 0.25 if kind != "naruto" else 0.0)
	var middle: Vector3 = cooking.held.global_position
	cooking.camera.fov = 24.0
	await process_frame
	cooking._camera_tween.kill()
	cooking.camera.look_at_from_position(middle + Vector3(0, 4.3, 5.6), middle)
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture = picture.get_region(picture.get_used_rect())
	picture.resize(280, int(280.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	picture.save_webp("res://game/textures/produce/%s.webp" % kind, true, 0.92)
	RenderingServer.render_loop_enabled = false


## What is poured or thrown in, with the finger: see game/stove.gd.
func add_things(pictures := false) -> void:
	var middle: Vector3 = Vector3(0.75, cooking._level(), -1.95)
	var photo := func(part: String) -> void:
		if pictures:
			await save(part)
	match cooking.recipe.adds:
		"beaten":
			for spot in [Vector3(-0.2, 0, 0.1), Vector3(0.25, 0, 0.0), Vector3(0.0, 0, -0.2)]:
				var at: Vector2 = cooking.camera.unproject_position(middle + spot)
				touch(at, true)
				touch(at, false)
				await pause(0.7)
			await photo.call("_5_poured")
			while cooking.in_pot.any(func(piece: Node) -> bool: return piece.kind == "omelet" and piece.done < 0.4):
				await pause(0.1)
			await photo.call("_5_set")
		"noodles":
			while cooking.in_pot.any(func(piece: Node) -> bool: return piece.done < 0.45):
				await pause(0.1)
			await photo.call("_5_before")
			var at: Vector2 = cooking.camera.unproject_position(middle)
			touch(at, true)
			touch(at, false)
			await pause(0.8)
			await photo.call("_5_noodles")
		"batter":
			for i in 3:
				var at: Vector2 = cooking.camera.unproject_position(middle + Vector3(0.05, 0, 0.05))
				touch(at, true)
				await pause(0.9)
				if i == 0:
					await photo.call("_5_pour")
				await pause([1.5, 1.9, 1.1][i])
				touch(at, false)
				var cake: Node = cooking.stove.pancake
				for side in 2:
					while cake.sides[cake.low] < [1.0, 1.15, 0.8][i]:
						await pause(0.1)
					if i == 0:
						await photo.call("_5_side%d" % side)
					flick(at)
					await pause(0.3)
					if i == 0:
						await photo.call("_5_air%d" % side)
					await pause(0.9)


func flick(at: Vector2) -> void:
	touch(at, true)
	for i in range(1, 7):
		var event := InputEventScreenDrag.new()
		event.position = at + Vector2(0, -25.0 * i)
		root.push_input(event, true)
	touch(at + Vector2(0, -150), false)


func pause(seconds: float) -> void:
	await create_timer(seconds).timeout


## Only the frames around a picture are drawn: without a graphics card drawing is the slow part.
## This needs --fixed-fps in scripts/shot.sh and would not suit GPU particles.
func save(part: String) -> void:
	if part != "" and only.size() and not Array(only).any(func(word: String) -> bool: return word in part):
		return
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := target.get_basename() + part + ".png"
	root.get_texture().get_image().save_png(path)
	print("Saved ", path)
	RenderingServer.render_loop_enabled = false


func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	root.push_input(event, true)


func swipe(from: Vector3, to: Vector3, photo := "") -> void:
	var a: Vector2 = cooking.camera.unproject_position(from)
	var b: Vector2 = cooking.camera.unproject_position(to)
	touch(a, true)
	for i in range(1, 9):
		var event := InputEventScreenDrag.new()
		event.position = a.lerp(b, i / 8.0)
		root.push_input(event, true)
		await process_frame
		if photo != "" and i == 4:
			await pause(0.35)
			await save(photo)
	await pause(0.12)
	touch(b, false)
	await pause(0.45)


## Uneven on purpose: thick, thin and slanted, to see that the pieces are what the finger made.
func _play(until: String) -> void:
	var dish := "borscht"
	for recipe in cooking.Recipes.ALL:
		if recipe.id == until:
			dish = until
	cooking.start(dish)
	if "icon" in only:
		cooking._freshen(2)
	await pause(1.5)
	await save("_1_guide")
	var cuts := {
		"carrot": [[0.92, 0.0], [0.70, 0.0], [0.36, 0.16], [0.18, 0.0], [-0.06, -0.12], [-0.42, 0.0]],
		"beet": [[0.40, 0.0], [0.20, 0.05], [0.0, 0.0], [-0.2, -0.05]],
		"potato": [[0.55, 0.0], [0.30, 0.0], [0.05, 0.1], [-0.25, 0.0]],
		"onion": [[0.32, 0.0], [0.12, 0.0], [-0.1, 0.0]],
		"cabbage": [[0.40, 0.0], [0.22, 0.0], [0.04, 0.05], [-0.14, 0.0], [-0.3, 0.0]],
		"dough": [[0.95, 0.0], [0.62, 0.0], [0.30, 0.05], [-0.02, 0.0], [-0.34, 0.0], [-0.66, 0.0], [-0.95, 0.0]],
		"tomato": [[0.30, 0.0], [0.14, 0.0], [-0.02, 0.0], [-0.18, 0.05]],
		"cucumber": [[0.92, 0.0], [0.74, 0.0], [0.60, 0.05], [0.44, 0.0], [0.26, 0.0], [0.05, 0.12], [-0.15, 0.0], [-0.4, 0.0], [-0.6, 0.0]],
		"scallion": [[1.22, 0.0], [1.06, 0.0], [0.90, 0.0], [0.74, 0.05], [0.58, 0.0], [0.40, 0.0], [0.20, 0.0], [0.0, 0.08], [-0.2, 0.0], [-0.45, 0.0]],
		"strawberry": [[0.36, 0.0], [0.20, 0.0], [0.04, 0.0], [-0.12, 0.0], [-0.28, 0.0]],
		"banana": [[0.70, 0.0], [0.52, 0.0], [0.34, 0.0], [0.16, 0.05], [-0.04, 0.0], [-0.26, 0.0], [-0.50, 0.0], [-0.74, 0.0]],
		"naruto": [[0.74, 0.0], [0.58, 0.0], [0.42, 0.0], [0.24, 0.0], [0.06, 0.05], [-0.14, 0.0], [-0.36, 0.0]],
		"boiled": [],
	}
	for kind in cooking.recipe.order:
		var first := true
		for line in cuts[kind]:
			await swipe(Vector3(line[0] - line[1], 0.55, 1.25), Vector3(line[0] + line[1], 0.55, -0.35), "_2_knife_" + kind if first else "")
			first = false
		if kind not in ["carrot", "cucumber", "scallion", "strawberry", "banana", "naruto"]:
			for z in [0.42] if kind == "boiled" else [0.62, 0.20] if kind != "dough" else [0.78, 0.42, 0.06]:
				# An egg is halved right through the middle, and that lies higher.
				var high := 0.66 if kind == "boiled" else 0.4
				await swipe(Vector3(2.6, high, z), Vector3(-0.7, high, z + 0.05 if kind != "boiled" else z))
		await pause(0.8)
		await save("_3_cut_" + kind)
		cooking.send_to_pot()
		await pause(1.0)
		await save("_4_fly_" + kind)
		await pause(1.8)
		await save("_5_soup_" + kind)
		if until == kind:
			return
		while cooking.phase == cooking.Phase.DROP:
			await process_frame
		await pause(1.3)
	cooking.fire = 0.8
	if cooking.recipe.eggs:
		for spot in [Vector2(-0.35, 0.2), Vector2(0.45, 0.25), Vector2(0.0, -0.5)]:
			var at: Vector2 = cooking.camera.unproject_position(Vector3(0.75 + spot.x, 0.5, -1.95 + spot.y))
			touch(at, true)
			touch(at, false)
			await pause(0.5)
		await save("_5_eggs")
	if cooking.recipe.adds != "":
		await add_things(true)
	for turn in 40 if cooking.recipe.adds != "batter" else 0:
		var angle := turn * 0.5
		var middle: Vector3 = Vector3(0.75, cooking._level(), -1.95)
		var at: Vector2 = cooking.camera.unproject_position(middle + Vector3(cos(angle), 0, sin(angle)) * 0.6)
		if turn == 0:
			touch(at, true)
		var event := InputEventScreenDrag.new()
		event.position = at
		root.push_input(event, true)
		await pause(0.1)
	await save("_6_boil")
	for i in 60:
		if not cooking.recipe.heat or cooking.recipe.adds == "batter" or (cooking.eggs + cooking.in_pot).all(func(p: Node) -> bool: return p.done > 0.7):
			break
		await pause(0.5)
	touch(Vector2.ZERO, false)
	await save("_7_ready")
	cooking.serve()
	await pause(3.6)
	for spot in [Vector3(0.25, 0.7, 0.35), Vector3(0.7, 0.7, 0.6), Vector3(0.35, 0.7, 0.75), Vector3(0.6, 0.7, 0.2)]:
		var at: Vector2 = cooking.camera.unproject_position(spot)
		touch(at, true)
		touch(at, false)
		await pause(0.3)
	await pause(0.5)
	await save("_8_bowl")
	if "icon" in only:
		await icon()
		return
	# As if this guest had been here before and did not like it.
	if "stop" in only:
		return
	var who: String = cooking.Regulars.by_name(cooking.guest.guest)
	if who == "":
		who = "sofi"
	cooking.Regulars.keep(who, {"found": false, "tried": {}, "last": {"even": 0.2, "raw": 0.8, "soft": 0.0, "spice": "", "grade": 0, "words": ""}})
	cooking.add_spice(cooking.Regulars.secret(who))
	# The game takes its photo of the dish now, and for that something has to be drawn.
	RenderingServer.render_loop_enabled = true
	cooking.praise()
	var talk: Node = cooking.get_parent().night.talk
	await _line(talk)
	RenderingServer.render_loop_enabled = false
	for i in 3:
		await _line(talk)
		await pause(1.6)
		await save("_8_says_%d" % i)
		await _next(talk)
	await pause(1.2)
	var opinion: Dictionary = cooking.Taste.judge(cooking.in_bowl + cooking.in_pot, cooking.spills, cooking.recipe, cooking.guest.wish, cooking.eggs)
	print(cooking.guest, " ", opinion)
	await save("_9_praise")
	cooking.ui._open_book(true)
	await save("_10_book")
	cooking.ui._open_about(true)
	await save("_11_about")


## The dish alone on nothing: the little picture on its order card, game/textures/dishes.
func icon() -> void:
	cooking.bowl.get_child(0).visible = false
	for piece in cooking.in_pot:
		piece.visible = false
	_alone([cooking.world, cooking.bowl] + cooking.eggs)
	var middle: Vector3 = cooking.bowl.global_position + Vector3(0, 0.25, 0)
	cooking.camera.fov = 24.0
	cooking.camera.look_at_from_position(middle + Vector3(0, 4.3, 5.6), middle)
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture = picture.get_region(picture.get_used_rect())
	picture.resize(320, int(320.0 * picture.get_height() / picture.get_width()), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute("res://game/textures/dishes")
	picture.save_webp("res://game/textures/dishes/%s.webp" % cooking.recipe.id, true, 0.92)
	print("Saved icon ", picture.get_size())
