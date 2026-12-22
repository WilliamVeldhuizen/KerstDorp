// Sparrentakken: kaarten met een getekende tak (texturen/tak.png). COLOR = tint, COLOR.a = hoeveel sneeuw.
shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;
#include "res://shaders/ruis.gdshaderinc"
uniform sampler2D tak : filter_linear_mipmap_anisotropic, repeat_disable;
varying float vlek;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vlek = fbm(wp.xz * 1.3 + wp.y * 0.9);
}

void fragment() {
	vec4 t = texture(tak, UV);
	if (!FRONT_FACING) NORMAL = -NORMAL;          // de normaal wijst altijd uit de boom
	vec3 groen = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * (0.25 + 1.5 * t.r * t.r);
	float s = smoothstep(0.42, 0.62, t.g * (0.55 + vlek) * max(COLOR.a, 0.0));
	ALBEDO = mix(groen, vec3(0.80, 0.85, 0.93) * (0.72 + 0.28 * t.r), s);
	ROUGHNESS = mix(0.65, 0.9, s);
	SPECULAR = 0.25;
	BACKLIGHT = groen * 0.5;
	// in de verte vervagen losse naalden tot niets; daar telt een half bedekte pixel dus ook mee
	vec2 px = max(abs(dFdx(UV)), abs(dFdy(UV))) * vec2(512.0, 1024.0);
	float ver = clamp(log2(max(1.0, max(px.x, px.y))) * 0.22, 0.0, 1.0);
	ALPHA = clamp(t.a * (1.0 + ver * 1.6), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(512.0, 1024.0);
}
