shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void fragment() {
	float soft_edge = pow(sin(clamp(UV.x, 0.0, 1.0) * PI), 1.45);
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.65;
	ALPHA = COLOR.a * soft_edge;
}
