shader_type canvas_item;
// Soft glow and burn over the whole frame, spells included. Colours are
// smoothed into soft patches with an edge-preserving (Kuwahara) filter, so
// fine texture melts away but silhouettes stay crisp; bright areas bloom;
// lighter colours "burn" like overexposed film, running hot through a
// saturated burn colour into blown-out white; and the print edges can be
// burnt darker.

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap, repeat_disable;

group_uniforms colour_smoothing;
uniform bool colour_smoothing = true;
// Size of the smoothing patches, in samples per side of each quarter.
uniform int smoothing_radius : hint_range(1, 6) = 3;
// Pixels between samples: larger smooths wider patches at the same cost.
uniform float smoothing_spread : hint_range(0.5, 4.0, 0.05) = 1.6;

group_uniforms bloom;
uniform bool bloom = true;
uniform float bloom_threshold : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float bloom_intensity : hint_range(0.0, 3.0, 0.01) = 0.8;
// Glow radius in screen pixels.
uniform float bloom_radius : hint_range(1.0, 80.0, 0.5) = 30.0;
uniform vec4 bloom_tint : source_color = vec4(1.0, 0.82, 0.6, 1.0);

group_uniforms burn;
uniform bool highlight_burn = true;
// Brightness where burning starts.
uniform float burn_threshold : hint_range(0.0, 1.0, 0.01) = 0.6;
uniform float burn_strength : hint_range(0.0, 1.5, 0.01) = 0.7;
// The hot colour lighter areas pass through before blowing out to white.
uniform vec4 burn_colour : source_color = vec4(1.0, 0.56, 0.22, 1.0);
// How much of the hottest part blows out to white.
uniform float blowout : hint_range(0.0, 1.0, 0.01) = 0.55;
// Darker, warm-brown print edges, as if burnt in the darkroom.
uniform bool edge_burn = true;
uniform float edge_burn_strength : hint_range(0.0, 1.0, 0.01) = 0.3;
uniform vec4 edge_burn_colour : source_color = vec4(0.36, 0.18, 0.08, 1.0);

group_uniforms grade;
uniform float exposure : hint_range(-2.0, 2.0, 0.01) = 0.2;
uniform float saturation : hint_range(0.0, 2.0, 0.01) = 1.08;
// Warms (positive) or cools (negative) the whole frame.
uniform float warmth : hint_range(-1.0, 1.0, 0.01) = 0.12;
group_uniforms;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Generalised Kuwahara: the mean colour of whichever quarter around the pixel
// varies least, so patches smooth out but edges between them stay.
vec3 kuwahara(vec2 uv, vec2 texel) {
	vec2 directions[4] = vec2[](vec2(-1.0, -1.0), vec2(1.0, -1.0), vec2(-1.0, 1.0), vec2(1.0, 1.0));
	vec3 best = textureLod(screen_texture, uv, 0.0).rgb;
	float best_variance = 1e9;
	for (int q = 0; q < 4; q++) {
		vec3 sum = vec3(0.0);
		vec3 square_sum = vec3(0.0);
		float count = 0.0;
		for (int y = 0; y <= 6; y++) {
			if (y > smoothing_radius) {
				break;
			}
			for (int x = 0; x <= 6; x++) {
				if (x > smoothing_radius) {
					break;
				}
				vec2 at = uv + directions[q] * vec2(float(x), float(y)) * smoothing_spread * texel;
				vec3 c = textureLod(screen_texture, at, 0.0).rgb;
				sum += c;
				square_sum += c * c;
				count += 1.0;
			}
		}
		vec3 mean = sum / count;
		vec3 variance = square_sum / count - mean * mean;
		float total = variance.r + variance.g + variance.b;
		if (total < best_variance) {
			best_variance = total;
			best = mean;
		}
	}
	return best;
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 texel = SCREEN_PIXEL_SIZE;
	vec3 colour = colour_smoothing ? kuwahara(uv, texel) : textureLod(screen_texture, uv, 0.0).rgb;
	colour *= exp2(exposure);

	if (bloom) {
		vec3 glow = vec3(0.0);
		float total = 0.0;
		for (int i = 0; i < 24; i++) {
			float r = sqrt((float(i) + 0.5) / 24.0) * bloom_radius;
			float a = float(i) * 2.39996;
			vec3 tap = textureLod(screen_texture, uv + vec2(cos(a), sin(a)) * r * texel, 3.0).rgb;
			float w = 1.0 - r / (bloom_radius + 1.0);
			glow += tap * max(luma(tap) - bloom_threshold, 0.0) / max(1.0 - bloom_threshold, 0.01) * w;
			total += w;
		}
		colour += glow / total * bloom_intensity * 2.0 * bloom_tint.rgb;
	}

	if (highlight_burn) {
		float heat = smoothstep(burn_threshold, 1.0, luma(colour)) * burn_strength;
		// Lighter colours pick up the burn colour and its saturation...
		vec3 burnt = colour * mix(vec3(1.0), burn_colour.rgb * 1.6, clamp(heat, 0.0, 1.0));
		burnt += burn_colour.rgb * heat * 0.25;
		// ...and the hottest part blows out to white.
		float white = smoothstep(0.55, 1.0, heat) * blowout;
		colour = mix(burnt, vec3(1.0), white);
	}

	float grey = luma(colour);
	colour = max(mix(vec3(grey), colour, saturation), 0.0);
	colour *= vec3(1.0 + warmth * 0.12, 1.0 + warmth * 0.02, 1.0 - warmth * 0.14);

	if (edge_burn) {
		vec2 centred = uv - 0.5;
		float edge = smoothstep(0.42, 0.8, length(centred * vec2(1.2, 1.0)));
		colour = mix(colour, colour * edge_burn_colour.rgb * 1.4, edge * edge_burn_strength);
	}
	COLOR = vec4(clamp(colour, 0.0, 1.0), 1.0);
}
