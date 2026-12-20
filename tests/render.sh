#!/usr/bin/env bash
# Run under Xvfb on a Linux machine without a display.
set -euo pipefail
mkdir -p build
render_desk() {
  local log=$1
  shift
  godot --audio-driver Dummy --disable-vsync --resolution 1280x720 -s tests/desk.gd -- --integration --pictures "$@" 2>&1 | tee "$log"
  grep -q "Desk tests passed" "$log"
  if grep -q "ERROR:" "$log"; then exit 1; fi
}
render_gallery() {
  render_desk build/town.log
  python3 tests/review.py
}
if [[ ${1:-} == --gallery-only ]]; then
  render_gallery
  exit 0
fi
if (( $# )) && [[ $1 != --presets-only ]]; then
  views=()
  for view in "$@"; do views+=("--view=$view"); done
  render_desk build/selected.log "${views[@]}"
  exit 0
fi
index=0
for preset in eco balanced ultra; do
  godot --audio-driver Dummy --disable-vsync --resolution 960x540 -- --bench --capture "--$preset" 2>&1 | tee "build/$preset.log"
  grep -q 'BENCH ' "build/$preset.log"
  if grep -q "ERROR:" "build/$preset.log"; then exit 1; fi
  for frame in 12 57 102; do
    test -s "build/view-$index-$frame.png"
  done
  index=$((index+1))
done
godot --audio-driver Dummy --disable-vsync --resolution 1280x720 -- --portrait 2>&1 | tee build/portrait.log
if grep -q "ERROR:" build/portrait.log; then exit 1; fi
test -s build/engine.png
test -s build/cab.png
test -s build/office-day.png
test -s build/office-dusk.png
if [[ ${1:-} != --presets-only ]]; then
  render_gallery
fi
