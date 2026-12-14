shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform float reveal=1.;
uniform float camouflage=0.;
uniform vec2 uv_a;
uniform vec2 uv_b;
uniform vec2 uv_c;
uniform vec3 bark_color=vec3(1.);
uniform float local_tone=1.;
uniform int kind;
uniform sampler2D pigment:source_color, filter_linear_mipmap;
float hash(vec2 v) {
    vec3 p=fract(v.xyx*vec3(.1031,.11369,.13787));
    p+=dot(p,p.yzx+19.19);
    return fract((p.x+p.y)*p.z);
}
float noise(vec2 p) {
    vec2 u=fract(p);
    u=u*u*(3.-2.*u);
    vec2 b=floor(p);
    return mix(mix(hash(b),hash(b+vec2(1,0)),u.x),mix(hash(b+vec2(0,1)),hash(b+vec2(1,1)),u.x),u.y);
}
void fragment(){
    vec2 p=UV;
    p.x+=.092*noise(p*vec2(3.,4.5))+.032*noise(p*vec2(14.,13.))+.004*sin(p.y*68.);
    float large=noise(p*vec2(9.,5.));
    float n=noise(p*vec2(51.,5.));
    float n2=noise(p*vec2(115.,22.));
    float r=noise(p*vec2(23.,6.))*.55+n*.27+.18*n2;
    float crack=smoothstep(.10,.375,r);
    float fiber=.43*crack+.53*r+.29*n2+.44*n+.22*large;
    float moss=smoothstep(.56,.81,noise(UV*vec2(6.,9.))*.66+.21*large+.21*n);
    vec3 tint=pow(max(COLOR.rgb,vec3(.002)),vec3(.59));
    vec3 bark=mix(vec3(dot(tint,vec3(.44,.41,.15))),tint,.72)*vec3(.93,.95,.94);
    bark*=mix(vec3(1.),vec3(.57,.83,.32),moss);
    // Reuse a triangle of this host's bark atlas, tinted like the tree batch.
    vec2 q=fract(UV*vec2(1.5,2.));
    if(q.x+q.y>1.)q=vec2(1.)-q;
    vec3 host=texture(pigment,uv_a+(uv_b-uv_a)*q.x+(uv_c-uv_a)*q.y).rgb*bark_color*local_tone;
    float small=noise(p*vec2(43.,60.));
    float cut=1.-smoothstep(.015,.087,abs(.46-r));
    vec3 cane=bark*(.075+.73*fiber)*mix(.53,1.,crack)*(.86+.27*small)*(1.-.13*cut);
    ALBEDO=mix(cane,host*(.71+.17*fiber),camouflage);
    ROUGHNESS=.8-.18*r;
    if(kind==1){
        float vein=1.-smoothstep(.0,.043,abs(UV.x-.5));
        float detail=sin((UV.y-abs(UV.x-.5)*.24)*54.);
        ALBEDO=mix(tint*(.71+.15*vein+.14*detail),host*.71,camouflage);
    }
    if(kind==2){
        ALBEDO=mix(vec3(.052,.034,.019),vec3(.26,.65,.32),reveal);
        EMISSION=vec3(.39,.83,.36)*reveal*.57;
    }
}
