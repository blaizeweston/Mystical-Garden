shader_type spatial;
render_mode cull_disabled;

// Growth UV follows the original curves. The second channel selects the
// tissue without splitting the pod or hooks into extra draw surfaces.
uniform float energy = 1.;
uniform float flash = 0.;
uniform float reach_offset = 0.;

void vertex() {
    if (int(UV2.x * 8.) == 3) {
        // A barb has its own UV strip. Bend it with its parent by axial position.
        VERTEX.z += reach_offset * smoothstep(.0, .62, VERTEX.z);
    }
}

void fragment() {
    int kind = int(UV2.x * 8.);
    vec3 dye = pow(max(COLOR.rgb, vec3(.0001)), vec3(.86));
    float vein = sin(34. * UV.x + 2. * sin(5. * UV.y));
    float glow = 0.;
    ROUGHNESS = .63;
    if (kind == 0) {
        // Blue seed coat with dry, gilt margins and a central keel.
        float edge = smoothstep(.91, .997, abs(UV.x * 2. - 1.));
        dye *= .90 + .12 * vein;
        dye = mix(dye, vec3(.82,.47,.14), .59 * edge);
        ROUGHNESS = .39;
    } else if (kind == 1) {
        dye *= .71 + .20 * smoothstep(-.8,.1, vein);
        glow = .075;
    } else if (kind == 2) {
        dye *= .91 + .18 * vein;
    } else if (kind == 3) {
        dye = mix(dye, vec3(.94,.73,.45), .22);
        ROUGHNESS = .37;
        glow = .17;
    } else if (kind == 4) {
        // Facets distinguish the cargo from the more matte seed lining.
        vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
        dye = mix(vec3(.98,.185,.018),vec3(1.,.71,.15),pow(abs(facet.z),4.));
        glow = .98;
        ROUGHNESS = .24;
    }
    ALBEDO = dye;
    EMISSION = dye * (.18 + glow * energy) + flash * vec3(.32,.2,.14);
    SPECULAR = .29;
}
