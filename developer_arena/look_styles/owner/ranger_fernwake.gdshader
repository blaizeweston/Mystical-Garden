shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 fern_green : source_color = vec4(0.40, 0.65, 0.37, 1.0);
uniform vec4 pine_shadow : source_color = vec4(0.30, 0.45, 0.36, 1.0);
uniform float leaf_colour : hint_range(0.0, 1.0, 0.01) = 0.66;
uniform float shadow_colour : hint_range(0.0, 1.0, 0.01) = 0.30;
uniform float contrast : hint_range(0.75, 1.25, 0.01) = 1.04;

void fragment() {
	vec3 source = texture(frame_buffer, SCREEN_UV).rgb;
	float value = dot(source, vec3(0.2126, 0.7152, 0.0722));
	float leafy = smoothstep(-0.085, 0.19, source.g - source.r)
		* smoothstep(0.025, 0.21, source.g - source.b)
		* (1.0 - smoothstep(0.79, 1.0, value));
	float shadow = (1.0 - smoothstep(0.095, 0.45, value)) * smoothstep(0.012, 0.10, value);
	vec3 touched = mix(source, fern_green.rgb * (value / 0.54), leafy * leaf_colour);
	touched = mix(touched, pine_shadow.rgb * (value / 0.40), shadow * shadow_colour);
	COLOR = vec4(clamp((touched - 0.38) * contrast + 0.38, vec3(0.0), vec3(1.0)), 1.0);
}
