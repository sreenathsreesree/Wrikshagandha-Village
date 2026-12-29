shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

// Small wings: butterflies, and the parrots that cross the village. The farther out on the
// wing, the more it moves; each beats in its own time, and now and then it only glides.

uniform float reach = 0.4;
uniform float beats = 6.0;
uniform float lifts = 0.8;
varying vec3 tint;

void vertex() {
	float me = float(INSTANCE_ID) * 1.713;
	float t = TIME * beats * (0.9 + 0.2 * fract(me)) + me * 7.0;
	float glide = smoothstep(-0.2, 0.5, sin(TIME * 0.7 + me * 3.0));
	float a = (sin(t * 6.2832) * mix(0.25, 1.0, glide) + 0.18) * lifts * clamp(abs(VERTEX.x) / reach, 0.0, 1.0);
	VERTEX = vec3(VERTEX.x * cos(a), VERTEX.y + abs(VERTEX.x) * sin(a), VERTEX.z);
	tint = COLOR.rgb;
}

void fragment() {
	ALBEDO = pow(tint, vec3(2.2));
	ROUGHNESS = 0.9;
	EMISSION = ALBEDO * 0.16;
}
