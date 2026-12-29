shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, ambient_light_disabled;

// Moving air: a soft ribbon laid along the way once, of which a stretch is seen running
// from one end to the other, again and again (VillageWay). It turns its flat side to the
// eye. Inside it run a few fine strokes, as a painter would draw wind.
// UV.x: how far along the way (m). UV.y: which edge. COLOR: r its own time, g how wide,
// b how long the stretch that is seen. NORMAL: the way it runs.

uniform vec4 tint : source_color = vec4(1.0, 0.985, 0.94, 0.9);
uniform float strength = 0.0;
uniform float pace = 7.5;
// Its own time (s): it goes slower for whoever wants less movement.
uniform float clock = 0.0;
uniform float whole = 30.0;

const float APART = 21.0;                            // from one stretch to the next one behind it (m)

varying float v_here;
varying vec3 v_run;                                  // along it (m), across it, its own number

void vertex() {
	float long = mix(9.0, 16.0, COLOR.b);
	float behind = mod(clock * pace * (0.85 + 0.3 * COLOR.r) + COLOR.r * APART - UV.x, APART);
	float u = clamp(behind / long, 0.0, 1.0);
	v_here = smoothstep(0.0, 0.16, u) * pow(1.0 - u, 1.2) * smoothstep(0.0, 1.6, UV.x) * (1.0 - smoothstep(whole - 2.5, whole, UV.x));
	vec3 at = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 runs = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 across = cross(normalize(runs), normalize(at));
	float facing = length(across);                   // running straight away from the eye it has no side to show
	vec3 side = across / max(facing, 0.0001);
	float wide = mix(0.07, 0.24, COLOR.g) * (0.25 + 0.75 * sin(3.1416 * u));
	at += side * (UV.y - 0.5) * 2.0 * (wide + 0.004 * -at.z);
	v_run = vec3(UV.x, UV.y * 2.0 - 1.0, COLOR.r * 40.0 + COLOR.g * 17.0);
	v_here *= smoothstep(0.03, 0.18, facing) * smoothstep(3.0, 7.0, -at.z) * (1.0 - smoothstep(26.0, 44.0, -at.z) * 0.45);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
}

// One fine stroke: where across the ribbon, how thin; it swells and gives out as it runs.
float stroke(float at, float thin, float own) {
	float d = (v_run.y - at - 0.10 * sin(v_run.x * 0.5 + own)) / thin;
	return exp(-d * d) * (0.35 + 0.65 * smoothstep(-0.5, 0.6, sin(v_run.x * 0.62 + own * 2.3)));
}

void fragment() {
	float own = v_run.z;
	float lines = stroke(-0.55, 0.10, own) * 0.8 + stroke(-0.08, 0.14, own + 2.0) + stroke(0.30, 0.08, own + 4.1) * 0.7 + stroke(0.66, 0.09, own + 5.7) * 0.6;
	float body = 0.20 * (1.0 - v_run.y * v_run.y);
	ALBEDO = tint.rgb * 1.35;
	ALPHA = clamp(tint.a * strength * v_here * (lines + body), 0.0, 1.0);
}
