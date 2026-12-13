shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float darkness : hint_range(0.0, 1.0) = 0.0;
varying vec3 sky_direction;
void vertex() {
	sky_direction = VERTEX;
	vec4 clip = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	clip.z = clip.w * 0.000001;
	POSITION = clip;
}
void fragment() {
	float t = acos(clamp(normalize(sky_direction).y, -1.0, 1.0)) / PI;
	vec3 light_purple = vec3(0.65, 0.42, 0.85);
	vec3 dark_purple = vec3(0.13, 0.035, 0.23);
	vec3 color = mix(vec3(0.0), light_purple, smoothstep(0.10, 0.275, t));
	color = mix(color, dark_purple, smoothstep(0.275, 0.55, t));
	color = mix(color, light_purple, smoothstep(0.55, 0.775, t));
	color = mix(color, vec3(0.0), smoothstep(0.775, 0.90, t));
	ALBEDO = color * (1.0 - darkness);
	ALPHA = 1.0;
}
