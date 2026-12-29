shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_disabled, world_vertex_coords;

// Grass, reeds and paddy: tufts placed by the thousand. They take the ground's
// own tone, bend in the wind, and lean away from the player's feet.
#include "res://shaders/village/village_common.gdshaderinc"

uniform vec3 far_tone : source_color = vec3(0.52, 0.62, 0.30);
uniform float fade_begin = 17.0;
uniform float fade_end = 24.0;

varying vec3 v_col;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float tone = textureLod(brush, root.xz * 0.055, 0.0).r;
	v_col = v_to_linear(COLOR.rgb) * mix(vec3(0.80, 0.88, 0.80), vec3(1.16, 1.10, 0.94), tone);
	float far = distance(root, CAMERA_POSITION_WORLD);
	float shrink = 1.0 - smoothstep(fade_begin, fade_end, far);
	vec3 world = vec3(VERTEX.x, mix(root.y, VERTEX.y, shrink), VERTEX.z);
	float tip = UV.y;
	world += v_wind(world, tip * 0.75, TIME);
	v_col *= 1.0 + 0.55 * v_gust(root) * (0.35 + 0.65 * tip);     // blades laid over by the gust show their light side
	vec2 away = world.xz - wg_player_position.xz;
	float push = (1.0 - smoothstep(0.15, 0.75, length(away))) * tip * step(abs(root.y - wg_player_position.y), 1.0);
	world.xz += normalize(away + vec2(0.001)) * push * 0.22;
	world.y -= push * 0.07;
	VERTEX = world;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = v_col;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.3) / 1.3, 0.0, 1.0);
	float through = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * 0.35;
	DIFFUSE_LIGHT += (d + through) * ATTENUATION * LIGHT_COLOR / PI;
}
