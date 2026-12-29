// Shared by everything a street lamp lights, so its parts flicker together.

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// custom.r: 0 = steady, 0.5 = faulty, 1 = dead. custom.g: per-lamp phase.
float lamp_power(vec4 custom, float time) {
	if (custom.r > 0.75) {
		return 0.0;
	}
	if (custom.r < 0.25) {
		return 1.0;
	}
	float burst = step(0.6, hash1(floor(time * 0.7 + custom.g * 19.0)));
	float stutter = step(0.5, hash1(floor(time * 14.0 + custom.g * 53.0)));
	return mix(1.0, mix(0.08, 1.0, stutter), burst);
}

// The window fog is drawn before these additive effects, so they fade themselves.
float haze(float view_distance) {
	return exp(-0.004 * view_distance);
}
