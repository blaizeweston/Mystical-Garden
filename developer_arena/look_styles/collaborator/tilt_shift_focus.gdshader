shader_type spatial;
// Tilt-shift focus for the tilt-shift style's scene pass. A tilt-shift lens
// tilts its plane of focus away from the film plane; tilted the "wrong" way
// over a scene seen from above, only a thin band stays sharp and everything
// nearer or farther melts away quickly, which the eye reads as a tiny model
// photographed up close. Each pixel's position is rebuilt from the depth
// buffer and blurred by its distance from that tilted plane, so objects in
// the band stay sharp along their whole height and do not bleed into the
// blur. Drawn after solid objects and before spell effects.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;

group_uniforms focus;
uniform bool tilt_shift = true;
// Focus on whatever is at focus_height on screen; off uses focus_distance.
uniform bool autofocus = true;
// Where the sharp band crosses the screen: 0 = bottom, 1 = top.
uniform float focus_height : hint_range(0.0, 1.0, 0.01) = 0.5;
// Distance from the camera, in metres, when autofocus is off.
uniform float focus_distance : hint_range(1.0, 60.0, 0.1) = 20.0;
// Tilt of the plane of focus, in degrees. Positive narrows the sharp band
// (the miniature look); 0 is an ordinary lens; negative widens it.
uniform float tilt : hint_range(-60.0, 80.0, 0.5) = 40.0;
// Metres either side of the plane that stay fully sharp.
uniform float focus_depth : hint_range(0.0, 6.0, 0.05) = 0.7;

group_uniforms blur;
// Metres beyond the sharp zone until blur is full.
uniform float blur_falloff : hint_range(0.1, 20.0, 0.1) = 3.5;
// Largest blur radius in screen pixels.
uniform float max_blur : hint_range(0.0, 24.0, 0.1) = 10.0;
// Bright highlights in the blur swell into soft discs, like lens bokeh.
uniform float bokeh : hint_range(0.0, 4.0, 0.05) = 1.5;
uniform float bokeh_threshold : hint_range(0.0, 1.0, 0.01) = 0.7;

group_uniforms preview;
// Tints the sharp band so its position and width are easy to see.
uniform bool show_focus_band = false;
group_uniforms;

void vertex() {
	// Cover the screen regardless of where the camera is.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

vec3 view_position(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_texture, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 position = inv_projection * vec4(ndc, 1.0);
	return position.xyz / position.w;
}

float blur_radius(vec3 position, vec3 focus, vec3 normal) {
	if (!tilt_shift) {
		return 0.0;
	}
	return clamp((abs(dot(position - focus, normal)) - focus_depth) / blur_falloff, 0.0, 1.0) * max_blur;
}

void fragment() {
	vec2 texel = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec2 band_centre = vec2(0.5, focus_height);
#else
	vec2 band_centre = vec2(0.5, 1.0 - focus_height);
#endif
	vec3 focus;
	if (autofocus) {
		// Average a small cross so a thin branch does not steal focus.
		focus = vec3(0.0);
		vec2 cross_taps[5] = vec2[](vec2(0.0), vec2(0.03, 0.0), vec2(-0.03, 0.0), vec2(0.0, 0.015), vec2(0.0, -0.015));
		for (int i = 0; i < 5; i++) {
			focus += view_position(band_centre + cross_taps[i], INV_PROJECTION_MATRIX);
		}
		focus /= 5.0;
	} else {
		focus = vec3(view_position(band_centre, INV_PROJECTION_MATRIX).xy, -focus_distance);
	}
	// The plane of focus starts square to the view and turns about the
	// camera's horizontal axis.
	float angle = radians(tilt);
	vec3 normal = vec3(0.0, -sin(angle), cos(angle));
	vec3 here = view_position(uv, INV_PROJECTION_MATRIX);
	float radius = blur_radius(here, focus, normal);
	vec3 colour = texture(screen_texture, uv).rgb;
	if (radius > 0.25) {
		// Golden-angle disk; each tap counts only as far as its own blur
		// reaches, so sharp objects do not bleed into the blurred background,
		// and bright taps weigh more so highlights spread into discs.
		vec3 total = colour;
		float weight = 1.0;
		for (int i = 1; i < 32; i++) {
			float r = sqrt(float(i) / 32.0) * radius;
			float a = float(i) * 2.39996;
			vec2 at = uv + vec2(cos(a), sin(a)) * r * texel;
			float tap_radius = blur_radius(view_position(at, INV_PROJECTION_MATRIX), focus, normal);
			vec3 tap = texture(screen_texture, at).rgb;
			float bright = max(dot(tap, vec3(0.299, 0.587, 0.114)) - bokeh_threshold, 0.0) / max(1.0 - bokeh_threshold, 0.01);
			float w = clamp(tap_radius - r + 1.0, 0.0, 1.0) * (1.0 + bright * bokeh);
			total += tap * w;
			weight += w;
		}
		colour = total / weight;
	}
	if (show_focus_band) {
		colour = mix(colour, vec3(1.0, 0.35, 0.3), 0.35 * (1.0 - smoothstep(0.0, 0.5, radius)));
	}
	ALBEDO = colour;
}
