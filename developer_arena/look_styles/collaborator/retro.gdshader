shader_type canvas_item;
// Retro console colour for the Look Lab (8-bit and 16-bit styles). The scene
// is already rendered at low resolution by the style's pixel_size; this
// reduces it to a small number of colour levels per channel, with ordered
// (Bayer) dithering in a fixed pattern on the enlarged pixels so gradients
// become checkered steps instead of bands. Optional: a two-colour shade ramp
// (monochrome handheld look) and scanlines.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
// Set by the lab to the current pixel size (hidden in the panel).
uniform int lab_pixel_size = 1;

// 4x4 ordered-dither thresholds (0-15).
const float BAYER[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

group_uniforms colour;
// Levels per red, green and blue channel: 4 gives 64 colours, 8 gives 512.
uniform int colours_per_channel : hint_range(2, 32) = 4;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.25;
uniform float contrast : hint_range(0.5, 2.0, 0.01) = 1.1;
uniform float brightness : hint_range(-0.5, 0.5, 0.01) = 0.03;

group_uniforms dithering;
uniform bool dithering = true;
// 1 spreads the dither across one full colour step.
uniform float dither_strength : hint_range(0.0, 1.5, 0.01) = 0.9;

group_uniforms shade_ramp;
// Maps every colour onto a few shades between two colours instead.
uniform bool shade_ramp = false;
uniform int ramp_shades : hint_range(2, 8) = 4;
uniform vec4 ramp_dark : source_color = vec4(0.07, 0.12, 0.1, 1.0);
uniform vec4 ramp_light : source_color = vec4(0.78, 0.86, 0.56, 1.0);

group_uniforms screen;
// Darkens the bottom of every enlarged pixel row, like a CRT television.
uniform bool scanlines = false;
uniform float scanline_strength : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float scanline_width : hint_range(0.1, 0.9, 0.01) = 0.34;
group_uniforms;

void fragment() {
	vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
	float size = float(max(lab_pixel_size, 1));
	ivec2 block = ivec2(floor(pixel / size));
	vec2 centre = (vec2(block) + 0.5) * size;
	vec3 colour = textureLod(screen_texture, centre * SCREEN_PIXEL_SIZE, 0.0).rgb;

	colour = (colour - 0.5) * contrast + 0.5 + brightness;
	float grey = dot(colour, vec3(0.299, 0.587, 0.114));
	colour = clamp(mix(vec3(grey), colour, saturation), 0.0, 1.0);

	float threshold = 0.0;
	if (dithering) {
		threshold = ((BAYER[(block.y & 3) * 4 + (block.x & 3)] + 0.5) / 16.0 - 0.5) * dither_strength;
	}
	if (shade_ramp) {
		float steps = float(ramp_shades - 1);
		float shade = clamp(floor(dot(colour, vec3(0.299, 0.587, 0.114)) * steps + 0.5 + threshold), 0.0, steps) / steps;
		colour = mix(ramp_dark.rgb, ramp_light.rgb, shade);
	} else {
		float steps = float(colours_per_channel - 1);
		colour = clamp(floor(colour * steps + 0.5 + threshold), 0.0, steps) / steps;
	}

	if (scanlines && size >= 2.0) {
		float row = fract(pixel.y / size);
		colour *= 1.0 - scanline_strength * step(1.0 - scanline_width, row);
	}
	COLOR = vec4(colour, 1.0);
}
