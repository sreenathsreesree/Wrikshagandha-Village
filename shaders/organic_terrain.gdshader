shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_disabled;

// Stage A terrain (2026-12-02): the Village Terrain package's painted ground
// (its base colour, normal and roughness maps, sampled with the package's own
// UVs) on the new land west of the Meadow, and the Meadow's painterly grass
// (organic_ground.gdshaderinc, unchanged) on the Meadow itself. Between them,
// over the seam, the two blend. A fine speckle keeps the package's painting
// crisp under the close game camera, and a world-space detail layer (tiling
// value noise at ~1.5 m and ~0.4 m, no visible repeat or motif) adds the grain
// the 94 m painting lacks at close range.
// The terrain mesh's vertex colour carries two masks from the generator:
// r, where the painting no longer matches the reshaped ground (the levelled
// central mound, the filled outflow), which there falls back to the Meadow's
// grass; g, the worn earth of the plateau ramps and the C-W / C-N passages.
//
// East of blend_end (the whole Meadow) the package's weight is exactly zero:
// the colour is exactly ground_colour() and the roughness exactly
// roughness_value, as before; the normal map is the neutral one.

#include "res://shaders/organic_ground.gdshaderinc"

uniform float roughness_value : hint_range(0.0, 1.0) = 0.95;
uniform sampler2D package_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D package_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D package_roughness : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float blend_start = -38.0;      // world x: full package ground west of here
uniform float blend_end = -33.0;        // world x: Meadow ground east of here
uniform float package_saturation : hint_range(0.0, 1.5) = 0.88;
uniform vec3 package_tint : source_color = vec3(0.8, 0.92, 0.98);   // matches its grass to the Meadow's
uniform float speckle : hint_range(0.0, 0.5) = 0.18;
uniform float detail_strength : hint_range(0.0, 1.0) = 0.5;
uniform vec3 trail_light : source_color = vec3(0.66, 0.53, 0.35);   // the Meadow path's earth (organic_path.gdshader)
uniform vec3 trail_dark : source_color = vec3(0.47, 0.36, 0.24);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = v_world.xz;
	vec3 meadow = ground_colour(xz);

	// the package's weight: 1 on the new land, fading to exactly 0 over the seam,
	// and fading out where the scenery runs past the package's own edges
	float w = 1.0 - smoothstep(blend_start, blend_end, v_world.x);
	vec2 edge = min(UV, 1.0 - UV);
	w *= smoothstep(0.0, 0.01, min(edge.x, edge.y));

	w *= 1.0 - COLOR.r;

	vec3 pk = texture(package_albedo, UV).rgb;
	// detail: world-space grain, mean 1
	float grain = wg_fbm(xz * 0.65 + 5.3) * 0.55 + wg_value_noise(xz * 2.4 - 3.1) * 0.45;
	float ratio = 0.72 + grain * 0.56;
	pk *= mix(1.0, ratio, detail_strength);
	float grey = dot(pk, vec3(0.299, 0.587, 0.114));
	pk = mix(vec3(grey), pk, package_saturation) * package_tint;
	float fine = wg_value_noise(xz * 3.3) * 0.6 + wg_value_noise(xz * 7.9) * 0.4;
	pk *= (1.0 - speckle * 0.5) + speckle * fine;

	float tr = COLOR.g;
	vec3 earth = mix(trail_dark, trail_light, smoothstep(0.25, 0.75, wg_fbm(xz * 0.45 + 2.0))) * ((1.0 - speckle * 0.5) + speckle * fine) * mix(1.0, ratio, detail_strength * 0.6);
	vec3 base = mix(meadow, pk, w);
	ALBEDO = mix(base, earth, tr * 0.85);
	NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(package_normal, UV).rgb, w * (1.0 - tr));
	ROUGHNESS = mix(roughness_value, texture(package_roughness, UV).r, w);
}
