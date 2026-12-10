shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, cull_disabled, depth_test_disabled, depth_draw_never;

#include "res://developer_arena/look_styles/owner/lab_depth.gdshaderinc"

uniform sampler2D depth_buffer : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 golden_seed : source_color = vec4(1.0, 0.82, 0.43, 1.0);
uniform float seed_light : hint_range(0.0, 1.0, 0.01) = 0.73;
uniform float seed_size : hint_range(0.01, 0.13, 0.005) = 0.043;
uniform float cell_width : hint_range(0.7, 3.0, 0.05) = 1.45;
uniform float drift_speed : hint_range(0.0, 0.8, 0.01) = 0.19;

float scatter(vec2 cell) {
	return fract(sin(dot(cell, vec2(133.31, 47.17))) * 37197.719);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = max(texture(depth_buffer, SCREEN_UV).r, 0.000001);
	vec3 view_end = lab_view_point(SCREEN_UV, depth, INV_PROJECTION_MATRIX);
	vec3 eye_line = (INV_VIEW_MATRIX * vec4(view_end.xy, 0.0, 1.0)).xyz;
	vec3 ray = -INV_VIEW_MATRIX[2].xyz;
	float seeds = 0.0;
	if (abs(ray.y) > 0.001) {
		for (int i = 0; i < 3; i++) {
			float layer = float(i);
			float height = 0.85 + layer * 0.93;
			float travel = (height - eye_line.y) / ray.y;
			vec2 drift = vec2(0.69 + layer * 0.14, -0.27 + layer * 0.08) * TIME * drift_speed;
			vec2 field = ((eye_line + ray * travel).xz + drift) / cell_width + layer * vec2(2.63, 0.77);
			vec2 cell = floor(field);
			float life = scatter(cell + vec2(19.0, 5.0));
			vec2 centre = vec2(0.20) + 0.60 * vec2(scatter(cell), scatter(cell + vec2(7.0, 11.0)));
			vec2 offset = (fract(field) - centre) * vec2(1.0, 1.55);
			float speck = 1.0 - smoothstep(seed_size * 0.18, seed_size, length(offset));
			float twinkle = 0.67 + 0.33 * sin(TIME * 1.1 + life * 19.0);
			float visible = step(0.0, travel) * step(travel + 0.05, -view_end.z);
			seeds += speck * visible * step(0.58, life) * twinkle;
		}
	}
	ALBEDO = golden_seed.rgb;
	ALPHA = clamp(seeds * seed_light, 0.0, 1.0);
}
