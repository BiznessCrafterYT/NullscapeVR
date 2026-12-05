shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec4 outline_color : source_color = vec4(1.0);
varying flat float silhouette;

void vertex() {
	vec3 view_position = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 edge_start = (MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	vec3 edge_end = (MODELVIEW_MATRIX * vec4(CUSTOM1.xyz, 1.0)).xyz;
	vec3 toward_eye = -normalize(edge_start + edge_end);
	float facing_a = dot(MODELVIEW_NORMAL_MATRIX * NORMAL, toward_eye);
	float facing_b = dot(MODELVIEW_NORMAL_MATRIX * CUSTOM2.xyz, toward_eye);
	silhouette = float(facing_a * facing_b <= 0.0);
	vec4 a = PROJECTION_MATRIX * vec4(edge_start, 1.0);
	vec4 b = PROJECTION_MATRIX * vec4(edge_end, 1.0);
	vec4 clip = PROJECTION_MATRIX * vec4(view_position, 1.0);
	vec2 edge = (b.xy / max(b.w, 0.001) - a.xy / max(a.w, 0.001)) * VIEWPORT_SIZE;
	vec2 across = vec2(-edge.y, edge.x) / max(length(edge), 0.001);
	float half_width_px = max(0.6, abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.00175 / max(2.0 * clip.w, 0.001));
	clip.xy += across * (CUSTOM0.w * half_width_px) * (2.0 / VIEWPORT_SIZE) * clip.w;
	POSITION = clip;
}

void fragment() {
	if (silhouette < 0.5) {
		discard;
	}
	ALBEDO = outline_color.rgb;
	ALPHA = outline_color.a;
}
