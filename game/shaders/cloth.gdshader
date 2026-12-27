shader_type spatial;
// White cook's jacket: a fine weave and light that sinks in.
uniform vec3 tone : source_color = vec3(0.60, 0.56, 0.57);

void fragment() {
	vec2 w = UV * vec2(900.0, 700.0);
	float weave = sin(w.x) * sin(w.y);
	float fade = 1.0 - smoothstep(0.3, 1.5, max(fwidth(w.x), fwidth(w.y)));
	ALBEDO = tone * (1.0 + weave * 0.05 * fade);
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = tone * vec3(0.9, 0.75, 0.7) * edge * 0.10;
}

void light() {
	float wrapped = clamp((dot(NORMAL, LIGHT) + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrapped * mix(vec3(0.10, 0.07, 0.07), vec3(1.0), ATTENUATION);
}
