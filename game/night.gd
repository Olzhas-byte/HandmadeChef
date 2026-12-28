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

## The counter stands far behind the cook, so neither place is ever seen from the other.
const AWAY := Vector3(0, 0, 60)

var cooking: Node3D
var kitchen: Node3D
var counter := Counter.new()
var talk := Talk.new()
var running := false
## Where the night is now: "", "hello", "cook", "serve", "eat", "bye", "plates".
var scene := ""
var _photo: Image


func _ready() -> void:
	counter.position = AWAY
	counter.visible = false
	kitchen.add_child.call_deferred(counter)
	talk.sound = cooking.sound
	add_child(talk)


func begin() -> void:
	if running:
		return
	running = true
	var story: Dictionary = Story.THOMAS
	cooking.leave_kitchen()
	await talk.dark()
	_move(true)
	counter.clear()
	counter.see(cooking.camera, "empty")
	cooking.sound.rain(1.0)
	scene = "hello"
	await talk.chapter(story.title, story.when)
	counter.see(cooking.camera, "guest", 6.5)
	await talk.light(1.2)
	await _wait(0.5)
	cooking.sound.play(Sound.BELL, -4.0)
	await counter.come()
	for line in story.hello:
		await talk.say(story.guest, line)
	var asked: int = await talk.choose(story.ask)
	if asked == 0:
		counter.flinch()
	await talk.say(story.guest, story.answer[asked])
	Story.remember({"asked": asked == 0})

	await talk.dark()
	_move(false)
	cooking.sound.rain(0.30)
	scene = "cook"
	cooking.start_order(story.dish, {"guest": story.guest, "wish": "any", "slip": story.slip}, 2)
	await talk.light()
	var served: Array = await cooking.plated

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
	counter.point_beside()
	await talk.say(story.guest, story.beside)
	cooking.sound.play(Sound.PLATE, -5.0)
	counter.serve(served[1].node, 1)
	await _wait(1.0)

	scene = "eat"
	var opinion: Dictionary = served[0].opinion
	var reasons: Array = served[0].reasons
	var done := [false]
	var eating := func() -> void:
		await counter.eat()
		done[0] = true
	counter.bitten.connect(_clink)
	eating.call()
	await _wait(2.4)
	await talk.say(story.guest, Story.verdict(opinion, reasons))
	await _wait(1.0)
	await talk.say(story.guest, story.memory[asked])
	while not done[0]:
		await get_tree().process_frame
	counter.bitten.disconnect(_clink)

	scene = "bye"
	for line in story.bye:
		await talk.say(story.guest, line)
	await counter.leave()
	cooking.sound.play(Sound.BELL, -6.0)
	counter.cool(3.0)
	await _wait(0.8)

	scene = "plates"
	counter.see(cooking.camera, "first", 1.6)
	await _wait(1.7)
	await talk.say("", Story.leftovers(reasons))
	counter.see(cooking.camera, "second", 2.0)
	await _wait(2.1)
	await _take_photo()
	for line in story.second:
		await talk.say("", line)
	counter.see(cooking.camera, "guest", 2.2)
	await talk.choose([story.end])
	Book.add(_photo, opinion.stars, Recipes.find(story.dish).name)
	Story.remember({"nights": 1})
	cooking.sound.rain(0.0)
	await talk.dark(1.0)
	await talk.chapter("Конец первой ночи", story.after, 2.2)
	_move(false)
	counter.clear()
	cooking.restart()
	scene = ""
	running = false
	await talk.light()
	over.emit()


func _clink() -> void:
	cooking.sound.play(Sound.FORK, -14.0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## Between the stove and the counter. The light of the kitchen would be too bright for a night at the window.
func _move(to_counter: bool) -> void:
	counter.visible = to_counter
	kitchen.dim(to_counter)


## The untouched plate goes to the album: it is the picture of this night.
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
