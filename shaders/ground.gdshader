shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

// Default grey for the training ground. No textures, no lighting work — the
// grid is only there so speed and distance are readable while tuning.

uniform vec4 base_color : source_color = vec4(0.52, 0.53, 0.52, 1.0);
uniform vec4 line_color : source_color = vec4(0.44, 0.45, 0.44, 1.0);
uniform float cell_size = 1.0;
uniform float line_width = 0.02;

void fragment() {
	vec2 cell = fract(UV / cell_size);
	vec2 d = min(cell, 1.0 - cell);
	float line = 1.0 - smoothstep(0.0, line_width, min(d.x, d.y));
	ALBEDO = mix(base_color.rgb, line_color.rgb, line);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
