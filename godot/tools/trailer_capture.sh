#!/bin/sh
# Records the trailer's gameplay shots (scripts/trailer.gd) into ../trailer/footage/raw/<shot>/ (PNG frames + WAV + track.json).
set -e
# SHOTS="name:frames ..." records only those shots.
cd "$(dirname "$0")/.."
OUT=../trailer/footage/raw
for spec in ${SHOTS:-hook:210 tension:105 bite:105 gate:70 stomp:90 climb:100 crate:90 streak:120 wcocina:60 walmacen:60 wcallejon:60 wmercado:60 walcant:60 wazotea:60 bfrutera:90 bexterm:110 bgato:200 claim:165 endbg:170}; do
  shot=${spec%%:*}; frames=${spec##*:}
  rm -rf "$OUT/$shot"; mkdir -p "$OUT/$shot"
  godot --path . --write-movie "$OUT/$shot/f.png" --fixed-fps 30 --quit-after "$frames" -- --shot="$shot" --track="$PWD/$OUT/$shot/track.json" >/dev/null 2>&1
  echo "$shot: $(ls "$OUT/$shot" | grep -c png) frames"
done
