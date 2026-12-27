shader_type spatial;
// Soft skin: light wraps around the form and turns rosy where it fades, like real skin does.
uniform float gloss = 0.55;
uniform float shine = 0.12;
varying vec3 spot;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { spot = VERTEX; }

void fragment() {
	// Skin is never one flat colour: faint warm patches and fine pores.
	float patches = noise(spot * 5.0) * 0.6 + noise(spot * 13.0) * 0.4;
	float pores = noise(spot * 70.0);
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(0.92, 0.84, 0.80), vec3(1.05, 1.05, 1.04), patches) * (0.965 + pores * 0.06);
	ROUGHNESS = gloss;
	SPECULAR = shine;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * vec3(1.0, 0.45, 0.32) * edge * 0.18;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + 0.4) / 1.4, 0.0, 1.0);
	vec3 warm = mix(vec3(0.92, 0.62, 0.50), vec3(1.0), smoothstep(0.05, 0.6, wrapped));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrapped * warm * mix(vec3(0.12, 0.05, 0.04), vec3(1.0), ATTENUATION);
	vec3 half_way = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, half_way), 0.0), 28.0) * (0.06 + shine * 0.6) * ATTENUATION;
}
