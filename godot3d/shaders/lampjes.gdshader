// Gekleurde lampjes (MultiMesh): kleur per lampje, alfa is een zaad voor het twinkelen.
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec4 kl;
void vertex() { kl = COLOR; }
void fragment() {
	float t = 0.5 + 0.5 * sin(TIME * (0.8 + kl.a * 1.6) + kl.a * 40.0);
	ALBEDO = pow(kl.rgb, vec3(2.2)) * (0.9 + 1.5 * t);
}
