// The lab uses reverse-Z and an orthographic camera. Compatibility maps all
// three clip coordinates to [-1, 1]. The other renderers keep Z in [0, 1].
vec3 lab_view_point(vec2 uv, float depth, mat4 inverse_projection) {
	vec3 clip = vec3(uv * 2.0 - 1.0, depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	clip.z = clip.z * 2.0 - 1.0;
#endif
	vec4 point = inverse_projection * vec4(clip, 1.0);
	return point.xyz / point.w;
}
