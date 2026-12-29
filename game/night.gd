extends Node
## One night at the counter, from the bell on the door to the two plates that are left.
## The cooking in the middle is the same as always, see cooking.gd.

signal over

const Feast := preload("res://game/feast.gd")
const Counter := preload("res://game/counter.gd")
const Talk := preload("res://game/talk.gd")
const Story := preload("res://game/story.gd")
const Recipes := preload("res://game/recipes.gd")
const Book := preload("res://game/book.gd")
const Sound := preload("res://game/sound.gd")
const Progress := preload("res://game/progress.gd")
const Regulars := preload("res://game/regulars.gd")
const Words := preload("res://game/words.gd")

## The counter stands far behind the cook, so neither place is ever seen from the other.
const AWAY := Vector3(0, 0, 60)

var cooking: Node3D
var kitchen: Node3D
var counter := Counter.new()
var talk := Talk.new()
var feast := Feast.new()
var running := false
## Where the night is now: "", "hello", "cook", "serve", "eat", "sleep", "bye", "plates".
var scene := ""
var _photo: Image


func _ready() -> void:
	counter.position = AWAY
	counter.visible = false
	kitchen.add_child.call_deferred(counter)
	counter.tapped.connect(func() -> void: cooking.sound.play(Sound.THUD, -16.0))
	talk.sound = cooking.sound
	add_child(talk)
	feast.night = self
	add_child(feast)


## `who`: a guest from the notebook, who comes with whatever is next in the story; or "again" and a night that has been already.
func begin(who: String) -> void:
	if running:
		return
	running = true
	feast.rehearsal = who == "rehearsal"
	cooking.leave_kitchen()
	if who in ["feast", "rehearsal"]:
		await feast.play()
		feast.rehearsal = false
		scene = ""
		running = false
		await talk.light()
		over.emit()
		return
	var id := who.trim_prefix("again ")
	if id == who:
		var coming := Progress.next(who)
		id = coming.id if coming.kind == "night" else ""
	match id:
		"":
			await _return(who)
		"emma":
			await _emma()
		"thomas":
			await _thomas()
		"thomas2":
			await _thomas_again()
		_:
			await _visit(id)
	scene = ""
	running = false
	await talk.light()
	over.emit()


func _thomas() -> void:
	var story: Dictionary = Story.THOMAS
	var asked := await _arrive("thomas", story)
	if asked == 0:
		counter.flinch()
	await talk.say(story.guest, story.answer[asked])
	Story.remember({"asked": asked == 0})
	var served: Array = await _cook(story, 2)
	await _serve_first(served)
	counter.point_beside()
	await talk.say(story.guest, story.beside)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[1].node, 1)
	await _wait(1.0)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var done := _start_eating(1.0, true)
	await _wait(2.4)
	await talk.say(story.guest, Story.verdict(opinion, reasons))
	await _react("thomas", story.guest, served[0], Story.verdict(opinion, reasons))
	await talk.say(story.guest, story.memory[asked])
	await _until(done)
	await _goodbye(story)

	scene = "plates"
	counter.see(cooking.camera, "first", 1.6)
	await _wait(1.7)
	await talk.say("", Story.leftovers(reasons))
	counter.see(cooking.camera, "second", 2.0)
	await _wait(2.1)
	# The untouched plate goes to the album: it is the picture of this night.
	await _take_photo()
	for line in story.second:
		await talk.say("", line)
	counter.see(cooking.camera, "guest", 2.2)
	await _close("thomas", story, opinion)


func _emma() -> void:
	var story: Dictionary = Story.EMMA
	var asked := await _arrive("emma", story)
	await talk.say(story.guest, story.answer[asked])
	var served: Array = await _cook(story, 1)
	await _serve_first(served)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var done := _start_eating(0.5, false)
	await _wait(1.6 if "hated" in reasons else 2.6)
	await talk.say(story.guest, Story.emma_says(opinion, reasons, served[0].eggs))
	await _react("emma", story.guest, served[0], Story.emma_says(opinion, reasons, served[0].eggs))
	await _until(done)
	await talk.say(story.guest, story.yawn)

	scene = "sleep"
	cooking.sound.rain(0.5)
	cooking.sound.music("midnight", 0.35)
	await counter.doze()
	await talk.say("", story.sleep)
	var care: int = await talk.choose(story.care)
	Story.remember({"let_sleep": care == 1, "onion": "hated" in reasons})
	if care == 1:
		await talk.dark(1.2)
		await talk.chapter(story.slept, "", 1.4)
		counter.cool(0.1)
		await talk.light(1.4)
		await _wait(0.8)
	cooking.sound.play(Sound.PHONE, -4.0)
	cooking.sound.buzz(300)
	counter.ring()
	await _wait(0.9)
	counter.wake()
	await _wait(0.5)
	for line in story.after_sleep if care == 1 else story.woken:
		await talk.say(story.guest, line)
	await counter.lay_fork()
	await _goodbye(story)

	scene = "plates"
	counter.see(cooking.camera, "first", 1.6)
	await _wait(1.7)
	await _take_photo()
	await talk.say("", Story.half_left(reasons))
	counter.see(cooking.camera, "behind", 1.8)
	await _wait(1.9)
	await talk.say("", story.forgot)
	await _close("emma", story, opinion)


## The nights of the others: the same evening, and in the middle of it something that only this guest does.
func _visit(id: String) -> void:
	var one: Dictionary = Story.night(id)
	var story: Dictionary = one.story
	var memory := Story.memory()
	# The little plane is for the last evening of all.
	var asked := await _arrive(one.look, story, id != "oscar")
	await talk.say(story.guest, story.answer[asked])
	var served: Array = await _cook(story, 1)
	await _serve_first(served)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var thick: Array = served[0].node.get_meta("pieces").map(func(node: Node3D) -> float: return node.get_meta("thick"))
	var keep := _kept(id, served[0].node)
	if id == "oscar":
		counter.stand_outside()
	var done := _start_eating(1.0, false, keep)
	await _wait(2.4)
	var words := ""
	if id == "emma2":
		var again: bool = "hated" in reasons and memory.get("onion", false)
		words = "Опять лук. Ничего. Мои пациенты тоже не с первого раза запоминают." if again else "А я сегодня про лук ни слова не сказала. И его нет." if not "hated" in reasons else Story.emma_says(opinion, reasons, served[0].eggs)
	else:
		words = Story.tastes(id, opinion, reasons, served[0].eggs, thick)
	await talk.say(story.guest, words)
	await _react(Regulars.who(id), story.guest, served[0], words)
	await _until(done)

	scene = "moment"
	var picked := 0
	match id:
		"sofi":
			await talk.say(story.guest, story.wait)
			counter.see(cooking.camera, "first", 1.6)
			await counter.arrange(keep, PLAN.slice(0, PLAN.size() - 1))
			await talk.say(story.guest, story.plan)
			picked = await talk.choose(story.choice)
			await talk.say(story.guest, story.after_choice[picked])
			if picked == 0 and keep.size():
				# She takes a seat at the counter.
				await counter.arrange([keep[-1]], [PLAN[-1]])
		"mei", "aya", "emma2":
			cooking.sound.play(Sound.PHONE, -4.0)
			cooking.sound.buzz(300)
			counter.ring()
			await _wait(0.8)
			await talk.say(story.guest, story.ring)
			picked = await talk.choose(story.choice)
			await talk.say(story.guest, story.after_choice[picked])
			if id == "mei" and picked == 0:
				await talk.say(story.guest, story.big if keep.size() and keep[0].get_meta("thick") > 0.32 else story.small)
		"leo":
			await talk.say(story.guest, story.song)
			# The song is his.
			cooking.sound.music("")
			counter.drum()
			await _wait(3.2)
			picked = await talk.choose(story.choice)
			if picked == 0:
				cooking.sound.rain(0.35)
				cooking.sound.play(Sound.GUITAR, -5.0)
				counter.see(cooking.camera, "street", 3.0)
				await _wait(1.6)
				await talk.say("", story.music)
				await _wait(0.6)
				counter.see(cooking.camera, "guest", 2.4)
				await _wait(1.6)
				cooking.sound.rain(0.8)
			await talk.say(story.guest, story.after_choice[picked])
			cooking.sound.music("midnight", 0.6)
		"nora":
			counter.record(true)
			cooking.sound.rain(1.0)
			await talk.say("", story.record)
			picked = await talk.choose(story.choice)
			await talk.say(story.guest, story.after_choice[picked])
			counter.record(false)
			counter.write_more()
			await talk.say("", story.writes)
		"oscar":
			counter.see(cooking.camera, "outside", 1.8)
			await _wait(1.5)
			await talk.say("", story.outside)
			picked = await talk.choose(story.choice)
			if picked == 0:
				counter.nod()
				await _wait(1.2)
			counter.see(cooking.camera, "guest", 1.6)
			await _wait(1.0)
			await talk.say(story.guest, story.after_choice[picked])
			counter.go_away()
			await talk.say("", story.leaves)
	Story.remember({id: picked})
	if id == "aya":
		var eaten := counter.eaten
		await talk.say(story.guest, Story.counted(eaten, await counter.pack(keep)))
	if id == "sofi":
		counter.see(cooking.camera, "guest", 1.6)
	await counter.lay_fork(id in ["sofi", "nora"])
	if id == "emma2" and "hated" in reasons:
		story = story.duplicate()
		story.bye = [story.onion_bye] + story.bye.slice(1)
	await _goodbye(story)

	scene = "plates"
	counter.see(cooking.camera, "first", 1.6)
	await _wait(1.7)
	await _take_photo()
	var left: Variant = story.get("plates", "")
	if id == "sofi":
		left = left[1 if picked == 0 else 0]
	elif id == "emma2":
		left = left[1 if "hated" in reasons else 0]
	elif id == "oscar" or (id == "leo" and reasons.size()):
		left = Story.leftovers(reasons)
	await talk.say("", left)
	if id == "oscar":
		counter.see(cooking.camera, "window", 2.2)
		await _wait(2.3)
		await talk.say("", story.window)
	elif counter.behind:
		counter.see(cooking.camera, "behind", 1.8)
		await _wait(1.9)
		await talk.say("", story.behind[picked] if story.behind is Array else story.behind)
	await _close(id, story, opinion)


## Sofi's kitchen, seen from above: three pieces are the counter, two the stove, one the cook, and one, if she likes, herself.
const PLAN := [Vector3(-0.50, 0, 0.14), Vector3(0.0, 0, 0.17), Vector3(0.50, 0, 0.14), Vector3(-0.27, 0, -0.66), Vector3(0.27, 0, -0.67), Vector3(0.0, 0, -0.25), Vector3(0.10, 0, 0.63)]


## Pieces that this guest leaves on the plate on purpose.
func _kept(id: String, plate: Node3D) -> Array:
	var good: Array = plate.get_meta("pieces").filter(func(node: Node3D) -> bool: return node.get_meta("why") == "")
	good.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.get_meta("thick") > b.get_meta("thick"))
	match id:
		"sofi":
			# The smallest of every kind, so that they lie apart: the counter is of one kind, the stove of another.
			good.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.get_meta("size") < b.get_meta("size"))
			var kinds := {}
			for node: Node3D in good:
				kinds.get_or_add(node.get_meta("kind"), []).append(node)
			var ways := kinds.values()
			ways.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
			var plan := []
			for i in 3:
				var from: Array = ways[mini(i, ways.size() - 1)] if ways.size() else []
				for node: Node3D in from.filter(func(one: Node3D) -> bool: return not one in plan).slice(0, 3 - i):
					plan.append(node)
			return plan
		"mei":
			# Big ones are no fault for her: that is how they cut at home.
			var red: Array = plate.get_meta("pieces").filter(func(node: Node3D) -> bool: return node.get_meta("kind") == "tomato")
			red.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.get_meta("size") > b.get_meta("size"))
			return red.slice(0, 1)
		"aya":
			return good.slice(0, 1)
	return []


## Thomas for the second time: the cook sits down.
func _thomas_again() -> void:
	var story: Dictionary = Story.THOMAS_AGAIN
	var known: Dictionary = story.duplicate()
	known.hello = story.hello + [story.remembers[0 if Story.memory().get("asked", false) else 1], story.order]
	var asked := await _arrive("thomas", known)
	await talk.say(story.guest, story.answer[asked])
	var served: Array = await _cook(story, 2)
	await _serve_first(served)
	counter.point_beside()
	await talk.say(story.guest, story.beside)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[1].node, 1)
	await _wait(1.0)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var done := _start_eating(1.0, true)
	await _wait(2.4)
	await talk.say(story.guest, Story.verdict(opinion, reasons))
	await _react("thomas", story.guest, served[0], Story.verdict(opinion, reasons))
	await _until(done)

	scene = "moment"
	counter.point_beside()
	await talk.say(story.guest, story.cold)
	var picked: int = await talk.choose(story.choice)
	Story.remember({"sat": picked == 0})
	if picked == 0:
		await talk.dark(1.2)
		counter.empty_second()
		counter.cool(0.1)
		await talk.chapter(story.sat, "", 1.4)
		await talk.light(1.4)
		await _wait(0.6)
	await talk.say(story.guest, story.salted if picked == 0 and "salt" in [served[0].spice, served[1].spice] else story.after_choice[picked])
	await _goodbye(story)

	scene = "plates"
	counter.see(cooking.camera, "first", 1.6)
	await _wait(1.7)
	await talk.say("", Story.leftovers(reasons))
	counter.see(cooking.camera, "second", 2.0)
	await _wait(2.1)
	await _take_photo()
	await talk.say("", story.second[picked])
	counter.see(cooking.camera, "guest", 2.2)
	await _close("thomas2", story, opinion)


## After the first nights: the guest comes back for the same dish, remembers the last one, and the story goes on
## when there is something to tell. Otherwise it is an evening like any other.
func _return(guest: String) -> void:
	var one: Dictionary = Regulars.ALL[guest]
	var known := Regulars.record(guest)
	var chapter: Dictionary = Regulars.LATER[guest][known.chapter] if Progress.next(guest).kind == "chapter" else {}
	var first: Dictionary = Story.night(guest).story
	var visits := int(known.visits)
	var found: bool = known.found
	var story := {"title": one.name, "guest": one.name, "dish": one.dish, "slip": "как обычно", "end": "Погасить неон"}
	for key in ["on", "hates"]:
		if first.has(key):
			story[key] = first[key]
	story.when = chapter.get("when", Regulars.LATE[visits % Regulars.LATE.size()])
	story.hello = [Regulars.recall(guest)] + chapter.get("hello", one.casual[visits % one.casual.size()])
	story.ask = chapter.get("ask", ["Как обычно?", "Хотите чего-то нового?"])
	story.bye = chapter.get("bye", [Regulars.LEAVE[guest][0]])
	story.after = chapter.get("after", Regulars.LEAVE[guest][1])
	var look: String = chapter.get("look", one.look)
	var asked := await _arrive(look, story, chapter.has("final"))
	var clue := ""
	if chapter.is_empty():
		clue = Regulars.clue(guest)
		await talk.say(one.name, clue if clue else ["С тем самым. Вы знаете.", "Лучше уже не найдёте. Но я попробую."][asked])
	else:
		await talk.say(one.name, chapter.answer[asked])
	var portions: int = chapter.get("portions", 1)
	var served: Array = await _cook(story, portions)
	await _serve_first(served)
	if portions > 1:
		cooking.sound.play(Sound.PLATE, -5.0)
		counter.serve(served[1].node, 1)
		await _wait(1.0)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var good: Array = served[0].node.get_meta("pieces").filter(func(node: Node3D) -> bool: return node.get_meta("why") == "")
	var keep := good.slice(0, 1) if guest == "aya" else []
	var done := _start_eating(1.0, portions > 1, keep)
	await _wait(2.2)
	var words := Regulars.compare(guest, known.last, served[0].taste)
	if "hated" in reasons:
		words = "Лук. Мы же с вами это уже обсуждали."
	elif words == "":
		words = opinion.words
	await talk.say(one.name, words)
	await _react(guest, one.name, served[0], words, clue == "", true)
	await _until(done)

	scene = "moment"
	if chapter.has("mid"):
		await talk.say(one.name, chapter.mid)
	if chapter.has("clara"):
		cooking.sound.play(Sound.BELL, -4.0)
		for line in chapter.clara:
			await talk.say("", line)
		await talk.dark(1.2)
		counter.empty_second()
		counter.cool(0.1)
		await talk.chapter(chapter.sat, "", 1.4)
		await talk.light(1.4)
	if guest == "aya":
		var eaten := counter.eaten
		await talk.say(one.name, Story.counted(eaten, await counter.pack(keep)))
	if guest == "nora" and chapter.has("final"):
		await counter.write_more()
		await counter.lay_fork(true)
	elif portions == 1:
		await counter.lay_fork()
	if not found and Regulars.record(guest).found:
		await talk.say("", Words.of("Запомнить: %s.") % Words.low(Regulars.spice(Regulars.secret(guest)).name))
	await _goodbye(story)

	scene = "plates"
	counter.see(cooking.camera, "second" if portions > 1 else "first", 1.8)
	await _wait(1.9)
	await _take_photo()
	await talk.say("", "Всё, кроме лука. Лук отдельно, на краю." if "hated" in reasons else Story.leftovers(reasons) if guest != "aya" else "Остался один. Последний всегда повару.")
	if chapter.has("gift"):
		if counter.behind and counter.behind.visible:
			counter.see(cooking.camera, "behind", 1.8)
			await _wait(1.9)
		await talk.say("", chapter.gift)
	if chapter.size():
		Regulars.keep(guest, {"chapter": int(known.chapter) + 1})
	await _close("", story, opinion)


## What they say to the cook's own idea, or a hint when there was none. In their first nights the guests have something else
## on their mind, so the very taste only gets a word there; later it opens a memory (`whole`).
func _react(guest: String, called: String, plate: Dictionary, words: String, hint := true, whole := false) -> void:
	var one: Dictionary = Regulars.ALL[guest]
	var silent: bool = called != one.name
	var say := func(line: String) -> void: await talk.say(called, Words.put("«%s»", line) if silent else line)
	var known := Regulars.record(guest)
	if plate.spice == "":
		var clue := Regulars.clue(guest) if hint else ""
		Regulars.tasted(guest, plate.taste, "", words)
		if clue != "":
			await say.call(clue)
		return
	var grade := Regulars.tasted(guest, plate.taste, plate.spice, Regulars.taste(guest, plate.spice)[1])
	var line: String = Regulars.taste(guest, plate.spice)[1]
	if grade < 0 and known.tried.has(plate.spice):
		line = Words.of("Вы настойчивы. ") + Words.of(line)
	if grade == 2 and whole and not known.found:
		Regulars.keep(guest, {"found": true})
		cooking.sound.play(Sound.PRAISE, -12.0)
		for part in one.found:
			await say.call(part)
		return
	await say.call(line)


# --- What every night has -----------------------------------------------------------------------

## The dark, the head of the chapter, the bell on the door, the first words. `leaves`: something is left behind that night. Returns the chosen answer.
func _arrive(who: String, story: Dictionary, leaves := true) -> int:
	await talk.dark()
	_move(true)
	counter.invite(who, leaves)
	counter.clear()
	counter.see(cooking.camera, "empty")
	cooking.sound.rain(1.0)
	# First only the rain.
	cooking.sound.music("")
	scene = "hello"
	await talk.chapter(story.title, story.when)
	counter.see(cooking.camera, "guest", 6.5)
	await talk.light(1.2)
	await counter.pass_by(2.3)
	cooking.sound.play(Sound.BELL, -4.0)
	await _wait(0.35)
	cooking.sound.music("midnight", 0.8)
	await counter.come()
	if story.has("opens"):
		await talk.say("", story.opens)
	for line in story.hello:
		await talk.say(story.guest, line)
	return await talk.choose(story.ask)


func _cook(story: Dictionary, portions: int) -> Array:
	await talk.dark()
	_move(false)
	cooking.sound.rain(0.30)
	scene = "cook"
	cooking.start_order(story.dish, {"guest": story.guest, "wish": "any", "slip": story.slip, "hates": story.get("hates", []), "choosy": story.has("hates")}.merged({"on": story.on} if story.has("on") else {}), portions)
	cooking.sound.music("midnight", 0.55)
	await talk.light()
	return await cooking.plated


func _serve_first(served: Array) -> void:
	scene = "serve"
	await talk.dark()
	_move(true)
	cooking.sound.rain(0.8)
	cooking.sound.music("midnight", 0.8)
	counter.sit()
	counter.see(cooking.camera, "guest")
	await talk.light(0.7)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[0].node, 0)
	await _wait(1.1)


## Eating goes on while they talk. The answer is a list with one value: whether it is over.
func _start_eating(appetite: float, to_the_end: bool, keep: Array = []) -> Array:
	var done := [false]
	var eating := func() -> void:
		await counter.eat(appetite, keep)
		if to_the_end:
			await counter.lay_fork()
		counter.bitten.disconnect(_clink)
		done[0] = true
	counter.bitten.connect(_clink)
	eating.call()
	return done


func _until(done: Array) -> void:
	while not done[0]:
		await get_tree().process_frame


func _goodbye(story: Dictionary) -> void:
	scene = "bye"
	for line in story.bye:
		await talk.say(story.guest, line)
	await counter.leave()
	cooking.sound.play(Sound.BELL, -6.0)
	counter.cool(3.0)
	await _wait(0.8)


func _close(who: String, story: Dictionary, opinion: Dictionary) -> void:
	await talk.choose([story.end])
	Book.add(_photo, opinion.stars, Recipes.find(story.dish).name)
	Progress.earn(Progress.tips(opinion.stars, Recipes.find(story.dish), true))
	var seen := Story.seen()
	if who != "" and not who in seen:
		seen.append(who)
	Story.remember({"seen": seen})
	cooking.sound.rain(0.0)
	cooking.sound.music("")
	await talk.dark(1.0)
	await talk.chapter("Тихая улица", story.after, 2.2)
	_move(false)
	counter.clear()
	cooking.restart()


func _clink() -> void:
	if counter.who != "aya":
		cooking.sound.play(Sound.FORK, -14.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Between the stove and the counter. The light of the kitchen would be too bright for a night at the window.
func _move(to_counter: bool) -> void:
	counter.visible = to_counter
	kitchen.dim(to_counter)


func _take_photo() -> void:
	# In checks without a screen nothing is ever drawn, and the wait would have no end.
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var photo := get_viewport().get_texture().get_image()
	if photo:
		var side := mini(photo.get_width(), photo.get_height())
		photo = photo.get_region(Rect2i((photo.get_width() - side) / 2, 0, side, side))
		photo.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	_photo = photo
