shader_type spatial;
render_mode cull_disabled, diffuse_burley;

// Each bed shares these materials. Only the authoritative phase selects
// open or dormant tissue. Sway and respiration are local to the plant.
uniform bool awake = false;
uniform bool ground_root = false;
uniform float burial : hint_range(0, 1) = 0.0;
varying float breath;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float phase = dot(origin.xz, vec2(.97, 1.42));
	breath = .5 + .5*sin(TIME*2.31 + phase + .32*sin(TIME*1.19+phase));
	if (!ground_root) {
		float tip = UV.y*UV.y;
		if (UV.x > .62) {
			VERTEX.y *= awake ? (.95 + .09*breath) : .55;
		} else if (UV.x > .37) {
			VERTEX.xz += vec2(.05, .019)*tip*sin(phase + TIME*1.64 - UV.y);
		} else if (UV.x > .12) {
			vec2 reach = VERTEX.xz/max(.035, length(VERTEX.xz));
			VERTEX.xz += reach*(.019*breath + (awake ? .344 : .0))*tip;
			VERTEX.y -= tip*(awake ? .239 : .0);
		}
	}
}

void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 tint;
	if (ground_root) {
		float groove = cos(UV.x*37.7 + .83*sin(3.14*UV.y));
		float bark = .51 + .19*groove + .12*sin(UV.y*5.1) + .08*sin(14.*UV.y+UV.x*25.);
		tint = mix(vec3(.26,.173,.19), vec3(.58,.394,.33), bark) * (1.-.32*burial);
	} else {
		tint = pow(max(COLOR.rgb, vec3(.0)), vec3(.58)) * vec3(.91,.84,.80);
		if (UV.x > .62) {
			tint *= awake ? vec3(.69,.84,.94) : vec3(.47,.30,.36);
			if (awake) EMISSION = vec3(.09,.45,.61)*(.34+.22*breath)*smoothstep(.05,.8,UV.y);
		} else if (UV.x > .12 && UV.x < .37) {
			tint *= awake ? vec3(.98,1.04,1.13) : vec3(.67,.57,.65);
		}
	}
	ALBEDO = OUTPUT_IS_SRGB ? tint : tint*tint;
	ROUGHNESS = .86;
}
