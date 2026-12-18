shader_type canvas_item;
render_mode unshaded;

uniform float dither_scale : hint_range(1.0, 8.0, 0.25) = 1.5;
uniform float strength : hint_range(0.0, 0.6, 0.005) = 0.035;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	ivec2 cell = ivec2(floor(FRAGCOORD.xy / max(dither_scale, 1.0))) % 4;
	float threshold = (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
	COLOR = vec4(vec3(step(0.5, threshold)), abs(threshold - 0.5) * strength);
}
