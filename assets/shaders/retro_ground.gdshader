shader_type canvas_item;

uniform vec2 camera_pos = vec2(0.0, 0.0);
uniform vec2 viewport_size = vec2(540.0, 960.0);
uniform float camera_zoom = 1.0;
uniform float time_tint = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	float safe_zoom = max(camera_zoom, 0.01);
	vec2 world_pos = camera_pos + (UV - 0.5) * (viewport_size / safe_zoom);

	// Quantize to chunky 4px virtual arcade pixels locked in world space
	vec2 px = floor(world_pos / 4.0);
	vec2 tile = floor(px / 16.0);
	vec2 local_px = mod(px, 16.0);

	// Warm sunlit desert sand base shifting slightly warmer toward dusk in late waves
	vec3 sand_base = mix(vec3(0.784, 0.631, 0.396), vec3(0.710, 0.510, 0.314), clamp(time_tint, 0.0, 1.0));
	vec3 sand_dark = mix(vec3(0.702, 0.537, 0.306), vec3(0.612, 0.420, 0.247), clamp(time_tint, 0.0, 1.0));
	vec3 sand_light = mix(vec3(0.851, 0.725, 0.494), vec3(0.792, 0.616, 0.408), clamp(time_tint, 0.0, 1.0));
	vec3 pebble_col = vec3(0.490, 0.345, 0.188);
	vec3 scrub_col = vec3(0.545, 0.502, 0.271);

	vec3 col = sand_base;

	// Faint worn-in dirt patch rhythm across macro 32x32 pixel tiles
	vec2 macro = floor(px / 32.0);
	float macro_n = hash21(macro + vec2(3.1, 7.7));
	float checker = mod(px.x + px.y, 2.0);
	if (macro_n < 0.28) {
		col = mix(sand_base, sand_dark, checker > 0.5 ? 1.0 : 0.45);
	} else if (macro_n > 0.80) {
		col = mix(sand_base, sand_light, checker > 0.5 ? 0.8 : 0.25);
	}

	// Crisp pixel-dithered sand speckles
	float n = hash21(px);
	if (n > 0.90) {
		col = sand_light;
	} else if (n < 0.09) {
		col = sand_dark;
	}

	// Occasional small 2-pixel desert pebbles (locked to world tiles)
	float tile_n = hash21(tile + vec2(11.3, 4.9));
	vec2 pebble_pos = floor(vec2(hash21(tile + vec2(1.7, 9.2)), hash21(tile + vec2(5.4, 2.3))) * 12.0) + 2.0;
	if (tile_n < 0.48) {
		if (local_px.y == pebble_pos.y && (local_px.x == pebble_pos.x || local_px.x == pebble_pos.x + 1.0)) {
			col = pebble_col;
		} else if (local_px.y == pebble_pos.y + 1.0 && local_px.x == pebble_pos.x) {
			col = sand_dark;
		}
	}

	// Sparse dry scrub / tuft flecks (3-pixel V-shaped grass clump)
	vec2 scrub_pos = floor(vec2(hash21(tile + vec2(8.1, 3.3)), hash21(tile + vec2(2.6, 13.7))) * 11.0) + 2.0;
	if (tile_n > 0.84) {
		bool is_tuft = (local_px == scrub_pos) || (local_px == scrub_pos + vec2(2.0, 0.0)) || (local_px == scrub_pos + vec2(1.0, 1.0));
		if (is_tuft) {
			col = scrub_col;
		}
	}

	// Subtle horizontal track-line seam every 16x16 tile edge for speed sensation
	if (local_px.x == 0.0 && local_px.y == 0.0 && tile_n > 0.35 && tile_n < 0.65) {
		col = sand_dark;
	}

	COLOR = vec4(col, 1.0);
}
