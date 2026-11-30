shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

// Spectral claws are presentation only; damage and reach remain authoritative.
uniform vec4 violet_deep : source_color = vec4(0.58, 0.36, 0.90, 1.0);
uniform vec4 violet_rim : source_color = vec4(0.86, 0.67, 1.0, 1.0);
uniform vec4 spectral_core : source_color = vec4(0.96, 0.90, 1.0, 1.0);
uniform float extension : hint_range(0.0, 1.0) = 1.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.86;
uniform float effect_time = 0.0;
uniform vec3 bend_local = vec3(0.0);
uniform bool cross_card = false;
uniform vec3 attack_origin = vec3(0.0);
uniform vec3 attack_forward = vec3(0.0, 0.0, 1.0);
uniform float attack_reach = 1.7;
uniform float attack_half_span = 0.65;
varying vec3 world_pos;

// The shaft reaches the beginning of a real terminal hook. Its farthest
// point is exactly the original extent, then its pointed end turns back.
vec3 claw_path(float t) {
	if (t < 0.67) {
		float u = t / 0.67;
		return vec3(0.0, 0.78 * u, 0.0) - bend_local * smoothstep(0.0, 1.0, u);
	}
	float theta = ((t - 0.67) / 0.33) * 2.72;
	return vec3(0.0, 0.78 + 0.22 * sin(theta), 0.0) - bend_local * cos(theta);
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
	// Concentrate the width in the talon body, keep the curved distal section
	// substantial, and narrow rapidly to a sharp hook rather than to a line.
	float half_width = 0.30 * (0.45 + 0.55 * smoothstep(0.0, 0.15, t));
	half_width *= (1.0 - 0.25 * smoothstep(0.30, 0.73, t));
	half_width *= pow(max(0.0, 1.0 - clamp((t - 0.78) / 0.22, 0.0, 1.0)), 0.76);
	float dist = abs(UV.x - center) / max(half_width, 0.001);
	float body = 1.0 - smoothstep(0.85, 1.0, dist);
	float inner = 1.0 - smoothstep(0.0, 0.28, dist);
	float rim = smoothstep(0.63, 0.88, dist) * body;
	float flow = 0.94 + 0.06 * sin(t * 18.0 - effect_time * 7.0);
	float base = smoothstep(0.0, 0.04, t);
	float tip = 1.0 - smoothstep(0.975, 1.0, t);
	vec3 color = mix(violet_deep.rgb, violet_rim.rgb, rim * 0.75 + inner * 0.28);
	color = mix(color, spectral_core.rgb, inner * 0.50);
	ALBEDO = color * flow;
	ALPHA = (0.65 + inner * 0.25 + rim * 0.17) * body * base * tip * opacity;
}
