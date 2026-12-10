shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

#include "res://developer_arena/look_styles/owner/lab_depth.gdshaderinc"

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 blackberry_mist : source_color = vec4(0.46, 0.26, 0.47, 1.0);
uniform vec4 briar_shadow : source_color = vec4(0.30, 0.21, 0.31, 1.0);
uniform float ground_height : hint_range(0.3, 4.0, 0.05) = 1.6;
uniform float mist_density : hint_range(0.0, 0.8, 0.01) = 0.49;
uniform float drift_speed : hint_range(0.0, 0.7, 0.01) = 0.15;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_buffer, SCREEN_UV).r;
	if (depth <= 0.000001) {
		discard;
	}
	vec3 source = texture(frame_buffer, SCREEN_UV).rgb;
	vec3 view_point = lab_view_point(SCREEN_UV, depth, INV_PROJECTION_MATRIX);
	vec3 world = (INV_VIEW_MATRIX * vec4(view_point, 1.0)).xyz;
	float wind = TIME * drift_speed;
	float ribbon = sin(dot(world.xz, vec2(0.36, 0.73)) - wind)
		+ sin(dot(world.xz, vec2(-1.24, 0.40)) + wind * 0.71) * 0.57;
	float bank = smoothstep(-1.1, 1.35, ribbon);
	float floor_weight = 1.0 - smoothstep(0.0, ground_height * (0.74 + 0.49 * bank), world.y);
	float distance_weight = mix(0.54, 1.0, smoothstep(8.0, 30.0, -view_point.z));
	float value = dot(source, vec3(0.2126, 0.7152, 0.0722));
	vec3 dark = mix(source, briar_shadow.rgb * (0.16 + value * 1.22), (1.0 - smoothstep(0.12, 0.70, value)) * 0.51);
	ALBEDO = mix(dark, blackberry_mist.rgb, floor_weight * distance_weight * mix(0.46, 1.0, bank) * mist_density);
}
