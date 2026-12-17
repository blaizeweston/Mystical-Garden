shader_type spatial;
render_mode cull_disabled;
// Planar metre UVs follow the existing playable polygon. These marks only
// dress the authored nursery; the authoritative row mask owns collision.
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bed_radius;
uniform float hatch_offset;
uniform float arena_radius;
uniform float rib_distance;
uniform float rib_length;
uniform float rib_width;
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
	float patch=texture(litter,p/7.6+vec2(.048*seed_phase,.71)).g;
	float fleck=texture(soil,(p+vec2(.84,-.93))/.94).r;
	float roughness_noise=.72*sin(p.x*.72+p.y*.37+seed_phase)*sin(p.y*.91-p.x*.45)
		+.34*sin(p.x*2.14+p.y*1.19)+(patch-.35)*1.8+(detail-.32)*.68;
	float texture_variation=clamp(.48+grain*.93+detail*.31+fleck*.37,.52,1.35);
	float theta=atan(local.y,local.x+.00001);
	float bed_shape=length(local/vec2(2.16,1.87))+.074*sin(theta*5.0+a)
		+.036*sin(p.x*2.8+p.y*3.1)+.12*(patch-.34)+.11*(detail-.34);
	float bed=1.0-smoothstep(.67,1.26,bed_shape);

	// Radial trails lead to the beds. Only a committed warning indicates
	// which sections of a nursery seam are safe to cross.
	float aisle_angle=floor(az/.7853981634+.5)*.7853981634;
	float aisle_distance=abs(sin(az-aisle_angle))*r;
	float aisle=1.0-smoothstep(.62,1.86,aisle_distance+.32*roughness_noise);
	float inner_loop=1.0-smoothstep(.68,1.57,abs(r-(bed_radius-2.65))+.21*roughness_noise);
	float outer_loop=1.0-smoothstep(.68,1.52,abs(r-(bed_radius+2.75))+.17*roughness_noise);
	float middle=1.0-smoothstep(5.0,9.3,r+.37*roughness_noise);

	// A continuous buried seam spans all possible rib placements.
	bool east_west=abs(p.x)>abs(p.y);
	float row_along=east_west?abs(p.y):abs(p.x);
	float transverse=east_west?abs(p.x):abs(p.y);
	float row_across=abs(abs(transverse-rib_distance)-rib_width);
	float route_end=abs(row_along-(rib_length*.5+1.0));
	float end_track=(1.0-smoothstep(.66,1.63,route_end+.14*roughness_noise))*(1.0-smoothstep(3.0,4.5,abs(transverse-rib_distance)));
	float worn=clamp(max(max(middle,aisle*.81),max(max(inner_loop,outer_loop)*.85,end_track)),0.0,1.0);
	// Bone-dry centre, warmer paths and patches of leaf mould in the shade.
	float footfall=clamp(worn+.10*roughness_noise+.28*(detail-.35),.0,1.);
	vec3 packed=mix(vec3(.402,.244,.19),vec3(.461,.298,.202),footfall)*texture_variation;
	vec3 mould=mix(vec3(.278,.182,.17),vec3(.376,.235,.174),smoothstep(.08,.60,patch+.32*roughness_noise));
	vec3 base=mix(mould*texture_variation,packed,smoothstep(-.24,1.05,footfall));
	float bank=smoothstep(bed_radius+1.16,arena_radius-.09,r+.68*roughness_noise);
	base=mix(base,mould*(.53+leaves),bank*.88);
	base=mix(base,vec3(.13,.139,.10)*texture_variation,smoothstep(arena_radius-1.47,arena_radius,r+.34*roughness_noise));
	float litter_band=smoothstep(.03,.36,detail-grain*.58+.115*roughness_noise);
	base=mix(base,leaves*vec3(.94,.82,.53),litter_band*(.17+.42*(1.-footfall)));

	// Damp loam, shadow in the little hollows and a lip of broken soil.
	// Keep the inner edge open where the runners enter each bed.
	vec2 pocket=vec2(abs(local.x)-hatch_offset,local.y);
	float hollow=length(pocket);
	float lip=1.-smoothstep(.04,.30,abs(bed_shape-.88));
	float channel=sin(13.*hollow+3.*patch+1.4*roughness_noise);
	vec3 turned=mix(vec3(.247,.123,.123),vec3(.311,.177,.213),awake?1.0:0.0);
	turned*=texture_variation*(.98+.16*channel+.34*roughness_noise);
	base=mix(base,turned,bed);
	base*=1.-lip*.41*smoothstep(-1.45,-.89,local.y);
	base*=.5+.5*smoothstep(.31,.83,hollow+.08*roughness_noise);
	if (awake) base+=vec3(.038,.105,.139)*(1.-smoothstep(.23,.89,hollow))*(.87+.13*sin(TIME*2.19+a));

	// Interrupted scuffs at the real banks. No permanent danger outline.
	float scuff=(1.-smoothstep(rib_length*.5-.45,rib_length*.5+.56,row_along))
		*(1.-smoothstep(.04,rib_thickness*.5+.37,row_across+.14*roughness_noise));
	float broken=smoothstep(-.16,.78,roughness_noise+.5*patch+.32*sin(4.6*row_along));
	base=mix(base,vec3(.22,.114,.101)*texture_variation,scuff*(.32+.52*broken));
	ALBEDO=base;
	ROUGHNESS=mix(.96,.78,bed);
}
