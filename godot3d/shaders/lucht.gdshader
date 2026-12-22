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
		float punt = exp(-dot(v, v) * 170.0) + 0.35 * step(0.992, s) * exp(-abs(v.x * v.y) * 900.0) * exp(-dot(v, v) * 14.0);
		c += step(0.945, s) * punt * (0.8 + 0.2 * sin(TIME * 0.7 + s * 900.0)) * vec3(0.95, 0.93, 0.82) * (1.0 - wolk);
		float schijf = smoothstep(0.99950, 0.99960, m);
		c = mix(c, vec3(0.96, 0.88, 0.66) * (0.86 + 0.24 * fbm(p * 60.0)), schijf);
		float krans = pow(max(m, 0.0), 420.0) * 0.30 + pow(max(m, 0.0), 45.0) * 0.07;
		c += krans * vec3(0.95, 0.86, 0.62) * (1.0 - schijf);
		c = mix(c, vec3(0.045, 0.075, 0.15) + krans * vec3(0.8, 0.75, 0.6), wolk * 0.55);
	}
	COLOR = c;
}
