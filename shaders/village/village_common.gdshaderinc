// Telugu village slice: what its painterly surfaces share.
//
// Colour is painted into the mesh (vertex colour, sRGB) with the soft contact
// shading beside it (alpha). A small tiling brush texture then breaks every
// surface into broad colour shifts and strokes, so walls, clay, straw and wood
// read as painted by hand; UV.x says which surface it is, UV.y how much the
// wind moves it. One texture serves the whole village.

global uniform vec3 wg_player_position;
uniform sampler2D brush : hint_default_white, filter_linear_mipmap, repeat_enable;

// wall wood tile stone paint thatch clay brass cloth earth leaf
const float V_ROUGH[11] = float[](0.95, 0.86, 0.86, 0.92, 0.9, 0.95, 0.72, 0.30, 0.95, 0.98, 0.7);
const float V_SPEC[11] = float[](0.1, 0.18, 0.15, 0.15, 0.1, 0.1, 0.3, 0.9, 0.05, 0.05, 0.2);
const float V_BROAD[11] = float[](0.09, 0.18, 0.18, 0.15, 0.08, 0.16, 0.13, 0.05, 0.07, 0.14, 0.10);
const float V_STROKE[11] = float[](0.07, 0.26, 0.13, 0.13, 0.08, 0.26, 0.08, 0.04, 0.09, 0.12, 0.0);

vec3 v_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// The surface's own plane, by its main direction: one texture position, no
// blending of three.
vec2 v_plane(vec3 p, vec3 n) {
	vec3 a = abs(n);
	if (a.y > 0.66) {
		return p.xz;
	}
	return a.x > a.z ? vec2(p.z, p.y) : vec2(p.x, p.y);
}

vec3 v_paint(vec3 albedo, vec3 p, vec3 n, int id) {
	vec2 uv = v_plane(p, n);
	vec3 broad = texture(brush, uv * 0.21).rgb;
	const vec2 grain = vec2(0.62, 0.62);
	float stroke = id == 1 || id == 5 ? texture(brush, uv.yx * vec2(0.32, 1.9)).g : texture(brush, uv * grain).g;
	float k = 1.0 + (broad.r - 0.5) * 2.0 * V_BROAD[id] + (stroke - 0.5) * 2.0 * V_STROKE[id];
	return albedo * k * mix(vec3(0.965, 1.0, 1.045), vec3(1.035, 1.0, 0.955), broad.b);
}

// 4x4 ordered dither against an amount to keep (opaque pipeline, no sorting).
bool v_dithered_out(float keep, vec2 frag) {
	ivec2 q = ivec2(frag) % 4;
	const float M[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return keep < (M[q.x + q.y * 4] + 0.5) / 16.0;
}

// How much of a roof or crown to keep so it never hides the player: it opens
// round the line from the player to the camera, and right in front of the lens.
float v_reveal(vec3 world, vec3 camera, float radius, float min_height) {
	if (wg_player_position.y < -500.0) {                 // while people talk as in a film (VillageFilm) nothing opens
		return smoothstep(0.2, 0.5, distance(world, camera));
	}
	vec3 a = wg_player_position + vec3(0.0, 1.0, 0.0);
	vec3 ab = camera - a;
	float t = clamp(dot(world - a, ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0);
	float d = length(world - (a + ab * t));
	float keep = smoothstep(radius * 0.55, radius, d);
	keep = max(keep, 1.0 - smoothstep(0.0, 0.5, world.y - wg_player_position.y - min_height));
	keep = max(keep, smoothstep(0.10, 0.0, t));
	keep = max(keep, 0.10);
	return min(keep, smoothstep(0.7, 1.7, distance(world, camera)));
}

// The gust that shows the way (VillageWay): its direction times its strength (x, z), and how
// far ahead of the player its crest is just now (m).
global uniform vec4 wg_gust;

// How much of the crest stands here, 0 to 1 (its strength counted in).
float v_gust(vec3 world) {
	float strong = length(wg_gust.xy);
	if (strong < 0.001) {
		return 0.0;
	}
	vec2 way = wg_gust.xy / strong;
	vec2 off = world.xz - wg_player_position.xz;
	float ahead = dot(off, way) - wg_gust.z;
	float beside = dot(off, vec2(-way.y, way.x));
	return strong * exp(-ahead * ahead * (ahead > 0.0 ? 0.16 : 0.022)) * exp(-beside * beside * 0.006);
}

vec3 v_wind(vec3 world, float weight, float time) {
	float a = time * 1.1 + world.x * 0.35 + world.z * 0.27;
	float gust = 0.6 + 0.4 * sin(time * 0.37 + world.x * 0.08);
	vec3 moves = vec3(sin(a) * 0.10 + sin(a * 2.7 + world.y * 1.9) * 0.035, sin(a * 1.7 + world.x) * 0.025, cos(a * 0.8) * 0.06) * weight * gust;
	float crest = v_gust(world);
	if (crest > 0.001) {
		vec2 way = normalize(wg_gust.xy);
		float lean = crest * weight * (0.85 + 0.15 * sin(time * 9.0 + world.x * 3.0 + world.z * 2.0));
		moves += vec3(way.x * lean, -0.35 * lean, way.y * lean) * 0.42;
	}
	return moves;
}

// Light that wraps a little round every form, so shadows stay soft and warm.
vec3 v_wrapped(vec3 n, vec3 l, float wrap) {
	float d = clamp((dot(n, l) + wrap) / (1.0 + wrap), 0.0, 1.0);
	return vec3(d);
}
