shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Visual-only spectral wake; the mesh is generated using the existing attack
// outline. UV.x is the angular fraction and UV.y is the radial fraction.
uniform vec4 body_tint : source_color = vec4(0.66, 0.42, 0.98, 1.0);
uniform vec4 rim_tint : source_color = vec4(0.91, 0.75, 1.0, 1.0);
uniform float sweep_progress : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 0.0;
uniform float direction_sign = 1.0;

void fragment() {
	float u = direction_sign > 0.0 ? UV.x : 1.0 - UV.x;
	float r = UV.y;
	if (sweep_progress < 0.001 || fade < 0.001) { discard; }
	float reveal = 1.0 - smoothstep(sweep_progress + 0.001, sweep_progress + 0.035, u);
	float lead = exp(-pow((u - sweep_progress) * 16.0, 2.0));
	float tail = smoothstep(0.0, 0.13, u + 0.018) * mix(0.36, 1.0, smoothstep(0.0, 0.65, u + (1.0 - sweep_progress)));
	float near_fade = smoothstep(0.12, 0.32, r);
	float outer_fade = 1.0 - smoothstep(0.975, 1.0, r);
	// Three distinct curved growth traces fill the path without making it opaque.
	float band_a = exp(-pow((r - 0.77) * 46.0, 2.0));
	float band_b = exp(-pow((r - 0.87) * 46.0, 2.0));
	float band_c = exp(-pow((r - 0.97) * 48.0, 2.0));
	float bands = max(band_a, max(band_b, band_c));
	float mist = 0.028 + 0.38 * bands + 0.035 * lead;
	ALBEDO = mix(body_tint.rgb, rim_tint.rgb, clamp(bands * 0.62 + lead * 0.45, 0.0, 1.0));
	ALPHA = mist * near_fade * outer_fade * reveal * tail * fade;
}
