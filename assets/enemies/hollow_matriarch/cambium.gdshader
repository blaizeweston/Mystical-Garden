shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Pigment and tissue masks travel with the skin. Only the exposed cambium
// and the cold seeds inside the hollow brighten during a cast.
uniform float charge : hint_range(0,1) = 0.0;
uniform float fractures : hint_range(0,1) = 0.0;
uniform float hit : hint_range(0,1) = 0.0;

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float fibre = sin(43.0 * UV.y + 9.0 * COLOR.g);
	float pearl = step(0.62, UV.x);
	float vein = step(0.12, UV.x) - pearl;
	float exposed = step(0.37, UV.x) + vein * fractures;
	vec3 frost = vec3(0.32, 0.78, 1.0);
	vec3 pigment = COLOR.rgb * (0.96 + 0.04 * fibre);
	vec3 timber = OUTPUT_IS_SRGB ? pow(pigment,vec3(0.5)) : pigment;
	ALBEDO = mix(timber * vec3(0.81, 0.80, 0.84),vec3(0.96,0.87,0.72),hit*0.42);
	ROUGHNESS = 0.81 - 0.47 * pearl;
	EMISSION = frost * (0.08 * vein * fractures + 0.22 * pearl + 0.38 * step(0.87, UV.x) + 0.32 * charge * exposed);
}
