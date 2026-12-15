shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Each lane starts on the same animated seed. Distances are relative to the
// actor in this lane's frame, including the terrain-shortened outer limit.
instance uniform vec3 seed;
instance uniform vec4 front; // inner edge, clipped reach, pulse phase, extension
instance uniform float braid;

varying float sap;

void vertex() {
	float t = UV.x;
	float u = t * front.w;
	float spread = smoothstep(0.0, 0.80, u);
	float cycle = fract(front.z + 0.14 - u * 0.22);
	float push = smoothstep(0.0, 0.29, cycle) * (1.0 - smoothstep(0.29, 0.92, cycle));
	float sway = braid + 6.283185 * (front.z - u * 0.79);
	float weave = sin(u * 3.141593);
	float stride = front.y - front.x;
	float crest = 0.5 + 0.5 * cos(braid);

	// Cast outward from the seed, twist around one another, then sink only
	// into the live crescent. Some tips hook back while others press forward.
	float plunge = 0.79 + 0.063 * sin(braid);
	float foot = smoothstep(plunge, 1.0, u);
	float curl = 0.5 + 0.5 * sin(braid * 2.3 + 1.1);
	float toe = front.x + stride * (0.31 + 0.52 * curl);
	float bend = min(u / plunge, 1.0);
	float drop = smoothstep(0.025 + 0.15 * crest, 1.0, bend);
	float reach = 1.0 - pow(1.0 - bend, 1.85);
	vec3 spine;
	spine.x = seed.x * (1.0 - spread) + weave * (0.132 * sin(braid + 10.0 * u) + 0.046 * sin(sway));
	spine.y = mix(seed.y, 0.054, drop);
	spine.y += weave * (0.13 * cos(braid + 10.0 * u) + 0.075 * sin(sway + 1.0) + 0.10 * push);
	spine.z = mix(seed.z, toe, reach) + (0.104 * cos(braid + 11.0 * u) + 0.088 * push) * weave;
	spine.z = mix(spine.z, front.x + stride * (0.99 - 0.49 * pow(curl, 4.0)), foot);
	spine.y = max(spine.y, 0.064) + foot * (0.052 + 0.09 * push + 0.068 * sin(braid) + 0.091 * sin(3.141593 * foot));

	// Turn the tube sections down with the descending strands.
	float pitch = smoothstep(0.12, 0.5, bend) * (1.0 - smoothstep(0.80, 1.0, bend)) * 1.27;
	mat2 roll = mat2(vec2(cos(pitch),sin(pitch)),vec2(-sin(pitch),cos(pitch)));
	float swell = mix(0.78, 1.13, push) * smoothstep(0.0, 0.26, front.w);
	vec3 detail = VERTEX * swell;
	detail.xy *= mix(0.32, 1.0, smoothstep(0.0, 0.18, u));
	detail.z *= min(1.0, stride * 2.0);
	detail.yz = roll * detail.yz;
	VERTEX = spine + detail;
	VERTEX.y = max(VERTEX.y, 0.012);
	// Keep the fanned-out extremities inside the visible lane reach.
	float radius = length(VERTEX.xz);
	if (radius > front.y) {
		VERTEX.xz *= front.y / radius;
	}
	NORMAL.yz = roll * NORMAL.yz;
	sap = push * push * (0.24 + 0.76 * crest);
}

void fragment() {
	float grain = UV.y;
	float seam = smoothstep(0.74, 0.97, grain);
	float fiber = 0.5 + 0.5 * sin(58.0 * grain + UV.x * 23.0 + 2.6 * sin(UV.x * 19.0));
	float groove = 0.5 + 0.5 * cos(26.0 * grain + 1.2 * sin(UV.x * 11.0));
	ALBEDO = COLOR.rgb * vec3(0.65,0.58,0.47) * (0.46 + 0.48 * grain + 0.28 * fiber + 0.17 * groove);
	ROUGHNESS = 0.83;
	EMISSION = vec3(0.62, 0.29, 0.045) * (0.075 + 0.71 * sap) * seam * (0.69 + 0.31 * fiber);
}
