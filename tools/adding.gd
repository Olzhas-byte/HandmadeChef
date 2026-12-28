extends RefCounted
## Pours and throws in what a dish needs besides the cut pieces, with a pretend finger. For the checks.


static func finger(tree: SceneTree, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	tree.root.push_input(event, true)


static func flick(tree: SceneTree, at: Vector2) -> void:
	finger(tree, at, true)
	for i in range(1, 7):
		var event := InputEventScreenDrag.new()
		event.position = at + Vector2(0, -25.0 * i)
		tree.root.push_input(event, true)
	finger(tree, at + Vector2(0, -150), false)


static func all(cooking: Node3D, tree: SceneTree) -> void:
	var middle := Vector3(0.75, cooking._level(), -1.95)
	var at: Vector2 = cooking.camera.unproject_position(middle)
	cooking.fire = 0.75
	match cooking.recipe.adds:
		"beaten":
			for i in 4:
				at = cooking.camera.unproject_position(middle + Vector3(0.2 * (i - 1), 0, 0))
				finger(tree, at, true)
				finger(tree, at, false)
				await tree.create_timer(0.7).timeout
			while cooking.in_pot.any(func(piece: Node) -> bool: return piece.kind == "omelet" and piece.done < 0.4):
				await tree.process_frame
		"noodles":
			for i in 2:
				finger(tree, at, true)
				finger(tree, at, false)
				await tree.create_timer(0.6).timeout
		"batter":
			for i in 3:
				finger(tree, at, true)
				await tree.create_timer(1.6).timeout
				finger(tree, at, false)
				var cake: Node3D = cooking.stove.pancake
				for side in 2:
					while cake.sides[cake.low] < 1.0:
						await tree.process_frame
					flick(tree, at)
					await tree.create_timer(1.0).timeout
