shader_type spatial;
// Gloomy surfaces for the Look Lab's surface pass: colours drained and
// chilled, light that falls off steeply into deep shade, cast shadows that
// stay almost black, and only a trace of ambient light. Glowing parts keep
// (and can boost) their light, so they stand out in the dark.
render_mode cull_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;
uniform vec3 material_emission = vec3(0.0);

group_uniforms colour;
// How much colour is drained (1 = grey).
uniform float colour_drain : hint_range(0.0, 1.0, 0.01) = 0.45;
// A cold tint over every surface.
uniform vec4 chill : source_color = vec4(0.78, 0.88, 0.9, 1.0);
uniform float chill_strength : hint_range(0.0, 1.0, 0.01) = 0.5;
// Darkens the surfaces' own colours.
uniform float grime : hint_range(0.0, 1.0, 0.01) = 0.15;

group_uniforms shadows;
// Higher makes light fall off more steeply into shade.
uniform float light_falloff : hint_range(0.5, 4.0, 0.05) = 1.8;
uniform float light_strength : hint_range(0.0, 3.0, 0.01) = 1.25;
// How much of a cast shadow's darkness shows (1 = fully dark).
uniform float shadow_depth : hint_range(0.0, 1.0, 0.01) = 1.0;
// How much of the lighting style's ambient light reaches surfaces.
uniform float scene_ambient : hint_range(0.0, 1.0, 0.01) = 0.5;
// A faint cold edge light on silhouettes, so dark shapes still read.
uniform float edge_light : hint_range(0.0, 1.0, 0.01) = 0.2;

group_uniforms glow;
// Multiplies glowing parts so they burn through the dark.
uniform float glow_boost : hint_range(0.0, 6.0, 0.05) = 2.5;
group_uniforms;

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
}

void fragment() {
	vec4 base = material_albedo * texture(material_texture, UV);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	if (material_alpha_scissor > 0.0 && base.a < material_alpha_scissor) {
		discard;
	}
	float grey = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 colour = mix(base.rgb, vec3(grey), colour_drain);
	colour = mix(colour, colour * chill.rgb, chill_strength);
	ALBEDO = colour * (1.0 - grime * 0.5);
	AO = scene_ambient;
	AO_LIGHT_AFFECT = 0.0;
	RIM = edge_light;
	RIM_TINT = 0.0;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
	METALLIC = 0.0;
	EMISSION = material_emission * glow_boost;
}

void light() {
	float n_dot_l = max(dot(NORMAL, LIGHT), 0.0);
	float shadow = mix(1.0, ATTENUATION, shadow_depth);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * pow(n_dot_l, light_falloff) * shadow * light_strength;
}
