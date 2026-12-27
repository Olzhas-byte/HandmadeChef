shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// A soft dark patch where a thing touches the table. The phone renderer has no such shading of its own.
uniform vec4 tone : source_color = vec4(0.30, 0.11, 0.04, 0.55);
uniform vec2 core = vec2(0.5); // how much of the half size is fully dark

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	vec2 q = max(p - core, 0.0) / (1.0 - core);
	float fade = clamp(1.0 - length(q), 0.0, 1.0);
	ALBEDO = tone.rgb;
	ALPHA = tone.a * fade * fade;
}
