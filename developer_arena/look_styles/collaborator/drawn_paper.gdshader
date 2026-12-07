shader_type canvas_item;
// Paper finish for the drawn artwork style: the whole frame (spells included)
// gets a gentle hand-drawn wobble, paper grain and fibres, bright areas left
// as bare paper, optional pencil lines along brightness edges and a page
// vignette.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;

group_uniforms paper;
uniform vec4 paper_colour : source_color = vec4(0.96, 0.93, 0.85, 1.0);
// Strength of the paper's grain and fibres.
uniform float paper_texture : hint_range(0.0, 1.0, 0.01) = 0.4;
uniform float grain_size : hint_range(0.5, 6.0, 0.1) = 1.6;
// Brightest areas are left as bare paper.
uniform float bare_paper : hint_range(0.0, 1.0, 0.01) = 0.6;
// Darkens the page edges.
uniform float vignette : hint_range(0.0, 1.0, 0.01) = 0.35;

group_uniforms wobble;
// How far lines drift, in pixels, so nothing is perfectly straight.
uniform float wobble_amount : hint_range(0.0, 6.0, 0.05) = 1.2;
// Size of each wobble, in pixels.
uniform float wobble_size : hint_range(10.0, 400.0, 1.0) = 90.0;
// Redraws the wobble this many times a second (0 = still).
uniform float boil_fps : hint_range(0.0, 24.0, 1.0) = 6.0;

group_uniforms pencil;
// Pencil lines wherever brightness changes sharply (outlines spells too).
uniform bool pencil_edges = false;
uniform float pencil_threshold : hint_range(0.01, 1.0, 0.01) = 0.22;
uniform float pencil_strength : hint_range(0.0, 1.0, 0.01) = 0.5;

group_uniforms colour;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 0.95;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.05;
group_uniforms;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float frame = boil_fps > 0.0 ? floor(TIME * boil_fps) : 0.0;
	vec2 drift = vec2(value_noise(pixel / wobble_size + frame * 3.1), value_noise(pixel / wobble_size + vec2(17.0, 5.0) + frame * 1.7)) * 2.0 - 1.0;
	vec2 uv = SCREEN_UV + drift * wobble_amount * SCREEN_PIXEL_SIZE;
	vec3 colour = textureLod(screen_texture, uv, 0.0).rgb;

	colour = (colour - 0.5) * contrast + 0.5;
	colour = clamp(mix(vec3(luma(colour)), colour, saturation), 0.0, 1.0);

	if (pencil_edges) {
		vec2 step_uv = SCREEN_PIXEL_SIZE * 1.5;
		float gx = luma(textureLod(screen_texture, uv + vec2(step_uv.x, 0.0), 0.0).rgb) - luma(textureLod(screen_texture, uv - vec2(step_uv.x, 0.0), 0.0).rgb);
		float gy = luma(textureLod(screen_texture, uv + vec2(0.0, step_uv.y), 0.0).rgb) - luma(textureLod(screen_texture, uv - vec2(0.0, step_uv.y), 0.0).rgb);
		float edge = smoothstep(pencil_threshold, pencil_threshold * 1.8, length(vec2(gx, gy)));
		colour *= 1.0 - edge * pencil_strength * (0.6 + 0.4 * hash(floor(pixel / 2.0)));
	}

	// Bare paper in the highlights.
	float bright = smoothstep(0.72, 0.95, luma(colour));
	colour = mix(colour, paper_colour.rgb, bright * bare_paper);

	// Grain (fine speckle) and fibres (long faint streaks), fixed to the page.
	float grain = value_noise(pixel / grain_size) * 0.55 + value_noise(pixel / (grain_size * 3.7)) * 0.45;
	// Fibres run in two slanted directions, sparse and short, so no regular rows appear.
	vec2 slant = vec2(pixel.x * 0.94 + pixel.y * 0.34, pixel.y * 0.94 - pixel.x * 0.34);
	vec2 cross_slant = vec2(pixel.x * 0.5 - pixel.y * 0.87, pixel.y * 0.5 + pixel.x * 0.87);
	float fibres = max(value_noise(vec2(slant.x / (grain_size * 9.0), slant.y / (grain_size * 1.2))), value_noise(vec2(cross_slant.x / (grain_size * 7.0), cross_slant.y / (grain_size * 1.1)) + 31.0));
	float paper = 1.0 - paper_texture * (0.16 * (grain - 0.5) + 0.08 * smoothstep(0.82, 0.97, fibres));
	colour *= paper * mix(vec3(1.0), paper_colour.rgb / max(luma(paper_colour.rgb), 0.01), 0.12);

	vec2 centred = SCREEN_UV - 0.5;
	colour *= 1.0 - vignette * smoothstep(0.35, 0.85, length(centred * vec2(1.1, 1.0)));
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
