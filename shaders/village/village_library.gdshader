shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// Everything built from the village library (tools/art/village/library) wears
// this one material: a stack of 512 x 512 textures. The vertex colour carries
// the soft shade (rgb) and which layer of the stack it is (alpha), so a whole
// building with all that stands in it is a single draw. Buildings give way to
// the player as the other houses do.
#include "res://shaders/village/village_common.gdshaderinc"

uniform sampler2DArray stack : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float reveal_radius = 1.4;
uniform float reveal_height = 0.6;

varying vec3 v_world;
varying flat float v_layer;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_layer = floor(COLOR.a * 255.0 + 0.5);
}

void fragment() {
	vec4 t = texture(stack, vec3(UV, v_layer), -0.5);
	if (t.a < 0.45 || v_dithered_out(v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height), FRAGCOORD.xy)) {
		discard;
	}
	vec3 shade = COLOR.rgb * 1.33333;
	ALBEDO = t.rgb * shade * shade;
	ROUGHNESS = 0.9;
	SPECULAR = 0.12;
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.12) * ATTENUATION * LIGHT_COLOR / PI;
}
