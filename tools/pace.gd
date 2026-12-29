extends SceneTree
## How much of a frame the game's own work takes with a full pot:
##   godot --headless --fixed-fps 60 --path . --script res://tools/pace.gd
## Drawing is not measured: that needs a real phone.


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	load("res://game/progress.gd").pretend = 10
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	var started := Time.get_ticks_usec()
	cooking.start("borscht")
	for kind in cooking.recipe.order:
		if cooking.held == null:
			cooking._lay(kind)
		for x in [0.9, 0.6, 0.45, 0.3, 0.15, 0.0, -0.15, -0.3]:
			for piece in cooking.pieces.duplicate():
				cooking.cut(piece, Vector3(x, 0.4, 1.5), Vector3(x, 0.4, -0.6))
		for z in [0.3, 0.55]:
			for piece in cooking.pieces.duplicate():
				if cooking.pieces.has(piece):
					cooking.cut(piece, Vector3(2.0, 0.4, z), Vector3(-2.0, 0.4, z))
		var many: int = cooking.pieces.size()
		var spent := (Time.get_ticks_usec() - started) / 1000.0
		cooking.phase = cooking.Phase.CUT
		cooking.send_to_pot()
		print("%s: %d pieces, %.1f ms per cut" % [kind, many, spent / maxf(many - 1, 1)])
		for i in 420:
			await physics_frame
			if cooking.phase != cooking.Phase.DROP:
				break
		started = Time.get_ticks_usec()
	print("%d pieces in the pot" % cooking.in_pot.size())
	started = Time.get_ticks_usec()
	for i in 20:
		for piece in cooking.in_pot:
			piece._physics_process(1.0 / 60)
	print("floating: %.2f ms per step" % ((Time.get_ticks_usec() - started) / 20000.0))
	started = Time.get_ticks_usec()
	for i in 20:
		cooking._process(1.0 / 60)
	print("cooking: %.2f ms per frame" % ((Time.get_ticks_usec() - started) / 20000.0))
	started = Time.get_ticks_usec()
	for i in 200:
		await physics_frame
	print("everything: %.2f ms per frame" % ((Time.get_ticks_usec() - started) / 200000.0))
	quit()
