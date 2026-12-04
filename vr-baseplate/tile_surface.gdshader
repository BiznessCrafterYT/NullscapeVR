shader_type spatial;

uniform bool fleshed = false;
uniform sampler2D flesh_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform float whitening = 0.0;
instance uniform bool icy = false;
instance uniform vec4 fanny_pack_tint : source_color = vec4(0.0);

varying vec3 tile_position;
varying float top;

void vertex() {
	tile_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	top = NORMAL.y > 0.05 ? 1.0 : 0.0;

}

void fragment() {
	vec2 square = tile_position.xz / 1.3716;
	float checker = mod(floor(square.x) + floor(square.y), 2.0);
	// Filter subpixel checks as the route recedes into the distance.
	vec2 footprint = fwidth(square);
	float edges = max(1.0 - smoothstep(0.0, footprint.x, abs(fract(square.x + 0.5) - 0.5)),
		1.0 - smoothstep(0.0, footprint.y, abs(fract(square.y + 0.5) - 0.5)));
	float blend = max(edges, smoothstep(0.25, 1.0, max(footprint.x, footprint.y)));
	ALBEDO = vec3(mix(mix(1.0, mix(checker, 0.5, blend), top), 1.0, whitening));
	if (icy) {
		vec3 blue = mix(vec3(0.24, 0.62, 0.89), vec3(0.68, 0.89, 1.0), mix(checker, 0.5, blend));
		ALBEDO = mix(mix(vec3(0.42, 0.72, 0.92), blue, top), vec3(1.0), whitening);
	}
	if (fleshed) {
		vec3 n = abs(normalize(cross(dFdx(tile_position), dFdy(tile_position))));
		vec2 plane = n.y >= max(n.x, n.z) ? tile_position.xz : (n.x > n.z ? tile_position.zy : tile_position.xy);
		ALBEDO = texture(flesh_texture, plane / 1.3716).rgb;
	}
	if (fanny_pack_tint.a > 0.0) {
		ALBEDO = mix(fanny_pack_tint.rgb, vec3(1.0), whitening);
	}
}
