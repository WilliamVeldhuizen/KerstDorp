// Een materiaal voor alles wat bouwer.gd maakt. Kleur in COLOR, soort in UV2.x, sneeuw in UV2.y.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

varying vec3 lp;       // plek binnen het gebouw, zodat patronen niet over bewegende dingen schuiven
varying vec3 ln;
varying vec3 wn;
varying flat float vsoort;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vsoort = UV2.x;
}

// Lijn met breedte b op elke hele waarde, zacht als hij kleiner dan een pixel wordt.
float lijn(float x, float b) {
	float w = fwidth(x);
	float f = abs(fract(x - 0.5) - 0.5);
	return (1.0 - smoothstep(b, b + w, f)) * clamp(1.0 - w * 1.3, 0.0, 1.0);
}

void fragment() {
	vec3 a = abs(normalize(ln));
	vec2 uv = a.z > a.x ? lp.xy : lp.zy;
	if (a.y > 0.85) uv = lp.xz;
	int soort = int(vsoort + 0.5);
	vec3 k = pow(COLOR.rgb, vec3(2.2));
	vec3 c = k;
	float ruw = 0.85;
	float metaal = 0.0;
	if (soort == 1) {                       // baksteen
		vec2 b = uv / vec2(0.46, 0.17);
		float rij = floor(b.y);
		b.x += mod(rij, 2.0) * 0.5;
		float detail = clamp(1.5 - fwidth(b.y) * 2.0, 0.0, 1.0);
		c = k * mix(1.0, 0.72 + 0.56 * hash21(floor(b) + 0.5), detail);
		float voeg = max(lijn(b.x, 0.035), lijn(b.y, 0.08));
		c = mix(c, k * 0.45 + vec3(0.07, 0.06, 0.055), voeg * 0.8);
	} else if (soort == 2) {                // planken
		float p = uv.y / 0.24;
		c = k * (0.85 + 0.3 * hash21(vec2(floor(p), 3.0)));
		c *= 0.9 + 0.2 * ruis(vec2(uv.x * 1.5, p * 6.0));
		c = mix(c, k * 0.4, lijn(p, 0.06));
	} else if (soort == 3) {                // dakpannen
		vec2 b = uv / vec2(0.34, 0.3);
		c = k * (0.8 + 0.4 * hash21(floor(b)));
		c = mix(c, k * 0.4, max(lijn(b.y, 0.09), lijn(b.x, 0.05) * 0.6));
	} else if (soort == 4) {                // riet
		c = k * (0.65 + 0.7 * ruis(vec2(uv.x * 14.0, uv.y * 1.2)));
	} else if (soort == 5) {
		c = vec3(0.0);
		EMISSION = k * 2.4;
	} else if (soort == 6) {                // sneeuw
		c = k * (0.93 + 0.1 * fbm(uv * 1.7));
		ruw = 0.7;
	} else if (soort == 7) {
		ruw = 0.38;
		metaal = 0.35;
	}
	if (soort == 0 || soort == 1) c *= 0.88 + 0.24 * fbm(uv * 0.9);
	vec3 n = normalize(wn);
	if (UV2.y > 0.5 && soort != 5) {
		float s = smoothstep(0.45, 0.62, n.y + (fbm(uv * 2.5) - 0.5) * 0.3);
		c = mix(c, vec3(0.80, 0.86, 0.97), s);
		ruw = mix(ruw, 0.7, s);
		metaal *= 1.0 - s;
	}
	ALBEDO = c;
	ROUGHNESS = ruw;
	METALLIC = metaal;
	if (soort != 5) {
		// koel randlicht: houdt poppetjes en daken los van de achtergrond
		float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		EMISSION = vec3(0.10, 0.14, 0.26) * rand * 0.35 * (0.3 + c);
	}
}
