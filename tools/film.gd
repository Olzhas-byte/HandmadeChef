extends SceneTree
## Plays real cuts on the free board for a tall 9:16 film, see scripts/film.sh. Nothing is faked: the same finger,
## the same knife and sounds as in the game, only the camera stands closer and the buttons are away.

var cooking: Node3D


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	load("res://game/progress.gd").pretend = 10
	var kind := OS.get_cmdline_user_args()[0]
	seed(5)
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	cooking = kitchen.cooking
	cooking.start_free(kind)
	cooking.ui.visible = false
	cooking._guide.material_override.set_shader_parameter("tone", Color(1, 1, 1, 0))
	cooking._camera_tween.kill()
	var middle := 0.32 if cooking.Produce.LENGTH[kind] < 2.0 else 0.42
	cooking.camera.fov = 52.0
	cooking.camera.look_at_from_position(Vector3(middle + 0.10, 3.95, 3.15), Vector3(middle + 0.05, 0.10, 0.42))
	cooking._suggest()
	for i in 20:
		await process_frame
	var length: float = cooking.Produce.LENGTH[kind]
	var count := 9 if length > 2.0 else 7
	var ends: Vector2 = cooking._reach(cooking.held)
	for i in count:
		var x := ends.y - (ends.y - ends.x) * (0.05 + 0.80 * (i + 0.6) / count)
		# Slowly at first, to see how it gives in; then faster and faster.
		await _cut(Vector2(x, 1.0), Vector2(x, -1.0), [34, 26, 18, 14, 12, 10, 10, 10, 10][i])
	for i in 26:
		await process_frame
	quit()


## `frames` for the whole way; the knife rests a moment above before it goes on.
func _cut(from: Vector2, to: Vector2, frames: int) -> void:
	var half: float = cooking.Produce.widest(cooking.held.kind)
	var height: float = 0.22 + half
	var a: Vector2 = cooking.camera.unproject_position(Vector3(from.x, height, 0.42 + from.y * (half + 0.16)))
	var b: Vector2 = cooking.camera.unproject_position(Vector3(to.x, height, 0.42 + to.y * (half + 0.16)))
	_touch(a, true)
	for i in range(1, frames + 1):
		var event := InputEventScreenDrag.new()
		event.position = a.lerp(b, smoothstep(0.0, 1.0, float(i) / frames))
		root.push_input(event, true)
		await process_frame
	_touch(b, false)
	# Keep the knife near for the next one.
	cooking.hands.right_goal = Vector3(from.x + 0.55, 1.35, 1.9)
	for i in clampi(frames / 2, 5, 12):
		await process_frame


func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	root.push_input(event, true)
