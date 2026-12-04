shader_type spatial;
render_mode cull_disabled;
// Basin-local water. The polygon is the real water boundary; no vertex
// displacement or decorative targetable water outside that boundary.
varying vec2 world_xz;
void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
	vec2 p = world_xz;
	float swell = sin(p.x * 1.8 + p.y * 2.3 - TIME * 1.20);
	float ripple = sin(p.x * 2.3 - p.y * 7.3 + TIME * 1.9 + swell * 1.4);
	float cross_wave = sin(p.y * 2.4 + p.x * 1.5 - TIME * 1.1);
	float gleam = smoothstep(.66,.98,ripple) * (.55+.32*cross_wave);
	ALBEDO = mix(vec3(.025,.075,.085),vec3(.12,.24,.25), .32 + swell*.11 + gleam*.18);
	ROUGHNESS = .37;
	SPECULAR = .55;
	NORMAL_MAP = vec3(.5 + swell*.025, .5 + ripple*.035, 1.0);
}
