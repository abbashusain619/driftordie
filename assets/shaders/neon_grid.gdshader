shader_type canvas_item;

uniform vec2 camera_pos = vec2(0.0, 0.0);
uniform vec2 viewport_size = vec2(540.0, 960.0);
uniform float camera_zoom = 1.0;
uniform float time_tint = 0.0;

float grid_line(vec2 coord, float spacing, float thickness) {
	vec2 wrapped = abs(fract(coord / spacing - 0.5) - 0.5) * spacing;
	vec2 aa = max(fwidth(coord), vec2(0.75));
	vec2 line = 1.0 - smoothstep(vec2(thickness) - aa * 0.5, vec2(thickness) + aa * 0.85, wrapped);
	return max(line.x, line.y);
}

void fragment() {
	float safe_zoom = max(camera_zoom, 0.01);
	vec2 world_pos = camera_pos + (UV - 0.5) * (viewport_size / safe_zoom);

	// Deep midnight arcade base with subtle intensity shift as game escalates
	vec3 base_col = mix(vec3(0.027, 0.035, 0.078), vec3(0.048, 0.028, 0.088), clamp(time_tint, 0.0, 1.0));

	// Minor grid (80px) & major grid (320px)
	float minor = grid_line(world_pos, 80.0, 1.1);
	float major = grid_line(world_pos, 320.0, 1.8);

	// Subtle glow halo along major grid lines
	float major_glow = grid_line(world_pos, 320.0, 6.5);

	// Crosshairs at major intersections for instant speed readability
	vec2 cell_local = abs(fract(world_pos / 320.0 - 0.5) - 0.5) * 320.0;
	float cross_h = (1.0 - smoothstep(1.2, 2.6, cell_local.y)) * (1.0 - smoothstep(14.0, 20.0, cell_local.x));
	float cross_v = (1.0 - smoothstep(1.2, 2.6, cell_local.x)) * (1.0 - smoothstep(14.0, 20.0, cell_local.y));
	float crosshair = max(cross_h, cross_v);

	vec3 minor_col = vec3(0.07, 0.22, 0.34);
	vec3 major_col = mix(vec3(0.06, 0.68, 0.90), vec3(0.86, 0.22, 0.72), clamp(time_tint * 0.7, 0.0, 1.0));
	vec3 cross_col = mix(vec3(0.25, 0.95, 1.0), vec3(1.0, 0.48, 0.85), clamp(time_tint * 0.6, 0.0, 1.0));

	vec3 col = base_col;
	col += minor_col * minor * 0.42;
	col += major_col * major_glow * 0.09;
	col += major_col * major * 0.48;
	col += cross_col * crosshair * 0.55;

	// Soft edge vignette keeps neon car & missiles crisp
	vec2 centered = UV - 0.5;
	float vignette = 1.0 - smoothstep(0.32, 0.82, length(centered * vec2(1.0, 0.85)));
	col *= mix(0.62, 1.0, vignette);

	COLOR = vec4(col, 1.0);
}
