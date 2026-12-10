shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 bark_shadow : source_color = vec4(0.39, 0.27, 0.22, 1.0);
uniform vec4 lantern_amber : source_color = vec4(1.0, 0.76, 0.48, 1.0);
uniform vec4 heart_rose : source_color = vec4(0.99, 0.64, 0.58, 1.0);
uniform float amber_strength : hint_range(0.0, 1.0, 0.01) = 0.48;
uniform float rose_strength : hint_range(0.0, 1.0, 0.01) = 0.24;
uniform float edge_shade : hint_range(0.0, 1.0, 0.01) = 0.16;

void fragment() {
	vec3 source = texture(frame_buffer, SCREEN_UV).rgb;
	float value = dot(source, vec3(0.2126, 0.7152, 0.0722));
	float bright = smoothstep(0.59, 0.97, value);
	float mid = smoothstep(0.08, 0.34, value) * (1.0 - smoothstep(0.64, 0.94, value));
	float dark = 1.0 - smoothstep(0.04, 0.38, value);
	float chroma = max(source.r, max(source.g, source.b)) - min(source.r, min(source.g, source.b));
	// Flower pigments and coloured attack cues keep most of their original hue.
	float neutral = 1.0 - smoothstep(0.17, 0.55, chroma);
	vec3 graded = mix(source, bark_shadow.rgb * value * 2.25, dark * 0.21 * neutral);
	graded = mix(graded, graded * (vec3(1.0) + (lantern_amber.rgb - 0.55) * 0.76), mid * amber_strength);
	graded = mix(graded, graded * heart_rose.rgb * 1.19, bright * neutral * rose_strength);
	vec2 oval = (SCREEN_UV - vec2(0.5, 0.47)) * vec2(1.0, 0.82);
	graded *= 1.0 - smoothstep(0.26, 0.67, length(oval)) * edge_shade;
	COLOR = vec4(graded, 1.0);
}
