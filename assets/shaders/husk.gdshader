shader_type spatial;
render_mode cull_disabled;

uniform float energy = 1.;
uniform float swell = 0.;
uniform float flash = 0.;

void fragment() {
	// The second UV channel identifies the tissues of the single skin.
	int tissue = int(UV2.x * 8.);
	float t = 1. - UV.y;
	vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.83));
	float glow = .14;
	ROUGHNESS = .73;
	SPECULAR = .16;
	if (tissue == 1) {
		float lip = smoothstep(.91,.985,t);
		dye = mix(dye, vec3(1.,.78,.58), lip*.86);
		ROUGHNESS = .32;
		SPECULAR = .47;
		glow += energy * (.14 + .50*swell + .19*lip);
	} else if (tissue == 2 || tissue == 3) {
		// Recover the fine pleats removed for the runtime mesh. Lose the
		// stripes gradually at gameplay distance instead of aliasing.
		float rib = UV.x * (tissue == 2 ? 32. : 12.);
		float fold = smoothstep(.12,.47,abs(fract(rib)-.5));
		fold = mix(fold,.44,smoothstep(.14,.61,fwidth(rib)));
		dye = mix(dye * vec3(.85,.45,.54), vec3(1.,.48,.36), .65*fold);
		glow += energy * (.32 + swell * (tissue == 2 ? .95 : .36));
	} else if (tissue == 4) {
		float rib = abs(UV.x-.37);
		float line = abs(fract(t*8. - rib*1.85)-.5);
		float vein = (1.-smoothstep(.015,.055,line))*(1.-smoothstep(.06,.24,fwidth(line)));
		dye += vec3(.17,.075,.035) * (vein*.54 + 1.-smoothstep(.005,.033,rib));
	} else if (tissue == 5) {
		dye = mix(dye, vec3(1.,.81,.70), .46);
		glow += energy * .35;
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	ALBEDO = mix(dye,vec3(1.),flash);
	EMISSION = dye * glow;
}
