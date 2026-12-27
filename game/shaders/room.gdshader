shader_type spatial;
render_mode unshaded, shadows_disabled;
// The painted room. Its bulbs shine brighter than paint can.
uniform sampler2D picture : source_color, filter_linear_mipmap;

void fragment() {
	vec3 colour = texture(picture, UV).rgb;
	float bright = min(colour.r, colour.g);
	float bulb = smoothstep(0.90, 1.0, bright);
	ALBEDO = mix(colour * 0.62, vec3(2.8, 1.55, 0.55), bulb);
}
