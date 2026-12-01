shader_type spatial; render_mode cull_disabled;
uniform sampler2D wood : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 axis; uniform bool mire;
varying vec3 p; varying vec2 uv2;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;uv2=UV;}
void fragment(){
	vec2 across=vec2(-axis.y,axis.x);
	vec2 grain=vec2(dot(p.xz,across)*.60+p.y*.45+sin(uv2.y*4.+uv2.x*2.)*.055,dot(p.xz,axis)*.29);
	vec3 base=texture(wood,grain).rgb;
	float moss=smoothstep(.35,.82,sin(uv2.y*8.+cos(uv2.x*10.))*.5+.5)*.26;
	ALBEDO=mix(base*vec3(.71,.63,.52),base*vec3(.38,.55,.36),moss*(mire?1.4:1.));
	ROUGHNESS=.96;
}
