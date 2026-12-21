// Muren, daken, kozijnen en luiken. Patroon in wereldcoordinaten, sneeuw op alles wat omhoog kijkt.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

uniform vec3 kleur : source_color = vec3(0.5, 0.2, 0.14);
uniform vec3 kleur2 : source_color = vec3(0.9, 0.9, 0.85);
uniform int soort = 0;          // 0 baksteen, 1 pleister, 2 dakpannen, 3 planken, 4 effen, 5 luik
uniform float sneeuw = 1.0;
uniform float sneeuw_grens = 0.42;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec2 uv = abs(n.z) > abs(n.x) ? wpos.xy : wpos.zy;
	if (abs(n.y) > 0.8) uv = wpos.xz;
	vec3 c = kleur;
	float ruw = 0.9;
	if (soort == 0) {
		vec2 b = uv / vec2(0.24, 0.085);
		b.x += mod(floor(b.y), 2.0) * 0.5;
		vec2 id = floor(b);
		vec2 f = fract(b);
		float steen = step(0.06, f.x) * step(0.14, f.y);
		c = kleur * (0.78 + 0.4 * hash21(id));
		c = mix(vec3(0.42, 0.40, 0.37), c, steen);
	} else if (soort == 1) {
		c = kleur * (0.92 + 0.12 * fbm(uv * 2.0));
	} else if (soort == 2) {
		vec2 b = uv / vec2(0.32, 0.22);
		b.x += mod(floor(b.y), 2.0) * 0.5;
		vec2 f = fract(b);
		float rand = smoothstep(0.0, 0.2, f.y) * (0.75 + 0.25 * sin(f.x * 3.14159));
		c = kleur * (0.6 + 0.5 * rand) * (0.85 + 0.3 * hash21(floor(b)));
		ruw = 0.7;
	} else if (soort == 3) {
		float plank = fract(uv.y / 0.18);
		c = kleur * (0.7 + 0.3 * smoothstep(0.0, 0.12, plank)) * (0.9 + 0.2 * ruis(vec2(uv.x * 0.6, floor(uv.y / 0.18) * 7.0)));
	} else if (soort == 5) {
		// luik: zandloperpatroon in twee kleuren
		vec2 l = fract(UV);
		float d = abs(l.x - 0.5) * 2.0 - abs(l.y - 0.5) * 2.0;
		c = d > 0.0 ? kleur : kleur2;
		ruw = 0.6;
	}
	c *= 0.88 + 0.24 * fbm(uv * 1.3);
	float s = smoothstep(sneeuw_grens, sneeuw_grens + 0.2, n.y + (fbm(uv * 3.0) - 0.5) * 0.35) * sneeuw;
	c = mix(c, vec3(0.90, 0.93, 1.0), s);
	ALBEDO = c;
	ROUGHNESS = mix(ruw, 0.55, s);
}
