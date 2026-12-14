shader_type spatial;
render_mode cull_disabled;

// One skinned surface. UV follows growth, UV2 selects a plant tissue.
uniform float energy = 1.;
uniform float charge = 0.;
uniform float flash = 0.;

void fragment() {
	int tissue = int(UV2.x * 8.);
	vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.87));
	float glow = 0.;
	ROUGHNESS = .76;
	SPECULAR = .21;
	if (tissue == 1) {
		vec2 p = UV - .5;
		float ring = length(p) * 11. + .18 * sin(17.*p.x + 4.*p.y);
		float line = smoothstep(.21,.47,abs(fract(ring)-.5));
		dye *= vec3(.76,.69,.62) * (1. - .57 * line * (1. - smoothstep(.39,.84,fwidth(ring))));
	} else if (tissue == 2) {
		dye = vec3(.96,.29,.026);
		glow = energy * (.54 + charge * 1.27);
	} else if (tissue == 3) {
		dye *= vec3(.93,1.,1.03);
		glow = .16;
	} else if (tissue == 4) {
		dye *= vec3(.84,1.18,.91);
		glow = .09;
	} else {
		float split = UV.x * 39. + sin(6. * UV.y);
		dye = pow(dye,vec3(.84)) * (.95 + .17 * sin(split) / (1. + fwidth(split)));
		glow = .23;
	}
	ALBEDO = mix(dye,vec3(1.),flash);
	EMISSION = dye * glow;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
