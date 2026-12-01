shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform float phase;
uniform int left_count = 3;
uniform bool stereo = true;

void vertex() {
	POSITION = vec4(VERTEX.xy * vec2(1.08, 0.56), 0.999, 1.0);
}

void fragment() {
	float coverage = 0.0;
	for (int i = 0; i < 7; i++) {
		int eye = (i * 3) % 7 < left_count ? VIEW_MONO_LEFT : VIEW_RIGHT;
		if (!stereo || VIEW_INDEX == eye) {
			float t = phase + float(i) * TAU / 7.0;
			vec2 center = vec2(0.5 + 0.36 * sin(t), 0.5 + 0.26 * sin(2.0 * t));
			vec2 point = (UV - center) * vec2(3.86, 2.0);
			float angle = atan(point.y, point.x);
			float edge = mix(0.020, 0.041, pow(0.5 + 0.5 * cos(5.0 * angle), 2.0));
			coverage = max(coverage, 1.0 - smoothstep(edge - 0.004, edge, length(point)));
		}
	}
	if (coverage <= 0.0) {
		discard;
	}
	ALBEDO = vec3(1.0, 0.83, 0.15);
	ALPHA = coverage;
}
