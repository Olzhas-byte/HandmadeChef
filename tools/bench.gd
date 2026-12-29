extends SceneTree
## How long the phone would think about the knife: godot --headless --path . --script res://tools/bench.gd
## A frame on the phone has 16 ms for everything, and its processor is about as fast as this one or slower.


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	load("res://game/progress.gd").pretend = 10
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	for kind in ["carrot", "tomato"]:
		cooking.start_free(kind)
		await create_timer(1.3).timeout
		var times := []
		for x in range(0, 24):
			_time(times, cooking, Vector3(1.15 - x * 0.1, 0.5, 1.5), Vector3(1.15 - x * 0.1, 0.5, -0.6))
		_tell(kind + ", slices", times)
		await create_timer(0.6).timeout
		times = []
		for z in 5:
			_time(times, cooking, Vector3(2.4, 0.5, 0.2 + z * 0.13), Vector3(-2.4, 0.5, 0.2 + z * 0.13))
		_tell(kind + ", along", times)
		await create_timer(0.8).timeout
		# A finger that moves over a full board without cutting anything.
		times = []
		for i in 40:
			var from := Vector2(300 + i * 10, 640)
			var began := Time.get_ticks_usec()
			cooking._started.clear()
			cooking._fresh.clear()
			cooking._scan(from, from + Vector2(10, 0))
			times.append(Time.get_ticks_usec() - began)
		_tell(kind + ", a move of the finger over %d pieces" % cooking.pieces.size(), times)
		await _frames(kind + ", a frame with %d pieces on the board" % cooking.pieces.size())
	cooking.restart()
	cooking.start("borscht")
	for kind in cooking.recipe.order:
		for x in 24:
			_time([], cooking, Vector3(1.15 - x * 0.1, 0.5, 1.5), Vector3(1.15 - x * 0.1, 0.5, -0.6))
		for z in 3:
			_time([], cooking, Vector3(2.4, 0.5, 0.2 + z * 0.2), Vector3(-2.4, 0.5, 0.2 + z * 0.2))
		cooking.send_to_pot()
		while cooking.phase == cooking.Phase.DROP:
			await process_frame
	await _frames("borscht, a frame with %d pieces in the pot" % cooking.in_pot.size())
	quit()


## Everything but drawing.
func _frames(what: String) -> void:
	var times := []
	for i in 60:
		var began := Time.get_ticks_usec()
		await process_frame
		times.append(Time.get_ticks_usec() - began)
	_tell(what, times)


func _time(times: Array, cooking: Node3D, from: Vector3, to: Vector3) -> void:
	for piece in cooking.pieces.duplicate():
		if not cooking.pieces.has(piece):
			continue
		var began := Time.get_ticks_usec()
		if cooking.cut(piece, from, to):
			times.append(Time.get_ticks_usec() - began)


func _tell(what: String, times: Array) -> void:
	if times.is_empty():
		return
	times.sort()
	var sum := 0.0
	for one in times:
		sum += one
	print("%-52s %3d times, usual %6.2f ms, worst %6.2f ms" % [what, times.size(), sum / times.size() / 1000.0, times[-1] / 1000.0])
