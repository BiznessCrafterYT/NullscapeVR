shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D art : source_color, filter_linear_mipmap;
void fragment() {
	vec4 source = texture(art, UV);
	ALBEDO = vec3(1.0);
	ALPHA = source.a;
}
