#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
film_train() {
  local clip="$1"
  shift
  local script=tests/passage.gd
  if [ "$clip" = boarding ]; then script=tests/boarding_film.gd; fi
  case "$clip" in special|homeward|day-off) script=tests/special_film.gd ;; esac
  if [ "$clip" = mirror ]; then script=tests/mirror_film.gd; fi
  if [ "$clip" = shadow ]; then script=tests/shadow_film.gd; fi
  if [ "$clip" = windows ]; then script=tests/windows_film.gd; fi
  if [ "$clip" = scenic ]; then script=tests/scenic_film.gd; fi
  if [ "$clip" = hoist ]; then script=tests/hoist_film.gd; fi
  if [ "$clip" = pump ]; then script=tests/pump_film.gd; fi
  if [ "$clip" = bird-air ]; then script=tests/bird_film.gd; fi
  if [ "$clip" = water ]; then script=tests/water_film.gd; fi
  timeout 400 godot --resolution 960x540 --write-movie build/${clip}.avi --fixed-fps 24 -s "$script" -- --integration "$@" 2>&1 | tee build/${clip}.log
  if grep -q "ERROR:" build/${clip}.log; then exit 1; fi
  if [ "$clip" = boarding ]; then grep -q "Boarding film finished" build/boarding.log; fi
  if [[ "$script" = tests/special_film.gd ]]; then grep -q "Special film finished" "build/$clip.log"; fi
  if [ "$clip" = mirror ]; then grep -q "Mirror film finished" build/mirror.log; fi
  if [ "$clip" = shadow ]; then grep -q "Shadow film finished" build/shadow.log; fi
  if [ "$clip" = windows ]; then grep -q "Windows film finished" build/windows.log; fi
  if [ "$clip" = scenic ]; then grep -q "Scenic film finished" build/scenic.log; fi
  if [ "$clip" = hoist ]; then grep -q "Hoist film finished" build/hoist.log; fi
  if [ "$clip" = pump ]; then grep -q "Pump film finished" build/pump.log; fi
  if [ "$clip" = bird-air ]; then grep -q "Bird film finished" build/bird-air.log; fi
  if [ "$clip" = water ]; then grep -q "Water film finished" build/water.log; fi
  # Movie Maker also writes a frame as the scene tree quits. The
  # dedication returns to its ticket there, outside the 16-second ride.
  local chapters=()
  if [ "$clip" = mirror ]; then cp tests/mirror.ffmeta build/mirror.ffmeta; fi
  if [ "$clip" = windows ]; then
    chapters=(-f ffmetadata -i tests/windows.ffmeta -map 0:v -map 0:a -map_chapters 1 -t 20)
  elif [[ "$script" = tests/special_film.gd || "$clip" = mirror ]]; then
    chapters=(-f ffmetadata -i "build/$clip.ffmeta" -map 0:v -map 0:a -map_chapters 1 -t 16)
  fi
  local trim=()
  if [ "$clip" = shadow ]; then trim=(-t 18); fi
  if [ "$clip" = scenic ]; then trim=(-t 14); fi
  if [ "$clip" = hoist ]; then trim=(-t 6); fi
  if [ "$clip" = pump ]; then trim=(-t 5); fi
  if [ "$clip" = bird-air ]; then trim=(-t 12); fi
  ffmpeg -loglevel error -y -i build/${clip}.avi "${chapters[@]}" "${trim[@]}" -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart build/${clip}.mp4
  test "$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 build/${clip}.mp4)" = aac
  test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 build/${clip}.mp4)" -ge 120
  if (( ${#chapters[@]} )); then
    python3 tests/film_score.py "$clip"
  fi
  # A silent track can pass the stream check even when no exhaust was recorded.
  ffmpeg -v error -i build/${clip}.mp4 -vn -ac 1 -f s16le - | python3 -c 'import array,sys; assert max(array.array("h", sys.stdin.buffer.read()))>100'
}
film_type() {
  timeout 400 godot --resolution 1280x720 --disable-vsync --audio-driver Dummy -s tests/type_film.gd -- --integration 2>&1 | tee build/set-in-type.log
  if grep -q "ERROR:" build/set-in-type.log; then exit 1; fi
  grep -q "Type film finished" build/set-in-type.log
  ffmpeg -v error -y -framerate 40/7 -i build/jig%03d.png -i build/jig.wav -t 21 -vf fps=24 -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 192k build/set-in-type.mp4
  test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 build/set-in-type.mp4)" = 504
}
if (( $# )); then
  for choice in "$@"; do
    case "$choice" in
      --shadow) film_train shadow ;;
      --windows) film_train windows --dusk --eco ;;
      --scenic) film_train scenic --eco ;;
      --hoist) film_train hoist --eco ;;
      --set-in-type) film_type ;;
      --pump) film_train pump ;;
      --bird-air) film_train bird-air --eco ;;
      --mirror) film_train mirror ;;
      --boarding) film_train boarding ;;
      --special) film_train special ;;
      --homeward|--day-off) film_train "${choice#--}" "$choice" ;;
      *) echo "Unknown film $choice" >&2; exit 2 ;;
    esac
  done
  exit 0
fi
godot --resolution 960x540 --write-movie build/tour.avi --fixed-fps 24 -- --bench
ffmpeg -loglevel error -y -i build/tour.avi -an -c:v libx264 -pix_fmt yuv420p -movflags +faststart build/tour.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames build/tour.mp4
godot --resolution 960x540 --write-movie build/concert.avi --fixed-fps 24 -s tests/concert.gd -- --integration --dusk
ffmpeg -loglevel error -y -i build/concert.avi -i audio/fair.wav -map 0:v -map 1:a -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest -movflags +faststart build/concert.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames build/concert.mp4
test "$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 build/concert.mp4)" = aac
test "$(ffprobe -v error -select_streams v:0 -show_entries stream=nb_frames -of csv=p=0 build/concert.mp4)" -ge 328
film_train boarding
film_train water
film_train mirror
film_train special
film_train homeward --homeward
film_train day-off --day-off
film_train passage
film_train departure --departure
film_train crossing --crossing
film_train sundown --postcard
# Movie Maker requires a render target even for this audio measurement.
godot --write-movie build/listen.avi --fixed-fps 24 -s tests/listen.gd -- --integration 2>&1 | tee build/listen.log
grep -q "Valley recording finished" build/listen.log
if grep -q "ERROR:" build/listen.log; then exit 1; fi
python3 tests/listen.py | tee -a build/listen.log
