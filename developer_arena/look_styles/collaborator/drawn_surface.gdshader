shader_type spatial;
// Ink-and-wash illustration for the Look Lab's surface pass. Each surface is
// a flat watercolour wash (its colour lightened toward the paper, with
// pigment granulation and darker pigment pooled at the edges), and tone is
// drawn with hand-made strokes instead of a smooth falloff: shade gets
// hatching, deep shade and the dark side of cast shadows get cross-hatching.
// Strokes are laid out on the screen, like pen lines on a page, wobble, break
// into separate strokes and thicken as the tone darkens.
// Best under Sketchbook light (one sun, no fill): every light adds its own wash.
render_mode cull_disabled;

// Filled by the lab from each original material (hidden in the panel).
uniform vec4 material_albedo : source_color = vec4(1.0);
uniform sampler2D material_texture : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec3 material_uv_scale = vec3(1.0);
uniform vec3 material_uv_offset = vec3(0.0);
uniform float material_alpha_scissor = 0.0;
uniform bool material_vertex_colour = false;
uniform vec3 material_emission = vec3(0.0);

group_uniforms wash;
uniform vec4 paper_colour : source_color = vec4(0.96, 0.93, 0.85, 1.0);
// How far each colour is lightened toward the paper (0 = full colour).
uniform float wash_lightness : hint_range(0.0, 1.0, 0.01) = 0.36;
// How much texture detail survives: 0 paints each surface as one flat wash of
// its average colour, 1 keeps the full texture.
uniform float texture_detail : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.1;
// Grainy pigment settling in the paper.
uniform float granulation : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform float granulation_scale : hint_range(1.0, 40.0, 0.5) = 9.0;
// Darker pigment pooled where a surface turns away (watercolour edges).
uniform float edge_pooling : hint_range(0.0, 1.0, 0.01) = 0.35;

group_uniforms tone;
// Brightness of the lit wash.
uniform float light_strength : hint_range(0.0, 2.0, 0.01) = 0.95;
// Wash brightness in shade: the hatching, not darkness, carries the shade.
uniform float shade_value : hint_range(0.0, 1.0, 0.01) = 0.84;
// Tone of a cast shadow (0 = as dark as the unlit side).
uniform float shadow_tone : hint_range(0.0, 1.0, 0.01) = 0.4;
// Moves the light/shade edge: positive lights more of each surface.
uniform float light_offset : hint_range(-0.5, 0.5, 0.01) = 0.0;
// How much of the lighting style's ambient light reaches surfaces.
uniform float scene_ambient : hint_range(0.0, 1.0, 0.01) = 0.12;

group_uniforms hatching;
uniform bool hatching = true;
// Tone below which hatching starts, and below which it is crossed.
uniform float hatch_threshold : hint_range(0.0, 1.0, 0.01) = 0.56;
uniform float cross_threshold : hint_range(0.0, 1.0, 0.01) = 0.3;
// Distance between strokes and their widest width, in screen pixels.
uniform float hatch_spacing : hint_range(2.0, 16.0, 0.1) = 5.0;
uniform float hatch_width : hint_range(0.5, 6.0, 0.05) = 1.8;
uniform float hatch_angle : hint_range(-90.0, 90.0, 1.0) = 38.0;
uniform float cross_angle : hint_range(-90.0, 90.0, 1.0) = -42.0;
// Hand wobble, in pixels, and the share of gaps between strokes.
uniform float stroke_wobble : hint_range(0.0, 4.0, 0.05) = 0.9;
uniform float stroke_length : hint_range(4.0, 120.0, 1.0) = 34.0;
uniform float stroke_gaps : hint_range(0.0, 0.8, 0.01) = 0.18;
// How dark a stroke is (it darkens the wash, keeping a hint of its colour).
uniform float ink_strength : hint_range(0.0, 1.0, 0.01) = 0.82;
// Redraws the wobble this many times a second (0 = still).
uniform float boil_fps : hint_range(0.0, 24.0, 1.0) = 0.0;
group_uniforms;

varying vec3 world_position;

void vertex() {
	UV = UV * material_uv_scale.xy + material_uv_offset.xy;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	vec4 detail = texture(material_texture, UV);
	// The smallest mip level is the texture's average colour.
	vec3 average = textureLod(material_texture, UV, 12.0).rgb;
	vec4 base = material_albedo * vec4(mix(average, detail.rgb, texture_detail), detail.a);
	if (material_vertex_colour) {
		base *= COLOR;
	}
	if (material_alpha_scissor > 0.0 && base.a < material_alpha_scissor) {
		discard;
	}
	float grey = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	vec3 colour = clamp(mix(vec3(grey), base.rgb, saturation), 0.0, 1.0);
	colour = mix(colour, paper_colour.rgb, wash_lightness);
	// Granulation is fixed to the surface, so it moves with the units.
	vec2 grain_at = world_position.xz + world_position.y * vec2(0.7, -0.4);
	float grain = value_noise(grain_at * granulation_scale) * 0.6 + value_noise(grain_at * granulation_scale * 3.1) * 0.4;
	colour *= 1.0 - granulation * 0.35 * (grain - 0.3);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	colour *= 1.0 - edge_pooling * 0.45 * smoothstep(0.55, 0.05, facing);
	ALBEDO = clamp(colour, 0.0, 1.0);
	// AO here scales only ambient light.
	AO = scene_ambient;
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = material_emission;
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

// Coverage (0-1) of one layer of wobbly, broken hatching strokes at a screen
// position, each stroke drawn `width` pixels wide.
float strokes(vec2 pixel, float angle_degrees, float width, float seed) {
	float angle = radians(angle_degrees);
	vec2 along_dir = vec2(cos(angle), sin(angle));
	float along = dot(pixel, along_dir);
	float across = dot(pixel, vec2(-along_dir.y, along_dir.x));
	float row = floor(across / hatch_spacing + 0.5);
	across += (sin(along * 0.061 + row * 1.7 + seed) + 0.6 * sin(along * 0.023 + row * 0.9 + seed * 2.3)) * stroke_wobble;
	row = floor(across / hatch_spacing + 0.5);
	float distance_to_line = abs(across - row * hatch_spacing);
	float line = 1.0 - smoothstep(width * 0.5 - 0.5, width * 0.5 + 0.5, distance_to_line);
	// Separate strokes: each row is cut into pieces, some left out.
	float shifted = along + hash(vec2(row, seed)) * stroke_length;
	float piece = floor(shifted / stroke_length);
	float keep = step(stroke_gaps, hash(vec2(row * 3.1 + seed, piece)));
	// Strokes taper at both ends.
	float t = fract(shifted / stroke_length);
	float taper = smoothstep(0.0, 0.12, t) * smoothstep(1.0, 0.82, t);
	return line * keep * mix(0.55, 1.0, taper);
}

void light() {
	float n_dot_l = dot(NORMAL, LIGHT);
	float shadow = smoothstep(0.45, 0.55, ATTENUATION);
	// Half-Lambert tone: 1 facing the light, 0.5 at the edge, 0 facing away.
	float tone = clamp(n_dot_l * 0.5 + 0.5 + light_offset, 0.0, 1.0) * mix(shadow_tone, 1.0, shadow);
	float wash = mix(shade_value, 1.0, smoothstep(hatch_threshold - 0.03, hatch_threshold + 0.03, tone));
	float ink = 0.0;
	if (hatching) {
		float seed = boil_fps > 0.0 ? floor(TIME * boil_fps) * 3.7 : 0.0;
		float first = clamp((hatch_threshold - tone) / max(hatch_threshold, 0.001) * 1.6, 0.0, 1.0);
		if (first > 0.0) {
			ink = strokes(FRAGCOORD.xy, hatch_angle, hatch_width * mix(0.45, 1.0, first), seed);
		}
		float second = clamp((cross_threshold - tone) / max(cross_threshold, 0.001) * 1.6, 0.0, 1.0);
		if (second > 0.0) {
			ink = max(ink, strokes(FRAGCOORD.xy, cross_angle, hatch_width * mix(0.45, 1.0, second), seed + 11.0));
		}
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * light_strength * wash * (1.0 - ink * ink_strength);
}
