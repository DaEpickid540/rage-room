shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Procedural tile + grout look so the room doesn't need any imported
// textures. UVs are scaled by the surface's real-world size (set from
// Room.gd) so tile_size is in meters, not a fraction of the UV square.

uniform vec4 tile_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 grout_color : source_color = vec4(0.6, 0.6, 0.6, 1.0);
uniform vec2 surface_size = vec2(1.0, 1.0);
uniform float tile_size : hint_range(0.05, 5.0) = 0.5;
uniform float grout_width : hint_range(0.0, 0.5) = 0.05;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.35;
uniform float specular_val : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	vec2 uv = UV * surface_size / tile_size;
	vec2 cell = fract(uv);
	float edge = min(min(cell.x, 1.0 - cell.x), min(cell.y, 1.0 - cell.y));
	float line = smoothstep(0.0, grout_width, edge);

	// Cheap per-tile shade variation so it doesn't look like a flat repeat.
	vec2 tile_id = floor(uv);
	float variation = fract(sin(dot(tile_id, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 shaded_tile = tile_color.rgb * (0.94 + 0.06 * variation);

	ALBEDO = mix(grout_color.rgb, shaded_tile, line);
	ROUGHNESS = roughness_val;
	SPECULAR = specular_val;
}
