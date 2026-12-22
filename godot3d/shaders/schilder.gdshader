// Stap 3: olieverf. Een anisotroop Kuwahara-filter maakt verfvlakken die de vormen volgen; daaroverheen
// penseelharen in dezelfde richting, met licht op de verfribbels, en een warm gekleurd palet.
shader_type canvas_item;
uniform sampler2D beeld : filter_linear;
uniform sampler2D richting : filter_linear;
uniform sampler2D ruis : filter_linear_mipmap, repeat_enable;
uniform float aan = 1.0;
uniform float straal = 4.5;
uniform float scherpte = 0.22;       // hoeveel van het oorspronkelijke beeld erdoor blijft komen
uniform float haren = 1.0;
uniform int stappen = 6;             // 4 voor een zwakke videokaart
const vec2 PUNT[6] = { vec2(0.42, 0.0), vec2(0.70, 0.20), vec2(0.70, -0.20), vec2(0.98, 0.0), vec2(0.90, 0.34), vec2(0.90, -0.34) };
const vec2 MAAT = vec2(1280.0, 720.0);

float haar(vec2 uv, vec2 d) {        // ruis uitgesmeerd langs de streek
	float s = 0.0;
	for (int i = -3; i <= 3; i++) {
		s += texture(ruis, (uv * MAAT + d * float(i) * 3.2) / 300.0).r;
	}
	return s / 7.0;
}

void fragment() {
	vec2 px = 1.0 / MAAT;
	vec3 t = texture(richting, UV).rgb;
	float f = (t.b - 0.5) * 2.0;
	float grens = sqrt(max(0.0, t.r * t.g));      // wiskundig kan f niet groter zijn; afronding maakt dat stuk
	f = clamp(f, -grens, grens);
	float w = sqrt(max(0.0, (t.r - t.g) * (t.r - t.g) + 4.0 * f * f));
	float l1 = 0.5 * (t.r + t.g + w);
	float l2 = 0.5 * (t.r + t.g - w);
	float hoek = 0.5 * atan(2.0 * f, t.r - t.g + (abs(t.r - t.g) < 1e-7 ? 1e-6 : 0.0)) + 1.5708;      // langs de rand
	float zeker = smoothstep(0.00002, 0.0006, l1);
	// in egale vlakken kiest de schilder zelf een richting
	float eigen = (texture(ruis, UV * vec2(1.6, 0.9) * 0.35).r - 0.5) * 5.0 + 0.3;
	vec2 d = normalize(vec2(1e-5, 0.0) + mix(vec2(cos(eigen), sin(eigen)), vec2(cos(hoek), sin(hoek)) * sign(cos(hoek) + 0.0001), zeker));
	float rek = l1 + l2 > 0.0 ? clamp((l1 - l2) / (l1 + l2), 0.0, 1.0) * zeker : 0.0;
	vec3 bron = texture(beeld, UV).rgb;
	if (aan < 0.5) {
		COLOR = vec4(bron, 1.0);
	} else {
		float lang = straal * (1.0 + rek);
		float kort = straal / (1.0 + rek);
		vec2 dw = vec2(-d.y, d.x);
		// acht taartpunten; de egaalste wint. Zonder tabellen, want die zijn traag op een videokaart.
		vec4 uit = vec4(0.0);
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.7853982;
			vec2 r = vec2(cos(a), sin(a));
			vec2 langs = (d * r.x * lang + dw * r.y * kort) * px;
			vec2 opzij = (dw * r.x * kort - d * r.y * lang) * px;
			vec3 som = bron * 0.5;
			vec3 kwad = bron * bron * 0.5;
			for (int i = 0; i < stappen; i++) {
				vec2 v = PUNT[i];
				vec3 t2 = texture(beeld, UV + langs * v.x + opzij * v.y).rgb;
				som += t2;
				kwad += t2 * t2;
			}
			float n = float(stappen) + 0.5;
			som /= n;
			vec3 v = abs(kwad / n - som * som);
			float x = 450.0 * (v.r + v.g + v.b);
			float gew = 1.0 / (1.0 + x * x * x * sqrt(x));
			uit += vec4(som, 1.0) * gew;
		}
		vec3 c = mix(uit.rgb / uit.w, bron, scherpte);
		// penseelharen met reliëf
		float h = haar(UV, d);
		float relief = h - haar(UV + (dw * 1.6 + vec2(0.7, 0.9)) * px, d);
		float licht = dot(c, vec3(0.3, 0.59, 0.11));
		c *= 1.0 + haren * ((h - 0.5) * 0.42 + relief * 0.85) * mix(1.0, 0.5, licht);
		// verf mengt nooit helemaal: grote vlekken iets warmer of koeler
		float vlek = texture(ruis, UV * vec2(1.78, 1.0) * 0.8 + 0.3).r - 0.5;
		c *= 1.0 + vec3(0.13, 0.03, -0.13) * vlek * haren;
		// palet: gedempt, crème in het licht, inkt in het donker
		licht = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(vec3(licht), c, 0.90);
		c = mix(c, c * vec3(1.05, 1.0, 0.89), smoothstep(0.45, 0.95, licht));
		c = mix(c, c * vec3(0.86, 0.95, 1.10), smoothstep(0.25, 0.0, licht));
		vec2 rand = UV - 0.5;
		c *= 1.0 - 0.34 * dot(rand, rand);
		COLOR = vec4(c, 1.0);
	}
}
