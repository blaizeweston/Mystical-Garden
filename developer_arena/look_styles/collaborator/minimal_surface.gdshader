shader_type spatial;
// Minimalist flat design for the Look Lab's surface pass. Every surface is one
// flat colour (its texture's average), softened toward pastel and pulled
// toward a shared key colour so the whole scene uses one harmonious palette.
// Faces are shaded per polygon (clean geometric planes) in two or three
// hard-edged tones, and shadows are flat shapes. The shade colour comes from
// the lighting style's ambient light, so the lighting sets the shadow palette.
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
// How much texture survives: 0 is one flat colour per surface.
uniform float texture_detail : hint_range(0.0, 1.0, 0.01) = 0.0;
// Pulls every colour toward the key colour, unifying the palette.
uniform vec4 key_colour : source_color = vec4(0.93, 0.72, 0.62, 1.0);
uniform float harmony : hint_range(0.0, 1.0, 0.01) = 0.22;
// Lifts colours toward white for a soft pastel palette.
uniform float pastel : hint_range(0.0, 1.0, 0.01) = 0.18;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 0.85;
// Rounds brightness to a few steps so near-identical colours merge (0 = off).
uniform int value_steps : hint_range(0, 12) = 6;

group_uniforms shape;
// Shades each polygon flat, for clean geometric planes.
uniform bool faceted = true;
// Number of lit tones: 1 is a single light/shade split.
uniform int tones : hint_range(1, 3) = 2;
// Moves the light/shade edge: positive lights more of each surface.
uniform float light_offset : hint_range(-0.5, 0.5, 0.01) = 0.08;
uniform float light_strength : hint_range(0.0, 2.0, 0.01) = 1.0;
// How much of the lighting style's ambient (shade) light reaches surfaces.
uniform float scene_ambient : hint_range(0.0, 1.0, 0.01) = 1.0;
// How much of a cast shadow shows (0 = no cast shadows).
uniform float shadow_strength : hint_range(0.0, 1.0, 0.01) = 1.0;
// Lets emissive parts (glows, eyes) keep their light.
uniform float glow : hint_range(0.0, 2.0, 0.01) = 1.0;
group_uniforms;

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
}

void fragment() {
	vec4 detail = texture(material_texture, UV);
	// The smallest mip level is the texture's average colour.
	vec3 average = textureLod(material_texture, UV, 12.0).rgb;
	vec4 base = material_albedo * vec4(mix(average, detail.rgb, texture_detail), detail.a);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	if (material_alpha_scissor > 0.0 && base.a < material_alpha_scissor) {
		discard;
	}
	float grey = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 colour = clamp(mix(vec3(grey), base.rgb, saturation), 0.0, 1.0);
	// Harmony keeps each colour's brightness but leans its hue toward the key.
	float key_grey = max(dot(key_colour.rgb, vec3(0.299, 0.587, 0.114)), 0.01);
	colour = mix(colour, key_colour.rgb * (grey / key_grey), harmony);
	colour = mix(colour, vec3(1.0), pastel);
	if (value_steps > 0) {
		float value = max(max(colour.r, colour.g), colour.b);
		float stepped = (floor(value * float(value_steps)) + 0.5) / float(value_steps);
		colour *= stepped / max(value, 0.001);
	}
	ALBEDO = clamp(colour, 0.0, 1.0);
	if (faceted) {
		vec3 flat_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
		NORMAL = dot(flat_normal, VIEW) < 0.0 ? -flat_normal : flat_normal;
	}
	AO = scene_ambient;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = material_emission * glow;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float n_dot_l = dot(NORMAL, LIGHT) + light_offset;
	float lit = 0.0;
	for (int k = 0; k < 3; k++) {
		if (k >= tones) {
			break;
		}
		lit += step(float(k) / float(tones), n_dot_l);
	}
	lit /= float(tones);
	float shadow = mix(1.0, step(0.5, ATTENUATION), shadow_strength);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit * shadow * light_strength;
}
