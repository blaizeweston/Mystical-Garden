shader_type spatial;
render_mode cull_disabled;

// UV follows a growing root or sheet of bark. UV2 identifies the tissue.
uniform float seconds = 0.;
uniform float stride = 0.;
uniform float walking = 0.;
uniform float flashing = 0.;
uniform float energy = 1.;
uniform float tension = 0.;
uniform float sweep = 0.;
uniform vec2 sector_fit = vec2(1.);

void vertex() {
    float part = floor(UV2.x*8.);
    if (part < 3.5) {
        // Move adjacent fronds, peeling bark and feeder roots together.
        float a = atan(VERTEX.x,VERTEX.z);
        float foot = sin(stride + 4.*a);
        float weight = smoothstep(.24,.85,length(VERTEX.xz))*walking;
        VERTEX.z += weight*.089*foot;
        VERTEX.y += weight*.082*max(0.,cos(stride+4.*a));
        VERTEX.y *= 1.+.045*sin(3.1*seconds+2.*a);
    } else if (sweep>0.) {
        float r = length(VERTEX.xz);
        float w = sweep*smoothstep(.30,.93,r);
        float angle = atan(VERTEX.x,VERTEX.z)*mix(1.,sector_fit.y,w);
        VERTEX.xz = vec2(sin(angle),cos(angle))*r*mix(1.,sector_fit.x,w);
    }
}

void fragment() {
    float part = floor(UV2.x*8.);
    float grain = UV.x+.022*sin(9.*UV.y+UV.x*4.);
    float vein = .5+.5*cos(grain*50.27+sin(17.*UV.y));
    float edge = pow(vein,6.);
    float plum = smoothstep(.65,1.1,COLOR.b/max(.002,COLOR.r));
    vec3 base = pow(COLOR.rgb,vec3(.81)) * vec3(.98,.94,.94);
    base = mix(base,base*vec3(.86,1.05,1.72),plum);
    base *= .84+.20*vein+.15*edge;
    float fray = part==1. || part==5. ? smoothstep(.39,.5,abs(UV.x-.5)) : 0.;
    float active_root = part>=3.5 ? tension : .28*tension;
    vec3 sap = vec3(.82,.40,.15)*(edge*.16+.19*fray+.072)*active_root;
    ALBEDO = base;
    ROUGHNESS = .48+.16*plum;
    SPECULAR = .27;
    EMISSION = base*.27 + mix(vec3(.062,.023,.007),vec3(.062,.041,.085),plum) + sap*energy + vec3(.24,.14,.096)*flashing;
}
