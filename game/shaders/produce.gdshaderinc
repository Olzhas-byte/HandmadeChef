// Vegetables are painted all the way through: a cut shows the inside that really is at that place.
// A vegetable lies along X from 0 to `span`; `outline` is its radius at 17 even steps.
uniform int kind; // see KINDS in game/produce.gd
uniform float span = 1.0;
uniform float outline[17];
uniform float cooked = 0.0;
uniform float red = 0.0; // a red onion, only as decoration
// Dough only: how far it is fried (as Piece.done), how much sugar lies on it, and the ball it swells towards.
uniform float fry = 0.0;
uniform float sugar = 0.0;
uniform vec3 centre;
uniform float ball = 0.0;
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
// The crust: pale, golden, dark; sugar stays on what looks up.
vec3 crust(vec3 up_way, float spots, float fine) {
	float t = fry + (spots - 0.5) * 0.35 * smoothstep(0.1, 0.6, fry);
	vec3 colour = mix(vec3(0.86, 0.75, 0.55), vec3(0.80, 0.50, 0.17), smoothstep(0.15, 0.75, t));
	colour = mix(colour, vec3(0.58, 0.25, 0.045), smoothstep(0.75, 1.5, t));
	colour = mix(colour, vec3(0.13, 0.05, 0.02), smoothstep(1.7, 2.5, t));
	float dust = smoothstep(0.45, 1.25, up_way.y + (fine - 0.5) * 0.55 + (spots - 0.5) * 0.7) * sugar;
	return mix(colour * (0.93 + fine * 0.12), vec3(0.80, 0.77, 0.73), dust * 0.75);
}
void vertex() {
	rest = VERTEX;
	if (ball > 0.0) {
		float swell = smoothstep(0.05, 0.75, fry) * 0.80;
		vec3 way = VERTEX - centre;
		float far = max(length(way), 0.001);
		VERTEX = centre + way * mix(1.0, ball / far, swell);
		NORMAL = normalize(mix(NORMAL, way / far, min(swell * 1.2, 1.0)));
	}
}
