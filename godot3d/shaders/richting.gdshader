// Stap 1 van het schilderen: welke kant lopen de vormen op? (structuurtensor, Sobel)
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D beeld : filter_linear;
uniform vec2 pixel = vec2(0.00078, 0.00139);
void fragment() {
	vec3 a = texture(beeld, UV + pixel * vec2(-1.0, -1.0)).rgb, b = texture(beeld, UV + pixel * vec2(0.0, -1.0)).rgb, c = texture(beeld, UV + pixel * vec2(1.0, -1.0)).rgb;
	vec3 d = texture(beeld, UV + pixel * vec2(-1.0, 0.0)).rgb, f = texture(beeld, UV + pixel * vec2(1.0, 0.0)).rgb;
	vec3 g = texture(beeld, UV + pixel * vec2(-1.0, 1.0)).rgb, h = texture(beeld, UV + pixel * vec2(0.0, 1.0)).rgb, i = texture(beeld, UV + pixel * vec2(1.0, 1.0)).rgb;
	vec3 x = (c + 2.0 * f + i - a - 2.0 * d - g) * 0.25;
	vec3 y = (g + 2.0 * h + i - a - 2.0 * b - c) * 0.25;
	COLOR = vec4(dot(x, x), dot(y, y), dot(x, y) * 0.5 + 0.5, 1.0);
}
