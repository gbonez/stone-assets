shader_type spatial;
// Procedural ground: wet sand at the waterline, rippled dry sand and pebble patches on the beach,
// pine litter higher up, a grassy meadow with a dirt path and campsite in the clearing behind the beach,
// and bare rock on steep slopes. Fine detail comes from the tiling assets/textures/ground_detail.png
// (R: grain, G: blotches, B: pebble cells), sampled at four scales.

uniform vec3 wet_sand : source_color = vec3(0.30, 0.26, 0.20);
uniform vec3 dry_sand : source_color = vec3(0.66, 0.58, 0.44);
uniform vec3 pebble_dark : source_color = vec3(0.32, 0.31, 0.30);
uniform vec3 pebble_light : source_color = vec3(0.62, 0.60, 0.56);
uniform vec3 forest_floor : source_color = vec3(0.17, 0.22, 0.10);
uniform vec3 rock_color : source_color = vec3(0.35, 0.34, 0.33);
uniform vec3 island_grass : source_color = vec3(0.24, 0.50, 0.15);
uniform vec2 island_center = vec2(8.0, -50.0);

uniform vec3 meadow_dark : source_color = vec3(0.16, 0.34, 0.08);
uniform vec3 meadow_light : source_color = vec3(0.36, 0.52, 0.15);
uniform vec3 clover_color : source_color = vec3(0.26, 0.5, 0.2);
uniform vec3 path_dirt : source_color = vec3(0.46, 0.35, 0.23);
uniform sampler2D ground_detail : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;

// Set at runtime by the clearing: (min x, min z, max x, max z) of the meadow, the path polyline and the camp.
uniform vec4 meadow_rect = vec4(0.0);
uniform vec2 camp_center = vec2(0.0);
uniform vec2 path_points[40];
uniform int path_count = 0;
uniform float path_half_width = 0.85;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	return length(p - (a + ab * t));
}

float path_distance(vec2 p) {
	float best = 1000.0;
	for (int i = 0; i < 39; i++) {
		if (i + 1 >= path_count) {
			break;
		}
		best = min(best, segment_distance(p, path_points[i], path_points[i + 1]));
	}
	return best;
}

float rect_mask(vec2 p, vec4 rect, float soft) {
	vec2 inside = min(p - rect.xy, rect.zw - p);
	return smoothstep(0.0, soft, min(inside.x, inside.y));
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float h = v_world_pos.y;
	float slope = 1.0 - clamp(v_world_normal.y, 0.0, 1.0);

	vec3 fine = texture(ground_detail, p * 1.9).rgb;
	vec3 mid = texture(ground_detail, p * 0.37 + vec2(0.13, 0.41)).rgb;
	vec3 broad = texture(ground_detail, p * 0.04 + vec2(0.31, 0.77)).rgb;
	vec3 huge = texture(ground_detail, p * 0.011).rgb;

	float wet = 1.0 - smoothstep(0.0, 0.2, h + (broad.g - 0.5) * 0.12);
	float dry_zone = smoothstep(0.1, 0.5, h);

	// Beach sand: soft patches, wind ripples and dark grains.
	vec3 sand = dry_sand * (0.84 + 0.3 * broad.g) * (0.93 + 0.14 * fine.r);
	float ripple = sin((p.x * 0.8 + p.y * 0.55 + broad.g * 5.0) * 9.0);
	sand *= 1.0 - 0.06 * smoothstep(0.5, 1.0, ripple) * dry_zone;
	sand *= 1.0 - 0.2 * smoothstep(0.8, 0.98, fine.g);

	// Pebble patches: the cell channel peaks at the middle of each stone.
	float cell = 1.0 - mid.b;
	float patch = smoothstep(0.35, 0.62, broad.g + (mid.g - 0.5) * 0.35);
	float pebble_mask = smoothstep(0.6, 0.78, cell) * patch;
	vec3 pebbles = mix(pebble_dark, pebble_light, mid.r) * (0.8 + 0.3 * fine.r);
	vec3 ground = mix(sand, pebbles, pebble_mask * 0.9);

	vec3 color = mix(ground, wet_sand * (0.8 + 0.4 * fine.r), wet);
	color *= mix(0.6, 1.0, smoothstep(-0.6, 0.0, h));

	// Pine litter on higher ground.
	float forest = smoothstep(0.9, 1.6, h + (broad.g - 0.5) * 0.8);
	vec3 litter = mix(forest_floor * (0.7 + 0.6 * mid.g), vec3(0.3, 0.21, 0.11), smoothstep(0.55, 0.9, fine.g) * 0.7);
	color = mix(color, litter, forest);

	float island = (1.0 - smoothstep(3.2, 6.0, distance(p, island_center))) * smoothstep(0.02, 0.3, h);
	color = mix(color, island_grass * (0.75 + 0.5 * mid.g), island);

	// The meadow behind the beach, with clover, bare patches, a dirt path and the campsite clearing.
	float meadow = rect_mask(p, meadow_rect, 6.0) * smoothstep(0.55, 1.0, h);
	vec3 grass = mix(meadow_dark, meadow_light, smoothstep(0.2, 0.8, broad.g * 0.55 + mid.g * 0.45));
	grass *= 0.86 + 0.28 * fine.r;
	grass = mix(grass, clover_color, smoothstep(0.7, 0.92, mid.r) * 0.55);
	grass = mix(grass, path_dirt * 0.8, smoothstep(0.78, 0.95, 1.0 - huge.g) * 0.55);
	color = mix(color, grass, meadow * 0.96);

	float edge_noise = (mid.r - 0.5) * 0.55 + (fine.g - 0.5) * 0.3;
	vec3 dirt = path_dirt * (0.78 + 0.4 * fine.r);
	dirt = mix(dirt, pebble_light * 0.8, smoothstep(0.82, 0.95, fine.b) * 0.6);
	float to_path = 1000.0;
	if (path_count > 1 && p.y > 8.0 && p.y < 52.0) {
		to_path = path_distance(p);
	}
	float path_mask = 1.0 - smoothstep(path_half_width - 0.15, path_half_width + 0.2, to_path + edge_noise);
	float camp_dist = distance(p, camp_center);
	float camp_mask = (1.0 - smoothstep(3.0, 4.4, camp_dist + edge_noise * 1.5)) * step(0.5, meadow_rect.z);
	vec3 soot = mix(dirt, vec3(0.09, 0.08, 0.07), 1.0 - smoothstep(0.5, 1.1, camp_dist));
	vec3 trodden = mix(dirt, soot, camp_mask);
	color = mix(color, trodden, max(path_mask, camp_mask) * 0.96);
	// A darker rim where the path presses the grass down.
	float rim = smoothstep(path_half_width + 0.1, path_half_width + 0.5, to_path + edge_noise) * (1.0 - smoothstep(path_half_width + 0.5, path_half_width + 0.9, to_path + edge_noise));
	color *= 1.0 - 0.18 * rim;

	color = mix(color, rock_color * (0.8 + 0.4 * mid.g), smoothstep(0.35, 0.6, slope));

	ALBEDO = color;
	ROUGHNESS = mix(0.95, 0.55, wet);
	METALLIC = 0.0;
}
