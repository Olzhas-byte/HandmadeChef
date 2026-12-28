// Drawn like an anime: a thing is either in the light or in the shade, with one clean step between them.
void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.02, 0.09, facing);
	if (LIGHT_IS_DIRECTIONAL) {
		lit *= smoothstep(0.40, 0.62, ATTENUATION);
		float mirror = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
		float spark = smoothstep(0.0, 0.004, mirror - mix(0.9975, 0.975, ROUGHNESS));
		SPECULAR_LIGHT += LIGHT_COLOR / PI * spark * lit * (1.0 - smoothstep(0.30, 0.50, ROUGHNESS)) * 0.9;
	} else {
		lit *= ATTENUATION;
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
