shader_type spatial;

uniform vec4 stone_color : source_color = vec4(0.42, 0.41, 0.4, 1.0);

void fragment() {
	ALBEDO = stone_color.rgb;
	ROUGHNESS = 0.95;
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
}
