shader_type spatial;
// Ink outlines for cel shading: each unit and prop is drawn again with its
// faces turned inside out and pushed outward by a fixed number of screen
// pixels, so only a rim around the silhouette shows (an "inverted hull").
// Width stays constant at any zoom. Leaf cards keep their cut-out shape.
render_mode unshaded, cull_front, shadows_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;

group_uniforms outline;
uniform bool show_outline = true;
// Outline width in screen pixels.
uniform float outline_width : hint_range(0.0, 8.0, 0.1) = 1.6;
uniform vec4 outline_colour : source_color = vec4(0.07, 0.05, 0.1, 1.0);
// 0 uses the outline colour; 1 uses a darkened version of the surface colour.
uniform float surface_tint : hint_range(0.0, 1.0, 0.01) = 0.4;
group_uniforms;

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 direction = (PROJECTION_MATRIX * vec4(view_normal, 0.0)).xy;
	direction /= max(length(direction), 0.0001);
	float width = show_outline ? outline_width : 0.0;
	clip.xy += direction * width * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	vec4 base = material_albedo * texture(material_texture, UV);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	if (!show_outline || (material_alpha_scissor > 0.0 && base.a < material_alpha_scissor)) {
		discard;
	}
	ALBEDO = mix(outline_colour.rgb, base.rgb * 0.3, surface_tint);
}
