shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.65, 0.30, 1.0, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float radius = length((UV - vec2(0.5)) * 2.0);
	float broad = pow(max(0.0, 1.0 - radius), 2.9);
	float inner = pow(max(0.0, 1.0 - radius), 8.0);
	ALBEDO = tint.rgb;
	EMISSION = tint.rgb * 0.85;
	ALPHA = (0.5 * broad + 0.35 * inner) * strength * tint.a;
}
