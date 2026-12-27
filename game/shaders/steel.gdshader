shader_type spatial;
// Brushed kitchen steel: reflects the warm room softly, with fine lines, smudges and wear.
uniform vec3 tone : source_color = vec3(0.62, 0.60, 0.58);
uniform float rough = 0.34;
uniform float brushing = 1.0;
uniform float metal = 0.85;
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
	ALBEDO = tone * (0.90 + (lines - 0.5) * 0.22 * brushing) * (0.92 + smudge * 0.12);
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (lines - 0.5) * 0.16 * brushing + (smudge - 0.5) * 0.16, 0.04, 1.0);
	SPECULAR = 0.5;
}
