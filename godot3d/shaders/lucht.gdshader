// Winternacht: diepblauw met een warme gloed boven het dorp, sterren en een maan.
shader_type sky;

uniform vec3 boven : source_color = vec3(0.04, 0.07, 0.20);
uniform vec3 horizon : source_color = vec3(0.17, 0.22, 0.46);
uniform vec3 maan = vec3(0.25, 0.09, -0.96);

float hash31(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, boven, 1.0 - exp(-h * 9.0));
	c += vec3(0.07, 0.035, 0.03) * exp(-h * 14.0);
	if (!AT_CUBEMAP_PASS) {
		vec3 q = d * 170.0;
		float s = hash31(floor(q));
		float punt = smoothstep(0.45, 0.1, length(fract(q) - 0.5));
		c += step(0.985, s) * punt * (0.6 + 0.4 * sin(TIME * 1.5 + s * 900.0)) * vec3(0.9, 0.95, 1.0) * 1.2;
		float m = dot(d, normalize(maan));
		c = mix(c, vec3(1.0, 0.93, 0.74) * 1.1, smoothstep(0.99945, 0.99960, m));
		c += pow(max(m, 0.0), 500.0) * vec3(0.30, 0.28, 0.26) + pow(max(m, 0.0), 40.0) * vec3(0.05, 0.06, 0.09);
	}
	COLOR = c;
}
