// Een materiaal voor alles wat bouwer.gd maakt. Kleur in COLOR, soort in UV2.x, sneeuw in UV2.y.
// De foto's geven steen, hout, wol en sneeuw hun oppervlak; de kleur komt van het gebouw zelf.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"
#include "res://shaders/materiaal.gdshaderinc"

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

void fragment() {
	vec3 no = normalize(ln);
	vec3 n0 = no;
	vec3 a = abs(no);
	// plat op het vlak, in meters: x langs, y omhoog (of langs de helling van een dak)
	vec2 uv;
	vec3 tx = vec3(1.0, 0.0, 0.0);
	vec3 ty = vec3(0.0, 1.0, 0.0);
	int soort = int(vsoort + 0.5);
	bool dak = soort == 3 || soort == 4;
	if (a.y > (dak ? 0.97 : 0.8)) {
		uv = lp.xz;
		ty = vec3(0.0, 0.0, 1.0);
	} else {
		bool voor = a.z > a.x;
		uv = voor ? lp.xy : lp.zy;
		if (!voor) tx = vec3(0.0, 0.0, 1.0);
		if (dak) uv.y /= max(0.25, sqrt(max(0.0, 1.0 - no.y * no.y)));
	}
	vec3 k = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 c = k;
	vec3 f = vec3(1.0);
	vec3 d = vec3(0.0, 0.0, 0.85);
	float diep = 1.0;                       // hoe sterk het reliëf is
	float metaal = 0.0;
	float glans = 0.35;
	float vlek = soort <= 2 || soort == 7 ? fbm(uv * 0.55 + 7.0) : 0.5;
	if (soort == 1) {                       // baksteen
		foto(STEEN, uv, 2.7, f, d);
		c = k * mix(vec3(1.0), f, 0.95);
		c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(1.15, 1.08, 0.98) + 0.012, smoothstep(0.55, 0.8, vlek) * 0.45);     // kalkuitslag
		diep = 1.3;
	} else if (soort == 2) {                // planken
		foto(PLANK, uv, 1.5, f, d);
		c = k * f;
		diep = 1.1;
	} else if (soort == 3) {                // dakpannen
		foto(PAN, uv, 2.2, f, d);
		c = k * mix(vec3(dot(f, vec3(0.33))), f, 0.6);
		diep = 1.4;
	} else if (soort == 4) {                // riet
		foto(RIET, uv, 2.6, f, d);
		c = k * f * 1.1;
		diep = 1.5;
	} else if (soort == 5) {
		c = vec3(0.0);
		EMISSION = k * 2.2;
		diep = 0.0;
	} else if (soort == 6) {
		foto(SNEEUW, uv + lp.z * 0.37, 1.7, f, d);
		c = vec3(0.86, 0.89, 0.94) * mix(vec3(1.0), f, 0.35);
	} else if (soort == 7) {                // gelakt of gegoten metaal
		foto(PLEISTER, uv, 0.9, f, d);
		c = k * (0.8 + 0.4 * vlek);
		d.z = 0.30 + 0.25 * vlek;
		metaal = 0.55;
		diep = 0.35;
		glans = 0.5;
	} else if (soort == 9) {                // wollen stof
		foto(WOL, uv, 0.42, f, d);
		c = k * mix(vec3(1.0), f, 0.8) * (0.8 + 0.4 * ruis(uv * vec2(7.0, 2.2)));
		d.z = 0.95;
		diep = 0.8;
		// plooien: ribbels die schuin omlaag lopen
		vec2 q = vec2(uv.x * 9.0 + lp.z * 6.0, uv.y * 3.2);
		float pl = fbm(q);
		d.xy = d.xy * 0.8 + vec2(pl - fbm(q + vec2(0.25, 0.0)), pl - fbm(q + vec2(0.0, 0.25))) * vec2(3.2, 1.6);
		c *= 0.72 + 0.56 * pl;
		glans = 0.15;
	} else if (soort == 10) {               // huid
		c = k * vec3(0.98, 0.80, 0.70) * (0.93 + 0.14 * ruis(uv * 40.0));       // doorbloed: warmer dan het maanlicht
		d.z = 0.6;
		glans = 0.25;
	} else if (soort == 11) {               // bast
		foto(BAST, uv, 1.1, f, d);
		c = k * mix(vec3(dot(f, vec3(0.33))), f, 0.3);
		diep = 1.5;
	} else if (soort == 13) {               // haar en vacht: fijne strepen omlaag
		float h = ruis(vec2(atan(lp.x, lp.z + 0.001) * 38.0, lp.y * 9.0)) * 0.6 + ruis(vec2(atan(lp.x, lp.z + 0.001) * 90.0, lp.y * 14.0)) * 0.4;
		c = k * (0.55 + 0.9 * h);
		d.z = 0.62;
		glans = 0.4;
	} else if (soort == 12) {               // rotswand: sneeuw waar het niet te steil is
		uv = vec2(lp.x + lp.z * 0.35, lp.y * 0.8 + lp.z * 0.3);
		vec3 f2;
		vec3 d2;
		foto(PLEISTER, uv, 13.0, f, d);
		f = mix(f, vec3(0.6 + 0.8 * ruis(vec2(uv.x * 0.9, uv.y * 0.35))), 0.6);
		foto(SNEEUW, lp.xz, 9.0, f2, d2);
		float r = n0.y + (ruis(lp.xz * 0.6) - 0.5) * 0.24 + (dot(f2, vec3(0.33)) - 1.0) * 0.10;
		float w = smoothstep(0.60, 0.72, r);
		c = mix(k * vec3(dot(f, vec3(0.33))), vec3(0.82, 0.87, 0.95) * mix(vec3(1.0), f2, 0.3), w);
		d = mix(d, d2 * vec3(0.5, 0.5, 1.0), w);
		diep = 0.9;
		tx = vec3(1.0, 0.0, 0.0);
		ty = vec3(0.0, 0.0, 1.0);
	} else {                                // geverfd of gepleisterd
		foto(PLEISTER, uv, 1.6, f, d);
		c = k * f * (0.86 + 0.28 * vlek);
		d.z *= 0.85;
		diep = 0.7;
	}
	if ((soort == 0 || soort == 1 || soort == 2) && a.y < 0.5) {
		c *= mix(0.6, 1.0, smoothstep(-0.2, 1.3, lp.y + vlek));                       // vocht en vuil onderaan
		c *= 0.86 + 0.28 * ruis(vec2(uv.x * 2.6, uv.y * 0.35));                      // strepen van de regen
	}
	vec3 n = normalize(wn);
	float s = 0.0;
	if (UV2.y > 0.5 && soort != 5) {
		float rand = fbm(uv * 2.3) - 0.5 + (ruis(uv * 11.0) - 0.5) * 0.3;
		s = smoothstep(0.45, 0.56, n.y + rand * 0.32);
		if (soort == 4) s = smoothstep(0.40, 0.48, fbm(vec2(uv.x * 1.6, uv.y * 0.55) + 3.0) + (ruis(uv * vec2(16.0, 4.0)) - 0.5) * 0.12 + n.y * 0.12);
		vec3 fs;
		vec3 ds;
		foto(SNEEUW, uv, 1.7, fs, ds);
		c = mix(c, vec3(0.86, 0.89, 0.94) * mix(vec3(1.0), fs, 0.35), s);
		d = mix(d, ds, s);
		diep = mix(diep, 1.0, s);
		glans = mix(glans, 0.35, s);
		metaal *= 1.0 - s;
	}
	vec3 nn = normalize(no + (tx * d.x + ty * d.y) * diep);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * nn, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = clamp(d.z, 0.2, 1.0);
	METALLIC = metaal;
	SPECULAR = glans;
	if (soort == 9 || soort == 10 || soort == 13) {        // zacht licht langs de rand, van pluis en huid
		RIM = soort == 9 ? 0.25 : 0.06;
		RIM_TINT = 0.7;
	}
}
