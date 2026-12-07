# Versions

Never delete a version (references/01_WORKFLOW.md). Each `vN/` holds:

- `contact.jpg`  — the whole video sampled ~1 s apart, Full light
- `notes.md`     — what changed and why, and what the sheet showed

The source for a version is a commit on branch `ccr-5bba9151-9z42wd`:

| version | commit    | what it is |
|---------|-----------|------------|
| v1      | `bcce1ff` | first whole-video pass; gates green, but long dead holds |
| v2      | `091f3b5` | dead holds removed, every travel lands on its word |

Restore one with `git checkout <commit> -- src/videos/02_the_nine`.
(Tags `v1` / `v2` exist locally but this environment's git proxy refuses tag
pushes, so the commit IDs above are the durable reference.)

Preview MP4s live in `out/` (gitignored — they are large and rebuildable):

    npm run preview        # Lite light   -> out/preview_lite.mp4
    npm run preview:full   # Full light   -> out/preview_full.mp4
