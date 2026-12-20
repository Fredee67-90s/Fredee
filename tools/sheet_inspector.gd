@tool
extends EditorScript
##
## Sheet inspector.
##
## Run it from the Godot editor (File > Run) with SHEETS pointing at the
## sprite sheets you just added. It reports, per sheet:
##
##   - how many frames it actually detected,
##   - the pixel box of each frame in the source image,
##   - how much each frame's silhouette drifts from the others,
##   - the uniform frame size the slicer would produce.
##
## Use it before writing a manifest entry so you never have to guess a frame
## count, and so you can see at once whether a sheet needs a `crop` to cut a
## title row or a `background` mode to knock out an opaque backdrop.
##

const SHEETS := [
	"res://assets/characters/player/idle.png",
	"res://assets/characters/player/walk.png",
	"res://assets/characters/player/run.png",
]

## Mirror of what you would put in the manifest while you experiment.
const TEST_CFG := {
	"layout": "auto",
	"align": "feet",
	"gap": 3,
	"min_frame_width": 10,
	"background": {"mode": "corner", "tolerance": 30},
}


func _run() -> void:
	print("\n================ SHEET INSPECTOR ================")
	for path in SHEETS:
		_inspect(path)
	print("================================================\n")


func _inspect(path: String) -> void:
	print("\n", path)
	if not ResourceLoader.exists(path):
		print("  (not found - skipping)")
		return
	var tex := load(path)
	if not (tex is Texture2D):
		print("  (not a texture)")
		return
	var img: Image = (tex as Texture2D).get_image()
	print("  sheet size: %dx%d" % [img.get_width(), img.get_height()])

	var res := SheetSlicer.slice(img, TEST_CFG)
	if not res.ok:
		for w in res.warnings:
			print("  ERROR: ", w)
		return

	print("  detected frames: %d" % res.frames.size())
	print("  uniform frame size: %dx%d" % [res.frame_size.x, res.frame_size.y])
	for w in res.warnings:
		print("  ! ", w)

	var widths: Array[int] = []
	var heights: Array[int] = []
	for i in res.boxes.size():
		var b = res.boxes[i]
		widths.append(b.content.size.x)
		heights.append(b.content.size.y)
		print("    frame %2d  cell x=%4d w=%3d   silhouette %3dx%3d at y=%d" % [
			i, b.cell.position.x, b.cell.size.x,
			b.content.size.x, b.content.size.y, b.content.position.y])

	if widths.size() > 1:
		print("  silhouette width  min/max: %d / %d" % [widths.min(), widths.max()])
		print("  silhouette height min/max: %d / %d" % [heights.min(), heights.max()])
		print("  -> suggested manifest entry:")
		print("     \"%s\": { \"file\": \"%s\", \"frames\": %d, \"fps\": 12, \"loop\": true, \"align\": \"feet\" }"
			% [path.get_file().get_basename(), path.get_file(), res.frames.size()])
