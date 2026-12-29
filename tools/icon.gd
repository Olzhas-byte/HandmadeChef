extends SceneTree
## Draws the App Store icon from the game itself: the red pot full of vegetables that were really cut.
## xvfb-run -a godot --path . --fixed-fps 60 --audio-driver Dummy --rendering-driver opengl3 --resolution 1024x1024 --script res://tools/icon.gd

const CUTS := {
	"carrot": [[Vector3(1, 0, 0), 2.24], [Vector3(1, 0, 0), 2.04], [Vector3(1, 0, 0), 1.84], [Vector3(1, 0, 0.2), 1.62], [Vector3(1, 0, 0), 1.40], [Vector3(1, 0, 0), 1.18], [Vector3(1, 0, 0), 0.96], [Vector3(1, 0, 0), 0.74], [Vector3(1, 0, 0), 0.52], [Vector3(1, 0, 0), 0.28]],
	"potato": [[Vector3(1, 0, 0), 1.3], [Vector3(1, 0, 0), 1.0], [Vector3(1, 0, 0), 0.7], [Vector3(1, 0, 0), 0.4], [Vector3(0, 0, 1), 0.0]],
	"beet": [[Vector3(1, 0, 0), 1.0], [Vector3(1, 0, 0), 0.74], [Vector3(1, 0, 0), 0.48], [Vector3(1, 0, 0), 0.22], [Vector3(0, 0, 1), 0.0]],
	"cabbage": [[Vector3(1, 0, 0), 0.86], [Vector3(1, 0, 0), 0.60], [Vector3(1, 0, 0), 0.34], [Vector3(0, 0, 1), 0.0]],
}


func _initialize() -> void:
	# In Russian unless another language is asked for, whatever this computer speaks.
	load("res://game/words.gd").speak(OS.get_environment("SPEAK") if OS.has_environment("SPEAK") else "ru")
	load("res://game/progress.gd").pretend = 10
	var kitchen: Node = load("res://game/kitchen.tscn").instantiate()
	RenderingServer.render_loop_enabled = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.add_child(kitchen)
	await process_frame
	var cooking: Node3D = kitchen.cooking
	cooking.start("borscht")
	cooking.ui.visible = false
	cooking._clear()
	cooking._random.seed = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args() else 5
	for kind: String in CUTS:
		var solids := [cooking.Produce.whole(kind)]
		for knife in CUTS[kind]:
			var next := []
			for solid in solids:
				var way: Vector3 = knife[0].normalized()
				for part in solid.split(Plane(way, Vector3(knife[1], 0, 0) if way.x > 0 else Vector3.ZERO)):
					if not part.is_empty() and part.volume() > 0.001:
						next.append(part)
			solids = next
		for solid in solids:
			cooking._piece(kind, solid, Transform3D(Basis.IDENTITY, Vector3(-0.6, 1.0, 0.4)))
	cooking.send_to_pot()
	await create_timer(4.5).timeout
	if cooking._camera_tween:
		cooking._camera_tween.kill()
	cooking.hands.visible = false
	for piece in cooking.pieces + ([cooking.held] if cooking.held else []):
		piece.visible = false
	cooking.camera.look_at_from_position(Vector3(0.75, 4.1, 0.75), Vector3(0.75, 0.93, -1.86))
	cooking.camera.fov = 34.0
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	print(picture.get_size())
	picture.save_png(OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "ios/icon-1024.png")
	quit()
