shader_type spatial;
render_mode cull_back;

uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D surface_pack : hint_default_white, filter_linear_mipmap;
uniform vec3 biome_mix = vec3(1.0, 0.0, 0.0);
uniform bool returning_root = false;
uniform float available = 1.0;
uniform float deposit_pulse = 0.0;

void fragment() {
	vec3 base = texture(pigment, UV).rgb;
	// Local bark and moss respond to the biome; pale seed chambers retain
	// their natural interior color. The root remains recognizably Heartwood.
	vec3 local_tint = vec3(1.0, 0.97, 0.90) * biome_mix.x
		+ vec3(0.82, 0.99, 0.88) * biome_mix.y
		+ vec3(0.87, 0.90, 1.02) * biome_mix.z;
	float pale = smoothstep(0.32, 0.74, base.r) * smoothstep(0.18, 0.48, base.g);
	ALBEDO = base * mix(local_tint, vec3(1.0), returning_root ? 0.65 : pale * 0.9);
	NORMAL_MAP = texture(normal_map, UV).rgb;
	vec3 packed = texture(surface_pack, UV).rgb;
	ROUGHNESS = packed.g;
	METALLIC = packed.b;
	if (returning_root) {
		// The imported fissure is already painted orange-red; emissive
		// accent follows that actual pigmentation, not the exterior bark.
		float fissure = smoothstep(0.18, 0.55, base.r - base.g)
			* smoothstep(0.20, 0.67, base.r)
			* smoothstep(0.08, 0.23, base.g - base.b);
		// Dark chestnut bark like the Heart's woody exterior. Tone down
		// the painted seam as well as emission when the allowance is spent.
		ALBEDO *= mix(vec3(0.72, 0.60, 0.53), vec3(mix(0.55, 1.0, available)), fissure);
		EMISSION = vec3(1.0, 0.24, 0.055) * fissure
			* (mix(0.07, 0.42, available) + deposit_pulse * 0.85);
	}
}
