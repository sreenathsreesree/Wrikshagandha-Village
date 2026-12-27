shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_disabled;
// The great tree's leaves and what grows round it: cut-outs lit as the soft
// forms they belong to. Corner colour: shade (r), how much sun has turned it
// yellow (g), a number of its own (b). The sun shines through from behind.
#include "res://shaders/village/village_common.gdshaderinc"

uniform sampler2D leaves : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float opens = 1.0;
uniform float reveal_radius = 2.4;
uniform float reveal_height = 0.6;
uniform float glow_through : hint_range(0.0, 1.0) = 0.60;

varying vec3 v_world;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += v_wind(w, UV2.x, TIME + COLOR.b * 2.0);
	v_world = w;
}

void fragment() {
	vec4 t = texture(leaves, UV, -0.6);
	float far = textureQueryLod(leaves, UV).x;
	if (t.a * (1.0 + 0.30 * max(far, 0.0)) < 0.42) {
		discard;
	}
	if (opens > 0.5 && v_dithered_out(min(v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height), smoothstep(1.0, 3.2, distance(v_world, CAMERA_POSITION_WORLD))), FRAGCOORD.xy)) {
		discard;
	}
	vec3 warm = t.rgb * vec3(1.75, 1.32, 0.80) + vec3(0.045, 0.035, 0.0);
	vec3 base = t.rgb * vec3(1.20, 1.03, 1.0);
	vec3 c = mix(base, warm, COLOR.g) * mix(vec3(0.90, 0.94, 0.98), vec3(1.10, 1.05, 0.96), COLOR.b);
	ALBEDO = c * mix(0.50, 1.30, COLOR.r * 1.1);
	AO = clamp(COLOR.r * 1.30, 0.0, 1.0);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = 0.8;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float d = clamp((facing + 0.32) / 1.32, 0.0, 1.0);
	float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.5) * glow_through;
	DIFFUSE_LIGHT += (d + through * (1.0 - 0.5 * d)) * ATTENUATION * LIGHT_COLOR / PI;
}
