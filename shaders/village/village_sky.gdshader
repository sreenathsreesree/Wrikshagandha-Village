shader_type sky;

// A painted sky: warm at the horizon, clear above, brighter round the sun, with
// a few soft brushed clouds. Below the horizon it is the colour of sunlit
// earth, so everything in the village catches a warm bounce from the ground.
uniform vec3 high : source_color = vec3(0.42, 0.63, 0.80);
uniform vec3 middle : source_color = vec3(0.74, 0.82, 0.82);
uniform vec3 low : source_color = vec3(0.98, 0.86, 0.68);
uniform vec3 bounce : source_color = vec3(0.50, 0.42, 0.28);
uniform vec3 sun_glow : source_color = vec3(1.0, 0.80, 0.52);
uniform float glow_strength = 0.9;
uniform float stars = 0.0;
uniform vec3 cloud_light : source_color = vec3(1.0, 0.94, 0.84);
uniform float cloud_amount = 0.55;
uniform sampler2D brush : hint_default_white, filter_linear_mipmap, repeat_enable;

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 c = mix(low, middle, smoothstep(0.0, 0.17, h));
	c = mix(c, high, smoothstep(0.12, 0.62, h));
	if (h > 0.0) {
		vec2 uv = d.xz / (h + 0.22);
		float n = texture(brush, uv * 0.11).r * 0.65 + texture(brush, uv * 0.31 + 0.3).b * 0.35;
		float cloud = smoothstep(0.52, 0.78, n) * smoothstep(0.03, 0.22, h) * cloud_amount;
		c = mix(c, cloud_light, cloud);
		if (stars > 0.0) {
			vec2 g = d.xz / (h + 0.35) * 46.0;
			vec2 cell = floor(g);
			float r = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
			c += stars * step(0.965, r) * smoothstep(0.16, 0.0, length(fract(g) - 0.5)) * vec3(0.9, 0.92, 1.0);
		}
	} else {
		c = mix(low * 0.8, bounce, smoothstep(0.0, -0.12, h));
	}
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += sun_glow * glow_strength * (pow(s, 6.0) * 0.28 + pow(s, 60.0) * 0.55) * step(-0.05, h);
		if (!AT_CUBEMAP_PASS) {
			c += sun_glow * smoothstep(0.9988, 0.9994, s) * 2.5 * glow_strength * step(0.0, h);
		}
	}
	COLOR = c;
}
