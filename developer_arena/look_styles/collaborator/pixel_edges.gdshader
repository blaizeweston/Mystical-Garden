shader_type spatial;
// Pixel-art edges for the Look Lab's scene pass, in the style of low-resolution
// 3D pixel art: objects in front of something farther away get a darker
// outline pixel, and convex creases get a lighter highlight pixel. It uses only
// the depth buffer (normals are rebuilt from depth), so it works in GL
// Compatibility. Runs at the pixel_size resolution, so every edge is one
// enlarged pixel wide. Drawn after solid objects and before spell effects.
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest, repeat_disable;

group_uniforms outlines;
uniform bool show_outlines = true;
// How much an outline pixel darkens toward the tint.
uniform float outline_darkness : hint_range(0.0, 1.0, 0.01) = 0.6;
// Gap in metres to something behind before an edge counts as an outline.
uniform float outline_gap : hint_range(0.02, 2.0, 0.01) = 0.18;
uniform vec4 outline_tint : source_color = vec4(0.16, 0.09, 0.22, 1.0);

group_uniforms highlights;
uniform bool show_highlights = true;
uniform float highlight_brightness : hint_range(0.0, 1.5, 0.01) = 0.45;
// How sharp a bend must be before it is highlighted (0 = any, 1 = right angle).
uniform float crease_sharpness : hint_range(0.01, 1.0, 0.01) = 0.12;
// Which way creases catch the light (view space: x right, y up, z toward you).
uniform vec3 highlight_side = vec3(1.0, 1.0, 1.0);
group_uniforms;

void vertex() {
	// Cover the screen regardless of where the camera is.
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

vec3 view_position(vec2 uv, mat4 inv_projection) {
	float depth = texture(depth_texture, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 position = inv_projection * vec4(ndc, 1.0);
	return position.xyz / position.w;
}

// Normal rebuilt from neighbouring depths, using the side that stays on the
// same surface so silhouettes do not smear it.
vec3 view_normal(vec2 uv, vec2 texel, mat4 inv_projection) {
	vec3 c = view_position(uv, inv_projection);
	vec3 r = view_position(uv + vec2(texel.x, 0.0), inv_projection) - c;
	vec3 l = c - view_position(uv - vec2(texel.x, 0.0), inv_projection);
	vec3 u = view_position(uv + vec2(0.0, texel.y), inv_projection) - c;
	vec3 d = c - view_position(uv - vec2(0.0, texel.y), inv_projection);
	vec3 n = normalize(cross(abs(r.z) < abs(l.z) ? r : l, abs(u.z) < abs(d.z) ? u : d));
	return n.z < 0.0 ? -n : n;
}

void fragment() {
	vec2 texel = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 center = view_position(uv, INV_PROJECTION_MATRIX);
	vec3 normal = view_normal(uv, texel, INV_PROJECTION_MATRIX);
	vec3 side = normalize(highlight_side);
	float outline = 0.0;
	float crease = 0.0;
	vec2 steps[4] = vec2[](vec2(texel.x, 0.0), vec2(-texel.x, 0.0), vec2(0.0, texel.y), vec2(0.0, -texel.y));
	for (int i = 0; i < 4; i++) {
		vec2 at = uv + steps[i];
		vec3 other = view_position(at, INV_PROJECTION_MATRIX);
		// Positive when the neighbour is farther from the camera.
		float behind = center.z - other.z;
		outline = max(outline, step(outline_gap, behind));
		vec3 other_normal = view_normal(at, texel, INV_PROJECTION_MATRIX);
		float bend = 1.0 - dot(normal, other_normal);
		float facing = dot(normal - other_normal, side);
		// Convex: the neighbour is not in front, and not a full outline gap behind.
		float convex = step(-0.01, behind) * (1.0 - step(outline_gap, behind));
		crease = max(crease, step(crease_sharpness, bend) * step(0.0, facing) * convex);
	}
	outline *= float(show_outlines);
	crease *= float(show_highlights) * (1.0 - outline);
	if (outline + crease < 0.5) {
		discard;
	}
	vec3 color = texture(screen_texture, uv).rgb;
	if (outline > 0.5) {
		color = mix(color, color * outline_tint.rgb, outline_darkness);
	} else {
		color = color * (1.0 + highlight_brightness);
	}
	ALBEDO = color;
	ALPHA = 1.0;
}
