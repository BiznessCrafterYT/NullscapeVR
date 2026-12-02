shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform float stretch_y : hint_range(0.0, 1.0);
uniform int frame;

void vertex() {
	float width = 0.65;
	float aspect = PROJECTION_MATRIX[1][1] / PROJECTION_MATRIX[0][0];
	float height = width * aspect * 50.0 / 322.0;
	POSITION = vec4(VERTEX.xy * vec2(width, height * stretch_y) + vec2(0.0, -0.26), 0.999, 1.0);
}

void fragment() {
	vec2 sample_uv = vec2((clamp(UV.x, 0.002, 0.998) + float(frame)) / 3.0, UV.y);
	vec4 color = texture(art, sample_uv);
	ALBEDO = color.rgb;
	ALPHA = color.a;
}
