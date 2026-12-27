extends MeshInstance3D
## A thin flat line through points in the air. Its width lies across the view from above.

func _init(tone := Color(1, 1, 1, 0.6), dash := 0.0) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://game/shaders/line.gdshader")
	material.set_shader_parameter("tone", tone)
	material.set_shader_parameter("dash", dash)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ImmediateMesh.new()


func through(points: PackedVector3Array, width: float) -> void:
	var line: ImmediateMesh = mesh
	line.clear_surfaces()
	if points.size() < 2:
		return
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var along := 0.0
	for i in points.size():
		var way := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		way.y = 0.0
		if way.length_squared() < 1e-8:
			way = Vector3.BACK
		var side := way.normalized().cross(Vector3.UP) * width / 2.0
		if i > 0:
			along += points[i].distance_to(points[i - 1])
		line.surface_set_uv(Vector2(0, along))
		line.surface_add_vertex(points[i] - side)
		line.surface_set_uv(Vector2(1, along))
		line.surface_add_vertex(points[i] + side)
	line.surface_end()
