// Geschilderd filter: Kuwahara (penseelvlakken) plus papierkorrel en een zachte vignet.
shader_type canvas_item;

uniform sampler2D scherm : hint_screen_texture, filter_linear_mipmap;
uniform int straal = 2;
uniform float sterkte = 0.55;    // 0 = scherp beeld, 1 = alleen penseelvlakken
uniform float korrel = 0.03;
uniform float vignet = 0.25;

float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 m[4];
	vec3 s[4];
	for (int k = 0; k < 4; k++) { m[k] = vec3(0.0); s[k] = vec3(0.0); }
	int r = straal;
	for (int j = -r; j <= r; j++) {
		for (int i = -r; i <= r; i++) {
			vec3 c = texture(scherm, uv + vec2(float(i), float(j)) * px).rgb;
			if (i <= 0 && j <= 0) { m[0] += c; s[0] += c * c; }
			if (i >= 0 && j <= 0) { m[1] += c; s[1] += c * c; }
			if (i <= 0 && j >= 0) { m[2] += c; s[2] += c * c; }
			if (i >= 0 && j >= 0) { m[3] += c; s[3] += c * c; }
		}
	}
	float n = float((r + 1) * (r + 1));
	vec3 uit = vec3(0.0);
	float beste = 1e9;
	for (int k = 0; k < 4; k++) {
		vec3 gem = m[k] / n;
		vec3 v = abs(s[k] / n - gem * gem);
		float som = v.r + v.g + v.b;
		if (som < beste) { beste = som; uit = gem; }
	}
	uit = mix(texture(scherm, uv).rgb, uit, sterkte);
	float papier = fract(sin(dot(floor(FRAGCOORD.xy / 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	uit *= 1.0 - korrel * 0.5 + korrel * papier;
	vec2 v = uv - 0.5;
	uit *= 1.0 - vignet * dot(v, v) * 1.6;
	COLOR = vec4(uit, 1.0);
}
