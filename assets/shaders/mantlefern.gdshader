shader_type spatial;
render_mode cull_disabled;

// Pigment follows the individual fans through all seven poses.
// UV2.x separates timber, root feet and leaves. UV2.y pairs a curl
// with its parent foot. The planted arch stays in its authored plane.
uniform float seconds = 0.;
uniform float walking = 0.;
uniform float stride = 0.;
uniform float braced = 0.;
uniform float grasping = 0.;
uniform float flashing = 0.;
uniform float energy = 1.;

void vertex() {
    float foot = UV2.y*8.;
    float phase = stride+foot*3.65;
    if (UV2.x > .1 && UV2.x < .5) {
        float weight = 1.-smoothstep(.05,.72,VERTEX.y);
        VERTEX.z += .125*weight*walking*sin(phase);
        VERTEX.y += .114*weight*walking*max(cos(phase),0.);
    }
    float height = smoothstep(.23,2.5,VERTEX.y);
    VERTEX.x += height*(.016*sin(seconds*2.1)+.05*walking*sin(stride));
    VERTEX.y += height*(.015*sin(seconds*2.9)+.035*walking*sin(stride*2.));
    if (UV2.x > .75) {
        float wave = sin(5.*VERTEX.x+seconds*3.3+VERTEX.y*2.1);
        VERTEX.z += .023*wave*UV.y*smoothstep(.08,.46,VERTEX.y);
    }
}

void fragment() {
    vec3 ink = COLOR.rgb;
    vec3 glow = vec3(0.);
    ROUGHNESS = .77;
    SPECULAR = .16;
    if (UV2.x > .75) {
        vec2 fan = vec2(UV.x,1.-UV.y);
        float pleat = sin(36.*fan.x+.75*sin(14.*fan.x+fan.y));
        float vein = pow(max(0.,pleat),6.);
        vec3 leaf = pow(ink,vec3(.75)) * vec3(.78,.72,.62)*(.99+.11*pleat+.13*vein) + vec3(.054,.056,.056);
        float violet = smoothstep(.025,.13,ink.b-ink.g);
        vec2 fleck = fract(fan*vec2(6.,3.5))-.5;
        float gold = (1.-smoothstep(.055,.135,length(fleck))) * violet * step(.67,fan.y);
        ink = leaf + vec3(.061,.057,.018)*fan.y;
        ink = mix(ink,vec3(.98,.73,.31),gold);
        glow = leaf*.093 + energy*(gold*vec3(1.,.61,.17)*(.3+.85*braced)
            + violet*vec3(.12,.018,.106)*braced*fan.y);
    } else {
        float grain = sin(UV.x*40.+2.*sin(UV.y*11.)+sin(UV.x*15.));
        ink = pow(ink,vec3(.68))*(.82+.25*grain)+vec3(.20,.102,.047);
        SPECULAR = .05;
        glow = vec3(.055,.026,.009) + vec3(.33,.20,.064)*grasping*energy*(.69+.31*grain);
    }
    ALBEDO = ink;
    EMISSION = .165*ink + glow + vec3(.26,.18,.12)*flashing;
}
