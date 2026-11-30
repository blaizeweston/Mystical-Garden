// A beat is emitted as the Heart first reaches its bright crest. Every
// downstream sample delays that same emission by the distance through the wood.
float sap_clock(float t) {
	return t + .11 * sin(t * 1.37);
}
float crest_age(float cycle, float breath_length) {
	return .37 * min(breath_length, cycle);
}
float heart_beat(float t, float hz, float breath_length) {
	float cycle = 1. / max(.01, hz);
	float age = mod(sap_clock(t), cycle);
	float crest = crest_age(cycle, breath_length);
	float span = min(breath_length, cycle);
	return smoothstep(0.,crest,age) * (1.-smoothstep(.40*span,span,age));
}
float sap_wave(float t, float path, float hz, float breath_length, float travel_rate, float half_width) {
	float v = max(.05, travel_rate);
	float cycle = 1. / max(.01, hz);
	float since_launch = sap_clock(t) - crest_age(cycle,breath_length) - max(0.,path)/v;
	if (since_launch <= 0.) return 0.;
	float phase = mod(since_launch,cycle) / min(.85*cycle,.76 + 2.*half_width/v);
	return smoothstep(0.,.27,phase)*(1.-smoothstep(.32,1.,phase));
}
vec3 sap_color(vec3 sap_tint, float hot) {
	vec3 warm = mix(sap_tint, vec3(.95,.15,.032),.74);
	return mix(warm,vec3(1.,.42,.095),clamp(hot,0.,1.));
}
