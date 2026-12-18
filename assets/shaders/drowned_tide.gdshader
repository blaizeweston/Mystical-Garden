shader_type spatial;
render_mode cull_disabled, specular_disabled;

// One material per actor. The baked textures stay shared, including on GL Compatibility.
uniform sampler2D positions : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_nearest, repeat_disable;
uniform sampler2D pigment : filter_linear_mipmap, repeat_disable;
uniform int stride;
uniform float pose;
uniform float gleam;
varying vec3 local_pos;

void vertex() {
	ivec2 p = ivec2(round(UV2)) + ivec2(0, int(floor(pose)) * stride);
	ivec2 q = p + ivec2(0, stride);
	float t = fract(pose);
	VERTEX = mix(texelFetch(positions,p,0).xyz, texelFetch(positions,q,0).xyz, t);
	NORMAL = normalize(mix(texelFetch(normals,p,0).xyz, texelFetch(normals,q,0).xyz,t)*2.0-1.0);
	local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 eye = normalize(VIEW);
	vec3 col = COLOR.rgb;
	vec3 light = vec3(0.0);
	if (COLOR.a < .2) {
		vec4 dye = texture(pigment, UV);
		col = dye.rgb * dye.rgb;
		col = col*vec3(1.05,1.03,.97) + vec3(.004,.010,.008);
		float rim = pow(clamp(1.0-abs(dot(n,eye)),0.,1.),3.);
		vec3 refl = reflect(-eye,n);
		float key = max(dot(refl,normalize(vec3(-.52,.72,.56))),0.);
		float edge = max(dot(refl,normalize(vec3(.39,.77,-.49))),0.);
		float film = .085*pow(key,6.) + .45*pow(key,64.) + .39*pow(edge,38.);
		float ripple = .88+.12*sin(gleam+local_pos.x*4.0+local_pos.z*3.0);
		light = vec3(.64,.82,.94)*(film+.115*rim);
		light += dye.a * vec3(.22,.195,.023)*ripple + .34*col;
	} else if (COLOR.a < .85) {
		light = col*.45;
	} else {
		light = col*.35 + vec3(.024,.058,.050)*(1.-abs(dot(eye,n)));
	}
	ALBEDO = col*.72;
	// The project uses Compatibility's sRGB output. The Blender paint is linear.
	EMISSION = OUTPUT_IS_SRGB ? pow(max(light,vec3(0.0)),vec3(.49,.46,.53)) : light;
	ROUGHNESS = .57;
}
