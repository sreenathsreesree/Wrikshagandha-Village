shader_type spatial;
render_mode blend_mix, cull_back, diffuse_lambert;

// The Stage A terrain's stream and pond (2026-12-02): painterly, natural water in
// place of the package's flat cyan. The water mesh's vertex colour carries its
// depth (r, 0 … 1 over 1.2 m) and whether it flows (g: the stream, 0 on the still
// pond), baked by tools/art/generate_terrain.gd. Shallows are clear, sandy green;
// the depths a calm blue-green close to the Meadow's own pond; soft light catches
// on slow world-space ripples, with a pale edge where it meets the bank. Opaque,
// no screen or depth reads: cheap on mobile.

uniform vec3 shallow_colour : source_color = vec3(0.47, 0.6, 0.48);
uniform vec3 deep_colour : source_color = vec3(0.17, 0.39, 0.44);
uniform vec3 sky_colour : source_color = vec3(0.78, 0.86, 0.82);
uniform vec3 edge_colour : source_color = vec3(0.82, 0.83, 0.72);
uniform float flow_speed = 0.45;
uniform float still_drift = 0.04;

varying vec3 v_world;

float w_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float w_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(w_hash(i), w_hash(i + vec2(1.0, 0.0)), u.x), mix(w_hash(i + vec2(0.0, 1.0)), w_hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = v_world.xz;
	float depth = COLOR.r;
	float flow = COLOR.g;
	// the stream runs broadly south towards the pond; the pond barely drifts
	vec2 drift = vec2(0.0, TIME * mix(still_drift, flow_speed, flow));
	float ripple = w_noise(xz * vec2(0.9, 0.55) - drift) * 0.6 + w_noise(xz * 2.3 + drift.yx * 0.7 + 7.0) * 0.4;
	float streak = smoothstep(0.62, 0.86, w_noise(xz * vec2(1.6, 0.6) - drift * 1.6 + 3.0)) * flow;

	vec3 col = mix(shallow_colour, deep_colour, smoothstep(0.04, 0.75, depth));
	col = mix(col, sky_colour, smoothstep(0.58, 0.9, ripple) * 0.35 + streak * 0.3);
	float edge = 1.0 - smoothstep(0.0, 0.1, depth + (ripple - 0.5) * 0.06);
	col = mix(col, edge_colour, edge * 0.55);

	ALBEDO = col;
	ROUGHNESS = mix(0.18, 0.3, ripple);
	SPECULAR = 0.45;
}
