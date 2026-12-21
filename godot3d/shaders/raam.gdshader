// Raam met roedes; 'aan' laat warm licht van binnen zien, uit weerspiegelt het donker.
shader_type spatial;

instance uniform float aan = 1.0;
instance uniform vec3 licht : source_color = vec3(1.0, 0.6, 0.27);
instance uniform vec2 ruiten = vec2(2.0, 3.0);
instance uniform float zaad = 0.0;
uniform float sterkte = 2.6;

void fragment() {
	vec2 r = fract(UV * ruiten);
	float glas = step(0.07, r.x) * step(r.x, 0.93) * step(0.06, r.y) * step(r.y, 0.94);
	float gordijn = mix(0.3, 1.0, smoothstep(0.02, 0.3, UV.x) * smoothstep(0.98, 0.7, UV.x));
	float gloed = gordijn * (0.7 + 0.45 * UV.y);
	float flakker = 1.0 + 0.06 * sin(TIME * 9.0 + zaad * 13.0) * sin(TIME * 3.7 + zaad);
	vec3 binnen = licht * gloed * flakker;
	vec3 donker = vec3(0.02, 0.03, 0.06);
	ALBEDO = mix(mix(donker, vec3(0.0), aan), vec3(0.86, 0.84, 0.78), 1.0 - glas);
	EMISSION = binnen * aan * sterkte * glas;
	ROUGHNESS = mix(0.06, 0.8, 1.0 - glas);
	SPECULAR = 0.7;
}
