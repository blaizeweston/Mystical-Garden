shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://developer_arena/look_styles/owner/lab_material.gdshaderinc"

uniform vec4 bark_stain : source_color = vec4(0.44, 0.31, 0.20, 1.0);
uniform vec4 brass_edge : source_color = vec4(1.0, 0.76, 0.41, 1.0);
uniform float stain_weight : hint_range(0.0, 1.0, 0.01) = 0.36;
uniform float edge_weight : hint_range(0.0, 1.0, 0.01) = 0.41;
uniform float edge_width : hint_range(0.05, 0.95, 0.01) = 0.27;
uniform float matte_roughness : hint_range(0.3, 1.0, 0.01) = 0.87;

void fragment() {
	vec4 source = lab_albedo(UV, COLOR);
	if (source.a < material_alpha_scissor) {
		discard;
	}
	float value = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
	float foliage = smoothstep(0.02, 0.17, source.g - source.r);
	float brass = smoothstep(0.18, 0.76, value) * (1.0 - foliage * 0.72);
	float edge = 1.0 - smoothstep(0.0, edge_width, max(dot(normalize(NORMAL), normalize(VIEW)), 0.0));
	vec3 stained = mix(source.rgb, bark_stain.rgb * value * 2.7, stain_weight * (1.0 - foliage));
	ALBEDO = mix(stained, brass_edge.rgb * value, edge * brass * edge_weight);
	ROUGHNESS = mix(matte_roughness, 0.43, brass * 0.54);
	SPECULAR = mix(0.18, 0.51, brass);
	EMISSION = material_emission + brass_edge.rgb * edge * brass * edge_weight * 0.15;
}
