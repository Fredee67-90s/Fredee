#!/bin/bash
# Repair the random single-frame corruption the software-GL renderer produces:
# find frames that differ hugely from BOTH neighbours while the neighbours match each other
# (a real cut changes the image and keeps it changed; a corrupt frame pops and reverts),
# then re-render those frames one at a time, which has never produced a bad frame.
set -e
DIR=${1:-out/frames}
ffmpeg -v error -framerate 30 -start_number 0 -i "$DIR/element-%04d.png" \
  -vf "tblend=all_mode=difference,signalstats,metadata=print:key=lavfi.signalstats.YAVG:file=-" -f null - 2>/dev/null \
  | paste - - | sed 's/.*pts_time:\([0-9.]*\).*YAVG=\(.*\)/\1 \2/' > /tmp/d.txt
# frame index of a diff line n (1-based) is n  (diff n = |frame n - frame n-1|)
bad=()
n=0
while read -r t v; do
  n=$((n+1))
  big=$(awk -v v="$v" 'BEGIN{print (v>12)?1:0}')
  [ "$big" = "1" ] || continue
  i=$n
  a=$(printf "%s/element-%04d.png" "$DIR" $((i-1))); c=$(printf "%s/element-%04d.png" "$DIR" $((i+1)))
  [ -f "$a" ] && [ -f "$c" ] || continue
  skip=$(convert "$a" "$c" -compose difference -composite -format "%[fx:mean*255]" info:)
  # Ratio, not a fixed threshold: a corrupt frame differs from its predecessor FAR more than the
  # predecessor differs from the frame after it (the change reverts). A genuine cut or a fast move
  # gives roughly the same figure both ways, because the change persists. A fixed cut-off fails
  # here - during a travel the neighbours are already 13-18 apart, which hid two corrupt frames.
  if awk -v x="$v" -v s="$skip" 'BEGIN{exit !(x > 2.5*s)}'; then bad+=("$i"); fi
done < /tmp/d.txt
echo "corrupt frames: ${#bad[@]}"
printf '%s\n' "${bad[@]}" | tr '\n' ',' | sed 's/,$//'
