shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_lambert, specular_disabled;

// White rice powder let run on swept earth (VillagePattern): red is how much of it
// lies there, green its colour (VillagePattern.TONES). Feet wear it away towards evening.
#include "res://shaders/village/village_common.gdshaderinc"

uniform sampler2D powder : filter_linear, repeat_disable;
uniform float worn = 0.0;

void fragment() {
	vec2 lies = texture(powder, UV).rg;
	float grain = texture(brush, UV * 7.0).g;
	float feet = texture(brush, UV * 1.7 + vec2(0.31, 0.12)).r;
	vec3 white = vec3(0.93, 0.90, 0.82);
	vec3 colour = lies.g > 0.83 ? vec3(0.92, 0.55, 0.05) : lies.g > 0.5 ? vec3(0.86, 0.16, 0.34) : vec3(0.70, 0.05, 0.04);
	ALBEDO = mix(white, colour, smoothstep(0.08, 0.28, lies.g));
	ROUGHNESS = 1.0;
	ALPHA = smoothstep(0.08, 0.62, lies.r + 0.28 * (grain - 0.5) * lies.r) * (1.0 - worn * smoothstep(0.25, 0.75, feet));
}
