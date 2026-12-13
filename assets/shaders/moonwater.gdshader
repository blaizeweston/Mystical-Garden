shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform float night_wash : hint_range(0.0, 1.0, 0.01) = 0.81;
uniform float shadow_depth : hint_range(0.0, 1.0, 0.01) = 0.57;
uniform float halo_radius : hint_range(1.0, 6.0, 0.1) = 3.4;
uniform float glow_amount : hint_range(0.0, 1.0, 0.01) = 0.62;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 light_pool(vec2 p) {
	vec3 s = texture(frame_buffer, p).rgb;
	return s * smoothstep(0.57, 0.93, max(s.r, max(s.g, s.b)));
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec3 c = texture(frame_buffer, p).rgb;
	vec2 d = SCREEN_PIXEL_SIZE * halo_radius;
	vec2 x = vec2(0.50 * d.x, 0.0);
	vec2 y = vec2(0.0, 0.50 * d.y);
	vec2 cross_d = vec2(d.x, -d.y);
	vec3 glow = (light_pool(p + x) + light_pool(p - x) + light_pool(p + y) + light_pool(p - y)) * 0.18;
	glow += (light_pool(p + d) + light_pool(p - d) + light_pool(p + cross_d) + light_pool(p - cross_d)) * 0.07;
	float light = dot(c, LUMA);
	float jewel = smoothstep(0.52, 0.91, max(c.r, max(c.g, c.b)));
	vec3 water = mix(vec3(0.11, 0.145, 0.245), vec3(0.255, 0.57, 0.82), smoothstep(0.08, 0.68, light));
	vec3 night = mix(c, water, night_wash * (0.72 - 0.55 * jewel));
	night *= 1.0 - shadow_depth * 0.32 * (1.0 - smoothstep(0.14, 0.68, light));
	night += glow * glow_amount * (1.0 - night);
	float range_mask = smoothstep(0.04, 0.19, light) * (1.0 - smoothstep(0.66, 0.95, light));
	COLOR = vec4(mix(c, night, range_mask), 1.0);
}
