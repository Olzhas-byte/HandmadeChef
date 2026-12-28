shader_type spatial;
// Soft skin: light wraps around the form and turns rosy where it fades, like real skin does.
uniform float gloss = 0.55;
uniform float shine = 0.16;
uniform vec3 young = vec3(0.90, 0.585, 0.465);
uniform vec3 old = vec3(0.74, 0.50, 0.375);
uniform float age = 0.0; // 1: thin old skin with spots and more lines
uniform vec3 nail = vec3(1.0, 0.66, 0.56);
uniform vec4 polish : source_color = vec4(0.0); // of the nails; alpha 0: none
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
	float across = abs(UV2.x);
	float root = 0.47 + 0.10 * across * across;
	float plate = smoothstep(0.80, 0.76, across) * smoothstep(root - 0.012, root + 0.012, UV2.y) * smoothstep(0.35, 0.65, COLOR.a);
	float rim = plate * (1.0 - smoothstep(0.03, 0.06, min(0.80 - across, UV2.y - root)));
	// Clean skin: no pores and no veins, only a blush where the painted skin is redder.
	float blush = smoothstep(1.7, 2.6, COLOR.r / max(COLOR.g, 0.01));
	vec3 colour = mix(young, old, age);
	colour = mix(colour, colour * vec3(1.0, 0.80, 0.76), blush * mix(0.45, 0.10, age));
	float s = (UV.x - 0.5) / 4.0;
	float fold = exp(-pow(s / 0.0045, 2.0)) * UV.y;
	colour *= mix(vec3(1.0), vec3(0.80, 0.58, 0.52), fold * mix(0.25, 0.8, age));
	colour = mix(colour, mix(nail, colour, age * 0.5), plate);
	colour = mix(colour, nail * vec3(1.0, 1.36, 1.5), plate * smoothstep(0.93, 0.95, UV2.y + 0.05 * across * across));
	colour = mix(colour, polish.rgb, plate * polish.a);
	colour *= mix(vec3(1.0), vec3(0.90, 0.74, 0.70), rim);
	ALBEDO = colour;
	ROUGHNESS = mix(0.9, 0.6, plate);
}

#include "toon.gdshaderinc"
