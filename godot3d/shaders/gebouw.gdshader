// Een materiaal voor alles wat bouwer.gd maakt. Kleur in COLOR, soort in UV2.x, sneeuw in UV2.y.
// Nergens een egale kleur: elk vlak is gemengd uit warmere en koelere toetsen, zoals in gouache.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

varying vec3 lp;       // plek binnen het gebouw, zodat patronen niet over bewegende dingen schuiven
varying vec3 ln;
varying vec3 wn;
varying flat float vsoort;

void vertex() {
	vsoort = UV2.x;
	lp = VERTEX;
	ln = NORMAL;
	if (abs(vsoort - 6.0) < 0.5) {          // sneeuw is nooit recht
		vec3 q = VERTEX * 1.7;
		float bult = ruis(q.xy + q.z * 0.7) + ruis(q.zy * 2.1 + q.x) * 0.6 - 0.8;
		VERTEX += NORMAL * bult * 0.075;
	}
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Lijn met breedte b op elke hele waarde, zacht als hij kleiner dan een pixel wordt.
float lijn(float x, float b) {
	float w = fwidth(x);
	float f = abs(fract(x - 0.5) - 0.5);
	return (1.0 - smoothstep(b, b + w, f)) * clamp(1.0 - w * 1.3, 0.0, 1.0);
}

void fragment() {
	vec3 a = abs(normalize(ln));
	bool voor = a.z > a.x;
	vec2 uv = voor ? lp.xy : lp.zy;
	if (a.y > 0.85) uv = lp.xz;
	int soort = int(vsoort + 0.5);
	vec3 k = pow(COLOR.rgb, vec3(2.2));
	vec3 c = k;
	float ruw = 0.92;
	float metaal = 0.0;
	if (soort == 1) {                       // baksteen: gebakken in alle tinten, hier en daar verweerd
		vec2 b = uv / vec2(0.34, 0.118);
		b.y += (ruis(uv * 1.3) - 0.5) * 0.35;
		float rij = floor(b.y);
		b.x += mod(rij, 2.0) * 0.5 + hash21(vec2(rij, 1.0)) * 0.12;
		float detail = clamp(1.6 - fwidth(b.y) * 1.6, 0.0, 1.0);
		float h = hash21(floor(b) + 0.5);
		vec3 steen = k * (0.62 + 0.62 * h);
		steen = mix(steen, k * vec3(1.35, 1.25, 0.95), step(0.86, h) * 0.7);
		steen = mix(steen, k * vec3(0.45, 0.42, 0.5), step(h, 0.1) * 0.8);
		c = mix(k * 0.92, steen, detail);
		float voeg = max(lijn(b.x, 0.03), lijn(b.y, 0.075));
		c = mix(c, k * 0.4 + vec3(0.085, 0.07, 0.055), voeg * 0.7);
		c = mix(c, k * 0.55 + vec3(0.10, 0.085, 0.065), smoothstep(0.62, 0.78, fbm(uv * 0.7 + 4.0)) * 0.45);
	} else if (soort == 2) {                // planken met nerf
		float p = uv.y / 0.2;
		float id = floor(p);
		c = k * (0.68 + 0.6 * hash21(vec2(id, 3.0)));
		c *= 0.75 + 0.5 * ruis(vec2(uv.x * 1.6 + id * 7.0, p * 5.0));
		c = mix(c, k * 0.25, lijn(p, 0.07));
	} else if (soort == 3) {                // dakpannen
		vec2 b = uv / vec2(0.28, 0.25);
		b.y += (ruis(uv * 1.1) - 0.5) * 0.25;
		c = k * (0.6 + 0.75 * hash21(floor(b)));
		c = mix(c, k * 0.3, max(lijn(b.y, 0.1), lijn(b.x, 0.06) * 0.6));
	} else if (soort == 4) {                // riet: lange halmen, donker onderaan elke laag
		float halm = ruis(vec2(uv.x * 17.0 + ruis(uv * 2.0) * 1.5, uv.y * 1.3));
		c = k * (0.4 + 1.05 * halm);
		c = mix(c, k * vec3(1.5, 1.35, 1.0), smoothstep(0.74, 0.95, halm) * 0.6);
		c *= 0.72 + 0.36 * fract(uv.y / 0.95 + ruis(vec2(uv.x * 3.0, 0.0)) * 0.35);
	} else if (soort == 5) {
		c = vec3(0.0);
		EMISSION = k * 2.2;
	} else if (soort == 6) {
		c = mix(vec3(0.66, 0.74, 0.88), vec3(0.96, 0.95, 0.92), smoothstep(0.25, 0.65, fbm(uv * 1.4)));
		ruw = 0.8;
	} else if (soort == 7) {
		ruw = 0.45;
		metaal = 0.3;
	} else if (soort == 8) {                // dennentak: naalden in streken, sneeuw in losse toetsen
		float hk = atan(lp.z, lp.x);
		float naald = ruis(vec2(hk * 26.0 + lp.y * 1.5, lp.y * 5.0));
		c = k * (0.45 + 1.1 * naald);
		c = mix(c, k * vec3(1.7, 1.5, 0.9), step(0.8, naald) * 0.5);
	}
	if (soort != 5 && soort != 6) {
		// toetsen: korte streken in een lichtere, warmere en koelere tint
		float s1 = ruis(vec2(uv.x * 3.1 + uv.y * 0.9, uv.y * 8.0));
		float s2 = fbm(uv * 1.1 + 7.0);
		c *= 0.78 + 0.44 * s1;
		c *= mix(vec3(0.86, 0.95, 1.12), vec3(1.14, 1.03, 0.86), s2);
		if ((soort == 1 || soort == 2) && a.y < 0.5) {
			c *= mix(0.55, 1.0, smoothstep(-0.2, 1.5, lp.y + s2));         // vocht en vuil onderaan
		}
	}
	vec3 n = normalize(wn);
	if (UV2.y > 0.5 && soort != 5) {
		float ruwrand = (fbm(uv * 2.3) - 0.5) * 0.9;
		float s = smoothstep(0.45, 0.6, n.y + ruwrand * 0.35);
		if (soort == 8) {
			vec2 q = vec2(lp.x + lp.z * 0.6, lp.y - lp.z * 0.5);
			s = smoothstep(0.60, 0.68, fbm(q * vec2(1.6, 3.4)) + 0.22 * (ruis(q * 9.0) - 0.5) + n.y * 0.16);
		}
		if (soort == 4) s = smoothstep(0.54, 0.64, fbm(vec2(uv.x * 1.6, uv.y * 0.55) + 3.0) + n.y * 0.12);
		c = mix(c, mix(vec3(0.68, 0.76, 0.90), vec3(0.95, 0.95, 0.94), fbm(uv * 1.9)), s);
		ruw = mix(ruw, 0.8, s);
		metaal *= 1.0 - s;
	}
	ALBEDO = c;
	ROUGHNESS = ruw;
	METALLIC = metaal;
	SPECULAR = 0.3;
}
