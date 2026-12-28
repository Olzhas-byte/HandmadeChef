shader_type spatial;
// Warm wood: long wavy grain along X, soft year rings, optional planks across Z.
uniform vec3 light_tone : source_color = vec3(0.95, 0.77, 0.52);
uniform vec3 dark_tone : source_color = vec3(0.80, 0.55, 0.32);
uniform float plank = 0.0;
uniform float grain = 1.0;
uniform float gloss = 0.55;
uniform float used = 0.0; // 1: a board that has been cut on: staves, knife marks, a wet sheen
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { spot = VERTEX; }

void fragment() {
	float across = spot.z + spot.y * 0.8;
	float along = spot.x;
	float tint = 0.5;
	float seam = 0.0;
	if (plank > 0.0) {
		float row = floor(across / plank);
		float inside = abs(fract(across / plank) - 0.5) * plank;
		seam = smoothstep(plank * 0.5 - 0.018, plank * 0.5 - 0.004, inside);
		tint = hash(vec2(row, 3.7));
		if (used > 0.0) {
			float stave = floor((along + hash(vec2(row, 1.1)) * 1.7) / 1.7);
			float joint = abs(fract((along + hash(vec2(row, 1.1)) * 1.7) / 1.7) - 0.5) * 1.7;
			seam = max(seam, smoothstep(0.85 - 0.013, 0.85 - 0.003, joint));
			tint = hash(vec2(row, stave + 3.7));
			along += stave * 3.1;
		}
		along += row * 7.3;
	}
	float bend = noise(vec2(along * 0.55, across * 1.4)) * 1.3;
	float rings = sin((across * 9.0 + bend * 6.0) * grain) * 0.5 + 0.5;
	float fibre = noise(vec2(along * 3.0, across * 70.0));
	// Even colour and a few drawn lines instead of every fibre.
	float drawn = smoothstep(0.90, 0.97, rings) * smoothstep(0.35, 0.60, noise(vec2(along * 0.9, across * 3.0)));
	float t = drawn * 0.42 + floor(tint * 4.0) / 4.0 * mix(0.35, 0.45, used) + 0.05;
	ALBEDO = mix(light_tone, dark_tone, clamp(t, 0.0, 1.0)) * (1.0 - seam * mix(0.45, 0.30, used));
	ROUGHNESS = 0.8;
	if (used > 0.0) {
		float marks = 0.0;
		for (int i = 0; i < 3; i++) {
			float a = 1.35 + float(i) * 0.22 + noise(spot.xz * 0.35 + float(i) * 9.0) * 0.5;
			vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * spot.xz;
			float line = abs(fract(q.y * 5.5 + noise(vec2(q.x * 0.4, float(i))) * 2.0) - 0.5);
			float soft = fwidth(q.y * 5.5);
			marks += smoothstep(0.492 - soft, 0.5, line) * 0.010 / (0.010 + soft) * smoothstep(0.55, 0.72, noise(vec2(q.x * 1.7 + float(i) * 4.0, floor(q.y * 5.5) * 1.7)));
		}
		ALBEDO *= 1.0 - min(marks, 1.0) * 0.10;
		float wet = smoothstep(0.52, 0.66, noise(spot.xz * 1.1 + 3.0) * 0.7 + noise(spot.xz * 5.0) * 0.3) * step(0.9, normalize(cross(dFdx(spot), dFdy(spot))).y * sign(normalize(cross(dFdx(spot), dFdy(spot))).y));
		ALBEDO *= 1.0 - wet * 0.05;
	}
	SPECULAR = 0.35;
}

#include "toon.gdshaderinc"
