shader_type spatial;
render_mode cull_disabled;
uniform sampler2D source_albedo : source_color, filter_linear_mipmap;
uniform sampler2D source_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D source_orm : filter_linear_mipmap;
uniform vec2 seam_a;
uniform vec2 seam_b;
uniform vec3 seam_tint : source_color = vec3(.30,.88,.76);
uniform float tension=0.0;
uniform float strength=1.0;
uniform float hit_flash=0.0;
varying vec3 seed_local;

void vertex(){seed_local=VERTEX;}

// Narrow irregular fissure on the actual seed surface. Both principal
// endpoints are the imported attached seam sockets, not floating sprites.
float crease(vec2 p,vec2 a,vec2 b,float width){
	vec2 d=b-a;
	float t=clamp(dot(p-a,d)/max(dot(d,d),.000001),0.0,1.0);
	vec2 n=normalize(vec2(-d.y,d.x));
	float wobble=.016*(sin(t*9.7)+sin(t*24.0)*.38)*sin(t*PI);
	float dist=length(p-(a+t*d+n*wobble));
	return 1.0-smoothstep(width*.55,width,dist);
}
void fragment(){
	vec3 bark=texture(source_albedo,UV).rgb;
	vec2 p=seed_local.xy;
	vec2 middle=mix(seam_a,seam_b,.52);
	float fine=crease(p,seam_a,seam_b,.010);
	fine=max(fine,crease(p,middle,middle+vec2(.09,-.14),.0055));
	// Also preserve genuinely teal source pigmentation when present.
	float baked=smoothstep(.035,.13,min(bark.g-bark.r,bark.b-bark.r))*smoothstep(.06,.3,bark.g);
	float seam=max(fine,baked)*clamp(strength,0.0,1.0);
	ALBEDO=mix(bark*vec3(.36,.40,.38),seam_tint,seam*.76);
	ALBEDO=mix(ALBEDO,vec3(.9,.87,.75),hit_flash*.38);
	EMISSION=seam_tint*seam*(.54+.36*tension)*strength;
	NORMAL_MAP=texture(source_normal,UV).rgb;
	NORMAL_MAP_DEPTH=1.0;
	ROUGHNESS=max(.80,texture(source_orm,UV).g);
	METALLIC=0.0;
	SPECULAR=.18;
}
