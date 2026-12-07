#!/bin/sh
# Records the trailer's gameplay shots (scripts/trailer.gd) into ../trailer/footage/raw/<shot>/ (PNG frames + WAV + track.json).
set -e
cd "$(dirname "$0")/.."
OUT=../trailer/footage/raw
for spec in hook:165 tension:105 bite:105 gate:70 stomp:90 climb:100 crate:75 streak:120 boss:270 claim:105 endbg:150; do
  shot=${spec%%:*}; frames=${spec##*:}
  rm -rf "$OUT/$shot"; mkdir -p "$OUT/$shot"
  godot --path . --write-movie "$OUT/$shot/f.png" --fixed-fps 30 --quit-after "$frames" -- --shot="$shot" --track="$PWD/$OUT/$shot/track.json" >/dev/null 2>&1
  echo "$shot: $(ls "$OUT/$shot" | grep -c png) frames"
done
