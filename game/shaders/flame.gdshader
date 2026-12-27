shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float power = 0.6;
varying float seed;

void vertex() {
	seed = MODEL_MATRIX[3].x * 7.0 + MODEL_MATRIX[3].z * 11.0;
	float flicker = 0.85 + 0.15 * sin(TIME * 17.0 + seed * 3.0) * sin(TIME * 11.0 + seed);
	VERTEX.y *= flicker * (0.35 + power * 0.9);
}

void fragment() {
	float up = 1.0 - UV.y;
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	vec3 colour = mix(vec3(0.10, 0.30, 1.0), vec3(0.25, 0.55, 1.0), up);
	ALBEDO = colour * (0.5 + edge * 1.6) * smoothstep(1.0, 0.25, up) * 1.3;
}
