shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform float heave;
uniform float warning;
uniform vec2 observer;
uniform float sight;
varying vec2 floor_point;
varying float crest;

void vertex() {
	float radial = length(VERTEX.xz);
	float rise = smoothstep(radial - 1.3, radial + 0.25, warning);
	float depth = mix(-0.32, -0.06, rise);
	crest = clamp(VERTEX.y, 0.0, 1.0);
	VERTEX.y = mix(depth + crest * 0.105, VERTEX.y, heave);
	floor_point = VERTEX.xz;
}

void fragment() {
	if (distance(floor_point, observer) > sight) { discard; }
	vec3 grain = texture(bark, UV).rgb;
	ALBEDO = grain * vec3(1.03, 0.81, 0.64);
	ROUGHNESS = 0.93;
	EMISSION = grain * (0.08 + heave * 0.22) + vec3(0.105,0.04,0.008) * heave * crest;
}
