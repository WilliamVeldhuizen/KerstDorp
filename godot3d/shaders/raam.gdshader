// Raam met roedes en een echte kamer erachter: per beeldpunt wordt uitgerekend welke wand, vloer of plafond
// je door het glas ziet, dus het interieur schuift mee als je langsloopt. 'aan' doet het licht aan.
// 'inhoud' is wat er in de vensterbank staat: 0 niets, 1 kerstboompje, 2 schappen met koopwaar,
// 3 kaarsenboog, 4 iemand die naar buiten kijkt.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

instance uniform float aan = 1.0;
instance uniform vec3 licht : source_color = vec3(1.0, 0.68, 0.28);
instance uniform vec2 ruiten = vec2(2.0, 3.0);
instance uniform float zaad = 0.0;
instance uniform float inhoud = 0.0;
instance uniform float breed = 1.0;            // breedte gedeeld door hoogte
varying vec3 straal;                           // kijkrichting in meters, +z naar buiten
varying flat vec2 maat;

void vertex() {
	maat = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 oog = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	straal = (VERTEX - oog) * vec3(maat, length(MODEL_MATRIX[2].xyz));
}

vec3 kamer(vec3 p, vec3 d, vec3 lamp, float z) {
	vec3 lo = vec3(-maat.x * 0.5 - 0.7, -0.75, -2.3);
	vec3 hi = vec3(maat.x * 0.5 + 0.7, maat.y + 0.35, 0.0);
	vec3 grens = mix(lo, hi, step(0.0, d));
	vec3 t = (grens - p) / (abs(d) + 1e-5) * sign(d + 1e-6);
	float s = min(t.x, min(t.y, t.z));
	vec3 q = p + d * s;
	vec3 wand = mix(vec3(0.72, 0.50, 0.33), mix(vec3(0.50, 0.62, 0.45), vec3(0.78, 0.36, 0.26), step(0.6, z)), step(0.35, z));
	vec3 c;
	vec3 n;
	if (s == t.z) {                              // achterwand: behang, lambrisering, kast en schilderij
		n = vec3(0.0, 0.0, 1.0);
		c = wand * (0.86 + 0.14 * step(0.5, fract(q.x * 4.5)));
		c = mix(c, vec3(0.30, 0.17, 0.09), step(q.y, 0.05));
		vec2 k = q.xy - vec2(mix(-0.7, 0.7, fract(z * 7.0)), 0.45);
		float kast = step(abs(k.x), 0.42) * step(k.y, 0.5);
		c = mix(c, vec3(0.26, 0.13, 0.06) * (0.7 + 0.5 * step(0.05, abs(fract(k.y * 3.3) - 0.5))), kast);
		vec2 l = abs(q.xy - vec2(-k.x * 0.0 + mix(0.6, -0.6, fract(z * 7.0)), 0.85));
		float lijst = step(l.x, 0.30) * step(l.y, 0.22);
		c = mix(c, vec3(0.62, 0.42, 0.14), lijst);
		c = mix(c, vec3(0.16, 0.22, 0.20) + 0.25 * fbm(q.xy * 9.0 + z * 9.0), step(l.x, 0.25) * step(l.y, 0.17));
	} else if (s == t.y) {
		n = vec3(0.0, -sign(d.y), 0.0);
		c = d.y > 0.0 ? vec3(0.80, 0.70, 0.55) * (0.6 + 0.4 * step(0.18, fract(q.z * 1.6))) : vec3(0.34, 0.18, 0.09) * (0.8 + 0.2 * step(0.08, fract(q.x * 5.0)));
	} else {
		n = vec3(-sign(d.x), 0.0, 0.0);
		c = wand * 0.8;
	}
	vec3 v = lamp - q;
	float a = dot(v, v);
	c *= (0.35 + 0.65 * max(0.0, dot(n, normalize(v)))) * 2.3 / (0.55 + a);
	// de lamp zelf, met zijn gloed
	float langs = max(0.0, dot(lamp - p, d));
	vec3 mis = p + d * langs - lamp;
	float af = dot(mis, mis);
	c += vec3(1.0, 0.85, 0.6) * (3.2 * smoothstep(0.012, 0.006, af) + 0.55 * exp(-af * 22.0)) * step(langs, s);
	return c;
}

void fragment() {
	vec2 q = UV * ruiten;
	vec2 rand = min(fract(q), 1.0 - fract(q));
	vec2 w = max(fwidth(q), vec2(0.001));
	vec2 g = smoothstep(vec2(0.045) - w * 0.5, vec2(0.045) + w * 0.5, rand);
	float glas = g.x * g.y;
	vec3 d = normalize(straal);
	d.z = min(d.z, -0.05);
	vec3 p0 = vec3((UV.x - 0.5) * maat.x, (1.0 - UV.y) * maat.y, 0.0);
	float z = fract(zaad * 1.37);
	vec3 lamp = vec3((z - 0.5) * 0.5, maat.y - 0.12, -1.15);
	int wat = int(inhoud + 0.5);
	vec3 binnen = kamer(p0, d, lamp, z);
	// wat er in de vensterbank staat, een handbreed achter het glas
	vec2 p = (p0.xy + d.xy * (0.22 / -d.z)) / maat.y;
	float y = p.y;
	float gloed = 0.7 + 0.4 * exp(-3.0 * length(p - vec2(0.0, 0.6)));
	if (wat == 1) {
		vec2 b = p - vec2(0.12 * sin(zaad), 0.0);
		float laag = fract(b.y * 7.0);
		float vorm = step(abs(b.x) + 0.02 * hash21(floor(b * 46.0)), (0.74 - b.y) * 0.40 * (0.70 + 0.42 * (1.0 - laag))) * step(0.1, b.y);
		binnen = mix(binnen, vec3(0.035, 0.10, 0.045) * (0.5 + 1.1 * (1.0 - laag)), vorm);
		vec2 cel = b * 21.0;
		binnen += vorm * step(0.80, hash21(floor(cel) + zaad)) * exp(-dot(fract(cel) - 0.5, fract(cel) - 0.5) * 16.0) * vec3(3.0, 1.7, 0.6);
	} else if (wat == 2) {
		for (int i = 0; i < 3; i++) {
			float plank = 0.08 + float(i) * 0.27;
			float cel = floor(p.x * 7.5 + float(i) * 0.4);
			float h = hash21(vec2(cel, float(i) + zaad));
			vec2 c = vec2(fract(p.x * 7.5 + float(i) * 0.4) - 0.5, (p.y - plank) * 7.5);
			float rond = 0.26 + 0.14 * h;
			float ding = step(abs(c.x), rond) * step(0.0, c.y) * step(c.y, 0.5 + h * 0.9);
			vec3 kl = mix(vec3(0.42, 0.10, 0.05), mix(vec3(0.10, 0.22, 0.10), vec3(0.65, 0.42, 0.14), step(0.6, h)), step(0.33, h));
			binnen = mix(binnen, kl * (0.35 + 1.1 * sqrt(max(0.0, 1.0 - c.x * c.x / (rond * rond)))), ding * 0.95);
			binnen = mix(binnen, vec3(0.20, 0.09, 0.04), step(abs(p.y - plank + 0.015), 0.015));
		}
	} else if (wat == 3) {
		for (int i = 0; i < 7; i++) {
			float f = float(i) - 3.0;
			vec2 v = p - vec2(f * 0.095, 0.14 + 0.24 * (1.0 - abs(f) / 3.4));
			binnen = mix(binnen, vec3(0.75, 0.62, 0.45), step(abs(v.x), 0.011) * step(v.y, 0.0) * step(-0.09, v.y));
			binnen = mix(binnen, vec3(0.16, 0.06, 0.03), step(abs(v.x), 0.016) * step(v.y, -0.09) * step(0.05, p.y));
			binnen += vec3(3.0, 1.7, 0.6) * exp(-dot(v * vec2(1.5, 0.8), v * vec2(1.5, 0.8)) * 1600.0) + vec3(0.5, 0.25, 0.08) * exp(-dot(v, v) * 160.0);
		}
		binnen = mix(binnen, vec3(0.16, 0.06, 0.03), step(abs(p.x), 0.33) * step(abs(p.y - 0.06), 0.02));
	} else if (wat == 4) {
		vec2 v = p - vec2(0.14 * sin(zaad * 3.0), 0.0);
		float hoofd = smoothstep(0.012, -0.012, length((v - vec2(0.0, 0.53)) * vec2(1.15, 1.0)) - 0.10);
		float lijf = smoothstep(0.012, -0.012, length((v - vec2(0.0, 0.16)) * vec2(1.0, 0.72)) - 0.2);
		binnen = mix(binnen, vec3(0.20, 0.07, 0.05) * gloed, lijf * 0.95);
		binnen = mix(binnen, vec3(0.42, 0.22, 0.13) * gloed, hoofd * 0.95);
	}
	// gordijnen vlak achter het glas, met plooien en licht dat erdoor schijnt
	if (wat != 2) {
		vec2 c = (p0.xy + d.xy * (0.07 / -d.z)) / maat;
		float x = abs(c.x) * 2.0;
		float zoom = 0.72 + 0.22 * smoothstep(0.75, 0.2, c.y) * (1.0 - 0.5 * smoothstep(0.35, 0.0, c.y));
		float plooi = sin(c.x * maat.x * 62.0 + sin(c.y * 5.0 + zaad) * 0.8);
		float stof = smoothstep(zoom, zoom + 0.03, x + 0.012 * plooi);
		vec3 kl = mix(vec3(0.78, 0.62, 0.42), mix(vec3(0.62, 0.13, 0.08), vec3(0.80, 0.74, 0.60), step(0.5, fract(z * 5.0))), step(0.4, fract(z * 3.0)));
		binnen = mix(binnen, kl * (0.62 + 0.26 * plooi) * (0.55 + 0.6 * c.y), stof * 0.96);
		float val = smoothstep(0.865, 0.875, c.y + 0.022 * abs(sin(c.x * maat.x * 9.0)));
		binnen = mix(binnen, kl * (0.60 + 0.25 * plooi) * 0.9, val);
	}
	binnen *= mix(vec3(1.0), licht * vec3(1.35, 1.05, 0.75), 1.0) * mix(0.62, 1.15, fract(zaad * 2.91));
	// rijp in de hoeken van de ruitjes, en een vleug spiegeling van de lucht
	vec2 r = 1.0 - rand * 2.0;
	float rijp = smoothstep(0.85, 1.35, max(r.x, r.y) * 0.75 + 0.45 * step(0.5, fract(q.y)) * r.y * r.x + 0.35 * fbm(UV * maat * 9.0 + zaad));
	float spiegel = 0.04 + 0.5 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	vec3 buiten = vec3(0.030, 0.050, 0.10) * (1.4 - UV.y) + vec3(0.03, 0.045, 0.08) * smoothstep(0.55, 0.7, fbm(UV * maat * 1.5 + d.xy * 2.0 + zaad));
	vec3 em = mix(buiten, binnen * 1.5, aan);
	em += buiten * spiegel;
	em = mix(em, em * 0.6 + vec3(0.42, 0.27, 0.13) * aan * 0.6 + vec3(0.02, 0.03, 0.05), rijp * 0.7);
	ALBEDO = mix(vec3(0.02, 0.025, 0.03) + rijp * 0.35, vec3(0.62, 0.57, 0.46), 1.0 - glas);
	EMISSION = em * glas;
	ROUGHNESS = mix(mix(0.12, 0.8, rijp), 0.85, 1.0 - glas);
}
