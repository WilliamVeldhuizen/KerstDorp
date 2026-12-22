// Sneeuw in gouache: koel in de schaduw, room in het licht, met het spoor van de slee, een platgelopen
// plein waar de keien doorheen komen, en voetstappen.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

uniform vec4 baan = vec4(0.0, 7.6, 8.0, 4.8);     // midden x, midden z, straal x, straal z (0 = geen)
uniform float keien = 1.0;
varying vec3 wp;
varying vec3 wn;

float bult(vec2 p) { return fbm(p * 0.5) * 0.55 + fbm(p * 1.9) * 0.16 + fbm(p * 5.0) * 0.03; }

float tot_baan(vec2 p) {
	if (baan.z < 0.1) return 99.0;
	vec2 q = (p - baan.xy) / baan.zw;
	float l = max(length(q), 0.001);
	return (l - 1.0) * l / max(length(q / baan.zw), 0.001);
}

// voetstappen: in elk vakje kans op een paar stappen in een eigen richting
float stappen(vec2 p) {
	vec2 cel = floor(p / 1.5);
	float h = hash21(cel);
	float r = hash21(cel + 7.0) * 6.283;
	vec2 q = (fract(p / 1.5) - 0.5) * 1.5;
	q = vec2(q.x * cos(r) + q.y * sin(r), q.y * cos(r) - q.x * sin(r));
	float s = 0.0;
	for (int i = -1; i <= 1; i++) {
		vec2 v = q - vec2(float(i) * 0.42, (abs(float(i)) - 0.5) * 0.24);
		s = max(s, smoothstep(1.0, 0.55, length(v / vec2(0.17, 0.085))));
	}
	return s * step(0.42, h);
}

float hoogte(vec2 p) {
	float d = abs(tot_baan(p));
	float spoor = smoothstep(0.12, 0.05, abs(d - 0.42)) * 0.07 + smoothstep(1.1, 0.5, d) * 0.05;
	return bult(p) - spoor - stappen(p) * 0.045;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	float e = 0.05;
	float h = hoogte(p);
	vec3 n = normalize(normalize(wn) + vec3(h - hoogte(p + vec2(e, 0.0)), 0.0, h - hoogte(p + vec2(0.0, e))) / e * 0.42);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float toets = fbm(vec2(p.x * 0.55 + p.y * 0.2, p.y * 1.5));
	vec3 c = mix(vec3(0.62, 0.71, 0.86), vec3(0.95, 0.94, 0.91), smoothstep(0.28, 0.62, toets));
	float d = abs(tot_baan(p));
	c = mix(c, vec3(0.50, 0.55, 0.66), smoothstep(1.2, 0.4, d) * 0.4);
	float plein = smoothstep(23.0, 18.0, abs(p.x)) * smoothstep(-1.5, 0.3, p.y) * smoothstep(17.0, 11.0, p.y) * keien;
	float open = plein * smoothstep(0.50, 0.66, fbm(p * 0.62 + 11.0) + smoothstep(3.0, 0.5, p.y) * 0.12 + smoothstep(1.0, 0.2, d) * 0.08);
	vec2 kp = p / vec2(0.34, 0.27);
	kp.x += mod(floor(kp.y), 2.0) * 0.5;
	vec2 kf = fract(kp) - 0.5;
	float kei = smoothstep(0.50, 0.36, length(kf * vec2(0.95, 1.0)));
	vec3 steen = mix(vec3(0.13, 0.12, 0.13), vec3(0.34, 0.31, 0.29) * (0.6 + 0.7 * hash21(floor(kp))), kei);
	c = mix(c, steen, open * smoothstep(0.25, 0.7, kei * 0.6 + ruis(p * 3.0) * 0.6) * 0.75);
	c *= 1.0 - stappen(p) * 0.09;
	ALBEDO = c;
	ROUGHNESS = 0.85;
	SPECULAR = 0.25;
}
