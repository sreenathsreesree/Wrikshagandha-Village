shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// A light's path on the water (VillageGlow): lies flat, from below the light towards
// whoever looks, broken by the small waves and fainter the farther it comes.
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying flat vec4 colour;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	colour = COLOR;
}

void fragment() {
	float along = UV.y;                                  // 0 under the light, 1 nearest to one
	float across = abs(UV.x * 2.0 - 1.0);
	float wave = texture(brush, world.xz * 0.23 + vec2(TIME * 0.021, -TIME * 0.016)).r;
	float ripple = texture(brush, world.xz * vec2(0.9, 0.9) + vec2(-TIME * 0.05, TIME * 0.034)).g;
	float bent = across + (wave - 0.5) * 0.9 * along;
	float side = exp(-bent * bent * mix(9.0, 4.0, along));
	float broken = smoothstep(0.42, 0.62, ripple + 0.30 * (wave - 0.5) + 0.22 * (1.0 - along));
	float ends = smoothstep(0.0, 0.03, along) * pow(1.0 - along, 1.6);
	ALBEDO = colour.rgb;
	ALPHA = side * broken * ends * colour.a;
}
