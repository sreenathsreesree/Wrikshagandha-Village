shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// Walls, wood, stone, clay, straw, brass: everything solid in the village.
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

void fragment() {
	int id = clamp(v_id, 0, 10);
	ALBEDO = v_paint(v_col, v_world, v_nrm, id) * mix(0.80, 1.0, v_ao);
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
