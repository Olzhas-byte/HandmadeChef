shader_type spatial;
#include "produce.gdshaderinc"

void fragment() {
	float angle = atan(rest.z, rest.y);
	float mottled = noise(vec2(rest.x * 7.0, angle * 2.5));
	float fine = noise(vec2(rest.x * 40.0, angle * 14.0));
	vec3 colour;
	float rough = 0.42;
	vec3 edge_tint = vec3(0.0);
	if (kind == 0) { // carrot: short creases that run part of the way round
		float cell = floor(rest.x * 7.0);
		float at = (cell + 0.2 + hash(cell) * 0.6) / 7.0;
		float reach = smoothstep(0.35, 0.8, sin(angle + hash(cell + 9.0) * 6.28) * 0.5 + 0.5) * (0.4 + 0.6 * hash(cell + 4.0));
		float gap = rest.x - at - sin(angle * 2.0 + cell) * 0.006;
		float crease = exp(-gap * gap * 9000.0) * reach;
		colour = mix(vec3(0.86, 0.21, 0.004), vec3(0.92, 0.29, 0.010), mottled);
		colour = mix(colour, vec3(0.45, 0.24, 0.04), smoothstep(0.16, 0.0, rest.x) * 0.55);
		colour = mix(colour, vec3(0.50, 0.12, 0.015), crease * 0.55) * (0.93 + fine * 0.12);
		rough = 0.36 + mottled * 0.12 + crease * 0.3;
		edge_tint = vec3(1.0, 0.25, 0.03) * 0.10;
	} else if (kind == 1) { // peeled beet: smooth, dark, wet
		colour = mix(vec3(0.17, 0.006, 0.035), vec3(0.27, 0.012, 0.055), mottled) * (0.9 + fine * 0.2);
		rough = 0.24 + fine * 0.15;
		edge_tint = vec3(0.5, 0.02, 0.10) * 0.12;
	} else if (kind == 2) { // peeled potato with the marks of a peeler
		float strips = noise(vec2(angle * 2.6, rest.x * 0.8));
		colour = mix(vec3(0.82, 0.60, 0.22), vec3(0.90, 0.72, 0.34), strips) * (0.95 + fine * 0.08);
		rough = 0.40;
		edge_tint = vec3(0.9, 0.7, 0.3) * 0.06;
	} else { // peeled onion: pearly, with veins from end to end
		float veins = pow(abs(sin(angle * 15.0 + mottled * 0.8)), 14.0);
		colour = mix(vec3(0.86, 0.80, 0.62), vec3(0.62, 0.66, 0.36), veins * 0.45);
		colour = mix(colour, vec3(0.70, 0.72, 0.36), smoothstep(0.35, 0.0, rest.x / span) * 0.5);
		rough = 0.20;
		edge_tint = vec3(0.9, 0.9, 0.7) * 0.10;
	}
	ALBEDO = mix(colour, colour * vec3(0.85, 0.72, 0.62), cooked);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = edge_tint * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
}
