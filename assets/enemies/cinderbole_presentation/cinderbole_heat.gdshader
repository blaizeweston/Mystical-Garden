shader_type spatial;
uniform sampler2D source_albedo : source_color, filter_linear_mipmap;
uniform sampler2D source_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D source_orm : filter_linear_mipmap;
uniform sampler2D heat_mask : filter_linear_mipmap;
uniform vec4 heat_tint : source_color = vec4(1.0,.29,.055,1.0);
uniform float crack_stage = 0.0;
uniform float heat = 0.0;
uniform float idle_clock = 0.0;
uniform float intensity = 1.0;
uniform float hit_flash = 0.0;

void fragment(){
	vec3 bark=texture(source_albedo,UV).rgb;
	vec3 masks=texture(heat_mask,UV).rgb;
	float fissure=mix(masks.r,max(masks.r,masks.g*.83),step(.5,crack_stage));
	fissure=max(fissure,masks.b*.71*step(1.5,crack_stage));
	float flicker=.90+.10*sin(idle_clock*2.8+UV.x*19.0+UV.y*11.0);
	float hot=clamp(fissure*(.96+.22*crack_stage+.31*heat),0.0,1.0);
	float ash=smoothstep(.20,.57,dot(bark,vec3(.2126,.7152,.0722)));
	vec3 charcoal=bark*mix(.27,.55,ash)*vec3(.84,.87,.90);
	ALBEDO=mix(charcoal,heat_tint.rgb,hot*.35*clamp(intensity,0.0,1.0));
	ALBEDO=mix(ALBEDO,vec3(.60,.48,.39),hit_flash*.13);
	EMISSION=heat_tint.rgb*fissure*(.70+.35*crack_stage+.95*heat)*flicker*intensity;
	NORMAL_MAP=texture(source_normal,UV).rgb;
	NORMAL_MAP_DEPTH=1.0;
	ROUGHNESS=max(.78,texture(source_orm,UV).g);
	METALLIC=0.0;
	SPECULAR=.15;
}
