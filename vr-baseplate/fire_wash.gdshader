shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled;

uniform vec4 orange_light : source_color = vec4(1.0, 0.50588235, 0.28627451, 1.0);
uniform vec4 orange_dark : source_color = vec4(1.0, 0.38431373, 0.28627451, 1.0);
uniform vec4 orange_mid : source_color = vec4(1.0, 0.44313725, 0.28627451, 1.0);
uniform float grid_time = 0.0;
uniform float opacity = 0.0;
uniform bool solid_color = false;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.999, 1.0);
}

vec3 cell_color(vec2 cell, float seed) {
	cell = clamp(cell, vec2(0.0), vec2(14.0, 9.0));
	float random_value = fract(sin(dot(vec3(cell, seed), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	if (random_value < 0.333333) {
		return orange_light.rgb;
	}
	if (random_value < 0.666667) {
		return orange_dark.rgb;
	}
	return orange_mid.rgb;
}

vec3 gradient_grid(vec2 uv, float seed) {
	vec2 grid = uv * vec2(15.0, 10.0) - 0.5;
	vec2 cell = floor(grid);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(grid));
	vec3 top = mix(cell_color(cell, seed), cell_color(cell + vec2(1.0, 0.0), seed), weight.x);
	vec3 bottom = mix(cell_color(cell + vec2(0.0, 1.0), seed), cell_color(cell + vec2(1.0), seed), weight.x);
	return mix(top, bottom, weight.y);
}

void fragment() {
	ALBEDO = orange_dark.rgb;
	if (!solid_color) {
		float seed = floor(grid_time);
		float blend = smoothstep(0.0, 1.0, fract(grid_time));
		ALBEDO = mix(gradient_grid(UV, seed), gradient_grid(UV, seed + 1.0), blend);
	}
	ALPHA = opacity;
}
