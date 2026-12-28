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
		float crease = 0.0;
		for (int i = 0; i < 3; i++) {
			float many = 6.0 + float(i) * 5.0;
			float cell = floor(rest.x * many) + float(i) * 31.0;
			float at = (floor(rest.x * many) + 0.2 + hash(cell) * 0.6) / many;
			float reach = smoothstep(0.45, 0.9, sin(angle + hash(cell + 9.0) * 6.28) * 0.5 + 0.5) * (0.35 + 0.65 * hash(cell + 4.0));
			float gap = rest.x - at - sin(angle * 2.0 + cell) * 0.008;
			crease = max(crease, exp(-gap * gap * (9000.0 + float(i) * 12000.0)) * reach * (1.0 - float(i) * 0.22));
		}
		float strands = noise(vec2(rest.x * 1.6, angle * 9.0));
		colour = mix(vec3(0.80, 0.215, 0.010), vec3(0.90, 0.34, 0.030), mottled * 0.6 + strands * 0.4);
		colour = mix(colour, vec3(0.45, 0.24, 0.04), smoothstep(0.16, 0.0, rest.x) * 0.55);
		colour = mix(colour, vec3(0.42, 0.11, 0.018), crease * 0.6) * (0.90 + fine * 0.18);
		rough = 0.36 + mottled * 0.12 + crease * 0.3;
		edge_tint = vec3(1.0, 0.25, 0.03) * 0.10;
	} else if (kind == 1) { // peeled beet: smooth, dark, wet
		colour = mix(vec3(0.17, 0.006, 0.035), vec3(0.27, 0.012, 0.055), mottled) * (0.9 + fine * 0.2);
		rough = 0.24 + fine * 0.15;
		edge_tint = vec3(0.5, 0.02, 0.10) * 0.12;
	} else if (kind == 2) { // peeled potato with the marks of a peeler
		float strips = noise(vec2(angle * 2.6, rest.x * 0.8));
		colour = mix(vec3(0.80, 0.62, 0.34), vec3(0.88, 0.73, 0.46), strips) * (0.95 + fine * 0.08);
		rough = 0.40;
		edge_tint = vec3(0.9, 0.7, 0.3) * 0.06;
	} else if (kind == 4) { // tomato: tight shiny skin, greenish round the stalk
		colour = mix(vec3(0.50, 0.018, 0.008), vec3(0.60, 0.045, 0.014), mottled);
		colour = mix(colour, vec3(0.42, 0.24, 0.03), smoothstep(0.13, 0.0, rest.x) * 0.8);
		rough = 0.14;
		edge_tint = vec3(1.0, 0.15, 0.03) * 0.08;
	} else if (kind == 5) { // cucumber: dark, with pale streaks from the tip and small bumps
		float streaks = smoothstep(0.55, 0.9, noise(vec2(angle * 5.0, rest.x * 1.2))) * smoothstep(0.2, 1.0, rest.x / span);
		float bumps = smoothstep(0.78, 0.92, noise(vec2(rest.x * 16.0, angle * 7.0)));
		colour = mix(vec3(0.035, 0.125, 0.018), vec3(0.075, 0.20, 0.030), mottled);
		colour = mix(colour, vec3(0.30, 0.42, 0.10), streaks * 0.6 + bumps * 0.25);
		rough = 0.30;
		edge_tint = vec3(0.3, 0.6, 0.1) * 0.06;
	} else if (kind == 6) { // cabbage: a waxy leaf, pale veins fanning out from the stalk
		float along = rest.x / span;
		float main_vein = pow(abs(cos(angle * 2.5 + (mottled - 0.5) * 0.35)), 60.0 - along * 30.0);
		float side_vein = pow(abs(sin(angle * 9.0 + sin(along * 7.0) * 1.6 + mottled)), 22.0) * smoothstep(0.1, 0.4, along);
		colour = mix(vec3(0.33, 0.50, 0.12), vec3(0.47, 0.62, 0.21), mottled);
		colour = mix(colour, vec3(0.72, 0.78, 0.46), main_vein * 0.85 + side_vein * 0.35);
		colour = mix(colour, vec3(0.80, 0.82, 0.58), smoothstep(0.24, 0.0, along));
		rough = 0.44 - main_vein * 0.08;
		edge_tint = vec3(0.6, 0.8, 0.3) * 0.08;
	} else if (kind == 7) {
		vec3 up_way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		colour = crust(up_way, noise(rest.xz * 7.0 + rest.y * 5.0), noise(rest.xz * 42.0 + rest.yx * 27.0));
		rough = mix(0.75, 0.34, smoothstep(0.1, 0.8, fry)) + sugar * 0.3;
		edge_tint = vec3(0.9, 0.6, 0.25) * 0.08;
	} else if (red > 0.0) { // red onion
		float veins = pow(abs(sin(angle * 15.0 + mottled * 0.8)), 10.0);
		colour = mix(vec3(0.20, 0.018, 0.065), vec3(0.34, 0.06, 0.13), veins * 0.6 + mottled * 0.3);
		rough = 0.24;
		edge_tint = vec3(0.6, 0.2, 0.35) * 0.10;
	} else { // peeled onion: pearly, with veins from end to end
		float veins = pow(abs(sin(angle * 15.0 + mottled * 0.8)), 14.0);
		colour = mix(vec3(0.86, 0.80, 0.62), vec3(0.62, 0.66, 0.36), veins * 0.45);
		colour = mix(colour, vec3(0.70, 0.72, 0.36), smoothstep(0.35, 0.0, rest.x / span) * 0.5);
		rough = 0.20;
		edge_tint = vec3(0.9, 0.9, 0.7) * 0.10;
	}
	ALBEDO = opened(mix(colour, colour * vec3(0.85, 0.72, 0.62), cooked));
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = edge_tint * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
}
