shader_type spatial;
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, cull_disabled, fog_disabled;
// A thin ink line round everything. On a flat face 1/distance changes evenly across the screen,
// so whatever breaks that evenness is an edge: an outline or a fold.
uniform sampler2D depth_picture : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tone : source_color = vec3(0.22, 0.09, 0.09);
uniform float width = 1.0; // in pixels of a picture 780 high

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float near_at(vec2 uv, mat4 back) {
	vec4 p = back * vec4(uv * 2.0 - 1.0, texture(depth_picture, uv).r * 2.0 - 1.0, 1.0);
	return -p.w / p.z;
}

float edge_at(vec2 uv, vec2 e, mat4 back) {
	float middle = near_at(uv, back);
	float a = near_at(uv + vec2(e.x, 0.0), back) + near_at(uv - vec2(e.x, 0.0), back) - 2.0 * middle;
	float b = near_at(uv + vec2(0.0, e.y), back) + near_at(uv - vec2(0.0, e.y), back) - 2.0 * middle;
	float c = near_at(uv + e, back) + near_at(uv - e, back) - 2.0 * middle;
	float d = near_at(uv + vec2(e.x, -e.y), back) + near_at(uv - vec2(e.x, -e.y), back) - 2.0 * middle;
	// Only the farther side is inked, so lines stay thin; far away they fade.
	float jump = max(max(a, b), max(c, d)) / middle;
	return smoothstep(0.010, 0.024, jump) * smoothstep(0.045, 0.09, middle);
}

void fragment() {
	vec2 e = width * VIEWPORT_SIZE.y / 780.0 / VIEWPORT_SIZE;
	float line = edge_at(SCREEN_UV, e, INV_PROJECTION_MATRIX) * 0.4;
	line += (edge_at(SCREEN_UV + e * vec2(0.4, 0.2), e, INV_PROJECTION_MATRIX) + edge_at(SCREEN_UV - e * vec2(0.4, 0.2), e, INV_PROJECTION_MATRIX)) * 0.3;
	ALBEDO = tone;
	ALPHA = line * 0.85;
}
