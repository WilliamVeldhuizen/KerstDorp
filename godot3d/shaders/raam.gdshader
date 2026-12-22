// Raam met roedes; 'aan' laat warm licht van binnen zien.
shader_type spatial;

instance uniform float aan = 1.0;
instance uniform vec3 licht : source_color = vec3(1.0, 0.68, 0.28);
instance uniform vec2 ruiten = vec2(2.0, 3.0);
instance uniform float zaad = 0.0;

void fragment() {
	vec2 q = UV * ruiten;
	vec2 rand = min(fract(q), 1.0 - fract(q));
	vec2 w = max(fwidth(q), vec2(0.001));
	vec2 g = smoothstep(vec2(0.055) - w * 0.5, vec2(0.055) + w * 0.5, rand);
	float glas = g.x * g.y;
	float x = abs(UV.x - 0.5) * 2.0;
	float gordijn = smoothstep(0.55 + 0.25 * UV.y, 0.95, x);      // opgebonden gordijnen
	float gloed = 0.62 + 0.5 * exp(-3.0 * length((UV - vec2(0.5, 0.6)) * vec2(1.3, 1.0)));
	vec3 binnen = mix(licht * gloed, licht * vec3(0.75, 0.35, 0.25) * 0.8, gordijn);
	binnen *= 1.0 + 0.05 * sin(TIME * 8.0 + zaad * 13.0) * sin(TIME * 3.1 + zaad);
	ALBEDO = mix(mix(vec3(0.03, 0.05, 0.10), vec3(0.0), aan), vec3(0.85, 0.83, 0.78), 1.0 - glas);
	EMISSION = binnen * aan * 1.75 * glas + vec3(0.02, 0.035, 0.08) * (1.0 - aan) * glas * (1.5 - UV.y);
	ROUGHNESS = mix(0.15, 0.8, 1.0 - glas);
}
