shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

// Soft billboarded puff for the footfall, takeoff and landing dust.
//
// A plain quad reads as a white square at this size, which is worse than no
// dust at all: the whole reason the dust is here is weight, and a hard-edged
// rectangle reads as a bug. The radial falloff is what makes it a puff.

uniform vec4 tint : source_color = vec4(0.93, 0.92, 0.89, 1.0);
uniform float edge : hint_range(0.0, 0.5) = 0.5;
uniform float core : hint_range(0.0, 0.5) = 0.12;

void vertex() {
	// Billboard, keeping the per-particle scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	float d = length(UV - vec2(0.5));
	float a = smoothstep(edge, core, d);
	ALBEDO = tint.rgb * COLOR.rgb;
	ALPHA = a * COLOR.a * tint.a;
}
