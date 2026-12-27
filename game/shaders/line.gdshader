shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// The thin see-through line that suggests where to cut, and the trace of the finger.
uniform vec4 tone : source_color = vec4(1.0, 1.0, 1.0, 0.6);
uniform float dash = 0.0;

void fragment() {
	float soft = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x);
	float gap = dash > 0.0 ? smoothstep(0.30, 0.36, abs(fract(UV.y / dash - TIME * 0.35) - 0.5) * -1.0 + 0.66) : 1.0;
	ALBEDO = tone.rgb;
	ALPHA = tone.a * soft * gap;
}
