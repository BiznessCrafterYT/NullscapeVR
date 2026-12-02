shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.10, 0.84, 0.54, 1.0);
uniform vec4 top_color : source_color = vec4(0.08, 0.48, 0.93, 1.0);
uniform float half_height = 1.0;
uniform bool spent = false;

varying float pillar_height;

void vertex() {
	pillar_height = VERTEX.y;
}

void fragment() {
	float height_fraction = smoothstep(-half_height, half_height, pillar_height);
	ALBEDO = spent ? vec3(0.133) : mix(base_color.rgb, top_color.rgb, height_fraction);
}
