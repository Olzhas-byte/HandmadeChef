shader_type spatial;
#include "produce.gdshaderinc"

void fragment() {
	float angle = atan(rest.z, rest.y);
	float mottled = smoothstep(0.45, 0.55, noise(vec2(rest.x * 3.0, angle * 1.5)));
	float fine = 0.5;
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
		colour = mix(vec3(0.30, 0.012, 0.075), vec3(0.38, 0.020, 0.095), mottled) * (0.9 + fine * 0.2);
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
	} else if (kind == 8) { // scallion: white root, then greener and greener, fine lines from end to end
		float along = rest.x / span;
		float lines = noise(vec2(angle * 11.0, rest.x * 0.7));
		colour = mix(vec3(0.84, 0.86, 0.72), vec3(0.58, 0.74, 0.30), smoothstep(0.16, 0.42, along + (lines - 0.5) * 0.06));
		colour = mix(colour, vec3(0.13, 0.36, 0.065), smoothstep(0.38, 0.80, along + (lines - 0.5) * 0.10));
		colour *= 0.88 + lines * 0.22;
		// It has been cut off straight: hollow tubes, one in the other.
		float end = smoothstep(span - 0.03, span - 0.012, rest.x);
		colour = mix(colour, mix(vec3(0.50, 0.70, 0.24), vec3(0.10, 0.24, 0.04), step(0.5, fract(length(rest.yz) * 17.0))), end);
		rough = 0.26;
		edge_tint = vec3(0.6, 0.8, 0.3) * 0.06;
	} else if (kind == 9) { // strawberry: seeds in rows, each in its own dimple, pale round the leaves
		float along = rest.x / span;
		vec2 grid = vec2(along * 8.0, angle / TAU * 13.0);
		grid.y += mod(floor(grid.x), 2.0) * 0.5;
		vec2 cell = fract(grid) - 0.5;
		cell.y *= outer(rest.x) * TAU / 13.0 / (span / 8.0);
		float seed = smoothstep(0.20, 0.13, length(cell * vec2(1.0, 1.7)));
		float dimple = smoothstep(0.40, 0.16, length(cell * vec2(1.0, 1.4)));
		colour = mix(vec3(0.70, 0.022, 0.030), vec3(0.80, 0.055, 0.045), mottled);
		colour = mix(colour, vec3(0.86, 0.42, 0.26), smoothstep(0.17, 0.02, along) * 0.8);
		colour = mix(colour, vec3(0.42, 0.008, 0.016), dimple * 0.55);
		colour = mix(colour, vec3(0.92, 0.66, 0.22), seed);
		rough = 0.17;
		edge_tint = vec3(1.0, 0.2, 0.15) * 0.08;
	} else if (kind == 10) { // peeled banana: soft threads along it, a darker tip
		float along = rest.x / span;
		float threads = smoothstep(0.62, 0.80, noise(vec2(angle * 5.0, rest.x * 0.9)));
		colour = mix(vec3(0.78, 0.67, 0.38), vec3(0.83, 0.74, 0.50), mottled);
		colour = mix(colour, vec3(0.70, 0.55, 0.25), threads * 0.55);
		colour = mix(colour, vec3(0.42, 0.28, 0.12), smoothstep(0.965, 0.995, along) + smoothstep(0.03, 0.005, along) * 0.6);
		rough = 0.46;
	} else if (kind == 11) { // fish cake: white and springy, pressed into ridges
		float ridge = sin(angle * 14.0) * 0.5 + 0.5;
		colour = mix(vec3(0.60, 0.58, 0.57), vec3(0.77, 0.755, 0.72), smoothstep(0.10, 0.62, ridge));
		// Both ends show the curl.
		float away = length(rest.yz) / 0.36;
		float turn = fract(away * 2.15 - angle / TAU + 0.15);
		float ends = max(smoothstep(0.05, 0.01, rest.x), smoothstep(span - 0.05, span - 0.01, rest.x));
		colour = mix(colour, vec3(0.78, 0.765, 0.73), ends);
		colour = mix(colour, vec3(0.88, 0.20, 0.36), smoothstep(0.27, 0.20, abs(turn - 0.5)) * smoothstep(0.80, 0.72, away) * smoothstep(0.03, 0.09, away) * ends);
		rough = 0.30;
	} else if (kind == 12) { // boiled egg: smooth and white
		colour = mix(vec3(0.74, 0.725, 0.68), vec3(0.78, 0.765, 0.72), mottled);
		rough = 0.20;
	} else if (kind == 13) {
		colour = egg(rest.xz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		rough = mix(0.10, 0.36, smoothstep(0.2, 0.7, fry));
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
	colour = ripe(colour);
	ALBEDO = opened(mix(colour, colour * vec3(0.85, 0.72, 0.62), cooked));
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}

#include "toon.gdshaderinc"
