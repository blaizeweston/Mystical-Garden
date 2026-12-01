shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D canopy : source_color,filter_linear_mipmap_anisotropic;
varying float tile;

void vertex(){
	// Tied to the actual patch origin, not its packed buffer index.
	// The reclaim owner can repack the visible prefix without changing crowns.
	vec3 at=MODEL_MATRIX[3].xyz;
	float seed=fract(sin(dot(at,vec3(12.9898,17.173,78.233)))*43758.5453);
	tile=floor(seed*8.0);
}
void fragment(){
	vec2 uv=(UV*.97+.015+vec2(mod(tile,4.),floor(tile/4.)))/vec2(4.,2.);
	vec4 tex=texture(canopy,uv);
	if(tex.a<.38) discard;
	// Compress source hue variance: one subdued olive grade shared by all
	// four crowns. Preserve luminance/cluster detail from the real bake.
	// Atlas minification mixes dark gap pixels into opaque foliage. Lift
	// foliage using the border-tree reference, leaving the bark distinct.
	float foliage=smoothstep(0.,.04,tex.g-tex.r);
	ALBEDO=tex.rgb+vec3(.034,.034,.045)*foliage;
	ROUGHNESS=.96; SPECULAR=.10;
}
