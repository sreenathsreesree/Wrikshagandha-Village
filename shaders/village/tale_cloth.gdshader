shader_type canvas_item;

// The white cloth of the shadow play with the oil lamp behind it: bright and warm in the
// middle, brown towards the edges, its light never quite still, and the weave showing.

uniform float shape = 1.78;
uniform float bright = 1.0;
uniform vec2 lamp = vec2(0.5, 0.46);

float n(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 at = (UV - lamp) * vec2(shape, 1.0);
	float flicker = 1.0 + 0.025 * sin(TIME * 9.0) * sin(TIME * 3.7) + 0.02 * sin(TIME * 1.3);
	float far = length(at * vec2(0.80, 1.05)) / flicker;
	vec3 c = mix(vec3(1.0, 0.86, 0.56), vec3(0.93, 0.58, 0.24), smoothstep(0.0, 0.48, far));
	c = mix(c, vec3(0.42, 0.15, 0.06), smoothstep(0.38, 0.92, far));
	c = mix(c, vec3(0.05, 0.02, 0.015), smoothstep(0.78, 1.25, far));
	vec2 px = UV * vec2(shape, 1.0) * 420.0;
	float weave = 0.5 + 0.25 * sin(px.x * 3.14159) + 0.25 * sin(px.y * 3.14159);
	c *= 0.955 + 0.06 * weave + 0.03 * n(px * 0.5) - 0.02 * n(vec2(px.x * 0.12, 3.0));
	float fold = smoothstep(0.0, 1.0, abs(fract(UV.x * 5.0 + 0.13 * sin(UV.y * 2.0)) - 0.5) * 2.0);
	c *= 0.975 + 0.035 * fold;
	COLOR = vec4(c * bright, 1.0);
}
