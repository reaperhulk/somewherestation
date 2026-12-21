#!/usr/bin/env bash
# In CI render the actual release, with no access to the player's save.
set -euo pipefail
mkdir -p build
if [[ ${1:-} == --release ]]; then
  export XDG_DATA_HOME="$(mktemp -d "$PWD/build/portraits-XXXXXX")"
  runner=(build/Station.x86_64)
  folder="$XDG_DATA_HOME/godot/app_userdata/Somewhere Station/captures"
else
  runner=(godot)
  folder="$PWD/build"
fi
"${runner[@]}" --audio-driver Dummy --disable-vsync --resolution 1280x720 -- --portrait 2>&1 | tee build/portrait.log
if grep -q "ERROR:" build/portrait.log; then exit 1; fi
for shot in engine cab window-engineer window-fireman bunker-top bunker-trucks office-day office-dusk; do
  file="$folder/$shot.png"
  grep -Fxq "Captured $file" build/portrait.log
  test -s "$file"
  if [[ ${1:-} == --release ]]; then mv "$file" build/; fi
done
