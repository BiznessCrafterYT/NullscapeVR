shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

#include "res://fire_palette.gdshaderinc"

uniform float grid_time = 0.0;
uniform float opacity = 0.0;
uniform bool solid_color = false;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.999, 1.0);
}

void fragment() {
	ALBEDO = fire_color(UV, grid_time, solid_color);
	ALPHA = opacity;
}
