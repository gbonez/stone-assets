shader_type spatial;
// Lake surface: sine-sum waves, depth-based tint, shoreline foam. Physics treats the water as flat at y = 0.

uniform vec3 shallow_color : source_color = vec3(0.20, 0.62, 0.62);
uniform vec3 deep_color : source_color = vec3(0.03, 0.18, 0.30);
uniform float depth_fade_distance = 3.0;
uniform float foam_distance = 0.35;
uniform float wave_height = 0.025;
uniform float wave_speed = 0.8;
uniform sampler2D depth_texture : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 v_world_pos;

const int WAVE_COUNT = 5;
const vec2 WAVE_DIR[5] = vec2[5](vec2(1.0, 0.2), vec2(-0.6, 0.8), vec2(0.3, -1.0), vec2(0.9, 0.9), vec2(-1.0, -0.4));
const float WAVE_FREQ[5] = float[5](0.9, 1.7, 2.9, 4.6, 7.3);
const float WAVE_AMP[5] = float[5](1.0, 0.6, 0.35, 0.2, 0.12);
const float WAVE_RATE[5] = float[5](1.0, 1.3, 1.7, 2.2, 2.8);

float wave_value(vec2 p, float t) {
	float h = 0.0;
	for (int i = 0; i < WAVE_COUNT; i++) {
		vec2 d = normalize(WAVE_DIR[i]);
		h += WAVE_AMP[i] * sin(dot(p, d) * WAVE_FREQ[i] + t * WAVE_RATE[i] * wave_speed * 2.0);
	}
	return h;
}

vec2 wave_gradient(vec2 p, float t) {
	vec2 g = vec2(0.0);
	for (int i = 0; i < WAVE_COUNT; i++) {
		vec2 d = normalize(WAVE_DIR[i]);
		float c = WAVE_AMP[i] * WAVE_FREQ[i] * cos(dot(p, d) * WAVE_FREQ[i] + t * WAVE_RATE[i] * wave_speed * 2.0);
		g += c * d;
	}
	return g;
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave_value(world.xz, TIME) * wave_height;
	v_world_pos = world;
}

void fragment() {
	vec2 g = wave_gradient(v_world_pos.xz, TIME) * 0.04;
	vec3 world_normal = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(world_normal, 0.0)).xyz);

	float water_depth = 3.0;
	if (PROJECTION_MATRIX[3][3] < 0.5) {
		float scene_depth = texture(depth_texture, SCREEN_UV).r;
		vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, scene_depth);
		vec4 scene_view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
		scene_view.xyz /= scene_view.w;
		water_depth = max(-scene_view.z + VERTEX.z, 0.0);
	}

	float depth_mix = 1.0 - exp(-water_depth / depth_fade_distance);
	vec3 color = mix(shallow_color, deep_color, depth_mix);

	float foam = 1.0 - smoothstep(0.0, foam_distance, water_depth);
	foam *= 0.6 + 0.4 * sin(v_world_pos.x * 3.0 + TIME * 1.5) * sin(v_world_pos.z * 2.7 - TIME);
	foam = clamp(foam, 0.0, 1.0);

	ALBEDO = mix(color, vec3(0.95), foam * 0.8);
	ALPHA = clamp(mix(0.35, 0.92, depth_mix) + foam * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(0.06, 0.6, foam);
	METALLIC = 0.0;
	SPECULAR = 0.6;
}
