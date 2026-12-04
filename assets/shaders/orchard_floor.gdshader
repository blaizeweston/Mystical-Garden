shader_type spatial;
render_mode cull_disabled;
// UV is planar metres in the authored orchard. None of this detail changes
// ground elevation, navigation, the attack floor or the actual cage radius.
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float seed_phase = 0.0;
uniform float cage_radius = 13.8;
uniform float row_spacing = 4.2;
uniform float row_pitch = 4.6;
uniform float row_start = -19.1;
uniform float row_shift = .55;

void fragment() {
	vec2 p = UV;
	float warp = sin(p.y * .35 + seed_phase) * .24 + sin(p.y * .82) * .10;
	float row = floor((p.x - warp) / row_spacing + .5);
	float shift = mod(abs(row), 2.0) * row_shift;
	float z = floor((p.y - row_start - shift) / row_pitch + .5) * row_pitch + row_start + shift;
	float dx = p.x - row * row_spacing - sin(z * .35 + seed_phase) * .24 - sin(z * .82) * .10;
	float dst = length(vec2(dx / 1.27, (p.y - z) / 1.08));
	float grain = texture(soil, p / 2.4).r;
	float noise = texture(soil, p / 4.1 + vec2(seed_phase, .7)).g;
	float angle_socket = atan(p.y - z, dx + .00001);
	float ragged = dst + (grain - .21) * .49 + sin(angle_socket * 5.0 + z) * .13 + sin(angle_socket * 9.0) * .07;
	float hollow = (1.0 - smoothstep(.40, 1.09, ragged)) * step(.5, abs(row));
	float torn_edge = smoothstep(.46, .76, ragged) * (1.0 - smoothstep(.92, 1.38, ragged)) * step(.5, abs(row));
	// Paired, uneven root-drag ruts leading from the broken entrance rows
	// into a churned center, with worn side lanes left open.
	float center = sin(p.y * .21 + seed_phase * .65) * 1.6;
	float drag = abs(abs(p.x - center) - 1.65 - .28 * sin(p.y * 1.26));
	float furrow = (1.0 - smoothstep(.12, .43, drag + (noise - .19) * .52)) * (1.0 - smoothstep(8.0, 18.0, abs(p.y + 5.0)));
	float disturbed = (1.0 - smoothstep(2.3, 6.0, abs(p.x - center))) * (1.0 - smoothstep(7.0, 17.0, abs(p.y + 2.0)));
	float variation = sin(p.x * .53 + p.y * .44 + seed_phase) * sin(p.y * .83 - p.x * .26);
	vec3 dirt = texture(soil, p / 2.4).rgb;
	vec3 old_ground = texture(litter, p / 3.2 + vec2(.32, .67)).rgb;
	vec3 base = mix(old_ground * vec3(1.1, 1.0, .88), dirt * vec3(.77, .73, .68), clamp(.30 + disturbed * .51 + variation * .30, 0.0, 1.0));
	base *= mix(1.0, .52, hollow * .85);
	base = mix(base, dirt * vec3(.92, .74, .56), torn_edge * .75);
	float root_fingers = hollow * (1.0 - smoothstep(.25, .88, abs(sin(angle_socket * 3.0 + z * 2.4 + dst * 3.0)))) * smoothstep(.19, .86, dst);
	base = mix(base, dirt * vec3(.51,.43,.35), root_fingers * .68);
	base *= mix(1.0, .57, furrow);
	// The polygon follows the exact 48-edge final collision outline. Fine,
	// dark fissures are dormant roots, not an always-on danger telegraph.
	float step_angle = 6.28318530718 / 48.0;
	float angle = atan(p.y, p.x + .00001);
	float edge_angle = mod(angle, step_angle) - step_angle * .5;
	float rim = cage_radius * cos(step_angle * .5) / cos(edge_angle);
	float edge = abs(length(p) - rim);
	float split = .075 * sin(angle * 53.0) + .042 * sin(angle * 173.0);
	float fissure = (1.0 - smoothstep(.025, .105, abs(length(p) - rim + split) + (noise - .19) * .08)) * (.58 + .42 * sin(angle * 41.0 + noise * 2.3));
	float branches = (1.0 - smoothstep(.020, .070, abs(length(p) - rim - .50 * sin(angle * 43.0)))) * (1.0 - smoothstep(.15, .68, edge)) * smoothstep(.16, .84, sin(angle * 17.0));
	float cracked_earth = 1.0 - smoothstep(.12, .57, edge + (grain - .2) * .50);
	base = mix(base, old_ground * vec3(.85,.69,.50), cracked_earth * .56);
	base *= 1.0 - .48 * max(fissure, branches * .65);
	ALBEDO = base;
	ROUGHNESS = .97;
}
