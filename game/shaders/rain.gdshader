shader_type spatial;
render_mode unshaded, shadows_disabled;
// The window of the counter at night: the painted street seen through drops that sit on the glass and run down it.
uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform float aspect = 2.0;
uniform float bright = 1.0;
// Somebody goes by outside: place across the window, a little up and down, how dark. All blurred by the wet glass.
uniform vec3 passer = vec3(0.0);
uniform float hat = 0.0;
// A spoon that somebody has drawn on the wet glass with a finger, 0 to 1: how much of it.
uniform float drawn = 0.0;
// 1: snow falls instead of rain, and only a few melted drops are left on the glass.
uniform float snow = 0.0;

vec3 hash3(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// Small drops that sit still, dry up and come again. xy: how the drop bends the view, z: how much of a drop is here.
vec3 sitting(vec2 p, float size) {
	p *= size;
	vec2 cell = floor(p);
	vec3 n = hash3(cell + size);
	vec2 q = fract(p) - 0.5 - (n.xy - 0.5) * 0.6;
	float life = fract(TIME * 0.05 + n.z);
	float r = mix(0.08, 0.30, fract(n.z * 17.0)) * smoothstep(0.0, 0.08, life) * smoothstep(1.0, 0.7, life);
	float d = length(q * vec2(1.0, 0.85));
	return vec3(q / max(r, 0.01), 1.0) * smoothstep(r, r * 0.75, d) * step(0.45, fract(n.x * 7.0));
}

// Heavy drops that run down in jerks and leave a wet trail with beads.
vec3 running(vec2 p, float size, out float trail) {
	p.x *= size;
	float column = floor(p.x);
	vec3 n = hash3(vec2(column, size));
	float t = TIME * mix(0.05, 0.12, n.x) + n.y * 7.0;
	float fall = t + 0.05 * sin(t * 9.0) + 0.03 * sin(t * 23.0 + n.z * 6.0);
	float y = fract(p.y * 0.8 - fall + n.z);
	float x = fract(p.x) - 0.5 - 0.22 * sin(p.y * 9.0 + n.z * 20.0) * (0.4 + 0.6 * n.y);
	vec2 q = vec2(x, (y - 0.12) * size / 0.8);
	float r = mix(0.12, 0.20, n.z);
	float head = smoothstep(r, r * 0.75, length(q * vec2(1.0, 0.7)));
	trail = smoothstep(0.10, 0.02, abs(x)) * smoothstep(0.12, 0.16, y) * smoothstep(0.75, 0.15, y) * step(0.35, n.x);
	vec2 b = vec2(x, fract(p.y * size * 1.6) - 0.5);
	float bead = smoothstep(0.10, 0.07, length(b)) * trail * step(0.4, hash3(vec2(column, floor(p.y * size * 1.6))).x);
	head *= step(0.35, n.x);
	return vec3(q / r, 1.0) * head + vec3(b / 0.10, 1.0) * bead;
}

// Soft flakes that sway on their way down, the near ones bigger and faster.
float flakes(vec2 p) {
	float all = 0.0;
	for (int i = 0; i < 4; i++) {
		float size = mix(22.0, 7.0, float(i) / 3.0);
		float speed = mix(0.05, 0.13, float(i) / 3.0);
		vec2 q = p * size;
		q.y += TIME * speed * size;
		q.x += float(i) * 3.7;
		vec2 cell = floor(q);
		vec3 n = hash3(cell + size);
		vec2 at = fract(q) - 0.5 - (n.xy - 0.5) * 0.55 - vec2(0.16 * sin(TIME * (0.6 + n.z) + n.x * 20.0), 0.0);
		float r = mix(0.05, 0.13, n.z);
		all += smoothstep(r, r * 0.35, length(at)) * step(0.42, n.x) * mix(0.55, 0.95, float(i) / 3.0);
	}
	return clamp(all, 0.0, 1.0);
}

float shade_of(vec2 uv) {
	vec2 q = vec2((uv.x - passer.x) * aspect, uv.y - 0.40 + passer.y);
	// Head, shoulders and a long coat.
	float head = smoothstep(0.075, 0.030, length(q * vec2(1.15, 0.9)));
	float brim = smoothstep(0.030, 0.0, length(max(abs(q - vec2(0.0, -0.035)) - vec2(0.075, 0.004), 0.0))) * hat;
	float wide = mix(0.085, 0.155, smoothstep(0.03, 0.19, q.y)) + 0.05 * smoothstep(0.24, 0.9, q.y);
	float coat = smoothstep(wide + 0.035, wide - 0.035, abs(q.x)) * smoothstep(0.035, 0.095, q.y);
	float neck = smoothstep(0.046, 0.026, abs(q.x)) * smoothstep(0.0, 0.04, q.y) * smoothstep(0.20, 0.12, q.y);
	return clamp(max(max(head, brim), max(coat, neck)), 0.0, 1.0) * passer.z;
}

float spoon_at(vec2 uv) {
	vec2 q = (uv - vec2(0.685, 0.47)) * vec2(aspect, 1.0);
	q = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * q;
	q.x += 0.004 * sin(q.y * 60.0);
	// Its bowl above, then the long handle.
	float bowl = abs(length((q - vec2(0.0, -0.085)) * vec2(1.35, 1.0)) - 0.048);
	float handle = length(vec2(q.x, q.y - clamp(q.y, -0.036, 0.13)));
	float line = min(bowl, handle);
	return smoothstep(0.0105, 0.0060, line) * step(q.y, mix(-0.15, 0.16, drawn)) * step(0.001, drawn);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	float a;
	float b;
	vec3 drop = sitting(p, 26.0) + sitting(p + 3.7, 48.0) * 0.8;
	vec3 big = running(p, 11.0, a) + running(p + 0.37, 19.0, b);
	drop = mix(drop * (1.0 - max(a, b)), big, clamp(big.z, 0.0, 1.0));
	drop *= 1.0 - snow * 0.9;
	a *= 1.0 - snow;
	b *= 1.0 - snow;
	float wet = clamp(drop.z, 0.0, 1.0);
	vec2 look = UV + vec2(-drop.x / aspect, drop.y) * 0.13 * wet;
	vec3 colour = texture(picture, clamp(look, 0.0, 1.0)).rgb;
	if (snow > 0.0) {
		// The air itself is lighter, and it lies on the ledge of the window.
		colour = mix(colour, vec3(0.20, 0.25, 0.38), 0.16 * snow);
		colour = mix(colour, vec3(0.62, 0.70, 0.88), flakes(p) * snow * 0.85);
	}
	float shade = shade_of(look);
	// The neon over the door catches the edge of whoever stands there.
	colour = colour * (1.0 - 0.92 * shade) + vec3(0.95, 0.42, 0.24) * pow(4.0 * shade * (1.0 - shade), 2.0) * 0.30;
	// A drop gathers light at its lower side and is dark at its upper rim.
	float lit = clamp(0.5 - drop.y * 0.5, 0.0, 1.0);
	colour *= mix(1.0, mix(0.45, 1.75, lit), wet);
	colour += vec3(0.05, 0.07, 0.11) * wet * lit;
	colour *= 1.0 + max(a, b) * 0.18 * (1.0 - wet);
	// Where the finger went the glass is clear and catches the neon.
	colour = mix(colour, colour * 0.5 + vec3(1.0, 0.72, 0.42) * 0.75, spoon_at(UV));
	float glow = max(colour.r, colour.g);
	ALBEDO = colour * bright * mix(0.8, 1.7, smoothstep(0.5, 1.0, glow));
}
