shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform float line_width : hint_range(0.6, 2.5, 0.01) = 1.25;
uniform float ink_density : hint_range(0.0, 1.0, 0.01) = 0.78;
uniform float tonal_steps : hint_range(0.0, 1.0, 0.01) = 0.67;
uniform float paper_warmth : hint_range(0.0, 1.0, 0.01) = 0.58;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 d = SCREEN_PIXEL_SIZE * line_width;
	vec3 c = texture(frame_buffer, p).rgb;
	vec3 a = texture(frame_buffer, p - d).rgb;
	vec3 b = texture(frame_buffer, p + d).rgb;
	vec3 e = texture(frame_buffer, p + vec2(-d.x, d.y)).rgb;
	vec3 f = texture(frame_buffer, p + vec2(d.x, -d.y)).rgb;
	vec3 surround = (a + b + e + f) * 0.25;
	float light = dot(c, LUMA);
	// Ink the dark side of a coherent silhouette. Opposed speckles cancel.
	vec3 dx = (b + f - a - e) * 0.5;
	vec3 dy = (b + e - a - f) * 0.5;
	float edge = smoothstep(0.054, 0.33, dot(dx, dx) + dot(dy, dy));
	float ink = edge * smoothstep(-0.025, 0.11, dot(surround, LUMA) - light);
	vec3 block = mix(c, surround, 0.42 * (1.0 - edge) * (1.0 - smoothstep(0.08, 0.29, length(c - surround))));
	float level = dot(block, LUMA) * 7.0;
	float plate = floor(level) + smoothstep(0.21, 0.79, fract(level));
	float paper = smoothstep(0.07, 0.65, light);
	vec3 print_color = block + vec3((plate - level) * tonal_steps / 7.0);
	print_color = print_color * vec3(1.03, 0.99, 0.94) + mix(vec3(0.08, 0.046, 0.095), vec3(0.14, 0.084, 0.008), paper) * paper_warmth;
	print_color = mix(print_color, vec3(0.070, 0.045, 0.079), ink * ink_density);
	float range_mask = smoothstep(0.035, 0.095, light) * (1.0 - smoothstep(0.69, 0.94, light));
	COLOR = vec4(mix(c, print_color, range_mask), 1.0);
}
