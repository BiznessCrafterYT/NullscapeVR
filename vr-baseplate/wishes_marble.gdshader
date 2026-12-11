shader_type spatial;
uniform bool spent = false;
varying vec3 stone_position;

void vertex() {
	stone_position = VERTEX;
}

void fragment() {
	vec3 p = stone_position;
	float flow = p.x * 11.0 + p.y * 4.0 + p.z * 7.0;
	flow += sin(p.y * 7.0 + p.z * 9.0) * 1.3 + sin(dot(p, vec3(37.0, 23.0, 29.0))) * 0.2;
	float veins = pow(1.0 - abs(sin(flow)), 14.0);
	vec3 marble = mix(vec3(0.91, 0.88, 0.81), vec3(0.42, 0.44, 0.45), veins * 0.72);
	ALBEDO = marble * (spent ? 0.48 : 1.0);
	ROUGHNESS = 0.4;
}
