shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

// A soft, tapered, camera-independent glowing mote. Per-instance color
// also supplies matte ash; no external particle asset is required.
void fragment(){
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * .38;
	ALPHA = COLOR.a;
}
