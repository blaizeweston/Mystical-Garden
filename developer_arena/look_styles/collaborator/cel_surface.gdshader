shader_type spatial;
// Cel (toon) shading for the Look Lab's surface pass. Light arrives in flat
// bands with hard edges instead of a smooth falloff; received shadows get a
// hard edge too. The dark side keeps some of the lighting's ambient light plus
// a tinted shade colour, and lit areas can get a hard-edged highlight and a
// rim light. Works with any lighting style: every light (sun, fill) is banded.
render_mode cull_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;
uniform vec3 material_emission = vec3(0.0);

group_uniforms light_bands;
// Number of lit steps; 1 is a single light/shadow edge.
uniform int bands : hint_range(1, 5) = 2;
// Width of each band edge: 0 is a hard line.
uniform float band_softness : hint_range(0.0, 0.3, 0.005) = 0.02;
// Moves the light/shadow edge: positive lights more of each surface.
uniform float light_offset : hint_range(-0.5, 0.5, 0.01) = 0.05;
// Received shadows get the same hard edge as the bands.
uniform bool hard_shadows = true;
// Brightness of lit areas (bands light at full strength, unlike smooth shading).
uniform float light_strength : hint_range(0.0, 2.0, 0.01) = 0.85;

group_uniforms shade;
// How much of the lighting style's ambient light reaches surfaces.
uniform float scene_ambient : hint_range(0.0, 1.0, 0.01) = 0.55;
// A flat tinted shade on every surface, visible on the dark side.
uniform vec4 shade_colour : source_color = vec4(0.42, 0.36, 0.62, 1.0);
uniform float shade_strength : hint_range(0.0, 1.0, 0.01) = 0.3;

group_uniforms highlight;
uniform bool specular = true;
// Size of the hard-edged highlight spot.
uniform float specular_size : hint_range(0.0, 1.0, 0.01) = 0.2;
uniform float specular_strength : hint_range(0.0, 2.0, 0.01) = 0.35;

group_uniforms rim;
// A bright edge along silhouettes on the lit side.
uniform bool rim = true;
uniform float rim_width : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float rim_strength : hint_range(0.0, 2.0, 0.01) = 0.4;

group_uniforms colour;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.05;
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
	ALBEDO = clamp(mix(vec3(grey), base.rgb, saturation), 0.0, 1.0);
	// AO here scales only ambient light.
	AO = scene_ambient;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = material_emission + ALBEDO * shade_colour.rgb * shade_strength;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

// Sum of soft steps at 0, 1/n, 2/n ... so n bands reach 1 at full light.
float banded(float x, int count, float softness) {
	float total = 0.0;
	for (int k = 0; k < 5; k++) {
		if (k >= count) {
			break;
		}
		float edge = float(k) / float(count);
		total += smoothstep(edge - softness - 0.0001, edge + softness + 0.0001, x);
	}
	return total / float(count);
}

void light() {
	float n_dot_l = dot(NORMAL, LIGHT);
	float shadow = hard_shadows ? smoothstep(0.5 - band_softness - 0.001, 0.5 + band_softness + 0.001, ATTENUATION) : ATTENUATION;
	float lit = banded(n_dot_l + light_offset, bands, band_softness) * shadow;
	vec3 light_colour = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += light_colour * lit * light_strength;
	if (rim) {
		float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float rim_amount = smoothstep(1.0 - rim_width - band_softness - 0.01, 1.0 - rim_width + band_softness + 0.01, edge);
		DIFFUSE_LIGHT += light_colour * rim_amount * smoothstep(-0.1, 0.25, n_dot_l) * shadow * rim_strength;
	}
	if (specular) {
		float n_dot_h = dot(NORMAL, normalize(VIEW + LIGHT));
		float threshold = 1.0 - specular_size * specular_size * 0.5;
		float spot = smoothstep(threshold - 0.002 - band_softness * 0.05, threshold + 0.002 + band_softness * 0.05, n_dot_h);
		SPECULAR_LIGHT += light_colour * spot * step(0.0, n_dot_l) * shadow * specular_strength;
	}
}
