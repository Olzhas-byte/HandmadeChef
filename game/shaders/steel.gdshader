shader_type spatial;
// Brushed kitchen steel: reflects the warm room softly, with fine lines, smudges and wear.
uniform vec3 tone : source_color = vec3(0.62, 0.60, 0.58);
uniform float rough = 0.34;
uniform float brushing = 1.0;
uniform float metal = 0.85;
uniform float hammered = 0.0; // 1: dents on the upper half of a forged blade
uniform vec2 along = vec2(1.0, 0.0);
varying vec3 spot;
varying vec3 face;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { spot = VERTEX; face = NORMAL; }

void fragment() {
	vec2 p = abs(face.y) > 0.6 ? spot.xz : (abs(face.x) > 0.6 ? spot.zy : spot.xy);
	float u = dot(p, along);
	float v = dot(p, vec2(-along.y, along.x));
	float lines = noise(vec2(u * 2.0, v * 160.0)) * 0.6 + noise(vec2(u * 5.0, v * 380.0)) * 0.4;
	float smudge = noise(p * 1.3 + 4.0) * 0.6 + noise(p * 4.1) * 0.4;
	ALBEDO = tone * (1.0);
	if (hammered > 0.0) {
		vec2 q = spot.zy * vec2(15.0, 17.0);
		vec2 cell = floor(q);
		float near = 9.0;
		for (int i = -1; i <= 1; i++) { for (int j = -1; j <= 1; j++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 at = c + 0.2 + 0.6 * vec2(hash(c), hash(c + 5.3));
			near = min(near, distance(q, at));
		} }
		float upper = smoothstep(-0.10, -0.03, spot.y) * hammered;
		NORMAL = normalize(NORMAL + vec3(dFdx(near), dFdy(near), 0.0) * 1.1 * upper);
		ALBEDO *= mix(1.12, 0.62 + near * 0.35, upper);
	}
	// Drawn metal: a pale band where it mirrors the lamp, a cool one below.
	vec3 back = reflect(-VIEW, NORMAL);
	float sheen = back.y + back.x * 0.35;
	ALBEDO = tone * mix(0.62, 0.90, smoothstep(-0.18, -0.12, sheen)) * mix(1.0, 1.25, smoothstep(0.42, 0.47, sheen) * smoothstep(0.86, 0.81, sheen));
	METALLIC = 0.0;
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}

#include "toon.gdshaderinc"
