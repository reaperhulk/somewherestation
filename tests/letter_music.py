"""A Letter in Three Hands. Three independently playable sixteen-second parts."""
from itertools import combinations
import subprocess
import numpy as np
import instruments as band

# Eight bars in G. The two winds share a pickup, trade the long notes
# and come back to the same cadence an octave apart.
bars = [
    ((43,55,59), (67,71,74,0), (59,0,62,59)),
    ((38,54,57), (73,74,69,0), (57,54,0,57)),
    ((40,55,59), (71,0,67,71), (55,59,64,0)),
    ((36,52,55), (72,0,0,67), (64,60,55,0)),
    ((43,55,59), (71,74,79,0), (62,0,59,55)),
    ((45,57,60), (76,0,72,69), (60,64,57,0)),
    ((38,54,57), (66,69,72,69), (57,0,54,57)),
    ((43,55,59), (67,0,0,0), (55,0,0,0)),
]
takes = []
for part in range(3):
    band.rng = np.random.default_rng(1887+part)
    for i, ((root, inner, high), lead, answer) in enumerate(bars):
        t = .06 + i*2
        if part == 1:
            for j, key in enumerate([root, high, inner, high, root+7, inner, high, inner]):
                if i == 7 and j == 4:
                    break
                band.play(t+j*.25, key, .94 if i==7 else (.66 if j%4==0 else .35),
                          .33 if j%4==0 else .23, -.1, "guitar")
            continue
        notes = lead if part==0 else answer
        for j, key in enumerate(notes):
            if not key:
                continue
            length = 1.48 if i==7 else (.8 if j<3 and not notes[j+1] else .37)
            if not part:
                band.cornet(t+.5*j, key, length, .29, .17)
            else:
                band.play(t+.5*j+.019, key, length, .17, -.33, "harmonica")
    band.save(f"letter_{part}")
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",f"audio/letter_{part}.ogg","-f","f32le","-"])
    takes.append(np.frombuffer(raw,"<f4"))
    assert len(takes[-1]) == 2*band.SIZE
for n in range(1,4):
    for group in combinations(takes,n):
        wave = sum(group)/np.sqrt(n)
        assert abs(wave).max()<.97 and .095<np.sqrt(np.mean(wave**2))<.14
