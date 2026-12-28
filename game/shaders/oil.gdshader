shader_type spatial;
render_mode depth_draw_always;
// A thin film of oil in the frying pan: the iron shows through, small bubbles run about when it is hot.
uniform float radius = 1.0;
uniform float boil = 0.0;
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float bubble(vec2 q, float key) {
	vec2 cell = floor(q);
	vec2 middle = 0.3 + 0.4 * vec2(hash(cell + key), hash(cell + key + 7.7));
	float r = mix(0.05, 0.28, hash(cell + key + 3.3));
	return (1.0 - smoothstep(0.0, 0.05, abs(distance(fract(q), middle) - r))) * step(0.45, hash(cell + key + 1.9));
}
float height(vec2 p) { return noise(p * 4.0 + vec2(TIME * 0.3, 0.0)) * 0.010 + noise(p * 11.0 - vec2(TIME * 1.1)) * 0.010 * boil; }

void vertex() { spot = VERTEX; }

void fragment() {
	vec2 p = spot.xz;
	float e = 0.012;
	vec3 slope = vec3(height(p) - height(p + vec2(e, 0.0)), e, height(p) - height(p + vec2(0.0, e)));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(slope), 0.0)).xyz);
	float turn = atan(p.y, p.x);
	float shore = 0.90 + 0.05 * sin(turn * 3.0 + 0.7) + 0.03 * sin(turn * 7.0);
	float rim = length(p) / radius;
	float inside = 1.0 - smoothstep(shore - 0.02, shore, rim);
	float lip = smoothstep(shore - 0.09, shore - 0.02, rim) * inside;
	float fizz = max(bubble(p * 8.0, floor(TIME * 4.0)), bubble(p * 15.0, floor(TIME * 5.0 + 0.5))) * boil;
	ALBEDO = mix(vec3(0.62, 0.30, 0.03), vec3(0.95, 0.70, 0.30), max(fizz, lip * 0.5));
	ALPHA = inside * (0.26 + lip * 0.25 + fizz * 0.5);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}

#include "toon.gdshaderinc"
