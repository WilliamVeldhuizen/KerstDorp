// Bevroren water met krassen van de schaatsen en stuifsneeuw.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"
varying vec2 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 c = mix(vec3(0.17, 0.31, 0.42), vec3(0.46, 0.62, 0.70), smoothstep(0.3, 0.7, fbm(vec2(p.x * 0.5, p.y * 1.4))));
	float kras = 0.0;
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		vec2 m = vec2(hash21(vec2(f, 1.0)), hash21(vec2(f, 2.0))) * 8.0 + p * mat2(vec2(cos(f), sin(f)), vec2(-sin(f), cos(f)));
		float d = abs(fract(length(m) * 0.45) - 0.5);
		kras += smoothstep(0.03, 0.0, d) * smoothstep(0.45, 0.65, fbm(m * 0.9));
	}
	float stuif = smoothstep(0.52, 0.68, fbm(vec2(p.x * 0.35, p.y * 0.9) + 20.0));
	c = mix(c, vec3(0.86, 0.90, 0.93), clamp(kras * 0.5 + stuif * 0.75, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = mix(0.38, 0.9, stuif);
}
