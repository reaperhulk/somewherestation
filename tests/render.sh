#!/usr/bin/env bash
# Run under Xvfb on a Linux machine without a display.
set -euo pipefail
mkdir -p build
render_desk() {
  local log=$1
  shift
  godot --audio-driver Dummy --disable-vsync --resolution 1280x720 -s tests/desk.gd -- --integration --pictures "$@" 2>&1 | tee "$log"
  grep -q "${suite:-Desk} tests passed" "$log"
  if grep -q "ERROR:" "$log"; then exit 1; fi
}
render_paper() {
  # Check the completed newspaper chapter at the minimum window size.
  timeout 300 godot --audio-driver Dummy --disable-vsync --resolution 1280x720 \
    -s tests/booking.gd -- --integration --pictures --view=copy-letters \
    --view=room-invite --view=room-train --view=room-open \
    --view=reading-0-0 --view=reading-0-1 --view=reading-1-0 --view=reading-1-1 \
    --view=reading-2-0 --view=reading-2-1 --view=porch-edition --view=pepper --view=traveling-shelf --view=shelf-excerpt --view=resume-shelf --view=keepers --view=bindings --view=ribbon-coda --view=inscription --view=school-routes --view=school-lessons --view=homework-0 --view=homework-1 --view=homework-2 \
    --view=study-{raised,ground}-{0,1,2} --view=picture-clue --view=picture-daily --view=card-signed --view=card-pupil --view=class-print-{1,2} --view=survey-{plan,open} --view=tin-dock --view=ortega-{family,tin,home} --view=plate-{0,1,2} 2>&1 | tee build/booking-gallery.log
  grep -q 'Booking tests passed' build/booking-gallery.log
  if grep -q 'ERROR:' build/booking-gallery.log; then exit 1; fi
  for shot in copy-letters room-invite room-train room-open reading-{0,1,2}-{0,1} porch-edition pepper traveling-shelf shelf-excerpt resume-shelf keepers bindings ribbon-coda inscription school-routes school-lessons homework-{0,1,2} study-{raised,ground}-{0,1,2} picture-clue picture-daily card-signed card-pupil class-print-{1,2} survey-{plan,open} tin-dock ortega-{family,tin,home} plate-{0,1,2}; do test -s "build/$shot.png"; done
}
render_gallery() {
  # Compare the same camera twice in one frozen scene. The full three-tier
  # audit is available by omitting --balanced-only.
  timeout 240 godot --audio-driver Dummy --disable-vsync --resolution 1280x720 \
    -s tests/ground_budget.gd -- --integration --balanced-only 2>&1 | tee build/ground.log
  grep -q 'Terrain comparisons passed' build/ground.log
  if grep -q 'ERROR:' build/ground.log; then exit 1; fi
  if [[ ${NEWSPAPER_RENDERED:-} != 1 ]]; then render_paper; fi
  # Check the first playable fork for terrain occlusion before the long gallery.
  timeout 280 godot --audio-driver Dummy --resolution 1280x720 \
    -s tests/first_drive.gd -- --integration --pictures --view=first-drive-choice \
    --view=first-drive-lookout --view=first-drive-title 2>&1 | tee build/first-drive.log
  grep -q 'First drive tests passed' build/first-drive.log
  if grep -q 'ERROR:' build/first-drive.log; then exit 1; fi
  render_desk build/town.log
  python3 tests/review.py
}
if [[ ${1:-} == --newspaper-only ]]; then
  render_paper
  exit 0
fi
if [[ ${1:-} == --opening-only ]]; then
  suite=Opening render_desk build/opening.log --opening-only
  exit 0
fi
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
bash tests/portraits.sh "${2:-}"
if [[ ${1:-} != --presets-only ]]; then
  render_gallery
fi
