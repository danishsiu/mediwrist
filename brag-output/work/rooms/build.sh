#!/usr/bin/env bash
# Bundles the earlier film's room illustrations (video/src/film/illustration)
# into composition/assets/js/rooms.js, drawn by their own React code with a
# stand-in for `remotion`. Run from the repo root: bash brag-output/work/rooms/build.sh
set -euo pipefail
NODE_PATH=video/node_modules video/node_modules/.bin/esbuild brag-output/work/rooms/entry.tsx \
  --bundle --format=iife --minify --platform=browser --jsx=automatic \
  --alias:remotion=./brag-output/work/rooms/remotion-shim.ts \
  --define:process.env.NODE_ENV='"production"' \
  --outfile=brag-output/composition/assets/js/rooms.js
# React's scheduler reads the clock; static markup never uses it, but
# HyperFrames' lint rightly refuses any clock in a render. Pin it.
sed -i 's/performance\.now()/0/g' brag-output/composition/assets/js/rooms.js
