extends SceneTree
## Draws a scene and saves it as a picture. Run it through scripts/shot.sh.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var target: String = args[0] if args.size() > 0 else "build/shot.png"
	var scene: String = args[1] if args.size() > 1 else "res://game/kitchen.tscn"
	root.add_child(load(scene).instantiate())
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(target)
	print("Saved %s" % target if result == OK else "Could not save %s" % target)
	quit(0 if result == OK else 1)
