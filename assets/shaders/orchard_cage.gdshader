shader_type spatial;
render_mode cull_disabled;

// Move around the live rim without scaling the wood's cross section.
// The continuous low braid tracks the boundary. Only the outer shoots heave.
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform float rest_radius;
uniform float radius;
uniform float growth = 1.0;
uniform float release_amount;
varying float ridges;
varying float soil;

void vertex(){
	vec2 ray = normalize(VERTEX.xz);
	float a = atan(ray.y,ray.x);
	float drift = 0.5+0.5*sin(9.0*a + sin(15.0*a)*1.7 + UV2.x);
	float crest = 0.5+0.5*sin(17.0*a + 26.0*growth + 4.0*drift);
	float push = smoothstep(0.01,0.16,growth)*(1.0-smoothstep(0.8,1.0,growth));
	float rise = smoothstep(0.0,0.23+0.24*drift,growth);
	float bury = smoothstep(0.0,0.64+0.36*drift,release_amount);
	float arch = UV2.y;
	float top = max(0.0,VERTEX.y);
	VERTEX.xz += ray*(radius-rest_radius + arch*top*push*(0.09-0.26*crest) + 0.21*bury);
	VERTEX.y *= mix(0.16,1.0,rise)*(1.0-0.91*bury);
	VERTEX.y += top*arch*push*(0.62*crest-0.18) - bury*0.53;
	soil = smoothstep(-0.08,0.65,VERTEX.y);
	ridges = (0.76+0.24*drift)*(0.95+0.09*cos(25.13*UV.x+3.0*UV.y));
}

void fragment(){
	vec3 grain = texture(bark,UV).rgb;
	grain = mix(grain, texture(bark, UV*vec2(2.3,1.2)+vec2(0.22,0.19)).rgb, 0.33);
	ALBEDO = grain*vec3(0.78,0.61,0.48)*ridges*mix(0.55,1.1,soil);
	ROUGHNESS = 0.94;
	EMISSION = grain*0.052*soil;
}
