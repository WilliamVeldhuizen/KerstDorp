// Sneeuw op het plein, met een betreden stoep voor de huizen en glinsters.
shader_type spatial;
#include "res://shaders/ruis.gdshaderinc"

varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm(p * 0.6);
	vec3 c = vec3(0.84, 0.88, 0.96) * (0.88 + 0.16 * n);
	float stoep = smoothstep(0.2, 0.8, wpos.z) * smoothstep(3.4, 2.4, wpos.z);
	float vlek = smoothstep(0.35, 0.75, fbm(p * 1.2 + 3.0));
	vec3 kei = vec3(0.42, 0.42, 0.45) * (0.7 + 0.5 * ruis(p * 6.0));
	c = mix(c, kei, stoep * vlek * 0.65);
	ALBEDO = c;
	ROUGHNESS = 0.8;
	float g = hash21(floor(p * 45.0));
	EMISSION = vec3(0.8, 0.9, 1.0) * step(0.997, g) * (0.5 + 0.5 * sin(TIME * 2.5 + g * 80.0)) * 0.8;
}
