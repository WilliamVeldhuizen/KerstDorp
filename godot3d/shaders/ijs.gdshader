// Bevroren water: donker en glad, met barsten in de diepte, krassen van de schaatsen en stuifsneeuw.
// De spiegeling van lampjes en gevels komt van SSR (dorp.gd) en van de lampen zelf.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"
uniform float water = 0.0;            // 1 = open water in plaats van ijs
varying vec2 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

float barst(vec2 q) {                 // dunne grillige lijnen
	float a = abs(fbm(q) - 0.5);
	return smoothstep(0.012, 0.0, a) * smoothstep(0.35, 0.6, fbm(q * 0.6 + 9.0));
}

void fragment() {
	vec3 kijk = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
	vec2 schuin = kijk.xz / max(0.15, -kijk.y);
	vec3 c = mix(vec3(0.030, 0.085, 0.13), vec3(0.10, 0.22, 0.29), smoothstep(0.3, 0.7, fbm(vec2(p.x * 0.45, p.y * 1.1))));
	c += vec3(0.16, 0.24, 0.28) * barst(p * 0.55);
	c += vec3(0.08, 0.13, 0.16) * barst((p + schuin * 0.18) * 0.55);       // dezelfde barst, dieper
	c += vec3(0.07, 0.10, 0.12) * smoothstep(0.62, 0.78, fbm((p + schuin * 0.3) * 2.4));   // luchtbellen
	float kras = 0.0;
	for (int i = 0; i < 7; i++) {
		float f = float(i);
		vec2 m = vec2(hash21(vec2(f, 1.0)), hash21(vec2(f, 2.0))) * 8.0 + p * mat2(vec2(cos(f), sin(f)), vec2(-sin(f), cos(f)));
		float d = abs(fract(length(m) * 0.45) - 0.5);
		kras += smoothstep(0.012, 0.0, d) * smoothstep(0.42, 0.62, fbm(m * 0.9));
	}
	float stuif = smoothstep(0.50, 0.74, fbm(vec2(p.x * 0.35, p.y * 0.9) + 20.0) + 0.10 * (fbm(p * 6.0) - 0.5));
	float wit = clamp(kras * 0.45 + stuif * 0.85, 0.0, 1.0);
	ALBEDO = mix(c, vec3(0.86, 0.90, 0.95), wit);
	ROUGHNESS = mix(0.10 + 0.10 * fbm(p * 1.3), 0.9, wit);
	SPECULAR = 0.6;
	vec2 e = vec2(0.03, 0.0);
	float h = fbm(p * 0.8);
	if (water > 0.5) {
		ALBEDO = vec3(0.012, 0.035, 0.055);
		ROUGHNESS = 0.08;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4((h - fbm(p * 0.8 + e.xy)) * 0.35, 1.0, (h - fbm(p * 0.8 + e.yx)) * 0.35, 0.0)).xyz);
}
