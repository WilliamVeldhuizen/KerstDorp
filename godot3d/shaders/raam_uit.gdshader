// Ligt over een raam in de doorgerekende plaat en maakt het donker als het licht binnen uitgaat.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float aan = 1.0;
void vertex() { VERTEX.z += 0.16; }
void fragment() { ALBEDO = mix(vec3(0.10, 0.12, 0.17), vec3(1.0), aan); }
