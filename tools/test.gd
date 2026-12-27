extends SceneTree
## Quick checks without a window: godot --headless --path . --script res://tools/test.gd

const Shapes := preload("res://game/shapes.gd")

var failures := 0


func _initialize() -> void:
	var paint := Shapes.paint(Color.WHITE)
	var box: AABB = Shapes.rounded_box(Vector3(2, 1, 3), 0.2, paint).mesh.get_aabb()
	expect(box.size.is_equal_approx(Vector3(2, 1, 3)), "rounded box keeps its size, got %s" % box.size)

	expect(faces_outwards(Shapes.rounded_box(Vector3(2, 1, 3), 0.2, paint).mesh), "rounded box faces outwards")
	var barrel := PackedVector2Array([Vector2(0, -1), Vector2(1, -0.5), Vector2(1, 0.5), Vector2(0, 1)])
	expect(faces_outwards(Shapes.lathe(barrel, paint).mesh), "lathe faces outwards")

	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	root.add_child(kitchen)
	await process_frame
	expect(kitchen.get_child_count() > 40, "the kitchen is built")
	expect(root.get_camera_3d() != null, "the cook can see")
	kitchen.free()

	print("FAILED: %d" % failures if failures else "All checks passed")
	quit(1 if failures else 0)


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


func expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1
