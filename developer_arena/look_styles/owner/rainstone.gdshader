shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "res://developer_arena/look_styles/owner/lab_material.gdshaderinc"

uniform vec4 rain_tint : source_color = vec4(0.57, 0.72, 0.69, 1.0);
uniform float dampness : hint_range(0.0, 1.0, 0.01) = 0.61;
uniform float sheen_amount : hint_range(0.0, 1.0, 0.01) = 0.43;
uniform float ripple_amount : hint_range(0.0, 1.0, 0.01) = 0.27;
uniform float ripple_speed : hint_range(0.0, 3.0, 0.01) = 1.12;

varying vec3 surface_world;

void vertex() {
	surface_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 source = lab_albedo(UV, COLOR);
	if (source.a < material_alpha_scissor) {
		discard;
	}
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float upward = smoothstep(0.51, 0.94, world_normal.y);
	vec2 p = surface_world.xz;
	float low_spots = sin(p.x * 0.86 + sin(p.y * 0.4) * 1.48) * cos(p.y * 0.68 - p.x * 0.32);
	float patches = smoothstep(0.03, 0.69, low_spots);
	float wet = dampness * (0.22 + upward * (0.19 + 0.59 * patches));
	float distance_to_drop = length(fract(p * 0.73 + vec2(0.19, 0.37)) - 0.5);
	float ripple = sin(distance_to_drop * 70.0 - TIME * ripple_speed * 5.0)
		* (1.0 - smoothstep(0.13, 0.41, distance_to_drop)) * ripple_amount;
	float eye_angle = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float silver = pow(eye_angle, 1.85) * wet * sheen_amount;
	float pooled_reflection = upward * patches * wet * sheen_amount;
	float value = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 damp_base = mix(source.rgb * 0.67, rain_tint.rgb * value, 0.36);
	ALBEDO = mix(source.rgb, damp_base, wet) + rain_tint.rgb * silver * 0.20;
	ROUGHNESS = mix(0.94, 0.32, wet) + ripple * wet * upward * 0.14;
	SPECULAR = mix(0.19, 0.74, wet);
	float reflected_sky = (0.12 + ripple * 0.15) * silver
		+ (0.10 + eye_angle * 0.29 + ripple * 0.24) * pooled_reflection;
	EMISSION = material_emission + rain_tint.rgb * reflected_sky;
}
