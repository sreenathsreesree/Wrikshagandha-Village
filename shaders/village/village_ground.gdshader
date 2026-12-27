shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// The village ground. Vertex colour carries masks, not paint: r swept earth,
// g wet (pond edge, paddies), b far land, a contact shading. The colours are
// painted here, with edges broken by the brush so paths fray into the grass.
#include "res://shaders/village/village_common.gdshaderinc"

uniform vec3 grass_a : source_color = vec3(0.373, 0.498, 0.227);
uniform vec3 grass_b : source_color = vec3(0.580, 0.655, 0.300);
uniform vec3 grass_c : source_color = vec3(0.290, 0.420, 0.225);
uniform vec3 earth_a : source_color = vec3(0.700, 0.525, 0.355);
uniform vec3 earth_b : source_color = vec3(0.830, 0.675, 0.480);
uniform vec3 mud : source_color = vec3(0.470, 0.370, 0.250);
uniform vec3 paddy_water : source_color = vec3(0.300, 0.420, 0.330);

varying vec4 v_mask;
varying vec3 v_world;

void vertex() {
	v_mask = COLOR;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float patch_hash(vec2 c) {
	return fract(sin(dot(c, vec2(41.3, 289.1))) * 45758.5453);
}

void fragment() {
	vec2 p = v_world.xz;
	vec3 wide = texture(brush, p * 0.055).rgb;
	vec3 mid = texture(brush, p * 0.23).rgb;
	vec3 fine = texture(brush, p * 0.9).rgb;
	vec3 grass = mix(grass_a, grass_b, smoothstep(0.10, 0.90, wide.r * 0.7 + mid.b * 0.3));
	grass = mix(grass, grass_c, smoothstep(0.45, 0.95, mid.r) * 0.35);
	grass *= 0.86 + 0.28 * fine.g;
	// far land: a patchwork of small fields
	vec2 q = mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96)) * p / vec2(17.0, 12.0);
	float h = patch_hash(floor(q));
	vec2 e2 = abs(fract(q) - 0.5);
	float edge = smoothstep(0.455, 0.49, max(e2.x, e2.y));
	vec3 crop = h < 0.35 ? vec3(0.27, 0.42, 0.11) : (h < 0.6 ? vec3(0.42, 0.47, 0.13) : (h < 0.8 ? vec3(0.21, 0.33, 0.10) : vec3(0.47, 0.36, 0.17)));
	crop = mix(crop, vec3(0.20, 0.28, 0.10), edge) * (0.85 + 0.3 * wide.r);
	grass = mix(grass, crop, v_mask.b * 0.85);
	vec3 earth = mix(earth_a, earth_b, smoothstep(0.08, 0.92, mid.b * 0.45 + wide.b * 0.55));
	earth *= 0.88 + 0.16 * fine.g + 0.08 * mid.g;
	float e = smoothstep(0.34, 0.62, v_mask.r + (mid.g - 0.5) * 0.34 + (fine.r - 0.5) * 0.22);
	vec3 c = mix(grass, earth, e);
	float w = smoothstep(0.25, 0.75, v_mask.g + (mid.r - 0.5) * 0.35);
	float in_field = step(v_world.x, -7.2);
	c = mix(c, mix(mud, paddy_water, in_field * smoothstep(0.35, 0.65, mid.b)), w);
	ALBEDO = c * mix(0.74, 1.0, v_mask.a);
	AO = v_mask.a;
	ROUGHNESS = mix(0.97, 0.45, w * in_field);
	SPECULAR = mix(0.05, 0.5, w * in_field);
}

void light() {
	DIFFUSE_LIGHT += v_wrapped(NORMAL, LIGHT, 0.10) * ATTENUATION * LIGHT_COLOR / PI;
}
