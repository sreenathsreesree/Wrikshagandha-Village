shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_disabled, world_vertex_coords;

// Trees, shrubs, cloth on the line: solid shapes that move in the wind, glow a
// little when the sun is behind them, and open to show the player.
#include "res://shaders/village/village_common.gdshaderinc"

uniform float reveal_radius = 2.2;
uniform float reveal_height = -0.6;
uniform float glow_through : hint_range(0.0, 1.0) = 0.55;

varying vec3 v_col;
varying float v_ao;
varying vec3 v_world;
varying float v_leafy;

void vertex() {
	v_col = v_to_linear(COLOR.rgb);
	v_ao = COLOR.a;
	v_leafy = UV.x > 9.5 || (UV.x > 7.5 && UV.x < 8.5) ? 1.0 : 0.0;
	VERTEX += v_wind(VERTEX, UV.y, TIME);
	v_world = VERTEX;
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = fract(sin(dot(root.xz, vec2(12.9898, 78.233))) * 43758.5453);
	v_col *= mix(1.0, mix(0.90, 1.10, t), v_leafy);
}

void fragment() {
	if (v_dithered_out(min(v_reveal(v_world, CAMERA_POSITION_WORLD, reveal_radius, reveal_height), smoothstep(1.4, 3.6, distance(v_world, CAMERA_POSITION_WORLD))), FRAGCOORD.xy)) {
		discard;
	}
	float tone = texture(brush, v_world.xz * 0.11 + v_world.y * 0.07).r;
	ALBEDO = v_col * (0.86 + 0.28 * tone) * mix(0.72, 1.0, v_ao);
	AO = v_ao;
	ROUGHNESS = 0.9;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float d = clamp((facing + 0.35) / 1.35, 0.0, 1.0);
	float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * glow_through * v_leafy;
	DIFFUSE_LIGHT += (d + through * (1.0 - 0.5 * d)) * ATTENUATION * LIGHT_COLOR / PI;
}
