shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	float r = length(UV - vec2(0.5))*2.0;
	float core = 1.0 - smoothstep(0.72, 0.79, r);
	float halo = 1.0 - smoothstep(0.74, 1.0, r);
	vec3 pink = vec3(1.0, 0.3215686, 0.5960784);
	ALBEDO = pink * (1.0 - core);
	ALPHA = max(core, halo * 0.9);
	EMISSION = pink * (1.0 - core) * halo;
}
