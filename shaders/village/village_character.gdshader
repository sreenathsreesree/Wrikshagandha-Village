shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_schlick_ggx;

// The village's people: painted colour and fine form from their own textures,
// soft wrapped light, a thin warm rim so they stand out from the yard.
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform sampler2D form : hint_normal, filter_linear_mipmap;
// A little sharper than the engine would choose: thin borders and stripes stay red from a few steps away.
uniform float sharp = -0.7;
// Indoors the sky's light counts for less (set by VillageCharacter).
uniform float shade : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength = 0.18;

void fragment() {
	vec4 c = texture(paint, UV, sharp);
	ALBEDO = c.rgb;
	NORMAL_MAP = texture(form, UV).rgb;
	NORMAL_MAP_DEPTH = 0.8;
	AO = mix(1.0, 0.72, shade);
	// very near the lens the body gives way
	ivec2 q = ivec2(FRAGCOORD.xy) % 2;
	if (smoothstep(0.30, 0.62, -VERTEX.z) < (float(q.x * 2 + q.y * 3 - 4 * q.x * q.y) + 0.5) / 4.0) {
		discard;
	}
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
