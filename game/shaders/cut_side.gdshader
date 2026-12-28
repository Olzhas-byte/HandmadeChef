shader_type spatial;
#include "produce.gdshaderinc"

// Tilts the surface by how fast `height` changes on the screen: juice and seeds catch the light.
vec3 bump(vec3 normal, vec3 at, float height) {
	vec3 across = dFdx(at); vec3 down = dFdy(at);
	vec3 a = cross(down, normal); vec3 b = cross(normal, across);
	float flat_area = dot(across, a);
	vec3 slope = sign(flat_area) * (dFdx(height) * a + dFdy(height) * b);
	return normalize(abs(flat_area) * normal - slope);
}

void fragment() {
	float angle = atan(rest.z, rest.y);
	float radius = length(rest.yz) / outer(rest.x);
	float wave = sin(angle * 5.0) * 0.025 + sin(angle * 9.0 + 1.3) * 0.018;
	float rays = smoothstep(0.55, 0.62, noise(vec2(angle * 14.0, radius * 3.0)));
	float grit = 0.5;
	vec3 colour;
	float rough = 0.32;
	float height = rays * 0.004 + grit * 0.004;
	if (kind == 0) {
		float heart = 1.0 - smoothstep(0.42, 0.47, radius + wave);
		float ring = exp(-pow((radius + wave - 0.46) * 22.0, 2.0));
		vec3 flesh = mix(vec3(0.92, 0.27, 0.03), vec3(0.96, 0.34, 0.05), rays);
		vec3 middle = mix(vec3(0.97, 0.49, 0.11), vec3(0.95, 0.41, 0.08), rays * smoothstep(0.05, 0.4, radius));
		colour = mix(flesh, middle, heart);
		colour = mix(colour, vec3(0.98, 0.60, 0.21), ring * 0.55);
		colour = mix(colour, vec3(0.88, 0.18, 0.012), smoothstep(0.88, 0.97, radius));
		rough = 0.27;
		height = rays * 0.007 * (1.0 - heart) + ring * 0.008 + grit * 0.006;
	} else if (kind == 1) {
		float rings = sin((radius + wave * 0.6) * 30.0) * 0.5 + 0.5;
		colour = mix(vec3(0.40, 0.012, 0.095), vec3(0.62, 0.045, 0.19), rings * (0.45 + rays * 0.55));
		rough = 0.18;
	} else if (kind == 2) {
		float ring = exp(-pow((radius + wave - 0.86) * 26.0, 2.0));
		colour = mix(vec3(0.88, 0.77, 0.53), vec3(0.93, 0.84, 0.62), grit);
		colour = mix(colour, vec3(0.82, 0.66, 0.36), ring * 0.35);
		rough = 0.38;
	} else if (kind == 4) { // tomato: walls, and between them chambers with jelly and seeds
		float bent = angle + sin(angle * 2.0 + 0.7) * 0.10 + (noise(rest.yz * 5.0) - 0.5) * 0.22;
		float part = bent / TAU * 5.0;
		float side = abs(fract(part) - 0.5);
		// A chamber is a bean: wide outside, narrow at the heart.
		float room = 0.41 - 0.10 * smoothstep(0.55, 0.22, radius) - 0.05 * smoothstep(0.62, 0.82, radius);
		float chamber = smoothstep(room, room - 0.05, side) * smoothstep(0.22, 0.29, radius) * smoothstep(0.83, 0.77, radius);
		float strands = noise(vec2(angle * 26.0, radius * 5.0));
		colour = mix(vec3(0.60, 0.060, 0.022), vec3(0.72, 0.125, 0.050), strands * 0.7 + grit * 0.3);
		colour = mix(colour, vec3(0.80, 0.36, 0.17), smoothstep(0.27, 0.05, radius) * (0.55 + strands * 0.4));
		colour = mix(colour, vec3(0.76, 0.20, 0.085), exp(-pow((radius - 0.87) * 24.0, 2.0)) * 0.5);
		float blobs = noise(rest.yz * 17.0 + 3.0);
		vec3 jelly = mix(vec3(0.40, 0.045, 0.006), vec3(0.62, 0.17, 0.018), blobs);
		colour = mix(colour, jelly, chamber);
		// Seeds: drops that point to the heart, each in its own place.
		vec2 grid = vec2(part * 4.0, radius * 6.5 + hash(floor(part * 4.0) * 3.1) * 0.7);
		vec2 cell = floor(grid);
		vec2 spot = fract(grid) - 0.5 + (vec2(hash(dot(cell, vec2(1.0, 17.0))), hash(dot(cell, vec2(7.0, 3.0)))) - 0.5) * 0.36;
		float there = step(0.22, hash(dot(cell, vec2(13.0, 5.0))));
		float drop_shape = length(spot * vec2(1.15 + spot.y * 0.9, 0.78));
		float seed = smoothstep(0.29, 0.22, drop_shape) * there * chamber;
		float halo = smoothstep(0.46, 0.30, drop_shape) * there * chamber;
		colour = mix(colour, vec3(0.52, 0.20, 0.03), halo * 0.55);
		colour = mix(colour, mix(vec3(0.74, 0.50, 0.20), vec3(0.86, 0.69, 0.38), hash(dot(cell, vec2(3.0, 11.0)))), seed * 0.92);
		colour = mix(colour, vec3(0.50, 0.018, 0.008), smoothstep(0.945, 0.98, radius));
		rough = mix(0.30, 0.09, chamber) + seed * 0.12;
		height = strands * 0.004 * smoothstep(0.10, 0.35, radius) * (1.0 - chamber) - chamber * 0.010 + (blobs * 0.020 + seed * 0.011) * chamber;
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
		rough = 0.15 + grit * 0.1;
		height = seed * 0.004 + noise(rest.yz * 24.0) * 0.005 - heart * 0.004;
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
	} else if (kind == 8) { // scallion: ring in ring, and hollow where it is green
		float along = rest.x / span;
		float green = smoothstep(0.25, 0.75, along);
		float layer = radius * mix(4.6, 3.2, green) + wave * 1.6;
		float line = exp(-pow((fract(layer) - 0.5) * 5.0, 2.0));
		colour = mix(vec3(0.88, 0.89, 0.76), vec3(0.62, 0.78, 0.34), green * (0.45 + radius * 0.55));
		colour = mix(colour, mix(vec3(0.60, 0.68, 0.36), vec3(0.22, 0.44, 0.10), green), line * 0.60);
		colour = mix(colour, vec3(0.10, 0.17, 0.035), smoothstep(0.40, 0.30, radius + wave * 2.0) * green * 0.85);
		colour = mix(colour, mix(vec3(0.80, 0.82, 0.62), vec3(0.13, 0.36, 0.065), green), smoothstep(0.86, 0.95, radius));
		rough = 0.22;
	} else if (kind == 9) { // strawberry: red rim, pink flesh with pale rays, a white heart
		float along = rest.x / span;
		float spoke = pow(abs(cos(angle * 6.0 + noise(vec2(angle * 2.0, radius * 4.0)) * 0.9)), 5.0);
		float strands = noise(vec2(angle * 22.0, radius * 4.0));
		colour = mix(vec3(0.93, 0.44, 0.36), vec3(0.80, 0.075, 0.065), smoothstep(0.30, 0.86, radius + wave));
		colour = mix(colour, vec3(0.97, 0.66, 0.55), spoke * smoothstep(0.20, 0.34, radius) * smoothstep(0.86, 0.55, radius) * 0.75);
		colour = mix(colour, vec3(0.98, 0.82, 0.72), smoothstep(0.34, 0.22, radius + wave + along * 0.10));
		colour = mix(colour, vec3(0.88, 0.40, 0.34), smoothstep(0.13, 0.06, radius) * 0.7);
		colour *= 0.94 + strands * 0.10;
		colour = mix(colour, vec3(0.68, 0.020, 0.028), smoothstep(0.92, 0.97, radius));
		rough = 0.16;
		height = strands * 0.004 - spoke * 0.003;
	} else if (kind == 10) { // banana: three soft lobes round a line of tiny seeds
		float part = angle / TAU * 3.0;
		float lobes = smoothstep(0.62, 0.50, radius + abs(cos(angle * 1.5)) * 0.10);
		float ring = exp(-pow((radius - 0.62) * 13.0, 2.0));
		colour = mix(vec3(0.80, 0.71, 0.47), vec3(0.84, 0.76, 0.55), noise(rest.yz * 26.0));
		colour = mix(colour, vec3(0.80, 0.66, 0.35), lobes * 0.55 + ring * 0.4);
		vec2 spot = vec2(fract(part * 2.0) - 0.5, (radius - 0.24) * 5.0);
		colour = mix(colour, vec3(0.40, 0.26, 0.12), smoothstep(0.30, 0.18, length(spot * vec2(1.5, 1.0))) * 0.8);
		colour = mix(colour, vec3(0.80, 0.66, 0.36), smoothstep(0.03, 0.0, abs(fract(part) - 0.5) * radius) * smoothstep(0.5, 0.3, radius) * 0.6);
		rough = 0.40;
	} else if (kind == 11) { // fish cake: a pink curl in the white
		float notch = sin(angle * 14.0) * 0.5 + 0.5;
		colour = mix(vec3(0.75, 0.735, 0.70), vec3(0.78, 0.765, 0.73), noise(rest.yz * 30.0));
		float turn = fract(radius * 2.15 - angle / TAU + 0.15);
		float curl = smoothstep(0.27, 0.20, abs(turn - 0.5)) * smoothstep(0.80, 0.72, radius) * smoothstep(0.03, 0.09, radius);
		colour = mix(colour, vec3(0.80, 0.16, 0.30), curl);
		colour = mix(colour, vec3(0.60, 0.56, 0.54), smoothstep(0.90, 0.98, radius + (1.0 - notch) * 0.09));
		rough = 0.26;
	} else if (kind == 12) { // boiled egg: the yolk is a ball inside, set at its rim and still soft in the middle
		float yolk = length(vec3((rest.x - span * 0.54) / 0.31, rest.y / 0.265, rest.z / 0.265)) + wave * 0.5;
		colour = mix(vec3(0.73, 0.715, 0.66), vec3(0.76, 0.745, 0.69), noise(rest.yz * 12.0));
		vec3 heart = mix(vec3(0.93, 0.34, 0.020), vec3(0.97, 0.60, 0.085), smoothstep(0.35, 0.95, yolk + (noise(rest.xz * 9.0 + rest.y * 7.0) - 0.5) * 0.3));
		colour = mix(colour, heart, smoothstep(1.02, 0.97, yolk));
		colour = mix(colour, vec3(0.86, 0.80, 0.62), exp(-pow((yolk - 1.04) * 22.0, 2.0)) * 0.5);
		rough = mix(0.10, 0.26, smoothstep(0.5, 1.0, yolk));
		height = smoothstep(1.0, 0.8, yolk) * 0.006;
	} else if (kind == 13) {
		colour = egg(rest.xz, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) * 1.04;
		rough = mix(0.12, 0.40, smoothstep(0.2, 0.7, fry));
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
	colour = ripe(colour);
	ALBEDO = opened(mix(colour * (0.94 + grit * 0.1), colour * vec3(0.88, 0.76, 0.66), cooked));
	ROUGHNESS = rough + grit * 0.1;
	SPECULAR = 0.30;
	EMISSION = colour * 0.10;
}

#include "toon.gdshaderinc"
