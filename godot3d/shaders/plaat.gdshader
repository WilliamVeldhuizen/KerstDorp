// Het vooraf doorgerekende dorp (render_dorp.py) als een vlak over het hele beeld, met zijn echte diepte: mensen lopen er
// dus voor en achter. Het licht zit in vier lagen; een lantaarn die uitgaat neemt zijn deel mee. De schaduwen van de mensen
// komen van lampen in paren (plaat.gd): een met schaduw erbij, een zonder eraf, samen blijft alleen de schaduw over.
shader_type spatial;
// ALPHA: in een gang na de mensen; als dichte vorm wordt de diepte twee keer berekend en vallen er bij een verschil gaatjes
render_mode cull_disabled, blend_mix, depth_draw_always, ambient_light_disabled, specular_disabled, fog_disabled;
#include "res://shaders/lucht.gdshaderinc"

uniform sampler2D l_maan : filter_linear;
uniform sampler2D l_ramen : filter_linear;
uniform sampler2D l_lantaarns : filter_linear;
uniform sampler2D l_lampjes : filter_linear;
uniform sampler2D normaal : filter_linear;
uniform sampler2D diepte : filter_nearest;
uniform vec4 sterkte = vec4(0.80, 1.15, 1.5, 1.0);   // maan, ramen, lantaarns, lampjes
const int LAMPEN = 24;
uniform vec4 lamp[LAMPEN];                     // plek, en hoe sterk hij in de plaat zit
uniform float lamp_aan[LAMPEN];
uniform int lampen = 0;
const int VOETEN = 64;
uniform vec4 voet[VOETEN];                     // plek en straal van wie op de grond staat
uniform int voeten = 0;
uniform sampler2D spiegel : filter_linear, hint_default_transparent;
uniform float ijs_hoogte = -100.0;
uniform float open_water = 0.0;                // het water in de haven rimpelt
uniform vec4 ijs_vorm = vec4(0.0, 0.0, 1000.0, 1000.0);

varying vec3 deel_maan;                        // hoeveel licht een schaduw hier hooguit kan wegnemen
varying vec3 deel_lamp;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

void fragment() {
	vec3 code = texelFetch(diepte, ivec2(SCREEN_UV * vec2(textureSize(diepte, 0))), 0).rgb;
	float alfa = texture(diepte, SCREEN_UV).b;
	float d = 4.0 * 65535.0 / max(1.0, floor(code.r * 255.0 + 0.5) * 256.0 + floor(code.g * 255.0 + 0.5));
	vec4 oog = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
	vec3 richting = oog.xyz / oog.w;
	richting /= -richting.z;
	bool leeg = d > 3000.0;
	vec3 plek = richting * (leeg ? 3000.0 : d);
	vec3 w = (INV_VIEW_MATRIX * vec4(plek, 1.0)).xyz;
	vec3 kijk = normalize(mat3(INV_VIEW_MATRIX) * richting);

	vec2 uv = SCREEN_UV;
	if (open_water > 0.5 && !leeg && abs(w.y - ijs_hoogte) < 0.05) {
		vec2 g = w.xz * vec2(1.1, 2.6);
		uv.x += (ruis(g + vec2(TIME * 0.22, TIME * 0.35)) - 0.5) * 0.0045;
		uv.y += (ruis(g * 1.7 + vec2(5.0 - TIME * 0.18, TIME * 0.42)) - 0.5) * 0.0060;
	}
	vec3 maan = pow(texture(l_maan, uv).rgb, vec3(2.2)) * 2.0 * sterkte.x;
	vec3 c = maan;
	c += pow(texture(l_ramen, uv).rgb, vec3(3.0)) * 16.0 * sterkte.y;
	c += pow(texture(l_lampjes, uv).rgb, vec3(3.0)) * 16.0 * sterkte.w;
	vec3 n = normalize(texture(normaal, SCREEN_UV).rgb * 2.0 - 1.0 + vec3(0.0, 1e-4, 0.0));
	float som = 1e-6;
	float over = 0.0;
	if (!leeg) {
		for (int i = 0; i < lampen; i++) {
			vec3 v = lamp[i].xyz - w;
			float a = dot(v, v) + 0.02;
			float e = lamp[i].w / a * (0.15 + max(0.0, dot(n, v) / sqrt(a)));
			som += e;
			over += e * lamp_aan[i];
		}
	}
	vec3 lantaarns = pow(texture(l_lantaarns, uv).rgb, vec3(3.0)) * 16.0 * sterkte.z;
	c += lantaarns * (leeg ? 1.0 : over / som);
	deel_maan = leeg ? vec3(0.0) : maan * 0.62;
	deel_lamp = leeg ? vec3(0.0) : min(lantaarns, vec3(1.5)) * 0.9 / som;
	if (!leeg && w.y < 0.7) {                    // waar iemand staat is de sneeuw donkerder
		float donker = 1.0;
		for (int i = 0; i < voeten; i++) {
			vec3 v = w - voet[i].xyz;
			donker *= 1.0 - 0.55 * exp(-dot(v, v * vec3(1.0, 2.0, 1.0)) / (voet[i].w * voet[i].w));
		}
		c *= donker;
	}
	if (!leeg && abs(w.y - ijs_hoogte) < 0.05 && n.y > 0.9 && length((w.xz - ijs_vorm.xy) / ijs_vorm.zw) < 1.0) {       // mensen spiegelen in het kale ijs, niet in de stuifsneeuw
		vec2 golf = vec2(ruis(w.xz * vec2(3.0, 1.2)) - 0.5, ruis(w.xz * vec2(2.0, 0.9) + 7.0) - 0.5) * vec2(0.006, 0.014);
		vec4 beeld = vec4(0.0);
		for (int i = -2; i <= 2; i++) beeld += texture(spiegel, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) + golf + vec2(0.0, float(i) * 0.0022)) * 0.2;
		float kaal = smoothstep(0.16, 0.05, dot(maan, vec3(0.33)));
		c = mix(c, pow(beeld.rgb / max(beeld.a, 0.01), vec3(2.2)) * 0.8, beeld.a * 0.6 * kaal);
	}
	float ver = clamp((d - 44.0) / 61.0, 0.0, 1.0);
	c = mix(c, vec3(0.036, 0.060, 0.118) * alfa, ver * 0.60);
	if (alfa < 0.996) {
		c += lucht(kijk, TIME) * (1.0 - alfa);
	}
	EMISSION = c;
	ALPHA = 1.0;
	ALBEDO = vec3(1.0);
	ROUGHNESS = 1.0;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	LIGHT_VERTEX = plek;
	vec4 clip = PROJECTION_MATRIX * vec4(plek, 1.0);
	DEPTH = clamp(clip.z / clip.w, 0.0, 1.0);
}

void light() {
	float teken = LIGHT_COLOR.r < 0.0 ? -1.0 : 1.0;
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += teken * ATTENUATION * deel_maan;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR.r / PI * ATTENUATION * (0.15 + max(0.0, dot(NORMAL, LIGHT))) * deel_lamp;
	}
}
