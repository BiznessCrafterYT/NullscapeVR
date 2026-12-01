shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform sampler2D portrait : source_color, filter_linear_mipmap, repeat_disable;

uniform sampler2D operator_killing : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 operator_color : source_color = vec4(0.4, 0.0, 0.018, 1.0);
uniform float operator_flash = 0.0;
uniform float opacity = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.999, 1.0);
}

void fragment() {
	vec2 viewport = VIEWPORT_SIZE;
	vec2 image_size = vec2(textureSize(portrait, 0));
	float aspect = (image_size.x / image_size.y) * (viewport.y / viewport.x);
	float height = 0.5 * min(0.68, 0.36 / aspect);
	vec2 size = vec2(height * aspect, height);
	vec2 portrait_uv = (UV - vec2(0.34666667, 0.50)) / size + vec2(0.5);
	ALBEDO = vec3(0.0);
	if (all(greaterThanEqual(portrait_uv, vec2(0.0))) && all(lessThanEqual(portrait_uv, vec2(1.0)))) {
		vec4 artwork = texture(portrait, vec2(portrait_uv.x, 1.0 - portrait_uv.y));
		ALBEDO = artwork.rgb * artwork.a;
	}
	if (operator_flash > 0.0) {
		vec2 artwork_size = vec2(textureSize(operator_killing, 0));
		float artwork_aspect = (artwork_size.x / artwork_size.y) * (viewport.y / viewport.x);
		vec2 artwork_uv = (UV - 0.5) / vec2(0.60 * artwork_aspect, 0.60) + 0.5;
		vec4 killing = texture(operator_killing, vec2(artwork_uv.x, 1.0 - artwork_uv.y));
		float inside = step(0.0, artwork_uv.x) * step(artwork_uv.x, 1.0) * step(0.0, artwork_uv.y) * step(artwork_uv.y, 1.0);
		vec3 red = operator_color.rgb * operator_flash;
		vec3 flash = mix(red, killing.rgb, 0.60 * killing.a * inside * operator_flash);
		ALBEDO = mix(ALBEDO, flash, smoothstep(0.0, 0.15, operator_flash));
	}
	ALPHA = opacity;
}
