shader_type spatial;
// The projection contains the subsurface root fan and air, not the terrain.
// UV2 carries the rolled meniscus and a separate flag for the raised leaves.
uniform sampler2D amber : source_color, filter_linear_mipmap, repeat_disable;
uniform float clock;
uniform float flow;
uniform float wet = 1.0;
uniform float flashing;
uniform float front_start = 5.0;
varying float along;

void vertex() {
    along = VERTEX.z;
    float ripple = sin(VERTEX.z * 6.5 - clock * 3.3 + sin(VERTEX.x * 5.0));
    VERTEX.y *= 1.0 + flow * ripple * 0.065;
}

void fragment() {
    float lip = UV2.x;
    float leaf = UV2.y;
    vec3 tissue = texture(amber, UV).rgb;
    // At distance the last texel of the projected outline can sample outside the mat.
    vec3 sap = vec3(0.89, 0.46, 0.095);
    tissue = mix(tissue, sap, lip * 0.78);
    vec3 n = normalize(NORMAL);
    float edge = pow(1.0 - max(0.0, dot(n, VIEW)), 3.0);
    vec3 reflection = reflect(-VIEW, n);
    float band = reflection.y + 0.12 * reflection.x + 0.045 * sin(clock * 2.0 + 18.0 * UV.x);
    float sky = 1.0 - smoothstep(0.02, 0.09, abs(band - 0.63));
    float glint = wet * (1.0 - 0.77 * leaf) * (sky * 0.24 + edge * 0.2);
    // Highlight only the currently damaging band. Recovery has no bright front.
    float leading = smoothstep(front_start, front_start + 0.39, along);
    ALBEDO = mix(tissue * vec3(0.705, 0.585, 0.54), vec3(1.0, 0.91, 0.74), flashing * 0.52);
    EMISSION = tissue * mix(0.198, 0.183, leaf) + vec3(1.0, 0.94, 0.76) * glint
        + sap * (lip * 0.16 + leading * 0.24) + vec3(flashing * 0.19);
    ROUGHNESS = mix(0.68, mix(0.22, 0.43, leaf), clamp(wet, 0.0, 1.0));
    SPECULAR = mix(0.15, 0.48, clamp(wet, 0.0, 1.0));
}
