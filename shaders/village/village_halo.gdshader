shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The soft round light about a small flame (VillageGlow). It turns to whoever looks,
// and is measured as if it hung nearer than it does, so that the water or the ground
// just below a lamp does not cut it in two; whatever stands well in front still hides it.
const float NEARER = 0.70;
// Far off it is never smaller on the screen than a small star.
uniform float least = 0.0042;

void vertex() {
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	at.xy += VERTEX.xy * max(vec2(wide, tall), vec2(-at.z * least * 6.0));
	vec4 seen = PROJECTION_MATRIX * at;
	vec4 near = PROJECTION_MATRIX * vec4(at.xyz * NEARER, 1.0);
	seen.z = near.z / near.w * seen.w;
	POSITION = seen;
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float soft = exp(-d * d * 5.5) * (1.0 - smoothstep(0.75, 1.0, d));      // no edge anywhere
	float near = exp(-d * d * 46.0);
	ALBEDO = COLOR.rgb * (soft * 0.55 + near * 0.9);
	ALPHA = COLOR.a;
}
