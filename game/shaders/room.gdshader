shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its bulbs shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = min(colour.r, colour.g);
	ALBEDO = colour * 0.62 * (1.0 + smoothstep(0.72, 0.98, bright) * 7.0);
}
