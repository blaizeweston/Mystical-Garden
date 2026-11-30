// Long limbs carry the same wood as the receiving buttresses. Keep the current
// stage's bark where it emerges from the Heart and carry the shared chestnut
// farther along the network. UV.y is measured along the limb in metres.
float unifying = smoothstep(soil_radius + .15, soil_radius + 1.45, length(garden_position));
float shared_row = (1. + (4.5 + rise * 191.) / 200.) / 8.;
vec4 common_bark = texture(bark_atlas, vec2(across,shared_row));
vec4 shared_sample = mix(bark, common_bark, unifying);
float olive = smoothstep(.80,1.05,shared_sample.g/max(.001,shared_sample.r))*smoothstep(.12,.70,1.-shared_sample.b/max(.001,shared_sample.g));
float fibre = texture(trunk_grain,vec2(grain.x*1.35+.12*sin(along*1.62)+UV2.y,along*1.64)).r-.5;
vec3 wood = shared_sample.rgb * mix(vec3(.79,.78,.75), vec3(.48,.57,.54),olive);
float wood_luma = dot(wood,vec3(.299,.587,.114));
// Keep the dark furrows. Broad, lit ridges on a low horizontal root pick up
// more orange than the upright sculpture under the same Garden sun.
float crest = smoothstep(.10,.38,wood_luma);
vec3 network_wood=mix(wood,vec3(wood_luma),(.035+.10*crest)*unifying);
ALBEDO = network_wood*(1.+.28*fibre*unifying);
