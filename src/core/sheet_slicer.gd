class_name SheetSlicer
extends RefCounted
##
## Turns a sprite sheet image into a list of equally-sized, consistently
## aligned frame images.
##
## The slicer never edits your artwork. It only:
##   1. crops to a region you specify (to cut titles / "FRAME 1" captions),
##   2. optionally knocks out a flat background colour so frames have alpha,
##   3. finds where each frame actually sits on the sheet,
##   4. re-pastes every frame into one uniform canvas using a stable anchor,
##      so the character cannot drift, jump or shake between frames.
##
## Step 4 is the important one. Hand-authored sheets almost never have the
## character sitting at the same offset inside each cell; aligning by the
## silhouette's feet (or its bounding box) is what makes a loop seamless.
##

enum Align {
	NONE,            ## keep each cell exactly as it was cut
	BBOX_CENTER,     ## centre the silhouette's bounding box
	BBOX_BOTTOM,     ## centre horizontally, sit the silhouette on the floor
	FEET_CENTROID,   ## floor-aligned, centred on the average X of the lowest rows
}

enum Layout {
	AUTO,   ## detect frames by scanning for vertical gaps of empty pixels
	GRID,   ## fixed cols x rows
}


## One detected frame, in source-image pixel coordinates.
class FrameBox extends RefCounted:
	var cell: Rect2i      ## the slice taken from the sheet
	var content: Rect2i   ## the non-transparent bounds inside the sheet
	func _init(c: Rect2i, inner: Rect2i) -> void:
		cell = c
		content = inner


## Result of a slice operation.
class SliceResult extends RefCounted:
	var frames: Array[Image] = []
	var frame_size: Vector2i = Vector2i.ZERO
	var boxes: Array = []            ## Array[FrameBox], in source coordinates
	var warnings: PackedStringArray = PackedStringArray()
	var ok: bool = true

	func describe() -> String:
		var s := "%d frame(s) @ %dx%d" % [frames.size(), frame_size.x, frame_size.y]
		for w in warnings:
			s += "\n    ! " + w
		return s


const ALIGN_NAMES := {
	"none": Align.NONE,
	"center": Align.BBOX_CENTER,
	"bbox_center": Align.BBOX_CENTER,
	"bottom_center": Align.BBOX_BOTTOM,
	"bbox_bottom": Align.BBOX_BOTTOM,
	"feet": Align.FEET_CENTROID,
	"feet_centroid": Align.FEET_CENTROID,
}


static func align_from_string(s: String) -> Align:
	return ALIGN_NAMES.get(s.to_lower(), Align.BBOX_BOTTOM)


## Main entry point.
##
## `cfg` keys (all optional unless noted):
##   crop            [x, y, w, h]   region of the sheet to look at
##   layout          "auto" | "grid"
##   frames          expected frame count (verified; mismatch is a warning)
##   cols, rows      for layout "grid"
##   background      { "mode": "none"|"corner"|"color", "color": "#rrggbb",
##                     "tolerance": 0..255, "feather": bool }
##   align           "none"|"center"|"bottom_center"|"feet"
##   min_frame_width minimum island width in px for auto layout (default 6)
##   gap             empty columns required to split two frames (default 2)
##   alpha_threshold pixel alpha above which a pixel counts as solid (default 0.08)
##   padding         extra transparent border added to every frame (default 2)
##   trim_to_content shrink the uniform canvas to the union of silhouettes (default true)
static func slice(src: Image, cfg: Dictionary = {}) -> SliceResult:
	var res := SliceResult.new()
	if src == null or src.is_empty():
		res.ok = false
		res.warnings.append("source image is empty")
		return res

	var img := Image.new()
	img.copy_from(src)
	if img.is_compressed():
		var err := img.decompress()
		if err != OK:
			res.ok = false
			res.warnings.append("texture is VRAM-compressed; re-import it with Compress Mode = Lossless")
			return res
	img.convert(Image.FORMAT_RGBA8)

	# ---- 1. crop ------------------------------------------------------
	var crop := _rect_from_cfg(cfg.get("crop", null), Rect2i(Vector2i.ZERO, img.get_size()))
	crop = crop.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if crop.size.x <= 0 or crop.size.y <= 0:
		res.ok = false
		res.warnings.append("crop rect is outside the image")
		return res
	var work := img.get_region(crop)

	# ---- 2. background knockout ---------------------------------------
	var bg: Dictionary = cfg.get("background", {})
	var bg_mode := String(bg.get("mode", "none"))
	if bg_mode != "none" and bg_mode != "":
		_knock_out_background(work, bg_mode, bg)

	var alpha_threshold := float(cfg.get("alpha_threshold", 0.08))

	# ---- 3. find frame cells ------------------------------------------
	var layout := Layout.AUTO
	if String(cfg.get("layout", "auto")).to_lower() == "grid":
		layout = Layout.GRID

	var cells: Array[Rect2i] = []
	if layout == Layout.GRID:
		cells = _grid_cells(work.get_size(), int(cfg.get("cols", 1)), int(cfg.get("rows", 1)))
	else:
		cells = _auto_cells(work, alpha_threshold,
			int(cfg.get("min_frame_width", 6)),
			int(cfg.get("gap", 2)))

	var expected := int(cfg.get("frames", 0))
	if expected > 0 and cells.size() != expected:
		res.warnings.append("expected %d frames but detected %d - check 'crop', 'gap' or switch to layout \"grid\"" % [expected, cells.size()])
	if cells.is_empty():
		res.ok = false
		res.warnings.append("no frames detected; the sheet may be fully opaque (set a 'background' mode) or fully transparent")
		return res

	# ---- 4. measure silhouettes ---------------------------------------
	var contents: Array[Rect2i] = []
	var usable: Array[Rect2i] = []
	for cell in cells:
		var inner := _content_bounds(work, cell, alpha_threshold)
		if inner.size.x <= 0 or inner.size.y <= 0:
			res.warnings.append("frame at x=%d is blank and was skipped" % cell.position.x)
			continue
		usable.append(cell)
		contents.append(inner)
	if usable.is_empty():
		res.ok = false
		res.warnings.append("every detected frame was blank")
		return res

	# ---- 5. re-paste into one uniform, anchored canvas -----------------
	var align := align_from_string(String(cfg.get("align", "bottom_center")))
	var padding := int(cfg.get("padding", 2))
	var trim := bool(cfg.get("trim_to_content", true))

	var canvas := Vector2i.ZERO
	if align == Align.NONE or not trim:
		for cell in usable:
			canvas.x = maxi(canvas.x, cell.size.x)
			canvas.y = maxi(canvas.y, cell.size.y)
	else:
		for inner in contents:
			canvas.x = maxi(canvas.x, inner.size.x)
			canvas.y = maxi(canvas.y, inner.size.y)
	canvas += Vector2i(padding, padding) * 2
	res.frame_size = canvas

	for i in usable.size():
		var cell: Rect2i = usable[i]
		var inner: Rect2i = contents[i]
		var out := Image.create(canvas.x, canvas.y, false, Image.FORMAT_RGBA8)
		out.fill(Color(0, 0, 0, 0))

		var piece: Rect2i
		var dst: Vector2i
		match align:
			Align.NONE:
				piece = cell
				dst = Vector2i(padding, padding)
			Align.BBOX_CENTER:
				piece = inner
				dst = Vector2i(
					(canvas.x - inner.size.x) / 2,
					(canvas.y - inner.size.y) / 2)
			Align.FEET_CENTROID:
				piece = inner
				var cx := _foot_centroid_x(work, inner, alpha_threshold)
				dst = Vector2i(
					int(round(canvas.x * 0.5 - (cx - inner.position.x))),
					canvas.y - padding - inner.size.y)
			_: # Align.BBOX_BOTTOM
				piece = inner
				dst = Vector2i(
					(canvas.x - inner.size.x) / 2,
					canvas.y - padding - inner.size.y)

		dst.x = clampi(dst.x, 0, maxi(0, canvas.x - piece.size.x))
		dst.y = clampi(dst.y, 0, maxi(0, canvas.y - piece.size.y))
		out.blit_rect(work, piece, dst)
		res.frames.append(out)

		var src_cell := Rect2i(cell.position + crop.position, cell.size)
		var src_inner := Rect2i(inner.position + crop.position, inner.size)
		res.boxes.append(FrameBox.new(src_cell, src_inner))

	return res


# --------------------------------------------------------------------------
# internals
# --------------------------------------------------------------------------

static func _rect_from_cfg(v: Variant, fallback: Rect2i) -> Rect2i:
	if v is Array and (v as Array).size() == 4:
		var a: Array = v
		return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))
	if v is Dictionary:
		var d: Dictionary = v
		return Rect2i(int(d.get("x", 0)), int(d.get("y", 0)),
			int(d.get("w", fallback.size.x)), int(d.get("h", fallback.size.y)))
	return fallback


static func _knock_out_background(img: Image, mode: String, cfg: Dictionary) -> void:
	var key := Color(0, 0, 0, 0)
	if mode == "color":
		key = Color(String(cfg.get("color", "#ffffff")))
	else: # "corner" - sample the four corners and use the most common one
		var w := img.get_width()
		var h := img.get_height()
		var samples := [
			img.get_pixel(0, 0), img.get_pixel(w - 1, 0),
			img.get_pixel(0, h - 1), img.get_pixel(w - 1, h - 1),
		]
		var best: Color = samples[0]
		var best_hits := 0
		for c in samples:
			var hits := 0
			for o in samples:
				if _close(c, o, 0.08):
					hits += 1
			if hits > best_hits:
				best_hits = hits
				best = c
		key = best

	var tol := float(cfg.get("tolerance", 28)) / 255.0
	var feather := bool(cfg.get("feather", true))
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			var d := _dist(c, key)
			if d <= tol:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
			elif feather and d <= tol * 1.6:
				var t := inverse_lerp(tol, tol * 1.6, d)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * t))


static func _close(a: Color, b: Color, tol: float) -> bool:
	return _dist(a, b) <= tol


static func _dist(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))


static func _grid_cells(size: Vector2i, cols: int, rows: int) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	cols = maxi(1, cols)
	rows = maxi(1, rows)
	var cw := size.x / cols
	var ch := size.y / rows
	for r in rows:
		for c in cols:
			out.append(Rect2i(c * cw, r * ch, cw, ch))
	return out


## Column-scan frame detection: a run of columns containing solid pixels is
## one frame; `gap` consecutive empty columns end it.
static func _auto_cells(img: Image, alpha_threshold: float, min_w: int, gap: int) -> Array[Rect2i]:
	var w := img.get_width()
	var h := img.get_height()
	var solid := PackedByteArray()
	solid.resize(w)
	for x in w:
		var hit := 0
		for y in h:
			if img.get_pixel(x, y).a > alpha_threshold:
				hit = 1
				break
		solid[x] = hit

	var out: Array[Rect2i] = []
	var start := -1
	var empty_run := 0
	for x in w:
		if solid[x] == 1:
			if start < 0:
				start = x
			empty_run = 0
		elif start >= 0:
			empty_run += 1
			if empty_run >= gap:
				var end := x - empty_run
				if end - start + 1 >= min_w:
					out.append(Rect2i(start, 0, end - start + 1, h))
				start = -1
				empty_run = 0
	if start >= 0 and w - start >= min_w:
		out.append(Rect2i(start, 0, w - start, h))
	return out


static func _content_bounds(img: Image, cell: Rect2i, alpha_threshold: float) -> Rect2i:
	var min_x := cell.position.x + cell.size.x
	var max_x := cell.position.x - 1
	var min_y := cell.position.y + cell.size.y
	var max_y := cell.position.y - 1
	for y in range(cell.position.y, cell.position.y + cell.size.y):
		for x in range(cell.position.x, cell.position.x + cell.size.x):
			if img.get_pixel(x, y).a > alpha_threshold:
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < min_x or max_y < min_y:
		return Rect2i(0, 0, 0, 0)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Average X of the solid pixels in the bottom slice of the silhouette.
## For a walk cycle this tracks the feet rather than the swinging torso,
## which is what keeps the character planted frame to frame.
static func _foot_centroid_x(img: Image, inner: Rect2i, alpha_threshold: float) -> float:
	var band := maxi(1, int(inner.size.y * 0.14))
	var y0 := inner.position.y + inner.size.y - band
	var sum := 0.0
	var count := 0
	for y in range(y0, inner.position.y + inner.size.y):
		for x in range(inner.position.x, inner.position.x + inner.size.x):
			if img.get_pixel(x, y).a > alpha_threshold:
				sum += float(x)
				count += 1
	if count == 0:
		return inner.position.x + inner.size.x * 0.5
	return sum / float(count)
