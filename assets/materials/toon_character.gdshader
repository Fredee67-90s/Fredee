shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

// Cel shading for the ninja.
//
// Anime characters do not read as anime because of their model alone; they read
// that way because the light is quantised into two or three flat bands with a
// hard terminator, the shadow is tinted rather than just darker, and a rim light
// separates the silhouette from the background. That is what this does.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 base_tint : source_color = vec4(1.0);

// Where the light/shadow terminator sits, and how hard the edge is.
uniform float shade_threshold : hint_range(0.0, 1.0) = 0.46;
uniform float shade_softness : hint_range(0.001, 0.4) = 0.035;
// A second, subtler band keeps large surfaces from looking like flat cutouts.
uniform float midtone_threshold : hint_range(0.0, 1.0) = 0.78;
uniform float midtone_strength : hint_range(0.0, 1.0) = 0.12;

// Shadows are tinted toward cool blue-violet, the way cel animation paints them,
// instead of simply being a darker copy of the base colour.
uniform vec4 shadow_tint : source_color = vec4(0.52, 0.56, 0.78, 1.0);
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.55;

// Rim light along the silhouette edge.
uniform vec4 rim_color : source_color = vec4(0.85, 0.93, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 2.0) = 0.55;
uniform float rim_power : hint_range(0.5, 12.0) = 4.0;

varying vec3 view_normal;

void vertex() {
	view_normal = NORMAL;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV) * base_tint;
	ALBEDO = tex.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT));

	// Two hard bands: the key step, then a shallower midtone step.
	float key = smoothstep(shade_threshold - shade_softness,
			shade_threshold + shade_softness, ndl);
	float mid = smoothstep(midtone_threshold - shade_softness,
			midtone_threshold + shade_softness, ndl);
	float band = clamp(key * (1.0 - midtone_strength) + mid * midtone_strength, 0.0, 1.0);

	vec3 lit = ALBEDO * LIGHT_COLOR * ATTENUATION;
	vec3 shaded = ALBEDO * LIGHT_COLOR * mix(vec3(1.0), shadow_tint.rgb, shadow_strength)
			* (1.0 - shadow_strength * 0.55);

	DIFFUSE_LIGHT += mix(shaded, lit, band);

	// Rim: strongest where the surface turns away from the viewer, and only on
	// the lit side, so it reads as light wrapping the edge rather than a glow.
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	DIFFUSE_LIGHT += rim_color.rgb * fresnel * rim_amount * band * ATTENUATION;
}
