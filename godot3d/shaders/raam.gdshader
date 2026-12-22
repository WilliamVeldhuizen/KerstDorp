// Raam met roedes; 'aan' laat warm licht van binnen zien. 'inhoud' is wat er in de vensterbank staat:
// 0 niets, 1 kerstboompje, 2 schappen met koopwaar, 3 kaarsenboog, 4 iemand die naar buiten kijkt.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

instance uniform float aan = 1.0;
instance uniform vec3 licht : source_color = vec3(1.0, 0.68, 0.28);
instance uniform vec2 ruiten = vec2(2.0, 3.0);
instance uniform float zaad = 0.0;
instance uniform float inhoud = 0.0;
instance uniform float breed = 1.0;            // breedte gedeeld door hoogte

void fragment() {
	vec2 q = UV * ruiten;
	vec2 rand = min(fract(q), 1.0 - fract(q));
	vec2 w = max(fwidth(q), vec2(0.001));
	vec2 g = smoothstep(vec2(0.045) - w * 0.5, vec2(0.045) + w * 0.5, rand);
	float glas = g.x * g.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float y = 1.0 - UV.y;
	float gordijn = smoothstep(0.62 + 0.22 * UV.y, 0.9, x);
	float gloed = 0.55 + 0.6 * exp(-3.0 * length((UV - vec2(0.45 + 0.1 * sin(zaad), 0.45)) * vec2(1.3, 1.0)));
	gloed *= 0.8 + 0.4 * fbm(UV * vec2(breed, 1.0) * 5.0 + zaad);
	vec3 binnen = licht * gloed;
	int wat = int(inhoud + 0.5);
	vec2 p = vec2((UV.x - 0.5) * breed, y);
	if (wat == 1) {
		vec2 b = p - vec2(0.12 * sin(zaad), 0.0);
		float laag = fract(b.y * 6.0);
		float vorm = step(abs(b.x), (0.72 - b.y) * 0.42 * (0.72 + 0.4 * (1.0 - laag))) * step(0.1, b.y);
		binnen = mix(binnen, vec3(0.03, 0.10, 0.045), vorm);
		binnen += vorm * step(0.80, hash21(floor(b * 24.0) + zaad)) * vec3(1.0, 0.5, 0.15);
	} else if (wat == 2) {
		for (int i = 0; i < 3; i++) {
			float plank = 0.08 + float(i) * 0.27;
			float cel = floor(p.x * 7.5 + float(i) * 0.4);
			float h = hash21(vec2(cel, float(i) + zaad));
			vec2 c = vec2(fract(p.x * 7.5 + float(i) * 0.4) - 0.5, (p.y - plank) * 7.5);
			float ding = step(abs(c.x), 0.26 + 0.14 * h) * step(0.0, c.y) * step(c.y, 0.5 + h * 0.9);
			vec3 kl = mix(vec3(0.42, 0.10, 0.05), mix(vec3(0.10, 0.22, 0.10), vec3(0.65, 0.42, 0.14), step(0.6, h)), step(0.33, h));
			binnen = mix(binnen, kl * (0.7 + 0.5 * gloed), ding * 0.9);
			binnen = mix(binnen, vec3(0.12, 0.05, 0.02), step(abs(p.y - plank + 0.015), 0.015));
		}
	} else if (wat == 3) {
		for (int i = 0; i < 7; i++) {
			float f = float(i) - 3.0;
			vec2 v = p - vec2(f * 0.095, 0.14 + 0.24 * (1.0 - abs(f) / 3.4));
			binnen = mix(binnen, vec3(0.20, 0.07, 0.03), step(abs(v.x), 0.012) * step(v.y, 0.0) * step(0.05, p.y));
			binnen += vec3(1.3, 0.8, 0.3) * exp(-dot(v, v) * 1800.0);
		}
	} else if (wat == 4) {
		vec2 v = p - vec2(0.14 * sin(zaad * 3.0), 0.0);
		float vorm = max(step(length(v - vec2(0.0, 0.52)), 0.11), step(length((v - vec2(0.0, 0.18)) * vec2(1.0, 0.75)), 0.2));
		binnen = mix(binnen, vec3(0.10, 0.04, 0.025), vorm * 0.88);
	}
	binnen = mix(binnen, licht * vec3(0.62, 0.22, 0.14) * (0.7 + 0.3 * sin(UV.x * 70.0)), gordijn * (wat == 2 ? 0.0 : 0.85));
	ALBEDO = mix(mix(vec3(0.02, 0.03, 0.05), vec3(0.0), aan), vec3(0.62, 0.57, 0.46), 1.0 - glas);
	EMISSION = binnen * aan * 1.55 * glas + vec3(0.015, 0.025, 0.05) * (1.0 - aan) * glas * (1.5 - UV.y);
	ROUGHNESS = mix(0.2, 0.9, 1.0 - glas);
}
