// Feather the liminal stretch into the bed's sculpt, following its irregular face.
	vec2 lookup = (joint_local.zy - vec2(-.27,-.025)) / vec2(.64,.315);
	if (joint_local.x > .70 && joint_local.x < 1.65 && all(greaterThanEqual(lookup,vec2(0.))) && all(lessThanEqual(lookup,vec2(1.)))) {
		vec4 wood_sample = texture(joint_pigment,lookup);
		vec4 bed_surface = texture(joint_relief,lookup);
		float distance_to_bark = joint_local.x - (.70 + .62 * bed_surface.a);
		float feather = wood_sample.a * (1. - smoothstep(.01,.24,distance_to_bark));
		// Retain some lengthwise grain as the two surface patterns meet.
		ALBEDO = mix(ALBEDO,wood_sample.rgb,feather * .90);
		vec3 sculpt_normal = normalize(mat3(VIEW_MATRIX)*mat3(joint_to_world)*(2.*bed_surface.rgb-1.));
		NORMAL = normalize(mix(NORMAL,sculpt_normal,.70*feather));
		NORMAL_MAP_DEPTH *= 1.-feather;
		ROUGHNESS = mix(ROUGHNESS,.93,feather);
		SPECULAR = mix(SPECULAR,.45,feather);
	}
