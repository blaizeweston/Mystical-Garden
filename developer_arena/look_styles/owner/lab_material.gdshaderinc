// Look Lab supplies these values separately for each original surface.
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;
uniform vec3 material_emission = vec3(0.0);

vec4 lab_albedo(vec2 uv, vec4 vertex_colour) {
	vec4 colour = texture(material_texture, uv * material_uv_scale.xy + material_uv_offset.xy) * material_albedo;
	return material_vertex_colour ? colour * vertex_colour : colour;
}
