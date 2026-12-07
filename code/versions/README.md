# Versions

Never delete a version (references/01_WORKFLOW.md). Each `vN/` holds:

- `contact.jpg`  — the whole video sampled ~1 s apart, Full light
- `notes.md`     — what changed and why, and what the sheet showed

The source for a version is the git commit tagged `vN` on this branch, so any
version can be restored with `git checkout vN -- src/videos/02_the_nine`.

Preview MP4s live in `out/` (gitignored — they are large and rebuildable):

    npm run preview        # Lite light   -> out/preview_lite.mp4
    npm run preview:full   # Full light   -> out/preview_full.mp4
