shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its bulbs shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = min(colour.r, colour.g);
	float halo = smoothstep(0.55, 0.95, bright) * 0.8 * smoothstep(0.25, 0.225, UV.y);
	float core = smoothstep(0.88, 1.0, bright);
	vec3 light = mix(vec3(1.25, 0.52, 0.15), vec3(1.75, 0.98, 0.72), core);
	ALBEDO = mix(colour * 0.62, light, max(halo, core));
}
