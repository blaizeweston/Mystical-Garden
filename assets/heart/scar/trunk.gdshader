shader_type spatial;
render_mode cull_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform sampler2D roughness_map : hint_default_white, filter_linear_mipmap;
uniform float visibility=1.;
uniform sampler2D scar_rows : filter_linear, repeat_disable;
uniform float scar_height;
uniform float scar_bottom;
uniform float flow_speed=2.1;
uniform float flow_width=.72;
uniform float flow_intensity=.31;
uniform float core_span=1.;
uniform float sample_time=-1.;
uniform float frequency=.18;
uniform float duration=2.2;
uniform vec3 pigment_gain=vec3(1.);
uniform vec3 leaf_median=vec3(1.);
uniform vec3 leaf_light_gain=vec3(1.);
uniform vec2 height_range=vec2(0.,1.);
uniform bool match_foliage=false;
varying vec3 trunk_local;
#include "res://assets/structures/sap_wave.gdshaderinc"
void vertex(){trunk_local=VERTEX;}
void fragment(){
	if(visibility<=0. || (visibility<1. && fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>=visibility))discard;
	vec3 bark_leaf=texture(pigment,UV).rgb;
	vec3 raw=bark_leaf;
	vec3 srgb=OUTPUT_IS_SRGB ? raw : mix(12.92*raw,1.055*pow(raw,vec3(1./2.4))-.055,step(vec3(.0031308),raw));
	float foliage=smoothstep(.84,1.02,srgb.g/max(.001,srgb.r));
	vec3 encoded=srgb*mix(pigment_gain,vec3(1.),foliage);
	bark_leaf=OUTPUT_IS_SRGB ? encoded : mix(encoded/12.92,pow((encoded+.055)/1.055,vec3(2.4)),step(vec3(.04045),encoded));
	float olive=smoothstep(.80,1.05,bark_leaf.g/max(.001,bark_leaf.r))*smoothstep(.12,.70,1.-bark_leaf.b/max(.001,bark_leaf.g));
	ALBEDO=bark_leaf*mix(vec3(.79,.78,.75),vec3(.48,.57,.54),olive);
	if(match_foliage){
		float mask=smoothstep(.76,.89,srgb.g/max(.001,srgb.r))*smoothstep(.022,.055,srgb.g-srgb.b)*smoothstep(.10,.27,(trunk_local.y-height_range.x)/height_range.y);
		vec3 worldheart=vec3(92.,87.,31.)/255.;
		float lightness=dot(srgb,vec3(.299,.587,.114))/max(.001,dot(leaf_median,vec3(.299,.587,.114)));
		vec3 leaf_color=clamp(mix(worldheart*lightness,srgb*worldheart/leaf_median,.24),vec3(0.),vec3(1.));
		if(!OUTPUT_IS_SRGB)leaf_color=mix(leaf_color/12.92,pow((leaf_color+.055)/1.055,vec3(2.4)),step(vec3(.04045),leaf_color));
		float tone=smoothstep(.80,1.05,leaf_color.g/max(.001,leaf_color.r))*smoothstep(.12,.70,1.-leaf_color.b/max(.001,leaf_color.g));
		ALBEDO=mix(ALBEDO,leaf_light_gain*leaf_color*mix(vec3(.79,.78,.75),vec3(.48,.57,.54),tone),mask);
	}
	NORMAL_MAP=texture(normal_map,UV).rgb;
	NORMAL_MAP_DEPTH=.65;
	ROUGHNESS=mix(.72,.97,texture(roughness_map,UV).g);
	SPECULAR=.18;
	#include "res://assets/heart/scar/aperture.gdshaderinc"
	#include "res://assets/heart/scar/trunk_pulse.gdshaderinc"
}
