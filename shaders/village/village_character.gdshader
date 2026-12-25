shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_schlick_ggx;

// The village's people: painted colour and fine form from their own textures,
// soft wrapped light, a thin warm rim so they stand out from the yard.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D form : hint_normal, filter_linear_mipmap;
uniform float rim_strength = 0.18;

void fragment() {
	vec4 c = texture(paint, UV);
	ALBEDO = c.rgb;
	NORMAL_MAP = texture(form, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	ROUGHNESS = 0.95;
	SPECULAR = 0.08;
	RIM = rim_strength;
	RIM_TINT = 0.7;
}

void light() {
	float d = clamp((dot(NORMAL, LIGHT) + 0.28) / 1.28, 0.0, 1.0);
	DIFFUSE_LIGHT += d * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, h), 0.0), 18.0) * 0.028 * ATTENUATION * LIGHT_COLOR;
}
