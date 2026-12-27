shader_type spatial;
// Broth with drops of oil, rings from whatever has just fallen in, bubbles and foam when it boils.
uniform vec3 drops[8]; // x, z, age in seconds; a negative age means "no drop"
uniform float radius = 1.0;
uniform float beet = 0.0;  // how much beet has coloured it
uniform float boil = 0.0;
uniform float foam = 0.0;
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float height(vec2 p) {
	float h = (noise(p * 3.0 + vec2(TIME * 0.35, 0.0)) + noise(p * 5.0 - vec2(0.0, TIME * 0.45)) * 0.5) * (0.008 + boil * 0.022);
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

void vertex() { spot = VERTEX; }

void fragment() {
	vec2 p = spot.xz;
	float e = 0.012;
	float h = height(p);
	vec3 slope = vec3(h - height(p + vec2(e, 0.0)), e, h - height(p + vec2(0.0, e)));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(slope), 0.0)).xyz);
	float rim = length(p) / radius;
	float cloud = noise(p * 2.3 + vec2(TIME * 0.06, 2.0));
	vec3 light_tone = mix(vec3(0.66, 0.36, 0.075), vec3(0.46, 0.028, 0.030), beet);
	vec3 deep_tone = mix(vec3(0.46, 0.19, 0.022), vec3(0.21, 0.006, 0.014), beet);
	vec3 colour = mix(light_tone, deep_tone, clamp(cloud * 0.8 + smoothstep(0.6, 1.0, rim) * 0.5, 0.0, 1.0));
	vec2 drift = vec2(sin(TIME * 0.13), cos(TIME * 0.11)) * 0.5;
	vec2 big = spots(p * 2.6 + drift, 0.03, 0.22, 0.0);
	vec2 small = spots(p * 5.0 - drift * 1.4, 0.02, 0.17, 5.0);
	vec3 oil = mix(vec3(0.86, 0.52, 0.13), vec3(0.88, 0.20, 0.06), beet);
	float oily = max(big.x, small.x) * 0.28 + max(big.y, small.y) * 0.30;
	colour = mix(colour, oil, oily);
	// Foam gathers at the sides first, then closes over the middle.
	float cover = smoothstep(1.05 - foam * 1.25, 1.25 - foam * 1.1, rim + (cloud - 0.5) * 0.35) * smoothstep(0.02, 0.2, foam);
	vec2 bubble = spots(p * 13.0 + vec2(TIME * 0.2), 0.18, 0.42, floor(TIME * 3.0) * 0.0 + 9.0);
	vec2 tiny = spots(p * 26.0, 0.2, 0.42, 2.0);
	vec3 froth = mix(vec3(0.95, 0.72, 0.42), vec3(0.88, 0.42, 0.40), beet) * (0.72 + bubble.y * 0.25 + tiny.y * 0.12);
	colour = mix(colour, froth, cover * 0.88);
	ALBEDO = colour;
	ROUGHNESS = mix(0.10, 0.45, cover);
	SPECULAR = 0.55;
	EMISSION = colour * 0.10;
}
