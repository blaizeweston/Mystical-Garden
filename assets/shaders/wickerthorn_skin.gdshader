shader_type spatial;
render_mode cull_disabled;
// The actual imported UVs carry the bark relief and the face's own fissure.
// The host atlas patch is supplied by the existing tree-bark owner. No
// shared scenery or imported materials are changed.
uniform sampler2D source_albedo : source_color, filter_linear_mipmap;
uniform sampler2D source_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D source_orm : filter_linear_mipmap;
uniform sampler2D face_mask : filter_linear_mipmap;
uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform vec2 uv_a;
uniform vec2 uv_b;
uniform vec2 uv_c;
uniform vec3 bark_color=vec3(1.0);
uniform float local_tone=1.0;
uniform float camouflage : hint_range(0.0,1.0)=0.0;
uniform float reveal : hint_range(0.0,1.0)=1.0;
uniform float glow_strength : hint_range(0.0,2.0)=0.42;
void fragment(){
	vec3 source=texture(source_albedo,UV).rgb;
	vec2 q=fract(vec2(UV.x*1.5,UV.y*2.0));
	if(q.x+q.y>1.0)q=vec2(1.0)-q;
	vec3 tree=texture(pigment,uv_a+(uv_b-uv_a)*q.x+(uv_c-uv_a)*q.y).rgb*bark_color*local_tone;
	float detail=clamp(dot(source,vec3(.2126,.7152,.0722))*.75+.70,.72,1.15);
	// The Wilds actor fill otherwise makes the supplied brown cane
	// texture read like bone. Keep its grain and moss, with a matte tone.
	vec3 base=mix(source*vec3(.72,.66,.60),tree*detail,camouflage);
	float fissure=smoothstep(.11,.72,texture(face_mask,UV).r);
	vec3 sage=vec3(.36,.54,.29);
	ALBEDO=mix(base,mix(vec3(.025,.032,.019),sage,reveal*.58),fissure);
	EMISSION=sage*glow_strength*reveal*fissure;
	NORMAL_MAP=texture(source_normal,UV).rgb;
	NORMAL_MAP_DEPTH=1.0;
	ROUGHNESS=mix(max(.82,texture(source_orm,UV).g),.92,camouflage);
	METALLIC=0.0;
	SPECULAR=.18;
}
