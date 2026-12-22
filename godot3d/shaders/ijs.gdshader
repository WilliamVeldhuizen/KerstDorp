// Bevroren vijver met krassen van de schaatsen.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"
varying vec2 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 c = mix(vec3(0.24, 0.46, 0.68), vec3(0.50, 0.70, 0.86), fbm(p * 0.8));
	float kras = 0.0;
	for (int i = 0; i < 5; i++) {
		float f = float(i);
		vec2 m = vec2(hash21(vec2(f, 1.0)), hash21(vec2(f, 2.0))) * 8.0 + p * mat2(vec2(cos(f), sin(f)), vec2(-sin(f), cos(f)));
		float d = abs(fract(length(m) * 0.45) - 0.5);
		kras += smoothstep(0.03, 0.0, d) * step(0.5, ruis(m * 0.9));
	}
	ALBEDO = mix(c, vec3(0.88, 0.94, 1.0), clamp(kras, 0.0, 1.0) * 0.55);
	ROUGHNESS = 0.42;
	SPECULAR = 0.7;
}
