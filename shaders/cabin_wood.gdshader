shader_type spatial;
// Cabin timber: projects log, shingle and plank textures from the face direction, so one material
// covers the whole imported cabin model (walls, roof, decks) and scaled box meshes alike.
// Faces facing up or down get planks, up-facing slopes get shingles, everything else gets logs.

uniform sampler2D logs_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D logs_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D planks_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D planks_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shingles_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shingles_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

uniform vec3 log_tint : source_color = vec3(1.0);
uniform vec3 plank_tint : source_color = vec3(1.0);
uniform vec3 shingle_tint : source_color = vec3(0.62, 0.55, 0.5);
uniform float log_tile = 1.2;
uniform float plank_tile = 1.1;
uniform float shingle_tile = 1.0;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
// 0: horizontal logs on vertical faces. 1: vertical planks (doors, shutters).
uniform int wall_style = 0;

varying vec3 v_pos;
varying vec3 v_normal;

void vertex() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_pos = VERTEX * scale;
	v_normal = NORMAL;
}

void fragment() {
	vec3 n = normalize(v_normal);
	vec3 right;
	vec3 down;
	int kind;
	if (abs(n.y) > 0.88) {
		kind = 1;
		right = vec3(1.0, 0.0, 0.0);
		down = vec3(0.0, 0.0, 1.0);
	} else {
		kind = n.y > 0.2 ? 2 : 0;
		down = normalize(vec3(0.0, -1.0, 0.0) + n * n.y);
		right = normalize(cross(n, down));
	}
	vec2 uv = vec2(dot(v_pos, right), dot(v_pos, down));
	if (kind == 0 && wall_style == 1) {
		kind = 1;
		uv = vec2(uv.y, -uv.x);
		vec3 old_right = right;
		right = down;
		down = -old_right;
	}

	vec3 albedo;
	vec3 normal_sample;
	if (kind == 0) {
		vec2 t = uv / log_tile;
		albedo = texture(logs_albedo, t).rgb * log_tint;
		normal_sample = texture(logs_normal, t).xyz;
	} else if (kind == 1) {
		vec2 t = uv / plank_tile;
		albedo = texture(planks_albedo, t).rgb * plank_tint;
		normal_sample = texture(planks_normal, t).xyz;
	} else {
		vec2 t = uv / shingle_tile;
		albedo = texture(shingles_albedo, t).rgb * shingle_tint;
		normal_sample = texture(shingles_normal, t).xyz;
	}
	vec3 tangent_normal = normal_sample * 2.0 - 1.0;
	tangent_normal.xy *= normal_strength;
	vec3 object_normal = normalize(right * tangent_normal.x - down * tangent_normal.y + n * tangent_normal.z);
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(object_normal, 0.0)).xyz);
	ALBEDO = albedo;
	ROUGHNESS = 0.88;
}
