shader_type spatial;
// Ground fog for the gloomy style's scene pass. Each pixel's world position
// is rebuilt from the depth buffer, so the fog lies in a layer over the ground
// (thick at the bottom, thinning with height) and thickens with distance from
// the camera, with slowly drifting wisps. Drawn after solid objects and before
// transparent effects: spells and the style's eyes glow through it.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;

group_uniforms ground_fog;
uniform bool ground_fog = true;
uniform vec4 fog_colour : source_color = vec4(0.25, 0.3, 0.31, 1.0);
// Height of the fog layer in metres, and how thick it is at the ground.
uniform float fog_height : hint_range(0.1, 6.0, 0.05) = 1.1;
uniform float fog_density : hint_range(0.0, 1.0, 0.01) = 0.6;
// Extra fog with distance from the camera, beyond fog_start metres.
uniform float distance_fog : hint_range(0.0, 0.3, 0.002) = 0.035;
uniform float fog_start : hint_range(0.0, 40.0, 0.1) = 14.0;

group_uniforms wisps;
// Patchy fog: 0 is an even layer.
uniform float wisp_strength : hint_range(0.0, 1.0, 0.01) = 0.55;
// Size of the patches in metres.
uniform float wisp_size : hint_range(0.5, 20.0, 0.1) = 4.0;
// Drift speed in metres per second, along x and z.
uniform vec2 wind = vec2(0.35, 0.12);
group_uniforms;

void vertex() {
	// Cover the screen regardless of where the camera is.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float depth = texture(depth_texture, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	vec3 world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	vec3 colour = texture(screen_texture, uv).rgb;
	if (ground_fog) {
		vec2 drift = world.xz / wisp_size - wind * TIME / wisp_size;
		float wisps = value_noise(drift) * 0.6 + value_noise(drift * 2.3 + 17.0) * 0.4;
		float layer = 1.0 - smoothstep(0.0, fog_height * mix(1.0, 0.5 + wisps, wisp_strength), world.y);
		float amount = layer * fog_density * mix(1.0, 0.35 + wisps * 1.1, wisp_strength);
		amount += max(-view.z - fog_start, 0.0) * distance_fog;
		colour = mix(colour, fog_colour.rgb, clamp(amount, 0.0, 0.95));
	}
	ALBEDO = colour;
}
