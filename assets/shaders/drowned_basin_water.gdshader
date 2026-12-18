shader_type spatial;
render_mode cull_disabled;
// The same local coordinates on the water, sloping mud and raised banks keep
// the foam and mineral deposits aligned when the channel becomes a lake.
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D leaves : source_color, repeat_enable, filter_linear_mipmap;
uniform bool planted = false;
uniform bool land = false;
uniform bool lake = false;
uniform float lake_radius;
uniform float rim;
uniform float narrows;
uniform float channel;
uniform float crossing;
varying vec3 local_at;

void vertex() {
	local_at = VERTEX;
}
float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	q += dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 i=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),t.x),
		mix(hash2(i+vec2(0.,1.)),hash2(i+vec2(1.)),t.x),t.y);
}
void fragment() {
	vec2 p=local_at.xz;
	float r=length(p);
	// An approximate distance is only used for shading. Layout owns every edge.
	float bank=mix(narrows,channel+.4*sin(p.y*.67),smoothstep(1.25,3.2,abs(abs(p.y)-crossing)));
	float d=lake ? r-lake_radius : abs(p.x)-bank;
	float silt=cloud(p*.83)+.36*cloud(p*3.8)+.15*cloud(p*13.)-.74;
	float border=smoothstep(rim-3.5,rim,r+silt*1.7);
	if (planted) {
		float noise=texture(earth,p*.98).r;
		float grain=clamp(.62+noise*.94+silt*.25,.61,1.13);
		vec3 wash=COLOR.rgb*grain;
		if (COLOR.a<.8) {
			// Pitted, water-darkened flags with pockets of lichen.
			float patina=cloud(p*3.9)*.75+noise*.94;
			wash=mix(COLOR.rgb,vec3(.24,.33,.235),smoothstep(.33,1.11,patina)*.38);
			wash*=clamp(.68+noise*.69+silt*.22,.65,.98);
		}
		// Keep both sides of curled leaves and pale flowers visible in shadow.
		ALBEDO=wash*.39;
		EMISSION=wash*(.5+.16*abs(NORMAL.z));
		ROUGHNESS=.93;
	} else if (land) {
		float stone=dot(texture(earth,p*.41).rgb,vec3(.3,.56,.14));
		float moss=dot(texture(leaves,p*.53).rgb,vec3(.3,.56,.14));
		float grain=clamp(.47+1.8*stone,.57,1.48);
		float distance_in=d+silt*.75;
		float wash=smoothstep(-.22,.85,distance_in);
		float track=lake ? d-2.25 : d-2.45;
		float worn=1.-smoothstep(.12,1.65,abs(track+silt*1.27+.34*sin(p.x+p.y*.7)));
		if (!lake) {
			worn=max(worn,1.-smoothstep(.32,1.95,abs(abs(p.y)-crossing+silt*1.25+.34*sin(p.x*1.4))));
		}
		float peat=clamp(.43-.48*worn+silt*1.08+border*.65,0.,1.);
		vec3 clay=mix(vec3(.26,.232,.203),vec3(.373,.326,.254),worn)*grain;
		vec3 growth=mix(vec3(.069,.172,.151),vec3(.304,.373,.204),moss*1.75);
		vec3 bed=mix(clay,growth,peat);
		float shelves=.5+.5*sin(16.*d+silt*6.2);
		bed=mix(vec3(.073,.168,.163)*grain,bed,wash);
		bed+=vec3(.081,.113,.084)*shelves*smoothstep(.0,.23,d)*(1.-smoothstep(.3,1.53,distance_in));
		bed=mix(bed,vec3(.064,.109,.112)*grain,border*.72);
		// Small eddies of windblown ivory petals mark the high water line.
		vec2 cell=p*2.45;
		float seed=hash2(floor(cell));
		vec2 q=fract(cell)-.5+vec2(sin(seed*41.),cos(seed*21.))*.17;
		float angle=seed*29.;
		vec2 leaf=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)))*q;
		float size=length(leaf/vec2(.158,.068));
		float stray=1.-smoothstep(.59,1.1,size);
		float scatter=.20+.38*(1.-smoothstep(.75,2.38,d))+.57*border;
		stray*=step(.93-scatter*.39,seed)*smoothstep(.32,.85,silt+scatter);
		ALBEDO=mix(bed,vec3(.79,.698,.46),stray*.71);
		ROUGHNESS=.48+.46*wash;
	} else {
		float t=TIME*.57;
		vec2 current=lake ? p/max(.5,r) : vec2(.19,1.);
		vec2 flow=p+current*(.42*sin(t*.74)+silt*.32);
		float drift=cloud(flow*vec2(1.7,3.1)+cloud(p*.88-vec2(sin(t*.56),cos(t*.41))));
		float waves=sin(p.y*9.2+p.x*2.5+t*3.6+4.5*drift+silt*2.7);
		float crest=smoothstep(.7,.985,waves)*smoothstep(.39,.84,drift);
		float shallow=smoothstep(-2.42,.28,d+.67*silt+.33*drift);
		float foam=smoothstep(-.34,.15,d+.25*waves+.14*drift)*(.34+.62*drift);
		vec3 pool=mix(vec3(.059,.145,.163),vec3(.092,.274,.255),shallow);
		pool+=vec3(.05,.117,.146)*(drift-.29+silt*.32);
		vec3 froth=vec3(.19,.324,.289)*(foam+crest*(.10+.29*shallow));
		ALBEDO=pool+froth;
		EMISSION=.20*pool+.32*froth;
		ROUGHNESS=.52;
		SPECULAR=.24;
		NORMAL_MAP=vec3(.5+.08*(drift-.5),.5+waves*.051,1.);
	}
}
