shader_type sky;
#include "res://shaders/lucht.gdshaderinc"

void sky() {
	COLOR = AT_CUBEMAP_PASS ? mix(horizon, boven, clamp(EYEDIR.y, 0.0, 1.0)) : lucht(normalize(EYEDIR), TIME);
}
