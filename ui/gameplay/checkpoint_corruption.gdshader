shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float phase : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 roots = texture(TEXTURE, UV);
	float grain = dot(roots.rgb, vec3(0.299, 0.587, 0.114));
	float strand = smoothstep(0.11, 0.55, grain) * roots.a;
	float angle = atan(UV.y - 0.5, UV.x - 0.5);
	// A short arc travels the border in two soft beats, then settles.
	float arc = pow(max(0.0, cos(angle - TAU * phase + 0.6)), 5.0);
	float wave = sin(TAU * phase);
	float light = strand * arc * (0.27 + 0.73 * wave * wave);
	COLOR = vec4(0.68, 0.32, 0.92, light);
}
