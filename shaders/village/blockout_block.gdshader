shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_lambert, specular_disabled;

// The block level's blocks: one painted colour a face, broken up by the brush.
// A roof is a flat plane; its tiles are only painted on (alpha below 0.7).
// Blocks open round the player, as the finished houses do.
#include "res://shaders/village/village_common.gdshaderinc"

varying vec3 v_world;
varying vec3 v_nrm;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_nrm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	if (v_dithered_out(v_reveal(v_world, CAMERA_POSITION_WORLD, 1.5, 0.4), FRAGCOORD.xy)) {
		discard;
	}
	vec3 n = normalize(v_nrm);
	vec3 c = v_paint(v_to_linear(COLOR.rgb), v_world, n, 3);
	if (COLOR.a < 0.7) {
		float flat_ = max(length(n.xz), 0.05);
		vec2 across = vec2(-n.z, n.x) / flat_;
		vec2 uv = vec2(dot(v_world.xz, across) / 0.24, v_world.y / flat_ / 0.34);
		float row = floor(uv.y);
		float seen = 1.0 - smoothstep(0.35, 1.1, max(fwidth(uv.x), fwidth(uv.y)));
		vec2 t = vec2(fract(uv.x), fract(uv.y));
		float barrel = sin(t.x * PI);
		float lap = smoothstep(0.0, 0.22, t.y);
		float each = fract(sin(dot(vec2(floor(uv.x), row), vec2(12.9898, 78.233))) * 43758.5453);
		c *= mix(1.0, (0.62 + 0.55 * barrel) * (0.60 + 0.42 * lap) * (0.84 + 0.34 * each), seen);
	}
	ALBEDO = c * mix(0.80, 1.0, smoothstep(-0.6, 0.5, n.y));
	ROUGHNESS = 1.0;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
