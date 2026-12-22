// Sneeuw en keien van materiaalfoto's, met het spoor van de slee, een platgelopen
// plein waar de keien doorheen komen, en voetstappen.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"
#include "res://shaders/materiaal.gdshaderinc"

uniform vec4 baan = vec4(0.0, 7.6, 8.0, 4.8);     // midden x, midden z, straal x, straal z (0 = geen)
uniform float baan_recht = 0.0;                   // halve lengte van het rechte stuk
uniform float keien = 1.0;
uniform vec3 straat = vec3(0.0);                  // straat de diepte in: x van, x tot, z van het eind (0 = geen)
varying vec3 wp;
varying vec3 wn;

uniform sampler2D golf : filter_linear_mipmap, repeat_enable;       // vooraf uitgerekende ruis (dorp.gd), 16 m breed
float ruw_(vec2 p) { return texture(golf, p / 16.0).r; }
float bult(vec2 p) { return ruw_(p) * 0.62 + ruw_(p.yx * 3.7 + 3.0) * 0.20; }

float tot_baan(vec2 p) {
	if (baan.z < 0.1) return 99.0;
	vec2 q = p - baan.xy;
	q.x = sign(q.x) * max(0.0, abs(q.x) - baan_recht);
	q /= baan.zw;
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
		vec2 v = q - vec2(float(i) * 0.36, (abs(float(i)) - 0.5) * 0.2);
		s = max(s, smoothstep(1.0, 0.55, length(v / vec2(0.15, 0.075))));
	}
	return s * step(0.42, h) * smoothstep(0.75, 0.66, max(abs(fract(p.x / 1.5) - 0.5), abs(fract(p.y / 1.5) - 0.5)) * 1.5);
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
	vec3 n = normalize(wn) + vec3(h - hoogte(p + vec2(e, 0.0)), 0.0, h - hoogte(p + vec2(0.0, e))) / e * 0.45;
	vec3 f1;
	vec3 d1;
	vec3 f2;
	vec3 d2;
	foto(SNEEUW, p, 2.3, f1, d1);
	foto(SNEEUW, vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6), 7.1, f2, d2);          // tweede maat: geen herhaling te zien
	vec3 c = vec3(0.86, 0.89, 0.94) * mix(vec3(1.0), f1, 0.35) * mix(vec3(1.0), f2, 0.35);
	float ruw = 0.8;
	vec2 helling = d1.xy * 0.7 + d2.xy * 0.6;
	float d = abs(tot_baan(p));
	float pad = smoothstep(1.2, 0.4, d);
	c = mix(c, vec3(0.56, 0.59, 0.66), pad * 0.4);
	// waar veel gelopen wordt is de sneeuw plat en vuil, en komen de keien erdoor
	float plein = smoothstep(23.0, 18.0, abs(p.x)) * smoothstep(-1.5, 0.3, p.y) * smoothstep(17.0, 11.0, p.y) * keien;
	if (straat.z < 0.0) plein = max(plein, smoothstep(straat.x - 0.4, straat.x + 0.6, p.x) * smoothstep(straat.y + 0.4, straat.y - 0.6, p.x) * smoothstep(straat.z, straat.z + 4.0, p.y) * step(p.y, 1.0));
	float loop = ruw_(p * 0.5 + 11.0) * 1.08 + smoothstep(3.0, 0.5, p.y) * 0.12 + pad * 0.06;
	c = mix(c, vec3(0.50, 0.50, 0.53), plein * smoothstep(0.40, 0.62, loop) * 0.55);
	vec3 fk;
	vec3 dk;
	foto(KEI, p, 2.6, fk, dk);
	float licht = dot(fk, vec3(0.33));
	float open = plein * smoothstep(0.53, 0.66, loop + (licht - 1.0) * 0.10 + (ruis(p * 9.0) - 0.5) * 0.10);
	c = mix(c, vec3(0.135, 0.13, 0.13) * fk, open * 0.9);
	helling = mix(helling, dk.xy * 1.4, open);
	ruw = mix(ruw, 0.42 + 0.3 * dk.z, open);                                    // nat van de gesmolten sneeuw
	c *= 1.0 - stappen(p) * 0.16 * (1.0 - open);
	n = normalize(n + vec3(helling.x, 0.0, -helling.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// losse kristallen die het licht vangen
	vec2 kr = p * 46.0;
	float vonk = step(0.9965, hash21(floor(kr) + floor(VIEW.xy * 24.0))) * smoothstep(0.5, 0.1, length(fract(kr) - 0.5));
	EMISSION = vec3(0.7, 0.8, 1.0) * vonk * 0.5 * (1.0 - open) * smoothstep(30.0, 10.0, length(VERTEX));
	ALBEDO = c;
	ROUGHNESS = ruw;
	SPECULAR = mix(0.3, 0.5, open);
}
