shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

#include "res://fire_palette.gdshaderinc"

uniform float grid_time = 0.0;
uniform bool solid_color = false;
varying vec2 pool_uv;

void vertex() {
	pool_uv = VERTEX.xz + vec2(0.5);
}

void fragment() {
	ALBEDO = fire_color(pool_uv, grid_time, solid_color);
	ALPHA = 0.44;
}
