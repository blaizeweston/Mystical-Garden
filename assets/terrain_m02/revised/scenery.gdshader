shader_type spatial;
render_mode cull_back;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D packed_surface : hint_default_white, filter_linear_mipmap;
uniform vec3 bark_color=vec3(1.);
uniform vec3 leaf_color=vec3(1.);
uniform float leaf_bias=0.;
uniform float tint_scale=1.;
uniform bool crown=false;
uniform bool stone=false;
uniform vec2 observer=vec2(0.);
uniform float veil=.78;
uniform float sight=-1.;
uniform float sway=0.;
uniform float wound=0.;
uniform vec3 climate=vec3(1.,0.,0.);
uniform bool woody=false;
varying vec3 origin;
varying vec3 site;
varying float upper;
void vertex(){
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	origin=MODEL_MATRIX[3].xyz;
	upper=smoothstep(.32,.76,VERTEX.y);
	if(!woody && !stone){
		float phase=dot(origin.xz,vec2(1.39,2.17));
		float breeze=sin(TIME*(.94-climate.y*.28)+phase+VERTEX.y*1.3);
		VERTEX.xz+=vec2(.025,.013)*sway*breeze*upper*upper;
	}
}
void fragment(){
	vec3 base=texture(pigment,UV).rgb;
	// Preserve separately the source's golden/olive canopy and brown bark.
	// Texture-color classification is provisional, not an authored UV mask.
	float leaf=smoothstep(.012,.07,base.g-base.b)*smoothstep(-.18,-.025,base.g-base.r);
	leaf=mix(leaf,1.,leaf_bias);
	ALBEDO=base*mix(bark_color,leaf_color,leaf)*COLOR.rgb*tint_scale;
	NORMAL_MAP=texture(normal_map,UV).rgb;
	// Let foliage read as clusters at play distance. Keep the ridges on roots and stone.
	float foliage=(stone || woody) ? 0. : leaf;
	NORMAL_MAP_DEPTH=mix(.8,.49,foliage);
	SPECULAR=mix(.5,.23,foliage);
	vec3 orm=texture(packed_surface,UV).rgb;
	ROUGHNESS=clamp(orm.g,.63,1.);
	METALLIC=0.;
	if(woody && wound>0.){
		float seam=smoothstep(.88,.99,sin(UV.x*72.+sin(UV.y*22.)*3.));
		ALBEDO=mix(ALBEDO,ALBEDO*.55,seam*min(wound,1.)*.32);
	}
	if (crown && sight!=0. && veil>0.){
		// Project high growth along the orthographic view ray. Several layers
		// of boundary trees can lie between the player and the camera.
		vec3 view_axis=INV_VIEW_MATRIX[2].xyz;
		vec2 ground=site.xz-view_axis.xz*(site.y-.58)/max(view_axis.y,.25);
		// Follow the edge of each crown through the transition. The clear
		// inner opening covers the traveller and a nearby interaction.
		float edge=length(ground-observer)+.42*(base.g-.45);
		float proximity=1.-smoothstep(2.82,5.3,edge);
		float overhead=smoothstep(1.0,2.05,site.y-origin.y);
		float cut=proximity*overhead*veil*1.34;
		ivec2 px=ivec2(FRAGCOORD.xy)%4;
		int order[16]=int[16](0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5);
		if (cut>(float(order[px.x+4*px.y])+.5)/16.) discard;
	}
}
