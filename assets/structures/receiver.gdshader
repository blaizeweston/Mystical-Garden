shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform sampler2D wood_mask;
uniform sampler2D pigment : source_color;
uniform float sample_time = -1.;
uniform float frequency;
uniform float beat_duration;
uniform float speed;
uniform float width;
uniform float intensity;
uniform float visibility;
uniform vec4 tint : source_color;
uniform vec3 socket;
uniform float arrival;
uniform float support_arrival=-1.;
uniform float reach;
varying vec3 world_point;
#include "res://assets/structures/sap_wave.gdshaderinc"
void vertex(){world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float mask=texture(wood_mask,UV).r;
	float dist=length(world_point-socket);
	float v=clamp(visibility,0.,1.);
	if (intensity<=0. || mask<.02 || dist>reach || v<=0. || (v<1. && fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>=v)) discard;
	float fade=1.-smoothstep(reach*.17,reach,dist);
	float furrow=1.-smoothstep(.12,.46,texture(pigment,UV).r);
	float w=sap_wave(sample_time<0.?TIME:sample_time,arrival+dist,frequency,beat_duration,speed,width);
	if (support_arrival>=0.) w=max(w,sap_wave(sample_time<0.?TIME:sample_time,support_arrival+dist,frequency,beat_duration,speed,width));
	ALBEDO=sap_color(tint.rgb,w*.33)*intensity*(.89+.45*furrow);
	ALPHA=mask*fade*w;
}
