shader_type sky;
// Never seen directly: it is what steel, enamel and soup reflect. A dim warm room,
// a blue window behind on the left, bulbs above and a wide soft lamp over the table.
vec3 lamp(vec3 d, vec3 way, float size, vec3 colour) {
	return colour * smoothstep(cos(size * 1.6), cos(size), dot(d, normalize(way)));
}

void sky() {
	vec3 d = EYEDIR;
	vec3 colour = mix(vec3(0.20, 0.13, 0.09), vec3(0.30, 0.17, 0.09), smoothstep(-0.2, 0.55, d.y));
	colour += vec3(0.40, 0.18, 0.06) * smoothstep(0.35, 0.0, abs(d.y - 0.22));
	// The bright room behind the cook: steel turned to us is silver, not black.
	colour += vec3(0.42, 0.38, 0.35) * smoothstep(-0.25, 0.9, d.z) * smoothstep(-1.4, -0.3, d.y);
	vec3 way = normalize(vec3(-0.75, 0.42, -0.62));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way));
	vec2 q = vec2(dot(d, side), dot(d, cross(way, side))) / max(dot(d, way), 0.001);
	float pane = step(0.0, dot(d, way)) * smoothstep(0.46, 0.40, abs(q.x)) * smoothstep(0.36, 0.30, abs(q.y));
	pane *= smoothstep(0.01, 0.04, abs(abs(q.x) - 0.15)) * smoothstep(0.01, 0.04, abs(q.y));
	colour += vec3(0.42, 0.62, 1.0) * pane * 1.5;
	colour += lamp(d, vec3(-0.25, 0.95, -0.35), 0.30, vec3(3.2, 2.2, 1.25));
	colour += lamp(d, vec3(0.65, 0.55, -0.75), 0.07, vec3(9.0, 5.2, 2.0));
	colour += lamp(d, vec3(0.15, 0.45, -1.0), 0.06, vec3(9.0, 5.2, 2.0));
	colour += lamp(d, vec3(-0.35, 0.5, -1.0), 0.05, vec3(9.0, 5.2, 2.0));
	colour += lamp(d, vec3(0.9, 0.5, 0.5), 0.22, vec3(1.5, 0.95, 0.55));
	COLOR = colour;
}
