shader_type spatial;
// Trees and reeds: per-instance tint (MultiMesh colors) and a light wind sway that grows with height.

uniform vec3 base_color : source_color = vec3(0.12, 0.30, 0.14);
uniform float sway_amount = 0.12;
uniform float sway_speed = 1.2;
uniform float sway_base_y = 0.0;

varying vec3 v_tint;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 0.35 + origin.z * 0.27;
	float weight = max(VERTEX.y - sway_base_y, 0.0);
	VERTEX.x += sin(TIME * sway_speed + phase) * sway_amount * weight * 0.1;
	VERTEX.z += cos(TIME * sway_speed * 0.8 + phase) * sway_amount * weight * 0.1;
	v_tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = base_color * v_tint;
	ROUGHNESS = 0.9;
}
