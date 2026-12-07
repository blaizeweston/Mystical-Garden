shader_type spatial;
// Glowing eyes for the gloomy style. Drawn as a transparent effect so they
// come after the fog pass and shine through it; bright enough for the
// post-process bloom to give them a halo. They pulse slowly, each unit a
// little out of step with the others.
render_mode unshaded, blend_mix, depth_draw_always, cull_back, shadows_disabled, fog_disabled;

group_uniforms eyes;
uniform vec4 eye_colour : source_color = vec4(0.82, 1.0, 0.42, 1.0);
// Brightness: above 1 the colour washes toward white at the centre.
uniform float eye_glow : hint_range(0.0, 4.0, 0.01) = 2.2;
// Slow pulse: 0 is steady.
uniform float pulse : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float pulse_speed : hint_range(0.0, 4.0, 0.01) = 0.7;
group_uniforms;

void fragment() {
	float phase = dot(NODE_POSITION_WORLD, vec3(1.7, 0.0, 2.3));
	float beat = 1.0 - pulse * (0.5 + 0.5 * sin(TIME * pulse_speed * 6.2832 + phase));
	// Hot centre facing the camera, coloured rim.
	float centre = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 glow = eye_colour.rgb * eye_glow * beat;
	ALBEDO = min(mix(glow, max(glow, vec3(1.0)), centre * clamp(eye_glow - 1.0, 0.0, 1.0)), vec3(1.0));
	ALPHA = 1.0;
}
