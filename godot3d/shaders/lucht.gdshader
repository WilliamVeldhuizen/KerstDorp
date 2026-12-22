// Geschilderde winternacht: inktblauw, met flarden wolk rond de maan.
shader_type sky;
#include "res://shaders/ruis.gdshaderinc"

uniform vec3 boven : source_color = vec3(0.022, 0.035, 0.085);
uniform vec3 horizon : source_color = vec3(0.075, 0.115, 0.215);
uniform vec3 maan = vec3(0.25, 0.09, -0.96);

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, boven, 1.0 - exp(-h * 8.0));
	c += vec3(0.016, 0.016, 0.018) * exp(-h * 12.0);
	if (!AT_CUBEMAP_PASS) {
		vec2 p = vec2(atan(d.x, -d.z), d.y);
		float m = dot(d, normalize(maan));
		float wolk = smoothstep(0.42, 0.72, fbm(vec2(p.x * 3.2 + TIME * 0.004, p.y * 15.0)) + 0.08 * fbm(p * vec2(20.0, 60.0)));
		c *= 0.88 + 0.28 * fbm(vec2(p.x * 9.0, p.y * 50.0));
		vec2 cel = floor(p * 62.0);
		float s = hash21(cel);
		vec2 v = fract(p * 62.0) - 0.5 - (vec2(hash21(cel + 3.0), hash21(cel + 5.0)) - 0.5) * 0.6;
		float punt = exp(-dot(v, v) * mix(420.0, 150.0, pow(hash21(cel + 9.0), 6.0)));
		c += step(0.90, s) * punt * (0.25 + 0.75 * hash21(cel + 11.0)) * (0.8 + 0.2 * sin(TIME * 0.7 + s * 900.0)) * vec3(0.95, 0.93, 0.82) * (1.0 - wolk);
		float schijf = smoothstep(0.99962, 0.99968, m);
		c = mix(c, vec3(1.25, 1.17, 0.98) * (1.0 - 0.42 * smoothstep(0.42, 0.66, fbm(p * 42.0 + 3.0)) - 0.12 * fbm(p * 170.0)), schijf);
		float krans = pow(max(m, 0.0), 420.0) * 0.30 + pow(max(m, 0.0), 60.0) * 0.045;
		c += krans * vec3(0.95, 0.86, 0.62) * (1.0 - schijf);
		c = mix(c, vec3(0.036, 0.062, 0.135) * (0.7 + 0.8 * fbm(vec2(p.x * 7.0 + TIME * 0.004, p.y * 32.0))) + krans * vec3(1.5, 1.35, 1.1), wolk * 0.72);
	}
	COLOR = c;
}
