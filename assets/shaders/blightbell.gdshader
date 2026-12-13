shader_type spatial;
render_mode cull_disabled;

// One opaque, double-sided skin. The two halves of the atlas are the
// outside of the bell and the plum throat. UV2.x identifies the tissue.
uniform sampler2D veins : source_color, filter_linear_mipmap, repeat_disable;
uniform float charge = 0.;
uniform float energy = 1.;
uniform float flashing = 0.;

void fragment() {
    float kind = round(UV2.x * 8.);
    vec3 pigment = COLOR.rgb;
    vec3 glow = vec3(0.);
    float rim = pow(1. - clamp(abs(dot(NORMAL,VIEW)),0.,1.), 3.);
    ROUGHNESS = .76;
    SPECULAR = .18;
    if (kind < .5) {
        float grain = sin(42. * UV.x + sin(UV.y * 6.5) + sin(17. * UV.x));
        pigment *= vec3(.73,.67,.64) * (.84 + .15 * grain) + vec3(.045,.036,.028);
    } else if (kind == 1.) {
        pigment += vec3(.056,.068,.05);
    } else if (kind == 2. || kind == 3.) {
        bool throat = kind == 2. && !FRONT_FACING;
        vec2 p = vec2(UV.x, .5 * clamp(UV.y,.012,.988) + (throat ? .5 : 0.));
        vec3 vein = texture(veins, p).rgb;
        pigment = pigment * pow(vein,vec3(1.35)) * vec3(.59,.56,.58) + vec3(.061,.031,.044);
        float lip = smoothstep(.65,1.,UV.y);
        glow = vec3(.20,.016,.34) * charge * (.14 + lip * .46);
        glow += vec3(.07,.049,.062) * rim;
        ROUGHNESS = .57;
        SPECULAR = .18;
    } else if (kind == 4.) {
        pigment *= vec3(1.2,.91,1.15);
        pigment += vec3(.066,.023,.049);
        glow = vec3(.09,.009,.14) * charge;
    } else if (kind >= 5.) {
        glow = vec3(.25,.022,.52) * (kind > 5.5 ? 1. : charge);
        ROUGHNESS = .22;
        SPECULAR = .45;
    }
    ALBEDO = mix(pigment,vec3(1.,.85,.78),flashing*.49);
    EMISSION = pigment*.105 + glow * energy + vec3(.21,.15,.14)*flashing;
}
