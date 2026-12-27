shader_type spatial;
#include "produce.gdshaderinc"

void fragment() {
	float angle = atan(rest.z, rest.y);
	float radius = length(rest.yz) / outer(rest.x);
	float wave = sin(angle * 5.0) * 0.025 + sin(angle * 9.0 + 1.3) * 0.018;
	float rays = noise(vec2(angle * 14.0, radius * 3.0));
	float grit = noise(rest.xy * 46.0 + rest.zx * 31.0);
	vec3 colour;
	float rough = 0.32;
	if (kind == 0) {
		float heart = 1.0 - smoothstep(0.42, 0.47, radius + wave);
		float ring = exp(-pow((radius + wave - 0.46) * 22.0, 2.0));
		vec3 flesh = mix(vec3(0.92, 0.27, 0.03), vec3(0.96, 0.34, 0.05), rays);
		vec3 middle = mix(vec3(0.97, 0.49, 0.11), vec3(0.95, 0.41, 0.08), rays * smoothstep(0.05, 0.4, radius));
		colour = mix(flesh, middle, heart);
		colour = mix(colour, vec3(0.98, 0.60, 0.21), ring * 0.55);
		colour = mix(colour, vec3(0.88, 0.18, 0.012), smoothstep(0.88, 0.97, radius));
	} else if (kind == 1) {
		float rings = sin((radius + wave * 0.6) * 30.0) * 0.5 + 0.5;
		colour = mix(vec3(0.20, 0.004, 0.035), vec3(0.42, 0.018, 0.10), rings * (0.55 + rays * 0.45));
		rough = 0.18;
	} else if (kind == 2) {
		float ring = exp(-pow((radius + wave - 0.86) * 26.0, 2.0));
		colour = mix(vec3(0.90, 0.74, 0.36), vec3(0.93, 0.80, 0.46), grit);
		colour = mix(colour, vec3(0.80, 0.58, 0.20), ring * 0.35);
		rough = 0.38;
	} else {
		float layer = radius * 6.0 + wave * 1.5;
		float line = exp(-pow((fract(layer) - 0.5) * 7.5, 2.0));
		colour = mix(vec3(0.88, 0.86, 0.72), vec3(0.80, 0.80, 0.58), rays * 0.5);
		colour = mix(colour, vec3(0.50, 0.55, 0.26), line * 0.55);
		rough = 0.22;
	}
	ALBEDO = mix(colour * (0.94 + grit * 0.1), colour * vec3(0.88, 0.76, 0.66), cooked);
	ROUGHNESS = rough + grit * 0.1;
	SPECULAR = 0.5;
	EMISSION = colour * 0.05;
}
