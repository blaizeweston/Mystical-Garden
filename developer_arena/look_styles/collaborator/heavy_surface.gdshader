shader_type spatial;
// Surfaces for the heavy post-processed style: ordinary physically based
// lighting (any lighting style works as usual), with textures slightly
// smoothed so fine noise does not fight the post-processing, a soft sheen
// along silhouettes, and boosted glows for the bloom to catch.
render_mode cull_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;
uniform vec3 material_emission = vec3(0.0);

group_uniforms texture_smoothing;
// Samples textures this many mip levels blurrier (0 = as the game, 1 = half the detail).
uniform float texture_smoothing : hint_range(0.0, 4.0, 0.05) = 1.0;
// Fills fine dark speckle back toward the average colour.
uniform float speckle_fill : hint_range(0.0, 1.0, 0.01) = 0.25;

group_uniforms surface;
uniform float roughness : hint_range(0.0, 1.0, 0.01) = 0.72;
uniform float specular : hint_range(0.0, 1.0, 0.01) = 0.4;
// A soft light-coloured sheen along silhouettes.
uniform float sheen : hint_range(0.0, 1.0, 0.01) = 0.35;
uniform float sheen_tint : hint_range(0.0, 1.0, 0.01) = 0.4;
// Multiplies emissive parts so glows bloom.
uniform float glow_boost : hint_range(0.0, 6.0, 0.05) = 2.2;
group_uniforms;

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
}

void fragment() {
	vec4 smooth_sample = texture(material_texture, UV, texture_smoothing);
	vec3 average = textureLod(material_texture, UV, 12.0).rgb;
	vec3 colour = smooth_sample.rgb;
	// Lift values darker than the average toward it.
	colour = mix(colour, max(colour, average), speckle_fill);
	vec4 base = material_albedo * vec4(colour, smooth_sample.a);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	// Cut-outs keep their sharp edge from the full-detail texture.
	if (material_alpha_scissor > 0.0 && material_albedo.a * texture(material_texture, UV).a < material_alpha_scissor) {
		discard;
	}
	ALBEDO = base.rgb;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = 0.0;
	RIM = sheen;
	RIM_TINT = sheen_tint;
	EMISSION = material_emission * glow_boost;
}
