shader_type spatial;
render_mode cull_disabled;
// The exact walkable polygon supplies planar metre UVs. This is only a
// painted floor: the channels, petals and soil islands have no collision.
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D litter : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float anchor_radius;
uniform float seed_phase;
uniform vec4 path_tint : source_color = vec4(.43,.34,.36,1.0);
uniform vec4 bed_tint : source_color = vec4(.16,.12,.16,1.0);
uniform vec4 petal_tint : source_color = vec4(.57,.41,.47,1.0);

float hash_cell(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

void fragment() {
	vec2 p=UV;
	float az=atan(p.x,p.y+.00001);
	float a=floor((az-.5235987756)/1.0471975512+.5)*1.0471975512+.5235987756;
	vec2 dir=vec2(sin(a),cos(a));
	vec2 q=p-dir*anchor_radius;
	vec2 local=vec2(dot(q,vec2(dir.y,-dir.x))/2.0,dot(q,dir)/2.15);
	vec3 dirt=texture(soil,p/2.2).rgb;
	vec3 leaves=texture(litter,p/2.7+vec2(.41,.27)).rgb;
	float texture_grain=dot(dirt,vec3(.30,.59,.11));
	float irregular=length(local)+.11*sin(atan(local.y,local.x+.00001)*5.0+a)+.07*sin(p.x*3.36+p.y*2.19);
	float bed=1.0-smoothstep(.78,1.15,irregular);
	float center=1.0-smoothstep(1.6,2.7,length(p));
	float grain=clamp(.62+texture_grain*1.2,.57,1.21);
	vec3 base=mix(path_tint.rgb*grain,bed_tint.rgb*(.77+texture_grain*.9),max(bed,center));
	float variation=sin(p.x*.81+p.y*.24+seed_phase)*sin(p.y*.66-p.x*.59)+.43*sin(p.x*1.79-p.y*1.35);
	float moss=smoothstep(.10,.93,variation+(texture_grain-.27)*.65);
	float perimeter=smoothstep(10.5,12.9,length(p)+variation*.48);
	base=mix(base,vec3(.091,.104,.063)*grain,clamp(moss*.31+perimeter*.76,0.0,.95));
	base*=.84+.38*dot(leaves,vec3(.30,.59,.11));
	// Flattened fallen petals in scattered soft shapes, no sprite rectangles.
	vec2 tile=p/.33;
	vec2 cell=floor(tile);
	float random=hash_cell(cell+vec2(seed_phase,7.0));
	vec2 offset=vec2(hash_cell(cell+vec2(19.0,5.0)),hash_cell(cell+vec2(11.0,29.0)))*.50+.25;
	vec2 uv=fract(tile)-offset;
	float theta=random*6.2831853;
	vec2 rotated=mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)))*uv;
	float petal=1.0-smoothstep(.77,1.04,length(rotated/vec2(.25,.115)));
	petal*=step(.61-bed*.16,random)*(.63+.37*sin(random*21.0));
	base=mix(base,petal_tint.rgb*(.73+.24*random),petal*.78);
	ALBEDO=base;
	ROUGHNESS=.98;
}
