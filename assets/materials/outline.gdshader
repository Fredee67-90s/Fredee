shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

// Inked silhouette, drawn as a second pass: the mesh is grown along its normals
// and its front faces are culled, so only the expanded back faces show, as a
// line around the edge. Cheap enough for Android -- one extra pass, no
// post-processing and no depth buffer reads.

uniform float thickness : hint_range(0.0, 0.08) = 0.016;
uniform vec4 line_color : source_color = vec4(0.07, 0.07, 0.11, 1.0);
// Keeps the line an even width on screen regardless of distance.
uniform bool constant_screen_width = true;

void vertex() {
	vec3 n = normalize(NORMAL);
	if (constant_screen_width) {
		// Scale the offset by view depth so distant characters keep a readable
		// outline instead of it thinning away to nothing.
		vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
		float depth = -view_pos.z;
		VERTEX += n * thickness * max(depth, 0.4);
	} else {
		VERTEX += n * thickness;
	}
}

void fragment() {
	ALBEDO = line_color.rgb;
}
