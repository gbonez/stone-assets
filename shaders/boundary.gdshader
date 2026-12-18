shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Invisible play boundary: appears only near the player, pulses where the player pushes against it.
// UV.x is distance along the wall in meters, UV.y is height above the wall base in meters.

uniform vec3 player_pos = vec3(0.0, 0.0, 1000.0);
uniform vec3 pulse_pos = vec3(0.0);
uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform vec4 wall_color : source_color = vec4(0.35, 0.85, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(1.0, 0.75, 0.35, 1.0);
uniform float reveal_start = 1.0;
uniform float reveal_end = 5.0;
uniform float wall_height = 6.0;
uniform float max_alpha = 0.55;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_player = v_world_pos - player_pos;
	float dist = length(vec2(length(to_player.xz), to_player.y * 0.4));
	float reveal = 1.0 - smoothstep(reveal_start, reveal_end, dist);

	vec2 g = UV * 0.9 + vec2(TIME * 0.12, -TIME * 0.18);
	vec2 cell = abs(fract(g) - 0.5);
	float grid = smoothstep(0.40, 0.5, max(cell.x, cell.y));
	float sweep = 0.5 + 0.5 * sin((UV.x + UV.y) * 1.6 - TIME * 2.0);

	float fade = 1.0 - smoothstep(wall_height - 2.0, wall_height, UV.y);
	fade *= smoothstep(0.0, 0.8, UV.y);

	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	float hit = pulse * (1.0 - smoothstep(0.0, 7.0, distance(v_world_pos, pulse_pos)));

	float strength = reveal * (0.10 + 0.30 * grid + 0.20 * sweep + 0.30 * rim) + hit * 0.8;
	vec3 color = mix(wall_color.rgb, accent_color.rgb, clamp(hit, 0.0, 1.0));

	ALBEDO = color * (0.8 + 0.6 * grid);
	ALPHA = clamp(strength, 0.0, 1.0) * fade * max_alpha;
}
