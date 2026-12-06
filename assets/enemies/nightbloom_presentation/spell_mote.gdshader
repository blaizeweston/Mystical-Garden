shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * 0.36;
	ALPHA = COLOR.a;
}
