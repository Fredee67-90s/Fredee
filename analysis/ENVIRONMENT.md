# Environment capability report

Phase 1, step 1 of the Astra Animation Playbook workflow.
Recorded 2026-12-15. Everything below was measured by running the command named, not recalled.

## Machine

| Item | Value | How checked |
| --- | --- | --- |
| OS | Ubuntu 24.04.5 LTS, kernel 6.18.44 | `uname -a`, `/etc/os-release` |
| Arch | x86_64 | `uname -m` |
| CPU | Intel Xeon @ 2.30 GHz, 4 cores | `nproc`, `/proc/cpuinfo` |
| RAM | 15 GiB total, 15 GiB available | `free -h` |
| GPU | **None.** No `/dev/dri`, no `nvidia-smi`, `lspci` unavailable | direct checks |
| Disk | 61 G available on `/` | `df -h` |

**Consequence of no GPU:** all rendering is CPU-only software rasterisation on 4 cores.
This rules out GPU-accelerated path tracing and makes any heavy 3D render slow. It does not
rule out 3D — it changes which renderer is sensible.

## Video and audio tooling

| Tool | Status |
| --- | --- |
| ffmpeg | 6.1.1-3ubuntu5 |
| ffprobe | present |
| ffplay | present |
| mediainfo | not installed |
| sox | not installed |

Encoders confirmed present: `libx264`, `libx265`, `libvpx-vp9`, `aac`, `png`, `gif`.
`libx264` + `yuv420p` + `aac` covers the social-platform MP4 target the workflow asks for.

## Rendering / graphics

| Tool | Status |
| --- | --- |
| Blender | **not installed** |
| ImageMagick | 6.9.12-98 (`convert`, `montage`) |
| Inkscape / rsvg-convert / ghostscript | not installed |
| Python | 3.13.18, pip 24.0, venv working |
| Python libs present | `numpy`, `PIL` (Pillow) |
| Python libs absent | scipy, matplotlib, cairo, cairosvg, cv2, moviepy, manim, pygame, pymunk, shapely, svgwrite, noise, soundfile, pydub, trimesh, PyOpenGL, moderngl |
| Node | 22.23.5, npm 10.9.9, bun 1.4.4 |
| Playwright | 1.63.0 with bundled Chromium at `/opt/pw-browsers/chromium` |
| Other Node | typescript 6.0.2, ts-node, serve, http-server, prettier |
| Rust | rustc 1.97.0, cargo 1.97.0 |
| Fonts | 119 families, including Inter, Inter Display, DejaVu Sans/Serif/Mono, FreeSans, Bitstream Charter |

Headless Chromium via Playwright means browser-based rendering (Canvas 2D, SVG, WebGL via
Three.js) is available without installing anything, by screenshotting frames deterministically.

## Inspection pipeline — verified end to end

The workflow requires judging rendered pixels rather than reading code, so I tested the whole
chain on a synthetic clip I generated locally (`testsrc2`, 1080x1920, 30 fps, 3 s, with a sine
tone). That clip is a throwaway toolcheck, not a reference and not project output.

| Capability | Result |
| --- | --- |
| Encode H.264 + yuv420p + AAC | works |
| `ffprobe` duration / resolution / frame rate / audio streams | works — read 1080x1920, 30/1 fps, 90 video frames, 44.1 kHz mono AAC, 3.000 s |
| Sample frames at 2 fps (one every 0.5 s) | works — 6 frames |
| Contact sheet (`tile` filter, and `montage`) | works |
| **View an image** | **works** — I viewed the generated contact sheet and could read its content |
| Audio loudness (`ebur128`) | works — reported I: -21.8 LUFS, LRA 20.0 LU |
| Audio waveform image (`showwavespic`) | works |
| Audio spectrogram (`showspectrumpic`) | works |

So for real reference clips I would be able to read their technical properties, sample and view
frames, step through transitions, and analyse their audio — provided the clips decode with
ffmpeg, which I cannot confirm until I have them.

## Measured times

Only the toolcheck steps above were timed, and each completed in under a second; they are not
representative of anything. **All render times for the actual video: unknown** — nothing has
been rendered yet.

## Blocking gaps

1. **No reference clips.** `./references` does not exist. A search for video and audio files
   across the project, the upload directory and the scratchpad returned nothing.
   The only upload was `astra-animation-playbook.zip`, which is the workflow documentation
   itself and contains no footage (its own README confirms: "No reference videos and no footage
   from any video").
2. **No subject.** The `[NEW SUBJECT]` placeholder was not filled in.

Phase 1 steps 2-4 and the STYLE_SPEC.md deliverable cannot be produced without item 1.
