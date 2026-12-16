shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform float intensity = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.999, 1.0);
}

void fragment() {
	float radius = length(UV * 2.0 - 1.0);
	float edge = mix(1.05, 0.32, intensity);
	ALBEDO = vec3(1.0);
	ALPHA = intensity * smoothstep(edge, edge + 0.48, radius);
}
