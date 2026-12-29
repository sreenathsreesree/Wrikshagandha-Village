shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The little light a flame lays on the stone or the earth under it (VillageGlow).
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float grain = 0.75 + 0.5 * texture(brush, world.xz * 0.7).g;
	ALBEDO = COLOR.rgb * exp(-d * d * 4.2) * (1.0 - smoothstep(0.8, 1.0, d)) * grain;
	ALPHA = COLOR.a;
}
