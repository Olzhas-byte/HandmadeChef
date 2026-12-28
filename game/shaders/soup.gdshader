shader_type spatial;
// Broth with drops of oil, rings from whatever has just fallen in, bubbles and foam when it boils.
uniform vec3 drops[8]; // x, z, age in seconds; a negative age means "no drop"
uniform float radius = 1.0;
uniform float beet = 0.0;  // how much beet has coloured it
uniform float boil = 0.0;
uniform float foam = 0.0;
uniform float fat = 0.0;   // 1: clear frying oil
uniform float sauce = 0.0; // 1: thick tomato sauce
uniform float water = 0.0; // 1: cloudy pasta water
uniform float soy = 0.0;   // 1: clear brown broth for noodles
uniform float ragged = 0.0; // 1: a spoonful with an uneven edge, over pasta
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float height(vec2 p) {
	float h = (noise(p * 3.0 + vec2(TIME * 0.35, 0.0)) + noise(p * 5.0 - vec2(0.0, TIME * 0.45)) * 0.5) * (0.008 + boil * 0.022 * (1.0 - sauce * 0.5));
	h += (noise(p * 17.0) + noise(p * 38.0) * 0.5) * 0.0028 * sauce;
	h += noise(p * 9.0 + vec2(TIME * 1.3, -TIME)) * boil * 0.016;
	for (int i = 0; i < 8; i++) {
		if (drops[i].z < 0.0) { continue; }
		float front = distance(p, drops[i].xy) - drops[i].z * 0.9;
		h += sin(front * 26.0) * exp(-front * front * 30.0) * 0.02 * exp(-drops[i].z * 2.2);
	}
	return h;
}

// Round spots scattered over a moving grid: x = inside, y = outline.
vec2 spots(vec2 q, float least, float most, float key) {
	vec2 cell = floor(q);
	vec2 centre = 0.3 + 0.4 * vec2(hash(cell + key), hash(cell + key + 7.7));
	float r = mix(least, most, hash(cell + key + 3.3));
	float d = distance(fract(q), centre);
	return vec2(1.0 - smoothstep(r - 0.03, r, d), 1.0 - smoothstep(0.0, 0.03, abs(d - r)));
}

void vertex() {
	spot = VERTEX;
	float turn = atan(VERTEX.z, VERTEX.x);
	float far = length(VERTEX.xz);
	VERTEX.xz *= 1.0 + ragged * far * (0.22 * sin(turn * 5.0 + 1.0) + 0.13 * sin(turn * 8.0));
	VERTEX.y += ragged * 0.02 * sin(turn * 4.0) * far;
}

void fragment() {
	vec2 p = spot.xz;
	float e = 0.012;
	float h = height(p);
	vec3 slope = vec3(h - height(p + vec2(e, 0.0)), e, h - height(p + vec2(0.0, e)));
	NORMAL = normalize(mix((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(slope), 0.0)).xyz, NORMAL, ragged * 0.6));
	float rim = length(p) / radius;
	float cloud = noise(p * 2.3 + vec2(TIME * 0.06, 2.0));
	vec3 light_tone = mix(vec3(0.66, 0.36, 0.075), vec3(0.40, 0.022, 0.034), beet);
	vec3 deep_tone = mix(vec3(0.46, 0.19, 0.022), vec3(0.17, 0.004, 0.016), beet);
	light_tone = mix(light_tone, vec3(0.56, 0.27, 0.070), soy);
	deep_tone = mix(deep_tone, vec3(0.30, 0.115, 0.022), soy);
	light_tone = mix(mix(light_tone, vec3(0.72, 0.46, 0.055), fat), vec3(0.56, 0.125, 0.022), sauce);
	deep_tone = mix(mix(deep_tone, vec3(0.42, 0.20, 0.016), fat), vec3(0.34, 0.048, 0.010), sauce);
	light_tone = mix(light_tone, vec3(0.40, 0.34, 0.22), water);
	deep_tone = mix(deep_tone, vec3(0.20, 0.16, 0.095), water);
	vec3 colour = mix(light_tone, deep_tone, clamp(cloud * 0.8 + smoothstep(0.6, 1.0, rim) * 0.5, 0.0, 1.0));
	vec2 drift = vec2(sin(TIME * 0.13), cos(TIME * 0.11)) * 0.5;
	vec2 big = spots(p * 2.6 + drift, 0.03, 0.22, 0.0);
	vec2 small = spots(p * 5.0 - drift * 1.4, 0.02, 0.17, 5.0);
	vec3 oil = mix(mix(vec3(0.86, 0.52, 0.13), vec3(0.72, 0.14, 0.05), beet), vec3(0.80, 0.24, 0.04), sauce);
	oil = mix(oil, vec3(0.75, 0.72, 0.62), water);
	float oily = max(big.x, small.x) * 0.28 + max(big.y, small.y) * 0.30;
	oily *= (1.0 - fat * 0.75) * (1.0 - sauce * 0.55);
	// Sauce is full of pulp.
	float pulp = noise(p * 17.0) * 0.6 + noise(p * 38.0) * 0.4;
	colour *= mix(1.0, 0.90 + pulp * 0.20, sauce);
	// Frying bubbles rise in quick rings.
	vec2 fizz = spots(p * 9.0 + vec2(sin(TIME * 2.0), cos(TIME * 1.7)) * 0.10, 0.10, 0.34, floor(TIME * 4.0));
	oily += fizz.y * 0.5 * fat * boil;
	colour = mix(colour, oil, oily);
	// Foam gathers at the sides first, then closes over the middle.
	float cover = smoothstep(1.05 - foam * 1.25, 1.25 - foam * 1.1, rim + (cloud - 0.5) * 0.35) * smoothstep(0.02, 0.2, foam);
	vec2 bubble = spots(p * 13.0 + vec2(TIME * 0.2), 0.18, 0.42, floor(TIME * 3.0) * 0.0 + 9.0);
	vec2 tiny = spots(p * 26.0, 0.2, 0.42, 2.0);
	cover *= 1.0 - fat * 0.45 * (1.0 - bubble.y);
	vec3 froth = mix(vec3(0.95, 0.72, 0.42), vec3(0.88, 0.42, 0.40), beet) * (0.72 + bubble.y * 0.25 + tiny.y * 0.12);
	colour = mix(colour, froth, cover * 0.88);
	ALBEDO = colour;
	ROUGHNESS = mix(0.10 + sauce * 0.30, 0.45, cover);
	SPECULAR = 0.55 - sauce * 0.37;
	EMISSION = colour * 0.10;
}

#include "toon.gdshaderinc"
