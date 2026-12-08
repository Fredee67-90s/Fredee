# 03_cold v3 - final

Two holds that still read as stalls in v2 were given a push you can see:
the 2.7 s drum MCU at 27-29.7 s (1.06 -> 1.15) and the fridge interior at
18-21 s (1.05 -> 1.13). Composition unchanged, so gates and shake are
unaffected.

## On the dead-hold metric

After the change the drum shot still measures 1.0 against a median of 5.9,
which looks like a stall but is not one. Comparing frames 811 / 845 / 880
shows the drum growing clearly across the shot. The metric counts absolute
pixel change, and this frame is low-contrast - a dark drum on a cream wall
above a white cabinet - so real camera movement produces small numbers.
The metric finds dead holds; it cannot tell a dead hold from a quiet one,
so a low reading has to be checked against the frames before acting on it.

## Final state

| | |
|---|---|
| duration | 53.75 s |
| words / rate | 192 / 3.57 w/s (formula band 3.3-3.8) |
| takes / ASL | 15 / 3.58 s (grammar band 3.4-5.0) |
| gates | PASS hard=0 waived=0 warnings=0 |
| shake | rms 0.23 px, max 2.59 px |
| frames | 1613 @ 540x960, both corrupt-frame detectors clean |
| narration | Kokoro am_fenrir, -16 LUFS, `public/voice_cold.wav` |

## Still outstanding

The 1080x1920 master has not been produced. That needs `render.command`
option 2 on the user's own machine, which has not been reachable from this
session, so every render here is the 540x960 preview size.
