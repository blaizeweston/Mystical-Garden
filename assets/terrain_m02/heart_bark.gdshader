shader_type spatial;

// The atlas unwraps the lower trunk of each production sculpt. UV2.y is the
// parent buttress angle. The ordinary Wilds Returning Root retains its own bark.
uniform sampler2D bark_atlas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_normals : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D trunk_grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int bark_stage = -1;
uniform float soil_radius = 0.;
varying vec2 garden_position;
uniform float heart_opacity = 1.;
uniform bool living = false;
uniform float sample_time = -1.;
uniform float frequency;
uniform float beat_duration = 2.2;
uniform float intensity;
uniform float speed;
uniform float width;
uniform vec4 tint : source_color;
uniform bool growing_root = false;
uniform float root_progress = 1.0;
uniform float reclaim_pulse = 0.0;
uniform bool joint_enabled = false;
uniform sampler2D joint_pigment : source_color, filter_linear, repeat_disable;
uniform sampler2D joint_relief : filter_linear, repeat_disable;
uniform mat4 joint_to_bed;
uniform mat4 joint_to_world;
varying vec3 joint_local;

#include "res://assets/structures/sap_wave.gdshaderinc"

void vertex() {
	garden_position = VERTEX.xz;
	joint_local = (joint_to_bed * MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

void fragment() {
	// Protect the soil gap even where a wide triangle cuts across a curved path.
	if (soil_radius > 0. && dot(garden_position, garden_position) < soil_radius * soil_radius) discard;
	if (heart_opacity < 1. && (heart_opacity <= 0. || fract(dot(floor(FRAGCOORD.xy), vec2(.75487767,.56984029))) >= heart_opacity)) discard;
	if (growing_root && COLOR.a > root_progress) {
		discard;
	}
	// Mesh UVs follow the curved wood along the trunk, through branches and into the roots.
	vec2 grain = UV;
	float bend = 0.55 * sin(grain.y * 1.4 + grain.x * TAU);
	float narrow = sin(TAU * grain.x * 31.0 + bend + 0.45 * sin(grain.y * 4.0));
	float grain_break = 0.55 + 0.45 * sin(grain.y * 4.7 + cos(grain.x * TAU * 7.0));
	float grooves = smoothstep(0.73, 0.985, narrow) * grain_break;
	float ribbons = sin(TAU * grain.x * 13.0 - bend + 0.27 * grain.y);
	float small_marks = sin(TAU * grain.x * 67.0 + bend * 2.1 + grain.y * 2.2);
	float pigment = 1.07 + ribbons * 0.11 + small_marks * 0.055 - grooves * 0.29;
	ALBEDO = COLOR.rgb * pigment;
	if (growing_root) {
		float seam = smoothstep(0.96, 0.997, sin(grain.x * TAU * 5.0 + grain.y * 0.82 + bend));
		float gaps = smoothstep(0.14, 0.65, sin(grain.y * 4.1 + grain.x * 10.0));
		float near_heart = exp(-grain.y * 0.62) * (1.0 - smoothstep(0.12, 0.38, COLOR.a));
		EMISSION = vec3(0.38, 0.012, 0.015) * seam * gaps * near_heart * ((bark_stage < 0 ? 0.34 : 0.) + reclaim_pulse);
	}
	#include "res://assets/structures/root_pulse.gdshaderinc"
	ROUGHNESS = 0.91 - 0.09 * grooves;
	if (bark_stage >= 0) {
		float along = grain.y;
		// Sample a limb-sized strip of the buttress. Wrapping a whole tree
		// circumference around a thin limb drew the bark into narrow stripes.
		float across = UV2.y + .18 * sin(TAU * (grain.x - .25)) + .006 * sin(along * 1.7);
		float rise = 1. - abs(2. * fract(along * .37) - 1.);
		float row = (float(bark_stage) + (4.5 + rise * 191.) / 200.) / 8.;
		vec4 bark = texture(bark_atlas, vec2(across, row));
		// Low trunk creases already carry baked shade. Lift the half-tones
		// on the exposed grain where the root receives another ground shadow.
		#include "res://assets/structures/root_finish.gdshaderinc"
		vec3 detail = texture(bark_normals, vec2(across,row)).rgb;
		detail=mix(detail,texture(bark_normals,vec2(across,shared_row)).rgb,unifying);
		detail.r = .5 + (detail.r - .5) * cos(TAU * (grain.x - .25));
		if (fract(along * .37) > .5) detail.g = 1. - detail.g;
		NORMAL_MAP = detail;
		NORMAL_MAP_DEPTH = .65;
		ROUGHNESS = mix(.72,.97,shared_sample.a);
		SPECULAR = .18;
	}
	if (joint_enabled) {
		#include "res://assets/structures/contact.gdshaderinc"
	}
}
