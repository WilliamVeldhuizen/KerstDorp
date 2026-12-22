// Sneeuw: zachte bulten, het spoor van de arrenslee, platgelopen stukken en glinsters.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

uniform vec4 baan = vec4(0.0, 7.6, 8.0, 4.8);     // midden x, midden z, straal x, straal z
varying vec3 wp;
varying vec3 wn;

float bult(vec2 p) { return fbm(p * 0.55) * 0.5 + fbm(p * 2.2) * 0.12 + fbm(p * 5.0) * 0.025; }

// afstand tot de sleebaan (ongeveer)
float tot_baan(vec2 p) {
	vec2 q = (p - baan.xy) / baan.zw;
	float l = max(length(q), 0.001);
	return (l - 1.0) * l / max(length(q / baan.zw), 0.001);
}

float hoogte(vec2 p) {
	float d = abs(tot_baan(p));
	float spoor = smoothstep(0.10, 0.04, abs(d - 0.42)) * 0.08 + smoothstep(1.1, 0.5, d) * 0.05;
	return bult(p) - spoor;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec2 p = wp.xz;
	float e = 0.06;
	float h = hoogte(p);
	vec3 n = normalize(normalize(wn) + vec3(h - hoogte(p + vec2(e, 0.0)), 0.0, h - hoogte(p + vec2(0.0, e))) / e * 0.38);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 c = vec3(0.80, 0.86, 0.97) * (0.90 + 0.14 * fbm(p * 0.8));
	float d = abs(tot_baan(p));
	c = mix(c, vec3(0.56, 0.62, 0.76), smoothstep(1.2, 0.5, d) * 0.45);
	float op_plein = smoothstep(21.0, 17.0, abs(p.x)) * smoothstep(-0.5, 1.0, p.y) * smoothstep(17.0, 13.0, p.y);
	c *= 1.0 - op_plein * 0.13 * smoothstep(0.45, 0.65, fbm(p * 3.6)) * smoothstep(0.3, 0.6, fbm(p * 0.7 + 9.0));
	ALBEDO = c;
	ROUGHNESS = 0.75;
	float g = hash21(floor(p * 26.0));
	EMISSION = vec3(0.8, 0.9, 1.0) * step(0.9975, g) * pow(0.5 + 0.5 * sin(TIME * 1.6 + g * 9000.0), 6.0) * 0.8;
}
