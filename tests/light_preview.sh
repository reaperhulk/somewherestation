#!/usr/bin/env bash
# Match the live quintet's relative gains, with a little headroom for MP3.
set -euo pipefail
mkdir -p build
ffmpeg -v error -y -i audio/light_guitar.ogg -i audio/light_harmonica.ogg -i audio/light_mandolin.ogg -i audio/light_bass.ogg -i audio/light_fiddle.ogg \
  -filter_complex "amix=inputs=5:weights='1 0.794328 0.630957 0.707946 0.630957':normalize=0,volume=0.447214" \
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
ffmpeg -v error -y -i audio/window_light.ogg -b:a 192k -metadata title="Window Light" \
  -metadata album="Somewhere Station" build/window-light.mp3
ffmpeg -v error -y -i audio/penny_fpfp.ogg -b:a 192k -metadata title="A Penny a Page" \
  -metadata album="Somewhere Station" build/penny.mp3
ffmpeg -v error -y -i audio/good_nights_010.ogg -b:a 192k -metadata title="Three Good Nights" -metadata album="Somewhere Station" build/good-nights.mp3
ffmpeg -v error -y -i audio/first_bells.ogg -b:a 192k -metadata title="Two First Bells" \
  -metadata album="Somewhere Station" build/first-bells.mp3
for lead in coach tins; do
  ffmpeg -v error -y -i "audio/reel_${lead}.ogg" -b:a 192k -metadata title="The Seed Tin Reel" \
    -metadata album="Somewhere Station" "build/reel-${lead}.mp3"
done
# The opening score alternates left, right and center for eight replies.
ffmpeg -v error -y -i audio/echo_call.ogg -i audio/echo_0.ogg -i audio/echo_1.ogg -i audio/echo_2.ogg -i audio/echo_reeds.ogg -i audio/echo_flute.ogg \
  -filter_complex "[1:a]volume='if(lt(mod(t,9),3),0.707946,0)':eval=frame[l];[2:a]volume='if(gte(mod(t,9),6),0.707946,0)':eval=frame[c];[3:a]volume='if(between(mod(t,9),3,6),0.707946,0)':eval=frame[r];[0:a][l][c][r]amix=inputs=4:normalize=0,asplit[original][base];[base][4:a][5:a]amix=inputs=3:weights='1 0.316228 0.251189':normalize=0[guests]" \
  -map "[original]" -b:a 192k -metadata title="Echoes at Silver Bend" -metadata album="Somewhere Station" build/echoes.mp3 \
  -map "[guests]" -b:a 192k -metadata title="Echoes with Marta and Mrs. Reed" -metadata album="Somewhere Station" build/guest-players.mp3
ffmpeg -v error -y -i audio/limited.ogg -b:a 192k -metadata title="The Valley Limited" \
  -metadata album="Somewhere Station" build/valley-limited.mp3
ffmpeg -v error -y -i audio/brass_wire.ogg -b:a 192k -metadata title="Brass Wire" -metadata album="Somewhere Station" build/brass-wire.mp3
ffmpeg -v error -y -i audio/two_tickets.ogg -b:a 192k -metadata title="Two Tickets" -metadata album="Somewhere Station" build/two-tickets.mp3
# High whistle, Roll call and Good night, one turn of the key each.
ffmpeg -v error -y -i audio/little_limited.wav \
  -filter_complex "[0:a]asplit=3[a][b][c];[a]atrim=0:4,asetpts=PTS-STARTPTS[p];[b]atrim=8:12,asetpts=PTS-STARTPTS[q];[c]atrim=16:20,asetpts=PTS-STARTPTS[r];[p][q][r]concat=n=3:v=0:a=1[out]" \
  -map "[out]" -b:a 192k -metadata title="The Little Limited" -metadata album="Somewhere Station" build/little-limited.mp3
ffmpeg -v error -y -i audio/requests.wav \
  -filter_complex "[0:a]asplit=3[a][b][c];[a]atrim=0:4,asetpts=PTS-STARTPTS[p];[b]atrim=8:12,asetpts=PTS-STARTPTS[q];[c]atrim=16:20,asetpts=PTS-STARTPTS[r];[p][q][r]concat=n=3:v=0:a=1[out]" \
  -map "[out]" -b:a 192k -metadata title="The Request Book" -metadata album="Somewhere Station" build/school-players.mp3
# Cottonwood, Silver Bend, Red Bluff. The complete rack plays a six-stroke
# answer at 490 ms per note, including overlapping tails from the brass.
ffmpeg -v error -y -i audio/dock_0.wav -i audio/dock_1.wav -i audio/dock_2.wav \
  -filter_complex "[0:a]asplit=2[d][dd];[1:a]asplit=2[a][aa];[2:a]asplit=2[h][hh];[h]adelay=490[b];[d]adelay=980[c];[hh]adelay=1470[e];[dd]adelay=1960[f];[aa]adelay=2450[g];[a][b][c][e][f][g]amix=inputs=6:normalize=0,volume=0.85" \
  -b:a 128k -metadata title="The Dock Chimes" -metadata album="Somewhere Station" build/dock-chimes.mp3
# Keep the six delivery orders and the theater arrangements separate for listening
# at the same point in each recording in the offline gallery.
for score in audio/brass_[012][012][012].ogg audio/play_[012]_[012].ogg; do
  stem=$(basename "$score" .ogg)
  ffmpeg -v error -y -i "$score" -b:a 192k -metadata album="Somewhere Station" "build/listen-$stem.mp3"
done
ffmpeg -v error -y -i audio/flats.ogg -b:a 192k -metadata title="Creek and Spout" -metadata album="Somewhere Station" build/flats.mp3
ffmpeg -v error -y -i audio/flats_goods.ogg -b:a 192k -metadata title="Barrel Stave" -metadata album="Somewhere Station" build/flats-goods.mp3
ffmpeg -v error -y -i audio/flats_pair.ogg -b:a 192k -metadata title="Two Over the Creek" -metadata album="Somewhere Station" build/flats-pair.mp3
ffmpeg -v error -y -i audio/postmarks.ogg -b:a 192k -metadata title="Two Postmarks" -metadata album="Somewhere Station" build/postmarks.mp3
ffmpeg -v error -y -i audio/letter_0.ogg -i audio/letter_1.ogg -i audio/letter_2.ogg \
  -filter_complex "amix=inputs=3:normalize=0,volume=0.57735" -b:a 192k \
  -metadata title="A Letter in Three Hands" -metadata album="Somewhere Station" build/three-hands.mp3
ffmpeg -v error -y -i audio/cup_dance.ogg -b:a 192k -metadata title="Three Tin Cups" -metadata album="Somewhere Station" build/cup-dance.mp3
ffmpeg -v error -y -i audio/flyer.ogg -b:a 192k -metadata title="A Pocketful of Seeds" -metadata album="Somewhere Station" build/flyer.mp3
ffmpeg -v error -y -i audio/sun_wall.ogg -b:a 192k -metadata title="Sun on the Wall" -metadata album="Somewhere Station" build/sun_wall.mp3
ffmpeg -v error -y -i audio/harvest_guitar.ogg -i audio/harvest_cornet.ogg \
  -i audio/harvest_flute.ogg -i audio/harvest_tin.ogg -filter_complex "amix=inputs=4:normalize=0" \
  -b:a 192k -metadata title="Rattle of the Pods" -metadata album="Somewhere Station" build/harvest.mp3
# A first departure with bookings at bars 4 and 7, then water at bar 10.
ffmpeg -v error -y -i audio/porch.ogg -i audio/porch_reed.ogg -i audio/porch_bass.ogg -i audio/porch_drops.ogg \
  -filter_complex "[1:a]afade=t=in:st=9:d=0.667[r];[2:a]afade=t=in:st=18:d=0.667[b];[3:a]afade=t=in:st=27:d=0.667[d];[0:a][r][b][d]amix=inputs=4:weights='1 0.316228 0.398107 0.251189':normalize=0" \
  -b:a 192k -metadata title="Through the Cottonwoods" -metadata album="Somewhere Station" build/cottonwoods.mp3
# Keep the same full street backing when switching between the five neighbors.
for shop in 0 1 2 3 4; do
  ffmpeg -v error -y -i audio/bluff_2.ogg -i "audio/door_$shop.ogg" \
    -filter_complex "amix=inputs=2:weights='0.891251 0.446684':normalize=0" \
    -b:a 192k -metadata title="Five Doors West" -metadata album="Somewhere Station" "build/listen-door_$shop.mp3"
done
for car in coach freight; do
  ffmpeg -v error -y -i "audio/school_$car.ogg" -b:a 192k -metadata title="The Schoolhouse Run" \
    -metadata album="Somewhere Station" "build/listen-school_$car.mp3"
done
# The keeper requested Russet, Maiden Blush, Winesap, Pippin,
# Hubbardston and Spitzenburg in the gallery's full basket.
ffmpeg -v error -y -i audio/orchard.wav -i audio/basket.wav \
  -filter_complex "[0:a]asplit=3[x][y][z];[x]atrim=start=7.2:end=14.4,asetpts=PTS-STARTPTS[a];[y]atrim=end=7.2[b];[z]atrim=start=14.4:end=21.6,asetpts=PTS-STARTPTS[c];[a][b][c][1:a]concat=n=4:v=0:a=1[out]" \
  -map "[out]" -b:a 160k -metadata title="Keeper’s Basket" -metadata album="Somewhere Station" build/basket.mp3
