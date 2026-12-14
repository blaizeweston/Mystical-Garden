shader_type spatial;
render_mode cull_disabled;

// One two-sided surface treatment. UV2 identifies the sampled tissue,
// UV follows each growth patch. Veins and gills cost no extra geometry.
uniform float energy = 1.;
uniform float charge = 0.;
uniform float spent = 0.;
uniform float flash = 0.;

void fragment() {
    int kind = int(UV2.x * 8.);
    float u = UV.x;
    float t = UV.y;
    float ripple = sin(7. * t + 3. * UV2.y);
    vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.88));
    vec3 light = vec3(0.);
    ROUGHNESS = .78;
    if (kind == 0) {
        float pores = max(0., cos(56. * u + ripple) * sin(32. * t + ripple));
        dye *= .83 + .27 * pores;
    } else if (kind == 1) {
        float gill = .5 + .5 * sin(u * 147. + ripple);
        dye *= .79 + .26 * gill;
        dye = mix(dye, vec3(1.,.79,.66), .74 * smoothstep(.89,1.,t));
    } else if (kind == 2) {
        float ridge = .5 + .5 * cos(u * 55. + t * 28. + ripple);
        dye = mix(dye, vec3(.47,.13,.22), .54 * ridge);
        light = vec3(.39,.092,.024) * charge * ridge * smoothstep(.1,.84,t);
    } else if (kind == 4) {
        float x = abs(u * 2. - 1.);
        float vein = max(1. - smoothstep(.01,.08,x),
                         pow(.5 + .5 * cos(44. * t - x * 10. + ripple), 9.) * x);
        dye = mix(dye * vec3(.79,.76,.73), vec3(1.,.94,.84), .60 * vein);
        light = vec3(1.,.48,.115) * (.045 + .31 * charge) * (1. - smoothstep(.08,.78,t));
        // Small lace openings, leaving the selvage and central rib intact.
        float holes = sin(24. * u + ripple * 2.) * cos(26. * t + x * 5.);
        if (holes > .50 && t > .62 && x > .29 && x < .94) { discard; }
    } else if (kind >= 5) {
        dye *= vec3(.84,.63,.41);
        light = vec3(1.,.30,.032) * (.46 + .84 * charge);
        ROUGHNESS = .28;
    }
    ALBEDO = dye * (1. - .27 * spent);
    EMISSION = ALBEDO * .20 + light * energy * (1. - .94 * spent) + flash * vec3(.33,.20,.14);
    SPECULAR = .27;
}
