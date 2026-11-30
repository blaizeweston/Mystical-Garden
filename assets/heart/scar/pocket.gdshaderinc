#ifdef SCAR_REGION_PASS
render_mode unshaded,cull_disabled;
#else
#ifdef CREST_PASS
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
#else
render_mode cull_disabled;
#endif
#endif
uniform sampler2D rim : source_color, filter_linear_mipmap, repeat_disable;
uniform float sample_time = -1.;
uniform float frequency = .18;
uniform float duration = 2.2;
uniform float intensity = .35;
uniform float resting_energy = .22;
uniform float visibility = 1.;
uniform vec3 stage_tone;
uniform vec4 stage_color : source_color;
uniform vec4 tint : source_color = vec4(1.,.20,.10,1.);
#include "res://assets/structures/sap_wave.gdshaderinc"

void fragment(){
	if (visibility<=0. || (visibility<1. && fract(dot(floor(FRAGCOORD.xy),vec2(.75487767,.56984029)))>=visibility)) discard;
	float v=UV.y;
	float s=(UV.x*2.-1.)*1.18;
	float edge=abs(s);
	float taper=pow(max(0.,sin(PI*v)),.68);
	float spine=.065+.15*sin((v-.4)*5.5);
	float axis=(s-spine)/.68;
	float height=(v-.55)/.355;
	float shell=axis*axis+height*height;
	float twist=axis*11.+2.65*sin(v*7.3)+1.5*sin(v*15.+.64*axis);
	float strand=.5+.5*sin(twist);
	float ray=.5+.5*sin(twist*2.7+.9*cos(v*16.-s));
	float within=1.-smoothstep(.65,1.04,shell+.055*sin(twist));
	float seed=within*(.48+.52*(1.-smoothstep(.05,1.05,shell)));
	// Living strands fold around the buried knot. Dark fine channels keep
	// its surface readable even at the brightest point in the beat.
	float knot=length(vec2((s+.21)*1.14,(v-.48)*2.6));
	float bend=twist+.75*sin(v*25.+s)+1.6*exp(-5.*knot);
	float grain=.5+.5*sin(bend*2.18+.8*sin(4.*bend+9.*v));
	float cleft=smoothstep(.58,.94,grain)*(.45+.55*strand);
	float fleck=.5+.5*cos(53.*knot+2.*sin(6.*v+2.*s));
	float fibres=.29+.33*strand+.19*ray+.13*fleck+.06*grain;
	float channel=1.-.46*cleft;
	fibres*=channel;
	vec3 amber=mix(mix(vec3(1.,.30,.062),stage_tone,.32),tint.rgb,.10);
	vec3 inner=mix(vec3(.54,.070,.019),amber,.18+.65*fibres);
	vec3 radiator=seed*inner*(1.46+1.58*fibres)*channel;
	// Only the concave inner wall picks up reflected firelight. The bark
	// flange remains lit by the Garden and occludes the source at grazing angles.
	vec3 bounce=vec3(.60,.113,.018)*taper*(1.-smoothstep(.60,.88,edge))*.27;
#ifdef SCAR_REGION_PASS
	ALBEDO=within>.22 ? vec3(0.,1.,1.) : vec3(1.,0.,1.);
#else
#ifdef CREST_PASS
	float beat=heart_beat(sample_time<0.?TIME:sample_time,frequency,duration);
	ALBEDO=intensity*beat*(radiator+bounce);
	ALPHA=1.;
#else
	vec3 bark=texture(rim,UV).rgb*vec3(.79,.78,.75);
	float layers=.5+.5*sin(44.*edge+5.*sin(v*9.+.6*s)+2.*sin(v*17.));
	float bark_grain=dot(bark,vec3(.30,.59,.11));
	vec3 sapwood=mix(vec3(.21,.112,.068),vec3(.45,.245,.124),.45*layers+.35*bark_grain);
	float left_wall=smoothstep(-.1,.55,s);
	vec3 innerwall=mix(vec3(.086,.041,.029),sapwood,(.15+.62*left_wall)*smoothstep(.46,.91,edge));
	vec3 wall=mix(innerwall,sapwood*(.78+.22*layers),smoothstep(.71,.89,edge));
	vec3 roll=bark*(.98+.16*layers)+vec3(.031,.014,.004);
	wall=mix(wall,roll,smoothstep(.87,1.025,edge));
	wall=mix(wall,bark,smoothstep(1.01,1.14,edge));
	vec3 tissue=mix(vec3(.14,.047,.030),vec3(.47,.159,.059),fibres*(.56+.44*seed));
	ALBEDO=mix(wall,tissue,within);
	ROUGHNESS=mix(.91,.55,seed);
	SPECULAR=.18+.09*seed;
	EMISSION=resting_energy*(radiator+bounce);
#endif
#endif
}
