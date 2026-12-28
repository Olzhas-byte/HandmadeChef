shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its lamps, candles and neon shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = max(colour.r, colour.g);
	// Painted like a background plate: lifted shadows with some violet in them, clear colours.
	colour = pow(colour, vec3(0.80)) + vec3(0.030, 0.018, 0.040);
	colour = mix(vec3(dot(colour, vec3(0.3, 0.5, 0.2))), colour, 1.15);
	ALBEDO = colour * mix(0.95, 1.4, smoothstep(0.55, 1.0, bright));
}
