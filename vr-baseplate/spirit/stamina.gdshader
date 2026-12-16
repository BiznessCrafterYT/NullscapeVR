shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform float charge : hint_range(0, 1) = 1.0;

float capsule(vec2 p, float half_length, float radius) {
	p.x -= clamp(p.x, -half_length, half_length);
	return length(p) - radius;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(10.0, 1.0);
	float rim = abs(capsule(p, 4.5, 0.425)) - 0.055;
	float fill = capsule(p, max(0.0, charge * 4.74 - 0.24), min(0.24, charge * 4.74));
	float aa = max(fwidth(p.y), 0.012);
	ALBEDO = vec3(1.0);
	ALPHA = 1.0 - smoothstep(-aa, aa, min(rim, charge > 0.0 ? fill : 1.0));
}
