shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

#include "res://developer_arena/look_styles/owner/lab_depth.gdshaderinc"

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 slate_tone : source_color = vec4(0.42, 0.54, 0.66, 1.0);
uniform vec4 silver_air : source_color = vec4(0.65, 0.77, 0.81, 1.0);
uniform float slate_weight : hint_range(0.0, 1.0, 0.01) = 0.52;
uniform float veil_amount : hint_range(0.0, 0.8, 0.01) = 0.27;
uniform float veil_distance : hint_range(3.0, 32.0, 0.1) = 14.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(depth_buffer, SCREEN_UV).r;
	if (depth <= 0.000001) {
		discard;
	}
	vec3 source = texture(frame_buffer, SCREEN_UV).rgb;
	float depth_distance = -lab_view_point(SCREEN_UV, depth, INV_PROJECTION_MATRIX).z;
	float value = dot(source, vec3(0.2126, 0.7152, 0.0722));
	float stone = 1.0 - smoothstep(0.20, 0.77, value);
	float veil = smoothstep(veil_distance, veil_distance + 18.0, depth_distance) * veil_amount;
	vec3 mineral = slate_tone.rgb * (0.14 + value * 1.45);
	ALBEDO = mix(mix(source, mineral, stone * slate_weight), silver_air.rgb, veil);
}
