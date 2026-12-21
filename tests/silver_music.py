"""The Fountain Steps, a sixteen-bar two-step for Silver Bend."""
import subprocess
from pathlib import Path
import numpy as np
import instruments as band

band.SIZE = 17 * band.RATE
band.mix = np.zeros((band.SIZE, 2))

# Call across the ridge, leave a gap under the stop bell, then answer
# in thirds as the coach pulls away. Quarter note = 120.
chords = [(43,55,59,62),(48,55,60,64),(43,55,59,62),(38,54,57,62)]
parts = [
    [None,59,62,67], [69,None,67,64], [62,59,55,None], [57,None,62,None],
    [59,62,67,71], [72,None,71,69], [67,None,62,59], [57,None,None,None],
    [None,None,None,None], [None,None,64,67], [71,69,67,None], [66,None,62,None],
    [67,None,71,69], [67,64,60,None], [62,59,57,62], [67,None,None,None],
]
# Each cornet writes its cues as it plays. The middle player calls,
# the right player answers and the low player joins in on the return.
cues = [[], [], []]


def horn(player, at, key, length, gain):
    cues[player].append([round(at, 3), round(at + length, 3), key])
    band.cornet(at, key, length, (-.39, .06, .37)[player], gain)


for bar, notes in enumerate(parts):
    # The coach and boxcar reach the platform at 7.50 and 8.29 seconds.
    # Rest through both bells, then let the bass pick up the dance.
    if bar in (7, 8):
        continue
    bass, *chord = chords[0 if bar==15 else 3 if bar==14 else bar%4]
    at = .3 + bar
    band.play(at, bass, .39, .42, -.32, "guitar")
    for j, pitch in enumerate(chord):
        band.play(at+.47+.018*j,pitch,.30,.19,-.35,"guitar")
    for tick, key in enumerate(notes):
        if key is None:
            continue
        duration = .64 if bar==15 else .18 if (tick==3 or notes[tick+1]) else .36
        if bar==6 and tick==3:
            duration = .13
        horn(1 if bar<9 or bar in (12,13) else 2, at+tick*.25, key, duration, .15)
        if bar>=10 and tick%2==0:
            third = 4 if key in [59,64,66,71] else 3
            horn(0, at+tick*.25+.015, 59 if bar==15 else key-third, duration, .074)
band.play(8.91, 43, .29, .31, -.32, "guitar")
# Mr. Bell holds the fifth between the low B and high G.
horn(1, 15.33, 62, .62, .072)
band.save("fountain_steps")

data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/fountain_steps.ogg", "-f", "f32le", "-"])
decoded = np.frombuffer(data, "<f4").reshape(-1, 2)
assert len(decoded) == band.SIZE and abs(decoded).max() < .96
quiet = decoded[round(7.45*band.RATE):round(8.80*band.RATE)]
print("Bell window peak", abs(quiet).max())
assert abs(quiet).max() < .015
Path("fountain_cues.gd").write_text(
    "extends RefCounted\n\n# Generated with the recording by tests/silver_music.py.\n"
    "const HORNS := [\n" + "".join(f"\t{line},\n" for line in cues) + "]\n"
)
