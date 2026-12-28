shader_type spatial;
// Soft skin: light wraps around the form and turns rosy where it fades, like real skin does.
uniform float gloss = 0.55;
uniform float shine = 0.16;
varying vec3 spot;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { spot = VERTEX; }

// Colour comes with the corners (linear light). UV: folds over a joint. UV2: across and along the nail.
void fragment() {
	float patches = noise(spot * 6.0) * 0.6 + noise(spot * 15.0) * 0.4;
	float pores = noise(spot * 95.0);
	float mesh_lines = noise(spot * vec3(46.0, 46.0, 22.0)) * 0.6 + noise(spot * vec3(24.0, 60.0, 60.0)) * 0.4;
	float s = (UV.x - 0.5) / 4.0 + (noise(spot * 24.0) - 0.5) * 0.016;
	float fold = exp(-pow(s / 0.0055, 2.0)) + 0.8 * exp(-pow((s - 0.024) / 0.0045, 2.0)) + 0.8 * exp(-pow((s + 0.024) / 0.0045, 2.0)) + 0.4 * exp(-pow((s - 0.046) / 0.004, 2.0));
	fold *= UV.y * mix(0.55, 1.1, noise(spot * 30.0));
	// The nail: a rounded plate with a pale moon at its root and a pale free edge.
	float across = abs(UV2.x);
	float root = 0.47 + 0.10 * across * across;
	float plate = smoothstep(0.80, 0.72, across) * smoothstep(root - 0.025, root + 0.025, UV2.y) * smoothstep(0.35, 0.65, COLOR.a);
	float rim = plate * (1.0 - smoothstep(0.0, 0.09, min(0.80 - across, UV2.y - root)));
	vec3 colour = COLOR.rgb * mix(vec3(0.90, 0.84, 0.82), vec3(1.07, 1.08, 1.08), patches) * (0.94 + pores * 0.07 + mesh_lines * 0.05);
	colour *= mix(vec3(1.0), vec3(0.62, 0.45, 0.40), clamp(fold, 0.0, 1.0) * 0.38);
	vec3 plate_tone = mix(vec3(0.66, 0.36, 0.28), vec3(0.72, 0.50, 0.42), smoothstep(root + 0.12, root + 0.04, UV2.y));
	plate_tone = mix(plate_tone, vec3(0.78, 0.66, 0.56), smoothstep(0.93, 0.96, UV2.y + 0.05 * across * across));
	colour = mix(colour, plate_tone * (0.7 + 0.3 * COLOR.r / 0.55), plate);
	colour *= 1.0 - rim * 0.28;
	ALBEDO = colour;
	NORMAL = normalize(NORMAL + vec3(dFdx(pores * 0.5 + mesh_lines - fold * 2.0), dFdy(pores * 0.5 + mesh_lines - fold * 2.0), 0.0) * 0.16 * (1.0 - plate));
	ROUGHNESS = mix(gloss - patches * 0.08, 0.22, plate);
	SPECULAR = mix(shine, 0.40, plate);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * vec3(1.0, 0.55, 0.42) * edge * 0.14;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + 0.28) / 1.28, 0.0, 1.0);
	vec3 warm = mix(vec3(0.90, 0.60, 0.50), vec3(1.0), smoothstep(0.05, 0.6, wrapped));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrapped * warm * mix(vec3(0.12, 0.05, 0.04), vec3(1.0), ATTENUATION);
	vec3 half_way = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, half_way), 0.0), 34.0) * (0.10 + shine * 0.7) * ATTENUATION;
}
