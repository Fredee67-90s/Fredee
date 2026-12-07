shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;

// Anime cel shader for the Fredee base character.
//
// Section 7 of the spec, in order of how much each one matters:
//   * hard two-tone ramp with a sharp terminator, not a gradient
//   * the shadow side is roughly 60-70% the value of the lit side, never black
//   * the face gets a separate, nearly flat ramp — a hard terminator across a
//     face makes ugly shapes across the nose and eye sockets
//   * NO OUTLINES. There is deliberately no inverted hull and no post-process
//     edge pass anywhere in this project. Adding one moves the look to a
//     different game (Guilty Gear, Genshin) and it will not match.
//   * strong ambient fill, low overall contrast
//
// Body and face use the same shader with different uniforms, so the two ramps
// stay in one place: see cel_body.tres and cel_face.tres.

uniform vec4 albedo : source_color = vec4(0.82, 0.72, 0.62, 1.0);
// Optional texture, multiplied into albedo. The generated base character is
// untextured and leaves this unset; an imported avatar (VRoid and the like)
// paints its face, eyes and clothing from one atlas and needs it, or the
// character comes out as flat colour blocks.
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform bool use_albedo_tex = false;
// Alpha below this is discarded. VRoid builds eyes, brows and the mouth as
// cut-out decals over the skin, so without this they draw as opaque patches.
uniform float alpha_cut : hint_range(0.0, 1.0) = 0.5;
uniform bool use_alpha_cut = false;

// Where the lit/shadow band flips, on a 0..1 remap of N·L.
uniform float terminator : hint_range(0.0, 1.0) = 0.46;
// Band edge width. Near zero is the hard clothing terminator; the face uses a
// wide value, which is what turns the ramp nearly flat.
uniform float terminator_softness : hint_range(0.0, 0.6) = 0.015;
// Value of the shadow side as a fraction of the lit side. Spec: 0.60-0.70.
// Crushing this toward 0 kills the look.
uniform float shadow_value : hint_range(0.0, 1.0) = 0.66;
// A second, very subtle band just inside the lit side. Keeps big surfaces from
// reading as flat vinyl without softening the main terminator.
uniform float second_band_value : hint_range(0.0, 1.0) = 0.92;
uniform float second_band_at : hint_range(0.0, 1.0) = 0.80;
uniform bool use_second_band = true;
// The shadow boundary follows big blobby shapes rather than fine geometry.
// That comes from the model — smooth-shaded, soft forms, loose clothing — not
// from anything here; there is no normal-flattening trick to go wrong.

void fragment() {
	vec4 base = albedo;
	if (use_albedo_tex) {
		base *= texture(albedo_tex, UV);
	}
	if (use_alpha_cut && base.a < alpha_cut) {
		discard;
	}
	ALBEDO = base.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	METALLIC = 0.0;
}

void light() {
	float ndl = dot(normalize(NORMAL), normalize(LIGHT)) * 0.5 + 0.5;

	float lit = smoothstep(terminator - terminator_softness,
	                       terminator + terminator_softness, ndl);
	float level = mix(shadow_value, 1.0, lit);

	if (use_second_band) {
		float inner = smoothstep(second_band_at - terminator_softness,
		                         second_band_at + terminator_softness, ndl);
		level *= mix(second_band_value, 1.0, inner);
	}

	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * level;
}
