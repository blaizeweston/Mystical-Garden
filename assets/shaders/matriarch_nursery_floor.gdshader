shader_type spatial;
render_mode cull_disabled;
// Planar metre UVs follow the existing playable polygon. These marks only
// dress the authored nursery; the authoritative row mask owns collision.
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bed_radius;
uniform float arena_radius;
uniform float rib_distance;
uniform float rib_length;
uniform float rib_width;
uniform float rib_gap;
uniform float rib_thickness;
uniform float seed_phase;
uniform int awake_mask=0;

void fragment() {
	vec2 p=UV;
	float r=length(p);
	float az=atan(p.x,p.y+.00001);
	float closest=floor((az-.3926990817)/.7853981634+.5);
	float a=closest*.7853981634+.3926990817;
	int bed_index=int(mod(closest+8.0,8.0));
	bool awake=(awake_mask & (1<<bed_index))!=0;
	vec2 radial=vec2(sin(a),cos(a));
	vec2 q=p-radial*bed_radius;
	vec2 local=vec2(dot(q,vec2(radial.y,-radial.x)),dot(q,radial));
	vec3 dirt=texture(soil,p/2.35).rgb;
	vec3 leaves=texture(litter,p/3.25+vec2(.34,.73)).rgb;
	float grain=dot(dirt,vec3(.30,.59,.11));
	float detail=dot(leaves,vec3(.30,.59,.11));
	float roughness_noise=sin(p.x*.72+p.y*.37+seed_phase)*sin(p.y*.91-p.x*.45)+.34*sin(p.x*2.14+p.y*1.19);
	float texture_variation=clamp(.64+grain*1.03+detail*.24,.62,1.24);
	float bed_shape=length(local/vec2(2.12,1.86))+.10*sin(atan(local.y,local.x+.00001)*5.0+a)+.06*sin(p.x*2.8+p.y*3.1);
	float bed=1.0-smoothstep(.84,1.16,bed_shape);

	// Eight radial walking aisles sit between the eight bed centers. The
	// cardinal aisles cross the actual center gaps, not the rib bases.
	float aisle_angle=floor(az/.7853981634+.5)*.7853981634;
	float aisle_distance=abs(sin(az-aisle_angle))*r;
	float aisle=1.0-smoothstep(.62,1.86,aisle_distance+.32*roughness_noise);
	float inner_loop=1.0-smoothstep(.68,1.57,abs(r-(bed_radius-2.65))+.21*roughness_noise);
	float outer_loop=1.0-smoothstep(.68,1.52,abs(r-(bed_radius+2.75))+.17*roughness_noise);
	float middle=1.0-smoothstep(5.0,9.3,r+.37*roughness_noise);

	// A cardinal strip's two rows are split along its true length. The
	// three certified crossings are centered on the gap and beyond either
	// end. Worn earth continues through those routes, even while raised.
	bool east_west=abs(p.x)>abs(p.y);
	float longitudinal=east_west?abs(p.y):abs(p.x);
	float transverse=east_west?abs(p.x):abs(p.y);
	float row_length=(rib_length-rib_gap)*.5;
	float row_offset=(rib_gap+row_length)*.5;
	float row_along=abs(longitudinal-row_offset);
	float row_across=abs(abs(transverse-rib_distance)-rib_width);
	float route_end=abs(longitudinal-(rib_length*.5+1.0));
	float end_track=(1.0-smoothstep(.66,1.63,route_end+.14*roughness_noise))*(1.0-smoothstep(3.0,4.5,abs(transverse-rib_distance)));
	float worn=clamp(max(max(middle,aisle*.81),max(max(inner_loop,outer_loop)*.85,end_track)),0.0,1.0);
	vec3 packed=vec3(.42,.31,.23)*texture_variation;
	vec3 nursery=vec3(.29,.217,.153)*texture_variation*(.84+.20*roughness_noise);
	vec3 base=mix(nursery,packed,worn*.92);
	float rim=smoothstep(arena_radius-1.6,arena_radius-.15,r+.30*roughness_noise);
	base=mix(base,vec3(.095,.105,.064)*texture_variation,rim*.74);

	// Dark, irregular tilled earth with small parallel troughs only inside
	// the soft bed boundaries. No permanent glowing rings.
	float furrows=.5+.5*sin(local.x*12.6+sin(local.y*2.0+a)*1.6+grain*3.2+roughness_noise*.75);
	float broken_furrows=smoothstep(.08,.78,.55+.37*roughness_noise+(grain-.30)*.80);
	vec3 turned=mix(vec3(.165,.102,.082),vec3(.249,.145,.158),awake?1.0:0.0)*texture_variation*mix(.84,1.13,smoothstep(.28,.79,furrows)*broken_furrows);
	base=mix(base,turned,bed);
	float seam=(1.0-smoothstep(row_length*.5-.04,row_length*.5+.30,row_along+.035*roughness_noise))*(1.0-smoothstep(rib_thickness*.5-.03,rib_thickness*.5+.20,row_across+.045*roughness_noise));
	float scuff=(1.0-smoothstep(row_length*.5+.10,row_length*.5+.75,row_along))*(1.0-smoothstep(rib_thickness*.5+.10,rib_thickness*.5+.58,row_across));
	base=mix(base,vec3(.29,.225,.165)*texture_variation,scuff*.47);
	base=mix(base,vec3(.175,.128,.095)*texture_variation,seam*.62);
	ALBEDO=base;
	ROUGHNESS=.98;
}
