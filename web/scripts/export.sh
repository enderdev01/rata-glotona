#!/bin/sh
# Exports the Godot game into public/ and gzips the engine: Workers assets stop at 25 MiB per file,
# and src/index.ts serves public/index.wasm.gz as index.wasm. Needs Godot 4.7 with its web export templates.
set -e
cd "$(dirname "$0")/.."
rm -f public/index.*
godot --headless --path ../godot --export-release Web "$PWD/public/index.html"
gzip -9 public/index.wasm
# the loading screen runs the game's own rat towards its burger
mkdir -p public/sprites && cp ../godot/assets/sprites/rat.png ../godot/assets/sprites/burg.png public/sprites/
# Godot's page turns zoom off; the canvas already blocks pinch with touch-action: none, so the ranking dialog can keep it.
sed -i.bak 's/, user-scalable=no//' public/index.html && rm public/index.html.bak
ls -l public/index.*
