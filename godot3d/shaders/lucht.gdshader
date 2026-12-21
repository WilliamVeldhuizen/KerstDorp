// Nachtlucht met sterren en een maan.
shader_type sky;

uniform vec3 boven : source_color = vec3(0.01, 0.015, 0.05);
uniform vec3 horizon : source_color = vec3(0.09, 0.11, 0.2);
uniform vec3 maan = vec3(-0.35, 0.42, -0.84);

float hash31(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, boven, pow(h, 0.45));
	if (AT_CUBEMAP_PASS) {
		COLOR = c;
	} else {
		float s = hash31(floor(d * 260.0));
		c += step(0.9965, s) * (0.55 + 0.45 * sin(TIME * 1.7 + s * 300.0)) * smoothstep(0.02, 0.25, d.y) * vec3(0.85, 0.9, 1.0);
		float m = dot(d, normalize(maan));
		c += smoothstep(0.99935, 0.9996, m) * vec3(1.0, 0.96, 0.85) * 2.0;
		c += pow(max(m, 0.0), 300.0) * vec3(0.25, 0.28, 0.36) + pow(max(m, 0.0), 30.0) * vec3(0.03, 0.04, 0.06);
		COLOR = c;
	}
}
