// Vegetables are painted all the way through: a cut shows the inside that really is at that place.
// A vegetable lies along X from 0 to `span`; `outline` is its radius at 17 even steps.
uniform int kind; // see KINDS in game/produce.gd
uniform float span = 1.0;
uniform float outline[17];
uniform float cooked = 0.0;
uniform float fresh = 0.5; // 0 has lain in the shop for a while, 1 was picked this morning
uniform float red = 0.0; // a red onion, only as decoration
// Dough only: how far it is fried (as Piece.done), how much sugar lies on it, and the ball it swells towards.
uniform float fry = 0.0;
uniform float sugar = 0.0;
uniform vec3 centre;
uniform float ball = 0.0;
uniform float puff = 0.80;
// The knife on its way through: its plane and the height of its edge, as the vegetable itself sees them.
uniform vec4 knife = vec4(0.0);
uniform vec3 sky_way = vec3(0.0, 1.0, 0.0);
uniform float edge = 1000.0;
uniform float dent = 0.0;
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
// A layer of beaten egg: a clear deep yellow at first, then pale and soft, at last browned where it lay on the iron.
vec3 egg(vec2 at, vec3 up_way) {
	float folds = noise(at * 7.0) * 0.6 + noise(at * 17.0) * 0.4;
	vec3 colour = mix(vec3(0.86, 0.46, 0.025), vec3(0.92, 0.66, 0.15), smoothstep(0.10, 0.60, fry + (folds - 0.5) * 0.5));
	colour = mix(colour, vec3(0.95, 0.78, 0.34), smoothstep(0.50, 0.85, folds) * smoothstep(0.3, 0.8, fry) * 0.7);
	colour = mix(colour, vec3(0.70, 0.36, 0.06), smoothstep(0.95, 1.7, fry + (folds - 0.5) * 0.8) * 0.8);
	return mix(colour, vec3(0.20, 0.08, 0.02), smoothstep(1.8, 2.5, fry + (folds - 0.5) * 0.6)) * (0.90 + folds * 0.16);
}
vec3 ripe(vec3 colour) {
	float grey = dot(colour, vec3(0.3, 0.6, 0.1));
	return max(mix(vec3(grey), colour, 0.82 + fresh * 0.36), 0.0) * (0.92 + fresh * 0.16);
}
// The gap that the knife leaves behind: dark inside, with a fresh pale lip on both sides.
vec3 opened(vec3 colour) {
	float off = abs(dot(rest, knife.xyz) - knife.w);
	float above = smoothstep(-0.01, 0.02, dot(rest, sky_way) - edge);
	colour = mix(colour, min(colour * 1.7 + 0.05, vec3(1.0)), smoothstep(0.034, 0.018, off) * above * 0.7);
	return mix(colour, colour * 0.10, smoothstep(0.015, 0.007, off) * above);
}
void vertex() {
	rest = VERTEX;
	if (dent > 0.0) { // the skin bends in before it gives in
		float off = dot(VERTEX, knife.xyz) - knife.w;
		float fall = dent * exp(-off * off * 38.0) * smoothstep(-0.15, 0.40, dot(NORMAL, sky_way));
		VERTEX -= sky_way * fall;
		NORMAL = normalize(NORMAL - knife.xyz * off * fall * 60.0);
	}
	if (ball > 0.0) {
		float swell = smoothstep(0.05, 0.75, fry) * puff;
		vec3 way = VERTEX - centre;
		float far = max(length(way), 0.001);
		VERTEX = centre + way * mix(1.0, ball / far, swell);
		if (kind == 13) { // folds of soft egg
			VERTEX += way / far * (noise(rest.xz * 9.0 + rest.y * 14.0) - 0.5) * 0.06 * swell / puff;
		}
		NORMAL = normalize(mix(NORMAL, way / far, min(swell * 1.2, 1.0)));
	}
}
