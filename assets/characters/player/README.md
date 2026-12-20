# Player sprite sheets

Drop your PNG sheets in this folder, then copy `animations.json.template`
to `animations.json` and point each entry at a file.

The game reads `animations.json` at startup. Until it exists, the prototype
runs on temporary placeholder geometry and prints a readiness report in the
output panel listing every state it could not find.

Import settings that matter:

* **Filter:** Off (nearest) - keeps pixel art crisp.
* **Mipmaps:** off.
* **Compress Mode:** Lossless. VRAM compression makes the sheet unreadable
  to the slicer and it will say so rather than fail quietly.

See `docs/SPRITE_PIPELINE.md` for the full field reference.
