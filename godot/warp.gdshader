// Trekt het dorp per vlak papier recht.
// Voor elk beamerpixel: in welk vlak valt het, en welk stukje van het dorp hoort daar?
// Buiten de vlakken blijft het zwart, zodat er geen licht op de kozijnbalk of het glas valt.
shader_type canvas_item;

uniform bool aan = false;
uniform int aantal = 0;
uniform vec2 maat = vec2(1280.0, 720.0);
// Per vlak: homografie beamerpixel -> eenheidsvierkant (drie rijen), en het gebied in het dorp (uv: x, y, b, h).
uniform vec3 rij0[4];
uniform vec3 rij1[4];
uniform vec3 rij2[4];
uniform vec4 gebied[4];

void fragment() {
	if (!aan) {
		COLOR = texture(TEXTURE, UV);
	} else {
		vec3 p = vec3(UV * maat, 1.0);
		vec4 kleur = vec4(0.0, 0.0, 0.0, 1.0);
		for (int i = 0; i < 4; i++) {
			if (i >= aantal) {
				break;
			}
			float w = dot(rij2[i], p);
			vec2 s = vec2(dot(rij0[i], p), dot(rij1[i], p)) / w;
			if (s.x >= 0.0 && s.x <= 1.0 && s.y >= 0.0 && s.y <= 1.0) {
				kleur = texture(TEXTURE, gebied[i].xy + s * gebied[i].zw);
				break;
			}
		}
		COLOR = kleur;
	}
}
