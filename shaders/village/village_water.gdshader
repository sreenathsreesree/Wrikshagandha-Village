shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert, specular_schlick_ggx;

// The lotus pond: still, green-blue, with the morning sky lying on it. Opaque
// (cheap); its shore is simply where the ground rises through it.
#include "res://shaders/village/village_common.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.13, 0.40, 0.37);
uniform vec3 shallow : source_color = vec3(0.34, 0.58, 0.47);
uniform vec3 sky_low : source_color = vec3(0.95, 0.86, 0.70);
uniform vec3 sky_high : source_color = vec3(0.50, 0.70, 0.82);
uniform vec2 centre = vec2(8.6, 6.2);
uniform vec2 radii = vec2(4.6, 3.3);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world.xz;
	vec2 a = texture(brush, p * 0.10 + vec2(TIME * 0.006, TIME * 0.004)).rb - 0.5;
	vec2 b = texture(brush, p * 0.33 - vec2(TIME * 0.011, TIME * 0.007)).br - 0.5;
	vec2 slope = a * 0.07 + b * 0.05;
	// a soft ring where the player stands by the edge
	float d = distance(p, wg_player_position.xz);
	slope += normalize(p - wg_player_position.xz + 0.001) * sin(d * 9.0 - TIME * 3.0) * 0.035 * exp(-d * 1.4);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - v_world);
	float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(view, n), 0.0, 1.0), 4.0);
	vec3 r = reflect(-view, n);
	vec3 sky = mix(sky_low, sky_high, smoothstep(0.0, 0.45, r.y));
	float rim = smoothstep(0.55, 1.05, length((p - centre) / radii));
	vec3 body = mix(deep, shallow, rim) * (0.94 + 0.14 * a.x);
	ALBEDO = body * (1.0 - fresnel);
	EMISSION = sky * fresnel * 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.14;
	SPECULAR = 0.5;
}
