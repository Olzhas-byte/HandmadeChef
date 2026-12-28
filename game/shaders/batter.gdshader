shader_type spatial;
// Batter that turns into a pancake. The side on the iron browns, bubbles come up through the wet one and leave holes.
uniform float below = 0.0; // how far each side is baked, as Pancake.sides
uniform float above = 0.0;
uniform float turned = 0.0;
uniform float seed = 0.0;
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { spot = VERTEX; }

void fragment() {
	vec2 at = spot.xz * 1.0 + seed;
	float up = smoothstep(0.35, 0.75, spot.y / 0.105);
	float baked = mix(below, above, up);
	float mottled = noise(at * 4.0) * 0.55 + noise(at * 10.0) * 0.30 + noise(at * 24.0) * 0.15;
	float edge = length(spot.xz);
	float t = baked + (mottled - 0.5) * 0.55 * smoothstep(0.15, 0.6, baked);
	vec3 colour = mix(vec3(0.90, 0.74, 0.44), vec3(0.93, 0.80, 0.54), smoothstep(0.05, 0.28, baked));
	vec3 crust = mix(vec3(0.90, 0.60, 0.22), vec3(0.76, 0.36, 0.075), smoothstep(0.55, 1.15, t));
	crust = mix(crust, vec3(0.42, 0.14, 0.025), smoothstep(1.25, 1.75, t));
	crust = mix(crust, vec3(0.10, 0.035, 0.015), smoothstep(1.8, 2.4, t));
	// The very rim never lies on the iron and stays pale.
	float pale = smoothstep(0.90, 0.985, edge + (mottled - 0.5) * 0.06);
	colour = mix(colour, crust, smoothstep(0.30, 0.60, t) * (1.0 - pale * 0.75));
	float side = 1.0 - smoothstep(0.0, 0.30, abs(spot.y / 0.105 - 0.5));
	colour = mix(colour, vec3(0.94, 0.80, 0.50), side * smoothstep(0.95, 0.99, edge) * smoothstep(0.1, 0.3, max(below, above)) * (1.0 - smoothstep(1.5, 2.2, t)));
	// Bubbles: more and more of them while the side below bakes.
	vec2 cell = floor(at * 7.0);
	vec2 middle = 0.25 + 0.5 * vec2(hash(cell + 1.7), hash(cell + 8.1));
	float size = mix(0.08, 0.20, hash(cell + 3.3));
	float away = distance(fract(at * 7.0), middle);
	float when = 0.35 + 0.55 * hash(cell + 5.5);
	float hole = smoothstep(size, size - 0.05, away) * smoothstep(when, when + 0.12, below) * up * (1.0 - turned) * smoothstep(0.97, 0.85, edge);
	float lip = smoothstep(0.05, 0.0, abs(away - size)) * smoothstep(when, when + 0.12, below) * up * (1.0 - turned) * smoothstep(0.97, 0.85, edge);
	colour = mix(colour, vec3(0.66, 0.42, 0.17), hole * 0.8);
	colour = mix(colour, vec3(1.0, 0.92, 0.72), lip * 0.45);
	ALBEDO = colour;
	ROUGHNESS = mix(0.10, 0.52, smoothstep(0.12, 0.30, baked));
	SPECULAR = 0.40;
	EMISSION = colour * 0.06;
}

#include "toon.gdshaderinc"
