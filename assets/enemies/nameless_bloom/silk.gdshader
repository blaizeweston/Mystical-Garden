shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// UV2.x marks the petal families. Stems and woody roots stay dark.
uniform float charge = 0.0;
uniform float restored = 0.0;

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float petal = step(0.49, UV2.x);
	float edge = smoothstep(0.34, 0.5, abs(UV.x - 0.5));
	float veins = pow(abs(cos(21.0 * UV.x + sin(3.14 * UV.y))), 14.0);
	vec3 ink = COLOR.rgb * (1.0 - 0.13 * veins * petal);
	vec3 light = mix(vec3(0.66,0.31,0.93), vec3(0.21,0.98,0.72), restored);
	ink = mix(ink, light, restored * petal * (edge * 0.6 + step(0.8, UV2.x)*0.26));
	vec3 silk = mix(vec3(0.69, 0.62, 0.72), vec3(0.67, 0.48, 0.76), step(0.8,UV2.x));
	ALBEDO = (OUTPUT_IS_SRGB ? pow(ink,vec3(0.53)) : ink) * mix(vec3(0.85),silk,petal);
	ROUGHNESS = 0.77 - petal * 0.34;
	EMISSION = light * petal * (0.03 + (0.10 * restored + 0.19 * charge) * (edge + 0.55 * veins));
}
