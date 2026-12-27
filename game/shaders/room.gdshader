shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its bulbs shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = min(colour.r, colour.g);
	float halo = smoothstep(0.76, 0.95, bright) * 0.8;
	float core = smoothstep(0.88, 1.0, bright);
	vec3 light = mix(vec3(1.25, 0.52, 0.15), vec3(1.75, 1.10, 0.66), core);
	ALBEDO = mix(colour * 0.62, light, max(halo, core));
}
