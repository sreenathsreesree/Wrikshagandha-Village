shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// Inside the player's house: the village's painted surface, in the shade of
// its own roof. The sky's light only comes in through the door and windows, so
// it counts for less here (sky_share); the room's lamps do the rest.
#include "res://shaders/village/village_common.gdshaderinc"

uniform float sky_share = 0.62;
uniform vec3 sky_tint : source_color = vec3(1.0, 0.93, 0.82);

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
	// a pot or a post right before the lens gives way; walls, floor and tiles never do
	bool thing = id == 1 || id >= 5;
	if (thing && v_dithered_out(smoothstep(0.30, 0.85, distance(v_world, CAMERA_POSITION_WORLD)), FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = v_paint(v_col, v_world, v_nrm, id) * sky_tint * mix(0.72, 1.0, v_ao);
	AO = v_ao * sky_share;
	ROUGHNESS = V_ROUGH[id];
	SPECULAR = V_SPEC[id];
	METALLIC = id == 7 ? 0.65 : 0.0;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.18) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float g = mix(96.0, 6.0, ROUGHNESS);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), g) * (1.0 - ROUGHNESS) * 0.7 * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
