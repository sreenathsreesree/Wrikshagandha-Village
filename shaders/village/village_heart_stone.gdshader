shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;
// The round floor, its seats, steps and boulders. Nothing here ever gives way.
#include "res://shaders/village/village_heart.gdshaderinc"

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_layer = floor(COLOR.a * 255.0 + 0.5);
}

void fragment() {
	vec3 c;
	vec3 n;
	float s;
	float r;
	heart(UV, COLOR, c, n, s, r);
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump;
	AO = min(s, 1.0);
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = r;
	SPECULAR = 0.18;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.10) * ATTENUATION * LIGHT_COLOR / PI;
}
