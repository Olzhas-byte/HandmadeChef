shader_type spatial;
render_mode depth_draw_always;
// The white of a fried egg: clear at first, then white from the outside in, at last brown lace round the edge.
uniform float done = 0.0;
// Where the fork has been: x, z and how wide. `lump` is the other way round: only what lies on the fork is drawn.
uniform vec3 bites[3];
uniform int bitten = 0;
uniform vec3 lump = vec3(0.0);
varying vec3 spot;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { spot = VERTEX; }

void fragment() {
	float edge = UV.x; // 0 in the middle, 1 at the rim
	float lumps = noise(spot.xz * 14.0);
	float torn = (lumps - 0.5) * 0.09;
	float lip = 1.0;
	for (int i = 0; i < bitten; i++) {
		float away = distance(spot.xz, bites[i].xy) - bites[i].z + torn;
		if (away < 0.0) discard;
		lip = min(lip, away / 0.03);
	}
	if (lump.z > 0.0 && distance(spot.xz, lump.xy) > lump.z + torn) discard;
	float set = smoothstep(0.75, 1.0, done * 1.5 + edge * 0.45 + lumps * 0.12);
	vec3 colour = mix(vec3(0.80, 0.70, 0.42), vec3(0.70, 0.665, 0.595), set);
	float lace = smoothstep(0.74, 1.0, edge + (lumps - 0.5) * 0.30) * smoothstep(0.55, 1.2, done);
	colour = mix(colour, vec3(0.55, 0.24, 0.05), lace * 0.85);
	colour = mix(colour, vec3(0.16, 0.06, 0.02), smoothstep(1.7, 2.5, done) * smoothstep(0.3, 0.9, edge + lumps * 0.3));
	colour *= mix(0.72, 1.0, lip);
	ALPHA = mix(0.42, 1.0, set) * smoothstep(1.0, 0.965, edge);
	// Small dents and blisters, so that the white is not a flat sheet.
	float dent = noise(spot.xz * 9.0) + noise(spot.xz * 23.0) * 0.4;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dFdx(dent), 0.0, dFdy(dent), 0.0)).xyz * 1.6 * set);
	colour *= 0.86 + 0.14 * dent;
	ROUGHNESS = mix(0.06, 0.30, set) + lumps * 0.08;
	SPECULAR = 0.5;
	ALBEDO = colour;
}

#include "toon.gdshaderinc"
