shader_type spatial;
// Brush-and-ink outlines for the drawn artwork style: an inverted hull (each
// unit and prop drawn again inside out and pushed outward by screen pixels)
// whose width swells and thins along the shape like a brush stroke, sits a
// little off the shape like a quick sketch, and can "boil" (be redrawn a few
// times a second, as in hand-drawn animation).
render_mode unshaded, cull_front, shadows_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;

group_uniforms ink_line;
uniform bool show_outline = true;
// Average line width in screen pixels.
uniform float line_width : hint_range(0.0, 8.0, 0.1) = 2.5;
// How much the width swells and thins along the shape (0 = even line).
uniform float width_variation : hint_range(0.0, 1.0, 0.01) = 0.65;
// Size of the swells: higher gives more, shorter swells.
uniform float variation_scale : hint_range(0.5, 20.0, 0.1) = 4.0;
// How far the whole line sits off the shape, in pixels (a sketchy misprint).
uniform float line_offset : hint_range(0.0, 4.0, 0.05) = 0.7;
// Redraws the line this many times a second (0 = still).
uniform float boil_fps : hint_range(0.0, 24.0, 1.0) = 6.0;
uniform vec4 ink_colour : source_color = vec4(0.09, 0.07, 0.08, 1.0);
// 0 uses the ink colour; 1 uses a darkened version of the surface colour.
uniform float surface_tint : hint_range(0.0, 1.0, 0.01) = 0.15;
group_uniforms;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), u.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), u.x), u.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), u.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), u.x), u.y);
	return mix(a, b, u.z);
}

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
	float frame = boil_fps > 0.0 ? floor(TIME * boil_fps) : 0.0;
	// Swells follow the model, so they travel with the unit; boiling reshuffles them.
	float swell = value_noise(VERTEX * variation_scale + vec3(frame * 7.13, frame * 3.7, 0.0));
	float width = show_outline ? line_width * clamp(1.0 + width_variation * (swell * 2.0 - 1.0) * 1.2, 0.05, 3.0) : 0.0;
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 direction = (PROJECTION_MATRIX * vec4(view_normal, 0.0)).xy;
	direction /= max(length(direction), 0.0001);
	vec2 misprint = (vec2(hash(vec3(frame, 1.0, 0.0)), hash(vec3(frame, 2.0, 0.0))) * 2.0 - 1.0) * line_offset;
	if (frame == 0.0) {
		misprint = vec2(0.7, -0.5) * line_offset;
	}
	clip.xy += (direction * width + misprint) * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	vec4 base = material_albedo * texture(material_texture, UV);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	if (!show_outline || (material_alpha_scissor > 0.0 && base.a < material_alpha_scissor)) {
		discard;
	}
	ALBEDO = mix(ink_colour.rgb, base.rgb * 0.3, surface_tint);
}
