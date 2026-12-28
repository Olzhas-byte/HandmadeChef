shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, diffuse_lambert_wrap;
// Juice on the board: a thin glossy patch with an uneven edge. Its colour comes with the instance,
// the first number of the custom data makes every patch different.
varying flat float seed;

void vertex() { seed = INSTANCE_CUSTOM.x; }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float angle = atan(p.y, p.x);
	float edge = 0.74 + 0.12 * sin(angle * 2.0 + seed) + 0.08 * sin(angle * 3.0 + seed * 2.7) + 0.03 * sin(angle * 5.0 + seed * 5.1);
	float r = length(p) / edge;
	float body = smoothstep(1.0, 0.86, r);
	float rim = smoothstep(0.72, 0.94, r) * body;
	ALBEDO = COLOR.rgb * (1.0 - rim * 0.30);
	ALPHA = clamp(COLOR.a * body * (0.80 + rim * 0.35), 0.0, 1.0);
	// The edge of a puddle is round and catches the light.
	vec3 out_way = (VIEW_MATRIX * MODEL_MATRIX * vec4(p.x, 0.0, p.y, 0.0)).xyz;
	NORMAL = normalize(NORMAL + normalize(out_way + vec3(1e-4)) * rim * 0.45);
	ROUGHNESS = 0.16;
	SPECULAR = 0.28;
}
