shader_type canvas_item;
// Heavy cinematic post-processing over the whole frame, spells included:
// bloom around bright areas, a filmic colour grade with split toning (cool
// shadows, warm highlights), chromatic aberration and barrel distortion like
// an imperfect lens, a vignette, animated film grain and optional letterbox
// bars.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;

group_uniforms bloom;
uniform bool bloom = true;
// Brightness above which areas glow.
uniform float bloom_threshold : hint_range(0.0, 1.0, 0.01) = 0.62;
uniform float bloom_intensity : hint_range(0.0, 3.0, 0.01) = 0.9;
// Glow radius in screen pixels.
uniform float bloom_radius : hint_range(1.0, 64.0, 0.5) = 18.0;
uniform vec4 bloom_tint : source_color = vec4(1.0, 0.86, 0.72, 1.0);

group_uniforms grade;
uniform float exposure : hint_range(-2.0, 2.0, 0.01) = 0.1;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.18;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.12;
// Cool shadows and warm highlights (0.5 grey is neutral).
uniform vec4 shadow_tint : source_color = vec4(0.4, 0.5, 0.56, 1.0);
uniform vec4 highlight_tint : source_color = vec4(0.6, 0.52, 0.42, 1.0);
uniform float split_toning : hint_range(0.0, 1.0, 0.01) = 0.45;
// Raises the darkest values, like a faded film print.
uniform float black_lift : hint_range(0.0, 0.3, 0.005) = 0.03;

group_uniforms lens;
// Colour fringes toward the edges, in pixels at the corners.
uniform float chromatic_aberration : hint_range(0.0, 12.0, 0.1) = 2.5;
// Bulges the image like a wide lens (negative pinches).
uniform float lens_distortion : hint_range(-0.3, 0.3, 0.005) = 0.04;
uniform float vignette : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float vignette_size : hint_range(0.1, 1.0, 0.01) = 0.55;

group_uniforms film;
uniform float grain : hint_range(0.0, 0.3, 0.005) = 0.05;
uniform float grain_size : hint_range(1.0, 4.0, 0.1) = 1.4;
// Black bars top and bottom, as a share of the height.
uniform bool letterbox = false;
uniform float letterbox_size : hint_range(0.0, 0.25, 0.005) = 0.1;
group_uniforms;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 centred = SCREEN_UV - 0.5;
	float r2 = dot(centred, centred);
	// Barrel distortion, scaled so the corners stay on screen.
	vec2 uv = 0.5 + centred * (1.0 + lens_distortion * r2) / (1.0 + max(lens_distortion, 0.0) * 0.5);
	vec2 fringe = centred * 2.0 * chromatic_aberration * SCREEN_PIXEL_SIZE * sqrt(r2 * 2.0);
	vec3 colour = vec3(
		textureLod(screen_texture, uv + fringe, 0.0).r,
		textureLod(screen_texture, uv, 0.0).g,
		textureLod(screen_texture, uv - fringe, 0.0).b);

	if (bloom) {
		vec3 glow = vec3(0.0);
		float total = 0.0;
		for (int i = 0; i < 24; i++) {
			float r = sqrt((float(i) + 0.5) / 24.0) * bloom_radius;
			float a = float(i) * 2.39996;
			vec2 at = uv + vec2(cos(a), sin(a)) * r * SCREEN_PIXEL_SIZE;
			vec3 tap = textureLod(screen_texture, at, 2.0).rgb;
			float w = 1.0 - r / (bloom_radius + 1.0);
			// Soft knee: only the part above the threshold glows.
			float over = max(luma(tap) - bloom_threshold, 0.0) / max(1.0 - bloom_threshold, 0.01);
			glow += tap * over * w;
			total += w;
		}
		colour += glow / total * bloom_intensity * 2.0 * bloom_tint.rgb;
	}

	colour *= exp2(exposure);
	colour = max((colour - 0.5) * contrast + 0.5, 0.0);
	float grey = luma(colour);
	colour = max(mix(vec3(grey), colour, saturation), 0.0);
	vec3 tone = mix(shadow_tint.rgb, highlight_tint.rgb, smoothstep(0.05, 0.85, grey));
	colour = mix(colour, colour * tone * 2.0, split_toning);
	// Gentle shoulder so bloom and highlights roll off instead of clipping.
	colour = colour / (1.0 + max(colour - 0.8, 0.0) * 1.5);
	colour = black_lift + colour * (1.0 - black_lift);

	colour *= 1.0 - vignette * smoothstep(vignette_size, vignette_size + 0.55, length(centred * vec2(1.25, 1.0)) * 1.4);
	vec2 grain_cell = floor(FRAGCOORD.xy / grain_size);
	float noise = hash(grain_cell + fract(TIME * 13.7) * 91.0) - 0.5;
	colour += noise * grain * (1.0 - 0.5 * luma(colour));
	if (letterbox && abs(centred.y) > 0.5 - letterbox_size) {
		colour = vec3(0.0);
	}
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
