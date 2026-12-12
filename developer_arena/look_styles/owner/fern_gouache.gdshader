shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame_buffer : hint_screen_texture, repeat_disable, filter_linear;
uniform float brush_width : hint_range(0.5, 3.0, 0.01) = 1.38;
uniform float paint_mix : hint_range(0.0, 1.0, 0.01) = 0.77;
uniform float fern_pigment : hint_range(0.0, 1.0, 0.01) = 0.76;
uniform float shadow_wash : hint_range(0.0, 1.0, 0.01) = 0.68;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// Prefer the quiet side of each edge. The centre participates in every stroke
// so fine isolated stems survive even when all four neighbours differ.
vec4 stroke(vec3 c, vec3 a, vec3 b, vec3 corner) {
	vec3 pigment = 0.40 * c + 0.20 * (a + b + corner);
	vec3 delta = pigment - c;
	float variation = dot(delta, delta) + 0.15 * dot(a - b, a - b);
	float weight = 1.0 / (1.0 + 84.0 * variation);
	return vec4(pigment * weight, weight);
}

void fragment() {
	vec2 p = SCREEN_UV;
	vec2 x = vec2(SCREEN_PIXEL_SIZE.x * brush_width, 0.0);
	vec2 y = vec2(0.0, SCREEN_PIXEL_SIZE.y * brush_width);
	vec3 c = texture(frame_buffer, p).rgb;
	vec3 l = texture(frame_buffer, p - x).rgb;
	vec3 r = texture(frame_buffer, p + x).rgb;
	vec3 t = texture(frame_buffer, p - y).rgb;
	vec3 b = texture(frame_buffer, p + y).rgb;
	vec4 swatch = stroke(c, l, t, texture(frame_buffer, p - x - y).rgb)
		+ stroke(c, r, t, texture(frame_buffer, p + x - y).rgb)
		+ stroke(c, r, b, texture(frame_buffer, p + x + y).rgb)
		+ stroke(c, l, b, texture(frame_buffer, p - x + y).rgb);
	float light = dot(c, LUMA);
	vec3 paint = mix(c, swatch.rgb / max(0.0001, swatch.a), paint_mix * min(1.0, swatch.a));
	float moss = smoothstep(0.025, 0.19, paint.g - paint.b) * (1.0 - smoothstep(0.0, 0.14, paint.r - paint.g));
	paint += vec3(-0.071, 0.010, 0.103) * moss * fern_pigment;
	vec3 shade = vec3(0.101, 0.125, 0.110) * shadow_wash * (1.0 - smoothstep(0.10, 0.53, light));
	vec3 sun = vec3(0.067, 0.037, 0.009) * smoothstep(0.16, 0.52, light);
	paint = paint * vec3(1.02, 1.0, 0.97) + shade + sun;
	// Keep the fog floor and small peak lights intact.
	float range_mask = smoothstep(0.04, 0.245, light) * (1.0 - smoothstep(0.65, 0.95, light));
	COLOR = vec4(mix(c, paint, range_mask), 1.0);
}
