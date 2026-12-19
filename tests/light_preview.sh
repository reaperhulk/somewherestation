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
# The opening score alternates left, right and center for eight replies.
ffmpeg -v error -y -i audio/echo_call.ogg -i audio/echo_0.ogg -i audio/echo_1.ogg -i audio/echo_2.ogg -i audio/echo_reeds.ogg -i audio/echo_flute.ogg \
  -filter_complex "[1:a]volume='if(lt(mod(t,9),3),0.707946,0)':eval=frame[l];[2:a]volume='if(gte(mod(t,9),6),0.707946,0)':eval=frame[c];[3:a]volume='if(between(mod(t,9),3,6),0.707946,0)':eval=frame[r];[0:a][l][c][r]amix=inputs=4:normalize=0,asplit[original][base];[base][4:a][5:a]amix=inputs=3:weights='1 0.316228 0.251189':normalize=0[guests]" \
  -map "[original]" -b:a 192k -metadata title="Echoes at Silver Bend" -metadata album="Somewhere Station" build/echoes.mp3 \
  -map "[guests]" -b:a 192k -metadata title="Echoes with Marta and Mrs. Reed" -metadata album="Somewhere Station" build/guest-players.mp3
ffmpeg -v error -y -i audio/limited.ogg -b:a 192k -metadata title="The Valley Limited" \
  -metadata album="Somewhere Station" build/valley-limited.mp3
