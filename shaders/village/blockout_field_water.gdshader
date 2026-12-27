shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// Shallow water standing in the rice: mud below, the whole sky lying on it.
// Opaque and cheap; the village's light gives it the hour's sky (BlockoutArea).
#include "res://shaders/village/village_common.gdshaderinc"

uniform vec3 mud : source_color = vec3(0.40, 0.42, 0.27);
uniform vec3 weed : source_color = vec3(0.43, 0.52, 0.27);
uniform vec3 sky_low : source_color = vec3(0.95, 0.86, 0.70);
uniform vec3 sky_high : source_color = vec3(0.50, 0.70, 0.82);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	vec3 broad = texture(brush, p * 0.07).rgb;
	vec2 ripple = texture(brush, p * 0.30 + vec2(TIME * 0.007, -TIME * 0.005)).rb - 0.5;
	float d = distance(p, wg_player_position.xz);
	vec2 slope = ripple * 0.05 + normalize(p - wg_player_position.xz + 0.001) * sin(d * 9.0 - TIME * 3.0) * 0.035 * exp(-d * 1.4);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - v_world);
	float seen = 0.24 + 0.76 * pow(1.0 - clamp(dot(view, n), 0.0, 1.0), 1.8);
	vec3 r = reflect(-view, n);
	vec3 sky = mix(sky_low, sky_high, smoothstep(0.10, 0.95, r.y));
	ALBEDO = mix(mud, weed, smoothstep(0.42, 0.62, broad.r)) * (1.0 - seen);
	EMISSION = sky * seen * 0.62;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
