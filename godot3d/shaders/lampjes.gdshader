// Lampjes (MultiMesh): kleur per lampje, alfa is een zaad. Ze ademen rustig, ze knipperen niet.
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec4 kl;
void vertex() { kl = COLOR; }
void fragment() {
	float t = 0.5 + 0.5 * sin(TIME * (0.25 + kl.a * 0.4) + kl.a * 40.0);
	ALBEDO = pow(kl.rgb, vec3(2.2)) * (2.6 + 0.8 * t);
}
