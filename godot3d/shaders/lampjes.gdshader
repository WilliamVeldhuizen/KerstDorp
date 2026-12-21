// Gekleurde lampjes (MultiMesh): de kleur komt per lampje uit COLOR, alfa is een zaad voor het twinkelen.
shader_type spatial;
render_mode unshaded;
varying vec4 kl;
void vertex() { kl = COLOR; }
void fragment() {
	float t = 0.55 + 0.45 * sin(TIME * (1.2 + kl.a * 2.0) + kl.a * 40.0);
	ALBEDO = kl.rgb * (1.5 + 3.0 * t);
}
