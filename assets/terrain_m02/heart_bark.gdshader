shader_type spatial;

// The atlas unwraps the lower trunk of each production sculpt. UV2.y is the
// parent buttress angle. The ordinary Wilds Returning Root retains its own bark.
uniform sampler2D bark_atlas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_normals : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int bark_stage = -1;
uniform float heart_opacity = 1.;
uniform bool living = false;
uniform float sample_time = -1.;
uniform float frequency;
uniform float intensity;
uniform float speed;
uniform float width;
uniform vec4 tint : source_color;
uniform bool growing_root = false;
uniform float root_progress = 1.0;
uniform float reclaim_pulse = 0.0;

void fragment() {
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
		EMISSION = vec3(0.38, 0.012, 0.015) * seam * gaps * near_heart * (0.34 + reclaim_pulse);
	}
	if (living) {
		float t = sample_time < 0. ? TIME : sample_time;
		float period = speed/frequency;
		float distance_from_crest = abs(mod((t+.11*sin(t*1.37))*speed-UV2.x+period*.5,period)-period*.5);
		float band = 1.-smoothstep(0.,width,distance_from_crest);
		float threads = smoothstep(.42,.97,sin(grain.x*TAU*5.+grain.y*.84+bend));
		EMISSION += tint.rgb*(intensity*band*threads*(.38+.62*grain_break));
	}
	ROUGHNESS = 0.91 - 0.09 * grooves;
	if (bark_stage >= 0) {
		float along = grain.y;
		float across = UV2.y + grain.x - .25 + .006 * sin(along * 1.7);
		float rise = 1. - abs(2. * fract(along * .37) - 1.);
		float row = (float(bark_stage) + (4.5 + rise * 191.) / 200.) / 8.;
		vec4 bark = texture(bark_atlas, vec2(across, row));
		ALBEDO = bark.rgb * vec3(.79,.78,.75);
		vec3 detail = texture(bark_normals, vec2(across,row)).rgb;
		if (fract(along * .37) > .5) detail.g = 1. - detail.g;
		NORMAL_MAP = detail;
		NORMAL_MAP_DEPTH = .65;
		ROUGHNESS = mix(.72,.97,bark.a);
		SPECULAR = .18;
	}
}
