// Materiaalfoto's (../texturen_maken.py). foto() leest een laag; uv is in meters, met y omhoog.
uniform sampler2DArray fotokleur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray fotodetail : filter_linear_mipmap_anisotropic, repeat_enable;
const int PLEISTER = 0; const int STEEN = 1; const int PLANK = 2; const int PAN = 3; const int RIET = 4;
const int SNEEUW = 5; const int KEI = 6; const int WOL = 7; const int BAST = 8;

// kleur: rond 1.0, om mee te vermenigvuldigen. detail: xy = helling, z = ruwheid.
void foto(int laag, vec2 uv, float maat, out vec3 kleur, out vec3 detail) {
	vec3 p = vec3(uv.x / maat, -uv.y / maat, float(laag));
	kleur = texture(fotokleur, p).rgb * 4.0;
	detail = texture(fotodetail, p).rgb;
	detail.xy = detail.xy * 2.0 - 1.0;
}
