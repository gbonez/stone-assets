shader_type spatial;
// Procedural rock surface from 3D noise in object space, so there are no UV seams.

uniform vec3 base_color : source_color = vec3(0.5, 0.5, 0.5);
uniform vec3 accent_color : source_color = vec3(0.35, 0.35, 0.35);
uniform float speckle_amount : hint_range(0.0, 1.0) = 0.3;
uniform float band_strength : hint_range(0.0, 1.0) = 0.0;
uniform float vein_strength : hint_range(0.0, 1.0) = 0.0;
uniform float shininess : hint_range(0.0, 1.0) = 0.3;
uniform float seed_offset = 0.0;
uniform sampler2D paint_texture : source_color, filter_linear, repeat_enable;
uniform bool use_paint = false;

varying vec3 v_local;

float hash31(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
			mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

float fbm3(vec3 p) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 3; i++) {
		value += amplitude * noise3(p);
		p = p * 2.07 + vec3(3.1, 1.7, 5.3);
		amplitude *= 0.5;
	}
	return value / 0.875;
}

void vertex() {
	v_local = VERTEX;
}

void fragment() {
	vec3 p = v_local * 90.0 + vec3(seed_offset);
	float large = fbm3(p * 0.4);
	vec3 color = mix(base_color, accent_color, smoothstep(0.35, 0.7, large));

	float dark_speck = smoothstep(0.68, 0.78, noise3(p * 3.2));
	color = mix(color, accent_color * 0.6, dark_speck * speckle_amount);
	float light_speck = smoothstep(0.72, 0.82, noise3(p * 4.1 + vec3(11.0)));
	color = mix(color, base_color * 1.25, light_speck * speckle_amount);

	float band = 0.5 + 0.5 * sin((p.y + large * 3.0) * 0.9);
	color = mix(color, accent_color, band * band_strength * 0.6);

	float vein_field = abs(noise3(p * 0.35 + vec3(5.0)) - 0.5);
	float vein = 1.0 - smoothstep(0.0, 0.04, vein_field);
	color = mix(color, vec3(0.92), vein * vein_strength);

	if (use_paint) {
		vec4 paint = texture(paint_texture, UV);
		color = mix(color, paint.rgb, paint.a);
	}

	ALBEDO = clamp(color, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.95, 0.35, shininess);
	METALLIC = 0.0;
}
