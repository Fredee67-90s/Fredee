# Versions

Never delete a version (references/01_WORKFLOW.md). Each `vN/` holds:

- `contact.jpg`  — the whole video sampled ~1 s apart, Full light
- `notes.md`     — what changed and why, and what the sheet showed

The source for a version is a commit on branch `ccr-5bba9151-9z42wd`:

| version | commit    | what it is |
|---------|-----------|------------|
| v1      | `bcce1ff` | first whole-video pass; gates green, but long dead holds |
| v2      | `091f3b5` | dead holds removed, every travel lands on its word |
| v3      | `2bfed7b` | narration added; timeline rebuilt from the real voice; cut to the evidence |

Video 3, `src/videos/03_cold` - "There Is No Such Thing As Cold":

| version   | what it is |
|-----------|------------|
| cold_v1   | first whole-video pass; gates green, but a 5.5 s static stretch and sky above the set |
| cold_v2   | pump stretch cuts to the circuit diagram; wides shot from inside the room; tin ceiling |
| cold_v3   | push added through the two remaining quiet holds - final |

Restore one with `git checkout <commit> -- src/videos/02_the_nine`
(or `src/videos/03_cold` for the cold_* versions).
(Tags `v1` / `v2` exist locally but this environment's git proxy refuses tag
pushes, so the commit IDs above are the durable reference.)

Preview MP4s live in `out/` (gitignored — they are large and rebuildable):

    npm run preview        # Lite light   -> out/preview_lite.mp4
    npm run preview:full   # Full light   -> out/preview_full.mp4

Both of those are 540x960. For the file you actually publish, run `render.command`
and choose **2) Full HD (1080x1920)**.

The narration lives at `public/voice.wav` and is wired in through `AUDIO` in
`src/videos/02_the_nine/set.tsx`. `src/videos/02_the_nine/the_nine.srt` is the
subtitle file, timed from that same recording.
