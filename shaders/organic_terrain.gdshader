shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_disabled;

// Stage A natural terrain (2026-12-02): the ground's painterly grass
// (organic_ground.gdshaderinc, unchanged) with the landform's own surfaces
// blended in by slope and height — warm earth on steeper flanks, stone
// outcrops on high steep ground, sun-dried grass on the heights, lusher
// moss-green in hollows and at the foot of slopes, and a baked relief cue. Pure arithmetic in world
// space: no textures, one draw call, the same on every renderer.
//
// On flat ground at height 0 (the whole Meadow) every blend weight is exactly
// zero, so the Meadow's colour is exactly ground_colour(), as before.

#include "res://shaders/organic_ground.gdshaderinc"

uniform float roughness_value : hint_range(0.0, 1.0) = 0.95;
uniform vec3 earth_warm : source_color = vec3(0.56, 0.39, 0.24);
uniform vec3 earth_dark : source_color = vec3(0.43, 0.30, 0.19);
uniform vec3 stone_light : source_color = vec3(0.52, 0.49, 0.42);
uniform vec3 stone_dark : source_color = vec3(0.38, 0.37, 0.33);
uniform vec3 moss : source_color = vec3(0.25, 0.39, 0.17);
uniform vec3 grass_sunlit : source_color = vec3(0.63, 0.62, 0.32);

varying vec3 v_world;
varying vec3 v_normal_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_normal_world = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 xz = v_world.xz;
	float h = v_world.y;
	vec3 n = normalize(v_normal_world);
	float s = sqrt(max(1.0 - n.y * n.y, 0.0));       // sine of the slope: 0 flat, ~0.28 at 16°
	float breakup = wg_fbm(xz * 0.31 + 5.0);           // ~3 m irregular edges for every blend
	float fine = wg_value_noise(xz * 3.3) * 0.6 + wg_value_noise(xz * 7.9) * 0.4;

	vec3 col = ground_colour(xz);

	// Baked relief cue (vertex colour, 0 on the Meadow): hollows a little deeper
	// and cooler, crests a little lighter and warmer, so the landform reads from
	// the high game camera like a painter's shading.
	col *= 1.0 - 0.2 * COLOR.r;
	col = mix(col, col * vec3(0.94, 0.98, 1.02), COLOR.r * 0.5);
	col = mix(col, col * vec3(1.1, 1.08, 1.0), COLOR.g * 0.7);

	// Moist low ground: lusher, deeper green in hollows and the swale.
	float wet = smoothstep(-0.03, -0.3, h + (breakup - 0.5) * 0.12) * 0.6;
	col = mix(col, moss * (0.88 + 0.24 * fine), wet);

	// Sun-dried, golden grass on the rises: the higher, the drier, so height reads in colour.
	float sunlit = smoothstep(0.6, 3.2, h + (breakup - 0.5) * 0.9) * 0.6;
	col = mix(col, grass_sunlit * (0.86 + 0.28 * fine), sunlit);

	// Mossy band where the ground starts to slope, ahead of any bare earth.
	float mossy = smoothstep(0.08, 0.16, s + (breakup - 0.5) * 0.06) * 0.35;
	col = mix(col, moss * (0.9 + 0.2 * fine), mossy);

	// Warm earth only where the ground is steepest, in ragged patches: the hills stay grassy.
	float earth_patch = smoothstep(0.5, 0.68, wg_fbm(xz * 0.22 + 3.0));
	float earth_w = smoothstep(0.21, 0.28, s + (breakup - 0.5) * 0.08) * earth_patch * 0.75;
	vec3 earth = mix(earth_dark, earth_warm, wg_fbm(xz * 0.6 + 11.0)) * (0.86 + 0.28 * fine);
	col = mix(col, earth, earth_w);

	// Stone outcrops on high, steep ground.
	float rocky = wg_fbm(xz * 0.45 - 21.0);
	float stone_w = smoothstep(0.24, 0.29, s + (rocky - 0.5) * 0.1) * smoothstep(1.4, 2.4, h) * smoothstep(0.55, 0.68, rocky);
	vec3 stone = mix(stone_dark, stone_light, wg_value_noise(xz * 1.7)) * (0.9 + 0.2 * fine);
	col = mix(col, stone, stone_w);

	ALBEDO = col;
	ROUGHNESS = roughness_value;
}
