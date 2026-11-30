// Front-to-back limits come from the visible wood on this exact sculpt.
// Remove only the front bark in the measured opening. Its recessed floor,
// exposed inner wood, and outer lip live together on the fitted pocket mesh.
vec3 p = trunk_local;
float v=(p.y-scar_bottom)/scar_height;
if(v>=0. && v<=1.){
	float count=float(textureSize(scar_rows,0).y);
	vec4 row=texture(scar_rows,vec2(.5,(v*(count-1.)+.5)/count));
	float halfwidth=max(.0001,.5*(row.y-row.x));
	float lateral=(p.x-.5*(row.x+row.y))/halfwidth;
	if(p.z>row.z && p.z<row.w){
		float outer=abs(lateral);
		if(outer<1.)discard;
		// An asymmetric callus at the bark edges remains visible between beats.
		float end_fade=smoothstep(.015,.14,sin(PI*v));
		float groove=(1.-smoothstep(.075,.23,abs(outer-1.11)))*end_fade;
		ALBEDO*=1.-.24*groove;
	}
}
float crease=1.-smoothstep(.12,.43,dot(bark_leaf,vec3(.30,.59,.11)));
