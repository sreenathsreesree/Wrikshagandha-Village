shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;
// The great tree's wood: as the stone, but it opens for the player as every
// tree does, and its hanging roots sway.
#include "res://shaders/village/village_heart.gdshaderinc"

uniform float reveal_radius = 1.5;
uniform float reveal_height = 0.4;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_layer = floor(COLOR.a * 255.0 + 0.5);
	VERTEX += v_wind(v_world, UV2.x, TIME) * 1.6;
}

void fragment() {
	if (v_dithered_out(v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height), FRAGCOORD.xy)) {
		discard;
	}
	vec3 c;
	vec3 n;
	float s;
	float r;
	heart(UV, COLOR, c, n, s, r);
	ALBEDO = mix(vec3(dot(c, vec3(0.33))), c, 0.90) * 1.18;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump;
	AO = min(s, 1.0);
	AO_LIGHT_AFFECT = 0.30;
	ROUGHNESS = r;
	SPECULAR = 0.15;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.22) * ATTENUATION * LIGHT_COLOR / PI;
}
