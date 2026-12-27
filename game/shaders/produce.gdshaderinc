// Vegetables are painted all the way through: a cut shows the inside that really is at that place.
// A vegetable lies along X from 0 to `span`; `outline` is its radius at 17 even steps.
uniform int kind; // see KINDS in game/produce.gd
uniform float span = 1.0;
uniform float outline[17];
uniform float cooked = 0.0;
varying vec3 rest;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0); float b = hash(i.x + 1.0 + i.y * 57.0);
	float c = hash(i.x + (i.y + 1.0) * 57.0); float d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float outer(float x) {
	float t = clamp(x / span, 0.0, 1.0) * 16.0;
	int i = int(min(floor(t), 15.0));
	return max(mix(outline[i], outline[i + 1], t - float(i)), 0.02);
}
void vertex() { rest = VERTEX; }
