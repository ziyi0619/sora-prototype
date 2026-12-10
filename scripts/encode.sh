#!/bin/bash
# Makes browser-friendly copies of every recording at 60 fps, TV range: H.264 MP4 for all,
# VP9 WebM for the continuous film (or for every demo when WEBM_ALL=true).
set -uo pipefail
WEBM_ALL=${WEBM_ALL:-false}
for dir in out/*/; do
  name=$(basename "$dir")
  [ -f "$dir/raw.mp4" ] || continue
  trim=$(cat "$dir/trim.txt" 2> /dev/null || echo 0)
  echo "== $name (trim ${trim}s)"
  vf="fps=60,scale=out_range=tv,format=yuv420p"
  ffmpeg -hide_banner -loglevel error -y -ss "$trim" -i "$dir/raw.mp4" -an -vf "$vf" \
    -c:v libx264 -preset medium -crf 18 -profile:v high -pix_fmt yuv420p -color_range tv \
    -movflags +faststart "$dir/$name.mp4"
  [ "$name" = film ] || [ "$WEBM_ALL" = true ] && ffmpeg -hide_banner -loglevel error -y -ss "$trim" -i "$dir/raw.mp4" -an -vf "$vf" \
    -c:v libvpx-vp9 -b:v 0 -crf 31 -row-mt 1 -tile-columns 2 -deadline good -cpu-used 5 -pix_fmt yuv420p -color_range tv \
    "$dir/$name.webm"
  for f in "$dir/$name.mp4" "$dir/$name.webm"; do
    [ -f "$f" ] || continue
    ffprobe -v error -select_streams v:0 \
      -show_entries stream=codec_name,width,height,pix_fmt,color_range,avg_frame_rate:format=duration,size \
      -of default=nw=1 "$f" > "$f.probe.txt" && echo "  $(basename "$f"): $(tr '\n' ' ' < "$f.probe.txt")"
  done
done
