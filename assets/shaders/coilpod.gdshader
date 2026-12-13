shader_type spatial;
render_mode cull_disabled;

// Tissue and foot index are constant across all keys. The UV runs up
// each shingle and from the base to the tip of each coiling vine.
uniform float seconds = 0.;
uniform float walking = 0.;
uniform float stride = 0.;
uniform float flashing = 0.;
uniform float energy = 1.;
uniform float exposed = 0.;
uniform float active_vine = -1.;
uniform float strike = 0.;
uniform vec2 sector_fit = vec2(1.);

void vertex() {
    float part = floor(UV2.x*8.);
    float foot = (1.-UV2.y)*8.;
    if (part < .5) {
        float gait = stride+foot*3.67;
        float weight = (1.-smoothstep(.04,.39,VERTEX.y))*walking;
        VERTEX.z += .083*weight*sin(gait);
        VERTEX.y += .076*weight*max(0.,cos(gait));
    }
    float height = smoothstep(.17,1.6,VERTEX.y)*(1.-exposed);
    VERTEX.x += height*(.018*sin(seconds*2.3)+.045*walking*sin(stride));
    VERTEX.y += height*(.013*sin(seconds*3.7)+.028*walking*sin(stride*2.));
    if (abs(part-active_vine)<.5 && strike>0.) {
        float influence = smoothstep(.03,.97,1.-UV.y)*strike;
        float heading = atan(VERTEX.x,VERTEX.z)*(1.+influence*(sector_fit.y-1.));
        VERTEX.xz = vec2(sin(heading),cos(heading))*length(VERTEX.xz)*mix(1.,sector_fit.x,influence);
    }
}

void fragment() {
    float part = floor(UV2.x*8.);
    vec3 ink = COLOR.rgb;
    vec3 glow = vec3(0.);
    ROUGHNESS = .73;
    SPECULAR = .22;
    if (part < 1.5) {
        float fiber = sin(UV.x*38.+sin(UV.y*10.));
        ink = pow(ink,vec3(.75))*(.9+.16*fiber)+vec3(.102,.049,.026);
    } else if (part < 3.5) {
        float vein = UV.x+.035*sin(UV.y*7.+UV.x*3.);
        float rib = pow(.5+.5*cos(vein*41.),7.);
        float rim = part>2.5 ? 1. : 1.-smoothstep(.018,.068,min(UV.x,1.-UV.x));
        // Fine branching grain and isolated amber lenticels replace the
        // separate silk and lichen meshes in the close-up study.
        float spine = abs(vein-.47);
        float branch = fract((1.-UV.y-spine*.64+.014*sin(vein*18.))*5.);
        float veins = 1.-smoothstep(.008,.03,min(spine,min(branch,1.-branch)));
        vec2 cells = vec2(vein*5.,UV.y*11.);
        vec2 cell = floor(cells);
        float seed = fract(sin(dot(cell,vec2(33.3,72.9)))*127.94);
        float speck = step(.84,seed)*(1.-smoothstep(.052,.115,length(fract(cells)-.5)));
        ink = ink*vec3(.74,.60,.53)*(.91+.11*rib)+vec3(.05,.024,.012);
        ink = mix(ink,vec3(.54,.28,.095),rim*.75);
        ink *= 1.-.27*veins-.58*speck;
        glow = ink*.055 + rim*energy*vec3(.062,.03,.006)*exposed;
    } else if (part < 4.5) {
        float seam = 1.-smoothstep(.008,.044,abs(UV.x-.5+.005*sin(UV.y*28.)));
        float pips = .5+.5*cos(UV.y*57.-8.*abs(cos(UV.x*3.14)));
        ink = ink*(1.+.55*pips)+vec3(.097,.009,.044);
        glow = vec3(1.,.044,.13)*energy*(.1+seam*(.56+.23*sin(7.*seconds)))*exposed;
        ROUGHNESS = .35;
        SPECULAR = .42;
    } else {
        float charge = abs(part-active_vine)<.5 ? 1. : .14;
        float ridge = .5+.5*cos(UV.x*18.85+UV.y*10.);
        ink = ink*(1.14+.3*ridge);
        glow = vec3(1.,.063,.144)*energy*charge*(.16+.35*(1.-UV.y)+.47*strike);
        ROUGHNESS = .32;
    }
    ALBEDO = ink;
    EMISSION = .135*ink + glow + vec3(.26,.18,.12)*flashing;
}
