shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float sample_time = -1.;
uniform float intensity;
uniform float frequency;
uniform float duration;
uniform vec4 tint : source_color;
uniform vec4 stage_color : source_color = vec4(1.0);
uniform float visibility = 1.;
varying float level;
void vertex() { level = VERTEX.y; }
void fragment() {
	float t = sample_time < 0. ? TIME : sample_time;
	float period = 1./frequency;
	float age = mod(t+.11*sin(t*1.37)-level*.09,period);
	float breath = sin(PI*clamp(age/min(duration,period),0.,1.));
	ALBEDO = stage_color.rgb*mix(vec3(1.),tint.rgb,.22)*intensity*breath*breath*(.82+.18*sin(level*6.+t));
	ALPHA = visibility;
}
