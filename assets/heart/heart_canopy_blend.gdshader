shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_always;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap;
uniform float visibility = 1.0;

void fragment() {
	if (visibility <= 0.0) discard;
	ALPHA = 1.0 - pow(1.0 - visibility, .33);
	vec3 bark_leaf = texture(pigment, UV).rgb;
	float olive = smoothstep(.80, 1.05, bark_leaf.g / max(.001,bark_leaf.r)) * smoothstep(.12,.70,1.-bark_leaf.b/max(.001,bark_leaf.g));
	ALBEDO = bark_leaf * mix(vec3(.79,.78,.75),vec3(.48,.57,.54),olive);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = .65;
	ROUGHNESS = mix(.72,.97,texture(roughness_map, UV).g);
	SPECULAR = .18;
}
