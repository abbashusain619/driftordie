shader_type canvas_item;

uniform float time_tint = 0.0;
uniform int arena_mode = 0;

varying vec2 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float bayer2(vec2 p) {
	vec2 m = step(0.5, fract(p * 0.5));
	return fract((2.0 * m.x + 3.0 * m.y) * 0.25);
}

float bayer4(vec2 p) {
	return bayer2(p) + 0.25 * bayer2(floor(p * 0.5));
}

vec3 sample_desert(vec2 wpx, vec2 tile, vec2 local_px, float tint, float dither, float grain) {
	vec3 sand_base = mix(vec3(0.784, 0.631, 0.396), vec3(0.710, 0.510, 0.314), tint);
	vec3 sand_dark = mix(vec3(0.702, 0.537, 0.306), vec3(0.612, 0.420, 0.247), tint);
	vec3 sand_light = mix(vec3(0.851, 0.725, 0.494), vec3(0.792, 0.616, 0.408), tint);
	vec3 pebble_col = vec3(0.490, 0.345, 0.188);
	vec3 scrub_col = vec3(0.545, 0.502, 0.271);

	vec3 col = sand_base;
	float patch_n = clamp(
		value_noise(wpx * vec2(0.016, 0.028) + vec2(3.1, 7.7))
		+ 0.08 * sin(wpx.x * 0.09 + wpx.y * 0.13),
		0.0,
		1.0
	);
	if (smoothstep(0.45, 0.24, patch_n) > dither) {
		col = sand_dark;
	} else if (smoothstep(0.58, 0.80, patch_n) > dither) {
		col = sand_light;
	}

	if (grain > 0.90) {
		col = sand_light;
	} else if (grain < 0.09) {
		col = sand_dark;
	}

	float tile_n = hash21(tile + vec2(11.3, 4.9));
	if (tile_n < 0.48) {
		vec2 pebble_pos = floor(vec2(hash21(tile + vec2(1.7, 9.2)), hash21(tile + vec2(5.4, 2.3))) * 12.0) + 2.0;
		if (abs(local_px.y - pebble_pos.y) < 0.5 && (abs(local_px.x - pebble_pos.x) < 0.5 || abs(local_px.x - (pebble_pos.x + 1.0)) < 0.5)) {
			col = pebble_col;
		} else if (abs(local_px.y - (pebble_pos.y + 1.0)) < 0.5 && abs(local_px.x - pebble_pos.x) < 0.5) {
			col = sand_dark;
		}
	} else if (tile_n > 0.54 && tile_n < 0.72) {
		vec2 ripple_pos = floor(vec2(hash21(tile + vec2(9.7, 6.1)), hash21(tile + vec2(4.2, 12.5))) * 10.0) + 2.0;
		if (abs(local_px.y - ripple_pos.y) < 0.5 && local_px.x > ripple_pos.x - 0.5 && local_px.x < ripple_pos.x + 2.5) {
			col = sand_dark;
		}
	} else if (tile_n > 0.84) {
		vec2 scrub_pos = floor(vec2(hash21(tile + vec2(8.1, 3.3)), hash21(tile + vec2(2.6, 13.7))) * 11.0) + 2.0;
		vec2 d0 = abs(local_px - scrub_pos);
		vec2 d1 = abs(local_px - (scrub_pos + vec2(2.0, 0.0)));
		vec2 d2 = abs(local_px - (scrub_pos + vec2(1.0, 1.0)));
		if ((d0.x < 0.5 && d0.y < 0.5) || (d1.x < 0.5 && d1.y < 0.5) || (d2.x < 0.5 && d2.y < 0.5)) {
			col = scrub_col;
		}
	}
	return col;
}

vec3 sample_tarmac(vec2 wpx, vec2 tile, vec2 local_px, float tint, float dither, float grain) {
	vec3 asphalt_base = mix(vec3(0.243, 0.259, 0.286), vec3(0.184, 0.192, 0.224), tint);
	vec3 asphalt_dark = mix(vec3(0.184, 0.196, 0.220), vec3(0.133, 0.141, 0.169), tint);
	vec3 asphalt_light = mix(vec3(0.310, 0.322, 0.349), vec3(0.247, 0.255, 0.286), tint);
	vec3 crack_col = vec3(0.106, 0.110, 0.125);
	vec3 paint_col = mix(vec3(0.820, 0.663, 0.200), vec3(0.690, 0.533, 0.173), tint);

	vec3 col = asphalt_base;
	float patch_n = clamp(
		value_noise(wpx * vec2(0.014, 0.020) + vec2(5.1, 3.7))
		+ 0.08 * sin(wpx.x * 0.09 + wpx.y * 0.13),
		0.0,
		1.0
	);
	if (smoothstep(0.44, 0.22, patch_n) > dither) {
		col = asphalt_dark;
	} else if (smoothstep(0.60, 0.82, patch_n) > dither) {
		col = asphalt_light;
	}

	if (grain > 0.91) {
		col = asphalt_light;
	} else if (grain < 0.09) {
		col = asphalt_dark;
	}

	float tile_n = hash21(tile + vec2(6.7, 13.9));
	if (tile_n < 0.34) {
		vec2 crack_pos = floor(vec2(hash21(tile + vec2(2.3, 8.1)), hash21(tile + vec2(7.6, 4.4))) * 10.0) + 2.0;
		if (abs(local_px.y - crack_pos.y) < 0.5 && local_px.x > crack_pos.x - 0.5 && local_px.x < crack_pos.x + 2.5) {
			col = crack_col;
		} else if (abs(local_px.y - (crack_pos.y + 1.0)) < 0.5 && abs(local_px.x - (crack_pos.x + 1.0)) < 0.5) {
			col = crack_col;
		}
	} else if (tile_n > 0.78) {
		vec2 dash_pos = floor(vec2(hash21(tile + vec2(11.9, 5.2)), hash21(tile + vec2(3.1, 14.3))) * 9.0) + 2.0;
		if (abs(local_px.y - dash_pos.y) < 0.5 && local_px.x > dash_pos.x - 0.5 && local_px.x < dash_pos.x + 3.5) {
			col = grain < 0.14 ? asphalt_dark : paint_col;
		}
	}
	return col;
}

vec3 sample_ice(vec2 wpx, vec2 tile, vec2 local_px, float tint, float dither, float grain) {
	vec3 ice_base = mix(vec3(0.561, 0.698, 0.788), vec3(0.420, 0.533, 0.659), tint);
	vec3 ice_dark = mix(vec3(0.463, 0.596, 0.690), vec3(0.329, 0.435, 0.557), tint);
	vec3 ice_light = mix(vec3(0.722, 0.835, 0.902), vec3(0.592, 0.710, 0.820), tint);
	vec3 crack_col = mix(vec3(0.243, 0.369, 0.478), vec3(0.184, 0.278, 0.392), tint);
	vec3 glint_col = vec3(0.945, 0.980, 1.0);

	vec3 col = ice_base;
	float drift_n = clamp(
		value_noise(wpx * vec2(0.018, 0.024) + vec2(6.4, 1.9))
		+ 0.08 * sin(wpx.x * 0.09 + wpx.y * 0.13),
		0.0,
		1.0
	);
	if (smoothstep(0.44, 0.24, drift_n) > dither) {
		col = ice_dark;
	} else if (smoothstep(0.58, 0.80, drift_n) > dither) {
		col = ice_light;
	}

	if (grain > 0.94) {
		col = glint_col;
	} else if (grain < 0.08) {
		col = ice_dark;
	}

	float tile_n = hash21(tile + vec2(14.7, 3.1));
	if (tile_n < 0.36) {
		vec2 crack_pos = floor(vec2(hash21(tile + vec2(3.5, 11.4)), hash21(tile + vec2(8.8, 2.2))) * 10.0) + 2.0;
		if (abs(local_px.y - crack_pos.y) < 0.5 && local_px.x > crack_pos.x - 0.5 && local_px.x < crack_pos.x + 2.5) {
			col = crack_col;
		} else if (abs(local_px.y - (crack_pos.y + 1.0)) < 0.5 && abs(local_px.x - (crack_pos.x + 2.0)) < 0.5) {
			col = crack_col;
		}
	} else if (tile_n > 0.62) {
		vec2 fleck_pos = floor(vec2(hash21(tile + vec2(12.1, 7.6)), hash21(tile + vec2(1.9, 15.3))) * 12.0) + 2.0;
		if (abs(local_px.x - fleck_pos.x) < 0.5 && abs(local_px.y - fleck_pos.y) < 0.5) {
			col = glint_col;
		}
	}
	return col;
}

void fragment() {
	vec2 px = floor(v_world_pos / 4.0);
	vec2 wpx = mod(px, 4096.0);
	vec2 tile = floor(wpx / 16.0);
	vec2 local_px = wpx - tile * 16.0;
	float dither = bayer4(wpx);
	float grain = hash21(wpx);
	float tint = clamp(time_tint, 0.0, 1.0);

	vec3 col;
	if (arena_mode == 1) {
		col = sample_tarmac(wpx, tile, local_px, tint, dither, grain);
	} else if (arena_mode == 2) {
		col = sample_ice(wpx, tile, local_px, tint, dither, grain);
	} else {
		col = sample_desert(wpx, tile, local_px, tint, dither, grain);
	}
	COLOR = vec4(col, 1.0);
}
