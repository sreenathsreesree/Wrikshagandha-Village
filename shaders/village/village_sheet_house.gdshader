shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// The house of the founder's own sheet: painted textures and carved relief of
// its own; it gives way to the player exactly as the other houses do.
#include "res://shaders/village/village_common.gdshaderinc"

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D form : hint_normal, filter_linear_mipmap;
uniform float reveal_radius = 1.4;
uniform float reveal_height = 0.6;
uniform float cut : hint_range(0.0, 1.0) = 0.0;
uniform float cut_height = 1.35;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float keep = v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height);
	keep = min(keep, 1.0 - cut * smoothstep(cut_height, cut_height + 0.35, v_world.y));
	if (v_dithered_out(keep, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = texture(paint, UV, -0.4).rgb * v_to_linear(COLOR.rgb);
	// opened up, the rooms nobody was meant to see are an earthen shade, not black
	ALBEDO = max(ALBEDO, vec3(0.115, 0.070, 0.045) * cut);
	NORMAL_MAP = texture(form, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.12) * ATTENUATION * LIGHT_COLOR / PI;
}
