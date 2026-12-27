shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float seed = 0.0;
uniform float strength = 0.7;

float hash(vec2 p) { p = fract(p * vec2(123.34, 345.45)); p += dot(p, p + 34.345); return fract(p.x * p.y); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float sway = (noise(vec2(p.y * 2.2 - TIME * 0.45, seed)) - 0.5) * 1.1 * p.y;
	float width = 0.16 + p.y * 0.38;
	float body = exp(-pow((p.x + sway) / width, 2.0) * 2.2);
	float curl = noise(vec2(p.x * 2.2 + sway * 2.0, p.y * 2.6 - TIME * 0.55) + seed * 5.0);
	ALBEDO = vec3(1.0, 0.98, 0.95);
	ALPHA = body * smoothstep(0.25, 0.85, curl) * smoothstep(0.0, 0.2, p.y) * smoothstep(1.0, 0.35, p.y) * smoothstep(1.0, 0.7, abs(p.x)) * 0.30 * strength;
}
