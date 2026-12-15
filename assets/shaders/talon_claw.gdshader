shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Spectral claws are presentation only; damage and reach remain authoritative.
uniform vec4 violet_deep : source_color = vec4(0.58, 0.36, 0.90, 1.0);
uniform vec4 violet_rim : source_color = vec4(0.86, 0.67, 1.0, 1.0);
uniform vec4 spectral_core : source_color = vec4(0.96, 0.90, 1.0, 1.0);
uniform float extension : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.86;
uniform float effect_time = 0.0;
uniform vec3 fan_local = vec3(0.0);
uniform vec3 bend_local = vec3(0.0);
uniform bool cross_card = false;
uniform vec3 attack_origin = vec3(0.0);
uniform vec3 attack_forward = vec3(0.0, 0.0, 1.0);
uniform float attack_reach = 1.7;
uniform float attack_half_span = 0.65;
varying vec3 world_pos;

// A raised ridge and a downturned point. The longitudinal coordinate
// always advances, even when looking straight down at the sweep.
vec3 claw_path(float t) {
	// Zero lateral slope at the cuff. Curl only toward the far end.
	float hook = t * t * t * t * t;
	return vec3(0.0, t, 0.0) + fan_local * smoothstep(0.0, 1.0, t) - bend_local * hook;
}

void vertex() {
	float extent = max(extension, 0.0001);
	float t = UV.y;
	// Rotate the cross-section with the turning claw. The silhouette therefore
	// stays tapered through the hook instead of becoming a folded flat ribbon.
	mat3 model = mat3(MODEL_MATRIX);
	vec3 tangent = normalize(model * (claw_path(min(t + 0.002, 1.0)) - claw_path(max(t - 0.002, 0.0))));
	vec3 across = cross(tangent, vec3(0.0, 1.0, 0.0));
	if (length(across) < 0.001) { across = cross(tangent, vec3(0.0, 0.0, 1.0)); }
	across = normalize(across);
	vec3 height_axis = normalize(cross(across, tangent));
	float width = cross_card ? length(model[2]) : length(model[0]);
	vec3 cross_offset = (cross_card ? height_axis : across) * (UV.x - 0.5) * width * sqrt(extent);
	VERTEX = claw_path(t) * extent + inverse(model) * cross_offset;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = UV.y;
	if (extension < 0.001) { discard; }
	// The flowing energy can emerge from the moving wrist, but its outer
	// presentation must not extend beyond the sampled attack footprint.
	vec3 radial = vec3(world_pos.x - attack_origin.x, 0.0, world_pos.z - attack_origin.z);
	float radius = length(radial);
	if (radius > attack_reach + 0.002) { discard; }
	if (radius > attack_reach * 0.53 && dot(normalize(radial), attack_forward) < cos(attack_half_span)) { discard; }
	float center = 0.5;
	// Leave fine gaps between the three luminous ridges at the cuff.
	float half_width = mix(0.145, 0.32, smoothstep(0.0, 0.20, t));
	half_width *= (1.0 - 0.38 * smoothstep(0.28, 0.87, t));
	half_width *= 1.0 - smoothstep(0.76, 1.0, t);
	float dist = abs(UV.x - center) / max(half_width, 0.001);
	float body = 1.0 - smoothstep(0.85, 1.0, dist);
	float inner = 1.0 - smoothstep(0.0, 0.28, dist);
	float rim = smoothstep(0.63, 0.88, dist) * body;
	float flow = 0.94 + 0.06 * sin(t * 18.0 - effect_time * 7.0);
	float base = smoothstep(0.0, 0.04, t);
	float tip = 1.0 - smoothstep(0.975, 1.0, t);
	vec3 color = mix(violet_deep.rgb, violet_rim.rgb, rim * 0.75 + inner * 0.28);
	color = mix(color, spectral_core.rgb, inner * 0.78);
	ALBEDO = color * flow;
	ALPHA = (0.65 + inner * 0.25 + rim * 0.17) * body * base * tip * opacity;
}
