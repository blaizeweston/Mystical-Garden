shader_type spatial;

uniform sampler2D cell_labels : filter_nearest, repeat_disable;
uniform ivec2 label_origin;
uniform float center_spacing = 1.75;
uniform vec2 seed_offset;
uniform vec2 terrain_origin;
uniform sampler2D feature_distances : filter_linear, repeat_disable;
uniform vec2 feature_origin;
uniform vec2 feature_extent;
uniform vec2 feature_size;
uniform float feature_range;
uniform bool feature_mode = false;
uniform int art_mode = 0;
uniform bool botanical_mode = false;
uniform bool wilds_mode = false;
uniform bool drowned_basin = false; // Only the authored boss has a lower water mesh.
uniform bool scenic_exterior = false;
uniform vec3 scenic_cover = vec3(0.0, 1.0, 0.0);
uniform bool garden_frontier = false;
uniform sampler2D garden_perimeter : filter_nearest, repeat_enable;
uniform float garden_reveal = 0.0;
uniform sampler2D wilds_relief_tile : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 biome_mix;
uniform float grain_scale;
uniform float variation;
uniform float trail_blend;
uniform float relief;
uniform float mist;
uniform float light_patches;
uniform float water_motion;
uniform float scenic_water_clock = -1.0;
uniform float water_tint;
uniform float wilds_moisture = 0.0;
uniform vec3 wilds_floor : source_color;
uniform vec3 wilds_water : source_color;
uniform bool continuity_mode = false;
uniform vec3 botanical_ground : source_color;
uniform vec3 botanical_water : source_color;
uniform bool show_water = true;
uniform bool show_paths = true;
uniform bool show_ground = true;
uniform sampler2D leafy_ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D forest_ground : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 meadow_color : source_color;
uniform vec3 meadow_shade : source_color;
uniform vec3 soil_color : source_color;
uniform vec3 soil_shade : source_color;
uniform vec3 forest_floor_color : source_color;
uniform vec3 forest_floor_shade : source_color;
uniform vec3 stone_color : source_color;
uniform vec3 stone_shade : source_color;
uniform vec3 water_color : source_color;
uniform vec3 water_shade : source_color;

uniform float ground_repeat = 2.5;
const float ground_contrast = .83;
uniform sampler2D tile_A : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_A : source_color;
uniform sampler2D tile_B : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_B : source_color;
uniform sampler2D tile_C : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_C : source_color;
uniform sampler2D tile_D : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_D : source_color;
uniform sampler2D tile_E : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_E : source_color;
uniform sampler2D tile_F : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_F : source_color;
uniform sampler2D tile_G : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_G : source_color;
uniform sampler2D tile_H : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 mean_H : source_color;
const float ROOT_3 = 1.732050808;
// A q or r index two steps from the rounded sample is at least sqrt(3)*1.5/2
// away. The kernel dies before that, so changing the 3×3 window adds zero weight.
const float RADIUS_SQUARED = 1.24 * 1.24;
varying vec2 world_xz;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.11369));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x),
		mix(hash(i + vec2(0,1)), hash(i + vec2(1,1)), f.x), f.y);
}

vec2 noise_pair(vec2 p) {
	return vec2(noise2(p), noise2(p + vec2(23.37, 9.13))) * 2.0 - 1.0;
}

float sample_field(vec2 world, out vec4 land, out float water) {
	vec2 p = world / center_spacing;
	vec2 n = p + seed_offset;
	// A shared world-space warp bends the continuous field without moving mesh vertices.
	p += 0.36 * noise_pair(n * 0.49) + 0.15 * noise_pair(n * 1.25)
		+ 0.065 * noise_pair(n * 2.7);
	float r = 2.0 / ROOT_3 * p.y;
	vec2 axial = vec2(p.x - 0.5 * r, r);
	ivec2 center = ivec2(floor(axial + vec2(0.5)));
	ivec2 map_size = textureSize(cell_labels, 0);
	land = vec4(0.0);
	water = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 cell = center + ivec2(x, y);
			ivec2 texel = cell - label_origin;
			if (any(lessThan(texel, ivec2(0))) || any(greaterThanEqual(texel, map_size))) {
				continue;
			}
			int label = int(round(texelFetch(cell_labels, texel, 0).r * 255.0));
			vec2 delta = axial - vec2(cell);
			float squared = dot(delta, delta) + delta.x * delta.y;
			float support = max(0.0, 1.0 - squared / RADIUS_SQUARED);
			float weight = support * support * support * support;
			if (label >= 0 && label < 4) {
				land[label] += weight;
			} else if (label == 4) {
				water += weight;
			}
		}
	}
	float support = dot(land, vec4(1.0)) + water;
	float total = max(support, 0.0001);
	water /= total;
	land /= total;
	return support;
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

vec2 garden_edge(vec2 p) {
	float count = float(textureSize(garden_perimeter, 0).x);
	float sector = fract(atan(p.y, p.x + 0.00001) / TAU) * count;
	float index = floor(sector);
	float step_angle = TAU / count;
	float local_angle = fract(sector) * step_angle;
	vec3 first = texture(garden_perimeter, vec2((index + 0.5) / count, 0.5)).rgb;
	vec3 second = texture(garden_perimeter, vec2((index + 1.5) / count, 0.5)).rgb;
	float a = mix(first.r, first.g, garden_reveal);
	float b = mix(second.r, second.g, garden_reveal);
	// Intersect the ray with the chord between the same two vertices used by the thicket.
	float boundary = a * b * sin(step_angle) / max(b * sin(step_angle - local_angle) + a * sin(local_angle), 0.001);
	return vec2(length(p) - boundary, mix(first.b, second.b, fract(sector)));
}


vec3 tone_sample(vec3 tex, vec3 mean, vec3 palette, float chroma) {
	vec3 l=vec3(.30,.58,.12);
	float avg=max(.015,dot(mean,l));
	float gain=clamp(dot(tex,l)/avg,.32,2.25);
	float value=mix(1.,gain,ground_contrast);
	vec3 art=tex*dot(palette,l)/avg;
	return mix(palette*value,art,chroma*ground_contrast);
}
vec3 pair_tones(vec3 a, vec3 ma, vec3 b, vec3 mb, vec3 ca, vec3 cb, float t, float chroma){
	return mix(tone_sample(a,ma,ca,chroma),tone_sample(b,mb,cb,chroma),t);
}

void fragment() {
	vec2 p = world_xz - terrain_origin;
	vec2 grain = p + seed_offset;
	vec4 land;
	float water;
	float support = sample_field(p, land, water);
	// At the outer rim a warped sample can leave the finite map. Ease back
	// to the welded M02 weights only when the continuous field loses support.
	vec4 rim = vec4(UV, UV2);
	if (scenic_exterior) {
		float verge_noise = noise2(grain * 0.19);
		rim = vec4(0.0, scenic_cover * vec3(0.78 + 0.42 * verge_noise, 0.75 + 0.33 * (1.0 - verge_noise), 0.82 + 0.31 * verge_noise));
		rim /= max(dot(rim, vec4(1.0)), 0.001);
	}
	float rim_weight = 1.0 - smoothstep(0.004, 0.024, support);
	land = mix(land, rim, rim_weight);
	water = mix(water, clamp(1.0 - dot(rim, vec4(1.0)), 0.0, 1.0), rim_weight);

	float macro = noise2(grain * 0.21);
	float patches = noise2(grain * 0.91 + vec2(3.8, 0.7));
	float damp = smoothstep(0.35, 0.82, 0.72 * macro + 0.28 * patches);
	vec2 ownership = vec2(-2.0, 0.0);
	float sanctuary = 1.0;
	if (garden_frontier) {
		ownership = garden_edge(p);
		// Buildable hexes can have holes around existing props or unequal margins.
		// The enclosed ground is continuous, including those non-buildable pockets.
		// Only the narrow fringe under the thicket mixes with the exterior.
		float fringe = 0.28 + 0.12 * patches + 0.09 * macro;
		sanctuary = 1.0 - smoothstep(-fringe, 0.0, ownership.x);
	}
	float bank = smoothstep(0.08, 0.50, water);
	float edge_width = clamp(fwidth(water) * 0.75, 0.035, 0.16);
	float cover = smoothstep(0.50 - edge_width, 0.50 + edge_width, water);
	// The bed stays visible through the colored shallows. Depth comes from the same mask.
	float depth = smoothstep(0.53, 0.96, water);
	float path_weight = 0.0;
	if (feature_mode) {
		vec2 unit = clamp((p - feature_origin) / feature_extent, vec2(0.0), vec2(1.0));
		vec2 texel = (unit * (feature_size - vec2(1.0)) + 0.5) / feature_size;
		vec3 field = (texture(feature_distances, texel).rgb * 2.0 - 1.0) * feature_range;
		// The basin's actual water polygon has a separately rendered lower
		// surface. Dry banks and ordinary Wilds keep this same material.
		if (drowned_basin && field.r < 0.63) { discard; }
		if (scenic_exterior) {
			// The atlas ends outside the barrier. Dry distance fades before its last texel.
			float headroom = min(min(unit.x, 1.0 - unit.x), min(unit.y, 1.0 - unit.y));
			field = mix(vec3(feature_range), field, smoothstep(0.0, 0.057, headroom));
		}
		// Old water cells are substrate in the feature view. Actual water comes from the polygon only.
		land.y += water;
		float clearing = 1.0 - smoothstep(-0.22, 0.30, field.b);
		if (continuity_mode) {
			// Keep mottled substrate through clearings rather than painting a solid meadow stamp.
			float fringe = field.b + (patches - 0.5) * 0.76 + (macro - 0.5) * 0.72;
			clearing = (1.0 - smoothstep(-0.70, 0.96, fringe)) * (0.35 + 0.24 * patches);
		}
		land = mix(land, vec4(1.0, 0.0, 0.0, 0.0), clearing * 0.97);
		float edge = clamp(fwidth(field.r) * 0.70, 0.04, 0.18);
		cover = show_water ? 1.0 - smoothstep(-edge, edge, field.r) : 0.0;
		bank = show_water ? 1.0 - smoothstep(-0.21, 0.54, field.r) : 0.0;
		depth = 1.0 - smoothstep(-1.40, -0.05, field.r);
		water = mix(0.51, 1.0, depth);
		float trail = 1.0 - smoothstep(-0.32 + (patches - 0.5) * 0.3, 0.10, field.g);
		if (continuity_mode) {
			float lip = (patches - 0.5) * (wilds_mode ? 0.46 : 0.21);
			float width = wilds_mode ? trail_blend : 0.35;
			trail = 1.0 - smoothstep(lip - 0.66 * width, lip + 0.34 * width, field.g);
		}
		path_weight = show_paths ? trail : 0.0;
	}
	cover *= sanctuary;
	bank *= sanctuary;
	path_weight *= sanctuary;

	vec2 uv_a = p * 0.37;
	vec2 uv_b = vec2(0.78 * p.x - 0.62 * p.y, 0.62 * p.x + 0.78 * p.y) * 0.55 + vec2(0.32, 0.57);
	vec3 leaf_detail = texture(leafy_ground, uv_a).rgb;
	vec3 soil_detail = texture(forest_ground, uv_b).rgb;
	float leaf_grain = dot(leaf_detail, vec3(0.32, 0.52, 0.16));
	float soil_grain = dot(soil_detail, vec3(0.31, 0.55, 0.14));
	float flecks = noise2(grain * 6.5);
	float small_tufts = smoothstep(0.48, 0.84, noise2(grain * vec2(3.4, 5.2)));
	vec3 meadow = mix(meadow_shade, meadow_color, 0.32 + 0.42 * macro);
	meadow *= (0.51 + 0.75 * leaf_grain + 0.16 * small_tufts) * vec3(1.05, 0.91, 0.92);
	meadow = mix(meadow, leaf_detail * vec3(0.55, 0.65, 0.45), 0.27);
	vec3 soil = mix(soil_shade, soil_color, 0.33 + 0.34 * macro);
	soil *= 0.65 + 0.48 * soil_grain + 0.26 * flecks;
	soil = mix(soil, soil_detail * vec3(0.57, 0.49, 0.41), 0.19);
	vec3 forest = mix(forest_floor_shade * vec3(1.08, 0.83, 0.77), forest_floor_color, patches * 0.51);
	forest *= 0.58 + 0.51 * soil_grain + 0.13 * small_tufts;
	forest = mix(forest, leaf_detail * vec3(0.53, 0.45, 0.31), 0.33);
	forest *= 0.82 + 0.32 * noise2(grain * 0.53);
	// Rotated, warped bands give stone seams at two scales without model-atlas UVs.
	vec2 rock_space = vec2(grain.x + 0.64 * grain.y, grain.y - 0.31 * grain.x);
	rock_space += noise_pair(rock_space * 0.85) * 0.34;
	float rock_face = noise2(rock_space * vec2(1.9, 3.7));
	float grain_rock = noise2(rock_space * vec2(8.0, 13.5));
	float fissure = smoothstep(0.015, 0.105, abs(rock_face + 0.10 * grain_rock - 0.49));
	vec3 stone = mix(stone_shade, stone_color, 0.25 + 0.11 * fissure + 0.30 * patches + 0.29 * grain_rock);
	stone *= vec3(0.93, 0.96, 0.96);


	vec3 legacy_soil=soil;
	float footfall=path_weight;
	if(wilds_mode){
		path_weight*=.10+.16*smoothstep(.33,.78,patches);
	}
	// Continuous world-space warp and rotated second variant. Neither
	// changes cell weights nor moves the signed terrain feature fields.
	vec2 shift=seed_offset*.031;
	vec2 coord=p/ground_repeat+shift;
	coord+=.19*noise_pair(grain*.29)+.065*noise_pair(grain*.86);
	vec2 second_coord=mat2(vec2(.819,.574),vec2(-.574,.819))*coord*.89+vec2(.41,.73);
	float breakup=.25*noise2(grain*.47)+.75*noise2(grain*.20+11.3);
	float mix_grass=smoothstep(.23,.77,breakup*.66+patches*.23+(wilds_mode? .21*footfall:.08));
	float mix_soil=smoothstep(.23,.84,.58*damp+.31*bank+(wilds_mode?.22*wilds_moisture:0.));
	float mix_forest=smoothstep(.2,.77,breakup*.65+damp*.35);
	float mix_stone=smoothstep(.22,.80,breakup*.72+damp*.28);
	float chroma=wilds_mode ? (.22-.15*biome_mix.z) : .37;
	vec3 lush=mix(meadow,vec3(.25,.39,.17),.65);
	vec3 sparse=mix(lush,soil,.52);
	vec3 clay=mix(soil,vec3(.32,.205,.165),wilds_mode?.19:.70);
	vec3 peat=clay*vec3(.68,.73,.75);
	vec3 leaves=mix(forest,soil,.31);
	vec3 moss=mix(forest,lush,.20);
	vec3 grit=mix(stone,soil,.42);
	vec3 moss_stone=mix(stone,forest,.40);
	meadow=pair_tones(texture(tile_A,coord).rgb,mean_A,texture(tile_B,second_coord).rgb,mean_B,lush,sparse,mix_grass,chroma);
	soil=pair_tones(texture(tile_C,coord+vec2(.27,.58)).rgb,mean_C,texture(tile_D,second_coord+vec2(.36,.14)).rgb,mean_D,clay,peat,mix_soil,wilds_mode?chroma:.24);
	forest=pair_tones(texture(tile_E,coord+vec2(.61,.19)).rgb,mean_E,texture(tile_F,second_coord+vec2(.13,.44)).rgb,mean_F,leaves,moss,mix_forest,chroma);
	stone=pair_tones(texture(tile_G,coord+vec2(.13,.81)).rgb,mean_G,texture(tile_H,second_coord+vec2(.75,.42)).rgb,mean_H,grit,moss_stone,mix_stone,chroma);

	float dry_total = dot(land, vec4(1.0));
	vec3 material_color = meadow * land.x + soil * land.y + forest * land.z + stone * land.w;
	// Fade in a continuous sand/gravel bed as the dry confidence vanishes.
	vec3 bed = legacy_soil * (0.76 + 0.22 * flecks) + vec3(0.018, 0.023, 0.019) * patches;
	vec3 dry = mix(bed, material_color / max(dry_total, 0.001), smoothstep(0.02, 0.20, dry_total));
	if (garden_frontier) {
		vec3 woodland = forest * mix(vec3(0.57, 0.64, 0.51), vec3(0.81, 0.84, 0.68), 0.5 * macro + 0.4 * patches);
		woodland += leaf_detail * vec3(0.069, 0.075, 0.045) * small_tufts;
		dry = mix(woodland, dry, sanctuary);
	}
	dry = show_ground ? dry : vec3(0.105, 0.115, 0.106);
	vec3 worn_trail = mix(soil * 1.25, vec3(0.41, 0.33, 0.21), 0.29 + 0.20 * flecks);
	dry = mix(dry, worn_trail, path_weight * (0.69 + 0.21 * patches));
	dry *= mix(vec3(1.0), vec3(0.69, 0.77, 0.73), max(bank, damp * 0.46));

	vec2 flow = vec2(p.x + p.y * 0.29, p.y - p.x * 0.36);
	float water_clock = scenic_water_clock >= 0.0 ? scenic_water_clock : TIME * (wilds_mode ? water_motion : 1.0);
	float eddy = noise2(flow * vec2(1.27, 0.59) + vec2(0.0, -water_clock * 0.12));
	float curl = noise2(flow * 1.9 + vec2(-water_clock * 0.10, water_clock * 0.06));
	float wave_a = sin(2.3 * flow.x + 12.8 * flow.y + 6.0 * eddy - water_clock * 1.3);
	float wave_b = sin(-4.4 * flow.x + 5.7 * flow.y + 5.2 * curl - water_clock * 0.82);
	float ripple = smoothstep(0.62, 1.0, 0.71 * wave_a + 0.29 * wave_b);
	float shimmer = ripple * smoothstep(0.25, 0.85, curl);
	vec3 shallow = mix(bed, water_color * vec3(0.67, 1.05, 1.01), 0.58);
	vec3 deep = water_shade * (0.81 + 0.27 * macro) + vec3(0.013, 0.028, 0.027);
	vec3 water_surface = mix(shallow, deep * (0.89 + 0.18 * damp), depth);
	water_surface += vec3(0.023, 0.034, 0.033) * shimmer * (0.84 - 0.43 * depth);
	water_surface += vec3(0.025, 0.042, 0.030) * (1.0 - smoothstep(0.0, 0.11, abs(water - 0.55))) * (0.55 + 0.45 * patches);
	float bed_detail = (soil_grain - 0.46) * 0.082 * (1.0 - depth);
	water_surface += vec3(bed_detail * 0.58, bed_detail * 0.92, bed_detail);
	if (art_mode == 1) {
		float center = 1.0 - smoothstep(4.6, 10.1, length(p * vec2(1.0, 1.04)) + (patches - 0.5) * 1.25);
		if (continuity_mode) {
			vec2 cast = p - vec2(-0.8, -0.45);
			float dapple = length(vec2(cast.x + 0.23 * cast.y, 0.87 * cast.y))
				+ (macro - 0.5) * 3.1 + (patches - 0.5) * 1.4;
			center = 1.0 - smoothstep(2.0, 11.1, dapple);
			center = max(center, 0.36 * path_weight);
		}
		if (garden_frontier) {
			float fringe = length(p) + (macro - 0.5) * 1.3 + (patches - 0.5) * 0.46;
			float reclaimed = sanctuary * smoothstep(ownership.y - 0.9, ownership.y + 1.2, fringe);
			dry = mix(dry, mix(meadow, soil, 0.18 + 0.36 * patches), reclaimed * (1.0 - path_weight));
			center = max(center, 0.72 * sanctuary) * sanctuary;
		}
		vec3 sheltered = dry * vec3(0.57, 0.64, 0.52);
		vec3 warmed = dry * vec3(.96, .93, .84);
		dry = mix(sheltered, warmed, center);
		water_surface *= vec3(0.66, 0.76, 0.64);
	} else if (art_mode == 2) {
		float waylight = max(0.70 * path_weight, 0.47 * bank);
		float canopies = smoothstep(0.33, 0.72, 0.72 * macro + 0.28 * patches);
		dry *= mix(vec3(0.45, 0.54, 0.47), vec3(0.84, 0.83, 0.66),
			clamp(waylight + 0.54 * canopies + 0.20 * land.w, 0.0, 1.0));
		water_surface *= vec3(0.56, 0.68, 0.59);
	}
	if (botanical_mode) {
		dry *= mix(vec3(1.0), botanical_ground, 0.40 - 0.16 * path_weight);
		water_surface *= mix(vec3(1.0), botanical_water, 0.40);
	}
	float local_roughness = 0.0;
	if (wilds_mode) {
		// Packed, tileable relief: moss cushions, silt and leaf litter, laminated stone.
		vec2 detail_uv = (p + seed_offset * 0.07 + 0.32 * vec2(patches, macro)) * grain_scale / 3.6;
		vec3 detail = texture(wilds_relief_tile, detail_uv).rgb;
		vec3 second = texture(wilds_relief_tile, vec2(-detail_uv.y, detail_uv.x) * 0.53 + 0.37).rgb;
		detail = mix(detail, second, 0.2 + macro * 0.18);
		float moss = smoothstep(0.16, 0.75, detail.r + (macro - 0.5) * 0.48);
		// Broken plates emerge only in mineral pockets. Exposed shale has a softer bedding face.
		float rock_detail = mix(0.44 + 0.18*detail.g, detail.b, 0.28 + 0.52*patches);
		detail.b = rock_detail;
		float rock = clamp(land.w + biome_mix.z * (0.35 + 0.26 * patches), 0.0, 1.0) * (1.0 - path_weight * 0.66);
		float litter = clamp(land.z * 0.9 + (1.0 - moss) * 0.55 + bank * 0.45, 0.0, 1.0);
		vec3 humus = mix(vec3(0.235, 0.174, 0.103), vec3(0.32, 0.333, 0.17), moss);
		vec3 peat = mix(vec3(0.138, 0.137, 0.10), vec3(0.28, 0.29, 0.18), moss * 0.76);
		vec3 earth = humus * biome_mix.x + peat * biome_mix.y + vec3(0.25, 0.219, 0.241) * biome_mix.z;
		earth *= 0.77 + 0.43 * mix(detail.r, detail.g, litter);
		vec3 mineral = mix(vec3(0.186,0.185,0.177), vec3(0.40,0.394,0.38), detail.b);
		earth = mix(earth, mineral, rock);
		vec3 path_soil = mix(vec3(0.37,0.294,0.202), vec3(0.358,0.329,0.312), biome_mix.z);
		earth = mix(earth, path_soil * (0.72 + detail.g * 0.58), path_weight * 0.92);
		// Preserve the original climate's slate and cool peat coloring while
		// retaining the new textures' locally varying tonal detail.
		vec3 luma=vec3(.30,.58,.12);
		float tone_ratio=clamp(dot(dry,luma)/max(.04,dot(earth,luma)),.50,1.80);
		vec3 climate_tone=earth*tone_ratio;
		dry=mix(dry,climate_tone,.20+.26*biome_mix.y+.61*biome_mix.z);
		dry*=1.08+.16*biome_mix.y+.13*biome_mix.z;

		float height = mix(mix(detail.r, detail.g, max(litter, path_weight)), detail.b, rock);
		height *= relief * variation * 0.45;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
		float det = dot(dx, r1);
		NORMAL = normalize(max(abs(det), 0.000001) * NORMAL - sign(det) *
			(dFdx(height) * r1 + dFdy(height) * r2) * (1.0 - cover));
		local_roughness = variation * ((height - relief * 0.5) + 0.08 * (detail.b - 0.5) - biome_mix.y * (0.15 * damp + 0.09 * bank));
		dry *= mix(vec3(1.0), wilds_floor, 0.42 + 0.24 * damp);
		dry *= 1.0 - wilds_moisture * (0.10 + 0.21 * max(bank, damp));
		// The signed water field still owns coverage. Ripples follow its shallow inner edge.
		vec3 pool = mix(vec3(0.15,0.32,0.283), vec3(0.10,0.263,0.265), biome_mix.y);
		pool = mix(pool, vec3(0.167,0.205,0.302), biome_mix.z);
		float shore_wave = 0.5 + 0.5*cos(depth*20.0 + eddy*5.0 + detail.g*2.5 - water_clock*1.32);
		float lace = smoothstep(0.36,0.82,curl + (detail.g-0.5)*0.8) * pow(shore_wave,3.4) * (1.0-smoothstep(0.12,0.75,depth));
		water_surface = mix(earth * vec3(0.78,0.9,0.85), pool * (0.88+0.22*eddy), water_tint * (0.54 + 0.46*depth));
		water_surface += vec3(0.11,0.15,0.14) * (0.36*shimmer + lace*0.38);
		NORMAL = normalize(NORMAL + (mat3(VIEW_MATRIX) * vec3(wave_b * 0.019,0.0,wave_a * 0.028)) * cover);
	}
	if (wilds_mode) {
		// Filtered light and low vapour are shaded into the floor, under feet and warnings.
		float canopy = smoothstep(0.33, 0.78, macro*0.63 + patches*0.37);
		dry *= 1.0 - biome_mix.x*0.13*(1.0-canopy)*light_patches;
		dry += vec3(0.057,0.039,0.014)*canopy*light_patches*biome_mix.x;
		if (biome_mix.y > 0.0) {
			vec2 drift = vec2(grain.x*0.085+(scenic_water_clock >= 0.0 ? scenic_water_clock : TIME)*0.035, grain.y*0.31 + 0.18*patches);
			float wisp = smoothstep(0.42,0.68,texture(wilds_relief_tile,drift).r);
			float veil = wisp*(0.04+0.12*max(damp, bank))*biome_mix.y*mist;
			dry = mix(dry, vec3(0.42,0.48,0.433), veil);
			water_surface = mix(water_surface,vec3(0.37,0.48,0.455),veil*0.63);
		}
		float pocket = smoothstep(0.45,0.78,0.73*macro+0.27*patches);
		dry += vec3(.032,.033,.052)*biome_mix.z*pocket*light_patches;
	}
	ALBEDO = mix(dry, water_surface, cover);

	ROUGHNESS = mix(0.90 + local_roughness - (wilds_mode ? wilds_moisture * 0.12 : 0.0) - 0.15 * damp - 0.14 * bank - 0.13 * land.w + 0.05 * flecks, 0.39 + 0.09 * eddy, cover);
	SPECULAR = mix(0.19 + 0.11 * bank, 0.34, cover);
}
