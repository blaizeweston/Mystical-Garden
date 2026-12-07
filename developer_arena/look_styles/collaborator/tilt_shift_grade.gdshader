shader_type canvas_item;
// Grade for the tilt-shift style, over the whole frame: the bright, punchy
// colour of a model railway photographed in daylight. Saturation and
// contrast are pushed so surfaces look like painted plastic, highlights are
// lifted, and a light vignette draws the eye to the sharp band.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;

group_uniforms toy_colour;
uniform float saturation : hint_range(0.0, 2.5, 0.01) = 1.25;
// Raises weak colours more than strong ones, so nothing stays drab.
uniform float vibrance : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.18;
// In stops.
uniform float exposure : hint_range(-2.0, 2.0, 0.01) = 0.0;
// Warms (positive) or cools (negative) the whole frame.
uniform float warmth : hint_range(-0.5, 0.5, 0.01) = -0.02;
// Lifts the brightest parts toward white, like a bright day.
uniform float highlight_lift : hint_range(0.0, 1.0, 0.01) = 0.12;

group_uniforms lens;
uniform float vignette : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float vignette_size : hint_range(0.1, 1.0, 0.01) = 0.5;
group_uniforms;

float luma(vec3 colour) {
	return dot(colour, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 centred = SCREEN_UV - 0.5;
	vec3 colour = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	colour *= exp2(exposure);
	colour = max((colour - 0.5) * contrast + 0.5, 0.0);
	float grey = luma(colour);
	colour = max(mix(vec3(grey), colour, saturation), 0.0);
	float chroma = max(colour.r, max(colour.g, colour.b)) - min(colour.r, min(colour.g, colour.b));
	colour = max(mix(vec3(luma(colour)), colour, 1.0 + vibrance * (1.0 - clamp(chroma * 2.0, 0.0, 1.0))), 0.0);
	colour *= vec3(1.0 + warmth, 1.0, 1.0 - warmth);
	float bright = smoothstep(0.55, 1.0, luma(colour));
	colour = mix(colour, 1.0 - (1.0 - colour) * 0.6, bright * highlight_lift);
	colour *= 1.0 - vignette * smoothstep(vignette_size, vignette_size + 0.55, length(centred * vec2(1.25, 1.0)) * 1.4);
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
