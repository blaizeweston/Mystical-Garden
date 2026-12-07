shader_type spatial;
// Depth effects for the heavy post-processed style's scene pass: depth of
// field (things nearer or farther than the focus blur, which on this camera
// looks like a tilt-shift lens) and atmospheric haze that fades distant ground
// into a colour. Both read the depth buffer, so they work in GL Compatibility.
// Drawn after solid objects and before spell effects, which stay sharp.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;

group_uniforms depth_of_field;
uniform bool depth_of_field = true;
// Focus on whatever is at the centre of the screen; off uses focus_distance.
uniform bool autofocus = true;
// Distance from the camera, in metres, when autofocus is off.
uniform float focus_distance : hint_range(1.0, 60.0, 0.1) = 20.0;
// Depth, in metres either side of the focus, that stays fully sharp.
uniform float focus_range : hint_range(0.0, 10.0, 0.05) = 1.6;
// How quickly blur grows beyond that range, in metres to full blur.
uniform float blur_falloff : hint_range(0.1, 20.0, 0.1) = 5.0;
// Largest blur radius in screen pixels.
uniform float max_blur : hint_range(0.0, 16.0, 0.1) = 5.0;

group_uniforms haze;
uniform bool haze = true;
uniform vec4 haze_colour : source_color = vec4(0.62, 0.66, 0.72, 1.0);
// Metres beyond the focus where haze begins, and how thick it gets.
uniform float haze_start : hint_range(0.0, 20.0, 0.1) = 2.0;
uniform float haze_density : hint_range(0.0, 0.5, 0.005) = 0.07;
uniform float haze_max : hint_range(0.0, 1.0, 0.01) = 0.45;
group_uniforms;

void vertex() {
	// Cover the screen regardless of where the camera is.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

float view_distance(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_texture, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 position = inv_projection * vec4(ndc, 1.0);
	return -position.z / position.w;
}

float blur_radius(float distance, float focus) {
	if (!depth_of_field) {
		return 0.0;
	}
	return clamp((abs(distance - focus) - focus_range) / blur_falloff, 0.0, 1.0) * max_blur;
}

void fragment() {
	vec2 texel = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float distance = view_distance(uv, INV_PROJECTION_MATRIX);
	float focus = focus_distance;
	if (autofocus) {
		// Average a small cross at the centre so a thin branch does not steal focus.
		focus = 0.0;
		vec2 cross_taps[5] = vec2[](vec2(0.0), vec2(0.02, 0.0), vec2(-0.02, 0.0), vec2(0.0, 0.02), vec2(0.0, -0.02));
		for (int i = 0; i < 5; i++) {
			focus += view_distance(vec2(0.5) + cross_taps[i], INV_PROJECTION_MATRIX);
		}
		focus /= 5.0;
	}
	float radius = blur_radius(distance, focus);
	vec3 colour = texture(screen_texture, uv).rgb;
	if (radius > 0.25) {
		// Golden-angle disk; each tap counts only as far as its own blur
		// reaches, so sharp objects do not bleed into a blurred background.
		vec3 total = colour;
		float weight = 1.0;
		for (int i = 1; i < 24; i++) {
			float r = sqrt(float(i) / 24.0) * radius;
			float a = float(i) * 2.39996;
			vec2 at = uv + vec2(cos(a), sin(a)) * r * texel;
			float tap_radius = blur_radius(view_distance(at, INV_PROJECTION_MATRIX), focus);
			float w = clamp(tap_radius - r + 1.0, 0.0, 1.0);
			total += texture(screen_texture, at).rgb * w;
			weight += w;
		}
		colour = total / weight;
	}
	if (haze) {
		float beyond = max(distance - focus - haze_start, 0.0);
		float amount = min(1.0 - exp(-beyond * haze_density), haze_max);
		colour = mix(colour, haze_colour.rgb, amount);
	}
	ALBEDO = colour;
}
