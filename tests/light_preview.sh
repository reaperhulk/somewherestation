#!/usr/bin/env bash
# Match the live trio's relative gains, with a little headroom for MP3.
set -euo pipefail
mkdir -p build
ffmpeg -v error -y -i audio/light_guitar.ogg -i audio/light_harmonica.ogg -i audio/light_mandolin.ogg \
  -filter_complex "amix=inputs=3:weights='1 0.794328 0.630957':normalize=0,volume=0.75" \
  -b:a 192k -metadata title="Last Light" -metadata album="Somewhere Station" build/last-light.mp3
ffmpeg -v error -y -i audio/juniper.ogg -b:a 192k -metadata title="Around the Bend" \
  -metadata album="Somewhere Station" build/around-the-bend.mp3
# Skip the whistle gap for the gallery.
ffmpeg -v error -y -ss 2 -i audio/town_7.ogg -b:a 192k -metadata title="Nine Miles Home" \
  -metadata album="Somewhere Station" build/nine-miles-home.mp3
ffmpeg -v error -y -i audio/schoolhouse.ogg -b:a 192k -metadata title="The Schoolhouse Run" \
  -metadata album="Somewhere Station" build/schoolhouse-run.mp3
ffmpeg -v error -y -i audio/orchard.wav -b:a 192k -metadata title="Six Trees by the Creek" \
  -metadata album="Somewhere Station" build/six-trees.mp3
ffmpeg -v error -y -i audio/fountain_steps.ogg -b:a 192k -metadata title="The Fountain Steps" \
  -metadata album="Somewhere Station" build/fountain-steps.mp3
