shader_type spatial;
render_mode cull_disabled;

// One two-sided surface per animated part. Keep the veins in the frond’s
// own growth coordinates while its surface unfolds.
uniform float energy = 1.;
uniform float charge = 0.;
uniform float echo = 0.;
uniform float flash = 0.;

void fragment() {
    int tissue = int(UV2.x * 8.);
    float r = 1. - UV.y;
    float v = abs(2. * UV.x - 1.);
    vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.88));
    float glow = 0.;
    ROUGHNESS = .72;
    if (tissue == 1) {
        // Short side veins branch in pairs. Filter the gilt down to a
        // hint of light as the pleats approach a single screen pixel.
        float fork = (r - .225 * v - .038 * sin(v * 3.14)) * 6.6;
        float widths = max(.025, fwidth(fork));
        float branch = 1. - smoothstep(.0, .038 + widths, abs(fract(fork) - .5));
        branch *= (.06 / (.06 + widths)) * (1. - smoothstep(.48,.94,v));
        float spine = 1. - smoothstep(.005,.033 + .6*fwidth(v),v);
        float vein = max(branch,spine) * smoothstep(.04,.34,r);
        dye *= .96 + .105 * sin(v*22. + 1.96*r);
        dye = mix(dye,vec3(.95,.49,.23),vein * .74);
        glow = vein * (.36 + charge) + charge * .34 * smoothstep(.0,.88,r);
        ROUGHNESS = .53;
    } else if (tissue == 2) {
        dye *= vec3(1.08,1.02,1.);
        glow = .08 + charge * .24;
    } else if (tissue == 3) {
        dye = mix(dye,vec3(.98,.9,.69),.25) * .77;
        glow = .18 + .12 * charge;
        ROUGHNESS = .38;
    } else if (tissue == 4) {
        dye = vec3(1.,.52,.11);
        glow = .4;
    } else {
        dye *= 1. + .14 * sin(19.*UV.x + 3.*r);
    }
    float gray = dot(dye,vec3(.32,.56,.12));
    dye = mix(dye, mix(dye,vec3(gray),.59) * vec3(1.08,1.13,1.52), echo);
    ALBEDO = dye;
    EMISSION = dye * (.18 + energy * glow) + flash * vec3(.32,.2,.14);
    SPECULAR = .23;
}
