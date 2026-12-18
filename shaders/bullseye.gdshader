shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Flat see-through bullseye lying on the water.

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float ring = step(0.5, fract(r * 2.5));
	vec3 color = mix(vec3(0.9, 0.15, 0.15), vec3(1.0), ring);
	if (r < 0.12) {
		color = vec3(1.0, 0.85, 0.1);
	}
	ALBEDO = color;
	ALPHA = 0.55;
}
