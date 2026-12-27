shader_type spatial;
// Warm wood: long wavy grain along X, soft year rings, optional planks across Z.
uniform vec3 light_tone : source_color = vec3(0.95, 0.77, 0.52);
uniform vec3 dark_tone : source_color = vec3(0.80, 0.55, 0.32);
uniform float plank = 0.0;
uniform float grain = 1.0;
uniform float gloss = 0.55;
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
		along += row * 7.3;
	}
	float bend = noise(vec2(along * 0.55, across * 1.4)) * 1.3;
	float rings = sin((across * 9.0 + bend * 6.0) * grain) * 0.5 + 0.5;
	float fibre = noise(vec2(along * 3.0, across * 70.0));
	float t = rings * 0.42 + fibre * 0.28 + (tint - 0.5) * 0.45 + 0.08;
	ALBEDO = mix(light_tone, dark_tone, clamp(t, 0.0, 1.0)) * (1.0 - seam * 0.45);
	ROUGHNESS = gloss + fibre * 0.15;
	SPECULAR = 0.35;
}
