shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 relief_ink : source_color = vec4(0.21, 0.16, 0.09, 1.0);
uniform vec4 olive_glaze : source_color = vec4(0.69, 0.63, 0.42, 1.0);
uniform float pigment : hint_range(0.0, 1.0, 0.01) = 0.31;
uniform float edge_ink : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float cut_strength : hint_range(0.0, 1.0, 0.01) = 0.52;
uniform float cut_spacing : hint_range(3.0, 12.0, 0.1) = 6.1;

float value_of(vec3 colour) {
	return dot(colour, vec3(0.2126, 0.7152, 0.0722));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE * 1.25;
	vec3 source = texture(frame_buffer, uv).rgb;
	float value = value_of(source);
	float dx = value_of(texture(frame_buffer, uv + vec2(px.x, 0.0)).rgb) -
		value_of(texture(frame_buffer, uv - vec2(px.x, 0.0)).rgb);
	float dy = value_of(texture(frame_buffer, uv + vec2(0.0, px.y)).rgb) -
		value_of(texture(frame_buffer, uv - vec2(0.0, px.y)).rgb);
	float contour = smoothstep(0.045, 0.29, length(vec2(dx, dy)));
	vec2 screen = uv / SCREEN_PIXEL_SIZE;
	float grain = sin(screen.y * 0.11 + sin(screen.x * 0.06)) * 0.32;
	float stroke = abs(fract((screen.x + screen.y * 0.73) / cut_spacing + grain) - 0.5);
	float shadow = smoothstep(0.07, 0.21, value) * (1.0 - smoothstep(0.25, 0.64, value));
	float cut = (1.0 - smoothstep(0.08, 0.23, stroke)) * shadow * cut_strength;
	float chroma = max(source.r, max(source.g, source.b)) - min(source.r, min(source.g, source.b));
	float ink = (1.0 - smoothstep(0.23, 0.67, chroma)) * max(cut, contour * edge_ink);
	vec3 stain = mix(source, olive_glaze.rgb * (0.20 + value * 1.11), pigment);
	COLOR = vec4(mix(stain, relief_ink.rgb * (0.58 + 0.65 * value), ink), 1.0);
}
