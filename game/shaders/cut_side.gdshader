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
		colour = mix(vec3(0.25, 0.006, 0.045), vec3(0.39, 0.016, 0.095), rings * (0.45 + rays * 0.55));
		rough = 0.18;
	} else if (kind == 2) {
		float ring = exp(-pow((radius + wave - 0.86) * 26.0, 2.0));
		colour = mix(vec3(0.88, 0.77, 0.53), vec3(0.93, 0.84, 0.62), grit);
		colour = mix(colour, vec3(0.82, 0.66, 0.36), ring * 0.35);
		rough = 0.38;
	} else if (kind == 4) { // tomato: walls, and between them chambers with jelly and seeds
		float part = angle / TAU * 5.0 + sin(angle * 2.0) * 0.06;
		float side = abs(fract(part) - 0.5);
		float chamber = smoothstep(0.40, 0.34, side) * smoothstep(0.20, 0.27, radius) * smoothstep(0.80, 0.73, radius);
		colour = mix(vec3(0.80, 0.085, 0.030), vec3(0.86, 0.15, 0.060), rays);
		colour = mix(colour, vec3(0.88, 0.34, 0.16), smoothstep(0.26, 0.10, radius) * 0.6);
		colour = mix(colour, vec3(0.62, 0.105, 0.012), chamber);
		vec2 grid = vec2(part * 5.0, radius * 8.0);
		vec2 spot = fract(grid) - 0.5 + (vec2(hash(dot(floor(grid), vec2(1.0, 17.0))), hash(dot(floor(grid), vec2(7.0, 3.0)))) - 0.5) * 0.4;
		float seed = smoothstep(0.30, 0.20, length(spot * vec2(1.0, 0.75)));
		colour = mix(colour, vec3(0.90, 0.62, 0.24), seed * chamber * 0.9);
		colour = mix(colour, vec3(0.70, 0.030, 0.008), smoothstep(0.93, 0.98, radius));
		rough = mix(0.26, 0.10, chamber);
	} else if (kind == 5) { // cucumber: pale and wet, three rows of seeds round the middle
		float part = angle / TAU * 3.0;
		float heart = smoothstep(0.62, 0.52, radius + sin(angle * 3.0) * 0.05);
		colour = mix(vec3(0.60, 0.74, 0.34), vec3(0.68, 0.80, 0.44), rays);
		colour = mix(colour, vec3(0.74, 0.82, 0.52), heart * 0.8);
		vec2 grid = vec2(part * 5.0, radius * 5.0);
		vec2 spot = fract(grid) - 0.5;
		float seed = smoothstep(0.36, 0.24, length(spot * vec2(1.35, 0.8))) * smoothstep(0.14, 0.2, radius) * smoothstep(0.60, 0.54, radius) * smoothstep(0.46, 0.38, abs(fract(part) - 0.5));
		colour = mix(colour, vec3(0.88, 0.86, 0.60), seed * 0.85);
		colour = mix(colour, vec3(0.42, 0.60, 0.18), smoothstep(0.80, 0.94, radius) * 0.7);
		colour = mix(colour, vec3(0.05, 0.15, 0.02), smoothstep(0.94, 0.98, radius));
		rough = 0.16;
	} else if (kind == 6) { // cabbage: tight wavy leaves round a white stalk
		float along = rest.x / span;
		float bend = noise(vec2(angle * 3.0, radius * 2.5)) * 1.5 + noise(vec2(angle * 7.0 + 4.0, radius * 6.0)) * 0.6;
		float layer = radius * 7.5 + bend;
		float leaf = fract(layer);
		float gap = smoothstep(0.10, 0.02, leaf) + smoothstep(0.90, 0.98, leaf);
		float rib = smoothstep(0.75, 0.95, noise(vec2(angle * 5.0 + floor(layer) * 3.7, floor(layer) * 9.0)));
		colour = mix(vec3(0.86, 0.87, 0.62), vec3(0.66, 0.77, 0.38), smoothstep(0.2, 0.95, radius + hash(floor(layer)) * 0.2));
		colour = mix(colour, vec3(0.88, 0.90, 0.70), rib * 0.6);
		colour = mix(colour, vec3(0.42, 0.53, 0.18), gap * 0.6);
		float stalk = smoothstep(0.30, 0.20, radius + along * 0.32 + wave);
		colour = mix(colour, vec3(0.90, 0.90, 0.74), stalk);
		colour = mix(colour, vec3(0.38, 0.55, 0.15), smoothstep(0.93, 0.98, radius));
		rough = 0.30;
	} else if (kind == 7) {
		vec3 up_way = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		colour = crust(up_way, noise(rest.xz * 7.0 + rest.y * 5.0), noise(rest.xz * 42.0 + rest.yx * 27.0));
		rough = mix(0.75, 0.34, smoothstep(0.1, 0.8, fry)) + sugar * 0.3;
	} else if (red > 0.0) { // red onion: white rings between purple skins
		float layer = radius * 7.0 + wave * 1.8;
		float line = exp(-pow((fract(layer) - 0.5) * 5.5, 2.0));
		colour = mix(vec3(0.74, 0.60, 0.66), vec3(0.66, 0.46, 0.56), rays * 0.6);
		colour = mix(colour, vec3(0.36, 0.045, 0.16), line * 0.85);
		colour = mix(colour, vec3(0.25, 0.02, 0.09), smoothstep(0.92, 0.98, radius));
		rough = 0.20;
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
