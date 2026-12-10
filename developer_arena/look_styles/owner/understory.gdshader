shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

#include "res://developer_arena/look_styles/owner/lab_depth.gdshaderinc"

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 canopy_cool : source_color = vec4(0.38, 0.55, 0.43, 1.0);
uniform vec4 sunfleck : source_color = vec4(1.0, 0.87, 0.61, 1.0);
uniform float canopy_coverage : hint_range(0.0, 1.0, 0.01) = 0.52;
uniform float shade_amount : hint_range(0.0, 0.9, 0.01) = 0.50;
uniform float branch_spacing : hint_range(0.4, 3.0, 0.05) = 1.02;
uniform float sway_speed : hint_range(0.0, 0.8, 0.01) = 0.24;

float canopy_cell(vec2 cell) {
	vec3 key = fract(vec3(cell.xyx) * vec3(0.1079, 0.1283, 0.1137));
	key += dot(key, key.yzx + 19.19);
	return fract((key.x + key.y) * key.z);
}

float canopy_field(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float low = mix(canopy_cell(cell), canopy_cell(cell + vec2(1.0, 0.0)), blend.x);
	float high = mix(canopy_cell(cell + vec2(0.0, 1.0)), canopy_cell(cell + vec2(1.0, 1.0)), blend.x);
	return mix(low, high, blend.y);
}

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
	vec2 projected = (world.xz + vec2(0.83, -0.48) * world.y) / branch_spacing;
	float sway = TIME * sway_speed;
	projected += vec2(sin(sway + projected.y * 0.16), cos(sway * 0.77 + projected.x * 0.12)) * 0.22;
	vec2 branch = mat2(vec2(0.82, -0.57), vec2(0.57, 0.82)) * projected;
	float clusters = canopy_field(projected * 0.74) * 0.67
		+ canopy_field(branch * 1.9 + vec2(4.7, 12.0)) * 0.33;
	float open = smoothstep(canopy_coverage - 0.095, canopy_coverage + 0.11, clusters);
	float height = 1.0 - smoothstep(1.8, 4.4, world.y);
	float shade = (1.0 - open) * height * shade_amount;
	float fleck_weight = open * height * shade_amount * 0.63;
	vec3 leaf_shadow = source * (vec3(0.42) + canopy_cool.rgb * 0.79);
	vec3 fleck = source + (vec3(1.0) - source) * source * sunfleck.rgb * fleck_weight;
	ALBEDO = mix(fleck, leaf_shadow, shade);
}
