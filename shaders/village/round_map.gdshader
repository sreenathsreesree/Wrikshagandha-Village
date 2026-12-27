shader_type canvas_item;

// The round little map: a part of the village seen from above, cut to a circle.
uniform vec2 centre = vec2(0.5);      // where the player is, in shares of the picture
uniform float reach = 0.15;           // how much of the picture is seen from the middle to the rim

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec2 at = centre + q * reach;
	vec3 c = textureLod(TEXTURE, clamp(at, vec2(0.002), vec2(0.998)), 0.0).rgb;
	vec2 out_ = max(abs(at - 0.5) - 0.5, 0.0);
	c = mix(c, vec3(0.36, 0.42, 0.20), smoothstep(0.0, 0.01, max(out_.x, out_.y)));      // beyond the village: only green
	c *= 1.0 - 0.35 * smoothstep(0.72, 1.0, r);
	COLOR = vec4(c, 1.0 - smoothstep(0.985, 1.0, r));
}
