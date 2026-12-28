shader_type spatial;
// White cook's jacket: a fine weave and light that sinks in.
uniform vec3 tone : source_color = vec3(0.60, 0.56, 0.57);

uniform vec2 knit = vec2(0.0); // stitches across and along: a woollen thing
uniform float stripes = 0.0; // 1: a kitchen towel with red lines
varying vec3 spot;

void vertex() { spot = VERTEX; }

void fragment() {
	vec2 w = UV * vec2(900.0, 700.0);
	float weave = sin(w.x) * sin(w.y);
	float fade = 1.0 - smoothstep(0.3, 1.5, max(fwidth(w.x), fwidth(w.y)));
	ALBEDO = tone * (1.0 + weave * 0.05 * fade);
	if (knit.x > 0.0) {
		// Rows of small slanted loops, two to a stitch.
		vec2 q = UV * knit;
		float side = abs(fract(q.x) - 0.5) * 2.0;
		float row = fract(q.y + side * 0.55);
		float loop = sin(row * 3.14159) * (1.0 - 0.75 * pow(abs(side - 0.5) * 2.0, 3.0));
		float near = 1.0 - smoothstep(0.35, 0.9, max(fwidth(q.x), fwidth(q.y)));
		ALBEDO *= mix(1.0, 0.62 + 0.55 * loop, near);
		NORMAL = normalize(NORMAL - vec3(dFdx(loop), dFdy(loop), 0.0) * 0.55 * near);
	}
	if (stripes > 0.0) {
		vec2 q = abs(fract(spot.xz * vec2(1.55, 1.75) + vec2(0.23, 0.35)) - 0.5);
		float wide = 1.0 - smoothstep(0.045, 0.055, min(q.x, q.y));
		vec2 r = abs(q - 0.085);
		float thin = 1.0 - smoothstep(0.008, 0.014, min(r.x, r.y));
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.035, 0.03), max(wide * 0.75, thin * 0.8));
		float thread = sin(spot.x * 260.0) * sin(spot.z * 260.0);
		ALBEDO *= 1.0 + thread * 0.05;
	}
	ROUGHNESS = 0.92;
	SPECULAR = 0.15;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = tone * vec3(0.9, 0.75, 0.7) * edge * 0.10;
}

void light() {
	float wrapped = clamp((dot(NORMAL, LIGHT) + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrapped * mix(vec3(0.10, 0.07, 0.07), vec3(1.0), ATTENUATION);
}
