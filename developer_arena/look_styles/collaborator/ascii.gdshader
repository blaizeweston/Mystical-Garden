shader_type canvas_item;
// ASCII art post-process for the Look Lab. Every cell is 4x6 pixels: a 3x5
// glyph plus one pixel of spacing, the smallest standard cell that still holds
// every printable character of the 128-code ASCII set. Each cell shows the
// character whose shape best matches the picture under it (shape and density
// at once). Extra layers repeat the grid shifted by a fraction of a cell and
// draw over each other, which brings back detail that one coarse grid loses.
// Codes 0-31 and 127 are non-printing control codes and stay blank; the other
// 95 (space to ~) are all candidates.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

// Bit (row * 3 + column) is set where the glyph has ink; row 0 is the top.
const int GLYPHS[128] = {
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	0, 8338, 45, 24445, 15838, 21157, 27306, 18, 17556, 5265, 2728, 1488, 5120, 448, 8192, 4772,
	31599, 29850, 29347, 14499, 18925, 14543, 31694, 9383, 31727, 14831, 1040, 5136, 17492, 3640, 5393, 8355,
	25578, 23530, 15083, 25166, 15211, 29391, 4815, 27470, 23533, 29847, 11044, 23277, 29257, 23549, 24573, 11114,
	4843, 28522, 23275, 14478, 9367, 27501, 9581, 24557, 23213, 9389, 29351, 12875, 18569, 26918, 42, 28672,
	17, 31640, 15193, 25200, 27508, 26480, 9684, 15728, 23385, 9346, 11012, 22249, 29843, 24568, 23384, 11088,
	5976, 19824, 4720, 15600, 25786, 27496, 12136, 32744, 21672, 14760, 30648, 25814, 9362, 13715, 240, 0
};
const vec2 CELL = vec2(4.0, 6.0);
const int SPACE = 32;
const int DASH = 45;
const int SLASH = 47;
const int BACKSLASH = 92;
const int BAR = 124;

group_uniforms characters;
// Screen pixels per glyph pixel: 1 is the finest (4x6-pixel cells).
uniform int character_scale : hint_range(1, 6) = 2;
// Brightens the picture before matching; more ink in mid-tones.
uniform float exposure : hint_range(0.25, 4.0, 0.01) = 1.3;
uniform float contrast : hint_range(0.25, 4.0, 0.01) = 1.5;
// Characters take the cell's colour; off uses the ink colour.
uniform bool scene_colours = true;
uniform vec4 ink_colour : source_color = vec4(0.72, 1.0, 0.68, 1.0);
uniform float ink_brightness : hint_range(0.25, 4.0, 0.01) = 1.6;
uniform vec4 paper_colour : source_color = vec4(0.02, 0.025, 0.03, 1.0);

group_uniforms layers;
// 1-3 overlapping character grids.
uniform int layer_count : hint_range(1, 3) = 2;
// Opacity of the second and third layers.
uniform float layer_opacity : hint_range(0.0, 1.0, 0.01) = 0.6;
// How far apart the layers sit: 1 spreads them evenly across a cell.
uniform float layer_spread : hint_range(0.0, 1.0, 0.01) = 1.0;

group_uniforms edges;
// Cells on a strong brightness edge use - | / \ along the edge.
uniform bool edge_detection = true;
uniform float edge_threshold : hint_range(0.01, 0.5, 0.005) = 0.1;
// 0 keeps the cell's colour, 1 uses the edge colour.
uniform float edge_colour_mix : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform vec4 edge_colour : source_color = vec4(1.0, 0.95, 0.75, 1.0);

group_uniforms background;
// Shades each cell's background with its average colour.
uniform bool cell_background = true;
uniform float background_opacity : hint_range(0.0, 1.0, 0.01) = 0.3;
group_uniforms;

float luma(vec3 colour) {
	return dot(colour, vec3(0.299, 0.587, 0.114));
}

// One character grid shifted by `shift` pixels. Returns the ink colour in rgb
// and ink coverage in a; `cell_colour` is the cell's average colour.
vec4 ascii_layer(vec2 pixel, vec2 shift, vec2 texel, out vec3 cell_colour) {
	float scale = float(character_scale);
	vec2 size = CELL * scale;
	vec2 local = pixel - shift;
	vec2 cell = floor(local / size);
	vec2 origin = cell * size + shift;
	ivec2 glyph_pixel = ivec2(floor((local - cell * size) / scale));

	float lum[15];
	vec3 sum = vec3(0.0);
	for (int r = 0; r < 5; r++) {
		for (int c = 0; c < 3; c++) {
			vec2 at = origin + (vec2(float(c), float(r)) + 0.5) * scale;
			vec3 colour = textureLod(screen_texture, at * texel, 0.0).rgb;
			sum += colour;
			lum[r * 3 + c] = luma(colour);
		}
	}
	cell_colour = sum / 15.0;

	int code = SPACE;
	bool edge = false;
	if (edge_detection) {
		float gx = 0.0;
		float gy = 0.0;
		for (int r = 0; r < 5; r++) {
			gx += lum[r * 3 + 2] - lum[r * 3];
		}
		for (int c = 0; c < 3; c++) {
			gy += lum[12 + c] - lum[c];
		}
		// Average change per glyph pixel (y grows downward).
		gx /= 10.0;
		gy /= 12.0;
		if (length(vec2(gx, gy)) > edge_threshold) {
			edge = true;
			if (abs(gx) > 2.414 * abs(gy)) {
				code = BAR;
			} else if (abs(gy) > 2.414 * abs(gx)) {
				code = DASH;
			} else {
				code = gx * gy > 0.0 ? SLASH : BACKSLASH;
			}
		}
	}
	if (!edge) {
		// Cost of inking a pixel: negative where the picture is bright.
		float cost[15];
		for (int i = 0; i < 15; i++) {
			float value = clamp((lum[i] * exposure - 0.5) * contrast + 0.5, 0.0, 1.0);
			cost[i] = 1.0 - 2.0 * value;
		}
		float best = 0.0;
		for (int ch = 33; ch < 127; ch++) {
			int bits = GLYPHS[ch];
			float score = 0.0;
			for (int i = 0; i < 15; i++) {
				if (((bits >> i) & 1) == 1) {
					score += cost[i];
				}
			}
			if (score < best) {
				best = score;
				code = ch;
			}
		}
	}

	float ink = 0.0;
	if (glyph_pixel.x < 3 && glyph_pixel.y < 5) {
		ink = float((GLYPHS[code] >> (glyph_pixel.y * 3 + glyph_pixel.x)) & 1);
	}
	vec3 colour = scene_colours ? cell_colour * ink_brightness : ink_colour.rgb * ink_brightness * max(luma(cell_colour) * 2.0, 0.35);
	if (edge) {
		colour = mix(colour, edge_colour.rgb, edge_colour_mix);
	}
	return vec4(colour, ink);
}

void fragment() {
	vec2 texel = SCREEN_PIXEL_SIZE;
	vec2 pixel = SCREEN_UV / texel;
	vec2 size = CELL * float(character_scale);
	vec3 cell_colour;
	vec4 base = ascii_layer(pixel, vec2(0.0), texel, cell_colour);
	vec3 colour = cell_background ? mix(paper_colour.rgb, cell_colour, background_opacity) : paper_colour.rgb;
	colour = mix(colour, base.rgb, base.a);
	for (int k = 1; k < layer_count; k++) {
		vec3 unused;
		vec2 shift = floor(size * layer_spread * float(k) / float(layer_count));
		vec4 layer = ascii_layer(pixel, shift, texel, unused);
		colour = mix(colour, layer.rgb, layer.a * layer_opacity);
	}
	COLOR = vec4(colour, 1.0);
}
