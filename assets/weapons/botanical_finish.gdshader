shader_type spatial;
render_mode cull_disabled;

// The original base color, tangent normals and packed roughness remain on the GLB.
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D veins : hint_normal, filter_linear_mipmap;
uniform sampler2D surface_map : hint_default_white, filter_linear_mipmap;
uniform sampler2D panel : source_color, hint_default_black, filter_linear_mipmap;
uniform int palette : hint_enum("Heartwood", "Petal", "Vine", "Ivory");
uniform float normal_strength = 1.0;
uniform float lantern = 0.0;

void fragment() {
	vec3 p = texture(pigment, UV).rgb;
	float luma = dot(p, vec3(0.24, 0.65, 0.11));
	float leaf = smoothstep(0.04, 0.18, p.g - p.b) * smoothstep(-0.18, 0.025, p.g - p.r);
	float ivory = smoothstep(0.46, 0.9, luma);
	vec3 tint;
	if (palette == 0) {
		tint = mix(vec3(0.76, 0.64, 0.56), vec3(0.57, 0.91, 0.76), leaf);
		tint = mix(tint, vec3(0.89, 0.81, 0.74), ivory * 0.75);
	} else if (palette == 1) {
		float petal = smoothstep(0.0, 0.11, p.b - p.g + 0.03);
		float mint = smoothstep(0.015, 0.12, p.g - p.r * 0.92) * smoothstep(0.012, 0.12, p.g - p.b);
		tint = mix(vec3(0.57, 0.69, 0.63), vec3(0.77, 0.60, 0.86), petal);
		tint = mix(tint, vec3(0.69, 0.86, 0.79), mint);
	} else if (palette == 2) {
		tint = mix(vec3(0.74, 0.66, 0.58), vec3(0.48, 0.72, 0.68), leaf);
		p = mix(p, vec3(luma), 0.21 * leaf);
		tint = mix(tint, vec3(0.76, 0.87, 0.80), ivory * 0.65);
	} else {
		float sky = smoothstep(0.005, 0.1, p.b - p.r) * smoothstep(0.0, 0.11, p.g - p.r);
		tint = mix(vec3(0.62, 0.56, 0.51), vec3(0.36, 0.86, 0.90), sky);
		tint = mix(tint, vec3(0.66, 0.76, 0.73), ivory * 0.44);
	}
	vec3 shadow = vec3(0.018, 0.021, 0.032) * (1.0 - smoothstep(0.02, 0.26, luma));
	ALBEDO = clamp(p * tint + shadow, vec3(0.0), vec3(1.0));
	NORMAL_MAP = texture(veins, UV).rgb;
	NORMAL_MAP_DEPTH = normal_strength * 0.65;
	SPECULAR = 0.24;
	ROUGHNESS = clamp(texture(surface_map, UV).g, 0.68, 1.0);
	METALLIC = 0.0;
	if (palette == 3) {
		EMISSION = texture(panel, UV).rgb * vec3(0.23, 0.67, 0.57) * lantern;
	}
}
