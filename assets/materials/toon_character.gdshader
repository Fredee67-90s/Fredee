shader_type spatial;
render_mode diffuse_toon, specular_toon, cull_back;

// Cel shading for the ninja.
//
// This leans on Godot's own toon diffuse/specular terms rather than a custom
// light() function. A hand-written light() has to re-implement ambient, shadow
// attenuation and every light type correctly or the model renders black, which
// is exactly what happened the first time. The built-in toon term already
// quantises the light into bands; what is added here is the part that actually
// reads as anime: a rim light along the silhouette and a cool shadow tint.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, hint_default_white;
uniform vec4 base_tint : source_color = vec4(1.0);
// Flat-coloured models have no texture; sampling an unbound one returns black.
uniform bool use_texture = false;

// Rim light along the silhouette edge, which separates the character from the
// background the way a cel-animation highlight does.
uniform vec4 rim_color : source_color = vec4(0.88, 0.94, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.42;
uniform float rim_tint_amount : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec3 base = base_tint.rgb;
	if (use_texture) {
		base *= texture(albedo_tex, UV).rgb;
	}
	ALBEDO = base;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	METALLIC = 0.0;
	RIM = rim_amount;
	RIM_TINT = rim_tint_amount;
	// A touch of self-illumination on the lit side keeps shadowed clothing from
	// crushing to black on a phone screen.
	EMISSION = base * 0.06;
}
