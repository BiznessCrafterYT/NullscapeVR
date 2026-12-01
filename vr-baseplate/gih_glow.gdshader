shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float opacity = 0.64;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz, 0.0),
		MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = tint.rgb;
	ALPHA = opacity * pow(1.0 - smoothstep(0.12, 1.0, r), 2.0);
}
