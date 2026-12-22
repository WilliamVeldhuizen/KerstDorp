// Winternacht: inktblauw, met flarden wolk rond de maan. Voor de lucht zelf en voor de randen in plaat.gdshader.
#include "res://shaders/ruis.gdshaderinc"

uniform vec3 boven : source_color = vec3(0.022, 0.035, 0.085);
uniform vec3 horizon : source_color = vec3(0.075, 0.115, 0.215);
uniform float noorderlicht = 0.0;
uniform vec3 maan_plek = vec3(0.25, 0.09, -0.96);

vec3 lucht(vec3 d, float tijd) {
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(horizon, boven, 1.0 - exp(-h * 6.0));
	vec2 p = vec2(atan(d.x, -d.z), d.y);
	float m = dot(d, normalize(maan_plek));
	// sterren: een paar heldere, veel zwakke
	vec3 sterren = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float maat = i == 0 ? 62.0 : 130.0;
		vec2 cel = floor(p * maat);
		float s = hash21(cel + float(i) * 31.0);
		vec2 v = fract(p * maat) - 0.5 - (vec2(hash21(cel + 3.0), hash21(cel + 5.0)) - 0.5) * 0.6;
		float punt = exp(-dot(v, v) * mix(420.0, 110.0, pow(hash21(cel + 9.0), 6.0)));
		sterren += step(i == 0 ? 0.955 : 0.90, s) * punt * (i == 0 ? 0.25 + 0.9 * hash21(cel + 11.0) : 0.22) * (0.8 + 0.2 * sin(tijd * 0.7 + s * 900.0)) * mix(vec3(1.0, 0.88, 0.72), vec3(0.78, 0.88, 1.0), hash21(cel + 13.0));
	}
	// wolken: kromgetrokken ruis, dicht in het midden, dun aan de rand, van achteren verlicht door de maan
	vec2 q = vec2(p.x * 1.7 + tijd * 0.0022, p.y * 5.2);
	vec2 krom = vec2(fbm(q * 1.3 + 4.0), fbm(q * 1.3 + 9.0)) - 0.5;
	float dik = fbm(q + krom * 1.5) * 0.72 + fbm(q * 3.1 + krom * 2.0 + tijd * 0.002) * 0.28;
	float wolk = smoothstep(0.44, 0.74, dik);
	float rand = smoothstep(0.40, 0.52, dik) * smoothstep(0.80, 0.55, dik);
	float krans = pow(max(m, 0.0), 700.0) * 0.55 + pow(max(m, 0.0), 90.0) * 0.10 + pow(max(m, 0.0), 14.0) * 0.022;
	c += sterren * (1.0 - wolk);
	float schijf = smoothstep(0.99962, 0.99968, m);
	c = mix(c, vec3(1.35, 1.28, 1.10) * (1.0 - 0.42 * smoothstep(0.42, 0.66, fbm(p * 42.0 + 3.0)) - 0.12 * fbm(p * 170.0)), schijf);
	c += krans * vec3(0.80, 0.84, 0.88) * (1.0 - schijf);
	vec3 wk = vec3(0.030, 0.045, 0.085) * (0.7 + 0.7 * dik) + vec3(0.055, 0.075, 0.12) * rand + krans * vec3(1.5, 1.45, 1.35) * (0.35 + 1.3 * rand);
	c = mix(c, wk, wolk * 0.82);
	if (noorderlicht > 0.0) {                    // gordijnen van licht: scherpe onderrand, stralen omhoog
		vec3 gloed = vec3(0.0);
		for (int i = 0; i < 3; i++) {
			float k = float(i);
			float x = p.x + (fbm(vec2(p.x * 3.0 + k * 7.0, tijd * 0.012)) - 0.5) * 0.35;
			float rand_y = -0.035 + 0.030 * k + 0.045 * sin(x * (5.0 + 2.0 * k) + k * 2.1 + tijd * 0.02) + 0.03 * sin(x * 13.0 - tijd * 0.015 + k);
			float hoog = p.y - rand_y;
			float straal = 0.12 + 1.9 * smoothstep(0.25, 0.80, fbm(vec2(x * 75.0 + k * 11.0, tijd * 0.05 + hoog * 3.0))) * smoothstep(0.22, 0.72, fbm(vec2(x * 14.0 - tijd * 0.02, k * 3.0)));
			float g = smoothstep(-0.004, 0.010, hoog) * exp(-max(hoog, 0.0) * (24.0 - 4.0 * k)) * straal * smoothstep(0.34, 0.66, fbm(vec2(x * 3.4 + k * 5.0, tijd * 0.008)));
			gloed += g * mix(vec3(0.05, 0.62, 0.26), vec3(0.30, 0.14, 0.55), smoothstep(0.015, 0.085, hoog)) * (1.0 - 0.25 * k);
		}
		c += gloed * noorderlicht * (1.0 - 0.6 * wolk) * (1.0 - schijf);
	}
	return c;
}
