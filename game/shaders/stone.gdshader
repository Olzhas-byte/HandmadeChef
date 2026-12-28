shader_type spatial;
// The worktop: dark honed stone with faint clouds, a few pale specks and smudges that catch the light.
uniform vec3 tone : source_color = vec3(0.22, 0.19, 0.17);
uniform float matt = 0.0; // 1: raw concrete, for a flower pot
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { spot = VERTEX; }

void fragment() {
	vec2 p = spot.xz + spot.y;
	float cloud = noise(p * 0.9) * 0.5 + noise(p * 2.7) * 0.3 + noise(p * 8.0) * 0.2;
	float grain = noise(p * 60.0);
	float speck = smoothstep(0.83, 0.95, noise(p * 34.0)) * 0.5;
	ALBEDO = tone * (0.62 + cloud * 0.75) * (0.88 + grain * 0.24) + tone * vec3(1.1, 0.95, 0.8) * speck * 0.5;
	float smudge = noise(p * 1.7 + 6.0) * 0.6 + noise(p * 6.0) * 0.4;
	ROUGHNESS = 0.26 + smudge * 0.26 + grain * 0.06;
	ROUGHNESS = mix(ROUGHNESS, 0.85, matt);
	SPECULAR = mix(0.55, 0.25, matt);
}
