// Gedeelde ruisfuncties.
float hash21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruis(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
			   mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) {
	mat2 d = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));      // elke laag gedraaid: geen zichtbaar raster
	vec2 q = d * p;
	vec2 r = d * d * q;
	return ruis(q) * 0.5 + ruis(r * 2.03) * 0.3 + ruis(d * r * 4.1) * 0.2;
}
