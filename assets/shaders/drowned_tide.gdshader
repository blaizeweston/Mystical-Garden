shader_type spatial;
render_mode cull_disabled, specular_disabled;

// One material per actor. The baked textures stay shared, including on GL Compatibility.
uniform sampler2D positions : filter_nearest, repeat_disable;
uniform sampler2D normals : filter_nearest, repeat_disable;
uniform sampler2D pigment : filter_linear_mipmap, repeat_disable;
uniform int stride;
uniform float pose;
uniform float gleam;
uniform bool runoff = false;
// Gather, lift, fall and committed lane length in metres, on the lobe only.
uniform vec4 lash = vec4(0.0);
uniform vec3 bank_view = vec3(0.0);
varying vec3 local_pos;

// Frame 74 is a domed sheet with the crown at (0, 2.02, .73).
// Bend the sheet itself. The flowers follow the same map as the skin.
vec3 crest(vec3 p) {
	float u = clamp(p.y / 2.02, 0., 1.);
	float root = smoothstep(-.10, .66, p.y);
	float across = p.z - .73*u*u;
	float angle = lash.z*1.5707963;
	float swing = sin(angle);
	float up = cos(angle);
	float roll = swing*up;
	float height = 4.95 + .95*smoothstep(4., 11., lash.w);
	float curl = u*u*u*u;
	vec3 gathered = p * (vec3(1.)+lash.x*vec3(.093,-.26,.093));

	// Draw in the flanks as the crown rises and rolls over its leading edge.
	float bell = smoothstep(.48,.90,u);
	float width = .72-.26*sin(3.14*u)+.69*bell;
	float level = u+.83*u*u*u*(1.-u);
	float heave = .13*bell*sin(3.0*p.x + 1.7*across + 3.6*lash.y + angle);
	level += heave*.32*u*(1.-u);
	vec3 high = vec3(p.x*width+heave, level*height+heave,
			across*width-1.17*u + 1.65*curl + heave);
	vec3 low = vec3(p.x*(.57+.59*bell), .44 - (.27+.21*bell)*across,
			lash.w*level + .14*across);
	vec3 fold = mix(high,low,swing);
	fold.y = low.y+(high.y-low.y)*up+roll*(1.52*sin(3.14*u)-1.51*across);
	fold.z += roll*.76*curl;
	return mix(gathered,fold,lash.y*root);
}

void vertex() {
	if (!runoff) {
		ivec2 p = ivec2(round(UV2)) + ivec2(0, int(floor(pose)) * stride);
		ivec2 q = p + ivec2(0, stride);
		float t = fract(pose);
		VERTEX = mix(texelFetch(positions,p,0).xyz, texelFetch(positions,q,0).xyz, t);
		NORMAL = normalize(mix(texelFetch(normals,p,0).xyz, texelFetch(normals,q,0).xyz,t)*2.0-1.0);
		if (lash.w > 0. && COLOR.a >= .2) {
			// The two open lilies ride their frame 74 sockets without stretching.
			vec3 socket = VERTEX.z > 0. ? vec3(.29,1.75,1.22) : vec3(-.77,1.24,-.55);
			float pitch = lash.y*lash.z*1.5707963;
			mat2 tilt = mat2(vec2(cos(pitch),sin(pitch)),vec2(-sin(pitch),cos(pitch)));
			vec3 offset = VERTEX - socket;
			offset.yz = tilt*offset.yz;
			NORMAL.yz = tilt*NORMAL.yz;
			VERTEX = crest(socket)+offset;
		} else if (lash.w > 0.) {
			vec3 tangent = normalize(cross(NORMAL,abs(NORMAL.x)>.9 ? vec3(0.,0.,1.) : vec3(1.,0.,0.)));
			vec3 bitangent = cross(NORMAL,tangent);
			vec3 pos = crest(VERTEX);
			vec3 du = crest(VERTEX+.004*tangent)-pos;
			vec3 dv = crest(VERTEX+.004*bitangent)-pos;
			NORMAL = normalize(cross(du,dv));
			VERTEX = pos;
		}
	}
	local_pos = VERTEX;
}

void fragment() {
	float visibility = 1.;
	if (lash.w > 0. && bank_view.z > 0.) {
		float margin = bank_view.z - distance(local_pos.xz,bank_view.xy);
		if (margin <= 0.) { discard; }
		visibility = smoothstep(.0,.65,margin);
	}
	vec3 n = normalize(NORMAL);
	vec3 eye = normalize(VIEW);
	vec3 col = COLOR.rgb;
	vec3 light = vec3(0.0);
	if (runoff || COLOR.a < .2) {
		vec4 dye;
		if (runoff) {
			float ridges = sin(local_pos.z*6.7+local_pos.y*5.-gleam+2.*sin(local_pos.x*3.2+gleam*.32));
			float glint = pow(max(0.,ridges),14.);
			dye = vec4(mix(vec3(.105,.31,.37),vec3(.38,.69,.61),.39+.34*ridges+.21*n.y),.11*glint);
		} else {
			dye = texture(pigment, UV);
		}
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
		if (runoff) light += vec3(.112,.29,.212)*rim + vec3(.045,.088,.065)*dye.a;
	} else if (COLOR.a < .85) {
		light = col*.45;
	} else {
		light = col*.35 + vec3(.024,.058,.050)*(1.-abs(dot(eye,n)));
	}
	ALBEDO = col*.72*visibility;
	// The project uses Compatibility's sRGB output. The Blender paint is linear.
	EMISSION = OUTPUT_IS_SRGB ? pow(max(light,vec3(0.0)),vec3(.49,.46,.53)) : light;
	EMISSION *= visibility;
	ROUGHNESS = .57;
}
