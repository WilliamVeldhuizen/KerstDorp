// Stap 2: de richtingen gladstrijken, zodat een streek over een heel vlak dezelfde kant op loopt.
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D beeld : filter_linear;
uniform vec2 pixel = vec2(0.0016, 0.0028);
void fragment() {
	vec4 som = vec4(0.0);
	float g = 0.0;
	for (int j = -4; j <= 4; j++) {
		for (int i = -4; i <= 4; i++) {
			float w = exp(-float(i * i + j * j) / 9.0);
			som += texture(beeld, UV + vec2(float(i), float(j)) * pixel) * w;
			g += w;
		}
	}
	COLOR = vec4((som / g).rgb, 1.0);
}
