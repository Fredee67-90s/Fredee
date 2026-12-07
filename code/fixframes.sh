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
  big=$(awk -v v="$v" 'BEGIN{print (v>15)?1:0}')
  [ "$big" = "1" ] || continue
  i=$n
  a=$(printf "%s/element-%04d.png" "$DIR" $((i-1))); c=$(printf "%s/element-%04d.png" "$DIR" $((i+1)))
  [ -f "$a" ] && [ -f "$c" ] || continue
  skip=$(convert "$a" "$c" -compose difference -composite -format "%[fx:mean*255]" info:)
  # neighbours match each other => the frame between them is the odd one out
  if awk -v s="$skip" 'BEGIN{exit !(s<12)}'; then bad+=("$i"); fi
done < /tmp/d.txt
echo "corrupt frames: ${#bad[@]}"
printf '%s\n' "${bad[@]}" | tr '\n' ',' | sed 's/,$//'
