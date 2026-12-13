shader_type spatial;
render_mode cull_disabled;

// Pinnae atlas, UV2.x holds the tissue or the individual petal index.
// The veil uses a cutout, so a cluster doesn't need transparent sorting.
uniform sampler2D pinnae : source_color, filter_linear_mipmap, repeat_disable;
uniform int strain = 0;
uniform vec3 pollen_tint : source_color = vec3(.58, .88, .63);
uniform float seconds = 0.;
uniform float strength = 0.;
uniform float energy = 1.;
uniform float flashing = 0.;

void vertex() {
    if (round(UV2.x * 16.) == 6.) {
        float t = fract(UV.x + seconds * (.63 + UV.y * .29));
        float a = UV.y * 6.283185 + t * 1.28;
        VERTEX *= sin(t * 3.141593) * (.019 + .022 * UV.x);
        VERTEX.xz += vec2(cos(a),sin(a)) * (.17 + .69*t + .19*UV.x);
        VERTEX.y += .28 + t * (.7 + .29*UV.y);
    }
}

void fragment() {
    int kind = int(round(UV2.x * 16.));
    vec3 pigment = COLOR.rgb;
    vec3 glow = vec3(0.);
    ROUGHNESS = .72;
    SPECULAR = .16;
    if (kind >= 8 || kind == 4) {
        int i = kind - 8;
        bool marked = strain == 1 || (strain == 0 ? i % 2 == 0 : i % 4 < 2);
        int tile = kind == 4 ? 5 : (marked ? strain : (strain == 0 ? 3 : 4));
        vec2 texel = clamp(UV, vec2(.018), vec2(.982)) * vec2(340.,512.);
        texel += vec2(2. + float(tile % 3) * 340., tile >= 3 ? 512. : 0.);
        vec3 ink = texture(pinnae, texel / 1024.).rgb;
        if (kind == 4) {
            if (ink.r < .43) { discard; }
            pigment = mix(vec3(.29,.18,.11),vec3(.58,.49,.38),ink.r);
        } else {
            pigment = pow(ink,vec3(.79)) * .56 + vec3(.091,.075,.087);
            glow = pollen_tint * .08 * strength * (1.-smoothstep(.06,.51,1.-UV.y));
        }
    } else if (kind == 0 || kind == 5) {
        float fibre = sin(UV.x*43. + sin(UV.y*10.)*2. + sin(UV.x*21.));
        pigment = pigment * (1.15 + .22*fibre) + vec3(.226,.171,.127);
    } else if (kind == 1) {
        pigment = vec3(.148,.059,.113) + .11*pollen_tint;
    } else if (kind == 2) {
        pigment = mix(pollen_tint, vec3(.081,.026,.047), UV.y);
    } else if (kind == 3) {
        pigment = mix(pollen_tint,vec3(1.,.89,.68),.48);
        glow = pollen_tint * (.06 + .37*strength);
        ROUGHNESS = .27;
    } else if (kind == 6) {
        pigment = pollen_tint;
        glow = pollen_tint * 1.23;
    }
    ALBEDO = mix(pigment,vec3(1.,.86,.77),.55*flashing);
    EMISSION = .208*pigment + glow*energy + vec3(.21,.15,.14)*flashing;
}
