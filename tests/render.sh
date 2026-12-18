#!/usr/bin/env bash
# Run under Xvfb on a Linux machine without a display.
set -euo pipefail
mkdir -p build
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
godot --audio-driver Dummy --resolution 1280x720 -- --portrait 2>&1 | tee build/portrait.log
if grep -q "ERROR:" build/portrait.log; then exit 1; fi
test -s build/engine.png
godot --audio-driver Dummy --resolution 1280x720 -s tests/desk.gd -- --integration --pictures 2>&1 | tee build/town.log
grep -q "Desk tests passed" build/town.log
if grep -q "ERROR:" build/town.log; then exit 1; fi
for image in cover resume guide station diorama express trestle lamplight boarding freight town letters dedication night main-street guests fair-board festival concert fair commission north-row outings gazette shipment edition first-issue newsstand fair-visits recipes cider views menu; do
  test -s "build/$image.png"
done
