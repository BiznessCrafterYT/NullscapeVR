shader_type spatial;
uniform sampler2D flesh_texture : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	float flesh = texture(flesh_texture, UV * 2.0).r;
	ALBEDO = vec3(mix(0.62, 0.94, flesh), 0.0, 0.0);
	EMISSION = ALBEDO * 0.25;
}
