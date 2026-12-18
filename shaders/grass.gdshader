shader_type spatial;
render_mode cull_disabled;
// Grass, ferns, flowers and shrubs: vertex colour gives the shading, the instance colour (MultiMesh)
// tints each plant, and the tips sway in the wind.

uniform vec3 base_color : source_color = vec3(0.55, 0.85, 0.35);
uniform float sway_amount = 0.5;
uniform float sway_speed = 1.4;

varying vec3 v_color;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = origin.x * 0.31 + origin.z * 0.23;
	float weight = clamp(VERTEX.y * 2.2, 0.0, 1.0);
	weight *= weight;
	VERTEX.x += sin(TIME * sway_speed + phase) * sway_amount * weight * 0.07;
	VERTEX.z += cos(TIME * sway_speed * 0.83 + phase * 1.3) * sway_amount * weight * 0.07;
	v_color = COLOR.rgb;
}

void fragment() {
	ALBEDO = v_color * base_color * 1.25;
	ROUGHNESS = 0.9;
}
