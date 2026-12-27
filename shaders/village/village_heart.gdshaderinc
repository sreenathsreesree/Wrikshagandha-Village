// The heart of the village: the great banyan's wood and the stones round it.
// One stack of painted layers and one of their bumps; the corner colour says
// how shaded a place is (r), how mossy (g), how pale (b) and which layer (a).
// Moss comes first where the stone or bark is low.
#include "res://shaders/village/village_common.gdshaderinc"

uniform sampler2DArray stack : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray bumps : filter_linear_mipmap, repeat_enable;
uniform float bump = 0.9;
const float MOSS = 7.0;

varying vec3 v_world;
varying flat float v_layer;

void heart(vec2 uv, vec4 colour, out vec3 albedo, out vec3 normal_map, out float shade, out float rough) {
	vec4 t = texture(stack, vec3(uv, v_layer), -0.4);
	vec4 m = texture(stack, vec3(v_world.xz * 0.62 + v_world.y * vec2(0.41, 0.33), MOSS));
	float green = smoothstep(0.38, 0.66, colour.g + (0.5 - t.a) * 0.42 + (m.a - 0.5) * 0.34);
	vec3 tone = mix(vec3(0.74, 0.72, 0.73), vec3(1.24, 1.19, 1.11), colour.b);
	vec3 broad = texture(brush, v_world.xz * 0.045 + v_world.y * 0.03).rgb;
	albedo = mix(t.rgb * tone, m.rgb * 0.92, green * 0.9) * (0.90 + 0.20 * broad.r);
	shade = colour.r * 1.1;
	albedo *= mix(0.50, 1.0, shade);
	normal_map = texture(bumps, vec3(uv, v_layer)).rgb;
	normal_map = mix(normal_map, vec3(0.5, 0.5, 1.0), green * 0.6);
	rough = mix(0.80, 0.97, green) - 0.10 * t.a;
}
