shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;
uniform sampler2D source_texture : filter_linear, repeat_disable;
void fragment() {
	vec2 px = vec2(1.0 / 1024.0, 1.0 / 896.0) * 3.0;
	vec4 c = texture(source_texture, UV) * 0.25;
	c += texture(source_texture, UV + vec2(px.x, 0.0)) * 0.125;
	c += texture(source_texture, UV - vec2(px.x, 0.0)) * 0.125;
	c += texture(source_texture, UV + vec2(0.0, px.y)) * 0.125;
	c += texture(source_texture, UV - vec2(0.0, px.y)) * 0.125;
	c += texture(source_texture, UV + px) * 0.0625;
	c += texture(source_texture, UV - px) * 0.0625;
	c += texture(source_texture, UV + vec2(px.x, -px.y)) * 0.0625;
	c += texture(source_texture, UV + vec2(-px.x, px.y)) * 0.0625;
	ALBEDO = c.rgb / max(c.a, 0.001);
	ALPHA = c.a * 0.5;
}
