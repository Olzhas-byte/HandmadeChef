extends SceneTree
## Turns build/hands.json (see tools/pose_hands.py) into meshes for the game:
##   godot --headless --path . --script res://tools/save_hands.gd


func _initialize() -> void:
	var both: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build/hands.json"))
	for side in both:
		var from: Dictionary = both[side]
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _threes(from.points)
		arrays[Mesh.ARRAY_NORMAL] = _threes(from.normals)
		var colours := PackedColorArray()
		var folds := PackedVector2Array()
		var nails := PackedVector2Array()
		for i in from.points.size() / 3:
			# Alpha says whether this is the back of the finger, where the nail is.
			colours.append(Color(from.colours[i * 3], from.colours[i * 3 + 1], from.colours[i * 3 + 2], from.nails[i * 3 + 2]))
			folds.append(Vector2(from.folds[i * 2], from.folds[i * 2 + 1]))
			nails.append(Vector2(from.nails[i * 3], from.nails[i * 3 + 1]))
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_TEX_UV] = folds
		arrays[Mesh.ARRAY_TEX_UV2] = nails
		var index := PackedInt32Array()
		# Godot draws the side whose corners go clockwise.
		for i in range(0, from.triangles.size(), 3):
			index.append_array([int(from.triangles[i]), int(from.triangles[i + 2]), int(from.triangles[i + 1])])
		arrays[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var path := "res://game/models/%s_hand.res" % side
		print(path, " ", index.size() / 3, " triangles, ", error_string(ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)))
	quit()


func _threes(from: Array) -> PackedVector3Array:
	var to := PackedVector3Array()
	for i in range(0, from.size(), 3):
		to.append(Vector3(from[i], from[i + 1], from[i + 2]))
	return to
