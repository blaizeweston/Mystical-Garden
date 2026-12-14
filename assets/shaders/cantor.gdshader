shader_type spatial;
render_mode cull_disabled;

// X identifies tissue. Y carries the throat index, never an actor ID.
uniform vec3 breath = vec3(0.);
uniform float energy = 1.;
uniform float flash = 0.;

void fragment() {
	int kind = int(UV2.x * 8.);
	// glTF reverses Blender's V axis in both UV channels.
	int voice = clamp(int((1. - UV2.y) * 4.) - 1, 0, 2);
	float song = breath[voice] * energy;
	vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.85));
	float glow = .15;
	ROUGHNESS = .65;
	SPECULAR = .19;
	if (kind == 2) {
		float t = 1. - UV.y;
		float fold = UV.x * (voice == 0 ? 12. : 9.);
		float ribs = 1. - smoothstep(.015, .10 + min(.14, fwidth(fold)), abs(fract(fold + .5) - .5));
		float vein = ribs * smoothstep(.2,.67,t) * (1. - smoothstep(.82,1.,t));
		float throat = 1. - smoothstep(.34,.92,t);
		if (!FRONT_FACING) {
			dye = mix(vec3(.25,.024,.06), dye, smoothstep(.54,.98,t));
			dye += vec3(.26,.104,.026)*ribs;
		} else {
			dye = mix(dye,vec3(.27,.021,.044),.78*vein);
		}
		dye = mix(dye,vec3(1.,.42,.035),throat*.87);
		glow = .19 + energy * throat * .43 + song * (.14 + throat * 1.15 + ribs * .34);
		ROUGHNESS = .43;
	} else if (kind == 3) {
		dye = vec3(1.,.53,.089);
		glow = energy * .89 + song * 2.8;
	} else if (kind == 1) {
		float rib = 1. - smoothstep(.008,.051,abs(UV.x-.5));
		dye = dye * vec3(1.22,.9,1.1) + vec3(.24,.098,.021)*rib;
		glow = .235;
	} else {
		float fibre = UV.x*40. + sin(UV.y*6.);
		dye *= 1.05+.21*sin(fibre)/(1.+fwidth(fibre));
	}
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = mix(dye,vec3(1.),flash);
	EMISSION = dye * glow;
}
