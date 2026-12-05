shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D sky_texture : source_color, filter_linear_mipmap;
uniform bool textured = false;
uniform vec3 shell_color : source_color = vec3(0.373615, 0.368591, 0.383775);

void vertex() {
	// Use the view's rotation only, and put the shell behind world geometry.
	vec4 clip = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	clip.z = clip.w * 0.000001;
	POSITION = clip;
}

void fragment() {
	ALBEDO = textured ? texture(sky_texture, UV).rgb : shell_color;
	ALPHA = 1.0;
}
