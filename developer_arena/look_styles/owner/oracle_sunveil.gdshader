shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 petal_light : source_color = vec4(1.0, 0.91, 0.70, 1.0);
uniform vec4 pearl_shade : source_color = vec4(0.45, 0.50, 0.49, 1.0);
uniform float high_key : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float petal_glow : hint_range(0.0, 1.0, 0.01) = 0.32;
uniform float veil_bias : hint_range(0.0, 1.0, 0.01) = 0.22;

void fragment() {
	vec3 source = texture(frame_buffer, SCREEN_UV).rgb;
	vec3 soft_corner = textureLod(frame_buffer, SCREEN_UV, 4.0).rgb;
	float value = dot(source, vec3(0.2126, 0.7152, 0.0722));
	float glow = dot(soft_corner, vec3(0.2126, 0.7152, 0.0722));
	float chroma = max(source.r, max(source.g, source.b)) - min(source.r, min(source.g, source.b));
	float pigment = 1.0 - smoothstep(0.18, 0.63, chroma);
	float morning = smoothstep(0.35, 1.27, SCREEN_UV.x * 0.68 + (1.0 - SCREEN_UV.y) * 0.69);
	vec3 veil = mix(pearl_shade.rgb, petal_light.rgb, smoothstep(0.10, 0.83, value));
	vec3 lifted = mix(source, source + (vec3(1.0) - source) * veil * 0.33,
		smoothstep(0.06, 0.78, value) * high_key * pigment);
	float halo = smoothstep(0.44, 0.87, glow) * petal_glow * (0.45 + morning * 0.55);
	lifted += (vec3(1.0) - lifted) * petal_light.rgb * halo * pigment;
	lifted = mix(lifted, lifted + (vec3(1.0) - lifted) * petal_light.rgb * 0.28, morning * veil_bias * pigment);
	COLOR = vec4(lifted, 1.0);
}
