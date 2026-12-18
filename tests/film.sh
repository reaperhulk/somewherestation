#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
godot --resolution 960x540 --write-movie build/tour.avi --fixed-fps 24 -- --bench
ffmpeg -loglevel error -y -i build/tour.avi -an -c:v libx264 -pix_fmt yuv420p -movflags +faststart build/tour.mp4
ffprobe -v error -show_entries stream=codec_name,width,height,nb_frames build/tour.mp4
