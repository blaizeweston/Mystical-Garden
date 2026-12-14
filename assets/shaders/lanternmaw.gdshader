shader_type spatial;
render_mode cull_disabled;

// Growth follows the authored tissue. Only the runner needs fitting to the
// roster's offset, which need not be the direction of the bite.
uniform vec3 base_fit = vec3(0.);
uniform vec3 tip_fit = vec3(0.);
uniform float energy = 1.;
uniform float charge = 0.;
uniform float hidden_husk = 0.;
uniform float flashing = 0.;

void vertex() {
    int tissue = int(floor(UV2.x * 10.));
    if (tissue == 6 || tissue == 7) {
        float base_weight = (1. - smoothstep(.36,1.53,VERTEX.y)) * (1. - smoothstep(-.38,.29,VERTEX.z));
        VERTEX += base_fit * base_weight + tip_fit * smoothstep(.22, 1.14, VERTEX.z);
    }
}

void fragment() {
    int tissue = int(floor(UV2.x * 10.));
    float rib = .5 + .5 * cos(UV.x * 36. + sin(UV.y * 8.) + UV2.y * 3.);
    float streak = .5 + .5 * cos(89. * UV.x + 2.1 * sin(12. * UV.y));
    vec3 base = pow(max(COLOR.rgb, vec3(.0001)), vec3(.86));
    base *= .69 + .29 * rib + .16 * streak;
    vec3 glow = vec3(0.);
    float polish = .63;
    if (tissue == 1) {
        base *= vec3(1.12, .95, .87) * (.88 + .48 * smoothstep(.8,1.,UV.y));
    } else if (tissue == 2) {
        float pleat = pow(.5 + .5 * sin(81.68 * UV.x + .5 * sin(7. * UV.y)), 3.);
        base = mix(base * .57, vec3(.13,.15,.046), pleat);
    } else if (tissue == 3) {
        float pearls = pow(max(0.,sin(192. * UV.y) * cos(31. * UV.x)), 5.);
        base = mix(vec3(.016,.22,.20),vec3(.17,.84,.70),.43 * streak + pearls);
        glow = energy * base * .52;
        polish = .27;
    } else if (tissue == 4) {
        base = mix(base, vec3(1.,.66,.24), .54 * UV.y);
        polish = .39;
    } else if (tissue == 5) {
        base = mix(base, vec3(.72,.46,.21), .12 + .68 * UV.y);
    } else if (tissue == 8) {
        float lobe = .5 - .5 * cos(37.699 * UV.x);
        float heart = sin(3.14159 * UV.y);
        base = mix(vec3(.72,.23,.005),vec3(1.,.72,.033),heart);
        glow = energy * vec3(1.,.385 + charge*.17,.012 + .19 * charge)
             * (.59 + .46 * heart + 1.35 * charge) * (1. - .50 * pow(lobe,4.));
        polish = .38;
    } else if (tissue == 9) {
        base *= .64;
    }
    ALBEDO = base * (1. - .46 * hidden_husk);
    EMISSION = glow * (1. - hidden_husk) + ALBEDO * .28 + vec3(.28,.18,.11) * flashing;
    ROUGHNESS = polish;
    SPECULAR = .25;
}
