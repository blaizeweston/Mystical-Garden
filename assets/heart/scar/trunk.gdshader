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
varying vec3 trunk_local;
#include "res://assets/structures/sap_wave.gdshaderinc"
void vertex(){trunk_local=VERTEX;}
void fragment(){
	if(visibility<=0. || (visibility<1. && fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>=visibility))discard;
	vec3 bark_leaf=texture(pigment,UV).rgb;
	float olive=smoothstep(.80,1.05,bark_leaf.g/max(.001,bark_leaf.r))*smoothstep(.12,.70,1.-bark_leaf.b/max(.001,bark_leaf.g));
	ALBEDO=bark_leaf*mix(vec3(.79,.78,.75),vec3(.48,.57,.54),olive);
	NORMAL_MAP=texture(normal_map,UV).rgb;
	NORMAL_MAP_DEPTH=.65;
	ROUGHNESS=mix(.72,.97,texture(roughness_map,UV).g);
	SPECULAR=.18;
	#include "res://assets/heart/scar/aperture.gdshaderinc"
	#include "res://assets/heart/scar/trunk_pulse.gdshaderinc"
}
