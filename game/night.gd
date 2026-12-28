extends Node
## One night at the counter, from the bell on the door to the two plates that are left.
## The cooking in the middle is the same as always, see cooking.gd.

signal over

const Counter := preload("res://game/counter.gd")
const Talk := preload("res://game/talk.gd")
const Story := preload("res://game/story.gd")
const Recipes := preload("res://game/recipes.gd")
const Book := preload("res://game/book.gd")
const Sound := preload("res://game/sound.gd")
const Progress := preload("res://game/progress.gd")

## The counter stands far behind the cook, so neither place is ever seen from the other.
const AWAY := Vector3(0, 0, 60)

var cooking: Node3D
var kitchen: Node3D
var counter := Counter.new()
var talk := Talk.new()
var running := false
## Where the night is now: "", "hello", "cook", "serve", "eat", "sleep", "bye", "plates".
var scene := ""
var _photo: Image


func _ready() -> void:
	counter.position = AWAY
	counter.visible = false
	kitchen.add_child.call_deferred(counter)
	talk.sound = cooking.sound
	add_child(talk)


## Without a name the player chooses whose night it is.
func begin(who := "") -> void:
	if running:
		return
	running = true
	cooking.leave_kitchen()
	if who == "":
		var nights := Progress.nights(Story.seen())
		var names := nights.map(func(one: String) -> String: return {"emma": "Эмма, врач", "thomas": "Томас, постоянный гость"}[one])
		var which: int = await talk.choose(names + ["Назад"])
		if which >= nights.size():
			running = false
			cooking.restart()
			over.emit()
			return
		who = nights[which]
	if who == "emma":
		await _emma()
	else:
		await _thomas()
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
	await _wait(1.0)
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
	await _until(done)
	await talk.say(story.guest, story.yawn)

	scene = "sleep"
	cooking.sound.rain(0.5)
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
	counter.see(cooking.camera, "badge", 1.8)
	await _wait(1.9)
	await talk.say("", story.forgot)
	await _close("emma", story, opinion)


# --- What every night has -----------------------------------------------------------------------

## The dark, the head of the chapter, the bell on the door, the first words. Returns the chosen answer.
func _arrive(who: String, story: Dictionary) -> int:
	await talk.dark()
	_move(true)
	counter.invite(who)
	counter.clear()
	counter.see(cooking.camera, "empty")
	cooking.sound.rain(1.0)
	scene = "hello"
	await talk.chapter(story.title, story.when)
	counter.see(cooking.camera, "guest", 6.5)
	await talk.light(1.2)
	await counter.pass_by(2.3)
	cooking.sound.play(Sound.BELL, -4.0)
	await _wait(0.35)
	await counter.come()
	for line in story.hello:
		await talk.say(story.guest, line)
	return await talk.choose(story.ask)


func _cook(story: Dictionary, portions: int) -> Array:
	await talk.dark()
	_move(false)
	cooking.sound.rain(0.30)
	scene = "cook"
	cooking.start_order(story.dish, {"guest": story.guest, "wish": "any", "slip": story.slip, "hates": story.get("hates", []), "choosy": story.has("hates")}, portions)
	await talk.light()
	return await cooking.plated


func _serve_first(served: Array) -> void:
	scene = "serve"
	await talk.dark()
	_move(true)
	cooking.sound.rain(0.8)
	counter.sit()
	counter.see(cooking.camera, "guest")
	await talk.light(0.7)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[0].node, 0)
	await _wait(1.1)


## Eating goes on while they talk. The answer is a list with one value: whether it is over.
func _start_eating(appetite: float, to_the_end: bool) -> Array:
	var done := [false]
	var eating := func() -> void:
		await counter.eat(appetite)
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
	if not who in seen:
		seen.append(who)
	Story.remember({"seen": seen})
	cooking.sound.rain(0.0)
	await talk.dark(1.0)
	await talk.chapter("Тихая улица", story.after, 2.2)
	_move(false)
	counter.clear()
	cooking.restart()


func _clink() -> void:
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
