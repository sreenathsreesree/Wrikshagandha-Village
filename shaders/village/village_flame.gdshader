shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// The flame of a small lamp (VillageGlow): a drop of light on its wick, upright and
// turned to whoever looks; pale at the heart, amber round it, and a breath of blue
// where it leaves the wick. The instance's colour says how much of it burns (a) and
// in which time of its own it moves (r).
varying flat vec2 self_;

void vertex() {
	self_ = COLOR.ra;
	vec3 at = MODEL_MATRIX[3].xyz;
	vec3 look = CAMERA_POSITION_WORLD - at;
	look.y = 0.0;
	look = normalize(look + vec3(0.0001, 0.0, 0.0));
	vec3 side = vec3(look.z, 0.0, -look.x);
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 world = at + side * VERTEX.x * size + vec3(0.0, 1.0, 0.0) * (VERTEX.y + 0.5) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float t = TIME * (0.8 + 0.5 * self_.x) + self_.x * 61.0;
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float lean = (sin(t * 5.3) * 0.5 + sin(t * 9.1 + 1.7) * 0.3 + sin(t * 2.1) * 0.6) * 0.16;
	x -= lean * y * y;
	float tall = 0.86 + 0.08 * sin(t * 6.7) + 0.05 * sin(t * 13.0);
	float v = y / tall;
	float wide = 0.52 * pow(clamp(v, 0.0, 1.0), 0.55) * pow(clamp(1.0 - v, 0.0, 1.0), 0.80) * 1.35;
	float inside = 1.0 - abs(x) / max(wide, 0.001);
	float body = smoothstep(0.0, 0.42, inside) * step(v, 1.0);
	float heart = smoothstep(0.25, 0.95, inside) * smoothstep(0.02, 0.22, v) * smoothstep(0.92, 0.35, v);
	vec3 c = mix(vec3(0.96, 0.36, 0.05), vec3(1.0, 0.60, 0.15), smoothstep(0.05, 0.6, inside));
	c = mix(c, vec3(1.0, 0.86, 0.50), heart);
	c = mix(vec3(0.16, 0.24, 0.62), c, smoothstep(0.02, 0.17, v));
	ALBEDO = c;
	ALPHA = body * self_.y * mix(0.45, 0.96, smoothstep(0.03, 0.2, v)) * mix(1.0, 0.55, smoothstep(0.7, 1.0, v));
}
