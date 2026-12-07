// Example full-screen post-process for the Look Lab: warm/cool grade,
// colour banding and a vignette. Uniforms can be set from post_parameters
// and appear in the lab's Shader settings panel; group_uniforms become
// headings there.
shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

group_uniforms banding;
uniform bool enable_banding = true;
uniform float levels : hint_range(2.0, 32.0, 1.0) = 7.0;

group_uniforms grade;
uniform vec4 shadow_tint : source_color = vec4(0.42, 0.30, 0.55, 1.0);
uniform vec4 light_tint : source_color = vec4(1.0, 0.88, 0.72, 1.0);
uniform float vignette : hint_range(0.0, 1.0) = 0.35;
group_uniforms;

void fragment() {
	vec3 color = textureLod(screen_texture, SCREEN_UV, 0.0).rgb;
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	vec3 graded = color * mix(shadow_tint.rgb * 1.5, light_tint.rgb, smoothstep(0.08, 0.75, luma));
	if (enable_banding) {
		graded = floor(graded * levels + 0.5) / levels;
	}
	float edge = distance(SCREEN_UV, vec2(0.5));
	graded *= 1.0 - vignette * smoothstep(0.3, 0.75, edge);
	COLOR = vec4(graded, 1.0);
}
