shader_type spatial;

// #FAFDFE in sRGB. Godot converts source colors for the active renderer.
uniform vec4 tile_white : source_color = vec4(0.980392157, 0.992156863, 0.996078431, 1.0);
// Zero means clean, negative means a whole-tile effect, otherwise a
// contiguous range of world-space spheres for just this tile.
instance uniform ivec2 flesh_range = ivec2(0);
uniform sampler2D flesh_spheres : filter_nearest, repeat_disable;
uniform sampler2D flesh_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform float whitening = 0.0;
uniform sampler2D hollow_events : filter_nearest, repeat_disable;
uniform int hollow_count = 0;
instance uniform bool icy = false;
instance uniform vec4 fanny_pack_tint : source_color = vec4(0.0);

instance uniform float breaking_age = -1.0;
instance uniform float breaking_duration = 6.0;
varying vec3 tile_position;
varying float top;

void vertex() {
	tile_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	top = NORMAL.y > 0.05 ? 1.0 : 0.0;

}

void fragment() {
	// Latest covering event wins: a repair overrides older overlapping cuts.
	for (int i = hollow_count - 1; i >= 0; i--) {
		vec4 event = texelFetch(hollow_events, ivec2(i, 0), 0);
		if (distance(tile_position, event.xyz) <= abs(event.w)) {
			if (event.w > 0.0) { discard; }
			break;
		}
	}
	vec2 square = tile_position.xz / 1.3716;
	float checker = mod(floor(square.x) + floor(square.y), 2.0);
	// Filter subpixel checks as the route recedes into the distance.
	vec2 footprint = fwidth(square);
	float edges = max(1.0 - smoothstep(0.0, footprint.x, abs(fract(square.x + 0.5) - 0.5)),
		1.0 - smoothstep(0.0, footprint.y, abs(fract(square.y + 0.5) - 0.5)));
	float blend = max(edges, smoothstep(0.25, 1.0, max(footprint.x, footprint.y)));
	ALBEDO = tile_white.rgb * mix(mix(1.0, mix(checker, 0.5, blend), top), 1.0, whitening);
	if (icy) {
		vec3 blue = mix(vec3(0.24, 0.62, 0.89), vec3(0.68, 0.89, 1.0), mix(checker, 0.5, blend));
		ALBEDO = mix(mix(vec3(0.42, 0.72, 0.92), blue, top), tile_white.rgb, whitening);
	}
	if (fanny_pack_tint.a > 0.0) {
		ALBEDO = mix(fanny_pack_tint.rgb, tile_white.rgb, whitening);
	}
	bool infected = flesh_range.y < 0;
	for (int i = 0; i < flesh_range.y; i++) {
		int index = flesh_range.x + i;
		vec4 sphere = texelFetch(flesh_spheres, ivec2(index % 256, index / 256), 0);
		vec3 offset = tile_position - sphere.xyz;
		if (dot(offset, offset) <= abs(sphere.w)) {
			infected = sphere.w > 0.0;
			break;
		}
	}
	if (infected) {
		vec3 n = abs(normalize(cross(dFdx(tile_position), dFdy(tile_position))));
		vec2 plane = n.y >= max(n.x, n.z) ? tile_position.xz : (n.x > n.z ? tile_position.zy : tile_position.xy);
		ALBEDO = texture(flesh_texture, plane / 1.3716).rgb;
	}
	if (breaking_age >= 0.0) {
		vec3 n = abs(normalize(cross(dFdx(tile_position), dFdy(tile_position))));
		vec2 plane = n.y >= max(n.x, n.z) ? tile_position.xz : (n.x > n.z ? tile_position.zy : tile_position.xy);
		vec2 moving = (plane - normalize(vec2(1.0, 1.0)) * breaking_age * 1.5) * 2.2;
		vec2 cell = floor(moving);
		vec2 uv = fract(moving);
		float flip = step(0.5, fract(sin(dot(cell, vec2(27.13, 59.41))) * 15371.89));
		float crack = abs(uv.y - mix(uv.x, 1.0 - uv.x, flip));
		float seam = min(crack, min(uv.x, uv.y));
		float damage = clamp(breaking_age / breaking_duration, 0.0, 1.0);
		float width = 0.035 + damage * 0.13;
		float white_line = 1.0 - smoothstep(width * 0.4, width * 0.65, seam);
		float black_outline = 1.0 - smoothstep(width * 0.85, width, seam);
		float white_tile = step(breaking_duration - 1.5, breaking_age);
		float unlit_mask = max(black_outline, white_tile);
		ALBEDO *= 1.0 - unlit_mask;
		SPECULAR = 0.5 * (1.0 - unlit_mask);
		EMISSION = tile_white.rgb * mix(white_tile, white_line, black_outline);
	}
}
