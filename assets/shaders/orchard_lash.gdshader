shader_type spatial;
render_mode cull_disabled;

// UV2.x is the lateral lane. The knotted socket stays planted as the crown turns.
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform float reach;
uniform float half_span;
uniform float turn;
uniform float beat = 1.0; // Seconds from the resolved lash.
uniform float sway;
uniform float sprout = 1.0;
uniform float fall;
uniform float bruised;
varying float sap;
varying float tip;
varying float fluting;

vec3 spine(float u, float lane, float load, float land, float drop) {
	float seed = lane * 5.4;
	float wave = sin(sway + seed + 3.2*u);
	float a = lane * (0.72 + 0.22 * wave) + 0.23 * sin(u*5.7 + seed + sway);
	float f = 1.0 - abs(lane);
	// The loose hooks gather back over the knot and open in the air.
	float z = u * (0.65 + 0.75*f + 0.18*wave) - sin(3.9*u)*0.26 - load*u*1.54;
	float y = 0.30 + (1.28 + 0.35*f + 0.21*wave)*sin(2.28*u) + load*u*1.13;
	vec3 idle = vec3(a*u + 0.13*sin(u*6.9 + seed)*sin(u*3.14159), y, z);
	float angle = (lane + 0.055*sin(6.2*lane)*(1.0-abs(lane))) * half_span;
	float bend = 0.19*sin(u*8.3 + seed)*sin(3.14159*u)*(1.0-abs(lane)*0.85);
	vec3 ray = vec3(sin(angle),0.0,cos(angle));
	vec3 spread = ray * (reach - 0.04)*u + vec3(ray.z,0.0,-ray.x)*bend;
	spread.y = 0.045 + 0.45*(1.0-u)*(1.0-u) + 0.10*sin(8.4*u+seed)*sin(3.14159*u);
	vec3 path = mix(idle,spread,land);
	path.y += 0.94*sin(3.14159*land)*u;
	path.z += 0.26*drop*sin(4.0*u);
	path.x += 0.32*drop*u*sin(seed+2.0*u);
	path.y = mix(path.y,0.16*sin(4.2*u),drop);
	return path;
}

void vertex() {
	float lane = UV2.x;
	float seed = lane*5.4;
	float rise = smoothstep(0.0,1.0,sprout);
	float drop = smoothstep(0.0,0.78,fall);
	float load = smoothstep(-1.30,-0.43,beat)*(1.0-smoothstep(-0.28,0.0,beat));
	float land = smoothstep(-0.39 + 0.068*cos(seed),0.0,beat)*(1.0-smoothstep(0.08+0.048*sin(seed),0.61+0.10*cos(seed),beat));
	tip = 0.0;
	sap = 0.0;
	fluting = 0.0;
	if (lane < 1.5) {
		float u = clamp(VERTEX.z / reach,0.0,1.0);
		drop = smoothstep(0.0,0.8+0.18*sin(seed),fall);
		vec3 p = spine(u,lane,load,land,drop);
		vec3 tangent = normalize(spine(u+0.008,lane,load,land,drop)-p);
		vec3 up = normalize(cross(tangent,vec3(1.,0.,0.)));
		mat3 frame = mat3(cross(up,tangent),up,tangent);
		float yaw = turn * smoothstep(-1.3,-0.56,beat)*(1.0-smoothstep(0.11,0.71,beat));
		mat3 face = mat3(vec3(cos(yaw),0.,-sin(yaw)),vec3(0.,1.,0.),vec3(sin(yaw),0.,cos(yaw)));
		VERTEX = face*(p + frame*vec3(VERTEX.xy,0.0));
		NORMAL = face*frame*NORMAL;
		tip = smoothstep(0.54,0.98,u);
		sap = 0.40 * smoothstep(0.47,0.97,u)*max(load,land);
		fluting = 0.18;
	} else if (lane > 2.5) {
		sap = 0.73 + 0.19*sin(sway) + 0.35*load;
	}
	VERTEX.y = VERTEX.y * rise * (1.0 - drop*0.64) - (1.0-rise)*0.52 - smoothstep(0.52,1.0,fall)*1.35;
	sap *= (1.0-drop)*rise;
}

void fragment() {
	vec3 grain = texture(bark,UV).rgb;
	float ridges = 1.0 + fluting * cos(UV.x*18.85 + 2.2*sin(UV.y*3.0));
	ALBEDO = grain*vec3(0.92,0.71,0.52)*ridges*(0.92+tip*0.85);
	ROUGHNESS = 0.91;
	EMISSION = grain*(0.064 + 0.26*tip) + vec3(0.94,0.32,0.047)*sap + bruised*vec3(0.31,0.14,0.05);
}
