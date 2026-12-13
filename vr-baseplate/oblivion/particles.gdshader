shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D particle_texture : source_color, repeat_enable, filter_linear;
uniform float scroll_offset = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec4 particles = texture(particle_texture, UV * 4.0 + vec2(0.0, scroll_offset));
	ALBEDO = particles.rgb;
	ALPHA = particles.a * opacity;
}
