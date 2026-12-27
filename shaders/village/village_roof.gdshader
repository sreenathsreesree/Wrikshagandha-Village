shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// The two houses: the same painted surface, but it opens round the player when
// they stand under the eaves, and when the house itself is in the way the part
// above knee height gives way altogether (cut, set by VillageArea).
#include "res://shaders/village/village_common.gdshaderinc"

varying vec3 v_col;
varying float v_ao;
varying vec3 v_world;
varying vec3 v_nrm;
varying flat int v_id;

void vertex() {
	v_col = v_to_linear(COLOR.rgb);
	v_ao = COLOR.a;
	v_id = int(UV.x + 0.5);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

uniform float reveal_radius = 2.3;
uniform float reveal_height = 1.75;
uniform float cut : hint_range(0.0, 1.0) = 0.0;
uniform float cut_height = 0.95;

void fragment() {
	float keep = v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height);
	keep = min(keep, 1.0 - cut * smoothstep(cut_height, cut_height + 0.35, v_world.y));
	if (v_dithered_out(keep, FRAGCOORD.xy)) {
		discard;
	}
	int id = clamp(v_id, 0, 10);
	ALBEDO = v_paint(v_col, v_world, v_nrm, id) * mix(0.80, 1.0, v_ao);
	// opened up, the rooms nobody was meant to see are an earthen shade, not black
	ALBEDO = max(ALBEDO, vec3(0.115, 0.070, 0.045) * cut);
	AO = v_ao;
	ROUGHNESS = V_ROUGH[id];
	SPECULAR = V_SPEC[id];
	METALLIC = id == 7 ? 0.65 : 0.0;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.12) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float g = mix(96.0, 6.0, ROUGHNESS);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), g) * (1.0 - ROUGHNESS) * 0.7 * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
