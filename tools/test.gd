extends SceneTree
## Quick checks without a window: godot --headless --path . --script res://tools/test.gd
## With words after -- only these parts run: board, walk, thomas, emma, kitchen, finger, music, pour or the name of a dish. scripts/check.sh runs them side by side.

const Shapes := preload("res://game/shapes.gd")
const Kitchen := preload("res://game/kitchen.gd")
const Solid := preload("res://game/solid.gd")
const Produce := preload("res://game/produce.gd")
const Taste := preload("res://game/taste.gd")
const Feel := preload("res://game/feel.gd")
const Recipes := preload("res://game/recipes.gd")
const Story := preload("res://game/story.gd")
const Book := preload("res://game/book.gd")
const Progress := preload("res://game/progress.gd")
const Guests := preload("res://game/guests.gd")
const Regulars := preload("res://game/regulars.gd")
const Sound := preload("res://game/sound.gd")
const Adding := preload("res://tools/adding.gd")
const Words := preload("res://game/words.gd")

var failures := 0


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	Progress.pretend = 10
	if Words.tongue == "en":
		process_frame.connect(read_all)
	var parts := OS.get_cmdline_user_args()
	var wanted := func(part: String) -> bool: return parts.is_empty() or parts.has(part)
	# What is added to the tree before the first frame is not ready yet.
	await process_frame
	if wanted.call("board"):
		await check_board()
	if wanted.call("walk"):
		await check_walk()
	if wanted.call("thomas"):
		await check_night()
	if wanted.call("emma"):
		await check_emma()
	for one in Story.NIGHTS:
		if parts.has(one.id) and not one.id in ["thomas", "emma"] or parts.is_empty() and one.level > 1 and not one.id in ["thomas", "emma"]:
			await check_visit(one.id)
	for guest: String in Regulars.ALL:
		if parts.has("again_" + guest) or parts.is_empty():
			await check_return(guest)
	if wanted.call("learn"):
		await check_learning()
	if wanted.call("trial"):
		await check_trial()
	if wanted.call("feast"):
		await check_feast()
	if wanted.call("kitchen"):
		await check_cooking()
	if wanted.call("finger"):
		await check_finger()
	if wanted.call("buzz"):
		await check_buzz()
	if wanted.call("music"):
		await check_music()
	if wanted.call("pour"):
		await check_pouring()
	for dish in Recipes.ALL:
		if wanted.call(dish.id):
			await check_dish(dish.id)

	if Words.tongue == "en":
		process_frame.disconnect(read_all)
		expect(_read.size() > 0, "%d lines have been read in English" % _read.size())
	print("FAILED: %d" % failures if failures else "All checks passed")
	quit(1 if failures else 0)


func check_board() -> void:
	var paint := Shapes.paint(Color.WHITE)
	var box: AABB = Shapes.rounded_box(Vector3(2, 1, 3), 0.2, paint).mesh.get_aabb()
	expect(box.size.is_equal_approx(Vector3(2, 1, 3)), "rounded box keeps its size, got %s" % box.size)

	expect(faces_outwards(Shapes.rounded_box(Vector3(2, 1, 3), 0.2, paint).mesh), "rounded box faces outwards")
	var barrel := PackedVector2Array([Vector2(0, -1), Vector2(1, -0.5), Vector2(1, 0.5), Vector2(0, 1)])
	expect(faces_outwards(Shapes.lathe(barrel, paint).mesh), "lathe faces outwards")

	for kind in Produce.KINDS:
		check_cuts(kind)
	check_taste()
	check_feel()
	check_progress()
	await check_free_board()
	check_story()
	check_regulars()


## Those who would come tonight with a story.
func waiting(seen: Array) -> Array:
	Story.remember({"seen": seen, "guests": {}})
	return Regulars.ALL.keys().filter(func(guest: String) -> bool: return Progress.next(guest).kind in ["night", "chapter"])


## Tastes, comparing with the last time, and how the stories open one after another.
func check_regulars() -> void:
	for guest: String in Regulars.ALL:
		var one: Dictionary = Regulars.ALL[guest]
		var grades := Regulars.SPICES.map(func(spice: Dictionary) -> int: return Regulars.taste(guest, spice.id)[0])
		expect(one.tastes.size() == Regulars.SPICES.size() and grades.count(2) == 1 and grades.count(-1) > 1 and grades.count(1) > 1, "%s has an opinion of everything on the shelf and one taste of their own" % guest)
		expect(one.clues.size() == 3 and Regulars.LATER[guest].size() == 3 and Regulars.LATER[guest][2].has("final") and Recipes.find(one.dish).id == one.dish, "%s has hints and three more chapters" % guest)
		# The taste can be found before the last chapter asks for it.
		expect(Regulars.spice(Regulars.secret(guest)).level <= Regulars.LATER[guest][2].level, "%s: the taste is on the shelf in time" % guest)
	var poor := {"even": 0.5, "raw": 0.6, "soft": 0.0}
	var fine := {"even": 0.85, "raw": 0.0, "soft": 0.0}
	var thomas: Dictionary = Regulars.ALL.thomas
	expect(Regulars.compare("thomas", {}, fine) == "", "the first time there is nothing to compare with")
	expect(Regulars.compare("thomas", poor, fine).begins_with(thomas.better) and "сыровато" in Regulars.compare("thomas", poor, fine), "better, and he says why")
	expect(Regulars.compare("thomas", fine, poor).begins_with(thomas.worse) and Regulars.compare("thomas", fine, fine) == thomas.same, "worse and the same are noticed too")
	Story.remember({"seen": ["thomas", "thomas2"], "guests": {}})
	Regulars.tasted("thomas", fine, "honey", "")
	expect("с мёдом" in Regulars.recall("thomas") and Regulars.record("thomas").tried == {"honey": -1.0}, "he remembers the honey")
	var clues := [Regulars.clue("thomas"), Regulars.clue("thomas"), Regulars.clue("thomas"), Regulars.clue("thomas")]
	expect(clues[0] != clues[1] and clues[1] != clues[2] and clues[2] == clues[3], "the hints get plainer")
	expect(Progress.next("thomas").kind == "chapter", "the story goes on after the first nights")
	Regulars.keep("thomas", {"chapter": 2})
	expect(Progress.next("thomas").kind == "casual", "the end waits for his taste")
	Regulars.keep("thomas", {"found": true})
	expect(Progress.next("thomas").kind == "chapter" and Regulars.clue("thomas") == "" and Progress.told_of("thomas") == [4, 5], "and then comes")
	Progress.pretend = 1
	expect(Progress.stock("salt") == -1 and Progress.stock("honey") == 0 and not Progress.buy("honey"), "a beginner has salt and no honey")
	Progress.pretend = 10
	var had := Progress.stock("honey")
	Progress.use("honey")
	Progress.earn(3)
	expect(Progress.stock("honey") == had - 1 and Progress.buy("honey") and Progress.stock("honey") == had + 2, "honey runs out and can be bought")
	Story.remember({"seen": [], "guests": {}})


## Godot draws the side whose corners go clockwise. Both that side and the normals must look out.
func faces_outwards(mesh: Mesh) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in points.size():
		if normals[i].dot(points[i]) <= 0.0:
			return false
	for t in range(0, index.size(), 3):
		var a := points[index[t]]
		var front := (points[index[t + 2]] - a).cross(points[index[t + 1]] - a)
		if front.length() > 1e-6 and front.dot(a + points[index[t + 1]] + points[index[t + 2]]) <= 0.0:
			return false
	return true


## Whatever way the knife goes, nothing is lost, both parts are closed and face outwards.
func check_cuts(kind: String) -> void:
	var whole: Solid = Produce.whole(kind)
	var length: float = Produce.LENGTH[kind]
	var middle := Vector3(length / 2, 0, 0)
	expect(whole.volume() > 0.1 and closed(whole), "%s is a closed solid" % kind)
	var ok := true
	for normal: Vector3 in [Vector3(1, 0, 0), Vector3(1, 0, 0.6), Vector3(0, 0, 1), Vector3(0.3, 0.2, 1)]:
		var parts: Array = whole.split(Plane(normal.normalized(), middle))
		ok = ok and closed(parts[0]) and closed(parts[1])
		ok = ok and absf(parts[0].volume() + parts[1].volume() - whole.volume()) < whole.volume() * 0.002
		# Cut what has been cut already, straight through the first cut face.
		var again: Array = parts[1].split(Plane(Vector3(0.2, 0, 1).normalized(), middle))
		ok = ok and closed(again[0]) and closed(again[1])
		ok = ok and absf(again[0].volume() + again[1].volume() - parts[1].volume()) < whole.volume() * 0.002
	expect(ok, "%s: pieces are closed and nothing is lost" % kind)
	var missed: Array = whole.split(Plane(Vector3.RIGHT, Vector3(length + 1, 0, 0)))
	expect(missed[0].is_empty() and not missed[1].is_empty(), "%s: a miss cuts nothing" % kind)


## In a closed surface the areas, taken with their directions, add up to nothing.
func closed(solid: Solid) -> bool:
	var sum := Vector3.ZERO
	var area := 0.0
	for p in solid.points:
		for t in range(0, p.size(), 3):
			var one := (p[t + 2] - p[t]).cross(p[t + 1] - p[t])
			sum += one
			area += one.length()
	return sum.length() < area * 0.001 and solid.volume() > 0.0


## Ten levels: each needs more stars than the last and brings something, and nobody loses a dish that was cooked before.
func check_progress() -> void:
	var rising := true
	for level in range(2, 11):
		rising = rising and Progress.STARS[level - 1] > Progress.STARS[level - 2] and Progress.gifts(level).size() > 0
	expect(rising and Progress.level_of(0) == 1 and Progress.level_of(15) == 4 and Progress.level_of(999) == 10, "ten levels, and each brings something")
	for path in [Progress.FILE, Book.LIST]:
		DirAccess.remove_absolute(path)
	Progress.pretend = 0
	var borscht := Recipes.find("borscht")
	expect(Recipes.ALL.filter(func(one: Dictionary) -> bool: return Progress.open(one)).size() == 1 and Progress.knife() == 0 and waiting([]).is_empty(), "a beginner has one dish and a plain knife")
	Book.add(null, 1, "Борщ")
	expect(Progress.open(borscht), "a dish that was cooked before the levels stays open")
	expect(not Progress.pay(1), "no farm produce for a beginner")
	for i in 8:
		Book.add(null, 3, "Салат")
	expect(Progress.level() == 5 and Progress.knife() == 1 and waiting([]).size() == 2 and Progress.news() == [2, 5], "25 stars are level five")
	Progress.told()
	expect(Progress.news().is_empty(), "news is told once")
	Progress.earn(7)
	expect(Progress.pay(1) and Progress.coins() == 2 and not Progress.pay(1), "produce is paid with tips, and only while there are enough")
	expect(Progress.help(borscht, 0, 0) < Progress.help(borscht, 1, 0) and Progress.help(borscht, 1, 0) < 0.0 and Progress.help(borscht, 1, 1) == 0.0 and Progress.help(borscht, 1, 2) > 0.0, "a better knife and better produce help")
	Progress.pretend = 10
	for recipe in Recipes.ALL:
		var story: Dictionary = Guests.STORIES[recipe.id]
		expect(story.meetings.size() == 5 and story.meetings.all(func(one: Array) -> bool: return Guests.WISHES.has(one[0])), "%s comes five times for %s" % [story.guest, recipe.name])
		expect(Guests.order(recipe.id, 0, 0).ask != "" and Guests.order(recipe.id, 7, 3).ask == "", "%s: orders go on after the story" % recipe.name)
	Progress.meet("soup")
	expect(Progress.met("soup") == 1 and Progress.met("salad") == 0, "every guest has a story of their own")


func check_taste() -> void:
	expect(Taste.speed(0.8, 0.3, "beet") < Taste.speed(0.8, 0.3, "potato") and Taste.speed(0.8, 0.3, "tomato") > Taste.speed(0.8, 0.3, "potato"), "a beet cooks slower than a tomato")
	expect("потоньше" in Taste.advice(Recipes.find("borscht"), "beet", "Свёкла") and Taste.advice(Recipes.find("salad"), "onion", "Лук") == "", "the slow one should be cut thinner, in a salad it does not matter")
	expect(Taste.judge([FakePiece.new(0.2, 1.0), FakePiece.new(0.2, 0.2)], 0, {"heat": true}, "any", [], 0.12).stars > Taste.judge([FakePiece.new(0.2, 1.0), FakePiece.new(0.2, 0.2)], 0, {"heat": true}, "any", [], -0.24).stars, "good tools and produce are worth a star")
	expect(Taste.speed(0.8, 0.1) > Taste.speed(0.8, 0.4) * 2, "thin pieces cook much faster than thick ones")
	expect(Taste.speed(0.1, 0.2) == 0.0, "nothing cooks without fire")
	var even := []
	var wild := []
	for i in 8:
		even.append(FakePiece.new(0.2, 1.0))
		wild.append(FakePiece.new(0.05 if i % 2 else 0.7, 2.2 if i % 2 else 0.3))
	expect(Taste.judge(even, 0).stars == 3, "even, well cooked soup gets three stars")
	expect(Taste.judge(wild, 0).stars == 1, "raw lumps with mush get one star")
	expect(Taste.judge(even, 0, {"heat": true}, "small").stars == 3 and Taste.judge(even, 0, {"heat": true}, "big").stars == 2, "a guest who wanted big pieces notices small ones")
	expect(Taste.judge(wild, 0, {"heat": false}, "even").stars < 3, "a guest who wanted even pieces notices uneven ones")
	expect(Taste.judge(even, 0).words != "" and Taste.judge([], 0).stars == 1, "the guest always has something to say")


## Every vegetable answers the knife, and its edge only ever goes down until it stands on the board.
func check_feel() -> void:
	for kind in Produce.KINDS:
		var feel := Feel.of(kind)
		var last := 0.0
		var ok := Feel.depth(feel, 0.0) == 0.0 and is_equal_approx(Feel.depth(feel, 1.0), 1.0)
		for i in 21:
			var deep := Feel.depth(feel, i / 20.0)
			ok = ok and deep >= last
			last = deep
		expect(ok, "%s: the knife sinks from the top to the board" % kind)
	var tomato := Feel.of("tomato")
	expect(Feel.dent(tomato, 0.3) > 0.1 and Feel.depth(tomato, 0.3) == 0.0 and Feel.dent(tomato, 0.4) == 0.0, "the skin of a tomato bends first and then gives in")


## Cutting for pleasure: the knife goes down with the finger, nothing can be sent to the pot, a new vegetable cleans the board.
func check_free_board() -> void:
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	# A plain knife leaves slices no thinner than six millimetres, a Japanese one takes off one.
	for knife in 3:
		cooking.start_free("carrot")
		cooking.knife = knife
		var end: float = cooking._reach(cooking.held).y
		var thin := []
		for much in [0.095, 0.05, 0.02]:
			var x: float = cooking._reach(cooking.held).y - (0.3 if thin.is_empty() else 0.0) - much
			if thin.is_empty():
				cooking.cut(cooking.held, Vector3(end - 0.3, 0.5, 1.6), Vector3(end - 0.3, 0.5, -0.6))
			thin.append(cooking.cut(cooking.held, Vector3(x, 0.5, 1.6), Vector3(x, 0.5, -0.6)))
		expect(thin == [[true, false, false], [true, true, false], [true, true, true]][knife], "knife %d cuts as thin as it should, got %s" % [knife, thin])
	cooking.knife = 1
	cooking.start_free("tomato")
	await create_timer(1.3).timeout
	expect(cooking.phase == cooking.Phase.CUT and cooking.held.kind == "tomato", "a tomato lies on the free board")
	var from: Vector2 = cooking.camera.unproject_position(Vector3(0.1, 0.75, 1.35))
	var to: Vector2 = cooking.camera.unproject_position(Vector3(0.1, 0.75, -0.45))
	touch(from, true)
	var edges := []
	var inside := false
	for i in range(1, 41):
		var event := InputEventScreenDrag.new()
		event.position = from.lerp(to, i / 40.0)
		root.push_input(event, true)
		await process_frame
		if cooking._edge >= 0.0:
			edges.append(cooking._edge)
			inside = true
		if inside and cooking.pieces.size() == 1 and edges.size() == 3:
			expect(cooking.held._open.size() > 0, "the skin bends under the knife")
	touch(to, false)
	var falls := edges.size() > 8
	for i in range(1, edges.size()):
		# The skin jumps back a little when it gives in, everything else only goes down.
		falls = falls and edges[i] < edges[i - 1] + 0.17
	expect(falls and edges[-1] < 0.45 and edges[0] > 0.9, "the knife goes down with the finger, from %.2f to %.2f" % [edges[0], edges[-1]])
	expect(cooking.pieces.size() == 2 and not cooking.hands.busy, "two pieces, and the knife is free again")
	cooking.send_to_pot()
	expect(cooking.phase == cooking.Phase.CUT, "nothing goes to the pot from the free board")
	# From one side only half way: lifting the finger still cuts, as it always did; a mere touch does not.
	touch(from.lerp(to, 0.5), true)
	touch(from.lerp(to, 0.5), false)
	expect(cooking.pieces.size() == 2, "a touch cuts nothing")
	check_small(cooking)
	cooking.start_free("tomato")
	for x in range(-9, 10):
		for piece in cooking.pieces.duplicate():
			cooking.cut(piece, Vector3(0.05 + x * 0.045, 0.5, 1.5), Vector3(0.05 + x * 0.045, 0.5, -0.6))
	for z in 9:
		for piece in cooking.pieces.duplicate():
			if cooking.pieces.has(piece):
				cooking.cut(piece, Vector3(2.0, 0.5, z * 0.1), Vector3(-2.0, 0.5, z * 0.1))
	expect(cooking.pieces.size() == cooking.MOST_PIECES, "the board takes %d pieces and no more, got %d" % [cooking.MOST_PIECES, cooking.pieces.size()])
	cooking.start_free("carrot")
	expect(cooking.pieces.size() == 1 and cooking.held.kind == "carrot", "a new vegetable comes to a clean board")
	cooking.restart()
	expect(cooking.phase == cooking.Phase.LOOK and not cooking.free, "and back to the orders")
	cooking.start("salad")
	expect(cooking.phase == cooking.Phase.CUT and cooking.recipe.id == "salad", "an order can be taken after the free board")
	kitchen.free()


## One swipe along many slices is shared out over several frames, and crumbs are not cut any further.
func check_small(cooking: Node3D) -> void:
	cooking.start_free("carrot")
	for x in 20:
		for piece in cooking.pieces.duplicate():
			cooking.cut(piece, Vector3(1.1 - x * 0.1, 0.5, 1.5), Vector3(1.1 - x * 0.1, 0.5, -0.6))
	var slices: int = cooking.pieces.size()
	var thick: Array = cooking.pieces.filter(func(piece: Node) -> bool: return piece.volume >= cooking.SMALL)
	cooking._made_now = 0
	stroke(cooking, Vector3(1.9, 0.5, 0.42), Vector3(-1.9, 0.5, 0.42))
	var at_once: int = cooking.pieces.size() - slices
	expect(slices > 15 and at_once > 0 and at_once <= cooking.CUTS_A_FRAME, "a frame cuts %d of %d slices" % [at_once, slices])
	while cooking._waiting.size():
		cooking._made_now = 0
		cooking._cut_next()
	expect(cooking.pieces.size() == slices + thick.size(), "and then the rest: %d pieces, got %d" % [slices + thick.size(), cooking.pieces.size()])
	for piece in cooking.pieces.duplicate():
		if piece.volume >= cooking.SMALL:
			cooking.pieces.erase(piece)
			piece.queue_free()
	var small: int = cooking.pieces.size()
	stroke(cooking, Vector3(1.9, 0.5, 0.36), Vector3(-1.9, 0.5, 0.36))
	expect(small > 5 and cooking.pieces.size() == small and cooking._waiting.is_empty() and cooking.ui._hint.visible, "what is small stays as it is, and the player is told")


func stroke(cooking: Node3D, from: Vector3, to: Vector3) -> void:
	var a: Vector2 = cooking.camera.unproject_position(from)
	var b: Vector2 = cooking.camera.unproject_position(to)
	touch(a, true)
	for i in range(1, 5):
		var event := InputEventScreenDrag.new()
		event.position = a.lerp(b, i / 4.0)
		root.push_input(event, true)
	touch(b, false)


func check_story() -> void:
	expect(Story.refusal(1.0, 0.3) == "" and Story.refusal(0.3, 0.3) == "raw" and Story.refusal(1.0, 1.0) == "big", "Thomas leaves what is raw or huge and eats the rest")
	expect("1 кусочек: сырой" in Story.leftovers(["raw"]) and "3 кусочка: слишком крупные" in Story.leftovers(["big", "big", "big"]) and "11 кусочков" in Story.leftovers(range(11).map(func(_i: int) -> String: return "raw")), "the leftovers are counted in good Russian")


## On the way in and out nobody walks through a chair, and no hand goes through the counter.
func check_walk() -> void:
	var counter: Node3D = load("res://game/counter.gd").new()
	root.add_child(counter)
	for who in ["thomas", "emma"]:
		counter.invite(who)
		counter.clear()
		for way in ["come", "leave"]:
			var over := [false]
			var going := func() -> void:
				await counter.call(way)
				over[0] = true
			going.call()
			var near := INF
			var low := INF
			var where := ""
			var deep := ""
			while not over[0]:
				await process_frame
				if not counter.guest.visible:
					break
				for item in counter._hands:
					var joints: Array = item[3].map(func(p: Vector3) -> Vector3: return counter.guest.transform * p)
					for i in 31:
						var spot: Vector3 = joints[0].lerp(joints[1], i / 15.0) if i <= 15 else joints[1].lerp(joints[2], (i - 15) / 15.0)
						for chair: Node3D in counter._chairs:
							# The guest's own chair is behind the back.
							if chair == counter._chair:
								continue
							var at: Vector3 = chair.transform.affine_inverse() * spot
							for j in 11:
								var x := lerpf(-1.25, 1.25, j / 10.0)
								var gap: float = at.distance_to(Vector3(x, clampf(at.y, -2.0, 1.6), 0.45 * pow(absf(x) / 1.25, 2.0) - 0.18))
								if gap < near:
									near = gap
									where = "chair %.1f, body %s, height %.1f, part %d" % [chair.position.x, counter._where, at.y, i]
					# The wood ends at z = -2.5 behind.
					if joints[2].z > -2.5 and joints[2].y < low:
						low = joints[2].y
						deep = "%s, body %s, turn %.2f, hangs %.2f %.2f" % [joints[2], counter._where, counter._yaw, counter._hang_left, counter._hang_right]
			expect(near > 0.62, "%s, %s: no arm goes through a chair, %.2f is the nearest (%s)" % [who, way, near, where])
			expect(low > 0.1, "%s, %s: no wrist goes through the counter, %.2f (%s)" % [who, way, low, deep])
		expect(not counter.guest.visible, "%s is gone" % who)
	counter.free()


## The whole first night: he comes, asks for two plates, eats the pieces that were cut, and the second plate stays full.
func check_night() -> void:
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var night: Node = kitchen.night
	var before := Book.dishes().size()
	# Earlier runs on this machine leave their memory behind.
	Story.remember({"seen": [], "asked": false, "onion": false})
	await wait_for(cooking, "thomas")
	expect(night.running and cooking.phase == cooking.Phase.AWAY and not cooking.ui.visible, "the kitchen is left for the counter")
	await tap_until(night, "cook")
	expect(cooking.phase == cooking.Phase.CUT and cooking.recipe.id == "pasta" and cooking.portions == 2 and cooking.ui.visible, "two portions of pasta are ordered")
	expect(not night.counter.visible, "only one of the two places is drawn")
	for kind in cooking.recipe.order:
		await cut_all(cooking)
	for piece in cooking.in_pot:
		piece.done = 1.0
	cooking.serve()
	var made := []
	for plate in 2:
		await create_timer(3.4).timeout
		made.append(cooking.in_bowl.size())
		if plate == 0:
			cooking.in_bowl[0].done = 0.2
		var at: Vector2 = cooking.camera.unproject_position(cooking.bowl.position + Vector3(0.1, 0.3, 0.1))
		touch(at, true)
		touch(at, false)
		expect(cooking.ui._action.visible, "plate %d can be given" % (plate + 1))
		cooking.praise()
	expect(made[0] >= 3 and made[1] >= 3, "both plates have their share, got %s" % [made])
	expect(cooking.phase == cooking.Phase.AWAY, "then both go to the counter")
	await tap_until(night, "eat")
	var plates: Array = night.counter.plates
	expect(plates.size() == 2 and plates[0].get_meta("pieces").size() == made[0], "the very pieces lie on the plates")
	await tap_until(night, "bye")
	var left: Array = plates[0].get_meta("pieces").filter(func(node: Variant) -> bool: return is_instance_valid(node))
	expect(left.size() == 1 and left.all(func(node: Node) -> bool: return node.get_meta("why") != ""), "he has eaten everything but what he refused, %d left" % left.size())
	expect(plates[1].get_meta("pieces").all(func(node: Node) -> bool: return node.get_parent() == plates[1]), "nobody has touched the second plate")
	await tap_until(night, "plates")
	expect(not night.counter.guest.visible, "he has gone")
	await tap_until(night, "")
	expect(cooking.phase == cooking.Phase.LOOK and not night.running and cooking.ui.visible and not night.counter.visible, "and the kitchen is back")
	expect(cooking.portions == 1 and Book.dishes().size() == before + 1, "the night is in the album")
	expect("thomas" in Story.seen() and Story.memory().get("asked") == true, "he will remember what was asked")
	cooking.start("salad")
	expect(cooking.phase == cooking.Phase.CUT and cooking.plates.is_empty(), "ordinary orders go on after it")
	kitchen.free()


## The notebook, the page of this guest, and "let them come".
func wait_for(cooking: Node3D, guest: String) -> void:
	cooking.ui._night_button.pressed.emit()
	await process_frame
	cooking.ui._sheet.find_child(guest, true, false).pressed.emit()
	await process_frame
	for button: Button in cooking.ui._sheet.find_children("*", "Button", true, false):
		if button.text == "Ждать гостя":
			button.pressed.emit()
			return
	expect(false, "%s can be waited for" % guest)


## The held vegetable in four parts, into the pot.
func cut_all(cooking: Node3D) -> void:
	var ends: Vector2 = cooking._reach(cooking.held)
	for t in [0.75, 0.5, 0.25]:
		for piece in cooking.pieces.duplicate():
			cooking.cut(piece, Vector3(lerpf(ends.x, ends.y, t), 0.5, 1.6), Vector3(lerpf(ends.x, ends.y, t), 0.5, -0.6))
	cooking.send_to_pot()
	while cooking.phase == cooking.Phase.DROP:
		await process_frame


func fry(cooking: Node3D) -> void:
	var pan := Vector3(cooking.Kitchen.POT_AT.x, cooking.Kitchen.PAN_FLOOR, cooking.Kitchen.POT_AT.z)
	await create_timer(1.2).timeout
	for x: float in [-0.45, 0.45]:
		cooking._break_egg(cooking.camera.unproject_position(pan + Vector3(x, 0, 0)))
	for one in cooking.in_pot:
		one.done = 1.0
	for egg in cooking.eggs:
		egg.cook(1.0)
	cooking.serve()
	await create_timer(3.4).timeout


## The second night: onion that she does not eat comes back, half of the eggs is left, and she falls asleep.
func check_emma() -> void:
	expect(Story.refusal(1.0, 0.3, "onion", ["onion"]) == "hated" and Story.refusal(1.0, 0.3, "tomato", ["onion"]) == "", "Emma leaves the onion and nothing else")
	expect(Taste.judge([], 0, {"heat": true}, "any", [FakePiece.new(0.3, 1.0)]).stars == 3, "plain eggs are a dish too")
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var night: Node = kitchen.night
	var before := Book.dishes().size()
	Story.remember({"seen": [], "guests": {}})
	await wait_for(cooking, "emma")
	await tap_until(night, "cook")
	expect(cooking.recipe.id == "eggs" and cooking.ui._without.visible, "Emma wants eggs, and a vegetable may be left out")
	await cut_all(cooking)
	await cut_all(cooking)
	await fry(cooking)
	var onions: int = cooking.in_bowl.filter(func(piece: Node3D) -> bool: return piece.kind == "onion").size()
	var others: int = cooking.in_bowl.size() - onions
	expect(onions > 0 and others > 0 and cooking.eggs.size() == 2, "onion, tomato and two eggs are on the plate")
	cooking.praise()
	expect(cooking.phase == cooking.Phase.AWAY, "and go to the counter")
	await tap_until(night, "eat")
	var plate: Node3D = night.counter.plates[0]
	expect(plate.get_meta("eggs").size() == 2 and plate.get_meta("pieces").size() == onions + others, "the very eggs and pieces lie there")
	await tap_until(night, "sleep")
	var there: Array = plate.get_meta("pieces").filter(func(node: Variant) -> bool: return is_instance_valid(node) and not node.is_queued_for_deletion())
	var apart: Array = there.filter(func(node: Node) -> bool: return node.get_meta("why") == "hated")
	expect(apart.size() == onions and there.size() - onions == others - ceili(others * 0.5), "all the onion and half of the rest are left, %d and %d" % [apart.size(), there.size() - onions])
	expect(plate.get_meta("eggs")[0]._bitten == 3 and plate.get_meta("eggs")[1]._bitten == 0, "one egg of two is eaten")
	await tap_until(night, "bye")
	expect(night.counter._asleep < 0.1, "the phone has woken her")
	await tap_until(night, "plates")
	expect(not night.counter.guest.visible and night.counter.behind.visible and not night.counter.belongings.visible, "she has gone and forgotten her badge")
	await tap_until(night, "")
	expect(cooking.phase == cooking.Phase.LOOK and not cooking.to_counter and Book.dishes().size() == before + 1, "the kitchen is back, the night is in the album")
	expect(night.counter._loose.is_empty() and night.counter.plates.is_empty(), "the counter is clean again")
	expect(Story.memory().get("onion") == true and "emma" in Story.seen(), "the onion is remembered")
	# And now without the onion.
	var got := []
	cooking.plated.connect(func(served: Array) -> void: got.append_array(served))
	cooking.leave_kitchen()
	cooking.start_order("eggs", {"guest": "Эмма", "wish": "any", "slip": "", "hates": ["onion"], "choosy": true}, 1)
	await cut_all(cooking)
	cooking.ui._without.pressed.emit()
	expect(cooking.phase == cooking.Phase.BOIL and cooking.pieces.is_empty() and not cooking.ui._without.visible, "the onion stays out")
	await fry(cooking)
	cooking.praise()
	expect(got.size() == 1 and got[0].node.get_meta("pieces").all(func(node: Node) -> bool: return node.get_meta("kind") == "tomato"), "there is none on the plate")
	expect("запомнили" in Story.emma_says(got[0].opinion, got[0].reasons, got[0].eggs), "and she has noticed")
	got[0].node.free()
	kitchen.free()


## Any of the other nights, once with every first answer.
func check_visit(id: String) -> void:
	var one: Dictionary = Story.night(id)
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var night: Node = kitchen.night
	var counter: Node3D = night.counter
	var before := Book.dishes().size()
	Story.remember({"seen": Story.NIGHTS.map(func(other: Dictionary) -> String: return other.id).slice(0, Story.NIGHTS.find(one)), "guests": {}})
	night.begin("again " + id)
	await tap_until(night, "cook")
	expect(cooking.recipe.id == one.story.dish and counter.who == one.look, "%s comes and orders %s" % [id, one.story.dish])
	for kind in cooking.recipe.order:
		await cut_all(cooking)
	if cooking.recipe.eggs:
		await fry(cooking)
	else:
		for piece in cooking.in_pot:
			piece.done = 1.0
		cooking.serve()
		for plate in cooking.portions:
			await create_timer(3.4).timeout
			var at: Vector2 = cooking.camera.unproject_position(cooking.bowl.position + Vector3(0.1, 0.3, 0.1))
			touch(at, true)
			touch(at, false)
			if plate < cooking.portions - 1:
				cooking.praise()
	cooking.praise()
	await tap_until(night, "eat")
	var dish: Node3D = counter.plates[0]
	var there := func() -> Array: return dish.get_meta("pieces").filter(func(node: Variant) -> bool: return is_instance_valid(node) and not node.is_queued_for_deletion() and node.get_parent() == dish)
	var all: int = there.call().size()
	var fine: int = there.call().filter(func(node: Node) -> bool: return node.get_meta("why") == "").size()
	expect(all > 0, "%s has %d pieces on the plate, %d of them good" % [id, all, fine])
	await tap_until(night, "moment")
	var left: int = there.call().size()
	match id:
		"sofi":
			expect(left - (all - fine) == mini(6, fine), "Sofi keeps a few pieces for her plan, %d" % left)
		"mei":
			var red: Array = there.call().filter(func(node: Node) -> bool: return node.get_meta("kind") == "tomato")
			expect(red.size() > 0, "Mei keeps a tomato, %d" % red.size())
		"aya":
			expect(counter.eaten == mini(7, fine - 1), "Aya has eaten %d with her fingers" % counter.eaten)
		_:
			expect(left == all - fine, "%s eats all that is good, %d left" % [id, left])
	await tap_until(night, "bye")
	if id == "aya":
		expect(there.call().size() == 1 + all - fine, "the last one is for the cook")
	if id == "thomas2":
		expect(counter.plates[1].get_meta("pieces").is_empty(), "this time the second plate is empty too")
	await tap_until(night, "plates")
	expect(not counter.guest.visible and not counter.belongings.visible and (counter.behind == null or not counter.leaves or counter.behind.visible or id == "thomas2"), "%s has gone" % id)
	await tap_until(night, "")
	expect(id in Story.seen() and cooking.phase == cooking.Phase.LOOK and Book.dishes().size() == before + 1, "the night of %s is in the album" % id)
	kitchen.free()


## Somebody comes back: the last time is recalled, the cook adds something, and the story moves one chapter.
func check_return(guest: String) -> void:
	Story.remember({"seen": Story.NIGHTS.map(func(one: Dictionary) -> String: return one.id), "guests": {}})
	var last: int = Regulars.LATER[guest].size() - 1
	Regulars.tasted(guest, {"even": 0.3, "raw": 1.0, "soft": 0.0}, "pepper", "")
	Regulars.keep(guest, {"chapter": last, "found": guest == "thomas"})
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var night: Node = kitchen.night
	var before := Book.dishes().size()
	await wait_for(cooking, guest)
	await tap_until(night, "cook")
	expect(cooking.recipe.id == Regulars.ALL[guest].dish, "%s comes back for the same dish" % guest)
	for kind in cooking.recipe.order:
		if kind in cooking.guest.get("hates", []):
			cooking.leave_out()
		else:
			await cut_all(cooking)
	if cooking.recipe.eggs:
		await fry(cooking)
	else:
		for piece in cooking.in_pot:
			piece.done = 1.0
		cooking.serve()
	for plate in cooking.portions:
		await create_timer(3.4).timeout
		if plate == 0:
			var jar: Button = cooking.ui.shelf.find_child(Regulars.secret(guest), true, false)
			jar.pressed.emit()
			expect(cooking.spice == Regulars.secret(guest) and cooking.ui._action.visible and not is_instance_valid(cooking.ui.shelf), "%s is on the plate, and that is enough" % cooking.spice)
			cooking.add_spice("pepper")
			expect(cooking.spice == Regulars.secret(guest), "only one thing goes on a plate")
		cooking.praise()
	await tap_until(night, "eat")
	await tap_until(night, "bye")
	var known := Regulars.record(guest)
	expect(known.found and known.last.spice == Regulars.secret(guest) and known.visits == 2.0, "%s has found the taste and will remember this plate" % guest)
	await tap_until(night, "")
	expect(cooking.phase == cooking.Phase.LOOK and Book.dishes().size() == before + 1, "the evening is in the album")
	expect(int(Regulars.record(guest).chapter) == last + int(guest == "thomas"), "the story of %s has moved on when it could" % guest)
	kitchen.free()


## Taps through everything that is said until the night comes to this scene.
func tap_until(night: Node, scene: String) -> void:
	for i in 20000:
		if night.scene == scene:
			break
		if night.talk.waiting:
			if night.talk.answers.size():
				night.talk.answers[0].pressed.emit()
			else:
				night.talk._tap.pressed.emit()
		await process_frame
	expect(night.scene == scene, "the night comes to \"%s\"" % scene)


class FakePiece:
	var done: float
	var _thick: float

	func _init(thick_: float, done_: float) -> void:
		_thick = thick_
		done = done_

	func thick() -> float:
		return _thick


## Plays with a pretend finger: the cut must be where the finger went, and the same pieces must reach the pot.
func check_cooking() -> void:
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	expect(root.get_camera_3d() != null, "the cook can see")
	expect(cooking.pieces.size() == 1 and cooking.held != null, "one whole carrot is on the board")
	cooking.start("borscht")
	await create_timer(1.4).timeout
	expect(cooking.phase == cooking.Phase.CUT, "the carrot comes closer by itself")
	expect(cooking._guide.visible, "a thin line shows where to cut")

	var tip: float = cooking._reach(cooking.held).y
	await swipe(cooking, Vector3(tip - 0.5, 0.52, 1.2), Vector3(tip - 0.5, 0.52, -0.4))
	expect(cooking.pieces.size() == 2, "a swipe across makes two pieces, got %d" % cooking.pieces.size())
	var end: float = cooking._reach(cooking.held).y
	expect(absf(end - (tip - 0.5)) < 0.03, "the cut is where the finger went, off by %.3f" % (end - tip + 0.5))
	await swipe(cooking, Vector3(end - 0.45, 0.52, 1.0), Vector3(end - 0.15, 0.52, -0.2))
	expect(cooking.pieces.size() == 3, "a slanted swipe cuts too, got %d" % cooking.pieces.size())
	var slope := Vector3.ZERO
	var p: PackedVector3Array = cooking.held.solid.normals[Solid.FLESH]
	if p.size():
		slope = p[0]
	expect(absf(slope.z) > 0.12, "a slanted swipe leaves a slanted face, got %s" % slope)
	await swipe(cooking, Vector3(-1.0, 0.3, 1.45), Vector3(1.0, 0.3, 1.5))
	expect(cooking.pieces.size() == 3, "a swipe beside the carrot cuts nothing")

	var sizes := []
	for piece in cooking.pieces:
		sizes.append(piece.solid.volume())
	cooking.send_to_pot()
	await create_timer(2.4).timeout
	var arrived := []
	var inside := true
	for piece in cooking.in_pot:
		arrived.append(piece.solid.volume())
		var flat := Vector2(piece.global_position.x - 0.75, piece.global_position.z + 1.95)
		# A small piece may lie under a big one, but never on the bottom of the pot or above the soup.
		var high: float = piece.global_position.y
		inside = inside and flat.length() < 1.14 and high > Kitchen.POT_AT.y + 0.1 and high < Kitchen.SOUP_LEVEL + 0.4
	sizes.sort()
	arrived.sort()
	expect(sizes == arrived, "exactly the pieces that were cut are in the pot")
	expect(inside, "they float inside the pot")
	# Every frame as it is drawn, after piece.gd has put back what the spoon pushed.
	var farthest := 0.0
	for i in 150:
		var angle := i * 0.35
		var at := Vector2(cos(angle), sin(angle)) * 0.8
		cooking._stir(cooking.camera.unproject_position(Vector3(0.75 + at.x * 0.6, 1.17, -1.95 + at.y * 0.6)), cooking.camera.unproject_position(Vector3(0.75 + at.x, 1.17, -1.95 + at.y)))
		await process_frame
		for piece in cooking.in_pot:
			for point in piece.hull.points:
				var spot: Vector3 = piece.global_transform * point
				farthest = maxf(farthest, Vector2(spot.x - 0.75, spot.z + 1.95).length())
	expect(farthest < 1.19, "hard stirring keeps every corner inside the pot, got %.2f" % farthest)
	kitchen.free()


## The whole way from the order to the praise, with a few cuts and a good fire.
func check_dish(id: String) -> void:
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var ware: Dictionary = cooking.WARES[Recipes.find(id).ware]
	cooking.start(id)
	for kind in cooking.recipe.order:
		await create_timer(1.4).timeout
		var ends: Vector2 = cooking._reach(cooking.held)
		for t in [0.75, 0.5, 0.25]:
			var x := lerpf(ends.x, ends.y, t)
			await swipe(cooking, Vector3(x, 0.4, 1.5), Vector3(x, 0.4, -0.5))
		expect(cooking.pieces.size() == 4, "%s: three swipes make four pieces of %s, got %d" % [id, kind, cooking.pieces.size()])
		cooking.send_to_pot()
		await create_timer(2.6).timeout
	await create_timer(1.5).timeout
	expect(cooking.phase == cooking.Phase.BOIL, "%s: after the last one it is time to cook" % id)
	if cooking.recipe.eggs:
		for i in 4:
			var at: Vector2 = cooking.camera.unproject_position(Vector3(0.75, 0.5, -1.95))
			touch(at, true)
			touch(at, false)
			await create_timer(0.3).timeout
		expect(cooking.eggs.size() == 3, "%s: three eggs at most, got %d" % [id, cooking.eggs.size()])
		var near := 9.0
		for a in cooking.eggs:
			for b in cooking.eggs:
				if a != b:
					near = minf(near, a.position.distance_to(b.position))
		expect(near > 0.5, "%s: eggs do not lie on each other, got %.2f" % [id, near])
	cooking.fire = 0.75
	if cooking.recipe.adds != "":
		expect(not cooking.ui._action.visible, "%s: nothing to serve yet" % id)
		await Adding.all(cooking, self)
		expect(cooking.stove.added == cooking.stove.most() and cooking.ui._action.visible, "%s: %d were added, and now it may be served" % [id, cooking.stove.added])
	for piece in cooking.in_pot:
		if piece.kind in cooking.recipe.aside:
			expect(piece.done == 1.0 and Vector2(piece.position.x - cooking.ASIDE_AT.x, piece.position.z - cooking.ASIDE_AT.z).length() < 1.0, "%s: %s waits in the bowl beside the board" % [id, piece.kind])
	var farthest := 0.0
	var middle := Vector2(0.75, -1.95)
	for i in 900 if cooking.recipe.heat and cooking.recipe.adds != "batter" else 200:
		var a := Vector2.from_angle(i * 0.09) * 0.6
		var b := Vector2.from_angle(i * 0.09 + 0.09) * 0.6
		cooking._stir(cooking.camera.unproject_position(Vector3(middle.x + a.x, ware.level, middle.y + a.y)), cooking.camera.unproject_position(Vector3(middle.x + b.x, ware.level, middle.y + b.y)))
		await process_frame
		for piece in cooking.in_pot.filter(cooking._cooks):
			for point in piece.hull.points:
				var spot: Vector3 = piece.global_transform * point
				farthest = maxf(farthest, Vector2(spot.x - middle.x, spot.z - middle.y).length())
	expect(farthest < ware.radius + 0.08, "%s: everything stays inside, got %.2f of %.2f" % [id, farthest, ware.radius])
	if cooking.recipe.heat:
		expect(cooking.in_pot.all(func(piece: Node) -> bool: return piece.done > 0.0), "%s: every piece gets warmer" % id)
	var before: int = cooking.in_pot.size()
	cooking.serve()
	await create_timer(3.5).timeout
	expect(cooking.phase == cooking.Phase.SERVE and cooking.in_bowl.size() == mini(before, cooking.in_bowl.size()) and cooking.in_bowl.size() > 0, "%s: it is served" % id)
	var fallen := 0
	for piece in cooking.in_bowl:
		var spot := Vector2(piece.global_position.x - cooking.bowl.position.x, piece.global_position.z - cooking.bowl.position.z)
		fallen += 1 if spot.length() > 1.1 or piece.global_position.y < 0.2 else 0
	expect(fallen == 0, "%s: nothing falls off the dish, got %d" % [id, fallen])
	for i in 3:
		var at: Vector2 = cooking.camera.unproject_position(cooking.bowl.position + Vector3(0.1 * i, 0.3, 0.1))
		touch(at, true)
		touch(at, false)
		await create_timer(0.2).timeout
	cooking.praise()
	await create_timer(0.5).timeout
	expect(cooking.phase == cooking.Phase.PRAISE, "%s: the guest has tasted it" % id)
	kitchen.free()


## The finger goes the way it goes on a phone: whatever lies over a button takes the touch away from it.
func press(button: Control, what: String) -> void:
	var got := [false]
	var hear := func() -> void: got[0] = true
	button.pressed.connect(hear)
	await poke(button.get_global_rect().get_center())
	expect(got[0], "a finger reaches the button \"%s\"" % what)
	if is_instance_valid(button) and button.pressed.is_connected(hear):
		button.pressed.disconnect(hear)


func poke(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * at
		event.pressed = down
		Input.parse_input_event(event)
		await wait(3)


## A finger that begins on a card pushes the whole row along.
func pushed(row: ScrollContainer, what: String) -> void:
	row.scroll_horizontal = 0
	await wait(5)
	var at := row.get_global_rect().get_center() + Vector2(300, 20)
	var event: InputEvent = InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.pressed = true
	Input.parse_input_event(event)
	await wait(2)
	for i in 20:
		at.x -= 20.0
		event = InputEventScreenDrag.new()
		event.position = root.get_final_transform() * at
		event.relative = root.get_final_transform().basis_xform(Vector2(-20, 0))
		Input.parse_input_event(event)
		await wait(1)
	event = InputEventScreenTouch.new()
	event.position = root.get_final_transform() * at
	event.pressed = false
	Input.parse_input_event(event)
	await wait(40)
	expect(row.scroll_horizontal > 150, "%s can be pushed along, by %d" % [what, row.scroll_horizontal])


func check_finger() -> void:
	# As wide as an iPhone: what covers what depends on it.
	root.size = Vector2i(1688, 780)
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await wait(40)
	var cooking: Node3D = room.cooking
	var ui: Node = cooking.ui
	for id: String in ["salad", "soup", "tomato_eggs"]:
		var place: int = Recipes.ALL.find_custom(func(one: Dictionary) -> bool: return one.id == id)
		ui._menu_scroll.scroll_horizontal = place * 270
		await wait(10)
		await press(ui._menu.get_child(place), id)
		await wait(10)
		# The very first dish begins without a card.
		if ui._sheet:
			await press(ui._sheet.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.text == "Готовить")[0], "Готовить")
		expect(cooking.recipe.id == id and cooking.phase == cooking.Phase.CUT, "%s is being cooked" % id)
		for kind: String in cooking.recipe.order:
			await wait(90)
			var ends: Vector2 = cooking._reach(cooking.held)
			for t: float in [0.7, 0.4]:
				var x := lerpf(ends.x, ends.y, t)
				await swipe(cooking, Vector3(x, 0.4, 1.5), Vector3(x, 0.4, -0.5))
			expect(cooking.pieces.size() == 3, "%s: the finger cuts %s, got %d pieces" % [id, kind, cooking.pieces.size()])
			await press(ui._action, cooking.recipe.into)
			expect(cooking.phase != cooking.Phase.CUT, "%s: %s goes where the button says" % [id, kind])
			await wait(150)
		await wait(100)
		if cooking.recipe.adds != "":
			await Adding.all(cooking, self)
		await press(ui._action, "Готово")
		await wait(200)
		await poke(cooking.camera.unproject_position(cooking.bowl.position + Vector3(0.1, 0.4, 0.1)))
		if id == "soup":
			await press(ui.shelf.find_child("salt", true, false), "Соль")
			expect(cooking.spice == "salt", "salt is on the plate")
		await press(ui._action, "Подать")
		await wait(60)
		expect(cooking.phase == cooking.Phase.PRAISE, "%s has been tasted" % id)
		var next: Array = []
		for i in 900:
			next = ui.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.is_visible_in_tree() and one.text == "Готовить ещё")
			if next.size():
				break
			if room.night.talk.waiting and room.night.talk.answers.is_empty():
				# The guest speaks: a touch goes on.
				await poke(Vector2(844, 500))
			await process_frame
		await wait(30)
		await press(next[0], "Готовить ещё")
		await wait(60)
		expect(cooking.phase == cooking.Phase.LOOK, "and somebody else may order")
	await pushed(ui._menu_scroll, "the menu")
	expect(cooking.phase == cooking.Phase.LOOK and ui._sheet == null, "and pushing it orders nothing")
	await press(ui._play_button, "Просто порезать")
	await wait(90)
	await pushed(ui._tray_scroll, "the tray of vegetables")
	expect(cooking.held.kind == "carrot", "and pushing it takes nothing")
	ui._tray_scroll.scroll_horizontal = 0
	await wait(10)
	await press(ui._tray.get_child(1), "Свёкла")
	await wait(20)
	expect(cooking.held.kind == "beet", "another vegetable is on the free board")
	await press(ui._action, "Готово")
	await wait(60)
	expect(cooking.phase == cooking.Phase.LOOK, "and back to the menu")
	await press(ui._store_button, "Кладовая")
	await wait(10)
	ui._close_sheet()
	await press(ui._book_button, "Мои блюда")
	await wait(10)
	await press(ui._sheet.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.text == "Настройки")[0], "Настройки")
	await wait(10)
	var before := Words.tongue
	for tongue: String in ["en" if before == "ru" else "ru", before]:
		await press(ui._sheet.find_child("language", true, false), "the language")
		await wait(10)
		var first: String = ui._menu.get_child(0).find_children("*", "Label", true, false)[0].text
		expect(Words.tongue == tongue and ui.tr(first) == ("Salad" if tongue == "en" else "Салат"), "the menu speaks %s: %s" % [tongue, ui.tr(first)])
	ui._close_sheet()
	await press(ui._night_button, "Полуночная кухня")
	room.free()


## Each place has its music, one piece at a time, and it can be switched off by itself.
func check_music() -> void:
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await wait(150)
	var sound: Node = room.cooking.sound
	var heard := func() -> Array: return sound._music.keys().filter(func(name: String) -> bool: return sound._music[name].playing)
	expect(heard.call() == ["evening"], "the menu has its music, got %s" % [heard.call()])
	room.cooking.start("salad")
	await wait(150)
	expect(heard.call() == ["kitchen"], "at work there is another one, got %s" % [heard.call()])
	var full := linear_to_db(0.6 * Sound.BEHIND)
	expect(absf(sound._music.kitchen.volume_db - full) < 0.3, "it has come in fully, %.1f dB of %.1f" % [sound._music.kitchen.volume_db, full])
	var turned: int = sound.turns
	await wait(200)
	expect(sound.turns - turned < 10, "and then nobody turns the knob in every frame, %d turns in 200 frames" % (sound.turns - turned))
	for name: String in Sound.MUSIC:
		expect(Sound.MUSIC[name].loop and Sound.MUSIC[name].get_length() > 50.0, "%s goes round without an end, %.0f s" % [name, Sound.MUSIC[name].get_length()])
	sound.choose(true, true, true, false)
	await wait(150)
	expect(heard.call().is_empty() and not AudioServer.is_bus_mute(0), "switched off, and the knife is still heard")
	var file := ConfigFile.new()
	file.load(Sound.SETTINGS)
	expect(file.get_value("cook", "music") == false, "and it stays so the next time")
	sound.choose(true, true, true, true)
	await wait(150)
	expect(heard.call() == ["kitchen"], "and on again")
	room.free()


## The hand feels one hit for a stroke, however much it cuts, and nothing while the food cooks by itself.
func check_buzz() -> void:
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await wait(20)
	var cooking: Node3D = room.cooking
	var sound: Node = cooking.sound
	cooking.start("soup")
	for kind: String in cooking.recipe.order:
		await wait(90)
		var ends: Vector2 = cooking._reach(cooking.held)
		for t: float in [0.8, 0.6, 0.4, 0.2]:
			var x := lerpf(ends.x, ends.y, t)
			await swipe(cooking, Vector3(x, 0.4, 1.5), Vector3(x, 0.4, -0.5))
		sound.felt.clear()
		var before: int = cooking.pieces.size()
		await swipe(cooking, Vector3(2.6, 0.4, 0.42), Vector3(-2.2, 0.4, 0.42))
		expect(cooking.pieces.size() > before + 1 and sound.felt.size() <= 3, "%s: a stroke that makes %d pieces of %d hits %d times" % [kind, cooking.pieces.size(), before, sound.felt.size()])
		cooking.send_to_pot()
		await wait(150)
	await wait(60)
	sound.felt.clear()
	cooking.fire = 0.45
	await wait(900)
	expect(sound.felt.is_empty() and not sound._shaking, "while the soup cooks the phone is still, %d hits" % sound.felt.size())
	cooking.serve()
	await wait(200)
	cooking._garnish(cooking.camera.unproject_position(cooking.bowl.position + Vector3(0, 0.4, 0)))
	cooking.praise()
	await wait(200)
	expect(sound.felt.is_empty(), "and it stays still until the end")
	for i in 40:
		sound.buzz(20, 0.2 + i * 0.01)
	await wait(1)
	expect(sound.felt.size() == 1 and is_equal_approx(sound.felt[0][1], 0.59), "forty at once are one, the strongest")
	await wait(30)
	expect(not sound._shaking, "and then the phone is told to be still")
	sound.choose(true, false)
	sound.buzz(100)
	await wait(20)
	expect(sound.felt.size() == 1, "switched off means off")
	sound.choose(true, true)
	room.free()


## A beginner bakes the first pancake and tears the first egg.
func check_pouring() -> void:
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var cooking: Node3D = room.cooking
	var lessons: Control = cooking.lessons
	lessons.drill = true
	lessons.again()
	await to_the_stove(cooking, "pancakes")
	expect(shown(lessons) == "pour", "a newcomer is shown how to pour, got %s" % shown(lessons))
	var at: Vector2 = cooking.camera.unproject_position(Vector3(0.75, 0.9, -1.95))
	touch(at, true)
	await wait(6)
	touch(at, false)
	await wait(3)
	var cake: Node3D = cooking.stove.pancake
	expect(cake.radius >= cooking.Pancake.LEAST, "even a short touch makes a small pancake, got %.2f" % cake.radius)
	cooking.fire = 0.75
	Adding.flick(self, at)
	expect(not cake.flying, "liquid batter cannot be turned over")
	while cake.sides[0] < 0.8:
		await process_frame
	expect(shown(lessons) == "flip", "then how to turn it over, got %s" % shown(lessons))
	for i in 60:
		cooking.rock(Vector3(0, -9.8, 0) + Vector3(0, 0, 14.0) * sin(i * 0.5), 1.0 / 60.0)
		if cake.flying:
			break
		await process_frame
	expect(cake.flying, "a toss of the phone turns it over")
	await wait(60)
	expect(cake.turns == 1 and lessons.knows("flip"), "and that is learned")
	var baked: float = cake.sides[0]
	while cake.sides[1] < 0.9:
		await process_frame
	expect(absf(cake.sides[0] - baked) < 0.05, "only the side below bakes")
	Adding.flick(self, at)
	await wait(60)
	expect(cake.on_plate and cooking.stove.pancake == null and cooking.ui._action.visible, "the second flick sends it to the plate")
	cooking.restart()
	await wait(5)
	expect(not cooking.stove.plate.visible and cooking.eggs.is_empty(), "and the stove is clean again")

	await to_the_stove(cooking, "tomato_eggs")
	await Adding.all(cooking, self)
	expect(shown(lessons) == "tear", "a newcomer is shown how to tear the egg, got %s" % shown(lessons))
	var curds := func() -> Array: return cooking.in_pot.filter(func(piece: Node) -> bool: return piece.kind == "omelet")
	var before := 0.0
	for piece in curds.call():
		before += piece.solid.volume()
	for i in 200:
		var a := Vector2.from_angle(i * 0.13) * (0.2 + 0.6 * fmod(i * 0.017, 1.0))
		var b := Vector2.from_angle(i * 0.13 + 0.13) * (0.2 + 0.6 * fmod(i * 0.017, 1.0))
		cooking._stir(cooking.camera.unproject_position(Vector3(0.75 + a.x, cooking._level(), -1.95 + a.y)), cooking.camera.unproject_position(Vector3(0.75 + b.x, cooking._level(), -1.95 + b.y)))
		await process_frame
	var after := 0.0
	for piece in curds.call():
		after += piece.solid.volume()
	expect(curds.call().size() > 8, "the spoon tears three eggs into many pieces, got %d" % curds.call().size())
	expect(absf(after - before) < before * 0.01, "and nothing of them is lost, %.3f of %.3f" % [after, before])
	expect(lessons.knows("tear"), "that is learned too")
	room.free()


func to_the_stove(cooking: Node3D, id: String) -> void:
	cooking.start(id)
	for kind in cooking.recipe.order:
		await create_timer(1.4).timeout
		cut_all(cooking)
		await create_timer(2.6).timeout
	await wait(100)


func swipe(cooking: Node3D, from: Vector3, to: Vector3) -> void:
	var a: Vector2 = cooking.camera.unproject_position(from)
	var b: Vector2 = cooking.camera.unproject_position(to)
	touch(a, true)
	for i in range(1, 7):
		var event := InputEventScreenDrag.new()
		event.position = a.lerp(b, i / 6.0)
		root.push_input(event, true)
		await process_frame
	touch(b, false)
	await create_timer(0.5).timeout


## Somebody who has never played: the hand shows one thing after another, and never the same one twice.
func check_learning() -> void:
	Progress.pretend = 0
	Story.remember({"seen": [], "guests": {}})
	DirAccess.remove_absolute(Progress.FILE)
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var cooking: Node3D = room.cooking
	var lessons: Control = cooking.lessons
	lessons.again()
	expect(shown(lessons) == "order", "a newcomer is shown the first order, got %s" % shown(lessons))
	cooking.start("salad")
	for i in 120:
		await process_frame
	expect(shown(lessons) == "cut", "then where to cut, got %s" % shown(lessons))
	expect(lessons.knows("order"), "the order is not shown twice")
	var ends: Vector2 = cooking._reach(cooking.held)
	for t: float in [0.8, 0.6, 0.4]:
		var x := lerpf(ends.x, ends.y, t)
		cooking.cut(cooking.held, Vector3(x, 0.5, 1.6), Vector3(x, 0.5, -0.6))
	await wait(70)
	expect(lessons.knows("cut") and shown(lessons) in ["along", "into"], "after a few cuts comes the next thing, got %s" % shown(lessons))
	cooking.send_to_pot()
	for i in 30:
		await process_frame
	expect(lessons.knows("into"), "into the bowl: learned")

	# The phone is rocked instead of the spoon.
	while cooking.phase != cooking.Phase.BOIL:
		await process_frame
		if cooking.phase == cooking.Phase.CUT and cooking.held != null:
			cut_all(cooking)
	await process_frame
	expect(shown(lessons) == "stir", "in the bowl it is shown how to stir, got %s" % shown(lessons))
	var calm := Vector3(0, -6.0, -7.7)
	for i in 90:
		cooking.rock(calm + Vector3(0.4, 0.3, 0.2) * sin(i * 0.9), 1.0 / 60.0)
		await process_frame
	expect(cooking.stirred == 0.0, "a hand that only trembles does not stir")
	var before := PackedVector3Array()
	for piece in cooking.in_pot:
		before.append(piece.position)
	for scale: float in [1.0, 0.102]:
		cooking.stirred = 0.0
		cooking._pull = calm * scale
		for i in 60:
			cooking.rock((calm + Vector3(7.0, 0, 0) * sin(i * 0.35)) * scale, 1.0 / 60.0)
			await process_frame
		expect(cooking.stirred > 0.25, "rocking the phone stirs, whatever the units, got %.2f" % cooking.stirred)
	var way := 0.0
	var farthest := 0.0
	for i in before.size():
		way = maxf(way, before[i].distance_to(cooking.in_pot[i].position))
		var out := Vector2(cooking.in_pot[i].position.x - Kitchen.POT_AT.x, cooking.in_pot[i].position.z - Kitchen.POT_AT.z).length()
		farthest = maxf(farthest, out)
	expect(farthest < Kitchen.POT_RADIUS, "nothing is rocked out of the bowl, %.2f from the middle" % farthest)
	expect(way > 0.1, "what lies in the bowl moves, by %.2f" % way)
	for i in 30:
		await process_frame
	expect(lessons.knows("stir"), "stirring with the phone counts as learned")
	lessons.again()
	expect(not lessons.knows("cut"), "the teaching can be seen again")
	room.free()
	Progress.pretend = 10


func shown(lessons: Control) -> String:
	var now: Array = lessons._now()
	return now[0] if now.size() else ""


## The last evening from the button in the notebook to the menu, tapped through by an impatient player.
## A trial build has a short way to the finale. It is only a rehearsal: a beginner stays a beginner.
func check_trial() -> void:
	Progress.pretend = 0
	Progress.trial = false
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await wait(20)
	var ui: Node = room.cooking.ui
	ui._open_about(false)
	await wait(5)
	expect(ui.find_child("rehearsal", true, false) == null, "a build for the App Store has no short way to the finale")
	ui._close_sheet()
	Progress.trial = true
	room.cooking.start("salad")
	await wait(5)
	ui._open_about(false)
	await wait(5)
	expect(ui.find_child("rehearsal", true, false).disabled, "a dish that is being cooked is not thrown away")
	ui._close_sheet()
	room.cooking.restart()
	await wait(20)
	var kept := func() -> Array:
		return [Book.dishes().size(), Book.stars(), Progress.coins(), Progress.level(), Story.memory().duplicate(true), ui.lessons._learned.keys(), FileAccess.file_exists("user://moves.json")]
	var before: Array = kept.call()
	ui._open_about(false)
	await wait(5)
	ui.find_child("rehearsal", true, false).pressed.emit()
	await wait(5)
	var frames := 0
	var scenes := {}
	while room.night.running and frames < 60000:
		frames += 1
		scenes[room.night.scene] = true
		if room.night.talk.waiting:
			if room.night.talk.answers.size():
				room.night.talk.answers[0].pressed.emit()
			else:
				room.night.talk._tapped()
		await process_frame
	expect(not room.night.running and scenes.has("cook") and scenes.has("eat") and scenes.has("bye"), "the whole finale is shown, %d s" % (frames / 60))
	await wait(60)
	var after: Array = kept.call()
	expect(before == after, "and nothing of it is kept: %s, %s" % [before, after])
	expect(room.cooking.phase == room.cooking.Phase.LOOK and ui.visible, "then the menu is there again")
	Progress.trial = false
	Progress.pretend = 10
	room.free()


func check_feast() -> void:
	var Moves := preload("res://game/moves.gd")
	Book.add(null, 3, "Салат")
	Story.remember({"seen": [], "guests": {}, "feast": false})
	expect(not Progress.feast().open and Progress.feast().why.contains(Words.of("Софи")), "without the guests there is no feast: " + Progress.feast().why)
	var all := {}
	for who: String in Regulars.ALL:
		all[who] = {"chapter": 1, "visits": 1}
	Story.remember({"seen": Story.NIGHTS.map(func(one: Dictionary) -> String: return one.id), "guests": all})
	expect(Progress.feast().open, "with all eight there is, " + Progress.feast().why)
	Progress.pretend = 9
	expect(not Progress.feast().open, "but not before level ten")
	Progress.pretend = 10
	var room: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	var cooking: Node3D = room.cooking
	var night: Node = room.night
	# The player once cut a carrot, crookedly.
	cooking.start("soup")
	while cooking.phase != cooking.Phase.CUT or cooking.held.kind != "carrot":
		await process_frame
		if cooking.phase == cooking.Phase.CUT and cooking.held != null and cooking.held.kind != "carrot":
			cut_all(cooking)
	await wait(80)
	var ends: Vector2 = cooking._reach(cooking.held)
	for share: float in [0.8, 0.55, 0.3]:
		var x := lerpf(ends.x, ends.y, share)
		await drawn(cooking, Vector3(x - 0.1, cooking.HAND_OVER, 1.3), Vector3(x + 0.12, cooking.HAND_OVER, -0.8))
	await wait(20)
	var cuts: int = cooking.pieces.size()
	expect(cuts >= 4, "three strokes, %d pieces" % cuts)
	cooking.send_to_pot()
	var kept: Array = Moves.of("carrot", false, ends.x, ends.y)
	expect(kept.size() == 3, "the game remembers three strokes, got %d" % kept.size())
	cooking.restart()
	await wait(10)

	var frames := 0
	var pieces := {}
	var spoons := [0]
	var bites := func() -> void: spoons[0] += 1
	night.counter.bitten.connect(bites)
	night.begin("feast")
	await wait(5)
	var since := {}
	while night.running and frames < 60000:
		frames += 1
		since[night.scene] = since.get(night.scene, 0) + 1
		if cooking.phase == cooking.Phase.CUT and cooking.watching:
			pieces[cooking.held.kind if cooking.held and is_instance_valid(cooking.held) else ""] = cooking.pieces.size()
		if night.talk.waiting:
			if night.talk.answers.size():
				night.talk.answers[0].pressed.emit()
			else:
				night.talk._tapped()
		await process_frame
	print("frames ", since)
	expect(not night.running, "the evening comes to its end, %d s" % (frames / 60))
	expect(pieces.get("carrot", 0) == cuts, "the carrot is cut as the player did it: %d pieces, %d then" % [pieces.get("carrot", 0), cuts])
	for kind in ["beet", "potato", "onion", "cabbage", "tomato"]:
		expect(pieces.get(kind, 0) > 2, "%s: cut by a guest into %d" % [kind, pieces.get(kind, 0)])
	expect(spoons[0] == 8, "eight spoons, got %d" % spoons[0])
	expect(Story.memory().get("feast", false) and Progress.feast().open, "it is remembered, and can be had again")
	expect(cooking.phase == cooking.Phase.LOOK and not cooking.watching and cooking.ui.visible, "then the kitchen is the player's again")
	expect(night.counter.company.is_empty() and night.counter._napkin.visible, "and the counter is laid as before")
	expect(Moves.of("carrot", false, ends.x, ends.y).size() == 3, "the guests' own cuts are not taken for the player's")
	night.begin("sofi")
	await wait(200)
	expect(night.counter.guest.visible or night.scene == "hello", "the next guest finds the counter as always")
	room.free()


func wait(many: int) -> void:
	for i in many:
		await process_frame


## A stroke of the finger that takes its time.
func drawn(cooking: Node3D, from: Vector3, to: Vector3) -> void:
	touch(cooking.camera.unproject_position(from), true)
	for i in range(1, 13):
		var drag := InputEventScreenDrag.new()
		drag.position = cooking.camera.unproject_position(from.lerp(to, i / 12.0))
		cooking._unhandled_input(drag)
		await process_frame
	var up := InputEventScreenTouch.new()
	up.position = cooking.camera.unproject_position(to)
	cooking._unhandled_input(up)
	await wait(12)


func touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	root.push_input(event, true)


var _read := {}
var _frame := 0


## With SPEAK=en: everything that comes to the screen while the parts are played has to be English and to stay inside its button or card.
func read_all() -> void:
	_frame += 1
	if _frame % 6 or Words.tongue != "en":
		return
	for one: Node in root.find_children("*", "Label", true, false) + root.find_children("*", "Button", true, false) + root.find_children("*", "Label3D", true, false):
		var seen: String = one.tr(one.text)
		if seen == "" or not one.is_visible_in_tree():
			continue
		if not _read.has(seen):
			_read[seen] = true
			for letter in seen:
				if letter.unicode_at(0) >= 0x400 and letter.unicode_at(0) < 0x530 or letter in "«»№":
					expect(false, "not in English: " + seen)
					break
		if one is Label and (one.get_parent() is Button or one.get_parent() is Panel) and not _read.has("out " + seen):
			var card: Control = one.get_parent()
			if card.size.x > 0 and not Rect2(Vector2.ZERO, card.size).grow(3).encloses(Rect2(one.position, one.size)):
				_read["out " + seen] = true
				expect(false, "sticks out of its card: %s, %s in %s" % [seen, Rect2(one.position, one.size), card.size])


func expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1
