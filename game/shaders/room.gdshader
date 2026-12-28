shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its lamps, candles and neon shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = max(colour.r, colour.g);
	ALBEDO = colour * mix(0.85, 1.9, smoothstep(0.55, 1.0, bright));
}
