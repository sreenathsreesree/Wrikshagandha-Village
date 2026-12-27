shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_disabled;

// The block level's ground: a colour for what it is, painted over by the brush.
#include "res://shaders/village/village_common.gdshaderinc"

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = v_to_linear(COLOR.rgb);
	vec3 broad = texture(brush, v_world.xz * 0.055).rgb;
	vec3 near = texture(brush, v_world.xz * 0.33).rgb;
	c *= mix(vec3(0.78, 0.86, 0.80), vec3(1.18, 1.10, 0.98), broad.r) * (0.88 + 0.24 * near.g);
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
