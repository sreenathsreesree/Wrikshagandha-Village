shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// The smoke of a hearth, far off: one standing picture that always turns to the eye. It
// goes up, sways, widens and gives out; the brush texture, drawn upwards, makes it curl.

uniform sampler2D brush : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(0.36, 0.39, 0.47, 0.75);
uniform float own = 0.0;

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 out_ = normalize(vec3(to_eye.x, 0.0, to_eye.z));
	vec3 side = vec3(out_.z, 0.0, -out_.x);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(out_, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float up = 1.0 - UV.y;
	float t = TIME * 0.05 + own;
	float sway = 0.16 * up * sin(up * 4.2 - t * 9.0) + 0.20 * up * up;
	float x = (UV.x - 0.30 - sway) * 2.0;
	float wide = 0.05 + 0.30 * up;
	float curl = texture(brush, vec2(UV.x * 0.5 + own, UV.y * 0.8 + t * 1.6)).r * 0.6 + texture(brush, vec2(UV.x * 1.1, UV.y * 1.7 + t * 2.6)).g * 0.4;
	float body = exp(-pow(x / wide, 2.0)) * smoothstep(0.25, 0.75, curl + 0.34 * (1.0 - up));
	ALBEDO = tint.rgb;
	ALPHA = tint.a * body * smoothstep(0.0, 0.05, up) * pow(1.0 - up, 0.7);
}
