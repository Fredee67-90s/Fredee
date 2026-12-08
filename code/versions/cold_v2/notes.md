# 03_cold v2

Three faults fixed, all found by reviewing the whole of v1 rather than by any check.

| fault | how it was found | fix |
|---|---|---|
| 27.3-32.7 s was one near-static picture - the drum held through the entire pump sentence | per-0.5 s image-change metric: 0.9 against a median of 5.9 | cut to the circuit diagram on "a pump squeezes". `chartAt` already lights leg 1 there, so the cut explains instead of repeating the drum |
| open sky along the top of frame at 42 s | contact sheet C | `loop1` pulls out to the chart and the drum, 2 m apart; on a 48 lens that put the camera at z=+5.2, outside the room. Wide lens (76) brings it back inside |
| the ceiling stopped short of where the widest shots sit | same | extended the plane, tin repeat scaled to match |

Gates PASS hard=0 warnings=0. Shake rms 0.23 px, max 2.59 px.

## Render accounting

1613 frames. First pass: 76 flagged by the neighbour test, 96 by intra-frame
duplication, 73 agreed; union of 99 re-rendered individually, both detectors then
clean. Pump range (811-1024) and tail (1150-1612) re-rendered after the fixes;
that produced 34 and 41 newly corrupt frames, union 44, repaired, both clean again.

Roughly 6% of frames come out of this container's software-GL renderer corrupted,
and a re-render of a range produces a fresh crop of them, so the detectors have to
be re-run after every range re-render, not just once.

## A copy bug worth remembering

The script that moved re-rendered frames into place used `printf %04d $i` where `$i`
had already been parsed from a zero-padded filename. Bash read `0811` as octal and
refused it, so frames 811-999 silently did not copy while 1000-1024 did, leaving the
sequence half old and half new. Remotion pads the frame number differently depending
on how many frames the range holds - 3 digits for a 3-frame range, 4 for a 214-frame
one - so the safe move is to copy the files as named and never re-derive the number.
