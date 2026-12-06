shader_type canvas_item;
// Gloomy grade over the whole frame, spells included: drained, cold colour
// with crushed blacks, a tight bloom so only the brightest things (eyes,
// spells) glow, a heavy vignette, film grain and optional distant lightning
// that briefly lights the scene.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;

group_uniforms grade;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 0.7;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.2;
// Pushes the darkest tones to black.
uniform float crush_blacks : hint_range(0.0, 0.3, 0.005) = 0.06;
uniform vec4 shadow_tint : source_color = vec4(0.36, 0.5, 0.5, 1.0);
uniform vec4 highlight_tint : source_color = vec4(0.5, 0.52, 0.5, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float exposure : hint_range(-2.0, 2.0, 0.01) = 0.0;

group_uniforms glow;
uniform bool glow = true;
// Only areas brighter than this glow, so eyes and spells stand out.
uniform float glow_threshold : hint_range(0.0, 1.0, 0.01) = 0.7;
uniform float glow_intensity : hint_range(0.0, 3.0, 0.01) = 1.2;
uniform float glow_radius : hint_range(1.0, 48.0, 0.5) = 12.0;

group_uniforms darkness;
uniform float vignette : hint_range(0.0, 1.0, 0.01) = 0.65;
uniform float vignette_size : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float grain : hint_range(0.0, 0.3, 0.005) = 0.045;

group_uniforms lightning;
uniform bool lightning = true;
// Average seconds between strikes.
uniform float lightning_interval : hint_range(2.0, 30.0, 0.5) = 9.0;
uniform float lightning_strength : hint_range(0.0, 2.0, 0.01) = 0.7;
uniform vec4 lightning_colour : source_color = vec4(0.75, 0.85, 1.0, 1.0);
group_uniforms;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// A double flicker at a random moment in each interval.
float lightning_flash() {
	float slot = floor(TIME / lightning_interval);
	float strike = slot * lightning_interval + hash(slot) * (lightning_interval - 1.0);
	float t = TIME - strike;
	if (t < 0.0 || hash(slot + 7.0) < 0.25) {
		return 0.0;
	}
	return exp(-t * 14.0) + 0.6 * exp(-max(t - 0.16, 0.0) * 9.0) * step(0.16, t);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 colour = textureLod(screen_texture, uv, 0.0).rgb;
	if (glow) {
		vec3 halo = vec3(0.0);
		float total = 0.0;
		for (int i = 0; i < 20; i++) {
			float r = sqrt((float(i) + 0.5) / 20.0) * glow_radius;
			float a = float(i) * 2.39996;
			vec3 tap = textureLod(screen_texture, uv + vec2(cos(a), sin(a)) * r * SCREEN_PIXEL_SIZE, 1.5).rgb;
			float w = 1.0 - r / (glow_radius + 1.0);
			halo += tap * max(luma(tap) - glow_threshold, 0.0) / max(1.0 - glow_threshold, 0.01) * w;
			total += w;
		}
		halo = halo / total * glow_intensity * 2.5;
		colour += halo;
	}
	colour *= exp2(exposure);
	if (lightning) {
		float flash = lightning_flash() * lightning_strength;
		// Lightning lifts the shapes of the scene rather than painting the screen.
		colour += (colour * 1.5 + 0.06) * lightning_colour.rgb * flash;
	}
	float grey = luma(colour);
	colour = mix(vec3(grey), colour, saturation);
	colour = max((colour - 0.5) * contrast + 0.5, 0.0);
	colour = max(colour - crush_blacks, 0.0) / (1.0 - crush_blacks);
	vec3 tone = mix(shadow_tint.rgb, highlight_tint.rgb, smoothstep(0.0, 0.7, luma(colour)));
	colour = mix(colour, colour * tone * 2.0, tint_strength);

	vec2 centred = uv - 0.5;
	colour *= 1.0 - vignette * smoothstep(vignette_size, vignette_size + 0.6, length(centred * vec2(1.3, 1.0)) * 1.3);
	float noise = fract(sin(dot(floor(FRAGCOORD.xy / 1.3) + fract(TIME * 9.1) * 71.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	colour += noise * grain * (0.4 + 0.6 * (1.0 - luma(colour)));
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
