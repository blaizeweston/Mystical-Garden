shader_type spatial;
render_mode cull_disabled;
uniform sampler2D earth : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D moss : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 tint : source_color;
uniform bool deck=false;
varying vec3 point;
varying vec3 direction;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; direction=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec3 n=abs(normalize(direction)); n=pow(n,vec3(4.));n/=max(dot(n,vec3(1.)),.001);
	vec3 base=texture(earth,point.yz/2.5).rgb*n.x+texture(earth,point.xz/2.5).rgb*n.y+texture(earth,point.xy/2.5).rgb*n.z;
	vec3 green=texture(moss,point.xz/2.8).rgb;
	float patch=clamp(.50+.40*sin(point.x*.84+cos(point.z*1.7))+.12*sin(point.z*2.0),0.,1.);
	vec3 coat=mix(base,green,patch*(deck ? .38 : n.y*.8));
	float grain=dot(coat,vec3(.3,.58,.12));
	vec3 palette=deck ? mix(tint*.66,tint*1.15,patch) : mix(COLOR.rgb,tint,.48);
	float strata=.85+.15*sin(point.y*11.+sin(point.z*2.6+point.x*.9)*1.8);
	ALBEDO=palette*clamp(grain*2.45,.35,1.38)*strata;
	ROUGHNESS=.94;
}
