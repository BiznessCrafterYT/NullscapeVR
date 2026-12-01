shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
varying flat vec2 center_uv;

void vertex() {
	vec4 center = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec4 clip_center = PROJECTION_MATRIX * center;
	center_uv = clip_center.xy / clip_center.w * 0.5 + 0.5;
	POSITION = PROJECTION_MATRIX * (center + vec4(VERTEX.xy, 0.0, 0.0));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	if (r >= 1.0) {
		discard;
	}
	// Sample closer to the optical center to magnify scenery.
	// The mapping meets the unwarped scene with unit slope at the rim.
	float magnification = 1.0 + 2.4 * (1.0 - smoothstep(0.0, 1.0, r));
	vec2 sample_uv = center_uv + (SCREEN_UV - center_uv) / magnification;
	ALBEDO = textureLod(scene_color, sample_uv, 0.0).rgb;
	ALPHA = 1.0;
}
