// Gedeelde ruisfuncties.
float hash21(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
// Voor hele getallen, met gehele rekenkunde: twee buurvakjes komen dan altijd op precies dezelfde hoekwaarde uit.
float hoek(vec2 i) {
	uvec2 q = uvec2(ivec2(i)) * uvec2(1597334673u, 3812015801u);
	return float(((q.x ^ q.y) * 1597334673u) >> 8u) / 16777216.0;
}
float ruis(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hoek(i), hoek(i + vec2(1.0, 0.0)), f.x),
			   mix(hoek(i + vec2(0.0, 1.0)), hoek(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	mat2 d = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));      // elke laag gedraaid: geen zichtbaar raster
	vec2 q = d * p;
	vec2 r = d * d * q;
	return ruis(q) * 0.5 + ruis(r * 2.03) * 0.3 + ruis(d * r * 4.1) * 0.2;
}
