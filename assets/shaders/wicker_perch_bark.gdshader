shader_type spatial;
// Reuse a certified low-trunk triangle from the actual host tree's UV
// atlas. Fold the primitive cane UVs into that triangle so bark fragments
// never sample an unrelated leaf or atlas padding.
uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform vec2 uv_a;
uniform vec2 uv_b;
uniform vec2 uv_c;
uniform vec3 bark_color=vec3(1.0);
uniform float local_tone=1.0;
void fragment(){
	vec2 q=fract(vec2(UV.x*1.5,UV.y*2.0));
	if(q.x+q.y>1.0) q=vec2(1.0)-q;
	vec2 sample_uv=uv_a+(uv_b-uv_a)*q.x+(uv_c-uv_a)*q.y;
	ALBEDO=texture(pigment,sample_uv).rgb*bark_color*local_tone;
	ROUGHNESS=.92;
}
